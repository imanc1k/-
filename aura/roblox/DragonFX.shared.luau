-- Fire dragons worn on the fists, plus the dragon that leaps out when a hit is thrown. Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local TweenService = game:GetService("TweenService")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any

local FIRE, GLOW = "rbxassetid://__DRAGONFIRE__", "rbxassetid://__GLOWWHITE__"
local HEAT = { -- colour bands from the coolest flame tips to the white-hot snout
	[0] = Color3.fromRGB(120, 8, 2), Color3.fromRGB(190, 26, 3), Color3.fromRGB(222, 62, 4), Color3.fromRGB(240, 104, 8),
	Color3.fromRGB(252, 158, 28), Color3.fromRGB(255, 212, 105), Color3.fromRGB(255, 246, 214),
}
local DEEP = { -- the great dragon is so big that the light colours would melt into one white patch
	[0] = Color3.fromRGB(58, 4, 3), Color3.fromRGB(104, 10, 3), Color3.fromRGB(146, 24, 3), Color3.fromRGB(182, 48, 4),
	Color3.fromRGB(212, 84, 8), Color3.fromRGB(235, 128, 28), Color3.fromRGB(248, 176, 80),
}
local TOOTH = Color3.fromRGB(255, 250, 235)
local HINGE = Vector3.new(0, -0.02, -0.45)
local TURN = CFrame.Angles(0, math.pi, 0) -- the mesh looks along +Z, everything here along -Z

local Dragon = {}
local rng = Random.new()
local template = ReplicatedStorage:WaitForChild("DragonHead")

type Piece = { part: BasePart, offset: CFrame, size: Vector3, jaw: boolean }
type Shape = { pieces: { Piece }, folder: Folder, scale: number }

local function newShape(wantSleeve: boolean, paint: { [number]: Color3 }?): Shape -- a head, or one ring of flame tongues. The great dragon has a head of its own, only the flames behind it are taken.
	local folder = Instance.new("Folder")
	folder.Name = "Dragon"
	local pieces: { Piece } = {}
	for _, source in template:GetChildren() do
		local group, band = string.match(source.Name, "^(%a+)_?(%d*)$")
		if not source:IsA("BasePart") or (group == "Sleeve") ~= wantSleeve or (paint == DEEP and not wantSleeve and (tonumber(band) or 9) > 3) then continue end
		local part = source:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = (paint or HEAT)[tonumber(band) or -1] or TOOTH
		part.Parent = folder
		table.insert(pieces, { part = part, offset = source.CFrame, size = source.Size, jaw = group == "Lower" or group == "TeethLower" })
	end
	folder.Parent = workspace
	return { pieces = pieces, folder = folder, scale = 0 }
end

-- `cf` looks where the dragon looks; `open` is the jaw angle in degrees.
local function pose(shape: Shape, cf: CFrame, scale: number, open: number)
	local base = cf * TURN
	local hinge = HINGE * scale
	local jaw = base * CFrame.new(hinge) * CFrame.Angles(math.rad(open), 0, 0) * CFrame.new(-hinge)
	local resize = math.abs(shape.scale - scale) > 0.004
	if resize then shape.scale = scale end
	for _, p in shape.pieces do
		if resize then p.part.Size = p.size * shape.scale end
		p.part.CFrame = (if p.jaw then jaw else base) * (p.offset.Rotation + p.offset.Position * shape.scale)
	end
end

-- Flying dragons are reused: cloning a whole body on every punch would stutter on phones.
local spare: { [string]: { Shape } } = {}
local function shelf(sleeve: boolean, paint: any): { Shape }
	local name = (if sleeve then "ring" else "head") .. (if paint == DEEP then "Deep" else "")
	spare[name] = spare[name] or {}
	return spare[name]
end
local function take(sleeve: boolean, paint: { [number]: Color3 }?): Shape
	local shape = table.remove(shelf(sleeve, paint))
	if not shape then return newShape(sleeve, paint) end
	shape.folder.Parent = workspace
	return shape
end
local function give(shape: Shape, sleeve: boolean, paint: { [number]: Color3 }?)
	shape.folder.Parent = nil
	table.insert(shelf(sleeve, paint), shape)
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
type Arm = { head: Shape, sleeve: Shape, hand: BasePart, fore: BasePart, root: BasePart, r6: boolean, bite: number }
type Worn = { arms: { [string]: Arm }, effects: { Instance }, start: number }
local worn: { [Model]: Worn } = {}
local SCALE, SLEEVE = 0.62, 1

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
		local fore = character:FindFirstChild(names[2])
		state.arms[side] = { head = newShape(false), sleeve = newShape(true), hand = hand, fore = if fore and fore:IsA("BasePart") then fore else hand, root = root, r6 = r6, bite = 0 }
		for i, name in names do
			local part = character:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				if i ~= 3 then table.insert(state.effects, fire(part, if r6 then 24 else 12, 0.9, 0.45, -0.5)) end
				if i ~= 2 then table.insert(state.effects, embers(part, 7)) end
			end
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 130, 35)
		light.Range = 16
		light.Brightness = 0.5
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
	for _, arm in state.arms do
		arm.head.folder:Destroy()
		arm.sleeve.folder:Destroy()
	end
	for _, e in state.effects do
		if e:IsA("ParticleEmitter") then
			e.Enabled = false
			Later:AddItem(e, 1)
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
			-- the fist sits in the dragon's neck, the head is out in front of it
			local position = cf.Position + fingers * (if arm.r6 then 0.95 else 0.05) + forward * 0.75
			local since = now - arm.bite
			local open = 14 + 7 * math.sin(now * 5 + (if side == "R" then 0 else 2))
			if since < 0.45 then open = 48 * math.sin(math.clamp(since / 0.45, 0, 1) * math.pi) end
			pose(arm.head, CFrame.lookAlong(position, forward, if math.abs(forward.Y) > 0.95 then cf.LookVector else Vector3.yAxis), math.max(SCALE * grow, 0.05), open)
			local wrist = arm.fore.CFrame
			local center = wrist.Position - wrist.UpVector * (if arm.r6 then 0.5 else 0.15)
			-- flame tongues turn slowly around the forearm
			pose(arm.sleeve, CFrame.lookAlong(center, -wrist.UpVector, wrist.LookVector) * CFrame.Angles(0, 0, now * (if side == "R" then 2.2 else -2.2)), math.max(SLEEVE * grow, 0.05), 0)
		end
	end
end)

-- Leaping dragon ---------------------------------------------------------------
local PATHS = { -- forward / up reach in studs, head size, how wide it coils, seconds, body length in segments
	{ forward = 13, up = 1.6, size = 1.2, coil = 1.6, time = 0.5, body = 5 },
	{ forward = 13, up = 1.6, size = 1.2, coil = 1.6, time = 0.5, body = 5 },
	{ forward = 7, up = 14, size = 1.4, coil = 2.4, time = 0.6, body = 6 },
	{ forward = 24, up = 5, size = 1.9, coil = 4, time = 0.85, body = 7 },
}

-- A dragon that flies along `at` (0..1): head, coiling body, fire and light. `sizeAt` is the head size on the way,
-- `bite` is the moment the jaws start to close.
local function fly(at: (number) -> Vector3, time: number, sizeAt: (number) -> number, segments: number, bite: number)
	local size = sizeAt(1)
	local birth = at(0)
	local head = take(false)
	local body: { Shape } = {}
	for _ = 1, segments do table.insert(body, take(true)) end

	local core = Instance.new("Part")
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.Transparency = 1
	core.Size = Vector3.one * size
	core.CFrame = CFrame.new(birth)
	core.Parent = workspace

	local tail = Instance.new("Attachment") -- fire streams from behind the head and never covers the face
	tail.Position = Vector3.new(0, 0.2, 1.7) * sizeAt(0)
	tail.Parent = core
	local flames = fire(tail, 45, 1.1 * size, 0.45, -0.5)
	local sparks = embers(tail, 45)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 130, 35)
	light.Range = 14 + 6 * size
	light.Brightness = 0.8
	light.Parent = core

	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / time
		if t >= 1 then
			connection:Disconnect()
			give(head, false)
			for _, segment in body do give(segment, true) end
			flames:Emit(8)
			sparks:Emit(20)
			flames.Enabled = false
			sparks.Enabled = false
			TweenService:Create(light, TweenInfo.new(0.35), { Brightness = 0 }):Play()
			Later:AddItem(core, 1.2)
			return
		end
		local position = at(t)
		local heading = at(t + 0.03) - position
		local cf = if heading.Magnitude > 1e-3 then CFrame.lookAlong(position, heading.Unit, if math.abs(heading.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) else CFrame.new(position)
		core.CFrame = cf
		local scale = sizeAt(t) * math.min(0.45 + t * 3, 1) * (if t > 0.88 then (1 - t) / 0.12 else 1)
		tail.Position = Vector3.new(0, 0.2, 1.7) * scale
		local open = if t < bite then 42 * (t / bite) else 42 * math.max(1 - (t - bite) / 0.14, 0) -- opens wide, then bites
		pose(head, cf, math.max(scale, 0.05), open)

		-- the body follows the same path: walk back along it and drop a segment at equal distances
		local index, walked, needed, back, last = 1, 0, 1.5 * scale, t, position
		while index <= #body do
			back -= 0.012
			if back <= 0 then break end
			local p = at(back)
			walked += (p - last).Magnitude
			if walked >= needed and (last - p).Magnitude > 1e-3 then
				local taper = scale * (1.25 - 0.85 * index / #body)
				pose(body[index], CFrame.lookAlong(p, (last - p).Unit) * CFrame.Angles(0, 0, t * 9 + index), math.max(taper, 0.05), 0)
				needed += 1.15 * taper
				index += 1
			end
			last = p
		end
		for i = index, #body do pose(body[i], CFrame.new(birth), 0.05, 0) end -- not out yet
	end)
end

Dragon.fly = fly

local function launch(root: BasePart, index: number, side: number, phase: number)
	local path = PATHS[index]
	local frame = root.CFrame
	local origin = frame * Vector3.new(side * 1.1, 0.8, -2.8) -- start ahead of the body so the player stays visible
	local forward, up, right = frame.LookVector, Vector3.yAxis, frame.RightVector
	fly(function(t)
		local reach = 1 - (1 - t) ^ 2
		local angle = phase + t * math.pi * 2.3 * side
		local radius = path.coil * math.sin(math.pi * math.min(t * 1.15, 1))
		local climb = if index == 3 then reach ^ 1.6 else math.sin(t * math.pi / 2)
		return origin + forward * path.forward * reach + up * path.up * climb + right * math.cos(angle) * radius + up * math.sin(angle) * radius * 0.8
	end, path.time, function() return path.size end, path.body, 0.62)
end

-- The dragon at the front of the fire wave: it swells as it snakes down the path, in step with the damage.
function Dragon.wave(origin: CFrame, wave: { [string]: number })
	fly(function(t)
		return origin * Vector3.new(math.sin(t * 9) * (1 + 3.5 * t), 1.5 + 7 * t + math.sin(t * 12) * (0.5 + 1.5 * t), -5 - (wave.length - 4) * t)
	end, wave.steps * wave.stepTime + 0.15, function(t) return 2 + 3.4 * t end, 12, 0.72)
end

-- The last blow of the fire rain: a dragon breaks out of the magic circle and spirals into the ground.
function Dragon.dive(ground: Vector3, top: Vector3, time: number)
	local phase = rng:NextNumber(0, 2 * math.pi)
	fly(function(t)
		local angle, radius = phase - t * 6.5, 10 * math.sin(math.min(t, 1) * math.pi)
		return top:Lerp(ground, t ^ 1.7) + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	end, time, function(t) return 3.2 + 0.8 * t end, 12, 0.8)
end

local SCALE_RED, SCALE_GOLD = Color3.fromRGB(214, 46, 14), Color3.fromRGB(255, 150, 48)
-- A solid head in the colours of embers: skull and jaw, eight fangs, burning eyes and two whiskers. `set` puts it at `cf` (it looks where the flames go) with the mouth `open` degrees wide.
local function newFace(at: Vector3, SIZE: number, life: number)
	local C, BIG = CFrame.new, SIZE * 2.9
	local function piece(name: string, color: Color3): MeshPart return Kit.mesh(name, C(at), 1, life, { TextureID = "", Color = color }) end
	local skull, chin = piece("LeviTop", Color3.fromRGB(232, 74, 20)), piece("LeviJaw", Color3.fromRGB(150, 26, 10))
	local fangs, eyes, whiskers = {}, {}, {}
	for i, f in { { 0.058, 0.05, -0.46, 0.2 }, { 0.1, 0.03, -0.3, 0.09 }, { 0.08, -0.02, -0.36, 0.13 }, { 0.1, -0.02, -0.25, 0.08 } } do -- to the side, up, forward, how long; the first two hang from the upper jaw
		for side = -1, 1, 2 do
			table.insert(fangs, { part = piece("IceSpireA", TOOTH), below = i > 2, at = C(f[1] * side, f[2], f[3]) * CFrame.Angles(if i > 2 then 0 else math.pi - 0.2, 0, 0), size = Vector3.new(f[4] * 0.62, f[4], f[4] * 0.62) * BIG })
		end
	end
	for i = 1, 2 do
		eyes[i] = Kit.sphere(at, 0.066 * BIG, Color3.fromRGB(255, 226, 120), 0, life)
		whiskers[i] = Kit.rope(5, at, { texture = Kit.ID.Stream, width = function(k) return SIZE * (0.05 + 0.09 * k) end, color = Kit.colors(SCALE_GOLD), life = life, glow = 0.8, lit = 0, bright = 2.4 })
	end
	local face = {}
	function face.set(cf: CFrame, open: number, s: number, grow: number?)
		local g = grow or 1
		local S, B = SIZE * g, BIG * g
		local upper, lower = cf * C(0, 0, -0.35 * S) * CFrame.Angles(math.rad(open * 0.55), 0, 0), cf * C(0, 0, -0.35 * S) * CFrame.Angles(math.rad(-open * 0.45), 0, 0)
		Kit.put(skull, upper, B)
		Kit.put(chin, lower, B)
		for _, f in fangs do Kit.put(f.part, (if f.below then lower else upper) * (f.at.Rotation + f.at.Position * B), f.size * g) end
		for i, eye in eyes do
			eye.CFrame = upper * C((i * 2 - 3) * 0.128 * B, 0.142 * B, -0.2 * B)
			if grow then eye.Size = Vector3.one * 0.066 * B end
		end
		for i, whisker in whiskers do
			local sign = if i == 1 then 1 else -1
			local list = {}
			for n = 0, 5 do -- they start at the nose and trail behind
				local k = 1 - n / 5
				list[n + 1] = cf * Vector3.new(sign * (0.35 + 1.15 * k) * S, (-0.1 + 0.55 * k + 0.22 * k * math.sin(s * 8 - k * 5 + i)) * S, (-0.95 + 3.2 * k) * S)
			end
			whisker.set(list, g)
		end
	end
	function face.hide()
		for _, p in { skull, chin, eyes[1], eyes[2] } do p.Transparency = 1 end
		for _, f in fangs do f.part.Transparency = 1 end
		for _, whisker in whiskers do whisker.fade(0.3) end
	end
	return face
end

-- The great dragon of the ultimate. `path` tells where its head is, `s` seconds after the cast; the long scaly body follows on the same way.
-- From `breath[1]` to `breath[2]` it turns its head to `middle` and breathes fire on it. It is gone `time` seconds after the cast.
local BODY = 92 -- studs from the neck to the tip of the tail
function Dragon.great(path: (number) -> Vector3, time: number, middle: Vector3, breath: { number })
	local C, up, seq, range = CFrame.new, Kit.up, Kit.seq, Kit.range
	local SIZE, COUNT = 5.2, 24
	local life = time + 0.5
	local head = take(false, DEEP)
	local rings: { Shape } = {}
	for i = 1, if Kit.FX.quality >= 0.6 then 6 else 4 do rings[i] = take(true, DEEP) end
	local function thick(k: number): number return SIZE * (0.08 + 0.9 * math.min(k * 2.4, 1) - 0.14 * math.clamp(k * 6 - 5, 0, 1)) end -- k: 0 the tip of the tail, 1 the neck
	local body = Kit.rope(COUNT, path(0), { texture = Kit.ID.Scales, width = thick, repeats = 0.8, color = Kit.colors(SCALE_RED, SCALE_GOLD, SCALE_RED), life = life, glow = 0.05, lit = 0, bright = 1.35 })
	local blaze = Kit.rope(COUNT, path(0), { texture = Kit.ID.Stream, width = function(k) return thick(k) * 1.9 end, repeats = 1.6, speed = -2.4, color = Kit.colors(Color3.fromRGB(230, 50, 6)), life = life, glow = 1, lit = 0, bright = 1.2, clear = 0.35, z = -2.5 })
	local face = newFace(path(0), SIZE, life)
	local joints = Kit.joints(body, life, Kit.ID.Scales, SCALE_RED, 1.35)
	local spikes = Kit.spikes(body, path(0), life, { from = 5, color = Color3.fromRGB(52, 12, 10), high = 0.95, long = 0.9 })
	local mouth = Kit.spot(path(0), 0.4, life + 1)
	local flames = {}
	for i, a in body.holder:GetChildren() do -- it burns along the back
		if a:IsA("Attachment") and i % 3 == 0 then
			local e = fire(a, 5 * Kit.FX.quality, 0.42 * SIZE, 0.45, -3)
			e.Brightness = 1.2
			table.insert(flames, e)
			table.insert(flames, embers(a, 9 * Kit.FX.quality))
		end
	end
	local jet = {}
	local function stream(props: { [string]: any }) table.insert(jet, Kit.emitter(mouth, Kit.with({ EmissionDirection = Enum.NormalId.Front, Enabled = false, LightInfluence = 0 }, props))) end
	stream(Kit.with(Kit.BOOK, { Texture = FIRE, Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 80, 20)), Rate = 60, Lifetime = range(0.34, 0.44), Speed = range(66, 78), SpreadAngle = Vector2.new(7, 7), Size = seq(2, 7, 12), Rotation = range(0, 360), Transparency = seq(0.1, 0.2, 1), Brightness = 1.7, LightEmission = 0.4 }))
	stream({ Texture = GLOW, Color = Kit.colors(Color3.fromRGB(255, 225, 140), Color3.fromRGB(255, 90, 15)), Rate = 70, Lifetime = range(0.35, 0.5), Speed = range(60, 90), SpreadAngle = Vector2.new(10, 10), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.6), Size = seq(1.1, 0), Brightness = 3.4, LightEmission = 1 })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Parent = Color3.fromRGB(255, 120, 35), 42, 1.4, mouth
	local start, side = os.clock(), 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local s = os.clock() - start
		if s >= time then
			connection:Disconnect()
			give(head, false, DEEP)
			for _, ring in rings do give(ring, true, DEEP) end
			for _, e in flames do e.Enabled = false end
			for _, e in jet do e.Enabled = false end
			for _, rope in { body, blaze } do rope.fade(0.3) end
			local gone = table.create(COUNT + 1, Vector3.new(0, -500, 0))
			joints(gone, 0)
			spikes(gone, 0)
			lamp.Enabled = false
			face.hide()
			return
		end
		local at = path(s)
		local way = path(s + 0.03) - at
		way = if way.Magnitude > 1e-3 then way.Unit else up(1)
		local blow = Kit.smooth(breath[1] - 0.3, breath[1], s) * (1 - Kit.smooth(breath[2], breath[2] + 0.25, s))
		local look = way:Lerp((middle - at).Unit, 0.72 * blow).Unit
		local cf = CFrame.lookAlong(at, look, if math.abs(look.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, 0, side * 0.25)
		local open = 16 + 6 * math.sin(s * 9) + 30 * blow + 26 * Kit.smooth(time - 0.75, time - 0.5, s) + 24 * (1 - Kit.smooth(0.35, 0.7, s))
		pose(head, cf * C(0, 0.1 * SIZE, 0.75 * SIZE), SIZE * 0.86, 10)
		face.set(cf, open, s)
		mouth.CFrame = cf * C(0, -0.12 * SIZE, -0.8 * SIZE)
		for _, e in jet do e.Enabled = blow > 0.7 end

		-- the body: points at equal distances on the way that the head has come
		local neck = at - look * 0.85 * SIZE
		local points, step = { neck }, BODY / COUNT
		local walked, last, back = 0, neck, s - 1.5 * SIZE / 50
		while #points <= COUNT do
			back -= 0.02
			local p = path(back)
			local far = (p - last).Magnitude
			while walked + far >= step and #points <= COUNT do
				last = last:Lerp(p, (step - walked) / far)
				far = (p - last).Magnitude
				walked = 0
				table.insert(points, last)
			end
			walked += far
			last = p
		end
		local line = table.create(COUNT + 1)
		for i = 0, COUNT do line[i + 1] = points[COUNT + 1 - i] end -- from the tail to the neck
		body.set(line, 1)
		joints(line, 1)
		spikes(line, 1)
		blaze.set(line, 0.9 + 0.12 * math.sin(s * 23))
		for i, ring in rings do -- collars of flames
			local k = 1 - (i - 0.4) / #rings * 0.86
			local n = math.clamp(math.floor(k * COUNT) + 1, 1, COUNT)
			local p = line[n]:Lerp(line[n + 1], k * COUNT + 1 - n)
			pose(ring, CFrame.lookAlong(p, (line[n + 1] - line[n]).Unit, if math.abs((line[n + 1] - line[n]).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, 0, i * 1.1 + s), thick(k) * 0.8, 0)
		end
	end)
end

-- A dragon rises out of the ground beside its owner, looms over his shoulder, turns with him and opens its jaws. `far`: how far ahead it breathes on the ground.
-- Gives back its mouth: a part that looks where the flames go.
function Dragon.loom(root: BasePart, time: number, far: number): Part
	local SIZE, COUNT, SIDE = 1.7, 8, -1 -- on the left: on a phone the buttons of the powers cover the right side
	local life = time + 0.5
	local mouth = Kit.spot(root.Position, 0.4, time + 1.6)
	mouth.CFrame = root.CFrame
	local head = take(false, DEEP)
	local rings: { Shape } = { take(true, DEEP), take(true, DEEP) }
	local face = newFace(root.Position, SIZE, life)
	local function thick(k: number): number return SIZE * (1.02 - 0.16 * k) end -- k: 0 in the ground, 1 at the head
	local body = Kit.rope(COUNT, root.Position, { texture = Kit.ID.Scales, width = thick, repeats = 0.7, color = Kit.colors(SCALE_RED, SCALE_GOLD), life = life, glow = 0.05, lit = 0, bright = 1.35 })
	local blaze = Kit.rope(COUNT, root.Position, { texture = Kit.ID.Stream, width = function(k) return thick(k) * 1.8 end, repeats = 1.2, speed = -2.2, color = Kit.colors(Color3.fromRGB(230, 50, 6)), life = life, glow = 1, lit = 0, bright = 1.1, clear = 0.4, z = -1 })
	local neck = Instance.new("Attachment")
	neck.Parent = mouth
	local flames, sparks = fire(neck, 13, 0.62 * SIZE, 0.4, -1.5), embers(neck, 16)
	local start, aim = os.clock(), root.CFrame.LookVector
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - start
		if age >= time or not root.Parent then
			connection:Disconnect()
			give(head, false, DEEP)
			for _, ring in rings do give(ring, true, DEEP) end
			for _, rope in { body, blaze } do rope.fade(0.2) end
			face.hide()
			flames.Enabled, sparks.Enabled = false, false
			return
		end
		local grow = math.clamp(age / 0.3, 0, 1) * math.clamp((time - age) / 0.25, 0, 1)
		grow = grow * grow * (3 - 2 * grow)
		aim = aim:Lerp(root.CFrame.LookVector, 1 - math.exp(-dt * 14)) -- a little behind its owner, so the neck swings
		local frame = root.CFrame
		local foot = frame * Vector3.new(4.2 * SIDE, -4.4, 1)
		local at = foot:Lerp(frame * Vector3.new(4.6 * SIDE, 4.5 + 0.25 * math.sin(age * 5), -1.6), grow)
		local goal = root.Position + aim * far - Vector3.new(0, 1.5, 0)
		local look = CFrame.lookAlong(at, (goal - at).Unit) * CFrame.Angles(0.03 * math.sin(age * 31), 0.03 * math.cos(age * 27), 0)
		local g = math.max(grow, 0.05)
		pose(head, look * CFrame.new(0, 0.1 * SIZE * g, 0.75 * SIZE * g), SIZE * 0.86 * g, 10)
		face.set(look, 34 * grow + 5 * math.sin(age * 38), age, g)
		mouth.CFrame = look * CFrame.new(0, -0.12 * SIZE, -0.95 * SIZE)
		neck.Position = Vector3.new(0, 0.5, 2.2) * SIZE
		local line = Kit.curve(foot, at - look.LookVector * 0.85 * SIZE * g, -look.LookVector * 2.4 * grow + frame.RightVector * SIDE * (0.9 + 0.3 * math.sin(age * 4)) * grow, COUNT) -- the neck swings back like an S
		body.set(line, g)
		blaze.set(line, g * (0.9 + 0.12 * math.sin(age * 23)))
		for i, ring in rings do
			local n = if i == 1 then COUNT - 1 else 3
			pose(ring, CFrame.lookAlong(line[n], (line[n + 1] - line[n]).Unit, frame.LookVector) * CFrame.Angles(0, 0, i * 1.1 + age), thick(0.5) * 0.85 * g, 0)
		end
	end)
	return mouth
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
