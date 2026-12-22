-- Four-hit M1 combo, different for every character: the server owns timing, hit detection, damage and knockback. Also spawns training dummies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local COMBO_RESET = Moves.COMBO_RESET
local rng = Random.new()
local TOLERANCE = 0.8 -- network jitter allowance on the lock time
local STUN = 0.55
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

-- Powers: fire burns, ice slows and freezes, the atom leaves charges, lightning builds up a shock.
type Status = { shock: number, burnTicks: number, cold: number?, frozen: number?, immuneUntil: number, charges: number, chargedAt: number, by: Player? }
local statuses: { [Humanoid]: Status } = {}

local function setSpeed(humanoid: Humanoid)
	local s = statuses[humanoid]
	humanoid.WalkSpeed = if s and s.frozen then 0 elseif stunToken[humanoid] then 3 elseif s and s.cold then Moves.cold.speed else humanoid:GetAttribute("Speed") or 16
end

-- An immortal dummy still shows the damage: an empty bar fills up again, and so does one left alone for a while.
local lastHurt: { [Humanoid]: number } = {}
local shields: { [Humanoid]: number } = {} -- no damage until this moment
local function hurt(humanoid: Humanoid, damage: number)
	if (shields[humanoid] or 0) > os.clock() then return end
	if not humanoid:GetAttribute("Immortal") then
		humanoid:TakeDamage(damage)
		return
	end
	local left, mark = humanoid.Health - damage, os.clock()
	humanoid.Health = if left < 1 then humanoid.MaxHealth else left
	lastHurt[humanoid] = mark
	task.delay(3, function()
		if lastHurt[humanoid] ~= mark then return end
		lastHurt[humanoid] = nil
		humanoid.Health = humanoid.MaxHealth
	end)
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

local function statusOf(target: Model, humanoid: Humanoid): Status
	local old = statuses[humanoid]
	if old then return old end
	local new: Status = { shock = 0, burnTicks = 0, cold = nil, frozen = nil, immuneUntil = 0, charges = 0, chargedAt = 0, by = nil }
	statuses[humanoid] = new
	humanoid.Died:Once(function()
		local winner = new.by
		if winner and not target:GetAttribute("Boss") then winner:SetAttribute("Kills", (winner:GetAttribute("Kills") or 0) + 1) end -- the tycoon pays for it
		thaw(target, humanoid, false)
		if new.charges > 0 then remote:FireAllClients("status", target, "charge", 0) end
		if new.cold then remote:FireAllClients("status", target, "cold", false) end
		new.charges, new.cold = 0, nil -- a running burn ends by itself
	end)
	humanoid.Destroying:Once(function()
		statuses[humanoid] = nil
		stunToken[humanoid] = nil
	end)
	return new
end

local function credit(target: Model, by: Player?, damage: number) -- the boss pays everyone who really fought it
	if not by or not target:GetAttribute("Boss") then return end
	local name = "Dmg_" .. by.UserId
	target:SetAttribute(name, (target:GetAttribute(name) or 0) + damage)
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
			hurt(humanoid, Moves.burn.damage)
			credit(target, s.by, Moves.burn.damage)
			remote:FireAllClients("tick", target, Moves.burn.damage)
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

local discharge: (Model, Model, Vector3) -> ()

local function applyHit(attacker: Model, target: Model, humanoid: Humanoid, targetRoot: BasePart, direction: Vector3, index: number, kind: string)
	if (shields[humanoid] or 0) > os.clock() then return end
	local hit = Moves.get(kind, index)
	local heavy = hit.heavy == true
	local velocity = direction * hit.push + Vector3.new(0, hit.lift, 0)

	local s = statusOf(target, humanoid)
	s.by = Players:GetPlayerFromCharacter(attacker)
	local damage = hit.damage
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

	hurt(humanoid, damage)
	credit(target, s.by, damage)
	if index < Moves.ULT then fillUlt(attacker, damage) end
	local wide = target:GetAttribute("Radius") -- only the boss has one: it cannot be stunned, frozen or thrown
	local point = targetRoot.Position - direction * 0.8 + Vector3.new(0, 0.6, 0)
	if wide then -- show the hit on its skin, on the side of the attacker
		local from = attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
		local side = if from then (from.Position - targetRoot.Position) * Vector3.new(1, 0, 1) else Vector3.zero
		if from and side.Magnitude > 0.1 then point = Vector3.new(targetRoot.Position.X, from.Position.Y + 1, targetRoot.Position.Z) + side.Unit * wide end
	else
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
		elseif kind == "storm" then
			s.shock += 1
			if s.shock >= Moves.shock.every then
				s.shock = 0
				discharge(attacker, target, point)
			end
		elseif kind == "ice" and not wide then
			chill(target, humanoid, s)
			if heavy and not broken and (index == Moves.ULT or os.clock() > s.immuneUntil) then
				freeze(target, humanoid, targetRoot, s)
				return -- stands still in the block instead of flying away
			end
		end
	end

	if wide then return end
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
	for _, part in workspace:GetPartBoundsInBox(box, size) do
		local target = part:FindFirstAncestorOfClass("Model")
		local humanoid = target and target:FindFirstChildOfClass("Humanoid")
		local targetRoot = target and target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not target or seen[target] or not humanoid or not targetRoot or humanoid.Health <= 0 then continue end
		seen[target] = true
		found(target, humanoid, targetRoot)
	end
end

-- The bolt of the lightning character: hits the victim and jumps on to the nearest others.
function discharge(attacker: Model, first: Model, point: Vector3)
	local by = Players:GetPlayerFromCharacter(attacker)
	local power = Moves.shock
	local near: { { model: Model, humanoid: Humanoid, root: BasePart, far: number } } = {}
	eachTarget(CFrame.new(point), Vector3.new(2, 1.2, 2) * power.range, { [attacker] = true }, function(target, humanoid, root)
		local far = if target == first then -1 else (root.Position - point).Magnitude
		if far <= power.range then table.insert(near, { model = target, humanoid = humanoid, root = root, far = far }) end
	end)
	table.sort(near, function(a, b) return a.far < b.far end)
	local points = {}
	for i, t in near do
		if i > power.jumps + 1 then break end
		if (shields[t.humanoid] or 0) > os.clock() then continue end
		statusOf(t.model, t.humanoid).by = by
		hurt(t.humanoid, power.damage)
		credit(t.model, by, power.damage)
		table.insert(points, if t.model == first then point else t.root.Position)
	end
	if #points > 0 then remote:FireAllClients("shock", points, power.damage) end
end

local MODES: { [string]: string } = { dragon = "DragonArms", ice = "IceMode", atom = "AtomMode", storm = "StormMode" }
local chosen: { [Player]: string } = {} -- the picked character survives a respawn
local function modeOf(character: Model): string
	for mode, tag in MODES do
		if CollectionService:HasTag(character, tag) then return mode end
	end
	return "normal"
end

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

local function releaseWave(attacker: Player, character: Model)
	local root = readyRoot(character)
	if not root then return end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return end
	local origin = CFrame.lookAlong(root.Position, look.Unit)
	local kind = modeOf(character)
	remote:FireAllClients("wave", origin, character, attacker)

	local w = Moves.wave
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
local function releaseRain(_: Player, character: Model)
	local root = readyRoot(character)
	if not root then return end
	local rain, mode = Moves.rain, modeOf(character)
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
			local out = (ground - center) * Vector3.new(0.45, 0, 0.45)
			remote:FireAllClients("ray", ground, if final then Vector3.zero else out, scale, mode)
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

local POWERS: { [string]: { [string]: (Model, BasePart, CFrame, any) -> () } } = {
	dragon = {
		skill = function(character, _, origin, p) -- a tornado rolls forward and carries everyone along
			for i = 1, p.ticks do
				local center = origin * Vector3.new(0, 0, -(p.ahead + p.length * i / p.ticks))
				area(character, center, p.radius, Moves.SKILL, "dragon", inward(center, 5))
				task.wait(p.time / p.ticks)
			end
			local last = origin * Vector3.new(0, 0, -(p.ahead + p.length))
			area(character, last, p.radius * 1.4, Moves.SKILL_END, "dragon", outward(last))
		end,
		ult = function(character, _, origin, p)
			for _ = 1, p.ticks do
				area(character, origin.Position, p.radius, Moves.ULT, "dragon", inward(origin.Position, 10))
				task.wait(p.time / p.ticks)
			end
			area(character, origin.Position, p.radius * 1.2, Moves.ULT_END, "dragon", outward(origin.Position))
		end,
	},
	ice = {
		skill = function(character, root, _, p)
			local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
			shield(humanoid, p.time)
			task.wait(p.time)
			if humanoid.Health <= 0 or not root.Parent then return end
			area(character, root.Position, p.radius, Moves.SKILL_END, "ice", outward(root.Position))
		end,
		ult = function(character, _, origin, p)
			area(character, origin.Position, p.radius, Moves.ULT, "ice", outward(origin.Position))
			task.wait(p.time)
			area(character, origin.Position, p.radius * 1.1, Moves.ULT_END, "ice", outward(origin.Position))
		end,
	},
	atom = {
		skill = function(character, _, origin, p)
			local center = origin * Vector3.new(0, 0, -p.ahead)
			for _ = 1, p.ticks do
				area(character, center, p.radius, Moves.SKILL, "atom", inward(center, 11))
				task.wait(p.time / p.ticks)
			end
			area(character, center, p.radius * 0.7, Moves.SKILL_END, "atom", outward(center))
		end,
		ult = function(character, _, origin, p)
			task.wait(p.time)
			area(character, origin.Position, p.radius, Moves.ULT_END, "atom", outward(origin.Position))
		end,
	},
	storm = {
		skill = function(character, _, origin, p) -- the caster flies through everyone, then the thunder follows
			local reach = p.reach
			local size = Vector3.new(p.width, 10, reach + 5)
			local function sweep(index: number)
				eachTarget(origin * CFrame.new(0, 1, -reach / 2), size, { [character] = true }, function(target, humanoid, root)
					applyHit(character, target, humanoid, root, origin.LookVector, index, "storm")
				end)
			end
			sweep(Moves.SKILL)
			task.wait(p.time)
			sweep(Moves.SKILL_END)
		end,
		ult = function(character, _, origin, p)
			for _ = 1, p.ticks do
				area(character, origin.Position, p.radius, Moves.ULT, "storm", inward(origin.Position, 10))
				task.wait(p.time / p.ticks)
			end
			area(character, origin.Position, p.radius * 1.15, Moves.ULT_END, "storm", outward(origin.Position))
		end,
	},
}
local function clearWay(origin: CFrame, length: number): number -- how far the lightning flight can go before a wall or the boss
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") and not item:GetAttribute("Boss") then table.insert(ignore, item) end
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = workspace:Raycast(origin.Position, origin.LookVector * (length + 3), params)
	return if hit then math.clamp(hit.Distance - 3, 0, length) else length
end
local function aimed(character: Model, root: BasePart, aim: any): Vector3 -- the client only suggests a place: check it and put it on the floor
	local offset = root.CFrame.LookVector * 20
	if typeof(aim) == "Vector3" and aim.Magnitude < 1e5 then offset = aim - root.Position end -- also false for NaN
	offset *= Vector3.new(1, 0, 1)
	if offset.Magnitude > Moves.ult.range then offset = offset.Unit * Moves.ult.range end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then table.insert(ignore, item) end
	end
	params.FilterDescendantsInstances = ignore
	local at = root.Position + offset
	local hit = workspace:Raycast(at + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), params)
	return if hit then hit.Position else at - Vector3.new(0, 2.9, 0)
end

local function releasePower(what: string): (Player, Model, string, any) -> ()
	return function(_, character, kind, aim)
		local root = readyRoot(character)
		if not root then return end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude < 0.01 then return end
		local origin = CFrame.lookAlong(root.Position, look.Unit)
		local data = Moves.powers[kind][what]
		if what == "ult" then origin = CFrame.lookAlong(aimed(character, root, aim), look.Unit) end
		if kind == "storm" and what == "skill" then
			data = table.clone(data)
			data.reach = clearWay(origin, data.length)
		end
		remote:FireAllClients("power", character, kind, what, origin, data.reach)
		POWERS[kind][what](character, root, origin, data)
	end
end

local ABILITIES: { [string]: any } = {
	wave = { index = Moves.WAVE, cooldown = Moves.wave.cooldown, release = releaseWave },
	rain = { index = Moves.RAIN, cooldown = Moves.rain.cooldown, release = releaseRain },
	skill = { index = Moves.SKILL, cooldown = Moves.skill.cooldown, release = releasePower("skill"), hero = true },
	ult = { index = Moves.ULT, cooldown = Moves.ult.cooldown, release = releasePower("ult"), hero = true },
}

remote.OnServerEvent:Connect(function(player, action: any, aim: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return end

	local now = os.clock()
	local state = states[player] or { kind = "normal", index = 0, last = 0, busyUntil = 0, ready = {} }
	states[player] = state
	if now < state.busyUntil then return end

	if action == "dash" then -- the player moves itself, the others only see it
		if now < (state.ready.dash or 0) then return end
		state.ready.dash = now + Moves.dash.cooldown * 0.9
		for _, other in Players:GetPlayers() do
			if other ~= player then remote:FireClient(other, "dash", character, modeOf(character)) end
		end
		return
	end

	local mode = if type(action) == "string" then MODES[action] else nil
	if mode then -- character icons: pick one, or tap the same one again for the plain fighter
		if action == "storm" and not player:GetAttribute("Has_storm") then return end -- opened with shards of the boss
		if now < (state.ready.mode or 0) then return end
		state.ready.mode = now + 0.4
		local on = not CollectionService:HasTag(character, mode)
		for _, tag in MODES do CollectionService:RemoveTag(character, tag) end
		if on then CollectionService:AddTag(character, mode) end
		chosen[player] = if on then mode else nil
		player:SetAttribute("Hero", if on then action else nil)
		return
	end

	local ability = if type(action) == "string" then ABILITIES[action] else nil
	if ability then
		if not player:GetAttribute("Has_" .. action) then return end -- bought in the tycoon
		if now < (state.ready[action] or 0) then return end
		local kind = modeOf(character)
		if ability.hero and kind == "normal" then return end
		local move = Moves.get(kind, ability.index)
		if action == "ult" then
			if (player:GetAttribute("Ult") or 0) < Moves.ult.need then return end
			player:SetAttribute("Ult", 0)
			shield(humanoid, move.lock) -- nothing interrupts an ultimate
		end
		state.ready[action] = now + ability.cooldown * 0.95
		state.busyUntil = now + move.lock * TOLERANCE
		state.index = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then remote:FireClient(other, "swing", character, ability.index, kind) end
		end
		task.delay(move.impact, ability.release, player, character, kind, aim)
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
		task.delay(moment, strike, character, index, kind)
	end
end)

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.wait(0.8) -- let the body load on the clients first
		local mode = chosen[player]
		if mode and player.Character == character and modeOf(character) == "normal" then CollectionService:AddTag(character, mode) end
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
type Dummy = { name: string, x: number, immortal: boolean, fights: boolean, color: Color3 }
local DUMMIES: { Dummy } = {
	{ name = "Бессмертный", x = -18, immortal = true, fights = true, color = Color3.fromRGB(205, 150, 40) },
	{ name = "Обычный", x = 0, immortal = false, fights = true, color = Color3.fromRGB(170, 50, 45) },
	{ name = "Мирный (бессмертный)", x = 26, immortal = true, fights = false, color = Color3.fromRGB(60, 150, 80) },
}
local SIGHT, LEASH, RANGE = 14, 18, 5.5 -- when it notices a player, how far from its place it follows, when it hits
local dummies: { [Model]: boolean } = {}

local function findPlayer(from: Vector3, home: Vector3): BasePart?
	local best, nearest = nil, SIGHT
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not humanoid or not root or humanoid.Health <= 0 or (root.Position - home).Magnitude > LEASH then continue end
		local distance = (root.Position - from).Magnitude
		if distance < nearest then best, nearest = root, distance end
	end
	return best
end

local function live(dummy: Model, humanoid: Humanoid, root: BasePart, info: Dummy, home: Vector3)
	local index, nextHit = 0, 0
	while dummy.Parent and root.Parent and humanoid.Health > 0 do
		task.wait(0.1)
		if root.Position.Y < home.Y - 25 then -- fell off the map
			root.AssemblyLinearVelocity = Vector3.zero
			dummy:PivotTo(CFrame.new(home))
		end
		if root.Anchored or humanoid.PlatformStand or not readyRoot(dummy) then
			nextHit = math.max(nextHit, os.clock() + 0.35) -- hit or frozen: needs a moment
			continue
		end
		local target = if info.fights then findPlayer(root.Position, home) else nil
		local goal = if target then target.Position else home
		local way = (goal - root.Position) * Vector3.new(1, 0, 1)
		if way.Magnitude > (if target then RANGE * 0.8 else 2) then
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

local function spawnDummy(info: Dummy)
	local home = Vector3.new(info.x, 4, -22)
	local description = Instance.new("HumanoidDescription")
	local skin, cloth = Color3.fromRGB(214, 170, 120), info.color
	description.HeadColor, description.LeftArmColor, description.RightArmColor = skin, skin, skin
	description.TorsoColor, description.LeftLegColor, description.RightLegColor = cloth, cloth, cloth

	local dummy = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	dummy.Name = info.name
	dummy:SetAttribute("Peaceful", not info.fights)
	local humanoid = dummy:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = info.name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid:SetAttribute("Immortal", info.immortal)
	humanoid:SetAttribute("Speed", 11)
	setSpeed(humanoid)
	dummy:PivotTo(CFrame.new(home) * CFrame.Angles(0, math.pi, 0))
	dummy.Parent = workspace
	local root = dummy:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)
	dummies[dummy] = true
	CollectionService:AddTag(dummy, "Dummy")
	task.spawn(live, dummy, humanoid, root, info, home)

	local gone = false
	local function again()
		if gone then return end
		gone = true
		task.wait(3)
		dummies[dummy] = nil
		dummy:Destroy()
		spawnDummy(info)
	end
	humanoid.Died:Once(again)
	dummy.Destroying:Once(again)
end

for _, info in DUMMIES do task.spawn(spawnDummy, info) end
