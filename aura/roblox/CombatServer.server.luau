-- Four-hit M1 combo: the server owns timing, hit detection, damage and knockback. Also spawns training dummies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local HITS = Moves.list
local COMBO_RESET = Moves.COMBO_RESET
local TOLERANCE = 0.8 -- network jitter allowance on the lock time
local STUN = 0.55
local BOX_SIZE, BOX_OFFSET = Vector3.new(7, 7.5, 8), CFrame.new(0, 0.5, -4)

local remote = Instance.new("RemoteEvent")
remote.Name = "Combat"
remote.Parent = ReplicatedStorage

type State = { index: number, last: number, busyUntil: number, waveReady: number }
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
	local heavy = index >= Moves.COMBO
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

remote.OnServerEvent:Connect(function(player, action: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return end

	local now = os.clock()
	local state = states[player] or { index = 0, last = 0, busyUntil = 0, waveReady = 0 }
	states[player] = state
	if now < state.busyUntil then return end

	if action == "wave" then
		if now < state.waveReady then return end
		local move = HITS[Moves.WAVE]
		state.waveReady = now + Moves.wave.cooldown * 0.95
		state.busyUntil = now + move.lock * TOLERANCE
		state.index = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then remote:FireClient(other, "swing", character, Moves.WAVE) end
		end
		task.delay(move.impact, releaseWave, player, character)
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

Players.PlayerRemoving:Connect(function(player) states[player] = nil end)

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
