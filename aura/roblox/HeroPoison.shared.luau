-- Poison: two snakes look over the shoulders; an acid bomb, vines, a cloud, a giant snake, a swarm and a hydra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(220, 255, 140), rgb(130, 230, 30), rgb(110, 30, 160)
local ACID, FUME, VENOM = colors(PALE, MAIN), colors(rgb(150, 210, 70), rgb(70, 40, 110)), colors(MAIN, DEEP)
local SKIN = colors(rgb(120, 205, 60))
local TOXIC = colors(rgb(150, 235, 50), rgb(60, 130, 24)) -- a fume that glows
local WORLD = Enum.ParticleOrientation.FacingCameraWorldUp

local Poison = { cast = {}, cue = {} }

local function splat(at: Vector3, size: number)
	Kit.flip(at + up(size * 0.42), ID.Splash, size, 0.7, ACID, { Rotation = range(-6, 6), Orientation = WORLD, LightEmission = 0.3, Brightness = 1.6 }, 2)
	FX.burst(Kit.spot(at + up(0.5), Vector3.new(size * 0.3, 0.2, size * 0.3), 1.6), math.floor(size * 1.3), {
		Texture = ID.Glow, Color = ACID, LightEmission = 0.6, Lifetime = range(0.5, 1.1), Speed = range(size, size * 3.2), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top,
		Acceleration = up(-52), Size = seq(0.36, 0.26, 0), Brightness = 2.5,
	})
	Kit.ring(at + up(0.3), 1, size * 2, 0.45, PALE, MAIN)
end
local function bubbles(at: Vector3, radius: number, rate: number, time: number)
	Kit.field(at + up(0.3), Vector3.new(radius * 1.5, 0.2, radius * 1.5), rate, time, { Texture = ID.Bubble, Color = colors(PALE), LightEmission = 0.5, Speed = range(2, 6), Size = seq(0.4, 1.6), Transparency = seq(0, 0.1, 1), Brightness = 1.6 })
end

Poison.aura = Kit.aura("poison", function(character, root, limbs, keep)
	local snakes = {}
	for i = 1, 2 do
		local s = Kit.serpent(root.Position, { head = "Snake", size = 1.75, count = 6, width = function(k) return 0.34 + 0.32 * math.sin(math.min(k * 1.1, 1) * math.pi * 0.7) end, color = SKIN, life = 1e6, repeats = 1, lit = 0.35 })
		keep(s.rope.holder) keep(s.top) keep(s.jaw)
		snakes[i] = s
	end
	local fog = Kit.carrier(keep, Vector3.new(4.4, 0.3, 4.4))
	Kit.emitter(fog, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = FUME, LightEmission = 0.15, LightInfluence = 0.2, Rate = 6, Lifetime = range(0.9, 1.4), Speed = range(0.6, 1.8), EmissionDirection = Enum.NormalId.Top, Rotation = range(0, 360), Size = seq(1.4, 2.8), Transparency = seq(0.55, 0.75, 1), ZOffset = -1 }))
	Kit.emitter(fog, { Texture = ID.Bubble, Color = colors(PALE), Rate = 5, Lifetime = range(0.8, 1.6), Speed = range(1, 3), EmissionDirection = Enum.NormalId.Top, Size = seq(0.2, 0.55), Transparency = seq(0, 0.2, 1), LightEmission = 0.5, Brightness = 1.6 })
	local pool = keep((Kit.floor(root.Position, ID.Puddle, 1, 6.4, 0.6, 1e6, MAIN, { bright = 1, clear = 0.4 })))
	return function(_, t)
		local grow = smooth(0, 0.8, t)
		local body = root.CFrame
		for i, snake in snakes do
			local s = i * 2 - 3
			local sway = math.sin(t * 1.9 + i * 2.2)
			local neck = body * Vector3.new(s * (1.75 + 0.25 * sway), 2.15 + 0.3 * math.sin(t * 2.6 + i), -0.35 + 0.3 * math.cos(t * 1.6 + i))
			local base, bend = body * Vector3.new(s * 0.3, -0.7, 0.6), body * Vector3.new(s * 1.9, 0.4, 1.7)
			local points = {}
			for j = 0, 6 do
				local k = j / 6
				points[j + 1] = base * ((1 - k) ^ 2) + bend * (2 * k * (1 - k)) + neck * (k * k) + body.RightVector * math.sin(t * 3.2 - j * 1.1 + i) * 0.16
			end
			local flick = math.max(math.sin(t * 1.3 + i * 3), 0) ^ 6
			snake.set(points, 6 + 30 * flick, grow, (body.LookVector + body.RightVector * s * (0.12 + 0.2 * sway) + up(-0.12 + 0.12 * sway)))
		end
		fog.CFrame = C(body.Position - up(2.5))
		pool.CFrame = C(body.Position - up(2.86)) * A(0, t * 0.15, 0)
	end
end)

function Poison.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	Kit.floor(floor, ID.Puddle, 2, 17, 0.5, 1.8, MAIN, { bright = 1.5, close = 0.5 })
	splat(floor, 13)
	bubbles(floor, 7, 40, 0.8)
	Kit.smoke(floor + up(1), 10, 6, 11, 1.2, FUME)
	for i = 1, 5 do
		local a = i / 5 * TAU
		task.delay(0.1 + i * 0.04, Kit.grow, "Thorn", CFrame.lookAlong(floor + around(a, 5), around(a, 1)) * A(-0.5, 0, 0), 3.6, 0.12, 0.5)
	end
	Kit.sound(root, "Whoosh", 1, 0.5)
end

-- A snake that darts out and is gone. `from` looks where it bites.
local function dart(from: CFrame, size: number, length: number, out: number, stay: number, bow: Vector3?, dive: boolean?)
	local life = out + stay + 0.35
	local snake = Kit.serpent(from.Position, { head = "Snake", size = size, count = 9, width = function(k) return size * (0.16 + 0.26 * math.min(k * 2, 1)) end, color = SKIN, life = life + 0.1, repeats = 0.8, lit = 0.35, round = size > 8, spikes = if size > 8 then { from = 2, color = rgb(140, 40, 200), high = 0.9, long = 0.9 } else nil })
	local bend = bow or Vector3.zero
	Kit.during(life, function(t)
		local s = t * life
		local gone = smooth(out + stay, life, s)
		local far = length * (if s < out then 1 - (1 - s / out) ^ 2 elseif dive then 1 else 1 - gone)
		local down = if dive then up(-size * 1.6 * gone) else Vector3.zero -- the great one sinks into the ground instead of coming back
		local points = {}
		for i = 0, 9 do
			local k = i / 9
			points[i + 1] = from * Vector3.new(math.sin(k * 7 + s * 9) * size * 0.16 * (1 - k), math.cos(k * 6 + s * 6) * size * 0.1 * (1 - k), -far * k) + bend * (4 * k * (1 - k) * far / length) + down
		end
		snake.set(points, if s < out * 0.75 then 46 else 46 * (1 - smooth(out * 0.75, out + 0.05, s)), 0.35 + 0.65 * smooth(0, out * 0.6, s), from.LookVector)
	end, function() end)
	return snake
end

function Poison.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1)
	Kit.sound(root, "Whoosh", 0.55, 0.95 + index * 0.08)
end
function Poison.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * Kit.FLAT
	if look.Magnitude < 0.01 then return end
	local seat = CFrame.lookAlong(root.Position, look)
	local side = if index % 2 == 0 then -1 else 1
	local at = seat * Vector3.new(0, 0.4, -5)
	if index < 4 then
		dart(seat * C(side * 1.6, 1.6, 0.4) * A(-0.16, side * 0.22, 0), 2.7, 7.5, 0.09, 0.05)
	else
		for s = -1, 1, 2 do dart(seat * C(s * 2, 2, 0.4) * A(-0.12, s * 0.26, 0), 4, 12, 0.1, 0.12, seat.RightVector * s * 2) end
		splat(Kit.ground(at), 9)
		Kit.smoke(at, 5, 4, 8, 0.8, FUME)
	end
	Kit.sparks(at, if index == 4 then 18 else 7, 26, 0.6, 0.45, ACID, { Acceleration = up(-30) })
end

-- Spits a bomb of acid that leaves a puddle: a lump of wobbling drops, not a ball.
local LUMPS = { { 0, 0, 0, 1 }, { 0.42, 0.3, 0.2, 0.66 }, { -0.4, 0.34, -0.2, 0.58 }, { 0.12, -0.44, 0.32, 0.62 }, { -0.3, -0.26, -0.4, 0.54 }, { 0.28, 0.06, -0.5, 0.48 }, { -0.16, 0.12, 0.52, 0.5 } } -- where they sit, how large they are
function Poison.cast.wave(c)
	local p, at = c.p, c.at
	local from = c.from * Vector3.new(0.8, 1.2, -1.6)
	local lumps = {}
	for i = 1, #LUMPS do lumps[i] = Kit.sphere(from, 1, if i == 1 then rgb(48, 120, 4) elseif i % 2 == 0 then rgb(96, 190, 18) else rgb(66, 150, 8), 0, p.time + 0.1) end
	local ball = lumps[1]
	local skin = Kit.sphere(from, 3, PALE, 0, p.time + 0.1)
	skin.Material = Enum.Material.ForceField -- only its edge shines
	Kit.streak(ball, 1.5, 0.3, MAIN, DEEP)
	Kit.light(ball, MAIN, 18, 3, p.time + 0.1)
	Kit.emitter(ball, { Texture = ID.Glow, Color = ACID, Rate = 60, Lifetime = range(0.3, 0.6), Speed = range(0, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-20), Size = seq(0.9, 0), Brightness = 2.5, LightEmission = 0.7 })
	Kit.emitter(ball, { Texture = ID.Dust, Color = TOXIC, LightEmission = 0.4, LightInfluence = 0, Rate = 30, Lifetime = range(0.4, 0.7), Speed = range(0, 1), Rotation = range(0, 360), Size = seq(2.4, 4), Transparency = seq(0.5, 0.75, 1) })
	local far = (at - from).Magnitude
	Kit.during(p.time, function(t)
		local cf = C(from:Lerp(at + up(0.6), t) + up(4 * t * (1 - t) * (4 + far * 0.16))) * A(t * 9, t * 5, 0)
		local swell = 0.5 + 0.5 * smooth(0, 0.25, t)
		for i, l in LUMPS do
			local w = l[4] * (1 + 0.14 * math.sin(t * 34 + i * 2)) * 2.7 * swell
			lumps[i].CFrame, lumps[i].Size = cf * C(l[1] * 2.7 * swell, l[2] * 2.7 * swell, l[3] * 2.7 * swell), Vector3.one * w
		end
		skin.CFrame, skin.Size = cf, Vector3.one * 4.9 * swell
	end, function()
		for _, l in lumps do l:Destroy() end
		skin:Destroy()
		splat(at, 16)
		for i = 1, 5 do splat(at + around(i / 5 * TAU, p.radius * 0.6), 7) end
		Kit.floor(at, ID.Puddle, 4, p.radius * 2.2, 0.3, p.stay + 0.3, MAIN, { bright = 1.4, close = 0.5 })
		bubbles(at, p.radius, 26, p.stay)
		Kit.field(at + up(0.5), Vector3.new(p.radius * 1.4, 0.3, p.radius * 1.4), 7, p.stay, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = FUME, LightEmission = 0.15, Rotation = range(0, 360), Speed = range(1, 4), Lifetime = range(1, 1.6), Size = seq(3, 6), Transparency = seq(0.8, 0.65, 1) }))
		Kit.smoke(at + up(2), 8, 6, 14, 1.1, FUME)
		Kit.star(at + up(1), 11, 0.2, ACID)
		Kit.light(at + up(3), MAIN, 26, 4, p.stay)
		Kit.shake(at, 1.4, 0.3)
		Kit.sound(at, "HitSound", 0.9, 0.6)
	end)
	Kit.sound(c.root, "Whoosh", 0.8, 0.8)
end

-- Vines crawl out of the middle and wind themselves round everybody.
function Poison.cast.rain(c)
	local p, at, R = c.p, c.at, c.p.radius
	local life = p.time + 0.5
	Kit.floor(at, ID.Puddle, 3, R * 2.2, 0.4, life, DEEP, { bright = 1.3, close = 0.5 })
	Kit.crack(at, R * 1.7, life, MAIN)
	Kit.light(at + up(7), MAIN, 34, 5, life)
	Kit.field(at + up(0.5), Vector3.new(R * 1.5, 0.3, R * 1.5), 16, p.time, { Color = colors(rgb(236, 170, 255), rgb(170, 50, 255)), Size = seq(0.55, 0), Speed = range(3, 9) })
	local goals = {}
	for _, target in c.data.list or {} do
		local root = Kit.rootOf(target)
		if root then table.insert(goals, root) end
	end
	local count = #goals + math.max(8 - #goals, 4)
	for i = 1, count do
		local root = goals[i]
		local a = i / count * TAU + 0.4
		local finish = if root then root.Position - up(2.6) else at
		local twist, tall = rng:NextNumber(0.3, 0.8) * (if i % 2 == 0 then 1 else -1), rng:NextNumber(10, 14)
		local rope = Kit.rope(6, at, { texture = ID.Vine, width = function(k) return 3.9 - 2.3 * k end, life = life + 0.1, repeats = 1.2, lit = 0.1, glow = 0.1, bright = 2.1 })
		local vein = Kit.rope(6, at, { texture = ID.Stream, width = function(k) return 0.85 - 0.45 * k end, color = VENOM, life = life + 0.1, repeats = 1, speed = -2.5, glow = 0.9, clear = 0.15, bright = 2.4, z = 0.6 }) -- venom runs up inside
		local bud = Kit.mesh("Drop", C(0, -500, 0), 0.1, life + 0.1, Kit.neon(rgb(196, 58, 255))) -- and gathers in the tip
		local bend = around(a + 1.57, rng:NextNumber(2, 5) * (if i % 2 == 0 then 1 else -1))
		Kit.during(life, function(t)
			local s = t * life
			local reach = smooth(0, 0.34, s)
			local points = {}
			local high = tall * (1 - 0.85 * smooth(p.time - 0.12, p.time + 0.08, s)) -- all of them lash down at the end
			for j = 0, 6 do
				local k = j / 6 * reach
				if root then -- jumps at somebody in a high bow
					points[j + 1] = at:Lerp(finish, k) + bend * (4 * k * (1 - k)) + up(0.4 + 5 * math.sin(k * math.pi))
				else -- rises like a claw and sways
					points[j + 1] = at + around(a + twist * k + 0.1 * k * math.sin(s * 3 + i), R * (0.2 + 0.66 * k ^ 1.5), 0.2 + high * math.sin(k * 2.3))
				end
			end
			local whole = 1 - smooth(life - 0.3, life, s)
			rope.set(points, whole)
			vein.set(points, whole)
			local tip, way = points[7], points[7] - points[6]
			Kit.put(bud, Kit.upright(tip, way, c.look), Vector3.new(1.5, 2.6, 1.5) * (0.85 + 0.2 * math.sin(s * 8 + i)) * smooth(0.2, 0.5, s) * whole + Vector3.one * 0.05)
		end, function() end)
		if root then
			local coil = Kit.mesh("VineCoil", C(0, -500, 0), 0.1, life + 0.1)
			local wide = 4.4 + (root.Parent and root.Parent:GetAttribute("Radius") or 0) * 1.6
			Kit.during(life, function(t)
				local s = t * life
				if not root.Parent then return end
				local tight = 1 + 0.05 * math.sin(s * 9) - 0.14 * smooth(p.time - 0.3, p.time, s)
				Kit.put(coil, C(root.Position - up(2.9)) * A(0, i + 2 * smooth(0.2, 0.55, s), 0), Vector3.new(wide * tight, 5.4 * smooth(0.22, 0.6, s) * (1 - smooth(p.time, life, s)) + 0.05, wide * tight))
			end, function() end)
			task.delay(0.35, function()
				Kit.sparks(root.Position, 12, 24, 0.7, 0.5, ACID)
				Kit.sound(root, "HitSound", 0.5, 0.8)
			end)
		end
	end
	for i = 1, 14 do -- thorns stay standing between them
		local a, far = rng:NextNumber(0, TAU), R * rng:NextNumber(0.25, 0.95)
		task.delay(0.2 + i * 0.03, Kit.grow, "Thorn", CFrame.lookAlong(at + around(a, far), around(a, 1)) * A(-rng:NextNumber(0, 0.6), 0, 0), rng:NextNumber(2, 3.8), 0.14, p.time - 0.6)
	end
	Kit.shake(at, 1.1, 0.4)
	Kit.sound(at, "Whoosh", 1, 0.45)
	task.delay(p.time, function()
		splat(at, 15)
		Kit.ring(at + up(0.5), 3, R * 2.5, 0.4, PALE, MAIN)
		Kit.smoke(at + up(1), 9, 6, 16, 1, FUME, { box = Vector3.new(R, 1, R) })
		Kit.shake(at, 1.8, 0.35)
		Kit.sound(at, "HitSound", 1, 0.5)
	end)
end

-- A cloud that eats away whoever breathes it.
function Poison.cast.skill(c)
	local p, at, R = c.p, c.at, c.p.radius
	Kit.floor(at, ID.Puddle, 4, R * 2.1, 0.6, p.time + 0.6, MAIN, { bright = 0.9, clear = 0.25, close = 0.6 })
	Kit.floor(at, "rbxassetid://__SEALPOISON__", 3, R * 1.9, 0.6, p.time + 0.5, WHITE, { bright = 1.2, spin = 0.07, close = 0.5, high = 0.2, clear = 0.2 })
	local low = Kit.spot(at + up(2.2), Vector3.new(R * 1.55, 2.6, R * 1.55), p.time + 3)
	local clouds = Kit.emitter(low, Kit.with(Kit.BOOK, { Texture = ID.Smoke, FlipbookMode = Enum.ParticleFlipbookMode.PingPong, Color = FUME, LightEmission = 0.12, LightInfluence = 0.2, Rate = 16, Lifetime = range(1.6, 2.4), Speed = range(0.6, 2.4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-24, 24), Size = seq(4, 8.5, 9.5), Transparency = seq(1, 0.5, 0.5, 1) }))
	local glowing = Kit.emitter(low, { Texture = ID.Dust, Color = TOXIC, LightEmission = 0.45, LightInfluence = 0, Rate = 26, Lifetime = range(1.4, 2.2), Speed = range(0.6, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-30, 30), Size = seq(5, 9, 11), Transparency = seq(1, 0.55, 0.6, 1), Brightness = 1.3, ZOffset = 0.5 })
	glowing:Emit(math.floor(16 * FX.quality))
	clouds:Emit(math.floor(14 * FX.quality))
	local wisps = Kit.emitter(low, Kit.with(Kit.BOOK, { Texture = ID.Wisp, Color = ACID, LightEmission = 0.9, Rate = 10, Lifetime = range(0.8, 1.2), Speed = range(1, 3), EmissionDirection = Enum.NormalId.Top, Size = seq(3, 5), Transparency = seq(0.3, 1), Brightness = 2, ZOffset = 1 }))
	bubbles(at, R, 28, p.time)
	Kit.light(at + up(4), MAIN, 40, 3, p.time + 0.5)
	task.delay(p.time, function() clouds.Enabled, glowing.Enabled, wisps.Enabled = false, false, false end)
	Kit.ring(at + up(0.5), 3, R * 2.4, 0.5, PALE, MAIN)
	Kit.sound(at, "Whoosh", 1, 0.35)
end

-- A snake as thick as a tree lunges past the hero.
function Poison.cast.four(c)
	local p = c.p
	local seat = CFrame.lookAlong(c.from.Position + up(1.2), c.look)
	dart(seat * C(3.4, -5.6, -1.5) * A(0.083, 0.05, 0), 11.5, p.length, p.time, 0.62, up(9) + seat.RightVector * 6, true) -- out of the ground beside the hero, in a high arc past the shoulder, so he sees it whole
	local floor = Kit.ground(seat * Vector3.new(3, 0, -3))
	Kit.floor(floor, ID.Puddle, 2, 12, 0.2, 1.3, DEEP, { bright = 1.5, close = 0.4 })
	Kit.smoke(floor + up(1), 6, 5, 11, 0.9, FUME)
	Kit.path(c.from, p.length, 6, p.time, function(_, at)
		Kit.smoke(at + up(0.6), 2, 4, 9, 0.8, FUME)
		Kit.sparks(at + up(1), 6, 24, 0.7, 0.5, ACID, { Acceleration = up(-30) })
		Kit.shake(at, 0.9, 0.2)
	end)
	task.delay(p.time * 0.85, function()
		local at = Kit.ground(seat * Vector3.new(0, 0, -p.length))
		splat(at, 14)
		Kit.crack(at, 14, 1.3, MAIN)
		Kit.shake(at, 1.8, 0.35)
		Kit.sound(at, "HitSound", 1, 0.55)
	end)
	Kit.sound(c.root, "Whoosh", 1, 0.55)
end

-- Wasps: they pour out from behind the hero's back, whirl round him once and hunt whoever is next.
function Poison.cast.five(c)
	local p = c.p
	local life = p.time + 0.5
	local start = c.from.Position + up(2.4)
	local hive = Kit.spot(start, 9, life + 1)
	local wasps = { Texture = ID.Wasp, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = range(30), FlipbookStartRandom = true, LightEmission = 0, LightInfluence = 0, SpreadAngle = Vector2.new(180, 180), Rotation = range(-60, 60), ZOffset = 1 }
	local swarm = Kit.emitter(hive, Kit.with(wasps, { Rate = 80, Lifetime = range(0.3, 0.5), Speed = range(4, 14), Size = seq(2.2), Transparency = seq(0.2, 0, 0, 0.5), Brightness = 1.1 }))
	local large = Kit.emitter(hive, Kit.with(wasps, { Rate = 16, Lifetime = range(0.35, 0.6), Speed = range(6, 16), Size = seq(3), Transparency = seq(0.3, 0, 0, 0.6), Brightness = 1.2, ZOffset = 2 }))
	local haze = Kit.emitter(hive, { Texture = ID.Dust, Color = TOXIC, LightEmission = 0.45, LightInfluence = 0, Rate = 26, Lifetime = range(0.5, 0.9), Speed = range(1, 4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(4, 7), Transparency = seq(0.55, 0.7, 1), ZOffset = -1 })
	local specks = Kit.emitter(hive, { Texture = ID.Glow, Color = ACID, LightEmission = 1, Rate = 60, Lifetime = range(0.3, 0.6), Speed = range(6, 18), SpreadAngle = Vector2.new(180, 180), Size = seq(0.5, 0), Brightness = 4 })
	Kit.light(hive, MAIN, 26, 4, life)
	local leaders = {} -- the largest of them can be seen one by one: they look where they fly and leave a trail
	for i = 1, if FX.quality < 0.6 then 5 else 9 do
		local spot = Kit.spot(start, 0.2, life + 0.6)
		Kit.streak(spot, 0.75, 0.42, PALE, MAIN)
		local board, images = Kit.picture(ID.Wasp, 1.3, life + 0.2)
		for _, image in images do image.ImageRectSize = Vector2.new(256, 256) end
		board.Size = Vector3.new(5.4, 5.4, 0.05)
		leaders[i] = { spot = spot, board = board, images = images }
	end
	c.swarm = { at = start, goal = start, speed = p.speed }
	local side = c.from.RightVector
	Kit.during(life, function(t, dt)
		local s, w = t * life, c.swarm
		local way = w.goal - w.at
		if way.Magnitude > 0.05 then w.at += way.Unit * math.min(way.Magnitude, w.speed * 1.2 * dt) end
		local out = 1 - smooth(0.35, 0.95, s) -- first round the hero, where he sees them
		local at = w.at + Vector3.new(math.sin(s * 5), 0.6 * math.sin(s * 7), math.cos(s * 4)) * 0.7 + up(1.6) + (side * 6 * math.cos(s * 9) + c.look * (2.6 + 2.6 * math.sin(s * 9))) * out
		hive.CFrame = C(at)
		local eye = workspace.CurrentCamera.CFrame.Position
		for i, l in leaders do
			local was = l.spot.Position
			local now = at + Vector3.new(math.sin(s * (7 + i * 0.8) + i), math.sin(s * (5 + i * 0.7) + i * 2) * 0.75, math.cos(s * (6 + i * 0.8) + i)) * 6.4
			l.spot.CFrame = C(now)
			l.way = ((l.way or c.look):Lerp(now - was, 0.35))
			local view = eye - now
			if view.Magnitude > 1 and l.way.Magnitude > 0.01 and math.abs(l.way.Unit:Dot(view.Unit)) < 0.98 then l.board.CFrame = CFrame.lookAt(now + view.Unit * 0.5, eye, l.way) end
			for _, image in l.images do image.ImageRectOffset = Vector2.new(256 * (math.floor(s * 28 + i) % 2), 0) end
		end
	end, function()
		swarm.Enabled, large.Enabled, haze.Enabled, specks.Enabled = false, false, false, false
		Kit.sparks(hive.Position, 22, 34, 0.8, 0.6, ACID)
	end)
	for i = 0, math.floor(p.time / 0.4) do task.delay(i * 0.4, function() if hive.Parent then Kit.sound(hive, "Whoosh", 0.35, 2.6 + (i % 2) * 0.3) end end) end
end
function Poison.cue.five(c, place: Vector3)
	if not c.swarm then return end
	c.swarm.goal = place
	Kit.sparks(place, 7, 24, 0.7, 0.4, ACID)
	Kit.star(place, 4.5, 0.14, ACID)
end

-- The hydra: three heads rise out of a swamp.
function Poison.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.poison
	local life = p.time + 1.3
	Blocks.dusk(at, S, p.time + 0.5)
	Kit.film(c, { { 0, 20, 38, 6, 8, 74 }, { 2.4, 64, 37, 6, 9, 72 }, { 4.8, 116, 39, 9, 8, 72 }, { 5.3, 126, 42, 11, 8, 72 } })
	Kit.floor(at, ID.Puddle, 5, R * 2.5, 0.7, life, MAIN, { bright = 1.4, close = 0.8 })
	Kit.floor(at, ID.Swirl, 4, R * 1.9, 0.7, life, DEEP, { bright = 1.5, spin = 0.3, close = 0.7, high = 0.2, clear = 0.15 })
	Kit.crack(at, R * 2.6, 2.4, MAIN)
	bubbles(at, R, 60, p.time)
	Kit.field(at + up(0.6), Vector3.new(R * 1.6, 0.4, R * 1.6), 14, p.time, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = FUME, LightEmission = 0.12, Rotation = range(0, 360), Speed = range(2, 6), Lifetime = range(1.2, 2), Size = seq(5, 9), Transparency = seq(1, 0.6, 1), ZOffset = -2 }))
	Kit.light(at + up(8), MAIN, 58, 4, life)
	splat(at, 22)
	Kit.shake(at, 2.2, 0.7)
	Kit.sound(at, "Thunder", 0.9, 0.45)
	local SIZE = 8.5
	c.heads = {}
	for i = 1, 3 do
		local a = i / 3 * TAU + c.data.seed % 6
		local h = { bite = -9, spot = at, a = a }
		c.heads[i] = h
		local foot = at + around(a, R * 0.22) - up(4)
		local snake = Kit.serpent(at, { head = "Snake", size = SIZE, count = 9, width = function(k) return SIZE * (0.5 - 0.16 * k) end, color = SKIN, life = life + 0.1, repeats = 0.8, lit = 0.35, spikes = { from = 1, color = rgb(140, 40, 200), high = 1.2, long = 1.1 } })
		local look, now = around(a, 1), 0
		task.delay(0.1 + i * 0.14, splat, foot + up(4), 15)
		Kit.during(life, function(t, dt)
			now = t * life
			local rise = smooth(0.1 + i * 0.14, 0.85 + i * 0.1, now) * (1 - smooth(p.time + 0.45, life, now))
			local sway = around(a, R * 0.42 + 2 * math.sin(now * 1.9 + i)) + around(a + 1.57, 3.4 * math.sin(now * 1.4 + i * 2))
			local high = at + sway + up(17 + 2.5 * math.sin(now * 2.3 + i * 1.7) + (i - 2) * 2)
			local b = now - h.bite -- the bite: back, down in 0.22 s, a moment there, up again
			local down = if b < 0 or b > 1 then 0 elseif b < 0.22 then (b / 0.22) ^ 2 else 1 - smooth(0.34, 0.95, b)
			local goal = h.spot + up(2.6)
			local neck = foot:Lerp(high, rise):Lerp(goal, down)
			local aim = if down > 0.02 then (goal - high) else (around(a, 1) + up(-0.35))
			look = look:Lerp(aim.Unit, math.min(dt * (if b >= 0 and b < 0.4 then 26 else 7), 1))
			local mid = foot:Lerp(neck, 0.5) + up(8 * rise * (1 - down * 0.2)) + around(a + math.pi, 3 * rise * (1 - down))
			local points = {}
			for j = 0, 9 do
				local k = j / 9
				points[j + 1] = foot * ((1 - k) ^ 2) + mid * (2 * k * (1 - k)) + neck * (k * k)
			end
			local open = if b >= -0.05 and b < 0.2 then 54 elseif b >= 0.2 and b < 0.4 then 4 else 10 + 9 * math.max(math.sin(now * 1.7 + i * 2), 0)
			snake.set(points, open, math.max(rise, 0.05), look.Unit)
		end, function() end)
	end
	c.clock = os.clock()
end
function Poison.cue.ult(c, number: number, spot: Vector3)
	if not c.heads then return end
	local now = os.clock() - c.clock
	for i, head in c.heads do
		if number == 0 or number == i then head.bite, head.spot = now, if number == 0 then spot + around(i / 3 * TAU, 3) else spot end
	end
	local R = c.p.radius
	task.delay(if number == 0 then 0.24 else 0.2, function()
		if number > 0 then
			splat(spot, 13)
			Kit.crack(spot, 14, 1.4, MAIN)
			Kit.star(spot + up(1.5), 10, 0.2, ACID)
			Kit.shake(spot, 1.6, 0.25)
			Kit.sound(spot, "HitSound", 0.9, 0.55)
			return
		end
		splat(spot, 30)
		for i = 1, 9 do splat(spot + around(i / 9 * TAU, R * 0.7), 12) end
		Blocks.pillar(spot, Blocks.STYLES.poison, 80, 13, 0.9)
		Blocks.booms(spot + up(3), Blocks.STYLES.poison, 8, 11, 36, 0.3, 0.9)
		Blocks.embers(spot + up(2), Blocks.STYLES.poison, 50, 74, 1.4)
		Kit.smoke(spot + up(3), 14, 11, 30, 1.6, FUME)
		Kit.ring(spot + up(0.7), 4, R * 3.4, 0.55, PALE, MAIN)
		Kit.star(spot + up(4), 34, 0.28, ACID)
		Kit.shake(spot, 4, 0.8)
		Kit.sound(spot, "Thunder", 1, 0.6)
	end)
end

return Poison
