-- Input, procedural punch/kick animation and hit effects for the four-hit combo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent

local LOCKS = { 0.36, 0.36, 0.42, 1.1 } -- keep in step with CombatServer
local COMBO_RESET = 1.2
local SPARK, RING, ENERGY = "rbxassetid://__SPARK__", "rbxassetid://__RING__", "rbxassetid://__ENERGY__"
local HIT_SOUND, SWING_SOUND = "rbxassetid://__HITSOUND__", "rbxasset://sounds/swordslash.wav"
local BLUE = Color3.fromRGB(90, 170, 255)

task.spawn(function() -- avoid invisible effects on the first hit
	local list: { Instance } = {}
	for _, id in { SPARK, RING, ENERGY } do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	local s = Instance.new("Sound")
	s.SoundId = HIT_SOUND
	table.insert(list, s)
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

-- Animation ------------------------------------------------------------------
-- Poses are degrees (pitch, yaw, roll). Shoulder/hip pitch + is forward, elbow + bends, knee - bends.
local v = Vector3.new
type Pose = { [string]: Vector3 }
type Move = { windup: Pose, strike: Pose, limb: string, duration: number }
local MOVES: { Move } = {
	{ -- right straight
		windup = { RS = v(-25, 0, 0), RE = v(110, 0, 0), LS = v(50, 0, 0), LE = v(90, 0, 0), W = v(0, -30, 0) },
		strike = { RS = v(90, -32, 0), RE = v(4, 0, 0), LS = v(30, 0, 0), LE = v(105, 0, 0), W = v(-5, 38, 0) },
		limb = "R", duration = 0.36,
	},
	{ -- left straight
		windup = { LS = v(-25, 0, 0), LE = v(110, 0, 0), RS = v(50, 0, 0), RE = v(90, 0, 0), W = v(0, 30, 0) },
		strike = { LS = v(90, 32, 0), LE = v(4, 0, 0), RS = v(30, 0, 0), RE = v(105, 0, 0), W = v(-5, -38, 0) },
		limb = "L", duration = 0.36,
	},
	{ -- right uppercut
		windup = { RS = v(-15, 0, 0), RE = v(85, 0, 0), LS = v(45, 0, 0), LE = v(95, 0, 0), W = v(-18, -35, 0) },
		strike = { RS = v(140, -20, 0), RE = v(45, 0, 0), LS = v(10, 0, 0), LE = v(80, 0, 0), W = v(12, 30, 0) },
		limb = "R", duration = 0.42,
	},
	{ -- finishing kick
		windup = { RH = v(40, 0, 0), RK = v(-100, 0, 0), LS = v(45, 0, 0), LE = v(80, 0, 0), RS = v(20, 0, 0), RE = v(80, 0, 0), W = v(-8, 0, 0) },
		strike = { RH = v(98, 0, 0), RK = v(-3, 0, 0), LS = v(55, 0, 0), LE = v(60, 0, 0), RS = v(-35, 0, 0), RE = v(30, 0, 0), W = v(18, 0, 0) },
		limb = "F", duration = 0.55,
	},
}
local R15 = { RS = "RightShoulder", RE = "RightElbow", LS = "LeftShoulder", LE = "LeftElbow", W = "Waist", RH = "RightHip", RK = "RightKnee" }
local R6 = { RS = "Right Shoulder", LS = "Left Shoulder", W = "RootJoint", RH = "Right Hip" }
local LIMBS = { R = { "RightHand", "Right Arm" }, L = { "LeftHand", "Left Arm" }, F = { "RightFoot", "Right Leg" } }

local function toCFrame(key: string, r6: boolean, d: Vector3): CFrame
	if r6 then -- R6 joints swing around their own Z axis
		local angle = if key == "W" then d.Y elseif key == "LS" then -d.X else d.X
		return CFrame.Angles(0, 0, math.rad(angle))
	end
	return CFrame.fromOrientation(math.rad(d.X), math.rad(d.Y), math.rad(d.Z))
end

type Playing = { start: number, move: Move, r6: boolean, joints: { [string]: any } }
local playing: { [Model]: Playing } = {}

local function playSound(parent: Instance, id: string, volume: number, speed: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMaxDistance = 90
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 3)
end

local function addTrail(limb: BasePart, duration: number)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0.45, 0), Vector3.new(0, -0.45, 0)
	a.Parent, b.Parent = limb, limb
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), BLUE)
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.16
	trail.FaceCamera = true
	trail.Parent = limb
	task.delay(duration * 0.7, function() trail.Enabled = false end)
	for _, item in { a, b, trail } :: { Instance } do Debris:AddItem(item, duration + 0.4) end
end

local function swing(character: Model, index: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local move = MOVES[index]
	if not humanoid or not root or not move then return end
	local r6 = humanoid.RigType == Enum.HumanoidRigType.R6
	local joints: { [string]: any } = {}
	for key, name in (if r6 then R6 else R15) :: { [string]: string } do
		for _, d in character:GetDescendants() do
			if d.Name == name and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then
				joints[key] = d
				break
			end
		end
	end
	playing[character] = { start = os.clock(), move = move, r6 = r6, joints = joints }
	local names = LIMBS[move.limb]
	local limb = character:FindFirstChild(names[1]) or character:FindFirstChild(names[2])
	if limb and limb:IsA("BasePart") then addTrail(limb, move.duration) end
	playSound(root, SWING_SOUND, 0.35, if index == 4 then 0.8 else 1.1 + index * 0.1)
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- PreSimulation runs after the Animator, so this layers the attack over walking/idle.
RunService.PreSimulation:Connect(function()
	for character, p in playing do
		local t = (os.clock() - p.start) / p.move.duration
		if t >= 1 or not character.Parent then
			playing[character] = nil
			continue
		end
		local weight = smooth(0, 0.12, t) * (1 - smooth(0.62, 1, t))
		local reach = smooth(0.15, 0.36, t)
		for key, joint in p.joints do
			local from, to = p.move.windup[key], p.move.strike[key]
			if from and to then
				local pose = toCFrame(key, p.r6, from):Lerp(toCFrame(key, p.r6, to), reach)
				joint.Transform = joint.Transform:Lerp(pose, weight)
			end
		end
	end
end)

-- Hit effects ----------------------------------------------------------------
local shakeUntil, shakePower = 0, 0

local function hitEffect(position: Vector3, index: number)
	local heavy = index == 4
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Position = position
	part.Parent = workspace

	local function burst(count: number, props: { [string]: any })
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.LightEmission = 1
		e.LightInfluence = 0
		for key, value in props do
			(e :: any)[key] = value
		end
		e.Parent = part
		e:Emit(count)
	end
	burst(if heavy then 40 else 14, {
		Texture = SPARK,
		Lifetime = NumberRange.new(0.2, 0.5),
		Speed = if heavy then NumberRange.new(18, 40) else NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 5,
		Size = NumberSequence.new(if heavy then 1.3 else 0.8, 0),
		Brightness = 3,
	})
	burst(1, {
		Texture = RING,
		Lifetime = NumberRange.new(if heavy then 0.4 else 0.22),
		Speed = NumberRange.new(0),
		Size = NumberSequence.new(0.5, if heavy then 13 else 5),
		Transparency = NumberSequence.new(0, 1),
		Brightness = 3,
		ZOffset = 1,
	})
	burst(if heavy then 4 else 1, {
		Texture = ENERGY,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(0.25, 0.4),
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(if heavy then 7 else 3.5),
		Transparency = NumberSequence.new(0, 1),
		Brightness = 3,
		ZOffset = 1,
	})

	local light = Instance.new("PointLight")
	light.Color = BLUE
	light.Range = if heavy then 20 else 11
	light.Brightness = if heavy then 12 else 6
	light.Parent = part
	TweenService:Create(light, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	playSound(part, HIT_SOUND, if heavy then 1 else 0.6, if heavy then 0.75 else 1 + index * 0.08)
	Debris:AddItem(part, 3)
end

RunService:BindToRenderStep("CombatShake", Enum.RenderPriority.Camera.Value + 1, function()
	local left = shakeUntil - os.clock()
	local camera = workspace.CurrentCamera
	if left <= 0 or not camera then return end
	local p = shakePower * left
	camera.CFrame *= CFrame.new((math.random() - 0.5) * p, (math.random() - 0.5) * p, 0)
end)

remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
	if kind == "swing" then
		if a then swing(a, b) end -- nil if that character is not streamed in
	elseif kind == "hit" then
		hitEffect(a, b)
		if c == player then
			shakeUntil, shakePower = os.clock() + (if b == 4 then 0.3 else 0.12), if b == 4 then 5 else 2.5
		end
	elseif kind == "push" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then return end
		if b then humanoid:ChangeState(Enum.HumanoidStateType.FallingDown) end
		root.AssemblyLinearVelocity = a
	end
end)

-- Input ----------------------------------------------------------------------
local index, last, holding = 0, 0, false

local function attack()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") then return end
	local now = os.clock()
	local since = now - last
	if index > 0 and since < LOCKS[index] then return end
	index = if since > COMBO_RESET or index == #LOCKS then 1 else index + 1
	last = now
	swing(character, index) -- play at once, the server confirms the hit
	remote:FireServer()
end

RunService.Heartbeat:Connect(function()
	if holding then attack() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "CombatGui"
gui.ResetOnSpawn = false
gui.Enabled = UserInputService.TouchEnabled
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(1, 1)
button.Size = UDim2.fromOffset(84, 84)
button.BackgroundColor3 = Color3.fromRGB(45, 14, 16)
button.BackgroundTransparency = 0.2
button.Text = "УДАР"
button.TextColor3 = Color3.fromRGB(255, 220, 215)
button.TextSize = 20
button.Font = Enum.Font.GothamBold
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 90, 80)
stroke.Thickness = 3
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

local function layout() -- sit left of the default jump button, which is larger on tablets
	local size = gui.AbsoluteSize
	local small = math.min(size.X, size.Y) <= 500
	button.Position = if small then UDim2.new(1, -115, 1, -18) else UDim2.new(1, -195, 1, -100)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

button.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
		attack()
		input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then holding = false end
		end)
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
		attack()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then holding = false end
end)
UserInputService.WindowFocusReleased:Connect(function() holding = false end)
