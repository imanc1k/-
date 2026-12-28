-- Four-hit M1 combo, different for every character: the server owns timing, hit detection, damage and knockback. Also spawns training dummies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Powers = require(ReplicatedStorage:WaitForChild("HeroPowers")) :: any
local Gifts = require(ReplicatedStorage:WaitForChild("HeroGifts")) :: any
local Shards = require(ReplicatedStorage:WaitForChild("ShardData")) :: any
local COMBO_RESET = Moves.COMBO_RESET
local rng = Random.new()
local TOLERANCE = 0.8 -- network jitter allowance on the lock time
local STUN = 0.55
local CREDIT = 20 -- seconds: who hit last gets the reward, unless it was long ago
local REACH = { 7, 7.5, 8 } -- hit box of the plain fighter

local remote = Instance.new("RemoteEvent")
remote.Name = "Combat"
remote.Parent = ReplicatedStorage
local bossStrike = Instance.new("BindableEvent") -- BossServer decides who is hit, the damage is dealt here
bossStrike.Name = "BossStrike"
bossStrike.Parent = ServerStorage

type State = { kind: string, index: number, last: number, busyUntil: number, ready: { [string]: number } }
local states: { [Player]: State } = {}
local stunToken: { [Humanoid]: number } = {}

-- Powers: fire burns, ice slows and freezes, the atom leaves charges.
type Status = { burnTicks: number, poisonTicks: number, cold: number?, slow: number?, slowMark: number, bound: number?, frozen: number?, immuneUntil: number, charges: number, chargedAt: number, by: Player?, byAt: number }
local statuses: { [Humanoid]: Status } = {}

local function setSpeed(humanoid: Humanoid)
	local s = statuses[humanoid]
	local lost = if humanoid.Parent and (humanoid.Parent:GetAttribute("LostRightLeg") or humanoid.Parent:GetAttribute("LostLeftLeg")) then 0.7 else 1 -- one leg is gone (HeroAtom)
	local pace = if s and (s.frozen or s.bound) or humanoid:GetAttribute("Riding") then 0 elseif stunToken[humanoid] then 3 elseif s and s.cold then Moves.cold.speed elseif s and s.slow then s.slow * lost else (humanoid:GetAttribute("Speed") or 16) * lost
	humanoid:SetAttribute("Pace", pace) -- players read this one: they gain speed and run by themselves (Movement)
	humanoid.WalkSpeed = pace
end

-- An immortal dummy still shows the damage: an empty bar fills up again, and so does one left alone for a while.
local lastHurt: { [Humanoid]: number } = {}
local shields: { [Humanoid]: number } = {} -- no damage until this moment
local steady: { [Humanoid]: number } = {} -- until this moment a blow hurts, but neither stops nor throws him
local armors: { [Humanoid]: { factor: number, till: number } } = {} -- stone armour: only a part of the damage
-- The sphere of the water hero: it takes the blows itself until it has had enough.
local barriers: { [Humanoid]: { left: number, till: number, touched: (number) -> (), front: ((Model) -> boolean)? } } = {}
local function absorbed(humanoid: Humanoid, damage: number, attacker: Model?): boolean
	local wall = barriers[humanoid]
	if not wall or wall.till < os.clock() or damage <= 0 then return false end
	if wall.front and not (attacker and wall.front(attacker)) then return false end -- the stained glass of the light hero only stands on one side
	wall.left -= damage
	if wall.left <= 0 then barriers[humanoid] = nil end
	task.spawn(wall.touched, wall.left)
	return true
end
local function softened(humanoid: Humanoid, damage: number): number
	local armor = armors[humanoid]
	local part = humanoid:GetAttribute("Guard") or 1 -- the earth hero has a thick skin
	return damage * part * (if armor and armor.till > os.clock() then armor.factor else 1)
end
-- The film of a boss: who still watches cannot be hurt and cannot do anything, who has skipped it fights on.
local function watches(humanoid: Humanoid): boolean
	local player = if humanoid.Parent then Players:GetPlayerFromCharacter(humanoid.Parent :: Model) else nil
	return player ~= nil and player:GetAttribute("Watching") == true
end
workspace:GetAttributeChangedSignal("Cutscene"):Connect(function()
	local on = workspace:GetAttribute("Cutscene") == true
	for _, player in Players:GetPlayers() do player:SetAttribute("Watching", if on then true else nil) end
end)
local function away(humanoid: Humanoid): boolean -- watches, or still looks at the heroes of the entrance (EntryClient): he cannot defend himself
	local player = if humanoid.Parent then Players:GetPlayerFromCharacter(humanoid.Parent :: Model) else nil
	return watches(humanoid) or (player ~= nil and (player:GetAttribute("Entering") == true or player:GetAttribute("Sheltered") == true)) -- Sheltered: behind the shield of his base (TycoonServer)
end
local function hurt(humanoid: Humanoid, damage: number)
	if (shields[humanoid] or 0) > os.clock() or away(humanoid) then return end
	if absorbed(humanoid, damage) then return end
	damage = softened(humanoid, damage)
	if not humanoid:GetAttribute("Immortal") then
		humanoid:TakeDamage(damage)
		return
	end
	if humanoid.Parent and Players:GetPlayerFromCharacter(humanoid.Parent :: Model) then return end -- a player whom the owner of the game has made immortal: the bar stays full
	local left, mark = humanoid.Health - damage, os.clock()
	humanoid.Health = if left < 1 then humanoid.MaxHealth else left
	lastHurt[humanoid] = mark
	task.delay(3, function()
		if lastHurt[humanoid] ~= mark then return end
		lastHurt[humanoid] = nil
		humanoid.Health = humanoid.MaxHealth
	end)
end

local function strength(player: Player?): number -- twice as strong for a while: bought in the shop (TycoonServer)
	return if player and player:GetAttribute("Boost_Power") then 2 else 1
end

local function thaw(target: Model, humanoid: Humanoid, how: any)
	local s = statuses[humanoid]
	if not s or not s.frozen then return end
	s.frozen = nil
	s.immuneUntil = os.clock() + Moves.cold.immune
	local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then root.Anchored = false end
	setSpeed(humanoid)
	remote:FireAllClients("status", target, "frozen", how)
end

local wounds: { [Model]: { [Player]: number } } = {} -- who has done how much to a boss: when it falls, they get shards
local function reward(boss: Model)
	local damage = wounds[boss]
	wounds[boss] = nil
	local vault: any = ServerStorage:FindFirstChild("TycoonShards")
	if not damage or not vault then return end
	for player, sum in Shards.share(boss:GetAttribute("Worth") or "", damage) do
		if not player.Parent then continue end
		player:SetAttribute("BossWins", (player:GetAttribute("BossWins") or 0) + 1) -- of this visit
		task.spawn(function() vault:Invoke(player, sum) end)
	end
end

local function statusOf(target: Model, humanoid: Humanoid): Status
	local old = statuses[humanoid]
	if old then return old end
	local new: Status = { burnTicks = 0, poisonTicks = 0, cold = nil, slow = nil, slowMark = 0, bound = nil, frozen = nil, immuneUntil = 0, charges = 0, chargedAt = 0, by = nil, byAt = 0 }
	statuses[humanoid] = new
	humanoid.Died:Once(function()
		reward(target)
		local winner = new.by
		if winner and os.clock() - new.byAt < CREDIT and not target:GetAttribute("Boss") and not CollectionService:HasTag(target, "FireClone") then -- the tycoon pays for it, but not for doubles
			local count = if Players:GetPlayerFromCharacter(target) then "Kills" else "Trained"
			winner:SetAttribute(count, (winner:GetAttribute(count) or 0) + 1)
			local loser = Players:GetPlayerFromCharacter(target)
			if loser and loser ~= winner and loser:GetAttribute("King") then winner:SetAttribute("Crowns", (winner:GetAttribute("Crowns") or 0) + 1) end -- the king of the hill is worth more
		end
		thaw(target, humanoid, false)
		if new.charges > 0 then remote:FireAllClients("status", target, "charge", 0) end
		if new.cold then remote:FireAllClients("status", target, "cold", false) end
		new.charges, new.cold, new.slow, new.bound = 0, nil, nil, nil -- a running burn ends by itself
	end)
	humanoid.Destroying:Once(function()
		wounds[target] = nil
		statuses[humanoid] = nil
		stunToken[humanoid] = nil
		armors[humanoid] = nil
		steady[humanoid] = nil
		barriers[humanoid] = nil
	end)
	return new
end

local function poison(target: Model, humanoid: Humanoid, s: Status)
	local running = s.poisonTicks > 0
	s.poisonTicks = math.min(s.poisonTicks + 3, Moves.poison.ticks) -- more hits, longer poison
	if running then return end
	remote:FireAllClients("status", target, "poison", true)
	task.spawn(function()
		while s.poisonTicks > 0 do
			task.wait(Moves.poison.interval)
			if humanoid.Health <= 0 or not target.Parent then break end
			s.poisonTicks -= 1
			local damage = Moves.poison.damage * strength(s.by)
			hurt(humanoid, damage)
			remote:FireAllClients("tick", target, damage, "poison")
		end
		s.poisonTicks = 0
		if target.Parent then remote:FireAllClients("status", target, "poison", false) end
	end)
end
local function slow(target: Model, humanoid: Humanoid, speed: number, time: number)
	if target:GetAttribute("Radius") then return end
	local s = statusOf(target, humanoid)
	s.slowMark += 1
	local mark = s.slowMark
	s.slow = speed
	setSpeed(humanoid)
	task.delay(time, function()
		if s.slowMark ~= mark then return end
		s.slow = nil
		setSpeed(humanoid)
	end)
end
local function bind(target: Model, humanoid: Humanoid, time: number) -- the feet are held, the hands are free
	if target:GetAttribute("Radius") then return end
	local s = statusOf(target, humanoid)
	local mark = os.clock()
	s.bound = mark
	setSpeed(humanoid)
	task.delay(time, function()
		if s.bound ~= mark then return end
		s.bound = nil
		setSpeed(humanoid)
	end)
end
local function heal(character: Model, humanoid: Humanoid, amount: number, quiet: boolean?)
	if humanoid.Health <= 0 or humanoid.Health >= humanoid.MaxHealth then return end
	humanoid.Health = math.min(humanoid.Health + amount, humanoid.MaxHealth)
	if not quiet then remote:FireAllClients("heal", character, amount) end
end

local function setOnFire(target: Model, humanoid: Humanoid, s: Status)
	local running = s.burnTicks > 0
	s.burnTicks = Moves.burn.ticks -- another hit only starts the count again
	if running then return end
	remote:FireAllClients("status", target, "burn", true)
	task.spawn(function()
		while s.burnTicks > 0 do
			task.wait(Moves.burn.interval)
			if humanoid.Health <= 0 or not target.Parent then break end
			s.burnTicks -= 1
			hurt(humanoid, Moves.burn.damage * strength(s.by))
			remote:FireAllClients("tick", target, Moves.burn.damage * strength(s.by))
		end
		s.burnTicks = 0
		if target.Parent then remote:FireAllClients("status", target, "burn", false) end
	end)
end

local function chill(target: Model, humanoid: Humanoid, s: Status)
	local mark = os.clock()
	if not s.cold then remote:FireAllClients("status", target, "cold", true) end
	s.cold = mark
	setSpeed(humanoid)
	task.delay(Moves.cold.slow, function()
		if s.cold ~= mark then return end
		s.cold = nil
		setSpeed(humanoid)
		if target.Parent then remote:FireAllClients("status", target, "cold", false) end
	end)
end

local function stun(character: Model, humanoid: Humanoid, duration: number)
	local token = (stunToken[humanoid] or 0) + 1
	stunToken[humanoid] = token
	character:SetAttribute("Stunned", true)
	setSpeed(humanoid)
	task.delay(duration, function()
		if stunToken[humanoid] ~= token then return end
		stunToken[humanoid] = nil
		character:SetAttribute("Stunned", nil)
		setSpeed(humanoid)
	end)
end

local function freeze(target: Model, humanoid: Humanoid, root: BasePart, s: Status)
	local mark = os.clock()
	s.frozen = mark
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	stun(target, humanoid, Moves.cold.freeze)
	remote:FireAllClients("status", target, "frozen", true)
	task.delay(Moves.cold.freeze, function()
		if s.frozen == mark then thaw(target, humanoid, false) end
	end)
end

local function addCharge(target: Model, humanoid: Humanoid, s: Status)
	s.charges = math.min(s.charges + 1, Moves.charge.max)
	local mark = os.clock()
	s.chargedAt = mark
	remote:FireAllClients("status", target, "charge", s.charges)
	task.delay(Moves.charge.time, function()
		if s.chargedAt ~= mark or s.charges == 0 then return end
		s.charges = 0
		if target.Parent then remote:FireAllClients("status", target, "charge", 0) end
	end)
end

local function shield(humanoid: Humanoid, time: number)
	local till = math.max(shields[humanoid] or 0, os.clock() + time)
	shields[humanoid] = till
	task.delay(time + 0.1, function()
		if shields[humanoid] and shields[humanoid] <= os.clock() then shields[humanoid] = nil end
	end)
end

local function fillUlt(attacker: Model, damage: number) -- landing hits charges the ultimate
	local player = Players:GetPlayerFromCharacter(attacker)
	if not player then return end
	local old = player:GetAttribute("Ult") or 0
	if old < Moves.ult.need then player:SetAttribute("Ult", math.min(old + math.min(damage, 20) * Moves.ult.gain, Moves.ult.need)) end
end

local masters: { [Model]: Model } = {} -- whose fire double somebody is
local function creditOf(attacker: Model): Player? return Players:GetPlayerFromCharacter(masters[attacker] or attacker) end

-- While two teams fight (EventServer) nobody hurts his own people.
local function sideOf(model: Model): string?
	local player = creditOf(model)
	return player and player:GetAttribute("EventSide")
end
local function friends(attacker: Model, target: Model): boolean
	local side = sideOf(attacker)
	return side ~= nil and attacker ~= target and creditOf(attacker) ~= creditOf(target) and side == sideOf(target)
end
local sparing: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any -- the side of whoever strikes, for each list of eachTarget

local scales: { [Humanoid]: { (Model, number) -> () } } = {} -- who weighs the damage somebody takes (HeroDawn)
local leap: (Model, Model, BasePart) -> () -- the blows of the lightning hero jump to somebody else
local function applyHit(attacker: Model, target: Model, humanoid: Humanoid, targetRoot: BasePart, direction: Vector3, index: number, kind: string, boost: number?)
	if (shields[humanoid] or 0) > os.clock() or away(humanoid) or friends(attacker, target) then return end
	local hit = Moves.get(kind, index)
	local heavy = hit.heavy == true
	local velocity = direction * hit.push + Vector3.new(0, hit.lift, 0)

	local s = statusOf(target, humanoid)
	s.by, s.byAt = creditOf(attacker), os.clock()
	if s.by and s.by.Character ~= target and Players:GetPlayerFromCharacter(target) then s.by:SetAttribute("Fought", os.clock()) end -- who strikes others is not covered by the shield of his own base
	local damage = hit.damage * (boost or 1)
	if absorbed(humanoid, damage, attacker) then return end
	if attacker:GetAttribute("LostRightArm") or attacker:GetAttribute("LostLeftArm") then damage *= 0.67 end -- with one arm (HeroAtom)
	local broken = s.frozen ~= nil
	if broken then -- any hit breaks the ice
		damage += Moves.cold.shatter
		thaw(target, humanoid, "shatter")
	end
	if kind == "atom" and heavy and s.charges > 0 then
		damage += s.charges * Moves.charge.damage
		remote:FireAllClients("status", target, "detonate", s.charges)
		s.charges = 0
	end

	local strong = strength(s.by)
	damage *= strong
	if s.by and target:GetAttribute("Worth") then -- before the blow: it may be the last one
		local list = wounds[target] or {}
		wounds[target] = list
		list[s.by] = (list[s.by] or 0) + math.min(damage, humanoid.Health)
	end
	hurt(humanoid, damage)
	damage = math.floor(softened(humanoid, damage) + 0.5)
	for _, count in table.clone(scales[humanoid] or {}) do count(attacker, damage) end
	if not Heroes.isUlt(index) then fillUlt(attacker, damage / strong) end
	local wide = target:GetAttribute("Radius") -- only the boss has one: it cannot be stunned, frozen or thrown
	local point = targetRoot.Position - direction * 0.8 + Vector3.new(0, 0.6, 0)
	if wide then -- show the hit on its skin, on the side of the attacker
		local from = attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
		local side = if from then (from.Position - targetRoot.Position) * Vector3.new(1, 0, 1) else Vector3.zero
		if from and side.Magnitude > 0.1 then point = Vector3.new(targetRoot.Position.X, from.Position.Y + 1, targetRoot.Position.Z) + side.Unit * wide end
	elseif not hit.soft and (steady[humanoid] or 0) < os.clock() then
		stun(target, humanoid, if heavy then 1 else STUN)
	end
	remote:FireAllClients("hit", {
		target = target,
		position = point,
		direction = direction,
		index = index,
		attacker = attacker,
		damage = damage,
		kind = kind,
	})
	if humanoid.Health > 0 then
		if kind == "dragon" then
			setOnFire(target, humanoid, s)
		elseif kind == "atom" and not heavy then
			addCharge(target, humanoid, s)
		elseif kind == "ice" and not wide then
			chill(target, humanoid, s)
			if heavy and not broken and index > Moves.COMBO and (index == Moves.ULT or os.clock() > s.immuneUntil) then -- only powers freeze: a frozen enemy does not fly away, and the fists could go on for ever
				freeze(target, humanoid, targetRoot, s)
				return -- stands still in the block instead of flying away
			end
		elseif kind == "poison" then
			poison(target, humanoid, s)
		elseif kind == "water" and index <= Moves.COMBO then
			slow(target, humanoid, 10, 1.4)
		end
	end
	if kind == "demon" then -- drinks what it hits
		local own = attacker:FindFirstChildOfClass("Humanoid")
		if own then heal(attacker, own, damage * 0.18, true) end
	elseif kind == "bolt" and index <= Moves.COMBO then
		leap(attacker, target, targetRoot)
	end

	if wide or hit.soft and hit.push < 10 or (steady[humanoid] or 0) >= os.clock() then return end
	local victim = Players:GetPlayerFromCharacter(target)
	if victim then
		remote:FireClient(victim, "push", velocity, heavy) -- players simulate their own character
		return
	end
	targetRoot.AssemblyLinearVelocity = velocity
	if heavy then
		humanoid.PlatformStand = true
		task.delay(1, function()
			if humanoid.Health > 0 then
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end
end

-- Calls `found` once per living character inside the box; `seen` carries over between calls.
local function eachTarget(box: CFrame, size: Vector3, seen: { [Model]: boolean }, found: (Model, Humanoid, BasePart) -> ())
	local side = sparing[seen]
	if not side and workspace:GetAttribute("Event") == "teams" then -- at first only the one who strikes is in the list
		local mixed = false
		for model in seen do
			local own = sideOf(model)
			mixed = mixed or side ~= nil and own ~= side
			side = side or own
		end
		side = if mixed then "" else side or ""
		sparing[seen] = side
	end
	for _, part in workspace:GetPartBoundsInBox(box, size) do
		local target = part:FindFirstAncestorOfClass("Model")
		local humanoid = target and target:FindFirstChildOfClass("Humanoid")
		local targetRoot = target and target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if target and masters[target] and seen[masters[target]] then continue end -- whoever is spared, his doubles are spared too
		if not target or seen[target] or not humanoid or not targetRoot or humanoid.Health <= 0 then continue end
		seen[target] = true
		local player = Players:GetPlayerFromCharacter(target)
		if player and (player:GetAttribute("Sheltered") or side and player:GetAttribute("EventSide") == side) then continue end -- behind the shield of his base nothing gets hold of him
		found(target, humanoid, targetRoot)
	end
end

leap = function(attacker, target, targetRoot)
	local best, far = nil :: any, 14
	eachTarget(CFrame.new(targetRoot.Position), Vector3.new(28, 14, 28), { [attacker] = true, [target] = true }, function(other, humanoid, root)
		local way = (root.Position - targetRoot.Position).Magnitude
		if way < far then best, far = { other, humanoid }, way end
	end)
	if not best then return end
	local s = statusOf(best[1], best[2])
	s.by, s.byAt = Players:GetPlayerFromCharacter(attacker), os.clock()
	hurt(best[2], 3)
	fillUlt(attacker, 3)
	remote:FireAllClients("arc", target, best[1], 3)
end

local MODES: { [string]: string } = {}
for kind, hero in Heroes.list do MODES[kind] = hero.tag end
local chosen: { [Player]: string } = {} -- the picked character survives a respawn
local modeOf = Heroes.modeOf :: (Model) -> string
local function setHero(player: Player, character: Model, kind: string?)
	for other, tag in MODES do
		if other ~= kind then CollectionService:RemoveTag(character, tag) end
	end
	if kind then CollectionService:AddTag(character, MODES[kind]) end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local trait = kind and Moves.traits[kind] or {}
	if humanoid then
		humanoid:SetAttribute("Speed", trait.speed)
		humanoid:SetAttribute("Guard", trait.guard)
		humanoid.JumpHeight = trait.jump or 7.2
		setSpeed(humanoid)
	end
end
task.spawn(function() -- light mends itself little by little
	while true do
		task.wait(1)
		for player in chosen do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local regain = character and (Moves.traits[modeOf(character)] or {}).regain
			if character and humanoid and regain then heal(character, humanoid, regain, true) end
		end
	end
end)

local function readyRoot(character: Model): BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return nil end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function strike(character: Model, index: number, kind: string, spared: { [Model]: boolean }?)
	local root = readyRoot(character)
	if not root then return end
	local move = Moves.get(kind, index)
	local reach = move.reach or REACH
	local seen = if spared then table.clone(spared) else {}
	seen[character] = true
	eachTarget(root.CFrame * CFrame.new(0, 0.5, if move.around then 0 else -reach[3] / 2), Vector3.new(reach[1], reach[2], reach[3]), seen, function(target, humanoid, targetRoot)
		local away = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
		local direction = if away.Magnitude > 0.1 then away.Unit else root.CFrame.LookVector
		applyHit(character, target, humanoid, targetRoot, direction, index, kind)
	end)
end

local function releaseWave(attacker: Player, character: Model, kind: string)
	local root = readyRoot(character)
	if not root then return end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return end
	local origin = CFrame.lookAlong(root.Position, look.Unit)
	remote:FireAllClients("wave", origin, character, attacker, kind)

	local w = Moves.waveOf(kind)
	local stepLength = w.length / w.steps
	local seen: { [Model]: boolean } = { [character] = true }
	for i = 1, w.steps do
		local width = w.startWidth + (w.endWidth - w.startWidth) * i / w.steps
		local height = math.max(width, 9)
		local box = origin * CFrame.new(0, height / 2 - 4, -(i - 0.5) * stepLength - 1)
		eachTarget(box, Vector3.new(width, height, stepLength + 2), seen, function(target, humanoid, targetRoot)
			applyHit(character, target, humanoid, targetRoot, look.Unit, Moves.WAVE, kind)
		end)
		task.wait(w.stepTime)
	end
end

-- Barrage of light rays ahead of the caster; every other ray aims at an enemy, the last one is huge.
local function releaseRain(_: Player, character: Model, mode: string)
	local root = readyRoot(character)
	if not root then return end
	local rain = Moves.rainOf(mode)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return end
	local center = root.Position + look.Unit * rain.distance

	local bodies: { Instance } = {} -- rays must land on the floor, not on heads
	for _, child in workspace:GetChildren() do
		if child:FindFirstChildOfClass("Humanoid") then table.insert(bodies, child) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = bodies

	local below = workspace:Raycast(center + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), params)
	local foot = if below then below.Position else center - Vector3.new(0, 2.9, 0)
	local sky = CFrame.lookAlong(foot + Vector3.new(0, rain.sky, 0), look.Unit) * CFrame.Angles(-math.rad(rain.tilt), 0, 0)
	remote:FireAllClients("sky", sky, mode)
	task.wait(rain.open) -- the magic circle opens first, everything falls out of it
	for i = 1, rain.count + 1 do
		local final = i > rain.count
		if final then task.wait(0.3) end
		local spot = center
		local angle, radius = rng:NextNumber(0, 2 * math.pi), math.sqrt(rng:NextNumber()) * rain.radius
		if not final then spot += Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius) end
		if final or i % 2 == 0 then
			local enemies: { Vector3 } = {}
			eachTarget(CFrame.new(center), Vector3.new(2, 1.2, 2) * rain.radius, { [character] = true }, function(_, _, targetRoot)
				local wide = targetRoot.Parent:GetAttribute("Radius") or 0 -- rays hit the skin of the boss, not its middle
				local a = rng:NextNumber(0, 2 * math.pi)
				table.insert(enemies, targetRoot.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * wide)
			end)
			if #enemies > 0 then spot = enemies[rng:NextInteger(1, #enemies)] end
		end
		local floor = workspace:Raycast(spot + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), params)
		if floor then
			local ground = floor.Position
			local fall = Moves.rainFall[mode][if final then 2 else 1]
			local scale = if final then rain.finalScale else rng:NextNumber(0.8, 1.2)
			local over = sky:PointToObjectSpace(Vector3.new(ground.X, sky.Position.Y, ground.Z)) * Vector3.new(0.75, 0, 0.75)
			remote:FireAllClients("ray", ground, if final then sky.Position else sky * over, scale, mode)
			task.delay(fall, function()
				local size = 7 * scale
				eachTarget(CFrame.new(ground + Vector3.new(0, 5, 0)), Vector3.new(size, 14, size), { [character] = true }, function(target, humanoid, targetRoot)
					local away = (targetRoot.Position - ground) * Vector3.new(1, 0, 1)
					local direction = if away.Magnitude > 0.5 then away.Unit else look.Unit
					applyHit(character, target, humanoid, targetRoot, direction, if final then Moves.RAIN_FINAL else Moves.RAIN, mode)
				end)
			end)
		end
		task.wait(rain.interval)
	end
end

-- Skills and ultimates: `area` hits everyone around a point, `aim` says which way they are thrown.
local function area(character: Model, center: Vector3, radius: number, index: number, kind: string, aim: (Vector3) -> Vector3)
	eachTarget(CFrame.new(center + Vector3.new(0, 4, 0)), Vector3.new(radius * 2, 16, radius * 2), { [character] = true }, function(target, humanoid, root)
		if ((root.Position - center) * Vector3.new(1, 0, 1)).Magnitude > radius + 1 + (target:GetAttribute("Radius") or 0) then return end
		applyHit(character, target, humanoid, root, aim(root.Position), index, kind)
	end)
end
local function outward(center: Vector3): (Vector3) -> Vector3
	return function(p)
		local way = (p - center) * Vector3.new(1, 0, 1)
		return if way.Magnitude > 0.1 then way.Unit else Vector3.xAxis
	end
end
local function inward(center: Vector3, full: number): (Vector3) -> Vector3 -- weaker close to the centre, so nobody shoots past it
	return function(p)
		local way = (center - p) * Vector3.new(1, 0, 1)
		return if way.Magnitude > 0.1 then way.Unit * math.min(way.Magnitude / full, 1) else Vector3.zero
	end
end

-- The glass cube of the atom ultimate: takes hold of everyone close to `place` and lifts them into it. Nobody can hurt them in there, except the blast.
type Caged = { target: Model, humanoid: Humanoid, root: BasePart, far: number, from: CFrame, seat: CFrame }
local crush: any = nil -- the hero takes the cube into his hands himself (HeroAtom)
local function cage(caster: Model, casterRoot: BasePart, place: Vector3, p: any): { Caged }
	local found: { Caged } = {}
	eachTarget(CFrame.new(place + Vector3.new(0, 6, 0)), Vector3.new(p.catch * 2, 20, p.catch * 2), { [caster] = true }, function(target, humanoid, root)
		local far = ((root.Position - place) * Vector3.new(1, 0, 1)).Magnitude
		if far > p.catch or target:GetAttribute("Radius") or (shields[humanoid] or 0) > os.clock() or away(humanoid) then return end -- the boss does not fit
		table.insert(found, { target = target, humanoid = humanoid, root = root, far = far, from = root.CFrame, seat = root.CFrame })
	end)
	table.sort(found, function(a, b) return a.far < b.far end)
	while #found > p.most do table.remove(found) end

	local way = (casterRoot.Position - place) * Vector3.new(1, 0, 1) -- everyone looks at the caster in there
	local facing = CFrame.lookAlong(Vector3.zero, if way.Magnitude > 1 then way.Unit else -casterRoot.CFrame.LookVector)
	local _, height, seats = Moves.cube(#found)
	local list = {}
	for i, c in found do
		local seat = seats[i]
		c.seat = CFrame.new(place + Vector3.new(0, height, 0)) * facing * CFrame.new(-seat[1], seat[2], seat[3])
		thaw(c.target, c.humanoid, false)
		c.root.AssemblyLinearVelocity = Vector3.zero
		c.root.Anchored = true
		c.target:SetAttribute("Caged", true)
		stun(c.target, c.humanoid, p.time - p.grip + 0.2)
		shield(c.humanoid, p.time - p.grip + 0.2)
		table.insert(list, { target = c.target, from = c.from, seat = c.seat })
	end
	remote:FireAllClients("cage", caster, list) -- before anything moves here: the clients draw the way up
	task.delay(p.lift - p.grip, function()
		for _, c in found do if c.root.Parent and c.root.Anchored then c.root.CFrame = c.seat end end
	end)
	return found
end

local function blast(caster: Model, place: Vector3, caught: { Caged }, p: any) -- nobody survives in the cube
	for _, c in caught do
		if not c.root.Parent or c.humanoid.Health <= 0 then continue end
		shields[c.humanoid] = nil
		applyHit(caster, c.target, c.humanoid, c.root, Vector3.yAxis, Moves.ULT_END, "atom")
		local immortal = c.humanoid:GetAttribute("Immortal")
		if c.humanoid.Health > 0 and not immortal and not watches(c.humanoid) then c.humanoid:TakeDamage(c.humanoid.MaxHealth) end
		c.root.AssemblyLinearVelocity = Vector3.zero
		if c.humanoid.Health <= 0 then
			c.root.Anchored = false
			continue
		end
		local rest = if immortal then p.vortex else 1 -- an immortal dummy comes back when the cloud is gone
		c.root.CFrame = c.from
		shield(c.humanoid, rest)
		stun(c.target, c.humanoid, rest)
		task.delay(rest, function()
			c.target:SetAttribute("Caged", nil)
			if c.root.Parent then c.root.Anchored = false end
		end)
	end
end

local POWERS: { [string]: { [string]: (Model, BasePart, CFrame, any) -> () } } = {
	dragon = {
		skill = function(character, _, origin, p) -- a column of fire comes down after `fall` seconds, burns and blows up
			local center = origin.Position
			task.wait(p.fall)
			for _ = 1, p.ticks do
				area(character, center, p.radius, Moves.SKILL, "dragon", inward(center, 5))
				task.wait((p.time - p.fall) / p.ticks)
			end
			area(character, center, p.blast, Moves.SKILL_END, "dragon", outward(center))
		end,
	},
	atom = {
		ult = function(character, root, origin, p)
			local place = origin.Position
			task.wait(p.grip) -- the cube flies there and opens
			local caught = cage(character, root, place, p)
			local rest = p.time - p.grip
			local player, humanoid = Players:GetPlayerFromCharacter(character), character:FindFirstChildOfClass("Humanoid")
			if #caught == 0 then
				rest -= p.press - p.seal
			elseif humanoid then -- the caster watches it, nobody may use that
				local size, height = Moves.cube(#caught)
				crush(character, humanoid, root, place + Vector3.new(0, height, 0), caught[1].seat.LookVector, size, p)
				shield(humanoid, rest + Moves.ULT_WATCH)
				local state = player and states[player]
				if state then state.busyUntil = os.clock() + rest + Moves.ULT_WATCH - 0.3 end
			end
			for _ = 1, p.ticks do -- the others are dragged below the cube
				area(character, place, p.radius, Moves.ULT, "atom", inward(place, 10))
				task.wait(rest / p.ticks)
			end
			blast(character, place, caught, p)
			area(character, place, p.radius, Moves.ULT_END, "atom", outward(place))
		end,
	},
}
local function floorAt(at: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then table.insert(ignore, item) end
	end
	params.FilterDescendantsInstances = ignore
	local roof = workspace:Raycast(at, Vector3.new(0, 30, 0), params) -- inside a house: the floor he stands on, not the roof
	local from = if roof then roof.Position - Vector3.new(0, 0.2, 0) else at + Vector3.new(0, 30, 0)
	local hit = workspace:Raycast(from, Vector3.new(0, -120, 0), params)
	if hit and hit.Instance:IsA("SpawnLocation") and hit.Instance.Transparency > 0.95 then -- the unseen plate where the heroes appear: the floor is under it
		table.insert(ignore, hit.Instance)
		params.FilterDescendantsInstances = ignore
		hit = workspace:Raycast(from, Vector3.new(0, -120, 0), params)
	end
	return if hit then hit.Position else at - Vector3.new(0, 2.9, 0)
end
local function aimed(character: Model, root: BasePart, aim: any, range: number): Vector3 -- the client only suggests a place: check it and put it on the floor
	local offset = root.CFrame.LookVector * 20
	if typeof(aim) == "Vector3" and aim.Magnitude < 1e5 then offset = aim - root.Position end -- also false for NaN
	offset *= Vector3.new(1, 0, 1)
	if offset.Magnitude > range then offset = offset.Unit * range end
	return floorAt(root.Position + offset)
end

local function ahead(character: Model, root: BasePart, look: Vector3, p: any): Vector3 -- the nearest enemy he looks at, or a place in front of him
	local best, place = p.reach + 1, floorAt(root.Position + look * p.ahead)
	eachTarget(CFrame.new(root.Position), Vector3.new(p.reach * 2, 24, p.reach * 2), { [character] = true }, function(_, _, other)
		local way = (other.Position - root.Position) * Vector3.new(1, 0, 1)
		if way.Magnitude < best and way.Magnitude > 1 and way.Unit:Dot(look) > 0.8 then best, place = way.Magnitude, floorAt(other.Position) end
	end)
	return place
end

local function releasePower(what: string): (Player, Model, string, any) -> ()
	return function(_, character, kind, aim)
		local root = readyRoot(character)
		if not root then return end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude < 0.01 then return end
		local origin = CFrame.lookAlong(root.Position, look.Unit)
		local data = Moves.powers[kind][what]
		if data.reach then origin = CFrame.lookAlong(ahead(character, root, look.Unit, data), look.Unit) end
		if what == "ult" then origin = CFrame.lookAlong(aimed(character, root, aim, Moves.ult.range), look.Unit) end
		remote:FireAllClients("power", character, kind, what, origin)
		POWERS[kind][what](character, root, origin, data)
	end
end

local OLDER: { [string]: (Player, Model, string, any) -> () } = { wave = releaseWave, rain = releaseRain, skill = releasePower("skill"), ult = releasePower("ult") }

local function solid(): RaycastParams -- the walls, not the people
	local params = RaycastParams.new()
	local people: { Instance } = {}
	for _, item in workspace:GetChildren() do if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then table.insert(people, item) end end
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, people
	return params
end

-- The powers of HeroData: this script lends them its rules, HeroPowers says what each of them does.
local playPower, burstDoubles, ride, dive, frost, nucleus, gale, stone, storm, dawn, fiend = Powers.bind({
	remote = remote, applyHit = applyHit, eachTarget = eachTarget, thaw = thaw, stun = stun, shield = shield, slow = slow, bind = bind, heal = heal, floorAt = floorAt,
	strike = strike, plays = Heroes.plays, pace = setSpeed,
	fresh = function(player: Player?) -- what he has just stolen may be used at once
		local state = player and states[player]
		if state then state.ready.stolen = 0 end
	end,
	missed = function(player: Player?, character: Model, kind: string, slot: string) -- nobody was there to be caught: he gets the power back
		local state = player and states[player]
		if not player or not state then return end
		local press = if modeOf(character) == kind then slot else "stolen"
		state.ready[press] = os.clock() + 0.7
		remote:FireClient(player, "missed", press)
	end,
	ownerOf = function(model: Model): Model? return masters[model] end,
	adopt = function(model: Model, owner: Model) masters[model] = owner end,
	forget = function(model: Model) masters[model] = nil end,
	solid = solid,
	drop = function(humanoid: Humanoid) shields[humanoid] = nil end,
	kill = function(target: Model, humanoid: Humanoid) -- an ultimate has got him. Bosses, immortals and whoever is safe right now stay alive
		if target:GetAttribute("Radius") or humanoid:GetAttribute("Immortal") or humanoid.Health <= 0 or (shields[humanoid] or 0) > os.clock() or away(humanoid) then return end
		humanoid:TakeDamage(humanoid.MaxHealth)
	end,
	armor = function(humanoid: Humanoid, factor: number, time: number) armors[humanoid] = { factor = factor, till = os.clock() + time } end,
	barrier = function(humanoid: Humanoid, left: number?, time: number?, touched: ((number) -> ())?, front: ((Model) -> boolean)?) -- without numbers: it is gone
		barriers[humanoid] = if left then { left = left, till = os.clock() + (time or 0), touched = touched or function() end, front = front } else nil
	end,
	weigh = function(humanoid: Humanoid, count: ((Model, number) -> ())?, over: ((Model, number) -> ())?) -- `count` hears of every blow until it is `over`
		local list = scales[humanoid] or {}
		scales[humanoid] = list
		if count then table.insert(list, count) end
		local i = over and table.find(list, over)
		if i then table.remove(list, i) end
		if #list == 0 then scales[humanoid] = nil end
	end,
	free = function(target: Model, humanoid: Humanoid, root: BasePart): boolean -- may a power take hold of them?
		return not (target:GetAttribute("Radius") or target:GetAttribute("Held") or target:GetAttribute("Caged") or root.Anchored and not (statuses[humanoid] and statuses[humanoid].frozen))
			and (shields[humanoid] or 0) <= os.clock() and not away(humanoid)
	end,
})
POWERS.dragon.ult = dive
local useGift = Gifts.bind({ -- the seventh button: whoever has begun his base anew has it (RebirthData)
	remote = remote, heal = heal, solid = solid,
	wall = function(humanoid: Humanoid) return barriers[humanoid] end,
	setWall = function(humanoid: Humanoid, wall: any) barriers[humanoid] = wall end,
})
crush = nucleus.crush
local function releaseNew(slot: string): (Player, Model, string, any) -> ()
	return function(player, character, kind, aim)
		local root = readyRoot(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then return end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude < 0.01 then return end
		local p = Heroes.list[kind].powers[slot]
		local at = if p.range > 0 then aimed(character, root, aim, p.range) else floorAt(root.Position + look.Unit * 8)
		local way = (at - root.Position) * Vector3.new(1, 0, 1)
		look = if p.range > 0 and way.Magnitude > 1 then way.Unit else look.Unit
		playPower({ player = player, character = character, humanoid = humanoid, root = root, kind = kind, slot = slot, origin = CFrame.lookAlong(root.Position, look), look = look, at = at })
	end
end

remote.OnServerEvent:Connect(function(player, action: any, aim: any, more: any)
	if action == "seen" then -- the film is over for him, or he has skipped it
		player:SetAttribute("Watching", nil)
		return
	end
	if action == "locked" then -- the others have to know how he dashes
		if player.Character then player.Character:SetAttribute("Locked", if aim == true then true else nil) end
		return
	end
	if player:GetAttribute("Watching") then return end
	local character = player.Character
	local press, loot = action, nil :: string? -- the button for the stolen power: from here on it is the button of the hero it was taken from
	if action == "stolen" then
		local kind, slot = Heroes.stolen(character)
		if not kind or not slot or not player:GetAttribute("Has_wave") or modeOf(character :: Model) ~= "void" then return end
		action, loot = slot, kind
	end
	if action == "fly" then -- where his dragon is and where he looks
		if character then ride.steer(character, aim, more) end
		return
	end
	if character and character:GetAttribute("Riding") then -- his hands are busy with the dragon; the same button lets him blow up
		if action == "five" then ride.burst(character) end
		return
	end
	if character and character:GetAttribute("Surfing") then -- on the wave he can only let it break
		if action == "wave" then frost.jump(character) end
		return
	end
	if character and character:GetAttribute("Winging") then -- in the air he can only dive
		if action == "four" then gale.dive(character, aim) end
		return
	end
	if character and character:GetAttribute("Burrowed") then -- under the ground he can only come out
		if action == "skill" then stone.surface(character) end
		return
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return end

	local now = os.clock()
	local state = states[player] or { kind = "normal", index = 0, last = 0, busyUntil = 0, ready = {} }
	states[player] = state
	if now < state.busyUntil then return end
	local rush = player:GetAttribute("Rush") == true -- from the owner of the game: nothing has to rest, the ultimate stays charged

	if action == "dash" then -- the player moves itself, the others only see it
		local way = if typeof(aim) == "Vector3" and aim.X == aim.X and aim.Z == aim.Z and math.abs(aim.X) + math.abs(aim.Z) < 3 then aim * Vector3.new(1, 0, 1) else Vector3.zero
		if way.Magnitude < 0.1 or character:GetAttribute("LostRightLeg") or character:GetAttribute("LostLeftLeg") or character:GetAttribute("Golem") then return end
		if not rush then -- as many as the player has, a little less strict than his own clock
			local first, latest = state.ready.dash or 0, state.ready.dashNext or 0
			if now < first then return end
			state.ready.dash, state.ready.dashNext = latest, now + Moves.dash.cooldown * 0.9
		end
		for _, other in Players:GetPlayers() do
			if other ~= player then remote:FireClient(other, "dash", character, modeOf(character), way.Unit) end
		end
		return
	end

	if action == "gift" then
		local root = readyRoot(character)
		if not root or player:GetAttribute("Entering") then return end
		if now < (state.ready.gift or 0) and not rush then return end
		local rest = useGift(player, character, humanoid, root, aim)
		if rest then state.ready.gift = now + rest * 0.95 else remote:FireClient(player, "giftBack") end
		return
	end

	if type(action) == "string" and MODES[action] then -- a hero of the menu: picked once for the whole visit, and only if nobody else on the server has him
		if now < (state.ready.mode or 0) or not Heroes.owns(player, action) and Heroes.lent(player) ~= action or Heroes.holder(action, player) then return end
		if player:GetAttribute("Hero") and not workspace:GetAttribute("FreeHeroes") and not (Heroes.list[action].shards and player:GetAttribute("Hero") ~= action) then return end -- who has just paid for the special hero need not come back for him
		if character:GetAttribute("Held") or character:GetAttribute("Caged") then return end -- FreeHeroes: copies for trying things out and tests, there the same one again gives the plain fighter
		state.ready.mode = now + 0.4
		local on = not CollectionService:HasTag(character, MODES[action])
		setHero(player, character, if on then action else nil)
		for _, slot in Heroes.SLOTS do state.ready[slot] = math.max(state.ready[slot] or 0, now + 0.6) end
		chosen[player] = if on then action else nil
		player:SetAttribute("Entering", nil)
		player:SetAttribute("Hero", if on then action else nil)
		return
	end

	if type(action) == "string" and table.find(Heroes.SLOTS, action) then
		if not loot and not player:GetAttribute("Has_" .. action) then return end -- bought in the tycoon
		local kind = loot or modeOf(character)
		if not Heroes.has(kind, action) then return end
		if action == "four" and kind == "dragon" and burstDoubles(character) then
			state.busyUntil = now + Moves.get("clone", 3).lock * TOLERANCE
			for _, other in Players:GetPlayers() do
				if other ~= player then remote:FireClient(other, "swing", character, 3, "clone") end
			end
			return
		end
		if action == "rain" and kind == "ice" and frost.throw(character, aim) then
			state.busyUntil = now + Moves.get("spear", 1).lock * TOLERANCE
			for _, other in Players:GetPlayers() do
				if other ~= player then remote:FireClient(other, "swing", character, 1, "spear") end
			end
			return
		end
		local function follow(index: number, own: string?) -- a second press has a movement of its own
			state.busyUntil = now + Moves.get(own or "storm", index).lock * TOLERANCE
			for _, other in Players:GetPlayers() do
				if other ~= player then remote:FireClient(other, "swing", character, index, own or "storm") end
			end
		end
		if action == "wave" and kind == "bolt" and character:GetAttribute("Rod") then -- the bolt comes down into the rod
			if storm.call(character) then follow(1) end
			return
		end
		if action == "rain" and kind == "bolt" and character:GetAttribute("Drums") then -- the next beat
			local n = storm.beat(character)
			if n then follow(n) end
			return
		end
		if kind == "light" then
			if action == "rain" and character:GetAttribute("Plumes") then -- the feathers fly home
				if dawn.recall(character) then follow(1, "dawn") end
				return
			elseif action == "skill" and character:GetAttribute("Lines") then -- the next line of his figure
				if dawn.dash(character, aim) then follow(2, "dawn") end
				return
			elseif action == "five" and character:GetAttribute("Glazed") then -- the glass flies apart
				if dawn.shatter(character) then follow(3, "dawn") end
				return
			end
		end
		if kind == "demon" then
			if action == "wave" and character:GetAttribute("Grip") then -- he throws whom he has got
				if fiend.throw(character) then follow(1, "fiend") end
				return
			elseif action == "rain" and character:GetAttribute("Heart") then -- his hand closes round the heart
				local left = fiend.squeeze(character)
				if left then follow(if left == 0 then 3 else 2, "fiend") end
				return
			elseif action == "skill" and character:GetAttribute("Gates") then -- back through the gates
				if fiend.back(character) then follow(4, "fiend") end
				return
			end
		end
		if now < (state.ready[press] or 0) and not rush or Heroes.waits(character, kind, action) then return end
		local number, cooldown = Heroes.move(kind, action)
		local move = Moves.get(kind, number)
		if action == "ult" then
			if (player:GetAttribute("Ult") or 0) < Moves.ult.need then return end
			if not rush then player:SetAttribute("Ult", 0) end
			shield(humanoid, move.lock) -- nothing interrupts an ultimate
		end
		if move.steady then steady[humanoid] = now + move.impact + 0.05 end
		state.ready[press] = now + cooldown * 0.95
		if Heroes.stealable(kind, action) then character:SetAttribute("LastPower", `{kind}_{action}`) end -- what the thief would take from him
		state.busyUntil = now + move.lock * TOLERANCE
		state.index = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then remote:FireClient(other, "swing", character, number, kind) end
		end
		task.delay(move.impact, if number >= Moves.POWERS then releaseNew(action) else OLDER[action], player, character, kind, aim)
		return
	end

	local since = now - state.last
	if state.index > 0 and since < Moves.get(state.kind, state.index).lock * TOLERANCE then return end
	local kind = modeOf(character)
	if kind ~= state.kind then state.index = 0 end -- a new character starts its own combo
	state.kind = kind
	state.index = if since > COMBO_RESET or state.index == Moves.COMBO then 1 else state.index + 1
	state.last = now

	local index = state.index
	for _, other in Players:GetPlayers() do
		if other ~= player then remote:FireClient(other, "swing", character, index, kind) end
	end
	local move = Moves.get(kind, index)
	for _, moment in move.hits or { move.impact } do
		task.delay(moment, function()
			if character:GetAttribute("Fiend") and readyRoot(character) and fiend.rake(character, index) then return end -- in his true form he strikes further
			strike(character, index, kind)
		end)
	end
	if character:GetAttribute("Golem") then task.delay(move.impact, stone.echo, character, index) end
end)

local function watch(player: Player)
	player:SetAttribute("Entering", true) -- until the first hero is picked
	player:GetAttributeChangedSignal("Hero"):Connect(function() -- TycoonServer has taken the hero away: everything begins again
		if player:GetAttribute("Hero") or not chosen[player] then return end
		chosen[player] = nil
		if player.Character then setHero(player, player.Character, nil) end
	end)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.UseJumpPower = false -- the place has it on, JumpHeight would do nothing
			humanoid.Died:Once(function() -- the powers go out with the hero; `chosen` brings them back after the respawn
				for _, tag in MODES do CollectionService:RemoveTag(character, tag) end
			end)
		end
		task.wait(0.8) -- let the body load on the clients first
		local kind = chosen[player]
		if kind and player.Character == character and modeOf(character) == "normal" and not (humanoid and humanoid.Health <= 0) then setHero(player, character, kind) end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do watch(player) end
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	chosen[player] = nil
end)

bossStrike.Event:Connect(function(boss: Model, character: Model, direction: Vector3, index: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid and root and humanoid.Health > 0 then applyHit(boss, character, humanoid, root, direction, index, "boss") end
end)

-- Training dummies -----------------------------------------------------------
type Dummy = { title: string?,  once: boolean?, sight: number?, health: number?, home: Vector3?, wanted: (() -> boolean)?, name: string, x: number, immortal: boolean, fights: boolean, color: Color3 }
local DUMMIES: { Dummy } = {
	{ name = "Бессмертный", title = "Тренер", x = -18, immortal = true, fights = true, color = Color3.fromRGB(205, 150, 40) },
	{ name = "Обычный", title = "Ученик", x = 0, immortal = false, fights = true, color = Color3.fromRGB(170, 50, 45) },
	{ name = "Мирный (бессмертный)", title = "Мишень", x = 26, immortal = true, fights = false, color = Color3.fromRGB(60, 150, 80) },
}
local SIGHT, LEASH, RANGE = 14, 18, 5.5 -- when it notices a player, how far from its place it follows, when it hits
local dummies: { [Model]: boolean } = {}
-- Two bodies inside each other each take the other for the ground and rise into the sky together. So bots are air to each other, and they keep apart.
local BOTS, APART, HIGH = "Bots", 5.5, 14 -- the group, the room each of them wants, how far above his place he can only have got by mistake
local Physics = game:GetService("PhysicsService")
Physics:RegisterCollisionGroup(BOTS)
Physics:CollisionGroupSetCollidable(BOTS, BOTS, false)
local function join(dummy: Model) -- also what is put on him later
	local function one(p: Instance) if p:IsA("BasePart") then p.CollisionGroup = BOTS end end
	for _, p in dummy:GetDescendants() do one(p) end
	dummy.DescendantAdded:Connect(one)
end
local function room(dummy: Model, root: BasePart): Vector3 -- the way out of the others
	local push = Vector3.zero
	for other in dummies do
		local his = if other ~= dummy and other.Parent == dummy.Parent then other:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not his then continue end
		local way = (root.Position - his.Position) * Vector3.new(1, 0, 1)
		local far = way.Magnitude
		if far >= APART or math.abs(root.Position.Y - his.Position.Y) > 12 then continue end
		if far < 0.1 then -- exactly in one place: each goes his own way
			local turn = (dummy:GetAttribute("Number") or 0) * 2.4
			way, far = Vector3.new(math.cos(turn), 0, math.sin(turn)), 1
		end
		push += way.Unit * (APART - math.min(far, APART))
	end
	return push
end

local function findPlayer(from: Vector3, home: Vector3, sight: number?): BasePart?
	local best, nearest = nil, sight or SIGHT
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not humanoid or not root or humanoid.Health <= 0 or (root.Position - home).Magnitude > (sight or LEASH) then continue end
		local distance = (root.Position - from).Magnitude
		if distance < nearest then best, nearest = root, distance end
	end
	return best
end

local function live(dummy: Model, humanoid: Humanoid, root: BasePart, info: Dummy, home: Vector3)
	local index, nextHit, aloft = 0, 0, 0
	while dummy.Parent and root.Parent and humanoid.Health > 0 do
		task.wait(0.1)
		if workspace:GetAttribute("Event") == "eclipse" and not info.once and not dummy:GetAttribute("Caged") then -- the giant needs the arena
			dummy.Parent = ServerStorage
			while workspace:GetAttribute("Event") == "eclipse" do task.wait(0.5) end
			if not root.Parent then return end -- his base was rebuilt meanwhile
			humanoid.Health = humanoid.MaxHealth
			root.AssemblyLinearVelocity = Vector3.zero
			dummy:PivotTo(CFrame.new(home) * CFrame.Angles(0, math.pi, 0))
			dummy.Parent = workspace
			root:SetNetworkOwner(nil)
		end
		local free = not root.Anchored and not humanoid.PlatformStand and readyRoot(dummy) ~= nil
		aloft = if free and root.Position.Y > home.Y + HIGH then aloft + 1 else 0 -- a power may lift him, but then he is not free
		if root.Position.Y < home.Y - 25 or aloft > 15 then -- fell off the map, or hangs in the sky
			aloft = 0
			root.AssemblyLinearVelocity = Vector3.zero
			dummy:PivotTo(CFrame.new(home))
		end
		if root.Anchored or humanoid.PlatformStand or not readyRoot(dummy) then
			nextHit = math.max(nextHit, os.clock() + 0.35) -- hit or frozen: needs a moment
			continue
		end
		local target = if info.fights then findPlayer(root.Position, home, info.sight) else nil
		local goal = if target then target.Position else home
		local way = (goal - root.Position) * Vector3.new(1, 0, 1)
		local out = room(dummy, root)
		if out.Magnitude > 0.8 then
			humanoid:MoveTo(root.Position + out.Unit * 4 + (if way.Magnitude > RANGE * 0.8 then way.Unit * 3 else Vector3.zero))
		elseif way.Magnitude > (if target then RANGE * 0.8 else 2) then
			humanoid:MoveTo(goal)
		else
			humanoid:MoveTo(root.Position)
		end
		if not target or way.Magnitude > RANGE or way.Magnitude < 0.1 or os.clock() < nextHit then continue end
		root.CFrame = CFrame.lookAlong(root.Position, way.Unit)
		index = index % Moves.COMBO + 1
		local move = Moves.get("dummy", index)
		nextHit = os.clock() + move.lock
		remote:FireAllClients("swing", dummy, index, "dummy")
		task.delay(move.impact, strike, dummy, index, "dummy", dummies)
	end
end

local function glare(dummy: Model) -- red eyes
	local head = dummy:FindFirstChild("Head") :: BasePart?
	if not head then return end
	for x = -1, 1, 2 do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Size, eye.Material, eye.Color = Vector3.new(0.3, 0.12, 0.08), Enum.Material.Neon, Color3.fromRGB(255, 50, 60)
		eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.CastShadow, eye.Massless = false, false, false, false, true
		eye.CFrame = head.CFrame * CFrame.new(x * 0.24, 0.1, -head.Size.Z / 2) * CFrame.Angles(0, 0, x * 0.35)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = head, eye
		weld.Parent = eye
		eye.Parent = dummy
	end
end

-- A figure of wood and straw in a sash of its colour, or it would be a bare doll of the engine. Who fights wears a hat and a headband, who only stands there carries a target.
local WOODEN, STRAW = Color3.fromRGB(150, 108, 70), Color3.fromRGB(222, 188, 112)
local function dress(dummy: Model, info: Dummy)
	for _, p in dummy:GetChildren() do if p:IsA("MeshPart") or p:IsA("Part") then p.Material = Enum.Material.Wood end end
	local function wear(on: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, round: boolean?)
		local limb = dummy:FindFirstChild(on) :: BasePart?
		if not limb then return end
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = "Gear", size, color, material
		if round then p.Shape = Enum.PartType.Cylinder end
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = limb.CFrame * at
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0, weld.Parent = limb, p, at, p
		p.Parent = dummy
	end
	local head, chest = dummy:FindFirstChild("Head") :: BasePart?, dummy:FindFirstChild("UpperTorso") :: BasePart?
	if not head or not chest then return end
	local h, t = head.Size, chest.Size
	local flat, cloth, straw = CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Fabric, Enum.Material.Grass
	wear("UpperTorso", Vector3.new(t.X * 1.06, 0.3, t.Z * 1.12), CFrame.new(0, -t.Y / 2 + 0.1, 0), info.color, cloth) -- the sash
	wear("UpperTorso", Vector3.new(0.34, t.Y * 1.2, t.Z * 1.1), CFrame.Angles(0, 0, 0.75), info.color:Lerp(Color3.new(), 0.25), cloth)
	for _, side in { "Left", "Right" } do
		local arm, leg = dummy:FindFirstChild(side .. "LowerArm") :: BasePart?, dummy:FindFirstChild(side .. "LowerLeg") :: BasePart?
		if arm then wear(arm.Name, Vector3.new(arm.Size.X * 1.18, 0.34, arm.Size.Z * 1.18), CFrame.new(0, -arm.Size.Y * 0.2, 0), STRAW, straw) end
		if leg then wear(leg.Name, Vector3.new(leg.Size.X * 1.18, 0.34, leg.Size.Z * 1.18), CFrame.new(0, leg.Size.Y * 0.2, 0), STRAW, straw) end
	end
	if info.fights then
		wear("Head", Vector3.new(h.X * 1.05, 0.24, h.Z * 1.05), CFrame.new(0, h.Y * 0.2, 0), info.color, cloth)
		for i = 0, 3 do wear("Head", Vector3.new(0.24, 2.9 - i * 0.72, 2.9 - i * 0.72), CFrame.new(0, h.Y * 0.42 + i * 0.22, 0) * flat, STRAW:Lerp(Color3.new(), i % 2 * 0.1), straw, true) end -- the hat
	else
		for i = 0, 2 do wear("UpperTorso", Vector3.new(0.1, 1.5 - i * 0.52, 1.5 - i * 0.52), CFrame.new(0, 0.05, -t.Z / 2 - 0.06 - i * 0.04) * CFrame.Angles(0, math.pi / 2, 0), if i == 1 then Color3.fromRGB(244, 238, 224) else Color3.fromRGB(204, 48, 44), Enum.Material.SmoothPlastic, true) end
	end
end

local count = 0
local function spawnDummy(info: Dummy): Model?
	if info.wanted and not info.wanted() then return nil end
	local home = info.home or Vector3.new(info.x, 4, workspace:GetAttribute("DummyRow") or -33) -- so far from the hill in the middle that he leaves its king alone. The attribute is for the tests
	local description = Instance.new("HumanoidDescription")
	local skin, cloth = if info.once then info.color else WOODEN, if info.once then info.color else WOODEN:Lerp(Color3.new(), 0.18)
	description.HeadColor, description.LeftArmColor, description.RightArmColor = skin, skin, skin
	description.TorsoColor, description.LeftLegColor, description.RightLegColor = cloth, cloth, cloth

	local dummy = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	dummy.Name = info.name
	dummy:SetAttribute("Peaceful", not info.fights)
	local humanoid = dummy:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = info.title or info.name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid:SetAttribute("Immortal", info.immortal)
	humanoid:SetAttribute("Speed", 11)
	if info.health then humanoid.MaxHealth, humanoid.Health = info.health, info.health end
	if info.once then glare(dummy) else dress(dummy, info) end
	setSpeed(humanoid)
	dummy:PivotTo(CFrame.new(home) * CFrame.Angles(0, math.pi, 0))
	dummy.Parent = workspace
	local root = dummy:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)
	count += 1
	dummy:SetAttribute("Number", count)
	join(dummy)
	dummies[dummy] = true
	CollectionService:AddTag(dummy, "Dummy")
	task.spawn(live, dummy, humanoid, root, info, home)

	local gone = false
	local function again()
		if gone then return end
		gone = true
		task.wait(if dummy:GetAttribute("Caged") then Moves.powers.atom.ult.vortex + 0.5 else 3) -- not into the middle of the cloud
		dummies[dummy] = nil
		dummy:Destroy()
		if not info.once then spawnDummy(info) end
	end
	humanoid.Died:Once(again)
	dummy.Destroying:Once(again)
	return dummy
end
local foe = Instance.new("BindableFunction") -- a shadow for the first minutes of a newcomer (TrialServer, TycoonServer): it does not come back
foe.Name = "Foe"
foe.OnInvoke = function(info: any): Model?
	return spawnDummy({ name = info.name, x = 0, immortal = false, fights = true, color = info.color, home = info.home, once = true, sight = info.sight, health = info.health })
end
foe.Parent = ServerStorage

for _, info in DUMMIES do task.spawn(spawnDummy, info) end
workspace.DescendantAdded:Connect(function(m) -- the training yard of a base (BaseShapes) has a dummy of its own
	if m.Name ~= "dojo" or not m:IsA("Model") or not m.Parent or m.Parent.Name ~= "Builds" then return end
	local yard = m:GetAttribute("Middle") :: Vector3
	local function wanted(): boolean return m:IsDescendantOf(workspace) end
	spawnDummy({ name = "Мой манекен", x = 0, immortal = false, fights = false, color = Color3.fromRGB(90, 96, 150), home = yard + Vector3.new(0, 3.5, 0), wanted = wanted })
	m.Destroying:Once(function()
		for dummy in dummies do
			local root = dummy:FindFirstChild("HumanoidRootPart") :: BasePart?
			if dummy.Name == "Мой манекен" and root and (root.Position - yard).Magnitude < 40 then dummy:Destroy() end
		end
	end)
end)
