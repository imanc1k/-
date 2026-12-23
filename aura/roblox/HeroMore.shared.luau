-- Two more powers for each of the first three heroes: comet and fire breath, ice balls and ice ridge, decay ray and leap through space.
-- Client-side visuals only, called by HeroFX like the newer heroes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Ice = require(ReplicatedStorage:WaitForChild("IceFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any
local FX, ID = Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BOOM, FROST = "rbxassetid://__BOOMFIRE__", "rbxassetid://__ICEFROST__"

local More = { dragon = { cast = {}, cue = {} }, ice = { cast = {}, cue = {} }, atom = { cast = {}, cue = {} } }

-- Fire ------------------------------------------------------------------------------------------------------
local GOLD, FLAME, RED = rgb(255, 226, 140), rgb(255, 125, 35), rgb(205, 32, 4)
local HOT, EMBER, SOOT = colors(WHITE, GOLD, FLAME), colors(GOLD, FLAME, RED), colors(rgb(70, 44, 36), rgb(24, 18, 18))
local LICK = Kit.with(Kit.BOOK, { -- tongues of flame, played from the beginning to the end
	Texture = ID.Flame, Color = colors(GOLD, FLAME, RED), LightEmission = 0.45, Brightness = 2.4, Rotation = range(-20, 20), Transparency = seq(0.05, 0.15, 1),
})
local function burning(at: Vector3, wide: number, time: number, rate: number) -- the floor keeps burning
	Kit.floor(at, ID.Crack, wide * 0.6, wide * 1.5, 0.15, time + 0.5, rgb(26, 18, 16), { bright = 1, high = 0.08 })
	Kit.floor(at, ID.Crack, wide * 0.6, wide * 1.45, 0.15, time, FLAME, { bright = 2.6, high = 0.1 })
	Kit.field(at + up(0.3), Vector3.new(wide * 0.8, 0.3, wide * 0.8), rate, time, Kit.with(LICK, { Lifetime = range(0.45, 0.75), Speed = range(1.5, 4), Acceleration = Vector3.new(0, 7, 0), SpreadAngle = Vector2.new(10, 10), Size = seq(2.2, 4.4, 1.6) }))
	Kit.field(at + up(0.3), Vector3.new(wide * 0.8, 0.3, wide * 0.8), rate * 0.7, time, { Color = EMBER, Size = seq(0.5, 0), Speed = range(4, 10) })
end
local function boom(at: Vector3, size: number)
	Kit.flip(at + up(size * 0.25), BOOM, size * 1.6, 0.6, colors(WHITE), { LightEmission = 0.3, Brightness = 1.7 })
	Kit.glow(at + up(1), size * 0.5, size, 0.3, EMBER)
	Kit.ring(at + up(0.4), 2, size * 2.2, 0.38, GOLD, RED)
	Kit.sparks(at + up(1), math.floor(size * 2.2), 26 + size * 2, 0.9, 0.7, HOT, { SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Top })
	Kit.smoke(at + up(size * 0.3), math.ceil(size * 0.6), size * 0.7, 12, 1.1, SOOT)
	Kit.debris(at, math.ceil(size * 0.5), 0.8, 30, 0.9, rgb(70, 50, 44))
	Kit.crack(at, size * 1.6, 1.4, FLAME)
	Kit.light(at + up(3), rgb(255, 170, 80), 20 + size * 1.4, 4.5, 0.4)
end

-- The hero is the head of a comet; what it flew over burns for a while.
function More.dragon.cast.four(c)
	local p, from, time = c.p, c.from.Position, c.p.time
	local far = Kit.rush(c, p.length, time, 0.8)
	local shell, heart = Kit.mesh("Drop", c.from, 0.1, time + 0.3, Kit.neon(FLAME, 0.68)), Kit.mesh("Drop", c.from, 0.1, time + 0.3, Kit.neon(rgb(255, 176, 70), 0.74))
	local head = Kit.spot(from, 1.6, time + 1.4)
	local tongues = Kit.emitter(head, Kit.with(LICK, { Rate = 46, Brightness = 1.7, Transparency = seq(0.2, 0.35, 1), Lifetime = range(0.3, 0.5), Speed = range(1, 5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 6, 0), Size = seq(4.4, 3.6, 0.8) }))
	local specks = Kit.emitter(head, { Texture = ID.Glow, Color = EMBER, Rate = 90, Lifetime = range(0.4, 0.9), Speed = range(3, 12), SpreadAngle = Vector2.new(180, 180), Size = seq(0.7, 0), Brightness = 4, LightEmission = 1 })
	local tails = {}
	for i = 1, 5 do
		tails[i] = Kit.spot(from, 0.2, time + 0.8)
		Kit.streak(tails[i], if i == 1 then 2.4 else 0.8, 0.42, GOLD, RED)
	end
	Kit.light(head, FLAME, 30, 3.5, time + 0.35)
	Kit.during(time, function(t)
		local s = t * time
		local body = if c.root.Parent then c.root.Position else from
		local open = smooth(0, 0.07, s) * (1 - smooth(time * 0.86, time, s))
		head.CFrame = CFrame.lookAlong(body, c.look)
		local nose = Kit.upright(body + c.look * 4.2, -c.look, up(1)) * A(0, s * 14, 0) -- the drop is laid down: its tail points back
		Kit.put(shell, nose, Vector3.new(11, 15, 11) * open + Vector3.one * 0.05)
		Kit.put(heart, nose * C(0, 0.5, 0), Vector3.new(8, 10, 8) * open + Vector3.one * 0.05)
		for i, tail in tails do tail.CFrame = head.CFrame * C(if i == 1 then Vector3.zero else around(i / 4 * TAU + s * 20, 2.6)) * A(0, 0, i) end
	end, function()
		tongues.Enabled, specks.Enabled = false, false
		shell:Destroy()
		heart:Destroy()
		local at = Kit.ground(from + c.look * (far + 6)) -- in front of him, not on him
		boom(at, 10)
		Kit.shake(at, 2.2, 0.4)
		Kit.sound(at, "HitSound", 1, 0.7)
	end)
	for i = 0, 1 do -- two dragons twist round it
		Dragon.fly(function(t)
			local angle = t * 8 + i * math.pi
			return from + c.look * (far + 7) * (1 - (1 - t) ^ 1.6) + up(0.6 + 2.4 * math.sin(angle)) + Vector3.new(-c.look.Z, 0, c.look.X) * 2.6 * math.cos(angle)
		end, time + 0.12, function() return 1.25 end, 5, 0.7)
	end
	Kit.path(c.from, far, 6, time, function(i, floor, cf) -- two rows of flames, the way between them is free: the hero can be seen from behind
		if i % 2 == 1 then Kit.floor(floor, ID.Crack, 4, 9, 0.15, p.trail, FLAME, { bright = 2.2, high = 0.1 }) end
		for side = -1, 1, 2 do
			local at = floor + cf.RightVector * side * 3.6
			Kit.field(at + up(0.3), Vector3.new(1.6, 0.3, 3), 7, p.trail, Kit.with(LICK, { Lifetime = range(0.4, 0.7), Speed = range(1.5, 4), Acceleration = Vector3.new(0, 7, 0), SpreadAngle = Vector2.new(8, 8), Size = seq(1.8, 3.6, 1.2) }))
			Kit.field(at + up(0.3), Vector3.new(1.6, 0.3, 3), 5, p.trail, { Color = EMBER, Size = seq(0.5, 0), Speed = range(4, 10) })
		end
	end)
	Kit.ring(from, 2, 15, 0.3, GOLD, RED)
	Kit.smoke(from - up(1.5), 7, 5, 13, 0.8, SOOT)
	FX.afterimage(c.character, FLAME)
	Kit.shake(from, 1.3, 0.3)
	Kit.sound(c.root, "Whoosh", 1, 0.7)
end

-- A dragon rises behind the shoulder and breathes; the flames follow the hero's look.
function More.dragon.cast.five(c)
	local p, time = c.p, c.p.time
	local mouth = Dragon.loom(c.root, time + 0.5, 17)
	local jet = {}
	local function stream(props: { [string]: any }) table.insert(jet, Kit.emitter(mouth, Kit.with({ EmissionDirection = Enum.NormalId.Front, Enabled = false, LightInfluence = 0 }, props))) end
	stream(Kit.with(LICK, { Rate = 74, Lifetime = range(0.5, 0.68), Speed = range(44, 56), SpreadAngle = Vector2.new(9, 9), Drag = 0.6, Acceleration = Vector3.new(0, 4, 0), Size = seq(1.8, 6.5, 11), Rotation = range(0, 360), RotSpeed = range(-60, 60), Color = EMBER }))
	stream({ Texture = ID.Glow, Color = EMBER, Rate = 40, Lifetime = range(0.25, 0.4), Speed = range(50, 62), SpreadAngle = Vector2.new(4, 4), Size = seq(1.2, 2.6), Transparency = seq(0.3, 0.55, 1), Brightness = 1.8, LightEmission = 1 })
	stream({ Texture = ID.Glow, Color = EMBER, Rate = 60, Lifetime = range(0.5, 1), Speed = range(34, 66), SpreadAngle = Vector2.new(15, 15), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.6), Size = seq(0.7, 0), Brightness = 4, LightEmission = 1, Acceleration = Vector3.new(0, 9, 0) })
	stream(Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SOOT, Rate = 15, Lifetime = range(0.9, 1.3), Speed = range(32, 40), Drag = 1.1, SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(0, 11, 0), Rotation = range(0, 360), Size = seq(2, 9, 13), Transparency = seq(1, 0.72, 0.6, 1) }))
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = FLAME, 0, 0
	local hot = Kit.spot(c.from, 0.2, time + 0.8)
	lamp.Parent = hot
	local mark, growl, now = 0.1, 0, 0
	task.delay(0.12, function()
		for _, e in jet do e.Enabled = true end
		if mouth.Parent then
			Kit.ring(mouth.Position, 1, 9, 0.25, GOLD, RED)
			Kit.star(mouth.Position, 7, 0.2, HOT)
		end
	end)
	Kit.during(time, function(_, dt)
		now += dt
		if not c.root.Parent then return end
		local look = (c.root.CFrame.LookVector * Kit.FLAT).Unit
		hot.CFrame = C(c.root.Position + look * 13 + up(2))
		lamp.Range, lamp.Brightness = 36, 0.8 + 0.3 * math.sin(now * 40)
		if now > mark then -- the floor under the flames
			mark = now + 0.16
			local wide = rng:NextNumber(-0.5, 0.5) * p.angle / 57
			local far = rng:NextNumber(9, p.length - 2)
			local spot = Kit.ground(c.root.Position + (A(0, wide, 0) * look) * far)
			burning(spot, 4 + far * 0.12, 1.1, 8)
			Kit.shake(spot, 0.5, 0.2)
		end
		if now > growl then
			growl = now + 0.3
			Kit.sound(mouth, "Whoosh", 0.8, rng:NextNumber(0.4, 0.55))
		end
	end, function()
		for _, e in jet do e.Enabled = false end
		lamp.Enabled = false
		if not c.root.Parent then return end
		local look = (c.root.CFrame.LookVector * Kit.FLAT).Unit
		for i = 1, 3 do -- the last breath goes off
			task.delay((i - 1) * 0.06, function() boom(Kit.ground(c.root.Position + look * (3 + i * 8)), 7 + i * 2) end)
		end
		Kit.shake(c.root.Position, 2, 0.4)
		Kit.sound(c.root, "HitSound", 1, 0.55)
	end)
	Kit.sound(c.root, "Whoosh", 1, 0.35)
end

-- Ice ---------------------------------------------------------------------------------------------------------
local SNOW, CYAN, DEEP = rgb(225, 248, 255), rgb(110, 205, 255), rgb(30, 100, 235)
local COLD, GLASS = colors(WHITE, SNOW, CYAN), colors(SNOW, CYAN, DEEP)
local MIST = { LightEmission = 0.35, LightInfluence = 0, Transparency = seq(0.45, 0.62, 1) }

local function tint(): { [string]: any }? -- every third spike is of deep blue ice without a picture
	return if rng:NextNumber() < 0.34 then { TextureID = "", Color = rgb(24, 84, 190):Lerp(CYAN, rng:NextNumber(0, 0.35)) } else nil
end
local function flakes(at: Vector3, count: number, speed: number, size: number)
	Kit.burst(Kit.spot(at, 1, 1.6), count, {
		Texture = ID.Flake, Color = colors(WHITE), LightEmission = 0.7, Lifetime = range(0.6, 1.3), Speed = range(speed * 0.3, speed), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, -5, 0),
		Rotation = range(0, 360), RotSpeed = range(-150, 150), Size = seq(size * 2, size * 0.4), Brightness = 2.4,
	})
end
-- A star of spikes breaks out where a ball lands.
local function starburst(at: Vector3, size: number, stay: number, count: number)
	Kit.floor(at, FROST, size * 0.5, size * 2.3, 0.2, stay + 1.4, WHITE, { bright = 1.5 })
	local turn = rng:NextNumber(0, TAU)
	for i = 1, count do
		local angle = turn + (i + rng:NextNumber(-0.25, 0.25)) / count * TAU
		local tall = size * rng:NextNumber(0.55, 0.85)
		local foot = CFrame.lookAlong(at + around(angle, size * 0.16) - up(0.4), around(angle, 1)) * A(-rng:NextNumber(0.55, 0.95), 0, 0)
		Kit.grow(if i % 2 == 0 then "IceSpireA" else "IceSpireB", foot, Vector3.new(tall * 1.15, tall, tall * 1.15), 0.11, stay + rng:NextNumber(0, 0.2), tint())
	end
	local tall = size * 1.05
	Kit.grow("IceSpireA", C(at - up(0.4)) * A(rng:NextNumber(-0.12, 0.12), turn, rng:NextNumber(-0.12, 0.12)), Vector3.new(tall * 1.1, tall, tall * 1.1), 0.13, stay + 0.1)
	Kit.glow(at + up(2), size * 0.6, size * 1.2, 0.3, GLASS)
	Kit.star(at + up(2), size * 0.9, 0.2, COLD)
	Kit.flip(at + up(size * 0.28), ID.Splash, size * 1.9, 0.5, COLD, { LightEmission = 0.5 })
	Kit.ring(at + up(0.4), 2, size * 2.6, 0.4, SNOW, DEEP)
	Kit.smoke(at + up(1), math.ceil(size * 0.7), size * 0.55, 15, 1, GLASS, MIST)
	flakes(at + up(2), 18, 30, 0.6)
	Kit.debris(at, 7, size * 0.16, 34, 0.9, SNOW, { name = "IceSpireB" })
	Kit.light(at + up(3), CYAN, 18 + size, 6, 0.45)
	Kit.shake(at, 1.5, 0.3)
	Kit.sound(at, "HitSound", 0.9, 1.5)
	task.delay(stay + 0.1, flakes, at + up(size * 0.3), 10, 14, 0.5)
end

-- Both balls leave the hands one after the other.
function More.ice.cast.four(c)
	local p = c.p
	local aside = Vector3.new(-c.look.Z, 0, c.look.X)
	for i = 1, 2 do
		local side = if i == 1 then 1 else -1
		task.delay((i - 1) * p.gap, function()
			local start = Ice.throw(c.character, side, 0.7) or (if c.root.Parent then c.root.CFrame * Vector3.new(side * 1.6, -0.4, -0.6) else c.from.Position)
			local goal = c.at + aside * side * 1.6
			local life = p.time + 0.05
			local ball, blue = Kit.mesh("FrostBall", C(start), 2.6, life, { TextureID = "", Color = rgb(156, 214, 255) }), Kit.mesh("FrostBall", C(start), 2.6, life, { TextureID = "", Color = rgb(38, 104, 205) })
			local tail = Kit.spot(start, 0.4, life + 1)
			Kit.streak(tail, 2, 0.3, WHITE, CYAN)
			Kit.streak(tail, 0.6, 0.42, SNOW, DEEP)
			local fumes = Kit.emitter(tail, Kit.with(Kit.BOOK, { Texture = ID.Flame, Color = colors(CYAN, DEEP), LightEmission = 0.7, Brightness = 1.6, Rate = 55, Lifetime = range(0.25, 0.45), Speed = range(0.5, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(4.2, 2.6, 0.5), Transparency = seq(0.5, 0.6, 1), ZOffset = -1.5 }))
			local snow = Kit.emitter(tail, { Texture = ID.Flake, Color = colors(WHITE), Rate = 40, Lifetime = range(0.5, 0.9), Speed = range(2, 6), SpreadAngle = Vector2.new(180, 180), RotSpeed = range(-150, 150), Size = seq(1.2, 0.3), Brightness = 2.4, LightEmission = 0.7 })
			local lamp = Instance.new("PointLight")
			lamp.Color, lamp.Range, lamp.Brightness, lamp.Parent = CYAN, 20, 0.8, tail
			local high = 2.5 + (goal - start).Magnitude * 0.14
			Kit.during(p.time, function(t)
				local at = start:Lerp(goal, t) + up(4 * high * t * (1 - t))
				local size = 2.6 + 2.4 * smooth(0, 0.5, t)
				tail.CFrame = C(at)
				Kit.put(ball, C(at) * Kit.yawed(c.look) * A(-t * 17, 0, side * t * 5), size)
				Kit.put(blue, C(at) * Kit.yawed(c.look) * A(-t * 13, side * t * 7, 1), size * 0.98)
			end, function()
				ball:Destroy()
				blue:Destroy()
				fumes.Enabled, snow.Enabled, lamp.Enabled = false, false, false
				starburst(goal, if i == 1 then 8 else 10.5, 1.2, if i == 1 then 7 else 10)
			end)
			Kit.sound(c.root, "Whoosh", 0.8, 1.2 + 0.2 * i)
		end)
	end
end

-- A ridge of huge spikes that all lean the same way, taller and taller.
function More.ice.cast.five(c)
	local p = c.p
	local rows = 11
	local aside = Vector3.new(-c.look.Z, 0, c.look.X)
	local fine = FX.quality >= 0.9
	Kit.path(c.from, p.length, rows, p.time, function(i, floor, cf)
		local k = i / rows
		local tall = (7 + 15 * k ^ 0.85) * rng:NextNumber(0.9, 1.12)
		local bend = if i % 2 == 0 then 1 else -1
		local function spire(offset: number, h: number, forward: number, out: number, late: number)
			local foot = CFrame.lookAlong(floor + aside * offset - up(h * 0.05), c.look) * A(0, 0, -out) * A(-forward, rng:NextNumber(-0.5, 0.5), 0)
			task.delay(late, function() Kit.grow(if rng:NextNumber() < 0.5 then "IceSpireA" else "IceSpireB", foot, Vector3.new(h * 1.2, h, h * 1.2), 0.13, p.stay + k * 0.35 - late, tint()) end)
		end
		spire(bend * rng:NextNumber(0.4, 1.8), tall, rng:NextNumber(0.42, 0.62), bend * 0.1, 0)
		spire(-bend * rng:NextNumber(3, 4.6), tall * 0.66, rng:NextNumber(0.3, 0.6), -bend * rng:NextNumber(0.2, 0.42), 0.04)
		spire(bend * rng:NextNumber(4.4, 6), tall * 0.45, rng:NextNumber(0.2, 0.6), bend * rng:NextNumber(0.35, 0.6), 0.07)
		if fine then
			spire(-bend * rng:NextNumber(5.6, 7.2), tall * 0.3, 0.3, -bend * rng:NextNumber(0.5, 0.8), 0.1)
			Kit.debris(floor, 2, 0.8 + k, 34, 0.8, SNOW, { name = "IceSpireB" })
		end
		Kit.floor(floor, FROST, 6, 17, 0.18, p.stay + 1.2, WHITE, { bright = 1.45, high = 0.09 + i * 0.004 })
		Kit.smoke(floor + up(1), 3, 5 + 2 * k, 15, 0.9, GLASS, MIST)
		flakes(floor + up(tall * 0.5), 6, 26, 0.7)
		if i % 2 == 1 then Kit.ring(floor + up(0.4), 3, 18, 0.35, SNOW, DEEP) end
		local tip = floor + up(tall * 0.8) + c.look * tall * 0.45
		task.delay(0.1, Kit.star, tip, 5, 0.22, COLD)
		task.delay(rng:NextNumber(0.6, p.stay), Kit.star, tip, 4, 0.3, COLD) -- light runs over the ice
		Kit.light(floor + up(4), CYAN, 26, 5, 0.5)
		Kit.shake(floor, 1.3, 0.25)
		if i % 2 == 0 then Kit.sound(cf.Position, "HitSound", 0.7, rng:NextNumber(1.2, 1.7)) end
		task.delay(p.stay + k * 0.35 + 0.12, function() -- it bursts and sinks
			flakes(floor + up(tall * 0.35), 5, 18, 0.6)
			Kit.smoke(floor + up(2), 2, 6, 9, 0.9, GLASS, MIST)
			Kit.debris(floor + up(tall * 0.3), 2, 1 + k, 16, 0.8, SNOW, { name = "IceSpireA" })
		end)
	end)
	local middle = CFrame.lookAlong(Kit.ground(c.from.Position + c.look * p.length * 0.5) + up(0.8), c.look)
	Kit.field(middle, Vector3.new(11, 0.6, p.length), 22, p.stay, Kit.with(Kit.BOOK, { -- cold air rolls off it
		Texture = ID.Smoke, Color = GLASS, LightEmission = 0.3, LightInfluence = 0, Lifetime = range(1, 1.6), Speed = range(1, 3), SpreadAngle = Vector2.new(80, 80), Rotation = range(0, 360), Size = seq(3, 7), Transparency = seq(1, 0.74, 1), Brightness = 1,
	}))
	Kit.sound(c.root, "Thunder", 1, 1.4)
end

-- Atom ----------------------------------------------------------------------------------------------------------
local LILAC, VIOLET, INK = rgb(240, 200, 255), rgb(190, 70, 255), rgb(85, 25, 225)
local PLASMA, DECAY = colors(WHITE, LILAC, VIOLET), colors(LILAC, VIOLET, INK)

-- Three electrons circle round the hero, their thin rays meet in front of him and become the ray of decay, wound round by two threads and crossed by rings; it follows the look.
function More.atom.cast.four(c)
	local p, time = c.p, c.p.time
	local limbs = Kit.limbs(c.character)
	local life = time + 0.35
	local holder, tip, beams = Kit.ray(c.from.Position, c.from.Position + c.look * p.length, 5.6, VIOLET, life, { keep = true, length = 14, speed = 7 })
	local orb, shell = Kit.sphere(c.from.Position, 1.7, WHITE, 0, life), Kit.sphere(c.from.Position, 2.8, VIOLET, 0.5, life)
	local hoops = {}
	for i = 1, 5 do hoops[i] = Kit.mesh("Torus", C(0, -500, 0), 0.1, life, Kit.neon(if i % 2 == 0 then LILAC else VIOLET, 0.15)) end
	local ring1, ring2 = Kit.mesh("Torus", C(0, -500, 0), 0.1, life, Kit.neon(LILAC)), Kit.mesh("Torus", C(0, -500, 0), 0.1, life, Kit.neon(INK))
	local electrons = {}
	for i = 1, 3 do
		local from, goal, thin = Kit.ray(c.from.Position, c.from.Position + c.look * 9, 1.5, if i == 2 then LILAC else VIOLET, life, { keep = true, length = 8, speed = 9 })
		local ball = Kit.sphere(c.from.Position, 0.05, WHITE, 0, life)
		Kit.streak(ball, 0.8, 0.22, LILAC, INK)
		electrons[i] = { from = from, goal = goal, beams = thin, ball = ball, haze = Kit.sphere(c.from.Position, 0.05, VIOLET, 0.5, life) }
	end
	local COUNT = 12
	local threads = {}
	if FX.quality >= 0.6 then
		for i = 1, 2 do threads[i] = Kit.rope(COUNT, c.from.Position, { texture = ID.Stream, width = 0.9, color = if i == 1 then PLASMA else DECAY, life = life, glow = 1, lit = 0, bright = 3, speed = 5 }) end
	end
	local wide = {}
	for i, beam in beams do wide[i] = beam.Width0 end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Kit.people()
	local mark, now, hit = 0, 0, c.from.Position + c.look * p.length
	Kit.during(time + 0.2, function(_, dt)
		now += dt
		if not c.root.Parent then return end
		local look = (c.root.CFrame.LookVector * Kit.FLAT).Unit
		local a = Kit.palm(limbs.right) + look * 1.5
		local wall = workspace:Raycast(a, look * p.length, params)
		hit = if wall then wall.Position else a + look * p.length
		local reach = (hit - a).Magnitude * smooth(0, 0.12, now)
		local b = a + look * reach
		local power = smooth(0, 0.1, now) * (1 - smooth(time, time + 0.2, now)) * (1 + 0.12 * math.sin(now * 47))
		holder.CFrame = C(a)
		tip.WorldPosition = b
		for i, beam in beams do beam.Width0, beam.Width1 = wide[i] * power * 0.7, wide[i] * power * 1.3 end
		local across = look:Cross(up(1)).Unit
		local meet = a + look * math.min(8, reach)
		for i, e in electrons do -- wide apart, so the rays pass the hero on all sides
			local angle = i / 3 * TAU + now * 3.4
			local q = c.root.Position + look * 1.2 + up(1.9) + (across * math.cos(angle) * 5.4 + up(3.9 * math.sin(angle))) * smooth(0, 0.22, now)
			e.from.CFrame, e.ball.CFrame, e.haze.CFrame = C(q), C(q), C(q)
			e.goal.WorldPosition = meet
			e.ball.Size, e.haze.Size = Vector3.one * (0.95 * power + 0.02), Vector3.one * (1.8 * power + 0.02)
			for n, beam in e.beams do beam.Width0, beam.Width1 = 1.5 * ({ 1.7, 1.1, 0.38 })[n] * power * 0.6, 1.5 * ({ 1.7, 1.1, 0.38 })[n] * power * 1.2 end
		end
		orb.CFrame, orb.Size = C(a), Vector3.one * 1.7 * math.max(power, 0.02)
		shell.CFrame, shell.Size = C(a), Vector3.one * 2.8 * math.max(power, 0.02)
		Kit.put(ring1, C(a) * A(now * 9, now * 4, 0), 4 * power + 0.05)
		Kit.put(ring2, C(a) * A(0, now * -7, now * 8), 4.8 * power + 0.05)
		for i, hoop in hoops do -- rings run along the ray and grow
			local k = (now * 1.9 + i / #hoops) % 1
			Kit.put(hoop, Kit.upright(a + look * reach * k, look, up(1)), (2.6 + 4.6 * k) * power + 0.05)
			hoop.Transparency = 0.15 + 0.85 * smooth(0.7, 1, k)
		end
		for i, thread in threads do
			local points = {}
			local side = look:Cross(up(1)).Unit
			for n = 0, COUNT do
				local k = n / COUNT
				local angle = k * 13 - now * 15 + i * math.pi
				points[n + 1] = a + look * reach * k + (side * math.cos(angle) + up(math.sin(angle))) * (0.6 + 1.9 * k)
			end
			thread.set(points, power)
		end
		if now > mark and now < time then
			mark = now + 0.1
			Kit.sparks(b, 7, 34, 0.9, 0.45, PLASMA)
			Kit.glow(b, 5, 9, 0.2, DECAY)
			Kit.arcs(a + look * reach * rng:NextNumber(), 1, 5, 0.22, DECAY)
			local floor = Kit.ground(a + look * reach * rng:NextNumber(0.15, 1))
			Kit.floor(floor, ID.Crack, 2, 8, 0.1, 0.9, VIOLET, { bright = 2 })
			Kit.shake(a, 0.6, 0.15)
		end
	end, function()
		for _, part in { orb, shell, ring1, ring2 } do part:Destroy() end
		for _, e in electrons do
			e.ball.Transparency = 1
			e.haze:Destroy()
			e.from:Destroy()
		end
		for _, hoop in hoops do hoop:Destroy() end
		for _, thread in threads do thread.fade(0.1) end
	end)
	Kit.light(holder, VIOLET, 34, 6, time + 0.2)
	task.delay(time, function() -- the last hit
		if not c.root.Parent then return end
		local at = Kit.ground(hit - (hit - c.root.Position).Unit * 2)
		Atom.blast(at, 1.7)
		Kit.shake(at, 1.8, 0.4)
	end)
	Kit.sound(c.root, "Thunder", 0.8, 1.7)
	for i = 0, 3 do task.delay(i * 0.35, Kit.sound, c.root, "Whoosh", 0.7, 0.45 + i * 0.08) end
end

-- Space folds up here and unfolds there; where he was, it goes off.
function More.atom.cast.five(c)
	local from, to = c.from.Position, c.at + up(2.95)
	local way = (to - from) * Kit.FLAT
	local look = if way.Magnitude > 1 then way.Unit else c.look
	FX.afterimage(c.character, VIOLET)
	if c.own and c.root.Parent and not c.root.Anchored then c.root.CFrame, c.root.AssemblyLinearVelocity = CFrame.lookAlong(to, look), Vector3.zero end
	-- there: three rings swing open round him
	local hoops = {}
	for i = 1, 3 do hoops[i] = Kit.hoop(0.6, if i == 2 then LILAC else VIOLET, 2.6) end
	Kit.during(0.5, function(t)
		local open = 1 - (1 - t) ^ 3
		for i, hoop in hoops do
			hoop(C(to) * A(0, i * TAU / 3, 0) * A((1 - open) * 4 + 0.35 * i, 0, (1 - open) * 2), 1 + (6 + 3.5 * i) * open, smooth(0.45, 1, t))
		end
	end, function() end)
	Kit.star(to, 12, 0.24, PLASMA)
	Kit.glow(to, 4, 11, 0.35, DECAY)
	Kit.sparks(to, 26, 44, 1, 0.6, PLASMA)
	Kit.arcs(to, 5, 7, 0.4, DECAY)
	Kit.floor(Kit.ground(to), ID.Swirl, 3, 18, 0.3, 0.8, VIOLET, { bright = 2.2, spin = 1.4 })
	Kit.light(to, VIOLET, 30, 7, 0.45)
	task.delay(0.12, function()
		Kit.ring(to - up(2.4), 2, c.p.radius * 1.7, 0.35, LILAC, INK)
		Kit.shake(to, 1.3, 0.3)
	end)
	-- the way between
	Kit.ray(from, to, 1.8, VIOLET, 0.35)
	for i = 1, 3 do
		local runner = Kit.spot(from, 0.2, 0.7)
		Kit.streak(runner, 0.6, 0.32, LILAC, INK)
		local phase = i * TAU / 3
		Kit.during(0.16, function(t)
			local frame = CFrame.lookAt(from:Lerp(to, t), to + look * 0.1)
			runner.CFrame = frame * C(around(phase + t * 9, 0) + Vector3.new(math.cos(phase + t * 9), math.sin(phase + t * 9), 0) * 2.4 * math.sin(t * math.pi))
		end, function() end)
	end
	-- here: everything is sucked into one point
	local ball, core = Kit.sphere(from, 12, INK, 0.7, 0.5), Kit.sphere(from, 0.5, WHITE, 0, 0.5)
	Kit.burst(Kit.spot(from, 15, 0.8), 34, {
		Texture = ID.Glow, Color = DECAY, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.8), Lifetime = range(0.3), Speed = range(22, 26), Size = seq(1, 0.3), Transparency = seq(0.3, 0), Brightness = 4, LightEmission = 1,
	})
	Kit.during(0.34, function(t)
		ball.Size = Vector3.one * (12 - 11.4 * t * t)
		ball.Transparency = 0.7 - 0.6 * t
		core.Size = Vector3.one * (0.5 + 1.6 * t)
	end, function()
		ball:Destroy()
		core:Destroy()
		Atom.blast(Kit.ground(from), 2)
		Kit.star(from, 15, 0.25, PLASMA)
		Kit.shake(from, 2, 0.4)
	end)
	Kit.sound(from, "Whoosh", 1, 0.5)
	Kit.sound(to, "Whoosh", 0.9, 1.5)
end

return More
