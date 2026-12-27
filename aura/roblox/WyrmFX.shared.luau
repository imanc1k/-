-- The great fire dragon of the wave: the fire gathers between the crossed arms, the hands open and he breaks out, winds over the arena, bites into the ground and goes under it.
-- Shapes: src/wave_dragon.py. Client-side visuals only; the server hits in step with his head (Moves.dragonWave).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local FX, ID, up, seq, range, colors, during, rng = Kit.FX, Kit.ID, Kit.up, Kit.seq, Kit.range, Kit.colors, Kit.during, Kit.rng
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local BOOM = "rbxassetid://__BOOMFIRE__"
local PALE, GOLD, MAIN, DEEP, DARK = rgb(255, 236, 170), rgb(255, 178, 60), rgb(255, 104, 22), rgb(206, 34, 6), rgb(70, 10, 4)
local HOT, FIRE = colors(PALE, GOLD, MAIN), colors(GOLD, MAIN, DEEP)
local LAVA = { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(236, 140, 84) }
local CORE = { Material = Enum.Material.Neon, TextureID = "", Color = rgb(255, 122, 24) } -- the glow between the scales
local HAND = V(0, 0.75, -2.5) -- between the open hands, seen from the middle of the body
local Wyrm = {}

-- The hands of somebody, or where they would be.
local function hands(character: Model, root: BasePart): (Vector3, Vector3)
	local limbs = Kit.limbs(character)
	local function hand(limb: BasePart?, x: number): Vector3 return if limb and limb.Parent then Kit.palm(limb) else root.CFrame * V(x, 0.7, -1.4) end
	return hand(limbs.R, 0.4), hand(limbs.L, -0.4)
end

function Wyrm.charge(character: Model, root: BasePart, time: number)
	local strong = FX.quality >= 0.6
	local seed = Kit.spot(root.Position, 0.3, time + 1)
	local heart = Kit.sphere(root.Position, 0.2, rgb(255, 196, 96), 0, time)
	local shell = Kit.sphere(root.Position, 0.3, rgb(255, 96, 16), 0.45, time)
	local list = {
		Kit.emitter(seed, Kit.with(Kit.BOOK, { Texture = ID.Flame, Color = FIRE, LightEmission = 0.4, LightInfluence = 0, Brightness = 2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = range(24, 32), FlipbookStartRandom = true,
			Rate = 26, Lifetime = range(0.22, 0.4), Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-200, 200), Size = seq(0.8, 2.2, 0.4), Transparency = seq(0.1, 0.2, 1) })),
		Kit.emitter(seed, { Texture = ID.Glow, Color = colors(GOLD, MAIN), LightEmission = 1, LightInfluence = 0, Brightness = 3, Rate = 30, Lifetime = range(0.2), Speed = range(0), Size = seq(1.2, 0.5), Transparency = seq(0.55, 1), LockedToPart = true, ZOffset = 0.5 }),
	}
	local lamp = Kit.light(seed, rgb(255, 120, 34), 18, 0, 1000)
	-- sparks fly in from all sides: they are born on a ball and run to its middle
	local pull = Kit.emitter(seed, { Texture = ID.Glow, Color = HOT, LightEmission = 1, LightInfluence = 0, Brightness = 4, Orientation = Enum.ParticleOrientation.VelocityParallel, Rate = if strong then 70 else 34, Lifetime = range(0.28, 0.4), Speed = range(-19, -13),
		SpreadAngle = Vector2.new(180, 180), Size = seq(0.1, 0.5, 0.2), Squash = seq(2.4), Transparency = seq(1, 0.1, 0.2) })
	pull.Shape, pull.ShapeInOut, pull.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeInOut.Outward, Enum.ParticleEmitterShapeStyle.Surface
	table.insert(list, pull)
	-- two flames run round the arms in a spiral that closes
	local turns = {}
	for i = 1, 2 do turns[i] = Kit.rope(6, root.Position, { texture = ID.Stream, width = function(k) return 0.06 + 0.5 * k end, color = FIRE, life = time + 0.3, glow = 0.8, lit = 0, bright = 2.2, clear = 0.1 }) end

	local foot = Kit.ground(root.Position, Kit.people())
	Kit.crack(foot, 13, time + 2.2, rgb(255, 92, 20))
	Kit.field(foot, V(9, 0.4, 9), 26 * FX.quality, time, { Color = HOT, Speed = range(7, 17), Size = seq(0.45, 0) })
	Kit.debris(foot, 7, 0.7, 13, 1.1, rgb(120, 70, 46), { props = LAVA, spread = 0.9, gravity = 30 })
	Kit.sound(root, "FireWhoosh", 0.9, 0.42)
	Kit.shake(root.Position, 0.5, time)

	during(time, function(t)
		if not root.Parent then return end
		local a, b = hands(character, root)
		local mid = (a + b) / 2 + root.CFrame.LookVector * 0.35
		local g = t * t * (3 - 2 * t)
		local beat = 1 + 0.12 * math.sin(t * 44)
		local squeeze = 1 - 0.45 * Kit.smooth(0.86, 1, t) -- it draws together before it goes off
		seed.CFrame, heart.CFrame, shell.CFrame = C(mid), C(mid), C(mid)
		heart.Size, shell.Size = Vector3.one * (0.25 + 1.05 * g) * beat * squeeze, Vector3.one * (0.4 + 1.6 * g) * beat * squeeze
		pull.Size = seq(0.1, 0.35 + 0.35 * g, 0.2)
		lamp.Brightness, lamp.Range = 0.25 + 0.85 * g, 14 + 12 * g
		for i, turn in turns do
			local points = {}
			for n = 0, 6 do
				local k = n / 6
				local angle = t * 15 + i * math.pi + k * 2.6
				local far = (3.1 - 2 * g) * (0.75 + 0.25 * k)
				points[n + 1] = mid + root.CFrame:VectorToWorldSpace(V(math.cos(angle) * far, math.sin(angle) * far * 0.8, 0.3 * math.sin(angle * 2) - 0.3))
			end
			turn.set(points, math.min(t * 6, 1))
		end
	end, function()
		for _, e in list do e.Enabled = false end
		for _, turn in turns do turn.fade(0.12) end
		Kit.tween(lamp, 0.4, { Brightness = 0 })
	end)
end

-- The way of his head: `u` 0 at the hands, 1 where he goes into the ground.
local function way(origin: CFrame, length: number, floor: number): (number) -> Vector3
	local top = origin * HAND
	return function(u)
		local open = math.min(u * 2.6, 1)
		local x = math.sin(u * 7.4) * 8.5 * open * (1 - 0.7 * Kit.smooth(0.72, 1, u))
		local dive = math.max((u - 0.66) / 0.34, 0)
		local y = 10 * Kit.smooth(0, 0.5, u) + 1.6 * math.sin(u * 11) * open * (1 - dive)
		local high = top.Y + y
		high += (floor - high) * dive ^ 1.8
		local flat = origin * V(x, 0, HAND.Z - (length + HAND.Z) * u)
		return V(flat.X, high, flat.Z)
	end
end

function Wyrm.bite(ground: Vector3) -- he goes into the ground; the fire ray ends like this too
	Kit.crack(ground, 46, 5, rgb(255, 96, 18))
	Kit.star(ground + up(3), 17, 0.16, colors(PALE, GOLD))
	Kit.glow(ground + up(4), 10, 24, 0.35, colors(GOLD, MAIN), { Transparency = seq(0.35, 1) })
	for i = 1, 3 do task.delay((i - 1) * 0.07, Kit.ring, ground + up(0.4), 5, 30 + i * 12, 0.55, GOLD, DEEP) end
	Kit.flip(ground + up(7), BOOM, 25, 1.15, colors(Color3.new(1, 1, 1)), { LightEmission = 0.15, Brightness = 1.25, Speed = range(3, 5), EmissionDirection = Enum.NormalId.Top })
	for i = 1, math.floor(5 * FX.quality) do
		local at = ground + Kit.around(i / 5 * 6.28, 8, 3.5)
		task.delay(0.05 + i * 0.03, Kit.flip, at, BOOM, 13, 0.85, colors(Color3.new(1, 1, 1)), { LightEmission = 0.1, Brightness = 1.15 })
	end
	for i = 1, math.floor(9 * FX.quality) do -- tongues of fire stand round the hole
		local at = Kit.spot(ground + Kit.around(i * 0.7, 10, 1.6), 0.4, 2.6)
		local e = Dragon.fire(at, 9, 3.4, 0.7, 0)
		task.delay(1.2 + (i % 3) * 0.25, function() e.Enabled = false end)
	end
	Kit.debris(ground, 16, 2.1, 46, 1.9, rgb(120, 70, 46), { name = "Boulder", props = LAVA, spread = 0.7 })
	Kit.sparks(ground + up(1), math.floor(54 * FX.quality), 62, 1.3, 1.1, HOT, { Acceleration = V(0, -40, 0), SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Top })
	Kit.smoke(ground + up(2), math.floor(12 * FX.quality), 13, 16, 2.2, colors(rgb(70, 38, 30), rgb(20, 14, 16)), { ZOffset = -2 })
	Kit.light(ground + up(6), rgb(255, 120, 34), 60, 5, 0.9)
	Kit.sound(ground, "FireBoom", 1, 0.7)
	Kit.sound(ground, "FireBurst", 1, 0.5)
	Kit.shake(ground, 3.4, 0.7)
end

-- His body, and a function that draws it: `s` seconds old, his head `d` studs along the way. `at` gives place and direction there, `frame` the turned place.
-- o: total (where the way ends), gape (0 to 1, how wide the mouth is open), breathes, out (0 to 1, how far the flame round him has gone out), eye (the camera of who steers him: what is close to it is left out), full (he does not start thin)
type Beast = { draw: (number, number, any) -> (), stop: () -> (), mouth: BasePart, reach: number }
-- `dark`: black scales, only what glows between them stays bright.
local function beast(start: Vector3, life: number, SIZE: number, COUNT: number, at: (number) -> (Vector3, Vector3), frame: (number, number) -> CFrame, dark: boolean?): Beast
	local strong = FX.quality >= 0.6
	local THICK = SIZE * 1.02 -- of the neck; a body piece is 0.6 of it wide
	local STEP = (if strong then 0.62 else 0.9) * SIZE
	local G = SIZE / 7 -- how much bigger he is than the one of the wave: his fire grows with him
	local BODY = (COUNT + 2) * STEP
	local rim = if dark then Kit.rim(life, rgb(22, 5, 6), rgb(255, 170, 60), 0.68) else Kit.rim(life, rgb(255, 92, 18), rgb(255, 190, 84), 0.84)
	local function piece(name: string, props: any?): MeshPart
		local part = Kit.mesh(name, C(0, -500, 0), 0.1, life, props)
		return if dark and props == CORE then part else rim(part)
	end
	local head, brow, jaw, tongue = piece("WyrmHead"), piece("WyrmHeadCore", CORE), piece("WyrmJaw"), piece("WyrmJawCore", CORE)
	local body, glow = {}, {}
	for i = 1, COUNT do body[i], glow[i] = piece("WyrmBody"), piece("WyrmBodyCore", CORE) end
	local claws = {}
	for _, i in { 3, math.floor(COUNT * 0.6) } do
		for side = -1, 1, 2 do table.insert(claws, { part = piece("WyrmClaw"), seat = i, side = side }) end
	end
	local tail = piece("WyrmTail")
	local ROPE = if strong then 12 else 7
	local blaze = Kit.rope(ROPE, start, { texture = ID.Stream, width = function(k) return THICK * (0.35 + 0.95 * k) end, repeats = 1.5, speed = -2.6, color = colors(rgb(255, 92, 12)), life = life, glow = 1, lit = 0, bright = 1.3, clear = 0.4, z = -2.5, lean = true })

	local mouth, mane = Kit.spot(start, 0.4, life + 1), Kit.spot(start, V(2.6, 2.2, 1) * G, life + 1)
	local flames = { Dragon.fire(mane, 26 * FX.quality, 2.9 * G, 0.55, -1.5), Dragon.embers(mane, 46 * FX.quality) }
	local breath = Kit.emitter(mouth, Kit.with(Kit.BOOK, { Texture = ID.Flame, Color = HOT, LightEmission = 0.5, LightInfluence = 0, Brightness = 2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = range(24, 32), FlipbookStartRandom = true,
		Rate = 24 * FX.quality, Lifetime = range(0.16, 0.28), Speed = range(12 * G, 20 * G), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(16, 16), Rotation = range(0, 360), Size = seq(1.2 * G, 3.4 * G, 0.6 * G), Transparency = seq(0.1, 0.3, 1) }))
	table.insert(flames, breath)
	local riders = {}
	for i = 1, if strong then 6 else 3 do
		local rider = Kit.spot(start, V(2, 1.5, 3) * G, life + 1)
		table.insert(flames, Dragon.fire(rider, 13 * FX.quality, 2.6 * G, 0.5, -2))
		if i % 2 == 0 then table.insert(flames, Dragon.embers(rider, 24 * FX.quality)) end
		riders[i] = rider
	end
	local lamp = Kit.light(mouth, rgb(255, 118, 32), 34, 3 / G, 1000) -- a big head is closer around it

	local function draw(s: number, d: number, o: any)
		local total = o.total
		local function blind(place: number): boolean return o.eye ~= nil and (at(place) - o.eye).Magnitude < SIZE * 1.7 end
		local gone = d > total + SIZE * 0.6
		-- he is thin while he squeezes out of the hands and swells on the first studs
		local function swell(way_: number): number return if o.full then 1 else 0.22 + 0.78 * Kit.smooth(-1, 17, way_) end
		local h = SIZE * swell(d)
		local cf = frame(d, 0.28 * math.sin(s * 6))
		local open = 26 + 7 * math.sin(s * 13) + 20 * o.gape
		local upper, lower = cf * A(math.rad(open * 0.3), 0, 0), cf * A(math.rad(-open * 0.7), 0, 0)
		if gone then
			for _, p in { head, brow, jaw, tongue } do Kit.hide(p) end
		else
			Kit.put(head, upper, h)
			Kit.put(brow, upper, h)
			Kit.put(jaw, lower, h)
			Kit.put(tongue, lower, h)
		end
		mouth.CFrame = cf * C(0, -0.12 * h, -0.5 * h)
		mane.CFrame = cf * C(0, 0.12 * h, 0.55 * h)
		lamp.Enabled, breath.Enabled = not gone, not gone and o.breathes
		flames[1].Enabled, flames[2].Enabled = not gone, not gone

		local function seat(i: number): (number, number) -- how far along the way, how thick
			local k = i / (COUNT + 1)
			return d - 0.62 * h - (i - 0.5) * STEP, THICK * (0.86 + 0.26 * math.sin(math.min(k * 2.4, 1) * math.pi)) * (1 - 0.72 * Kit.smooth(0.42, 1, k))
		end
		for i = 1, COUNT do
			local place, wide = seat(i)
			if place < 0 or place > total + STEP or blind(place) then
				Kit.hide(body[i])
				Kit.hide(glow[i])
			else
				wide *= swell(place)
				local bone = frame(place, 0.35 * math.sin(s * 6 - i * 0.5))
				local size = V(wide, wide, STEP * 1.5)
				Kit.put(body[i], bone, size)
				Kit.put(glow[i], bone, size)
			end
		end
		for _, claw in claws do
			local place, wide = seat(claw.seat)
			if place < 0 or place > total or blind(place) then Kit.hide(claw.part) continue end
			wide *= swell(place)
			local row = math.sin(s * 9 + claw.side * 0.9 + claw.seat) -- they paddle through the air
			Kit.put(claw.part, frame(place, 0) * C(claw.side * wide * 0.24, -wide * 0.08, 0) * A(0, 0, claw.side * 0.75) * A(0.55 + 0.45 * row, 0, 0), wide * 0.9)
		end
		local place, wide = seat(COUNT + 1)
		if place < 0 or place > total or blind(place) then Kit.hide(tail) else Kit.put(tail, frame(place + STEP * 0.3, s * 0.8), wide * 1.9) end

		for i, rider in riders do
			local spot_ = seat(1 + (i - 1) * (COUNT - 2) / #riders)
			rider.CFrame = if blind(math.clamp(spot_, 0, total)) then C(0, -500, 0) else frame(math.clamp(spot_, 0, total), 0) * C(0, 0.8 * G, 0)
			flames[2 + 1].Enabled = breath.Enabled
		end
		local line = {}
		for i = 0, ROPE do line[i + 1] = at(math.clamp(d - BODY * (1 - i / ROPE) - 0.4 * h, 0, total + 2)) end
		blaze.set(line, math.min(s * 5, 1) * (0.92 + 0.1 * math.sin(s * 27)) * (1 - o.out))
	end
	local function stop()
		for _, e in flames do e.Enabled = false end
		lamp.Enabled = false
	end
	return { draw = draw, stop = stop, mouth = mouth, reach = BODY }
end

-- `origin`: the caster at the moment his hands open.
function Wyrm.wave(origin: CFrame, character: Model?, wave: { [string]: number })
	local strong = FX.quality >= 0.6
	local SIZE, COUNT = 7, if strong then 17 else 11
	local STEP = (if strong then 0.62 else 0.9) * SIZE
	local time, length = wave.steps * wave.stepTime, wave.length
	local skip = Kit.people()
	local ending = Kit.ground(origin * V(0, 2, -length), skip)
	local path = way(origin, length, ending.Y + 0.5)

	-- the way as a list of points at known distances; behind its end it runs on under the ground
	local SAMPLES = 110
	local points, far = table.create(SAMPLES + 2), table.create(SAMPLES + 2)
	for i = 0, SAMPLES do
		points[i + 1] = path(i / SAMPLES)
		far[i + 1] = if i == 0 then 0 else far[i] + (points[i + 1] - points[i]).Magnitude
	end
	local total = far[SAMPLES + 1]
	local last = (points[SAMPLES + 1] - points[SAMPLES]).Unit
	local BODY = (COUNT + 2) * STEP
	points[SAMPLES + 2], far[SAMPLES + 2] = points[SAMPLES + 1] + last * (BODY + 40), total + BODY + 40
	local function at(d: number): (Vector3, Vector3) -- place and direction
		d = math.max(d, 0)
		local low, high = 1, SAMPLES + 2
		while high - low > 1 do
			local mid = (low + high) // 2
			if far[mid] <= d then low = mid else high = mid end
		end
		local step = points[high] - points[low]
		return points[low] + step * ((d - far[low]) / (far[high] - far[low])), step.Unit
	end
	local function frame(d: number, roll: number): CFrame
		local p = at(d)
		local ahead, behind = at(d + 1.6), at(d - 1.6)
		local look = ahead - behind
		look = if look.Magnitude > 0.05 then look.Unit else origin.LookVector
		return CFrame.lookAlong(p, look, if math.abs(look.Y) > 0.96 then origin.LookVector else Vector3.yAxis) * A(0, 0, roll)
	end

	local speed = total / time
	local leave = BODY / speed -- how long the body follows him into the ground
	local life = time + leave + 0.4
	local wyrm = beast(origin * HAND, life, SIZE, COUNT, at, frame)

	-- the moment the hands open
	local gate = origin * C(HAND)
	Kit.star(gate.Position, 9, 0.14, colors(GOLD, MAIN))
	Kit.glow(gate.Position, 3, 9, 0.25, colors(GOLD, MAIN), { Transparency = seq(0.3, 1) })
	for i = 1, 3 do -- rings that run ahead of him
		local hoop = Kit.hoop(0.5, GOLD:Lerp(DEEP, (i - 1) / 2), 2.4)
		task.delay((i - 1) * 0.05, during, 0.42, function(t)
			hoop(gate * C(0, 0, -t * (9 + i * 7)) * A(math.pi / 2, 0, 0), 2 + (7 + 2.5 * i) * (1 - (1 - t) ^ 2), 1 - t)
		end, function() end)
	end
	Kit.sparks(gate, math.floor(34 * FX.quality), 70, 1.1, 0.7, HOT, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(28, 28) })
	local floor = Kit.ground(origin.Position, skip)
	Kit.mist(floor + up(0.8), math.floor(12 * FX.quality), 6, 24, 0.9, colors(rgb(150, 96, 70), rgb(70, 44, 40)), { box = V(3, 0.4, 3), SpreadAngle = Vector2.new(180, 8) }) -- the recoil sweeps the dust away
	Kit.sound(origin.Position, "FireBoom", 1, 0.95)
	Kit.sound(origin.Position, "FireWhoosh", 1, 0.45)
	Kit.shake(origin.Position, 1.8, 0.4)

	-- the ground burns below him
	Kit.path(origin, length, if strong then 12 else 8, time, function(i, ground, look)
		local wide = 7 + i * 0.7
		Kit.floor(ground, ID.Crack, wide * 0.4, wide * 1.7, 0.2, 2.6, rgb(255, 84, 16), { bright = 1.9 })
		for side = -1, 1, 2 do
			local place = look * V(side * (wide * 0.5 + rng:NextNumber(0, 1.5)), 1.4, rng:NextNumber(-2, 2))
			local e = Dragon.fire(Kit.spot(place, V(1.5, 0.3, 1.5), 2.4), 8 * FX.quality, 2.3, 0.6, 0)
			task.delay(0.9, function() e.Enabled = false end)
		end
		if i % 2 == 0 then Kit.debris(ground, 5, 1, 24, 1.1, rgb(120, 70, 46), { props = LAVA, spread = 1 }) end
	end)

	local bitten = false
	during(life, function(t)
		local s = t * life
		if not bitten and s >= time then
			bitten = true
			Wyrm.bite(ending)
		end
		wyrm.draw(s, s * speed, { total = total, gape = Kit.smooth(0.62, 0.86, s / time), breathes = s < time * 0.96, out = Kit.smooth(time + leave * 0.6, time + leave, s) })
	end, wyrm.stop)
end

-- Meteors ------------------------------------------------------------------------
-- A rock with glowing cracks falls out of the circle in the sky, fire streams behind it. It leaves a crater with a rim of broken stone; the last one is as big as a house.
local function crater(ground: Vector3, wide: number, stay: number)
	Kit.crack(ground, wide * 2.5, stay, rgb(255, 88, 18))
	Kit.floor(ground, ID.Glow, wide * 0.5, wide * 1.5, 0.12, stay * 0.55, rgb(255, 120, 26), { bright = 1.6, high = 0.14 })
	local count = math.max(math.floor((if wide > 8 then 11 else 6) * FX.quality), 3)
	for i = 1, count do
		local angle = (i + rng:NextNumber(-0.25, 0.25)) / count * 2 * math.pi
		local out = V(math.cos(angle), 0, math.sin(angle))
		local size = wide * rng:NextNumber(0.2, 0.32)
		local rest = CFrame.lookAlong(ground + out * wide * 0.52 - up(size * 0.12), out) * A(rng:NextNumber(0.3, 0.8), rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6))
		local stone = Kit.mesh("Boulder", rest - up(size), size, stay + 0.7, if i % 2 == 0 then LAVA else { TextureID = "", Material = Enum.Material.Slate, Color = rgb(74, 58, 54) })
		Kit.tween(stone, 0.12, { CFrame = rest })
		task.delay(stay * rng:NextNumber(0.8, 1), function() Kit.tween(stone, 0.6, { CFrame = rest - up(size * 1.3) }) end)
	end
end

function Wyrm.meteor(ground: Vector3, top: Vector3, scale: number, fall: number, final: boolean)
	local strong = FX.quality >= 0.6
	Rain.closing(ground, scale, fall, MAIN)
	local size = if final then 13 else 4.6 * scale
	local way = (ground - top).Unit
	local look = CFrame.lookAlong(Vector3.zero, way, if math.abs(way.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis)
	local life = fall + 0.05
	local rock = Kit.mesh("Boulder", C(top), 0.1, life, { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(176, 84, 48) }) -- dark, so that the cracks glow
	if final then Kit.rim(life, rgb(255, 92, 18), rgb(255, 176, 70), 0.9)(rock) end
	local nose = Kit.spot(top, 0.3, life + 1.2)
	local flames = {
		Dragon.fire(nose, (if final then 46 else 22) * FX.quality, size * 0.85, 0.42, -0.6),
		Dragon.embers(nose, (if final then 90 else 22) * FX.quality),
	}
	local count = if final then 7 else 4
	local tail = Kit.rope(count, top, { texture = ID.Stream, width = function(k) return size * (0.15 + 1.15 * k) end, speed = -3, color = FIRE, life = life + 0.35, glow = 0.7, lit = 0, bright = 2, clear = 0.12, lean = true })
	local core = Kit.rope(count, top, { texture = ID.Stream, width = function(k) return size * (0.05 + 0.55 * k) end, speed = -4, color = colors(PALE, GOLD), life = life + 0.35, glow = 1, lit = 0, bright = 2.2, clear = 0.1, lean = true })
	local lamp = if final or (strong and rng:NextNumber() < 0.35) then Kit.light(nose, rgb(255, 116, 32), size * 4, if final then 3 else 1.2, 1000) else nil
	local spin = V(rng:NextNumber(-5, 5), rng:NextNumber(-3, 3), rng:NextNumber(-5, 5)) * (if final then 0.35 else 1)
	local long = size * (if final then 2.6 else 4.2)
	if final then Kit.sound(top, "FireWhoosh", 1, 0.35) end
	during(fall, function(t)
		local k = t ^ 1.35 -- it gets faster on the way
		local at = top:Lerp(ground + up(size * 0.2), k)
		local grow = Kit.smooth(0, 0.16, t)
		Kit.put(rock, C(at) * A(spin.X * t, spin.Y * t, spin.Z * t), size * grow)
		nose.CFrame = C(at - way * size * 0.35)
		local reach = math.min(long, (at - top).Magnitude)
		local line, inner = {}, {}
		for i = 0, count do -- the last point is the rock
			local back = 1 - i / count
			local sway = look:VectorToWorldSpace(V(math.sin(t * 30 + i * 1.7), math.cos(t * 26 + i * 2.1), 0)) * size * 0.1 * back
			line[i + 1] = at - way * (reach * back - size * 0.2) + sway
			inner[i + 1] = at - way * (reach * 0.7 * back - size * 0.2) + sway * 0.6
		end
		tail.set(line, grow)
		core.set(inner, grow)
	end, function()
		for _, e in flames do e.Enabled = false end
		tail.fade(0.2)
		core.fade(0.12)
		if lamp then lamp.Enabled = false end
		if final then
			crater(ground, 15, 4)
			Wyrm.bite(ground)
			Kit.debris(ground, 14, 3, 60, 2.2, rgb(74, 58, 54), { name = "Boulder", props = { Material = Enum.Material.Slate, TextureID = "", Color = rgb(74, 58, 54) }, spread = 0.9 })
			for i = 1, 2 do task.delay(0.1 + i * 0.12, Kit.ring, ground + up(1), 10, 70 + i * 16, 0.7, MAIN, DEEP) end
		else
			crater(ground, 4.6 * scale, 1.7)
			Kit.flip(ground + up(3 * scale), BOOM, 8.5 * scale, 0.7, colors(Color3.new(1, 1, 1)), { LightEmission = 0.12, Brightness = 1.2 })
			Rain.fireLanding(ground, scale)
		end
	end)
end

Wyrm.beast, Wyrm.HAND = beast, HAND -- for the dragon somebody steers (RideFX)
return Wyrm
