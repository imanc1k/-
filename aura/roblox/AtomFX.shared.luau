-- The atom character: a nucleus over the palm, electrons circling the body, and nuclear blasts. Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any

local ID = {
	Glow = "rbxassetid://__GLOWWHITE__",
	Ring = "rbxassetid://__RINGWHITE__",
	Dust = "rbxassetid://__DUST__",
	Crack = "rbxassetid://__ATOMCRACK__",
}
local PALE, PINK, VIOLET = Color3.fromRGB(240, 215, 255), Color3.fromRGB(225, 85, 255), Color3.fromRGB(110, 35, 245)
local COLORS = { PINK, VIOLET, PALE }
local rng = Random.new()
local Atom = {}

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function ball(size: number, color: Color3, transparency: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Size = Vector3.one * size
	p.Parent = parent
	return p
end

-- One atom: a clump of glowing balls and electrons that draw their orbits with trails. ------------------
local CLUMP = { Vector3.new(0, 0, 0), Vector3.new(0.3, 0.12, 0.1), Vector3.new(-0.28, 0.15, 0.08), Vector3.new(0.05, -0.3, 0.12), Vector3.new(0.02, 0.2, -0.27), Vector3.new(0.08, 0.18, 0.28) }
type Shape = { folder: Folder, core: { Part }, electrons: { Part }, trails: { Trail }, place: (CFrame, number, number, number) -> () }

local function newAtom(withCore: boolean, electrons: number, width: number, life: number): Shape
	local folder = Instance.new("Folder")
	folder.Name = "Atom"
	local core: { Part }, list: { Part }, trails: { Trail } = {}, {}, {}
	if withCore then
		for i = 1, #CLUMP do table.insert(core, ball(0.5, COLORS[1 + i % 3], 0, folder)) end
	end
	for i = 1, electrons do
		local e = ball(width * 2.4, PALE, 0, folder)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, width / 2, 0), Vector3.new(0, -width / 2, 0)
		a.Parent, b.Parent = e, e
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		t.FaceCamera = true
		t.Lifetime = life
		t.Color = ColorSequence.new(if i % 2 == 0 then PINK else PALE, VIOLET)
		t.Transparency = NumberSequence.new(0, 1)
		t.LightEmission = 0.7
		t.LightInfluence = 0
		t.Enabled = false -- switched on once the electron is on its orbit
		t.Parent = e
		table.insert(list, e)
		table.insert(trails, t)
	end
	folder.Parent = workspace
	local placed = false
	local size = 0
	-- cf: centre; clump: size of the nucleus; radius: of the orbits; angle: how far the electrons have turned
	local function place(cf: CFrame, clump: number, radius: number, angle: number)
		local resize = math.abs(clump - size) > 0.01
		size = clump
		for i, p in core do
			if resize then p.Size = Vector3.one * clump * 0.56 end
			p.CFrame = cf * CFrame.Angles(angle * 0.4, angle * 0.6, 0) * CFrame.new(CLUMP[i] * clump)
		end
		for i, e in list do
			local turn = angle * (if i % 2 == 0 then -1 else 1) + i * 2.1
			local plane = cf * CFrame.Angles(0, i * 2 * math.pi / electrons, 0) * CFrame.Angles(1.05, 0, 0)
			e.CFrame = CFrame.new(plane * Vector3.new(math.cos(turn) * radius, 0, math.sin(turn) * radius))
		end
		if not placed then
			placed = true
			for _, t in trails do t.Enabled = true end
		end
	end
	return { folder = folder, core = core, electrons = list, trails = trails, place = place }
end

local function vanish(shape: Shape) -- let the trails run out
	for _, p in shape.core do p.Transparency = 1 end
	for _, p in shape.electrons do p.Transparency = 1 end
	for _, t in shape.trails do t.Enabled = false end
	task.delay(0.7, function() shape.folder:Destroy() end)
end

local function dome(at: Vector3, from: number, to: number, time: number, color: Color3, transparency: number)
	local p = ball(from, color, transparency, workspace)
	p.CFrame = CFrame.new(at)
	tween(p, time, { Size = Vector3.one * to, Transparency = 1 })
	task.delay(time + 0.05, function() p:Destroy() end)
end

local function smoke(at: Vector3, count: number, size: number, speed: number, life: number, color: Color3)
	local p = FX.anchor(CFrame.new(at), Vector3.one * size * 0.5, life + 0.5)
	FX.burst(p, count, {
		Texture = ID.Dust, LightEmission = 0.25, Color = ColorSequence.new(color, VIOLET), Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(speed * 0.4, speed),
		SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, 3, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
		Size = NumberSequence.new(size, size * 1.6), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	})
end

local function sparks(at: BasePart, count: number, speed: number, size: number)
	FX.burst(at, count, {
		Texture = ID.Glow, Color = ColorSequence.new(PALE, PINK), Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(speed * 0.4, speed),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Size = NumberSequence.new(size, 0), Brightness = 3,
	})
end

-- Blast on the floor. From scale 2 up it is the nuclear one, with a mushroom cloud.
function Atom.blast(ground: Vector3, scale: number)
	local big = scale > 2
	local base = Rain.land(ground, scale, ID.Crack, COLORS, if big then 14 else 3)
	sparks(base, math.floor(8 * scale), 26 * math.min(scale, 1.8), 0.8)
	dome(ground, scale, 8 * scale, 0.35, PINK, 0.35)
	dome(ground, scale, 5 * scale, 0.22, PALE, 0)
	FX.sound(base, "HitSound", math.min(0.35 * scale, 1), rng:NextNumber(0.9, 1.2) / math.max(scale * 0.6, 1))
	if not big then
		smoke(ground + Vector3.new(0, 1, 0), 3, 2.6 * scale, 6, 0.9, PINK)
		return
	end
	FX.sound(base, "Thunder", 1, 0.6)
	dome(ground, 6, 44, 0.8, VIOLET, 0.55)
	dome(ground, 4, 30, 0.55, PINK, 0.4)
	for i, height in { 0.5, 9, 18 } do -- shock rings, one above another
		task.delay((i - 1) * 0.1, function()
			local p = FX.anchor(CFrame.new(ground + Vector3.new(0, height, 0)), Vector3.one * 0.2, 1.2)
			FX.burst(p, 1, {
				Texture = ID.Ring, Color = ColorSequence.new(PALE, PINK), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(0.75),
				Speed = NumberRange.new(0.05), Size = NumberSequence.new(4, 48 - i * 9), Transparency = NumberSequence.new(0, 1), Brightness = 3,
			})
		end)
	end
	for i = 0, 5 do -- stem, then cap
		task.delay(i * 0.045, smoke, ground + Vector3.new(0, 2 + i * 3.4, 0), 3, 5.5 - i * 0.3, 3, 1.9, PINK)
	end
	task.delay(0.27, function()
		for i = 1, 9 do
			local angle = i / 9 * 2 * math.pi
			smoke(ground + Vector3.new(math.cos(angle) * 6.5, 22 + (i % 2) * 1.5, math.sin(angle) * 6.5), 2, 7, 5, 2.1, PINK)
		end
		smoke(ground + Vector3.new(0, 25, 0), 3, 9, 3, 2.1, PALE)
	end)
end

-- Rain: atoms drop out of the magic circle; the last one is the bomb.
function Atom.bomb(ground: Vector3, top: Vector3, scale: number, fall: number)
	local big = scale > 2
	Rain.closing(ground, scale, fall, PINK)
	local shape = newAtom(true, if big then 4 else 2, 0.14 * scale, 0.16)
	local clump = (if big then 2 else 1.7) * scale
	if big then -- a needle of light marks the spot
		local needle = ball(1, PALE, 0.1, workspace)
		needle.Shape = Enum.PartType.Block
		local length = (top - ground).Magnitude
		needle.Size = Vector3.new(0.3, 0.3, length)
		needle.CFrame = CFrame.lookAt((top + ground) / 2, ground, Vector3.xAxis)
		tween(needle, fall, { Size = Vector3.new(2.6, 2.6, length), Color = PINK })
		task.delay(fall, function()
			tween(needle, 0.3, { Size = Vector3.new(0.05, 0.05, length), Transparency = 1 })
			task.delay(0.35, function() needle:Destroy() end)
		end)
	end
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / fall
		if t >= 1 then
			connection:Disconnect()
			vanish(shape)
			Atom.blast(ground, scale)
			return
		end
		shape.place(CFrame.new(top:Lerp(ground, if big then t ^ 2 else t)), clump, clump * 1.35, (os.clock() - start) * 24)
	end)
end

-- Wave: a growing atom rolls down the path in step with the damage and goes off at the end.
function Atom.wave(origin: CFrame, wave: { [string]: number })
	local time = wave.steps * wave.stepTime + 0.05
	local shape = newAtom(true, 5, 0.45, 0.2)
	local start = os.clock()
	local glow = FX.anchor(origin, Vector3.one, time + 1)
	local light = Instance.new("PointLight")
	light.Color = PINK
	light.Range = 45
	light.Brightness = 2.4
	light.Parent = glow
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / time
		local size = 3.5 + 7 * math.min(t, 1)
		local position = origin * Vector3.new(0, size * 0.55 - 2, -4 - (wave.length - 4) * math.min(t, 1))
		if t >= 1 then
			connection:Disconnect()
			vanish(shape)
			tween(light, 0.4, { Brightness = 0 })
			dome(position, 4, 30, 0.5, PINK, 0.35)
			dome(position, 3, 18, 0.3, PALE, 0)
			sparks(glow, 30, 50, 1.4)
			return
		end
		glow.CFrame = CFrame.new(position)
		shape.place(CFrame.new(position), size, size * 0.95, (os.clock() - start) * 22)
	end)
	for i = 1, 7 do -- small blasts bloom behind it
		task.delay(time * i / 7, function()
			local at = origin * Vector3.new(0, -1.5, -4 - (wave.length - 4) * i / 7)
			dome(at, 1, 5 + i * 1.3, 0.4, if i % 2 == 0 then PINK else VIOLET, 0.35)
			smoke(at, 2, 3 + i * 0.4, 5, 1, PINK)
		end)
	end
end

-- Punches: every hit splits an atom.
function Atom.strike(root: BasePart, index: number)
	local frame = root.CFrame
	local function pop(at: Vector3, scale: number)
		dome(at, 0.6, 5 * scale, 0.28, PINK, 0.3)
		dome(at, 0.4, 3 * scale, 0.16, PALE, 0)
		local shape = newAtom(false, 3, 0.12 * scale, 0.14)
		local start = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - start) / 0.3
			if t >= 1 then
				connection:Disconnect()
				vanish(shape)
				return
			end
			shape.place(CFrame.new(at), 1, (1 + 2.4 * t) * scale, t * 9)
		end)
		sparks(FX.anchor(CFrame.new(at), Vector3.one * 0.2, 1), math.floor(9 * scale), 22, 0.7)
	end
	local floor = frame.Position - Vector3.new(0, 2.9, 0)
	if index == 4 then -- everything around goes off
		dome(frame.Position, 3, 25, 0.5, VIOLET, 0.5)
		Atom.blast(floor, 1.9)
		for i = 1, 6 do
			local angle = i / 6 * 2 * math.pi
			task.delay(0.08 + i * 0.02, pop, frame.Position + Vector3.new(math.cos(angle) * 8, 0.5, math.sin(angle) * 8), 1.2)
		end
	elseif index == 3 then -- hammer on the floor
		Atom.blast(floor + frame.LookVector * 5.5, 1.35)
	else
		local at = frame * Vector3.new(if index == 1 then 0.5 else -0.5, 0.7, -5)
		pop(at, 1.5)
		dome(at, 1, 8.5, 0.3, PINK, 0.35)
		dome(at, 0.6, 4.5, 0.2, PALE, 0)
	end
end

-- Worn: nucleus above the right palm, big electrons around the body. ---------------------------------------
type Worn = { root: BasePart, hand: BasePart, r6: boolean, small: Shape, orbit: Shape, glow: Part, start: number }
local worn: { [Model]: Worn } = {}

function Atom.start(character: Model, instant: boolean)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hand = (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if worn[character] or not root or not hand then return end
	local glow = ball(0.2, PINK, 1, workspace)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(190, 90, 255)
	light.Range = 18
	light.Brightness = 1.3
	light.Parent = glow
	local e = Instance.new("ParticleEmitter")
	e.Texture = ID.Glow
	e.Color = ColorSequence.new(PINK, VIOLET)
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Rate = 22
	e.Lifetime = NumberRange.new(0.3, 0.6)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(0.6, 0)
	e.Parent = glow
	worn[character] = {
		root = root, hand = hand, r6 = hand.Name == "Right Arm", small = newAtom(true, 3, 0.07, 0.22), orbit = newAtom(false, 3, 0.16, 0.55),
		glow = glow, start = os.clock() - (if instant then 10 else 0),
	}
end

function Atom.stop(character: Model)
	local state = worn[character]
	if not state then return end
	worn[character] = nil
	vanish(state.small)
	vanish(state.orbit)
	sparks(state.glow, 12, 14, 0.8)
	for _, item in state.glow:GetChildren() do
		if item:IsA("ParticleEmitter") or item:IsA("PointLight") then item.Enabled = false end
	end
	task.delay(1, function() state.glow:Destroy() end)
end

function Atom.isOn(character: Model?): boolean
	return character ~= nil and worn[character] ~= nil
end

function Atom.burst(root: BasePart) -- entrance: the chain reaction starts
	local at = root.Position
	dome(at, 2, 20, 0.55, VIOLET, 0.5)
	dome(at, 1, 11, 0.35, PINK, 0.35)
	local base = Rain.land(at - Vector3.new(0, 2.9, 0), 1.5, ID.Crack, COLORS, 6)
	sparks(base, 24, 34, 1)
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for character, state in worn do
		if not character:IsDescendantOf(workspace) then
			Atom.stop(character)
			continue
		end
		local age = now - state.start
		local grow = math.clamp(age / 0.5, 0.05, 1)
		local hand = state.hand.CFrame
		local palm = hand.Position - hand.UpVector * (if state.r6 then 1 else 0.2) + Vector3.new(0, 1.15, 0)
		state.glow.CFrame = CFrame.new(palm)
		state.small.place(CFrame.new(palm), 0.95 * grow, 1.15 * grow, now * 9)
		-- during the entrance the electrons race in close, then swing out
		local out = math.clamp((age - 0.45) / 0.35, 0, 1)
		state.orbit.place(CFrame.new(state.root.Position + Vector3.new(0, 0.2, 0)), 1, 1.6 + 2.2 * out, now * 5.5)
	end
end)

return Atom
