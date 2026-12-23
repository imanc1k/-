-- Water: two streams circle the hero; a tidal wave, geysers, a whirlpool, a shark, a bubble and Leviathan.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(214, 252, 255), rgb(40, 190, 255), rgb(0, 90, 200)
local FOAM, WET, SEA = colors(WHITE, PALE), colors(PALE, MAIN), colors(MAIN, DEEP)
local WORLD = Enum.ParticleOrientation.FacingCameraWorldUp

local Water = { cast = {}, cue = {} }

-- Water thrown up: a picture of a splash, drops and a ring on the floor.
local function splash(at: Vector3, size: number, drops: number?)
	Kit.flip(at + up(size * 0.42), ID.Splash, size, 0.75, WET, { Rotation = range(-6, 6), Orientation = WORLD, LightEmission = 0.25, Brightness = 1.5 }, 2)
	FX.burst(Kit.spot(at + up(0.4), Vector3.new(size * 0.4, 0.2, size * 0.4), 1.8), drops or math.floor(size * 1.4), {
		Texture = ID.Glow, Color = WET, LightEmission = 0.5, Lifetime = range(0.5, 1.2), Speed = range(size * 1.4, size * 4), SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top,
		Acceleration = up(-58), Size = seq(0.36, 0.26, 0), Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1),
	})
	Kit.ring(at + up(0.3), 1, size * 2.2, 0.5, PALE, MAIN)
end
local function crown(at: Vector3, size: number, time: number) -- a crown of water that opens
	local part = Kit.mesh("Crown", C(at) * A(0, rng:NextNumber(0, 6), 0), Vector3.new(size * 0.4, 0.2, size * 0.4), time + 0.1, { Material = Enum.Material.Neon, Color = rgb(24, 98, 170), Transparency = 0.35 }) -- no glass: it hides every particle behind it
	Kit.move(part, time * 0.45, C(at), Vector3.new(size, size * 0.95, size))
	task.delay(time * 0.45, function()
		Kit.move(part, time * 0.55, C(at - up(0.6)), Vector3.new(size * 1.25, size * 0.08, size * 1.25), Enum.EasingStyle.Sine)
		Kit.tween(part, time * 0.55, { Transparency = 1 })
	end)
end
local function column(at: Vector3, height: number, width: number, life: number) -- a jet of water
	local holder = Kit.spot(at, 0.2, life + 0.1)
	local foot, top = Instance.new("Attachment"), Instance.new("Attachment")
	foot.Parent, top.Parent = holder, holder
	local beams = {}
	for i, layer in { { DEEP, 1.25, 0.25 }, { MAIN, 1, 0.1 }, { PALE, 0.5, 0.05 } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture = foot, top, ID.Stream
		b.TextureMode, b.TextureLength, b.TextureSpeed = Enum.TextureMode.Static, 20, 3 + i
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Brightness = true, 0.35, 0.1, 1.5
		b.Color, b.Transparency = ColorSequence.new(layer[1] :: Color3), NumberSequence.new(layer[3] :: number, 0.35)
		b.Width0, b.Width1, b.ZOffset = width * (layer[2] :: number), width * (layer[2] :: number) * 1.35, i * 0.1
		b.Parent = holder
		table.insert(beams, b)
	end
	local spray = Kit.spot(at, Vector3.new(width * 0.8, 0.4, width * 0.8), life + 1.2)
	Kit.emitter(spray, { Texture = ID.Glow, Color = WET, LightEmission = 0.5, Rate = 70, Lifetime = range(0.4, 0.8), Speed = range(8, 18), SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top, Acceleration = up(-50), Size = seq(0.6, 0), Brightness = 2 })
	local mist = Kit.emitter(spray, { Texture = ID.Dust, Color = WET, LightEmission = 0.4, Rate = 16, Lifetime = range(0.4, 0.7), Speed = range(3, 8), SpreadAngle = Vector2.new(90, 90), Rotation = range(0, 360), Size = seq(width * 0.5, width), Transparency = seq(0.5, 0.75, 1) })
	Kit.during(life, function(t)
		local h = height * smooth(0, 0.16, t) * (1 - smooth(0.62, 1, t))
		top.Position = up(h)
		spray.CFrame = C(at + up(h))
		if t > 0.62 then
			local thin = 1 - 0.8 * smooth(0.62, 1, t)
			for i, b in beams do b.Width0, b.Width1 = width * thin, width * thin * 1.3 end
		end
	end, function()
		mist.Enabled = false
		for _, e in spray:GetChildren() do (e :: any).Enabled = false end
	end)
end

Water.aura = Kit.aura("water", function(character, root, limbs, keep)
	local rings = {}
	for i = 1, 2 do
		local rope = Kit.rope(8, root.Position, { texture = ID.Stream, width = if i == 1 then 0.95 else 0.7, color = if i == 1 then WET else SEA, life = 1e6, repeats = 1, speed = 1.6, glow = 0.35, clear = 0.12, bright = 1.6 })
		keep(rope.holder)
		rings[i] = rope
	end
	local drops = Kit.carrier(keep, Vector3.new(4.6, 0.4, 4.6))
	Kit.emitter(drops, { Texture = ID.Glow, Color = WET, Rate = 12, Lifetime = range(0.4, 0.8), Speed = range(0, 2), Acceleration = up(-24), Size = seq(0.24, 0.16, 0), Brightness = 2, LightEmission = 0.5 })
	Kit.emitter(drops, { Texture = ID.Bubble, Rate = 4, Lifetime = range(1, 1.8), Speed = range(1.5, 3.4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Size = seq(0.16, 0.42), Transparency = seq(0.1, 0.2, 1), LightEmission = 0.3, Brightness = 1.4 })
	local pool = keep((Kit.floor(root.Position, ID.Swirl, 1, 7, 0.6, 1e6, MAIN, { bright = 1.1, clear = 0.45 })))
	return function(_, t)
		local grow = smooth(0, 0.8, t)
		local body = root.CFrame
		for i, rope in rings do
			local tilt = C(body.Position + up(if i == 1 then 0.2 else -0.5)) * A(0, t * 0.5, 0) * A(if i == 1 then 0.42 else -0.5, 0, if i == 1 then 0.2 else -0.3)
			local points = {}
			for j = 0, 8 do
				local a = j / 8 * TAU * 0.92 + t * (if i == 1 then 3.4 else -2.8)
				local r = (2.5 + 0.18 * math.sin(a * 3 + t * 5)) * grow
				points[j + 1] = tilt * Vector3.new(math.cos(a) * r, 0.3 * math.sin(a * 2 + t * 3), math.sin(a) * r)
			end
			rope.set(points, grow)
		end
		drops.CFrame = C(body.Position)
		pool.CFrame = C(body.Position - up(2.86)) * A(0, -t * 1.3, 0)
	end
end)

function Water.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	column(floor, 15, 5.5, 1)
	crown(floor, 13, 0.9)
	task.delay(0.1, splash, floor, 12)
	Kit.floor(floor, ID.Swirl, 3, 20, 0.5, 1.6, MAIN, { bright = 1.6, spin = -0.6, close = 0.5 })
	Kit.shake(floor, 1.2, 0.4)
	Kit.sound(root, "Whoosh", 1, 0.5)
end

function Water.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1.1)
	Kit.sound(root, "Whoosh", 0.6, 0.75 + index * 0.06)
end
function Water.strike(root: BasePart, index: number)
	local at = (root.CFrame * CFrame.new(0, 0.4, -4.6)).Position
	if index < 4 then
		Kit.flip(at, ID.Splash, 4.4, 0.45, WET, { Orientation = WORLD, Rotation = range(-20, 20), LightEmission = 0.25 })
		Kit.sparks(at, 10, 26, 0.6, 0.5, WET, { Acceleration = up(-40) })
	else
		local floor = Kit.ground(at)
		crown(floor, 12, 0.8)
		splash(floor, 11)
		column(floor, 13, 4, 0.8)
	end
end

-- A wave higher than a house rolls ahead and falls apart at the end.
function Water.cast.wave(c)
	local p = c.p
	local skip = Kit.people()
	local life = p.time + 0.75
	local cf = CFrame.lookAlong(c.from.Position, c.look)
	local wave, second = Kit.mesh("Tsunami", C(0, -500, 0), 1, life), Kit.mesh("Tsunami", C(0, -500, 0), 1, life)
	local crest, foot = Kit.spot(C(0, -500, 0), Vector3.new(p.width * 0.9, 1, 1.5), life + 1.5), Kit.spot(C(0, -500, 0), Vector3.new(p.width, 0.5, 3), life + 1.5)
	Kit.emitter(crest, { Texture = ID.Glow, Color = FOAM, LightEmission = 0.4, Rate = 130, Lifetime = range(0.4, 0.9), Speed = range(6, 18), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top, Acceleration = up(-44), Size = seq(0.9, 0.2), Brightness = 1.6 })
	Kit.emitter(foot, { Texture = ID.Dust, Color = FOAM, LightEmission = 0.35, Rate = 40, Lifetime = range(0.5, 0.9), Speed = range(5, 12), SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top, Rotation = range(0, 360), Size = seq(2.4, 5), Transparency = seq(0.35, 0.6, 1) })
	local lamp = Kit.light(crest, PALE, 40, 3, 1e6)
	Kit.emitter(foot, Kit.with(Kit.BOOK, { Texture = ID.Splash, Color = FOAM, LightEmission = 0.25, Rate = 16, Lifetime = range(0.5, 0.7), Speed = range(0), Orientation = WORLD, Size = seq(5, 7.5), Brightness = 1.5, ZOffset = 1 }))
	local floor, mark = Kit.ground(c.from.Position, skip), 0
	Kit.during(life, function(t)
		local s = t * life
		local run = math.min(s / p.time, 1)
		local ahead = c.from.Position + c.look * (p.length * run + 3)
		floor = floor:Lerp(Kit.ground(ahead, skip), 0.4)
		local spot = CFrame.lookAlong(Vector3.new(ahead.X, floor.Y - 0.4, ahead.Z), c.look)
		local tall = smooth(0, 0.22, s) * (1 - 0.94 * smooth(p.time * 0.93, life, s))
		local wide = p.width * (0.75 + 0.35 * run)
		Kit.put(wave, spot, Vector3.new(wide, 22 * tall + 0.1, 17 * (1 + 0.6 * smooth(p.time * 0.9, life, s))))
		Kit.put(second, spot * C(0, 0, 5) * A(0, 0, math.sin(s * 7) * 0.02), Vector3.new(wide * 0.82, 27 * tall + 0.1, 15))
		wave.Transparency, second.Transparency = 0.04 + 0.96 * smooth(p.time, life, s), 0.12 + 0.88 * smooth(p.time, life, s)
		lamp.Brightness = 1.2 * (1 - smooth(p.time, life, s))
		crest.CFrame, foot.CFrame = spot * C(0, 15 * tall, -5), spot * C(0, 0.8, -7)
		if s > mark and s < p.time then
			mark = s + 0.16
			Kit.floor(Vector3.new(ahead.X, floor.Y, ahead.Z), ID.Puddle, p.width * 0.6, p.width * 1.15, 0.3, 1.8, MAIN, { bright = 1.1, clear = 0.25 })
			Kit.shake(ahead, 1.2, 0.25)
		end
	end, function()
		for _, part in { crest, foot } do
			for _, e in part:GetChildren() do (e :: any).Enabled = false end
		end
	end)
	task.delay(p.time * 0.94, function() -- it breaks
		local at = Kit.ground(c.from.Position + c.look * p.length, skip)
		for i = -2, 2 do splash(at + cf.RightVector * i * 5 + c.look * rng:NextNumber(-2, 3), 12 - math.abs(i) * 2) end
		crown(at, 22, 0.9)
		Kit.shake(at, 1.8, 0.4)
		Kit.sound(at, "Thunder", 0.6, 0.6)
	end)
	Kit.sound(c.root, "Whoosh", 1, 0.35)
	Kit.sound(c.root, "Thunder", 0.5, 0.5)
end

function Water.cast.rain(c)
	local R = c.p.radius
	Kit.floor(c.at, ID.Puddle, 5, R * 2.2, 0.5, c.p.time + 1, MAIN, { bright = 1.2, close = 0.5 })
	Kit.floor(c.at, ID.Swirl, 5, R * 1.8, 0.5, c.p.time + 1, PALE, { bright = 1, spin = -0.4, clear = 0.4, close = 0.5 })
	Kit.field(c.at + up(0.4), Vector3.new(R * 1.5, 0.3, R * 1.5), 26, c.p.time + 0.4, { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.3, Size = seq(0.3, 1.1), Transparency = seq(0, 0.2, 1), Brightness = 1.4 })
end
function Water.cue.rain(_, spot: Vector3)
	Kit.ring(spot + up(0.3), 8, 1, 0.16, MAIN, PALE)
	task.delay(0.12, function()
		column(spot, rng:NextNumber(19, 26), 5, 1)
		crown(spot, 10, 0.8)
		splash(spot, 9)
		Kit.shake(spot, 1, 0.2)
		Kit.sound(spot, "Whoosh", 0.9, rng:NextNumber(0.5, 0.7))
	end)
end

-- The whirlpool: arms of water run inwards and round, at the end it all goes up.
function Water.cast.skill(c)
	local p, at, R = c.p, c.at, c.p.radius
	local life = p.time + 0.3
	Kit.floor(at, ID.Swirl, 4, R * 2.3, 0.4, life, DEEP, { bright = 1.3, spin = -1.1, close = 0.3 })
	Kit.floor(at, ID.Swirl, 3, R * 1.4, 0.4, life, MAIN, { bright = 1, spin = -1.9, close = 0.3, high = 0.22, clear = 0.3 })
	local ropes = {}
	for i = 1, 6 do -- white where the water breaks at the edge, dark blue in the hole
		ropes[i] = Kit.rope(9, at, { texture = ID.Stream, width = function(k) return (0.4 + 5 * smooth(0, 0.3, k)) * (1 - 0.72 * k) end, along = if i % 2 == 0 then { PALE, MAIN, DEEP } else { MAIN, DEEP, DEEP }, fade = function(k) return 0.05 + 0.3 * k end, life = life + 0.1, repeats = 1, speed = 3, glow = 0.3, bright = 1.6, lean = true })
	end
	local HOOPS = if FX.quality < 0.6 then {} else { 0.04, 0.3, 0.58 } -- and rings of water that make a wall of it, from the edge down to the hole
	local walls = {}
	for i, k in HOOPS do walls[i] = Kit.rope(10, at, { texture = ID.Stream, width = 5.4 - 5 * k, color = colors(MAIN:Lerp(DEEP, k * 1.6)), life = life + 0.1, repeats = 1, speed = 4 + i, glow = 0.2, clear = 0.3, bright = 1.4, z = -0.5, lean = true }) end
	local function high(k: number): number return 0.5 + 7.5 * (1 - k) ^ 1.7 end -- the water stands up at the edge: a bowl with a hole in its middle
	local ends = {} -- where the wall turns away from the camera on the left and on the right it breaks into foam
	for i = 1, if #HOOPS > 0 then 2 else 0 do
		ends[i] = Kit.spot(at, Vector3.new(1.5, 3, 1.5), life + 0.6)
		Kit.emitter(ends[i], Kit.with(Kit.BOOK, { Texture = ID.Splash, Color = WET, LightEmission = 0.3, Rate = 26, Lifetime = range(0.3, 0.45), Speed = range(0, 2), Orientation = WORLD, Size = seq(3.5, 5.5), Transparency = seq(0.15, 0.25, 1), Brightness = 1.5, ZOffset = 1.5 }))
	end
	Kit.light(at + up(8), MAIN, 40, 2.5, life)
	local foam = Kit.spot(at + up(0.8), Vector3.new(R * 1.6, 0.6, R * 1.6), life + 1)
	Kit.emitter(foam, Kit.with(Kit.BOOK, { Texture = ID.Splash, Color = FOAM, LightEmission = 0.25, Rate = 18, Lifetime = range(0.4, 0.6), Speed = range(0), Orientation = WORLD, Size = seq(3, 5), Brightness = 1.4 }))
	Kit.emitter(foam, { Texture = ID.Glow, Color = WET, Rate = 60, Lifetime = range(0.4, 0.9), Speed = range(6, 16), EmissionDirection = Enum.NormalId.Top, Acceleration = up(-36), Size = seq(0.6, 0), Brightness = 2, LightEmission = 0.5 })
	Kit.during(life, function(t)
		local s = t * life
		local on = smooth(0, 0.3, s) * (1 - smooth(life - 0.25, life, s))
		for i, rope in ropes do
			local points = {}
			for j = 0, 9 do
				local k = j / 9
				local a = i / 6 * TAU + k * 3.6 + s * 6.5
				points[j + 1] = at + around(a, R * (1 - 0.9 * k) * on, high(k) * on + 0.8 * math.sin(k * 6 + s * 8 + i) * (1 - k))
			end
			rope.set(points, on)
		end
		for i, wall in walls do
			local k, points = HOOPS[i], {}
			for j = 0, 10 do
				local a = j / 10 * TAU + s * (3 + 5 * k)
				points[j + 1] = at + around(a, R * (1 - 0.9 * k) * on, high(k) * on + 0.7 * math.sin(a * 3 + s * 6) * (1 - k))
			end
			points[11] = points[1]
			wall.set(points, on)
		end
		local right = workspace.CurrentCamera.CFrame.RightVector * Kit.FLAT
		for i, spot in ends do spot.CFrame = C(at + right.Unit * (i * 2 - 3) * R * 0.98 * on + up(high(0) * on)) end
	end, function()
		for _, part in { foam, table.unpack(ends) } do
			for _, e in part:GetChildren() do (e :: any).Enabled = false end
		end
	end)
	task.delay(p.time, function()
		column(at, 34, 9, 1.1)
		crown(at, 24, 1)
		splash(at, 17, 40)
		for i = 1, 6 do splash(at + around(i / 6 * TAU, R * 0.65), 8) end
		Kit.shake(at, 2.2, 0.45)
		Kit.sound(at, "Thunder", 0.8, 0.7)
	end)
	Kit.sound(at, "Whoosh", 1, 0.35)
end

-- Only the fin shows, then the whole shark comes up under somebody.
function Water.cast.four(c)
	local p, target = c.p, Kit.rootOf(c.data.target)
	local skip = Kit.people()
	local from = Kit.ground(c.from.Position + c.look * 3, skip)
	local SIZE = 16
	local shark = Kit.mesh("Shark", C(0, -500, 0), SIZE, p.time + 1.3)
	Kit.light(shark, PALE, 24, 3, 1e6)
	local rim = Instance.new("Highlight") -- seen well against the dark floor
	rim.DepthMode, rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency, rim.Parent = Enum.HighlightDepthMode.Occluded, 1, PALE, 0.3, shark
	local wake = Kit.spot(from, Vector3.new(2, 0.4, 1), p.time + 1.2)
	Kit.emitter(wake, Kit.with(Kit.BOOK, { Texture = ID.Splash, Color = FOAM, LightEmission = 0.25, Rate = 34, Lifetime = range(0.4, 0.6), Speed = range(0), Orientation = WORLD, Size = seq(2.6, 4), Brightness = 1.4 }))
	local goal, mark = c.at, 0
	Kit.during(p.time, function(t)
		if target and target.Parent and (target.Position - c.at).Magnitude < 25 then goal = target.Position - up(3) end
		local at = from:Lerp(goal, t ^ 1.3)
		local side = c.look:Cross(Kit.UP) * math.sin(t * 9) * 2.2 * (1 - t)
		local floor = Kit.ground(at + up(2) + side, skip)
		local way = ((goal - from) * Kit.FLAT)
		way = if way.Magnitude > 0.1 then way.Unit else c.look
		Kit.put(shark, CFrame.lookAlong(floor - up(3.6 + 6 * smooth(0.75, 1, t)), way + side * 0.06), SIZE) -- the back fin cuts through the floor
		wake.CFrame = C(floor + up(1))
		if t > mark then
			mark = t + 0.12
			Kit.floor(floor, ID.Puddle, 2, 8, 0.25, 1.2, MAIN, { bright = 1.2, clear = 0.15 })
		end
	end, function()
		for _, e in wake:GetChildren() do (e :: any).Enabled = false end
		local floor = Kit.ground(goal + up(1), skip)
		splash(floor, 15, 34)
		crown(floor, 17, 0.9)
		Kit.shake(floor, 2, 0.4)
		Kit.sound(floor, "HitSound", 1, 0.5)
		Kit.sound(floor, "Whoosh", 1, 0.45)
		Kit.during(0.85, function(t) -- up through the victim, over and down again
			local angle = 1.25 - 2.9 * t
			local arc = floor + c.look * (-4 + 14 * t) + up(-10 + 78 * t - 78 * t * t)
			Kit.put(shark, CFrame.lookAlong(arc, c.look) * A(angle, 0, 0.12), SIZE)
		end, function()
			splash(floor + c.look * 10, 14)
			shark:Destroy()
		end)
	end)
	Kit.sound(c.root, "Whoosh", 0.8, 0.7)
end

-- A bubble round the victim, while the hero drinks.
function Water.cast.five(c)
	local p, target = c.p, Kit.rootOf(c.data.target)
	local place = if target then target.Position else c.at + up(4)
	local from = c.from * Vector3.new(0, 1, -2)
	local life = p.time + 0.14
	local ball = Kit.mesh("ShieldBall", C(from), 1, p.time + 0.4, { Material = Enum.Material.ForceField, Color = MAIN, Transparency = 0, TextureID = "" })
	Kit.light(ball, MAIN, 26, 3, 1e6)
	local hoops = {}
	for i = 1, 3 do hoops[i] = Kit.hoop(life + 0.05, if i == 2 then PALE else MAIN, 2.6) end
	local band = Kit.rope(10, from, { texture = ID.Stream, width = function(k) return 0.5 + 1.9 * math.sin(math.pi * k) end, along = { DEEP, MAIN, PALE }, life = life + 0.05, repeats = 1, speed = 2.6, glow = 0.3, clear = 0.15, bright = 1.4 }) -- water that keeps running round it
	local sip = Kit.rope(8, from, { texture = ID.Stream, width = function(k) return 0.3 + 0.8 * math.sin(math.pi * k) end, along = { MAIN, rgb(190, 255, 235) }, life = life + 0.05, repeats = 1, speed = 3.5, glow = 0.5, clear = 0.15, bright = 1.5 }) -- the hero drinks from it
	local floor = Kit.ground(place + up(1), Kit.people())
	Kit.floor(floor, ID.Swirl, 3, 17, 0.3, life, MAIN, { bright = 1.7, spin = -1.3, close = 0.25 })
	Kit.floor(floor, ID.Puddle, 3, 20, 0.3, life + 0.4, DEEP, { bright = 1.2, close = 0.5, clear = 0.2 })
	local gui = Instance.new("BillboardGui") -- the shine of soap on it
	gui.Size, gui.LightInfluence, gui.Brightness, gui.Adornee, gui.Parent = UDim2.fromScale(1, 1), 0, 1.5, ball, ball
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency, image.Size, image.Image, image.Parent = 1, UDim2.fromScale(1, 1), ID.Bubble, gui
	Kit.emitter(ball, { Texture = ID.Bubble, Rate = 14, Lifetime = range(0.6, 1.2), Speed = range(1, 4), SpreadAngle = Vector2.new(180, 180), Size = seq(0.3, 0.9), Transparency = seq(0, 1), LightEmission = 0.3, Brightness = 1.4 })
	task.delay(0.14, function()
		crown(floor, 15, 0.7)
		splash(floor, 12, 26)
	end)
	Kit.during(life, function(t)
		local s = t * life
		local fly = smooth(0, 0.14, s)
		local goal = if target and target.Parent then target.Position else place + up(math.min(s, 1) * 4)
		local size = 11.5 * smooth(0.05, 0.3, s)
		local soft = 0.07 * math.sin(s * 11) * (1 + 2 * smooth(p.time - 0.5, p.time, s))
		ball.CFrame, ball.Size = C(from:Lerp(goal, fly)), Vector3.new(size * (1 + soft), size * (1 - soft), size * (1 + soft))
		gui.Size = UDim2.fromScale(size * (1 + soft) * 1.04, size * (1 - soft) * 1.04)
		local middle = ball.Position
		for i, hoop in hoops do hoop(C(middle) * A(0.55 * math.sin(s * 1.9 + i * 2.1), s * (1.6 + i * 0.5), 0.9 * (i - 2) + 0.3 * math.sin(s * 2.3 + i)), size * (1.16 + 0.06 * i), 0.25) end
		local turns, flow = {}, {}
		for j = 0, 10 do -- up from the pool and round the ball
			local k = j / 10
			local high = -0.62 + 1.1 * k
			turns[j + 1] = middle + around(s * 7 + k * 10, size * 0.56 * math.sqrt(math.max(1 - (high * 1.5) ^ 2, 0.12)), size * high)
		end
		band.set(turns, smooth(0.1, 0.4, s))
		if c.root.Parent then
			local mouth = c.root.CFrame * Vector3.new(0, 1.1, -1.1)
			for j = 0, 8 do
				local k = j / 8
				flow[j + 1] = middle:Lerp(mouth, k) + (up(2.4 * math.sin(k * 5 - s * 6)) + c.root.CFrame.RightVector * 1.6 * math.cos(k * 6 - s * 7)) * math.sin(math.pi * k)
			end
			sip.set(flow, smooth(0.3, 0.7, s) * (1 - smooth(p.time - 0.25, p.time, s)))
		end
	end, function()
		local at = ball.Position
		ball:Destroy()
		Kit.flip(at, ID.Splash, 16, 0.55, WET, { Orientation = WORLD, LightEmission = 0.25 }, 2)
		Kit.ring(at, 4, 24, 0.35, PALE, MAIN)
		Kit.sparks(at, 40, 40, 0.8, 0.8, WET, { Acceleration = up(-46) })
		Kit.star(at, 12, 0.2, WET)
		column(floor, 20, 5, 0.7)
		splash(floor, 14, 30)
		Kit.shake(at, 1.3, 0.3)
		Kit.sound(at, "HitSound", 0.8, 1.1)
	end)
	-- healing rain over the hero
	local own = Kit.spot(c.from, Vector3.new(3, 0.3, 3), p.time + 1)
	local rise = Kit.emitter(own, { Texture = ID.Star, Color = colors(rgb(190, 255, 235), MAIN), Rate = 20, Lifetime = range(0.6, 1), Speed = range(4, 8), EmissionDirection = Enum.NormalId.Top, Size = seq(1.2, 0), Brightness = 3, LightEmission = 1 })
	Kit.during(p.time, function() if c.root.Parent then own.CFrame = c.root.CFrame * C(0, -2.4, 0) end end, function() rise.Enabled = false end)
	Kit.sound(c.root, "Whoosh", 0.7, 1.2)
end

-- Leviathan breaks out of a whirlpool, winds itself upwards with everybody it caught and dives back.
function Water.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.water
	local life = p.time + 1.1
	Blocks.dusk(at, S, p.time)
	Kit.film(c, { { 0, 20, 36, 5, 11, 72 }, { 1.2, 44, 34, 4, 15, 72 }, { 2.4, 70, 36, 5, 14, 72 }, { 4.2, 112, 40, 8, 13, 72 }, { 5, 126, 50, 11, 14, 76 } })
	Kit.floor(at, ID.Swirl, 4, R * 2.7, 0.6, life, MAIN, { bright = 1.8, spin = -0.9, close = 0.6 })
	Kit.floor(at, ID.Swirl, 4, R * 1.8, 0.6, life, PALE, { bright = 1.5, spin = -1.5, close = 0.6, high = 0.24, clear = 0.15 })
	Kit.floor(at, ID.Puddle, 6, R * 2.9, 0.7, life + 0.6, DEEP, { bright = 1.4, high = 0.08 })
	local foam = Kit.spot(at + up(1), Vector3.new(R * 1.7, 0.6, R * 1.7), life + 1)
	Kit.emitter(foam, Kit.with(Kit.BOOK, { Texture = ID.Splash, Color = FOAM, LightEmission = 0.25, Rate = 26, Lifetime = range(0.5, 0.8), Speed = range(0), Orientation = WORLD, Size = seq(4, 8), Brightness = 1.4 }))
	Kit.emitter(foam, { Texture = ID.Glow, Color = WET, Rate = 90, Lifetime = range(0.6, 1.3), Speed = range(12, 34), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(15, 15), Acceleration = up(-30), Size = seq(0.8, 0), Brightness = 2, LightEmission = 0.5 })
	Kit.shake(at, 1.8, 0.7)
	Kit.sound(at, "Whoosh", 1, 0.3)

	local SIZE, COUNT = 12.5, 20
	local beast = Kit.serpent(at, { head = "Levi", size = SIZE, count = COUNT, width = function(k) return SIZE * (0.1 + 0.36 * math.min(k * 2.4, 1)) end, color = colors(rgb(120, 225, 255)), life = life, repeats = 0.7, glow = 0.1, lit = 0.2, round = true, spikes = { from = 5, color = rgb(10, 70, 200), high = 1.15, long = 1.1, lean = 0.8, props = { Material = Enum.Material.Neon } } })
	Kit.light(beast.top, PALE, 30, 3.4, 1e6)
	for i, a in beast.rope.holder:GetChildren() do -- water runs off his whole body
		if not a:IsA("Attachment") or i % 3 ~= 0 then continue end
		Kit.emitter(a, { Texture = ID.Glow, Color = WET, Rate = 16 * FX.quality, Lifetime = range(0.5, 0.9), Speed = range(0, 5), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-34), Size = seq(0.75, 0), Brightness = 2, LightEmission = 0.5 })
		Kit.emitter(a, { Texture = ID.Dust, Color = colors(PALE), Rate = 4 * FX.quality, Lifetime = range(0.6, 0.9), Speed = range(0, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(4, 9), Transparency = seq(0.6, 0.82, 1), LightEmission = 0.4, LightInfluence = 0 })
	end
	local rest = p.time - 0.7
	local way = { orbit = at, time = rest, angle = c.data.seed % 6, turns = 2.75, low = 1, high = 19, wide = R * 0.8, near = 8, fall = rest * 0.74, wind = 1.15 }
	local start = C(at - up(10))
	local behind: number? = nil -- the side of the ring that lies behind the middle for the viewer
	local function headAt(s: number): Vector3 -- where the head is `s` seconds after the cast
		if s < 0.7 then return at + up(-10 + 26 * smooth(0.3, 0.7, s)) end
		local k = s - 0.7
		if k > rest then return at - up((k - rest) * 90) end
		local spot = Heroes.along(way, start, k).Position
		if not behind then
			local eye = Kit.eye(at, 1.5) - at
			behind = math.atan2(-eye.Z, -eye.X)
		end
		local turn = math.atan2(spot.Z - at.Z, spot.X - at.X)
		spot += up((3 + 5.5 * math.cos(turn - behind :: number)) * smooth(0, 0.6, k) * (1 - smooth(rest * 0.74, rest, k))) -- the ring leans to the viewer: its near side does not hide the head
		return (at + up(16)):Lerp(spot, smooth(0, 0.5, k))
	end
	local roar, dive = false, false
	Kit.during(life, function(t)
		local s = t * life
		local points = {}
		for i = 0, COUNT do points[i + 1] = headAt(s - (COUNT - i) * 0.08) end
		local open = 14 + 22 * smooth(0.55, 0.8, s) * (1 - smooth(1.4, 1.8, s)) + 26 * smooth(p.time - 1, p.time - 0.6, s) + 5 * math.sin(s * 6)
		beast.set(points, open, 1)
		if not roar and s > 0.62 then
			roar = true
			splash(at, 24, 50)
			crown(at, 30, 1)
			Kit.shake(at, 2.6, 0.6)
			Kit.sound(at, "Thunder", 1, 0.45)
		end
		if not dive and s > p.time - 0.05 then
			dive = true
			column(at, 60, 16, 1.2)
			crown(at, 44, 1.1)
			splash(at, 26, 70)
			for i = 1, 10 do
				local a = i / 10 * TAU
				task.delay(0.04 + (i % 3) * 0.05, function()
					splash(at + around(a, R * 0.72), 12)
					column(at + around(a, R * 0.72), 17, 4, 0.8)
				end)
			end
			Kit.ring(at + up(1), 5, R * 3.6, 0.6, WHITE, MAIN)
			Blocks.lamp(at + up(8), PALE, 8, 0.8)
			Kit.shake(at, 4, 0.8)
			Kit.sound(at, "Thunder", 1, 0.6)
			for _, e in foam:GetChildren() do (e :: any).Enabled = false end
		end
	end, function() end)
end

return Water
