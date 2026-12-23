-- Earth: stones circle the hero, fists of rock; pillars, boulders, an earthquake, armour, a giant fist and two giant palms.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU, BACK = CFrame.new, CFrame.Angles, 2 * math.pi, Enum.EasingStyle.Back
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(255, 226, 160), rgb(255, 160, 60), rgb(170, 84, 24)
local ROCK, SAND = rgb(128, 102, 78), colors(rgb(196, 168, 128), rgb(120, 96, 72))
local GLOW = colors(PALE, MAIN, DEEP)
-- At night the pictures of the shapes look like clay. The stone of the engine does not, and in the cracked one fire glows.
local STONE = { Material = Enum.Material.Rock, TextureID = "", Color = rgb(150, 122, 94) }
local LAVA = { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(226, 152, 104) }
local FIRE, EDGE = rgb(255, 128, 44), rgb(255, 196, 112) -- what shines on the stones and round them

local Earth = { cast = {}, cue = {} }

local function dust(at: Vector3, count: number, size: number, speed: number, life: number, box: Vector3?) -- rolls outwards close to the floor
	Kit.smoke(at + up(0.8), count, size, speed, life, SAND, { box = box, SpreadAngle = Vector2.new(180, 25), EmissionDirection = Enum.NormalId.Front, LightInfluence = 0.4 })
end
local function slam(at: Vector3, size: number) -- something heavy hits the floor
	Kit.crack(at, size * 1.9, 1.9, MAIN)
	Kit.debris(at, math.floor(size * 0.9), size * 0.12, 26 + size * 1.6, 1.1, ROCK, { spread = 0.8 })
	dust(at, math.floor(size * 0.8), size * 0.5, size * 2, 1)
	Kit.ring(at + up(0.4), 2, size * 2.4, 0.4, PALE, MAIN)
	Kit.sparks(at + up(0.5), math.floor(size), 20 + size * 2, 0.7, 0.7, GLOW, { SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Top })
end

Earth.aura = Kit.aura("earth", function(character, root, limbs, keep)
	local stones = {}
	for i = 1, 6 do
		local size = rng:NextNumber(0.55, 1.05)
		local stone = keep(FX.rock(root.CFrame, Vector3.new(size, size * 0.8, size * 0.9), ROCK:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.2)), 1e6, 2 + i % 2))
		if i % 2 == 0 then stone.Material, stone.Color = LAVA.Material, LAVA.Color end
		stones[i] = { part = stone, size = stone.Size, turn = i / 6 * TAU, spin = rng:NextNumber(0.6, 1.6), high = rng:NextNumber(-1.2, 1.6) }
	end
	local fists = { keep(Kit.mesh("StoneFist", root.CFrame, 0.1, 1e6, LAVA)), keep(Kit.mesh("StoneFist", root.CFrame, 0.1, 1e6, LAVA)) }
	local cracks = keep((Kit.floor(root.Position, ID.Crack, 1, 8, 0.6, 1e6, MAIN, { bright = 1.4, clear = 0.35 })))
	local ground = Kit.carrier(keep, Vector3.new(4, 0.2, 4))
	Kit.emitter(ground, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SAND, LightEmission = 0, LightInfluence = 0.5, Rate = 5, Lifetime = range(0.7, 1.2), Speed = range(0.5, 1.6), EmissionDirection = Enum.NormalId.Top, Rotation = range(0, 360), Size = seq(1.2, 2.2), Transparency = seq(0.6, 0.75, 1) }))
	Kit.emitter(ground, { Texture = ID.Glow, Color = GLOW, Rate = 7, Lifetime = range(0.6, 1.2), Speed = range(2, 5), EmissionDirection = Enum.NormalId.Top, Size = seq(0.26, 0), Brightness = 3, LightEmission = 1 })
	return function(_, t)
		local grow = smooth(0, 0.6, t)
		local body = root.CFrame
		for i, s in stones do
			local a = s.turn + t * 1.25
			s.part.CFrame = C(body.Position + around(a, 3 * grow, s.high * grow + 0.25 * math.sin(t * 2 + i))) * A(t * s.spin, t * s.spin * 0.7, i)
		end
		for i, fist in fists do
			local hand = if i == 1 then limbs.right else limbs.left
			local arm = hand.Name == "Right Arm" or hand.Name == "Left Arm"
			Kit.put(fist, hand.CFrame * C(0, if arm then -0.75 else -0.15, 0) * A(math.pi, 0, 0), (if arm then 1.75 else 1.55) * grow)
		end
		cracks.CFrame = C(body.Position - up(2.86))
		ground.CFrame = C(body.Position - up(2.6))
	end
end)

function Earth.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	local rim = Kit.rim(1.8, FIRE, EDGE, 0.84)
	for i = 1, 8 do
		local a = i / 8 * TAU
		task.delay(0.1 + (i % 3) * 0.05, function()
			rim(Kit.grow("StonePillar", CFrame.lookAlong(floor + around(a, 6), around(a, 1)) * A(-0.3, 0, 0), rng:NextNumber(4, 6.5), 0.16, 0.7, if i % 2 == 0 then LAVA else STONE))
		end)
	end
	task.delay(0.14, function()
		slam(floor, 13)
		Kit.shake(floor, 1.9, 0.5)
		Kit.sound(root, "Thunder", 0.9, 0.6)
	end)
end

function Earth.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1.04)
	Kit.sound(root, "Whoosh", 0.8, 0.55 + index * 0.05)
end
function Earth.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * Kit.FLAT
	if look.Magnitude < 0.01 then return end
	local skip = Kit.people()
	local cf = CFrame.lookAlong(root.Position, look)
	for i = 1, if index == 4 then 3 else 2 do -- rock breaks out in front of the blow
		for side = if index == 4 then -1 else 0, if index == 4 then 1 else 0 do
			task.delay(i * 0.04, function()
				local floor = Kit.ground(cf * Vector3.new(side * (1.4 + i * 1.5) + (if index % 2 == 0 then 0.6 else -0.6), 0, -3 - i * 3), skip)
				Kit.grow("StonePillar", CFrame.lookAlong(floor, look) * A(-0.35, rng:NextNumber(-0.5, 0.5), 0), (if index == 4 then 3.4 else 2.6) + i * 0.9, 0.09, 0.4, if side == 0 then LAVA else STONE)
				Kit.debris(floor, 2, 0.6, 20, 0.7, ROCK)
			end)
		end
	end
	local at = Kit.ground(cf * Vector3.new(0, 0, -5), skip)
	dust(at, if index == 4 then 7 else 3, 2.6, 12, 0.7)
	if index == 4 then
		Kit.crack(at, 18, 1.6, MAIN)
		Kit.ring(at + up(0.4), 2, 22, 0.35, PALE, MAIN)
	end
	Kit.sound(root, "HitSound", if index == 4 then 0.9 else 0.45, 0.5)
end

-- Pillars shoot up one after another.
function Earth.cast.wave(c)
	local rim = Kit.rim(c.p.time + 2.4, FIRE, EDGE, 0.8)
	Kit.path(c.from, c.p.length, 9, c.p.time, function(i, floor, cf)
		local side = (if i % 2 == 0 then 1 else -1) * (0.8 + i * 0.22)
		rim(Kit.grow("StonePillar", cf * C(side, 0, 0) * A(-0.22, rng:NextNumber(-0.6, 0.6), -side * 0.03), Vector3.new(9, 8 + i * 0.75, 9), 0.1, 1.5 - i * 0.06, LAVA))
		rim(Kit.grow("StonePillar", cf * C(-side * 2.2, 0, 1.4) * A(-0.15, rng:NextNumber(-1, 1), side * 0.12), 4 + i * 0.25, 0.12, 1.4 - i * 0.06, STONE))
		if i % 3 == 2 then Kit.light(floor + up(6) - c.look * 7, MAIN, 28, 3, 1.3) end
		Kit.crack(floor, 12, 2, MAIN)
		Kit.debris(floor, 3, 1, 34, 1, ROCK)
		dust(floor, 3, 3.6, 12, 0.9)
		Kit.shake(floor, 1.2, 0.2)
		Kit.sound(floor, "HitSound", 0.5, 0.42 + i * 0.02)
	end)
	Kit.sound(c.root, "Thunder", 0.8, 0.5)
end

-- Boulders are torn out of the floor, hang for a moment and fly.
function Earth.cast.rain(c)
	local p, spots = c.p, c.data.list or {}
	local side = c.from.RightVector
	local rim = Kit.rim(0.9 + #spots * p.gap + p.time, FIRE, EDGE, 0.78)
	for i, spot in spots do
		local start = Kit.ground(c.from.Position + side * (i - (#spots + 1) / 2) * 9 + c.look * 6) -- before the hero, never between them and the camera
		local wait, fly = 0.35 + (i - 1) * p.gap, p.time
		local size = 5.4 + i * 0.3
		local rock = Kit.mesh("Boulder", C(start - up(6)), size, wait + fly + 0.1, LAVA)
		rim(rock)
		Kit.crack(start, 9, 2, MAIN)
		Kit.debris(start, 5, 0.9, 30, 0.9, ROCK)
		dust(start, 4, 3.4, 11, 0.9)
		local shine = Kit.emitter(rock, { Texture = ID.Glow, Color = GLOW, Rate = 24, Lifetime = range(0.3, 0.6), Speed = range(1, 4), SpreadAngle = Vector2.new(180, 180), Size = seq(1.1, 0), Brightness = 3, LightEmission = 1 })
		local tail = Kit.emitter(rock, Kit.with(Kit.BOOK, { Enabled = false, Texture = ID.Smoke, Color = SAND, LightEmission = 0, LightInfluence = 0.4, Rate = 46, Lifetime = range(0.4, 0.7), Speed = range(0, 2), Rotation = range(0, 360), Size = seq(4, 6), Transparency = seq(0.35, 0.6, 1) }))
		local high = start + up(9.5 + i % 2 * 1.5)
		Kit.during(wait + fly, function(t)
			local s = t * (wait + fly)
			if s < wait then
				local k = smooth(0, 0.34, s)
				local tremble = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * 0.12
				Kit.put(rock, C((start - up(5)):Lerp(high, k) + tremble) * A(s * 1.4, s * 2, i), size)
			else
				tail.Enabled = true
				local k = (s - wait) / fly
				local at = high:Lerp(spot + up(1.5), k) + up(9 * 4 * k * (1 - k))
				Kit.put(rock, C(at) * A(-s * 13, s * 2, i), size)
			end
		end, function()
			shine.Enabled, tail.Enabled = false, false
			rock:Destroy()
			slam(spot, 14)
			Kit.debris(spot + up(1), 7, 2.2, 38, 1.2, ROCK, { spread = 0.9 })
			Kit.shake(spot, 1.9, 0.35)
			Kit.sound(spot, "Thunder", 0.7, 0.55 + i * 0.05)
		end)
	end
end

-- The floor breaks and shakes, fire glows in the cracks.
function Earth.cast.skill(c)
	local p, at, R = c.p, c.at, c.p.radius
	local life = p.time + 1.2
	Kit.crack(at, R * 2.7, life, MAIN)
	Kit.crack(at, R * 1.9, life, rgb(255, 110, 30))
	Kit.crack(at, R * 1.2, life, PALE)
	Kit.light(at + up(3), MAIN, 44, 5, life)
	Kit.field(at + up(0.3), Vector3.new(R * 1.7, 0.3, R * 1.7), 44, p.time, { Color = GLOW, Size = seq(0.9, 0), Speed = range(8, 26) })
	Kit.field(at + up(0.5), Vector3.new(R * 1.7, 0.4, R * 1.7), 15, p.time, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SAND, LightEmission = 0, LightInfluence = 0.5, Lifetime = range(0.8, 1.4), Speed = range(4, 9), Rotation = range(0, 360), Size = seq(3, 6), Transparency = seq(0.35, 0.55, 1) }))
	local beats = p.ticks * 2
	local rim = Kit.rim(life + 0.6, FIRE, EDGE, 0.82)
	for i = 0, beats - 1 do
		task.delay(i * p.time / beats, function()
			for _ = 1, 2 do -- slabs jump out of the floor
				local a, far = rng:NextNumber(0, TAU), R * rng:NextNumber(0.2, 0.95)
				local spot = CFrame.lookAlong(at + around(a, far), around(a, 1))
				local size = Vector3.new(rng:NextNumber(3, 5), rng:NextNumber(3.6, 6), rng:NextNumber(2, 3))
				local slab = FX.rock(spot * C(0, -size.Y, 0), size, LAVA.Color, 1.3, 1)
				slab.Material = LAVA.Material
				rim(slab)
				Kit.tween(slab, 0.13, { CFrame = spot * A(-rng:NextNumber(0.2, 0.7), 0, rng:NextNumber(-0.3, 0.3)) * C(0, size.Y * 0.2, 0) }, BACK)
				task.delay(0.75, Kit.tween, slab, 0.4, { CFrame = spot * C(0, -size.Y, 0) })
				Kit.debris(spot.Position, 2, 0.8, 30, 0.8, ROCK)
			end
			if i % 2 == 0 then
				Kit.ring(at + up(0.4), 3, R * 2.2, 0.4, PALE, MAIN)
				Kit.shake(at, 1.7, 0.4)
				Kit.sound(at, "Thunder", 0.55, 0.42)
			end
		end)
	end
	task.delay(p.time, function()
		Blocks.crater(at, Blocks.STYLES.earth, R * 0.85, 16, 1.2)
		for i = 1, 7 do
			local a = i / 7 * TAU
			rim(Kit.grow("StonePillar", CFrame.lookAlong(at + around(a, R * 0.42), around(a, 1)) * A(-0.3, 0, 0), rng:NextNumber(8, 12), 0.12, 0.6, if i % 2 == 0 then STONE else LAVA))
		end
		slam(at, 20)
		Kit.star(at + up(2), 18, 0.22, GLOW)
		Kit.shake(at, 3, 0.6)
		Kit.sound(at, "Thunder", 1, 0.5)
	end)
end

-- Stones jump onto the hero and stay there as armour; at the end they fly apart.
local PLATES = { -- limb, offset, size
	{ "chest", C(0, 0.25, -0.75), Vector3.new(1.9, 1.5, 0.6) }, { "chest", C(0, 0.25, 0.75), Vector3.new(1.9, 1.6, 0.6) }, { "waist", C(0.7, 0, 0), Vector3.new(0.6, 1, 1.3) }, { "waist", C(-0.7, 0, 0), Vector3.new(0.6, 1, 1.3) },
	{ "chest", C(1.35, 0.85, 0) * A(0, 0, -0.5), Vector3.new(1.3, 0.8, 1.4) }, { "chest", C(-1.35, 0.85, 0) * A(0, 0, 0.5), Vector3.new(1.3, 0.8, 1.4) },
	{ "rightFoot", C(0, 0.4, -0.35), Vector3.new(0.9, 1.3, 0.6) }, { "leftFoot", C(0, 0.4, -0.35), Vector3.new(0.9, 1.3, 0.6) }, { "head", C(0, 0.55, 0.15), Vector3.new(1.4, 0.5, 1.3) },
}
function Earth.cast.four(c)
	local p, limbs = c.p, Kit.limbs(c.character)
	local floor = Kit.ground(c.from.Position)
	Kit.crack(floor, 17, 1.8, MAIN)
	dust(floor, 8, 3.6, 13, 0.9)
	Kit.ring(floor + up(0.4), 18, 2, 0.35, MAIN, PALE)
	local plates = {}
	for i, info in PLATES do
		local start = floor + around(i / #PLATES * TAU, 6)
		local plate = FX.rock(C(start), info[3] :: Vector3, LAVA.Color, p.time + 0.6, 2 + i % 2)
		plate.Material = LAVA.Material
		plates[i] = { part = plate, from = C(start) * A(i, i * 2, 0), limb = limbs[info[1] :: string], offset = info[2] }
	end
	local shine = Kit.carrier(function(x) return x end, Vector3.new(2, 4, 1.4))
	Kit.emitter(shine, { Texture = ID.Glow, Color = GLOW, Rate = 14, Lifetime = range(0.4, 0.8), Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180), Size = seq(0.5, 0), Brightness = 3, LightEmission = 1 })
	local ended = false
	Kit.during(p.time, function(t)
		local s = t * p.time
		if not c.root.Parent then ended = true end
		shine.CFrame = c.root.CFrame
		for i, plate in plates do
			local k = smooth(i * 0.02, 0.24 + i * 0.02, s)
			local goal = if plate.limb.Parent then plate.limb.CFrame * plate.offset else plate.from
			plate.part.CFrame = plate.from:Lerp(goal, k) + up(5 * k * (1 - k) * 4 * 0.6)
		end
	end, function()
		shine:Destroy()
		if ended or not c.root.Parent then
			for _, plate in plates do plate.part:Destroy() end
			return
		end
		local at = Kit.ground(c.root.Position)
		for i, plate in plates do
			local a = i / #plates * TAU
			Kit.tween(plate.part, 0.5, { CFrame = plate.part.CFrame * A(3, 2, 1) + around(a, p.radius, 2), Size = plate.part.Size * 0.3 })
		end
		slam(at, 13)
		Kit.shake(at, 2, 0.4)
		Kit.sound(c.root, "Thunder", 0.8, 0.7)
	end)
	task.delay(0.3, function()
		Kit.star(c.root.Position, 9, 0.2, GLOW)
		Kit.sound(c.root, "HitSound", 0.9, 0.4)
	end)
end

-- A fist as large as a car.
function Earth.cast.five(c)
	local at = c.at
	local foot = CFrame.lookAlong(at, -c.look)
	Kit.crack(at, 20, 2, MAIN)
	local SIZE = 15
	local fist = Kit.rim(2.1, FIRE, EDGE, 0.76)(Kit.mesh("StoneFist", foot * C(0, -9, 0), SIZE, 2, LAVA))
	Kit.move(fist, c.p.time, foot * C(0, 9.6, 0) * A(0.12, 0, 0), SIZE, BACK)
	task.delay(1.05, Kit.move, fist, 0.6, foot * C(0, -12, 0), SIZE)
	Kit.light(at + up(10) - c.look * 13, MAIN, 32, 4, 1.7)
	-- a crown of pillars bursts open round the wrist
	local ring = Kit.rim(2.1, FIRE, EDGE, 0.82)
	for i = 1, 7 do
		local a = i / 7 * TAU
		task.delay(c.p.time * 0.5 + (i % 3) * 0.03, function()
			ring(Kit.grow("StonePillar", CFrame.lookAlong(at + around(a, 6.5), around(a, 1)) * A(-0.55, 0, 0), rng:NextNumber(4.5, 6.5), 0.1, 0.9, if i % 2 == 0 then STONE else LAVA))
		end)
	end
	task.delay(c.p.time * 0.7, function()
		slam(at, 14)
		Kit.star(at + up(14), 16, 0.22, GLOW)
		Kit.ring(at + up(12), 2, 20, 0.35, PALE, MAIN)
		Blocks.crater(at, Blocks.STYLES.earth, 7.5, 9, 1.4)
		Kit.debris(at + up(2), 10, 1.5, 54, 1.3, ROCK, { spread = 0.5 })
		Kit.shake(at, 2.3, 0.4)
		Kit.sound(at, "Thunder", 0.9, 0.55)
	end)
end

-- Two palms rise on both sides, draw back and clap.
function Earth.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.earth
	local side = c.look:Cross(Kit.UP).Unit
	local SIZE, life = 29, p.time + 1.9
	Blocks.dusk(at, S, p.time + 0.8)
	Kit.film(c, { { 0, 50, 48, 9, 9, 74 }, { 1.3, 42, 46, 6, 11, 72 }, { 2.6, 16, 45, 9, 10, 72 }, { 3.6, 8, 48, 11, 9, 72 } })
	Kit.crack(at, R * 3.2, life, MAIN)
	local palms = {}
	local rim = Kit.rim(life + 0.1, FIRE, EDGE, 0.7)
	for i = 1, 2 do
		local s = i * 2 - 3
		palms[i] = { part = rim(Kit.mesh(if s > 0 then "StonePalm" else "StonePalmL", C(at - up(60)), SIZE, life, LAVA)), s = s, lamp = Kit.spot(at - up(60), 0.2, life) }
		Kit.light(palms[i].lamp, PALE, 38, 4, 1e6)
		local foot = at + side * s * (R + 6)
		Kit.crack(foot, 26, life, MAIN)
		Kit.debris(foot, 9, 1.7, 46, 1.3, ROCK, { spread = 0.8 })
		dust(foot, 10, 7, 20, 1.3)
		Kit.sound(foot, "Thunder", 0.8, 0.45)
		for j = 0, 4 do task.delay(j * 0.1, function() dust(foot, 4, 6, 14, 1, Vector3.new(8, 1, 14)) end) end
	end
	Kit.field(at + up(0.4), Vector3.new(R * 2, 0.3, R * 1.4), 50, p.time, { Color = GLOW, Size = seq(1, 0), Speed = range(8, 28) })
	Kit.light(at + up(8), MAIN, 58, 5, p.time)
	Kit.shake(at, 2.2, 0.9)
	Kit.during(life, function(t)
		local s = t * life
		local rise = smooth(0, 0.5, s)
		local draw = smooth(0.6, 1.25, s)
		local clap = math.clamp((s - (p.time - 0.2)) / 0.2, 0, 1) ^ 2
		local sink = smooth(p.time + 0.75, life, s)
		for _, palm in palms do
			local far = (R + 6 + 6 * draw) * (1 - clap) + 2.6 * clap
			local tremble = if s < p.time then Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * 0.12 * (1 + 2 * draw) else Vector3.zero
			local foot = at + side * palm.s * far + up(-SIZE * 0.95 * (1 - rise) + 3 - (SIZE + 6) * sink) + tremble
			local open = 0.85 * (1 - draw * 0.55) * (1 - clap) -- first the palms are turned to the hero, so that they can be read as hands, then to each other
			Kit.put(palm.part, CFrame.lookAlong(foot, (-side * palm.s - c.look * open).Unit) * A(-0.16 * draw * (1 - clap) + 0.06 * clap, 0, 0), SIZE)
			palm.lamp.CFrame = C(foot + up(SIZE * 0.55) - side * palm.s * 9 - c.look * 15) -- its light falls on the side that the camera sees
		end
	end, function() end)
	task.delay(p.time - 0.14, function() -- the air is pressed out
		Kit.ring(at + up(9), R * 2, 4, 0.14, MAIN, PALE)
	end)
	task.delay(p.time, function()
		local middle = at + up(10)
		Kit.star(middle, 40, 0.28, GLOW)
		Kit.glow(middle, 16, 34, 0.4, GLOW)
		Blocks.pillar(at, S, 70, 11, 0.7)
		-- no fire: the sand between the hands glows for a moment, then a cloud of it rolls out
		Kit.mist(middle, 18, 11, 60, 0.7, GLOW, { box = Vector3.new(3, 14, 8), LightEmission = 0.9, Brightness = 2.4, Transparency = seq(0.15, 0.45, 1), ZOffset = 1 })
		Kit.mist(middle, 30, 14, 46, 1.7, SAND, { box = Vector3.new(4, 16, 10), LightEmission = 0.12, LightInfluence = 0.3, Transparency = seq(0.3, 0.55, 1) })
		Blocks.crater(at, S, R * 0.95, 16, 1.9)
		Blocks.embers(middle, S, 50, 80, 1.4)
		for i = 0, 2 do -- the clap runs out between the hands as a wall of air
			task.delay(i * 0.06, function()
				Kit.burst(Kit.spot(CFrame.lookAlong(middle, side), 0.2, 1), 1, {
					Texture = ID.Ring, Color = GLOW, EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = Kit.range(0.05), Lifetime = Kit.range(0.55),
					Size = Kit.seq(6, 80 - i * 18), Transparency = Kit.seq(0, 0.4, 1), LightEmission = 1, Brightness = 3,
				})
			end)
		end
		Kit.debris(middle, 16, 2.2, 62, 1.6, ROCK, { spread = 1.4 })
		Kit.debris(middle, 8, 3.4, 46, 1.6, LAVA.Color, { spread = 1.2, props = { Material = LAVA.Material, Color = LAVA.Color } })
		dust(at, 22, 11, 46, 1.6)
		slam(at, 24)
		Blocks.lamp(middle, PALE, 9, 0.8)
		Kit.shake(at, 4.4, 0.9)
		Kit.sound(at, "Thunder", 1, 0.5)
		Kit.sound(at, "HitSound", 1, 0.35)
	end)
end

return Earth
