-- Four-hit M1 combo: the server owns timing, hit detection, damage and knockback. Also spawns training dummies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local HITS = { -- lock: time until the next hit is allowed
	{ damage = 5, lock = 0.36, impact = 0.1, push = 10, lift = 0 },
	{ damage = 5, lock = 0.36, impact = 0.1, push = 10, lift = 0 },
	{ damage = 7, lock = 0.42, impact = 0.12, push = 10, lift = 8 },
	{ damage = 13, lock = 1.1, impact = 0.15, push = 65, lift = 32 },
}
local COMBO_RESET = 1.2
local TOLERANCE = 0.8 -- network jitter allowance on the lock time
local STUN = 0.55
local BOX_SIZE, BOX_OFFSET = Vector3.new(6, 6.5, 7), CFrame.new(0, 0, -4)

local remote = Instance.new("RemoteEvent")
remote.Name = "Combat"
remote.Parent = ReplicatedStorage

type State = { index: number, last: number }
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

local function strike(attacker: Player, character: Model, index: number)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local own = character:FindFirstChildOfClass("Humanoid")
	if not root or not own or own.Health <= 0 or character:GetAttribute("Stunned") then return end
	local hit = HITS[index]
	local heavy = index == #HITS

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local seen: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInBox(root.CFrame * BOX_OFFSET, BOX_SIZE, params) do
		local target = part:FindFirstAncestorOfClass("Model")
		local humanoid = target and target:FindFirstChildOfClass("Humanoid")
		local targetRoot = target and target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not target or seen[target] or not humanoid or not targetRoot or humanoid.Health <= 0 then continue end
		seen[target] = true

		local away = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
		local direction = if away.Magnitude > 0.1 then away.Unit else root.CFrame.LookVector
		local velocity = direction * hit.push + Vector3.new(0, hit.lift, 0)

		humanoid:TakeDamage(hit.damage)
		stun(target, humanoid, if heavy then 1 else STUN)
		remote:FireAllClients("hit", targetRoot.Position - direction * 0.8 + Vector3.new(0, 0.6, 0), index, attacker)

		local victim = Players:GetPlayerFromCharacter(target)
		if victim then
			remote:FireClient(victim, "push", velocity, heavy) -- players simulate their own character
		else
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
	end
end

remote.OnServerEvent:Connect(function(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return end

	local now = os.clock()
	local state = states[player] or { index = 0, last = 0 }
	states[player] = state
	local since = now - state.last
	if state.index > 0 and since < HITS[state.index].lock * TOLERANCE then return end
	state.index = if since > COMBO_RESET or state.index == #HITS then 1 else state.index + 1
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
