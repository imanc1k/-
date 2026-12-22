-- Four-hit M1 combo: the server owns timing, hit detection, damage and knockback. Also spawns training dummies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local HITS = Moves.list
local COMBO_RESET = Moves.COMBO_RESET
local rng = Random.new()
local TOLERANCE = 0.8 -- network jitter allowance on the lock time
local STUN = 0.55
local BOX_SIZE, BOX_OFFSET = Vector3.new(7, 7.5, 8), CFrame.new(0, 0.5, -4)

local remote = Instance.new("RemoteEvent")
remote.Name = "Combat"
remote.Parent = ReplicatedStorage

type State = { index: number, last: number, busyUntil: number, ready: { [string]: number } }
local states: { [Player]: State } = {}
local stunToken: { [Humanoid]: number } = {}

local function stun(character: Model, humanoid: Humanoid, duration: number)
	local token = (stunToken[humanoid] or 0) + 1
	stunToken[humanoid] = token
	character:SetAttribute("Stunned", true)
	humanoid.WalkSpeed = 3
	task.delay(duration, function()
		if stunToken[humanoid] ~= token then return end
		stunToken[humanoid] = nil
		character:SetAttribute("Stunned", nil)
		humanoid.WalkSpeed = 16
	end)
end

local function applyHit(attacker: Player, target: Model, humanoid: Humanoid, targetRoot: BasePart, direction: Vector3, index: number)
	local hit = HITS[index]
	local heavy = hit.heavy == true
	local velocity = direction * hit.push + Vector3.new(0, hit.lift, 0)

	humanoid:TakeDamage(hit.damage)
	stun(target, humanoid, if heavy then 1 else STUN)
	remote:FireAllClients("hit", {
		target = target,
		position = targetRoot.Position - direction * 0.8 + Vector3.new(0, 0.6, 0),
		direction = direction,
		index = index,
		attacker = attacker,
		damage = hit.damage,
	})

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

local function readyRoot(character: Model): BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return nil end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function strike(attacker: Player, character: Model, index: number)
	local root = readyRoot(character)
	if not root then return end
	eachTarget(root.CFrame * BOX_OFFSET, BOX_SIZE, { [character] = true }, function(target, humanoid, targetRoot)
		local away = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
		local direction = if away.Magnitude > 0.1 then away.Unit else root.CFrame.LookVector
		applyHit(attacker, target, humanoid, targetRoot, direction, index)
	end)
end

local function releaseWave(attacker: Player, character: Model)
	local root = readyRoot(character)
	if not root then return end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return end
	local origin = CFrame.lookAlong(root.Position, look.Unit)
	remote:FireAllClients("wave", origin, character, attacker)

	local w = Moves.wave
	local stepLength = w.length / w.steps
	local seen: { [Model]: boolean } = { [character] = true }
	for i = 1, w.steps do
		local width = w.startWidth + (w.endWidth - w.startWidth) * i / w.steps
		local height = math.max(width, 9)
		local box = origin * CFrame.new(0, height / 2 - 4, -(i - 0.5) * stepLength - 1)
		eachTarget(box, Vector3.new(width, height, stepLength + 2), seen, function(target, humanoid, targetRoot)
			applyHit(attacker, target, humanoid, targetRoot, look.Unit, Moves.WAVE)
		end)
		task.wait(w.stepTime)
	end
end

local MODES: { [string]: string } = { dragon = "DragonArms", ice = "IceMode", atom = "AtomMode" }
local chosen: { [Player]: string } = {} -- the picked character survives a respawn
local function modeOf(character: Model): string
	for mode, tag in MODES do
		if CollectionService:HasTag(character, tag) then return mode end
	end
	return "normal"
end

-- Barrage of light rays ahead of the caster; every other ray aims at an enemy, the last one is huge.
local function releaseRain(attacker: Player, character: Model)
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
				table.insert(enemies, targetRoot.Position)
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
					applyHit(attacker, target, humanoid, targetRoot, direction, if final then Moves.RAIN_FINAL else Moves.RAIN)
				end)
			end)
		end
		task.wait(rain.interval)
	end
end

local ABILITIES: { [string]: any } = {
	wave = { index = Moves.WAVE, cooldown = Moves.wave.cooldown, release = releaseWave },
	rain = { index = Moves.RAIN, cooldown = Moves.rain.cooldown, release = releaseRain },
}

remote.OnServerEvent:Connect(function(player, action: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return end

	local now = os.clock()
	local state = states[player] or { index = 0, last = 0, busyUntil = 0, ready = {} }
	states[player] = state
	if now < state.busyUntil then return end

	local mode = if type(action) == "string" then MODES[action] else nil
	if mode then -- character icons: pick one, or tap the same one again for the plain fighter
		if now < (state.ready.mode or 0) then return end
		state.ready.mode = now + 0.4
		local on = not CollectionService:HasTag(character, mode)
		for _, tag in MODES do CollectionService:RemoveTag(character, tag) end
		if on then CollectionService:AddTag(character, mode) end
		chosen[player] = if on then mode else nil
		return
	end

	local ability = if type(action) == "string" then ABILITIES[action] else nil
	if ability then
		if now < (state.ready[action] or 0) then return end
		local move = HITS[ability.index]
		state.ready[action] = now + ability.cooldown * 0.95
		state.busyUntil = now + move.lock * TOLERANCE
		state.index = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then remote:FireClient(other, "swing", character, ability.index) end
		end
		task.delay(move.impact, ability.release, player, character)
		return
	end

	local since = now - state.last
	if state.index > 0 and since < HITS[state.index].lock * TOLERANCE then return end
	state.index = if since > COMBO_RESET or state.index == Moves.COMBO then 1 else state.index + 1
	state.last = now

	local index = state.index
	for _, other in Players:GetPlayers() do
		if other ~= player then remote:FireClient(other, "swing", character, index) end
	end
	task.delay(HITS[index].impact, strike, player, character, index)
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

-- Training dummies -----------------------------------------------------------
local function spawnDummy(position: Vector3)
	local description = Instance.new("HumanoidDescription")
	local skin, cloth = Color3.fromRGB(214, 170, 120), Color3.fromRGB(150, 60, 55)
	description.HeadColor, description.LeftArmColor, description.RightArmColor = skin, skin, skin
	description.TorsoColor, description.LeftLegColor, description.RightLegColor = cloth, cloth, cloth

	local dummy = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	dummy.Name = "Манекен"
	local humanoid = dummy:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = "Манекен"
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	dummy:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.pi, 0))
	dummy.Parent = workspace
	local root = dummy:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)

	humanoid.Died:Once(function()
		task.wait(3)
		dummy:Destroy()
		spawnDummy(position)
	end)
end

for _, x in { -10, 0, 10 } do
	task.spawn(spawnDummy, Vector3.new(x, 4, -22))
end
