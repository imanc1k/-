-- The atom ultimate. A glass cube flies to the place and bursts into panes, everyone there is lifted off the floor and the panes close round them.
-- They look about in there, then the cube begins to glow, spins faster and faster and shrinks together with them until it is only a point.
-- Two great hands beside it do that: they follow the hands of the hero. They meet, it goes dark for a moment, then it goes off and a cloud like a mushroom rises.
-- Client-side visuals; who is caught and hurt is decided by CombatServer after the same times (Moves.powers.atom.ult).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any
local Blocks = require(ReplicatedStorage:WaitForChild("UltBlocks")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local tween, during, emitter, sphere, shockRing, streak, picture = Power.tween, Power.during, Power.emitter, Power.sphere, Power.shockRing, Power.streak, Power.picture
local up, around, ease, spring, near = Blocks.up, Blocks.around, Blocks.ease, Blocks.spring, Blocks.near

local COSMOS, GLASS, BURST = "rbxassetid://__CUBECOSMOS__", "rbxassetid://__CUBEGLASS__", "rbxassetid://__BURST__" -- src/cube_textures.py
local FLOW, GLOW, RING = "rbxassetid://__FLOW__", "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__"
local STREAM, BOLTS = "rbxassetid://__STREAM__", { "rbxassetid://__BOLT__", "rbxassetid://__BOLTB__" } -- src/light_textures.py
local frameMesh = ReplicatedStorage:WaitForChild("CubeFrame")
local player = Players.LocalPlayer
local s = Blocks.STYLES.atom
local rng = Random.new()

local P = Moves.powers.atom.ult
local OPEN, GRIP, LIFT, SEAL, PRESS, POINT, BLAST = 0.45, P.grip, P.lift, P.seal, P.press, P.point, P.time -- seconds after the throw
local R = P.radius
local HAND, SMALL, TIGHT = 8.2, 4.4, 3.4 -- the cube of the caster: height above him and size; size of the big one when it is pressed together
local CORNER = CFrame.Angles(math.atan(1 / math.sqrt(2)), 0, 0) * CFrame.Angles(0, 0, math.pi / 4) -- stands on one corner
local FACES = { CFrame.identity, CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0), CFrame.Angles(math.pi / 2, 0, 0), CFrame.Angles(-math.pi / 2, 0, 0) }
local LIE = CFrame.Angles(math.pi / 2, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local VIOLET = Color3.fromRGB(150, 55, 255) -- light on light turns pink and white, so whatever shines on its own starts out more violet than s.main

type Face = { part: Part, outside: ImageLabel, inside: ImageLabel, turn: CFrame, depth: number, space: boolean }
type Cube = { frame: BasePart, faces: { Face }, core: Part, halo: Part, glare: ParticleEmitter, star: ParticleEmitter, light: PointLight, at: Vector3, angle: number, thrown: boolean }
type Act = {
	ground: Vector3, center: Vector3, start: number, facing: CFrame, size: number, known: boolean, empty: boolean, caught: { any }, cube: Cube,
}
type Captive = { act: Act, target: Model, root: BasePart, humanoid: Humanoid, from: CFrame, seat: CFrame, number: number, since: number, scale: number, glow: Highlight, named: () -> () }

local Ult = {}
Ult.captives = {} :: { [Model]: Captive }
local cubes: { [Model]: Cube } = {}
local acts: { [Model]: Act } = {}

task.spawn(function() -- the big pictures must be there before the first one
	local list: { Instance } = {}
	for _, id in { COSMOS, GLASS, BURST, STREAM, BOLTS[1], BOLTS[2] } do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

-- The cube -----------------------------------------------------------------------------------------------------------------
local function newCube(at: Vector3, life: number): Cube
	local frame = frameMesh:Clone() :: BasePart
	frame.Anchored, frame.CanCollide, frame.CanQuery, frame.CanTouch, frame.CastShadow = true, false, false, false, false
	frame.Material, frame.Color = Enum.Material.Neon, s.pale
	frame.CFrame = CFrame.new(at)
	frame.Parent = workspace
	Later:AddItem(frame, life)
	local core, halo = sphere(at, 0.1, s.pale, 0, life), sphere(at, 0.1, s.main, 0.55, life)
	local middle = Instance.new("Attachment")
	middle.Parent = core
	local function light(texture: string, bright: number, rate: number, life_: number, spin: number, front: number): ParticleEmitter -- always faces the camera
		return emitter(middle, {
			Texture = texture, Color = ColorSequence.new(s.pale, s.main), LightEmission = 1, Brightness = bright, Rate = rate, Lifetime = NumberRange.new(life_), Speed = NumberRange.new(0), LockedToPart = true, ZOffset = front,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-spin, spin), Size = NumberSequence.new(0),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		})
	end
	local cube: Cube = {
		frame = frame, faces = {}, core = core, halo = halo, light = Instance.new("PointLight"), at = at, angle = 0, thrown = false,
		glare = light(GLOW, 1.2, 16, 0.22, 0, -2), star = light(BURST, 1.2, 12, 0.4, 90, -5), -- behind the glass: the cube stands out against its own light
	}
	for _, layer in { { 0.93, COSMOS, 1.4 }, { 1, GLASS, 1.6 } } do -- space inside, glass around it
		for i, turn in FACES do
			local part, images = picture(layer[2] :: string, layer[3] :: number, life)
			table.insert(cube.faces, { part = part, outside = images[1], inside = images[2], turn = turn * CFrame.Angles(0, 0, i * math.pi / 2), depth = layer[1] :: number, space = layer[2] == COSMOS })
		end
	end
	cube.light.Color, cube.light.Range, cube.light.Brightness = s.main, 26, 0
	cube.light.Parent = core
	return cube
end

-- alpha: how much of the cube is there, glass: how much of the panes in front, far and close: how much space is painted on the sides behind and in front of
-- what is inside, heart: size of the light in the middle, shining: of the rays around it, dim: brightness of the space
local function place(cube: Cube, cf: CFrame, size: Vector3, alpha: number, glass: number, far: number, close: number, heart: number, shining: number, dim: number?)
	cube.at = cf.Position
	cube.frame.Size, cube.frame.CFrame, cube.frame.Transparency = size * 1.01, cf, 1 - alpha
	for _, f in cube.faces do
		local across = Vector3.new(math.abs(f.turn.RightVector:Dot(size)), math.abs(f.turn.UpVector:Dot(size)), 0)
		f.part.Size = Vector3.new(math.max(across.X * f.depth, 0.05), math.max(across.Y * f.depth, 0.05), 0.05)
		f.part.CFrame = cf * f.turn * CFrame.new(0, 0, -math.abs(f.turn.LookVector:Dot(size)) / 2 * f.depth)
		f.outside.ImageTransparency = 1 - alpha * (if f.space then close else glass)
		f.inside.ImageTransparency = 1 - alpha * (if f.space then far else 0.8 * glass)
		if f.space then f.inside.ImageColor3 = WHITE:Lerp(Color3.new(), 1 - (dim or 1)) end
	end
	local at = CFrame.new(cube.at)
	cube.core.Size, cube.core.CFrame = Vector3.one * math.max(heart, 0.05), at
	cube.halo.Size, cube.halo.CFrame = Vector3.one * math.max(heart * 1.7, 0.05), at
	cube.glare.Size = NumberSequence.new(heart * 2.6 + shining * 0.12, heart * 3.2 + shining * 0.16)
	cube.star.Size = NumberSequence.new(shining * 0.38, shining * 0.5)
	cube.light.Brightness = math.min(heart * 0.9 + shining * 0.03, 3)
end
local function remove(cube: Cube)
	cube.frame:Destroy()
	for _, f in cube.faces do f.part:Destroy() end
	cube.halo:Destroy()
	cube.core.Transparency = 1
	cube.glare.Enabled, cube.star.Enabled, cube.light.Enabled = false, false, false
end

local function suck(at: Vector3, width: number, rate: number, life: number): ParticleEmitter -- sparks drawn in from all around
	return emitter(FX.anchor(CFrame.new(at), Vector3.one * width, life + 0.6), {
		Texture = GLOW, Color = ColorSequence.new(s.main, s.pale), LightEmission = 0.8, Brightness = 2, Rate = rate, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(width * 0.85, width * 1.05),
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = NumberSequence.new(width * 0.025, 0.2), Transparency = NumberSequence.new(0.7, 0),
	})
end

type Rays = { hub: Part, beams: { { beam: Beam, tip: Attachment, way: Vector3, long: number } } }
local function rays(count: number, life: number): Rays -- blades of light in all directions, they turn with the hub
	local hub = FX.anchor(CFrame.new(0, -500, 0), Vector3.one * 0.2, life)
	local middle = Instance.new("Attachment")
	middle.Parent = hub
	local list = {}
	for i = 1, count do
		local z = 1 - 1.1 * (i - 0.5) / count -- upwards: blades that hit the floor look like panes
		local tip, b = Instance.new("Attachment"), Instance.new("Beam")
		tip.Parent = hub
		b.Attachment0, b.Attachment1 = middle, tip
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = FLOW, Enum.TextureMode.Stretch, 1, 0.8
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Brightness, b.Segments = true, 1, 0, 1.2, 1
		b.Color = ColorSequence.new(s.pale, s.main)
		b.Width0, b.Width1 = 0, 0
		b.Parent = hub
		local flatness = math.sqrt(1 - z * z)
		table.insert(list, { beam = b, tip = tip, way = Vector3.new(math.cos(i * 2.4) * flatness, z, math.sin(i * 2.4) * flatness), long = rng:NextNumber(0.6, 1.2) })
	end
	return { hub = hub, beams = list }
end
local function shine(r: Rays, cf: CFrame, length: number, width: number, alpha: number)
	r.hub.CFrame = cf
	for _, b in r.beams do
		b.tip.Position = b.way * length * b.long
		b.beam.Width0, b.beam.Width1 = width * 0.12, width * b.long
		b.beam.Transparency = NumberSequence.new(1 - alpha, 1)
	end
end

function Ult.charge(character: Model, root: BasePart, time: number) -- a square opens above the raised hands and becomes a cube
	local cube = newCube(root.Position + up(HAND), time + BLAST + 0.8)
	cubes[character] = cube
	Blocks.mist(root.Position - up(2.9), s, 9, 24, time)
	local pull = suck(root.Position + up(HAND), 18, 50, time)
	FX.sound(cube.core, "Whoosh", 1, 0.3)
	local facing = root.CFrame.Rotation
	during(time, function(t, dt)
		if cube.thrown then return end
		local open, deep, turn = spring(0.02, 0.3, t), spring(0.28, 0.52, t), ease(0.3, 0.6, t)
		cube.angle += dt * 14 * ease(0.35, 1, t)
		local size = SMALL * (0.8 + 0.2 * t)
		-- first a square seen from behind the caster, then it gets its depth and rises on one corner
		place(cube, (facing + root.Position + up(HAND)):Lerp(CFrame.new(root.Position + up(HAND)) * CFrame.Angles(0, cube.angle, 0) * facing * CORNER, turn),
			Vector3.new(math.max(open, 0.03), 0.25 + 0.75 * math.max(open, 0), math.max(deep, 0.02)) * size, 1, 1, 0.72, 0.72, 1.2 * ease(0.4, 1, t) * (1 + 0.08 * math.sin(os.clock() * 30)), 14 * ease(0.35, 1, t))
	end, function()
		pull.Enabled = false
		task.delay(0.7, function() -- never thrown: the caster went down
			if cubes[character] ~= cube or cube.thrown then return end
			cubes[character] = nil
			remove(cube)
		end)
	end)
end

-- How the act goes on: everything below follows these four, so the cube and its captives always fit together ------------------------
local function ageOf(act: Act): number
	local age = os.clock() - act.start
	return if act.empty and age > SEAL then age + PRESS - SEAL else age -- nobody to look at
end
local function turned(age: number): number -- how far the cube has spun
	local t, long = math.max(age - PRESS, 0), POINT - PRESS
	return 0.12 * math.sin(age * 1.4) + 1.1 * t + 8 * math.min(t, long) ^ 3 / long ^ 2 + 24 * math.max(t - long, 0)
end
local function sizeOf(act: Act, age: number): number
	if age > BLAST - 0.06 then return 0.25 end -- falls into one point just before it goes off
	return act.size + (TIGHT - act.size) * ease(PRESS + 0.1, POINT, age) ^ 1.25 - TIGHT * 0.6 * ease(POINT, BLAST, age)
end
local function middleOf(act: Act, age: number): Vector3
	local shake = 0.12 * ease(PRESS + 0.6, POINT, age) + 0.3 * ease(POINT, BLAST, age)
	return act.center + up(0.25 * math.sin(age * 2.1) * (1 - ease(PRESS, POINT, age))) + Vector3.new(math.noise(age * 31, 1), math.noise(age * 31, 5), math.noise(age * 31, 9)) * shake * 2
end

-- Where a captive is right now, how big and in which pose; CombatClient moves the body.
function Ult.hold(c: Captive): (CFrame, number, { [string]: { number } })
	local act, age = c.act, ageOf(c.act)
	local pose = Moves.captive(age, c.number)
	local floating = middleOf(act, age) - act.center
	if age < PRESS then
		local k = ease(c.since, math.max(LIFT, c.since + 0.5), age)
		return c.from:Lerp(c.seat, k) + floating * k + up(0.16 * math.sin(age * 3.1 + c.number * 2)) * k, 1, pose
	end
	local size = sizeOf(act, age) / act.size
	local seat = CFrame.new(act.center):ToObjectSpace(c.seat)
	local tumble = CFrame.Angles(1.6 * ease(PRESS + 0.5, POINT, age), 0, 0.5 * ease(PRESS + 0.5, POINT, age))
	return CFrame.new(act.center + floating) * CFrame.Angles(0, turned(age) - turned(PRESS), 0) * (seat.Rotation + seat.Position * size) * tumble, size, pose
end

local function visible(target: Model, on: boolean)
	for _, d in target:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then (d :: any).LocalTransparencyModifier = if on then 0 else 1 end
	end
end
local function release(c: Captive, rest: number) -- at the blast: nothing is left of them; who lives comes back later
	Ult.captives[c.target] = nil
	c.glow:Destroy()
	if not c.target.Parent then return end
	c.target:ScaleTo(c.scale)
	visible(c.target, false)
	task.delay(0.5, function()
		if not c.target.Parent or c.humanoid.Health <= 0 then
			task.delay(10, c.named)
			return
		end
		task.wait(rest - 0.5)
		if not c.target.Parent then return end
		visible(c.target, true)
		c.named()
		shockRing(c.root.Position - up(2.6), 1, 6, 0.4, s.pale, s.main)
		FX.burst(FX.anchor(c.root.CFrame, Vector3.new(2, 5, 1), 1.2), 18, {
			Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.5, 0), Brightness = 2,
		})
	end)
end

-- Panes of glass: thrown out of the light like the rays of a star, they circle round whoever is lifted, then every one finds its place on a side of the cube.
local function plates(act: Act)
	local list = {}
	for i, turn in FACES do
		for k = 0, 3 do
			local spot = Vector3.new(if k % 2 == 0 then -0.25 else 0.25, if k < 2 then -0.25 else 0.25, -0.5)
			local part, images = picture(GLASS, 1.6, SEAL - OPEN + 0.4)
			local way, number = turn * spot.Unit, #list
			table.insert(list, {
				part = part, images = images, home = turn, spot = spot, far = rng:NextNumber(7, 10), wide = rng:NextNumber(1.6, 2.8), long = rng:NextNumber(4, 7), way = way,
				star = CFrame.lookAlong(Vector3.zero, way, if math.abs(way.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, i + k * 1.3, 0),
				angle = number / 24 * 6 * math.pi, high = (number % 8 - 3.5) * 1.15, late = (number % 6) * 0.03, lean = rng:NextNumber(-0.4, 0.4),
			})
		end
	end
	during(SEAL - OPEN + 0.15, function(t)
		local time = t * (SEAL - OPEN + 0.15)
		local out = 1 - (1 - math.min(time / 0.32, 1)) ^ 3
		local middle = CFrame.new(middleOf(act, ageOf(act))) * act.facing
		for _, p in list do
			local star = p.star + p.way * (1 + p.far * out)
			local angle = p.angle + time * 3.2
			local ring = CFrame.new(around(angle, act.size * 0.78 + 1.5, p.high)) * CFrame.Angles(0, -angle - math.pi / 2, p.lean)
			local gather, close = ease(0.22, 0.6, time), ease(0.8 + p.late, SEAL - OPEN - 0.17 + p.late, time)
			p.part.CFrame = middle * star:Lerp(ring, gather):Lerp(p.home * CFrame.new(p.spot * act.size), close)
			p.part.Size = Vector3.new(p.wide * out, p.long * out, 0.05):Lerp(Vector3.new(2.3, 2.9, 0.05), gather):Lerp(Vector3.new(act.size / 2, act.size / 2, 0.05), close) + Vector3.one * 0.02
			for _, image in p.images do image.ImageTransparency = ease(SEAL - OPEN, SEAL - OPEN + 0.15, time) end
		end
	end, function()
		for _, p in list do p.part:Destroy() end
	end)
end

local function flare(at: Vector3) -- one bright pulse for everybody close by
	if not near(at, 150) then return end
	local c = Instance.new("ColorCorrectionEffect")
	c.Brightness, c.Contrast, c.Saturation, c.TintColor = 0.14, 0.2, 0.3, s.pale:Lerp(s.main, 0.4)
	c.Parent = Lighting
	tween(c, 0.6, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
	Later:AddItem(c, 0.7)
end

local function column(at: Vector3, height: number, wide: number, life: number): Part -- soft light that holds up what floats in it
	local holder = FX.anchor(CFrame.new(at), Vector3.one * 0.2, life + 0.1)
	local bottom, top = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = up(height)
	bottom.Parent, top.Parent = holder, holder
	for _, layer in { { 1.7, s.deep, 0.35, 0.5 }, { 1.05, VIOLET, 0.55, 0.9 } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = bottom, top
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = STREAM, Enum.TextureMode.Static, 34, layer[4]
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Brightness = true, 0.7, 0, 1
		b.Color = ColorSequence.new(layer[2] :: Color3)
		b.Transparency = NumberSequence.new(layer[3] :: number, 0.93)
		b.Width0, b.Width1 = 0, 0
		b.Parent = holder
		tween(b, 0.35, { Width0 = wide * (layer[1] :: number), Width1 = wide * 0.8 * (layer[1] :: number) })
		task.delay(life - 0.4, function() tween(b, 0.4, { Width0 = 0, Width1 = 0 }) end)
	end
	return holder
end

local function bolt(from: Vector3, to: Vector3, strong: number, free: boolean?) -- a flash of violet lightning: it strikes, flickers and goes out; `free`: ends in the air
	local holder = FX.anchor(CFrame.new(from), Vector3.one * 0.2, 0.5)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = to - from
	a.Parent, b.Parent = holder, holder
	local swap, long = not free and rng:NextNumber() < 0.5, (to - from).Magnitude
	local function veil(clear: number): NumberSequence
		return if free then NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.45, clear), NumberSequenceKeypoint.new(1, 1) }) else NumberSequence.new(clear)
	end
	local flash = Instance.new("Beam")
	flash.Attachment0, flash.Attachment1 = if swap then b else a, if swap then a else b
	flash.Texture, flash.TextureMode, flash.TextureLength = BOLTS[rng:NextInteger(1, 2)], Enum.TextureMode.Stretch, 1
	flash.FaceCamera, flash.LightEmission, flash.LightInfluence, flash.Brightness, flash.Segments = true, 1, 0, 3 + 2 * strong, if free then 8 else 1
	flash.Color, flash.Transparency = ColorSequence.new(s.pale, s.main), veil(0)
	flash.Width0, flash.Width1 = long * 0.42, long * 0.42
	flash.Parent = holder
	task.delay(0.07, function() flash.Transparency = veil(0.65) end)
	task.delay(0.11, function()
		flash.Transparency = veil(0.1)
		tween(flash, 0.22, { Brightness = 0, Width0 = long * 0.34, Width1 = long * 0.34 })
	end)
end

local function thunder(top: Vector3, foot: Vector3) -- two flashes on the same way, light and sparks where they hit the floor
	bolt(top, foot, 1)
	task.delay(0.1, bolt, top, foot, 0.5)
	Blocks.lamp(foot + up(2), s.main, 3, 0.35)
	shockRing(foot, 0.6, 6.5, 0.4, s.pale, s.main)
	FX.burst(FX.anchor(CFrame.new(foot), Vector3.one * 0.2, 1.2), 14, {
		Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(12, 32), SpreadAngle = Vector2.new(70, 70), Acceleration = up(-55), Size = NumberSequence.new(0.5, 0), Brightness = 3,
	})
end

-- The great hands -------------------------------------------------------------------------------------------------------------------------------------
local COME = PRESS - 1.3 -- when he opens his arms
type Hands = { place: (number, Vector3, number) -> () }
local function hands(act: Act): Hands
	local life, scale = BLAST - ageOf(act) + 0.3, act.size * 1.38
	local group = Kit.rim(life, Color3.fromRGB(150, 90, 255), s.pale, 0.72)
	local list = {}
	for side, name in { [1] = "AtomPalm", [-1] = "AtomPalmL" } do
		local part = group(Kit.mesh(name, CFrame.new(act.center), 0.1, life))
		local wrist = FX.anchor(CFrame.new(act.center), Vector3.new(0.18, 0.1, 0.16) * scale, life + 0.8)
		local smoke = emitter(wrist, Kit.fume(scale * 0.26, 0.8, { Rate = 26 * FX.quality, Speed = NumberRange.new(1, 3), Color = ColorSequence.new(Color3.fromRGB(190, 160, 255)) })) -- they grow out of smoke
		table.insert(list, { part = part, side = side, wrist = wrist, smoke = smoke })
	end
	local caster = act.facing.LookVector
	local right = -caster:Cross(Vector3.yAxis) -- of the hero, who looks at the cube
	return { place = function(age: number, middle: Vector3, size: number)
		local come, press, clap = ease(COME, COME + 0.45, age), ease(PRESS, POINT, age), ease(POINT, BLAST - 0.1, age)
		local gap = (act.size * (0.62 + 0.55 * (1 - ease(COME + 0.2, PRESS, age)))) * (1 - press) + size * 0.62 * press * (1 - clap)
		for _, h in list do
			local inward = right * -h.side
			local lean = 0.2 * (1 - press) - 0.05
			local top = (Vector3.yAxis - inward * lean - caster * 0.12).Unit
			local at = middle + right * h.side * (gap + scale * (0.075 + 0.05 * (1 - clap))) - up(scale * 0.06 + scale * 0.5 * (1 - come))
			local cf = Kit.upright(at, top, inward + caster * (0.75 * (1 - press) + 0.12)) -- the hollow a little towards the hero, so one sees that it is a hand
			Kit.put(h.part, cf, math.max(scale * (0.55 + 0.45 * come), 0.05))
			h.part.Transparency = 1 - come
			h.wrist.CFrame = cf * CFrame.new(0, -0.4 * scale, 0)
			h.smoke.Enabled = age < BLAST - 0.35
		end
	end }
end
local function hush(at: Vector3, tall: number) -- the hands have met: no sound, no colour, one line of light between them
	Kit.ray(at - up(tall * 0.5), at + up(tall * 0.44), 0.9, s.pale, BLAST - POINT + 0.1, { keep = true, speed = 9 })
	Kit.star(at, 15, BLAST - POINT, ColorSequence.new(WHITE, s.pale))
	if not near(at, 150) then return end
	local c = Instance.new("ColorCorrectionEffect")
	c.Parent = Lighting
	tween(c, 0.12, { Brightness = -0.22, Contrast = 0.35, Saturation = -0.55 })
	Later:AddItem(c, BLAST - POINT + 0.02)
end

-- The cloud: every billow is one particle on its own place. Those of the cap roll out of the middle, over the top and down the outside, the stem climbs after them, the skirt runs over the floor. -----
local function nuke(ground: Vector3, time: number)
	local hub = FX.anchor(CFrame.new(ground), Vector3.one * 0.2, time + 1)
	local many = math.clamp(FX.quality, 0.45, 1)
	local broad = 1 + 0.3 * (1 - many) -- fewer of them are larger
	local puffs = {}
	local function puff(size: number, life: number, late: number, where: (number) -> Vector3, more: { [string]: any }?)
		local spot = Instance.new("Attachment")
		spot.Position, spot.Parent = where(0), hub
		table.insert(puffs, { spot = spot, where = where })
		task.delay(late, FX.burst, spot, 1, Kit.fume(size * broad, life, Kit.with({ LockedToPart = true, Lifetime = NumberRange.new(life - late), RotSpeed = NumberRange.new(-6, 6) }, more)))
	end
	local function rise(age: number): number return 1 - (1 - math.min(age / 3, 1)) ^ 2.4 end
	local function high(age: number): number return 6 + 24 * rise(age) + 0.5 * age end
	local cap, core, stem, skirt = math.ceil(26 * many), math.ceil(8 * many), math.ceil(13 * many), math.ceil(18 * many)
	for i = 1, cap do
		local a, turn, off = i * 2.4, (i % 5) / 5 * 6.28 + rng:NextNumber(-0.4, 0.4), rng:NextNumber(0.85, 1.12)
		puff(rng:NextNumber(11, 14.5), time - rng:NextNumber(0, 0.7), (i % 6) * 0.03, function(age)
			local r, roll = 2.4 + 3.4 * rise(age), turn - 4 * rise(age) - 0.35 * age
			return around(a, (2.5 + 9.5 * rise(age) + 0.5 * age) * off + r * math.cos(roll), high(age) + r * 0.75 * math.sin(roll))
		end)
	end
	for i = 1, core do
		puff(15, time - 0.3, (i % 3) * 0.04, function(age) return around(i * 2.4, (1 + 5 * rise(age)) * (0.4 + 0.6 * (i % 2)), high(age) + 1 + 4 * rise(age)) end)
	end
	for i = 1, stem do
		local k = (i - 0.5) / stem
		puff(7 + 3.5 * (1 - k) ^ 2, time - 0.5 - 0.6 * (1 - k), 0.1 + 0.25 * k, function(age)
			return around(i * 2.4 + 0.35 * age, 1.3 + 3.2 * (1 - k) ^ 3, 1.5 + (high(age) - 4) * k)
		end)
	end
	for i = 1, skirt do
		local a, off = i / skirt * 6.28, rng:NextNumber(0.85, 1.1)
		puff(rng:NextNumber(7, 10), rng:NextNumber(2.4, 3.2), 0.05, function(age) return around(a, 5 + R * 1.05 * off * (1 - math.exp(-1.5 * age)), 1.8 + 1.1 * age) end)
	end
	local ash = emitter(FX.anchor(CFrame.new(ground + up(27)), Vector3.new(44, 6, 44), time + 3), { -- it comes down for a long time
		Texture = GLOW, Color = ColorSequence.new(Color3.fromRGB(255, 190, 120), Color3.fromRGB(150, 70, 200)), LightEmission = 0.6, Brightness = 1.6, Rate = 34 * many, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(5, 10),
		EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new(0.4, 0.12), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	})
	local cloud, below = Kit.hoop(1.5, s.pale, 1.4), Kit.hoop(1, Color3.fromRGB(255, 225, 200), 2) -- the ring of damp air round the cap, the shock on the floor
	local lamp = FX.anchor(CFrame.new(ground + up(12)), Vector3.one * 0.2, time)
	local light = Instance.new("PointLight")
	light.Range, light.Parent = 58, lamp
	local struck = 0.9
	during(time, function(t)
		local age = t * time
		for _, p in puffs do p.spot.Position = p.where(age) end
		if age < 1.4 then cloud(CFrame.new(ground + up(high(age) - 3)), 10 + 38 * ease(0.25, 1.4, age), 0.45 + 0.55 * ease(0.5, 1.4, age)) end
		if age < 0.95 then below(CFrame.new(ground + up(0.7)), 8 + R * 3.4 * (1 - (1 - age / 0.95) ^ 2), age / 0.95) end
		light.Color, light.Brightness = Color3.fromRGB(255, 200, 140):Lerp(VIOLET, ease(0.6, 2.4, age)), 3.2 * (1 - ease(0.2, 3.4, age)) + 0.5 * (1 - t)
		lamp.CFrame = CFrame.new(ground + up(high(age) * 0.6))
		if age > struck and age < time - 1.8 then -- it flashes inside the cloud
			struck = age + rng:NextNumber(0.3, 0.7)
			local a, h = rng:NextNumber(0, 6.28), high(age)
			bolt(ground + around(a, 12, h + 2), ground + around(a + rng:NextNumber(0.6, 1.4), 11, h - rng:NextNumber(1, 7)), rng:NextNumber(0.3, 0.8))
		end
		if age > time - 1.6 then ash.Enabled = false end
	end, function() light.Enabled = false end)
	for i = 0, 4 do
		task.delay(0.5 + i * 0.95, function()
			FX.sound(hub, "Thunder", 0.75 - 0.12 * i, 0.4 + 0.03 * (i % 3))
			if near(ground, 120) then FX.shake(0.9 - 0.17 * i, 0.9) end
		end)
	end
end

local function goOff(act: Act, mine: boolean)
	local ground, center = act.ground, act.center
	for _, c in act.caught do release(c, if game:GetService("CollectionService"):HasTag(c.target, "Dummy") then P.vortex else 1) end
	flare(ground)
	local white = sphere(center, 3, WHITE, 0, 0.3) -- white for a moment, then the wall of air
	tween(white, 0.24, { Size = Vector3.one * R * 1.1, Transparency = 1 }, Enum.EasingStyle.Quint)
	for i, wide in { 2.2, 3.2 } do
		local wall = sphere(center, 4, if i == 1 then s.pale else s.main, 0.4, 1.1)
		wall.Material = Enum.Material.ForceField
		tween(wall, 0.45 + 0.3 * i, { Size = Vector3.one * R * wide, Transparency = 1 }, Enum.EasingStyle.Quint)
	end
	FX.burst(FX.anchor(CFrame.new(center), Vector3.one * 0.2, 1.4), 1, { -- a star of rays
		Texture = BURST, Color = ColorSequence.new(s.pale, s.main), LightEmission = 1, Brightness = 1.6, Lifetime = NumberRange.new(0.55), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(60), ZOffset = 4,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(0.25, R * 1.35), NumberSequenceKeypoint.new(1, R * 1.8) }), Transparency = NumberSequence.new(0, 1),
	})
	task.delay(0.08, Blocks.crater, ground, s, R * 0.55, 20, P.vortex + 0.6)
	Kit.billow(ground + up(5), math.ceil(9 * FX.quality), 17, 34, 1.5)
	for i = 0, 4 do task.delay(i * 0.05, bolt, center, center + around(i * 1.26, rng:NextNumber(20, 32), rng:NextNumber(-4, 26)), 1.3, true) end
	Blocks.embers(ground + up(2), s, 60, 80, 0.8)
	local base = FX.anchor(CFrame.new(ground), Vector3.one, 5)
	FX.sound(base, "Thunder", 1, 0.45)
	FX.sound(base, "Thunder", 0.8, 0.8)
	FX.sound(base, "HitSound", 1, 0.45)
	FX.sound(base, "AtomBoom", 1, 0.8)
	task.delay(0.35, FX.sound, base, "AtomBoom", 1, 0.5)
	Blocks.lamp(center, s.main, 5, 0.9)
	if near(ground, 150) then FX.shake(3.4, 1) end
	if mine and not Scene.running() then FX.punchFov(16, 0.8) end
	nuke(ground, P.vortex)
end

-- The film for the caster and for those who are caught: round the cube while they look about, closer while it shrinks, far back for the blast.
-- `body`: of the player who is in the cube himself. He watches the cloud from outside until his new body stands at the base.
local SETTLED, PATIENCE = 0.5, 9 -- the server carries a new body to its base a moment after it has appeared
local function film(act: Act, body: Model?)
	local ground, center = act.ground, act.center
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local bodies: { Instance } = {}
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then table.insert(bodies, item) end
	end
	params.FilterDescendantsInstances = bodies
	local function from(view: number, look: Vector3, angle: number, far: number, high: number): (CFrame, number, number) -- angle: from the side of the caster, to his right
		local way = (act.facing * CFrame.Angles(0, -math.rad(angle), 0)).LookVector * far + up(high)
		local wall = workspace:Raycast(look, way, params) -- not through a building
		if wall then way = way.Unit * math.max((wall.Position - look).Magnitude - 1.5, 6) end
		return CFrame.lookAt(look + way, look), view, way.Magnitude
	end
	local born: number? = nil
	Scene.play(function(): (CFrame?, number?, number?)
		local age = ageOf(act)
		if age < BLAST then
			local round, press = ease(GRIP, SEAL + 0.45, age), ease(PRESS, POINT, age) -- in front of the glass when they begin to look about
			local back = if act.empty then 0 else ease(COME - 0.35, COME + 0.6, age) -- then from behind the hero: he, the glass and the great hands in one picture
			return from(60 + 4 * back, center - up(0.2 + 0.2 * press + 1.2 * back), 46 - 38 * round + 17 * back - 5 * press, (act.size + 7 + (act.size * 0.5 + 8) * back - (if act.empty then 6 else 3) * press) * Scene.fit(1.25), 1.8 - 1.7 * round + 3 * back)
		end
		local since = age - BLAST
		local humanoid = body and body:FindFirstChildOfClass("Humanoid")
		local new = player.Character
		if body and new ~= body then
			if not born and new and new:FindFirstChild("HumanoidRootPart") then born = age end
			if (born and age - born > SETTLED) or since > PATIENCE then return nil, nil, nil end
		elseif since > (if body and (not humanoid or humanoid.Health <= 0) then PATIENCE else Moves.ULT_WATCH - 0.8) then
			return nil, nil, nil
		end
		return from(70, ground + up(17), 30 + 7 * since, (56 + 2.5 * since) * Scene.fit(0.95), -5)
	end)
end

function Ult.cage(character: Model, list: { any }) -- the server has seized them: { target, from, seat }
	local act = acts[character]
	if not act then return end
	act.known = true
	act.empty = #list == 0
	local height
	act.size, height = Moves.cube(#list)
	act.center = act.ground + up(height)
	local rest = BLAST - ageOf(act) - (if act.empty then PRESS - SEAL else 0)
	Blocks.dusk(act.ground, s, rest + P.vortex - 0.6)
	Circle.ult(act.ground, "atom", R * 1.15, rest + 0.1, true)
	column(act.ground, act.center.Y - act.ground.Y + act.size * 0.8, act.size * 1.15, rest - 0.2)
	local watching, inside = character == player.Character, nil :: Model?
	for i, item in list do
		local target = item.target :: Model?
		local root, humanoid = target and target:FindFirstChild("HumanoidRootPart") :: BasePart?, target and target:FindFirstChildOfClass("Humanoid")
		if not target or not root or not humanoid then continue end -- too far away to be loaded here
		if i == 1 then act.facing = item.seat.Rotation end
		if target == player.Character then watching, inside = true, target end
		local glow = Instance.new("Highlight") -- the light gets into them
		glow.FillColor, glow.OutlineColor, glow.FillTransparency, glow.OutlineTransparency = s.pale, s.pale, 1, 1
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Adornee = target
		glow.Parent = target
		local c: Captive = { act = act, target = target, root = root, humanoid = humanoid, from = item.from, seat = item.seat, number = i, since = ageOf(act), scale = target:GetScale(), glow = glow, named = Scene.hush(humanoid) }
		table.insert(act.caught, c)
		Ult.captives[target] = c
		for k = 0, 2 do task.delay(k * 0.22, function() shockRing(item.from.Position + up(-2.7 + k * 1.6), 1, 5.5, 0.5, s.pale, s.main) end) end
	end
	if not act.empty then FX.sound(act.cube.core, "Whoosh", 0.9, 0.36) end
	if watching and not act.empty then film(act, inside) elseif character == player.Character then FX.widen(14, rest) end
end

function Ult.play(character: Model?, ground: Vector3) -- the throw
	local _, height = Moves.cube(1)
	local center = ground + up(height)
	local cube = character and cubes[character]
	if character then cubes[character] = nil end
	if not cube then cube = newCube(center, BLAST + 0.8) end -- the caster is too far away to be loaded here
	local c = cube :: Cube
	c.thrown = true
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local way = if root then (root.Position - ground) * Vector3.new(1, 0, 1) else Vector3.zAxis
	local act: Act = {
		ground = ground, center = center, start = os.clock(), facing = CFrame.lookAlong(Vector3.zero, if way.Magnitude > 1 then way.Unit else Vector3.zAxis), size = 11, known = false, empty = false, caught = {}, cube = c,
	}
	if character then acts[character] = act end
	local mine = character ~= nil and character == player.Character
	local from, angle = c.at, c.angle
	local tail = streak(c.core, 1.6, 0.3, s.pale, s.main)
	local blades = rays(16, BLAST + 1)
	local pull = suck(center, R * 1.3, 0, BLAST + 1)

	local lampPost, lamp = FX.anchor(CFrame.new(center), Vector3.one * 0.2, BLAST + 1), Instance.new("PointLight") -- shines on whoever hangs in there, from the side of the caster
	lamp.Color, lamp.Range, lamp.Brightness = s.pale, 13, 0
	lamp.Parent = lampPost

	local electrons = {} -- three of them on their orbits, the cube is the core of the atom
	for i = 1, 3 do
		local p = sphere(center, 0.6, s.pale, 1, BLAST + 1.2)
		table.insert(electrons, { part = p, trail = nil :: Trail?, orbit = CFrame.Angles(0, i * 2 * math.pi / 3, 0) * CFrame.Angles(math.rad(58), 0, 0) })
	end
	local stones = {} -- torn off the floor, they hang in the light
	for i = 1, 10 do
		local size = rng:NextNumber(0.3, 0.9)
		local p = FX.rock(CFrame.new(ground - up(2)), Vector3.new(size, size * rng:NextNumber(0.6, 1.1), size * 0.8), s.rock, BLAST + 1)
		table.insert(stones, { part = p, angle = i * 2.4, far = 6 + (i % 4) * 1.6, high = rng:NextNumber(0.3, 2.2), late = (i % 5) * 0.09, tumble = rng:NextNumber(0.6, 2) })
	end

	local palms: Hands? = nil
	local cues = {
		{ OPEN, function() -- bursts open
			plates(act)
			shockRing(center, 1.5, 11, 0.4, s.pale, s.deep)
			FX.sound(c.core, "HitSound", 1, 1.7)
			FX.sound(c.core, "Whoosh", 1, 0.45)
			tail.Enabled = false
			c.light.Range = 24
			if near(ground, 150) then FX.shake(1, 0.35) end
		end },
		{ SEAL, function() -- the glass closes
			shockRing(act.center, act.size * 0.4, act.size * 0.95, 0.4, s.pale, s.main)
			FX.sound(c.core, "HitSound", 0.9, 2.3)
			if near(ground, 150) then FX.shake(0.7, 0.25) end
			for _, e in electrons do
				e.part.Transparency = 0
				e.trail = streak(e.part, 0.24, 0.5, s.pale, s.main)
			end
		end },
		{ COME, function()
			if act.empty then return end
			palms = hands(act)
			FX.sound(c.core, "Whoosh", 1, 0.28)
			suck(act.center, act.size * 2.6, 60, 0.9)
			for _, e in electrons do -- they would fly through the hands
				if e.trail then e.trail.Enabled = false end
				tween(e.part, 0.25, { Transparency = 1 })
			end
		end },
		{ PRESS, function()
			FX.sound(c.core, "AtomCharge", 1, 1)
			pull.Parent.CFrame = CFrame.new(act.center)
			pull.Rate = 70
			Rain.closing(ground + up(0.3), 4, BLAST - PRESS, s.main)
		end },
		{ POINT, function()
			pull.Enabled = false
			if palms then hush(act.center, act.size * 1.5) end
		end },
	}
	for i = 0, 5 do -- faster and higher while it spins
		local k = i / 5
		table.insert(cues, 3 + i, { PRESS + (POINT - PRESS) * (1 - (1 - k) ^ 1.6) * 0.98, function() FX.sound(c.core, "Whoosh", 0.8, 0.5 + 1.3 * k) end })
	end
	table.sort(cues, function(a, b) return (a[1] :: number) < (b[1] :: number) end)
	local cue, quake = 1, 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		local age = ageOf(act)
		if age > SEAL and not act.known then act.empty = true end
		while cues[cue] and age >= (cues[cue][1] :: number) do
			(cues[cue][2] :: () -> ())()
			cue += 1
		end
		if age >= BLAST then
			connection:Disconnect()
			if character and acts[character] == act then acts[character] = nil end
			remove(c)
			lamp.Enabled = false
			for _, e in electrons do
				e.part.Transparency = 1
				if e.trail then e.trail.Enabled = false end
			end
			for _, stone in stones do stone.part:Destroy() end
			shine(blades, CFrame.new(0, -500, 0), 1, 0, 0)
			goOff(act, mine)
			return
		end
		angle += dt * 14
		if age < OPEN then
			local k = age / OPEN
			place(c, CFrame.new(from:Lerp(center, k ^ 1.4) + up(5 * math.sin(k * math.pi))) * CFrame.Angles(0, angle, 0) * CORNER, Vector3.one * SMALL * (1 - 0.35 * k), 1, 1, 0.72, 0.72, 1.2, 14)
			return
		end
		local middle, size = middleOf(act, age), sizeOf(act, age)
		local press, tiny = ease(PRESS, POINT, age), ease(POINT, BLAST, age)
		if palms then palms.place(age, middle, size) end
		local tilt = ease(PRESS + 0.2, PRESS + 1.1, age)
		local rock = CFrame.Angles(0.05 * math.sin(age * 1.7), 0, 0.05 * math.cos(age * 1.3))
		local cf = CFrame.new(middle) * act.facing * CFrame.Angles(0, turned(age), 0) * rock * CFrame.identity:Lerp(CORNER, tilt)
		local first = 1 - ease(OPEN, OPEN + 0.3, age) -- what is left of the flash of the small cube
		local heart = 1.6 * first + tiny ^ 2 * 1.6 -- the glow is behind whoever is inside, so they stay visible until the very end
		local shining = 12 * first + 26 * press ^ 1.5 + 14 * tiny
		if age < SEAL - 0.1 then
			place(c, cf, Vector3.one * 0.1, 0, 0, 0, 0, heart, shining)
		else
			local flash = ease(SEAL - 0.1, SEAL, age) * (1 - ease(SEAL + 0.05, SEAL + 0.45, age)) -- the panes light up when they meet, then it is clear glass
			place(c, cf, Vector3.one * size, ease(SEAL - 0.1, SEAL + 0.08, age), 0.3 + 0.7 * flash + 0.15 * press, 0.62 + 0.25 * press, 0.6 * tiny, heart, shining, 0.42 + 0.2 * flash + 0.2 * press)
		end
		c.frame.Color = s.pale:Lerp(s.main, 0.75 * ease(SEAL + 0.1, SEAL + 0.6, age) * (1 - tiny))
		shine(blades, CFrame.new(middle) * CFrame.Angles(0.12, turned(age) * 0.4, 0), 6 + 24 * press, 1 + 2.4 * press, 0.5 * press ^ 1.5)
		local calm = act.center + up(0.25 * math.sin(age * 2.1) * (1 - press)) -- they do not tremble with the glass: it would break their trails
		for i, e in electrons do
			if not e.trail then continue end
			local a = i * 2.1 + (age - SEAL) * 5 + turned(age) * 0.12 -- not faster: a trail has one corner per frame
			local far = size * 0.92 + 0.8
			e.part.CFrame = CFrame.new(calm) * e.orbit * CFrame.new(math.cos(a) * far, 0, math.sin(a) * far)
			e.part.Size = Vector3.one * (0.6 - 0.25 * press)
		end
		for i, stone in stones do
			local rise = ease(GRIP + stone.late, LIFT + stone.late, age)
			local drawn = ease(PRESS + stone.late * 2, POINT - 0.2, age) ^ 1.5
			local a = stone.angle + age * 0.5 + 5 * drawn
			local at = ground + around(a, stone.far, -1.5 + (stone.high + 1.5) * rise + 0.3 * math.sin(age * 2 + i)) -- low, nothing in front of the glass
			stone.part.CFrame = CFrame.new(at:Lerp(middle, drawn)) * CFrame.Angles(age * stone.tumble, i + age * stone.tumble * 0.6, 0)
			stone.part.Transparency = if drawn > 0.96 then 1 else 0
		end
		lampPost.CFrame = CFrame.new(middle) * act.facing * CFrame.new(0, size * 0.25, -size * 0.38)
		lamp.Brightness = 0.8 * ease(GRIP, LIFT, age)
		if palms then lamp.Range, lamp.Brightness = 13 + 21 * ease(COME, PRESS, age), 0.8 + 1.4 * ease(COME, PRESS, age) end
		for _, victim in act.caught do
			local lit = ease(GRIP, SEAL, age)
			victim.glow.FillTransparency = 1 - 0.14 * lit - 0.76 * press ^ 1.5 -- in the end only a bright figure is left
			victim.glow.OutlineTransparency = 1 - 0.85 * lit
		end
		if press > 0 and age > quake then -- it trembles and lightning jumps to the floor
			quake = age + 0.14
			if near(ground, 120) then FX.shake(0.12 + 0.5 * press ^ 2, 0.3) end
			local a = rng:NextNumber(0, 6.28)
			bolt(middle + around(a, size * 0.5, -size * 0.3), ground + around(a, rng:NextNumber(6, 13), 0.3), press)
		end
	end)
end

return Ult
