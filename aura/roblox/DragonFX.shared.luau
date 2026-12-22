-- Fire dragons worn on the fists, plus the dragon that leaps out when a hit is thrown. Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local FIRE, GLOW = "rbxassetid://__DRAGONFIRE__", "rbxassetid://__GLOWWHITE__"
local COLORS = {
	Upper = Color3.fromRGB(205, 82, 6), Lower = Color3.fromRGB(150, 42, 3), Mouth = Color3.fromRGB(95, 5, 0),
	Mane = Color3.fromRGB(215, 48, 3), ManeOuter = Color3.fromRGB(140, 10, 1), Brow = Color3.fromRGB(45, 4, 0),
	TeethUpper = Color3.fromRGB(255, 250, 230), TeethLower = Color3.fromRGB(255, 250, 230), Eyes = Color3.fromRGB(255, 255, 235),
}
local JAW = { Lower = true, TeethLower = true }
local HINGE = Vector3.new(0, -0.02, -0.45)
local TURN = CFrame.Angles(0, math.pi, 0) -- the mesh looks along +Z, everything here along -Z

local Dragon = {}
local rng = Random.new()
local template = ReplicatedStorage:WaitForChild("DragonHead")

type Piece = { part: BasePart, offset: CFrame, size: Vector3, jaw: boolean }
type Head = { pieces: { Piece }, folder: Folder }

local function newHead(): Head
	local folder = Instance.new("Folder")
	folder.Name = "Dragon"
	local pieces: { Piece } = {}
	for _, source in template:GetChildren() do
		if not source:IsA("BasePart") then continue end
		local part = source:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = COLORS[source.Name] or COLORS.Mane
		part.Parent = folder
		table.insert(pieces, { part = part, offset = source.CFrame, size = source.Size, jaw = JAW[source.Name] == true })
	end
	folder.Parent = workspace
	return { pieces = pieces, folder = folder }
end

-- `cf` looks where the dragon looks; `open` is the jaw angle in degrees.
local function poseHead(head: Head, cf: CFrame, scale: number, open: number)
	local base = cf * TURN
	local hinge = HINGE * scale
	local jaw = base * CFrame.new(hinge) * CFrame.Angles(math.rad(open), 0, 0) * CFrame.new(-hinge)
	for _, p in head.pieces do
		p.part.Size = p.size * scale
		p.part.CFrame = (if p.jaw then jaw else base) * (p.offset.Rotation + p.offset.Position * scale)
	end
end

local function fire(parent: Instance, rate: number, size: number, life: number, offset: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = FIRE
	e.Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 85, 30)) -- keeps the hot core golden instead of white
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	e.FlipbookFramerate = NumberRange.new(22, 30)
	e.FlipbookStartRandom = true
	e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	e.Rate = rate
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(0.5, 2)
	e.Acceleration = Vector3.new(0, 7, 0)
	e.Rotation = NumberRange.new(-20, 20)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.7), NumberSequenceKeypoint.new(0.25, size), NumberSequenceKeypoint.new(1, size * 0.15) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission = 0.15 -- additive flames pile up to plain white
	e.LightInfluence = 0
	e.Brightness = 1.7
	e.ZOffset = offset
	e.Parent = parent
	return e
end

local function embers(parent: Instance, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = GLOW
	e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 70, 10))
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new(2, 7)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 10, 0)
	e.Drag = 2
	e.Size = NumberSequence.new(0.45, 0)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Brightness = 4
	e.Parent = parent
	return e
end

-- Worn dragons ---------------------------------------------------------------
type Arm = { head: Head, hand: BasePart, root: BasePart, r6: boolean, bite: number }
type Worn = { arms: { [string]: Arm }, effects: { Instance }, start: number }
local worn: { [Model]: Worn } = {}
local SCALE = 0.85

local ARM_PARTS = {
	R = { "RightHand", "RightLowerArm", "RightUpperArm", "Right Arm" },
	L = { "LeftHand", "LeftLowerArm", "LeftUpperArm", "Left Arm" },
}

function Dragon.start(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if worn[character] or not root then return end
	local state: Worn = { arms = {}, effects = {}, start = os.clock() }
	worn[character] = state
	for side, names in ARM_PARTS do
		local r6 = false
		local hand = character:FindFirstChild(names[1]) :: BasePart?
		if not hand then
			hand = character:FindFirstChild(names[4]) :: BasePart?
			r6 = true
		end
		if not hand then continue end
		state.arms[side] = { head = newHead(), hand = hand, root = root, r6 = r6, bite = 0 }
		for i, name in names do
			local part = character:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				if i ~= 3 then table.insert(state.effects, fire(part, if r6 then 26 else 13, if i == 2 then 1.3 else 1.7, 0.5, -1)) end
				if i ~= 2 then table.insert(state.effects, embers(part, 7)) end
			end
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 130, 35)
		light.Range = 16
		light.Brightness = 1.8
		light.Parent = hand
		table.insert(state.effects, light)
		for _, e in state.effects do
			if e:IsA("ParticleEmitter") and e.Texture == FIRE then e:Emit(4) end
		end
	end
end

function Dragon.stop(character: Model)
	local state = worn[character]
	if not state then return end
	worn[character] = nil
	for _, arm in state.arms do arm.head.folder:Destroy() end
	for _, e in state.effects do
		if e:IsA("ParticleEmitter") then
			e.Enabled = false
			Debris:AddItem(e, 1)
		else
			e:Destroy()
		end
	end
end

function Dragon.isOn(character: Model?): boolean
	return character ~= nil and worn[character] ~= nil
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for character, state in worn do
		if not character:IsDescendantOf(workspace) then
			Dragon.stop(character)
			continue
		end
		local grow = math.min((now - state.start) / 0.45, 1)
		for side, arm in state.arms do
			local cf = arm.hand.CFrame
			local fingers = -cf.UpVector
			-- lean towards where the player faces, so hanging arms do not push the snouts into the floor
			local mix = fingers + arm.root.CFrame.LookVector * 1.1
			local forward = if mix.Magnitude > 0.3 then mix.Unit else fingers
			local outward = arm.root.CFrame.RightVector * (if side == "R" then 0.15 else -0.15)
			local position = cf.Position + fingers * (if arm.r6 then 0.95 else 0.15) + forward * 0.3 + outward
			local since = now - arm.bite
			local open = 14 + 7 * math.sin(now * 5 + (if side == "R" then 0 else 2))
			if since < 0.45 then open = 48 * math.sin(math.clamp(since / 0.45, 0, 1) * math.pi) end
			poseHead(arm.head, CFrame.lookAlong(position, forward, if math.abs(forward.Y) > 0.95 then cf.LookVector else Vector3.yAxis), math.max(SCALE * grow, 0.05), open)
		end
	end
end)

-- Leaping dragon ---------------------------------------------------------------
local PATHS = { -- forward / up reach in studs, head size, how wide it coils, seconds
	{ forward = 13, up = 1.6, size = 1.45, coil = 1.6, time = 0.5 },
	{ forward = 13, up = 1.6, size = 1.45, coil = 1.8, time = 0.5 },
	{ forward = 7, up = 14, size = 1.7, coil = 2.4, time = 0.6 },
	{ forward = 24, up = 5, size = 2.3, coil = 4, time = 0.85 },
}

local function launch(root: BasePart, index: number, side: number, phase: number)
	local path = PATHS[index]
	local frame = root.CFrame
	local origin = frame * Vector3.new(side * 1.1, 0.8, -2.8) -- start ahead of the body so the player stays visible
	local forward, up, right = frame.LookVector, Vector3.yAxis, frame.RightVector
	local head = newHead()

	local core = Instance.new("Part")
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.Transparency = 1
	core.Size = Vector3.one * path.size
	core.CFrame = CFrame.new(origin)
	core.Parent = workspace

	local tail = Instance.new("Attachment") -- fire streams from behind the head and never covers the face
	tail.Position = Vector3.new(0, 0.2, 1.7) * path.size
	tail.Parent = core
	local flames = fire(tail, 75, 1.7 * path.size, 0.5, -1.5)
	local sparks = embers(tail, 45)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 130, 35)
	light.Range = 14 + 6 * path.size
	light.Brightness = 2.5
	light.Parent = core

	-- two crossed ribbons make the burning body
	for i, axis in { Vector3.xAxis, Vector3.yAxis } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position = (axis * 0.45 + Vector3.zAxis) * path.size
		b.Position = (-axis * 0.45 + Vector3.zAxis) * path.size
		a.Parent = core
		b.Parent = core
		local trail = Instance.new("Trail")
		trail.Attachment0 = a
		trail.Attachment1 = b
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 60)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 115, 10)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 30, 5)),
		})
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1) })
		trail.WidthScale = NumberSequence.new(1, 0.1)
		trail.LightEmission = 0.2
		trail.LightInfluence = 0
		trail.Brightness = 2
		trail.Lifetime = path.time * 0.85
		trail.FaceCamera = i == 1
		trail.Parent = core
	end

	local function at(t: number): Vector3
		local reach = 1 - (1 - t) ^ 2
		local angle = phase + t * math.pi * 2.3 * side
		local radius = path.coil * math.sin(math.pi * math.min(t * 1.15, 1))
		local climb = if index == 3 then reach ^ 1.6 else math.sin(t * math.pi / 2)
		return origin + forward * path.forward * reach + up * path.up * climb + right * math.cos(angle) * radius + up * math.sin(angle) * radius * 0.8
	end

	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / path.time
		if t >= 1 then
			connection:Disconnect()
			head.folder:Destroy()
			flames:Emit(10)
			sparks:Emit(20)
			flames.Enabled = false
			sparks.Enabled = false
			TweenService:Create(light, TweenInfo.new(0.35), { Brightness = 0 }):Play()
			Debris:AddItem(core, 1.2)
			return
		end
		local position = at(t)
		local heading = at(t + 0.03) - position
		local cf = if heading.Magnitude > 1e-3 then CFrame.lookAlong(position, heading.Unit) else CFrame.new(position)
		core.CFrame = cf
		local scale = path.size * math.min(0.45 + t * 3, 1) * (if t > 0.88 then (1 - t) / 0.12 else 1)
		local open = if t < 0.62 then 52 * (t / 0.62) else 52 * math.max(1 - (t - 0.62) / 0.14, 0) -- opens wide, then bites
		poseHead(head, cf, math.max(scale, 0.05), open)
	end)
end

function Dragon.roar(character: Model) -- both heads snap open with a puff of fire
	local state = worn[character]
	if not state then return end
	for _, arm in state.arms do arm.bite = os.clock() end
	for _, e in state.effects do
		if e:IsA("ParticleEmitter") then e:Emit(if e.Texture == FIRE then 5 else 14) end
	end
end

function Dragon.strike(character: Model, root: BasePart, index: number)
	local state = worn[character]
	local side = if index == 2 then -1 else 1
	if state then
		for name, arm in state.arms do
			if index == 4 or (name == "R") == (side == 1) then arm.bite = os.clock() end
		end
	end
	launch(root, index, side, 0)
	if index == 4 then launch(root, index, -1, math.pi) end -- finisher: two dragons twist around each other
end

task.spawn(function() -- preload so the first punch already burns
	local d = Instance.new("Decal")
	d.Texture = FIRE
	game:GetService("ContentProvider"):PreloadAsync({ d, template })
end)

return Dragon
