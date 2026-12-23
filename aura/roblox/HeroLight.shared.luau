-- Light: a halo, two wings, falling feathers; spears, a ray of the sun, a holy circle, a shield and a sword as high as a tower.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(255, 253, 235), rgb(255, 215, 110), rgb(255, 150, 30)
local SHINE, GOLD = colors(WHITE, PALE, MAIN), colors(PALE, MAIN, DEEP)
local SEAL = "rbxassetid://__SEALLIGHT__"
local FEATHERS = { Texture = ID.Feather, Color = colors(WHITE, PALE), LightEmission = 0.35, Brightness = 1.7, Lifetime = range(1.4, 2.4), Rotation = range(0, 360), RotSpeed = range(-120, 120), Size = seq(1.1, 1.1, 0.8), Transparency = seq(0, 0.1, 1), Acceleration = up(-7), Drag = 1.6 }

local Light = { cast = {}, cue = {} }

local function feathers(at: Vector3, count: number, speed: number, box: number)
	Kit.burst(Kit.spot(at, box, 2.8), count, Kit.with(FEATHERS, { Speed = range(speed * 0.3, speed), SpreadAngle = Vector2.new(180, 180) }))
end
local function glint(at: Vector3, size: number) -- a hit: star, thin rays, sparks
	Kit.star(at, size, 0.2, SHINE)
	Kit.glow(at, size * 0.25, size * 0.6, 0.25, GOLD)
	Kit.sparks(at, math.floor(size * 1.6), 24 + size * 2, 0.7, 0.5, GOLD)
end
-- A wing at `shoulder` (looks where the hero looks). `side`: 1 right, -1 left. `spread`: 0 folded, 1 wide open.
local function wing(part: BasePart, shoulder: CFrame, side: number, spread: number, size: number)
	local cf = shoulder * A(0, 0, side * (0.35 - 0.6 * spread)) * A(0, side * (1.15 - 0.95 * spread), 0)
	Kit.put(part, if side > 0 then cf else cf * A(0, math.pi, 0), size)
end

Light.aura = Kit.aura("light", function(character, root, limbs, keep)
	local halo = keep(Kit.mesh("Torus", root.CFrame, 0.1, 1e6, Kit.neon(rgb(190, 145, 62))))
	local glory, images = Kit.picture(ID.Halo, 1.1, 1e6)
	keep(glory)
	for _, image in images do image.ImageColor3, image.ImageTransparency = MAIN, 0.35 end
	local wings = { keep(Kit.mesh("Wing", root.CFrame, 0.1, 1e6)), keep(Kit.mesh("Wing", root.CFrame, 0.1, 1e6)) }
	local dust = Kit.carrier(keep, Vector3.new(6, 2.4, 2.4))
	Kit.emitter(dust, Kit.with(FEATHERS, { Rate = 1.6, Speed = range(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-2.4), Size = seq(0.7) }))
	Kit.emitter(dust, { Texture = ID.Star, Color = GOLD, Rate = 9, Lifetime = range(0.5, 1.1), Speed = range(0.5, 2.5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Size = seq(0, 0.75, 0), Brightness = 3, LightEmission = 1 })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = MAIN, 12, 0.3, dust
	return function(_, t)
		local grow = smooth(0, 0.7, t)
		local body, head = root.CFrame, limbs.head.CFrame
		Kit.put(halo, head * C(0, 1.35 + 0.08 * math.sin(t * 2), 0.15) * A(0.16, 0, 0), Vector3.new(2 * grow + 0.02, 1.7, 2 * grow + 0.02))
		glory.CFrame, glory.Size = head * C(0, 0.3, 0.9) * A(0, 0, t * 0.25), Vector3.new(5 * grow + 0.05, 5 * grow + 0.05, 0.05)
		local flat = (root.AssemblyLinearVelocity * Kit.FLAT).Magnitude
		local beat = math.sin(t * (if flat > 2 then 7 else 2.4))
		for i, part in wings do
			local s = i * 2 - 3
			wing(part, body * C(s * 0.35, 0.95, 0.62), s, 0.62 + 0.28 * beat + (if flat > 2 then 0.1 else 0), 4.4 * grow + 0.05)
		end
		dust.CFrame = body * C(0, 1, 0.6)
	end
end)

function Light.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	Blocks.pillar(floor, Blocks.STYLES.light, 80, 6, 1.1)
	Kit.floor(floor, SEAL, 2, 17, 0.5, 1.7, WHITE, { bright = 1.6, spin = 0.2, close = 0.5 })
	feathers(floor + up(5), 24, 16, 3)
	task.delay(0.45, function()
		glint(root.Position + up(1), 16)
		Kit.ring(floor + up(0.4), 2, 28, 0.5, WHITE, MAIN)
		Kit.sound(root, "Whoosh", 0.9, 1.4)
	end)
end

function Light.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1.08)
	Kit.sound(root, "Whoosh", 0.55, 1.15 + index * 0.08)
end
function Light.strike(root: BasePart, index: number)
	local at = (root.CFrame * CFrame.new(0, 0.5, -4.8)).Position
	glint(at, if index == 4 then 9 else 4.5)
	if index == 4 then -- three spears come down
		for i = -1, 1 do
			local spot = Kit.ground((root.CFrame * CFrame.new(i * 3, 0, -6 + math.abs(i) * 1.5)).Position)
			local cf = CFrame.lookAlong(spot, (up(-1) + root.CFrame.LookVector * 0.25).Unit, root.CFrame.LookVector)
			local spear = Kit.mesh("LightSpear", cf * C(0, 0, 26), Vector3.new(11, 14, 10), 1)
			Kit.streak(spear, 1.2, 0.2, WHITE, MAIN)
			task.delay(0.03 + math.abs(i) * 0.05, function()
				Kit.move(spear, 0.1, cf * C(0, 0, 4), Vector3.new(11, 14, 10), Enum.EasingStyle.Linear)
				task.wait(0.1)
				glint(spot + up(0.6), 6)
				Kit.crack(spot, 7, 1, MAIN)
				task.wait(0.45)
				Kit.tween(spear, 0.3, { Transparency = 1 })
			end)
		end
		feathers(at, 8, 12, 2)
	end
end

-- Seven spears line up behind the shoulders and fly out like a fan.
-- Seven gates open over the shoulders, a spear flies out of each and stays in the floor at the end of its way.
function Light.cast.wave(c)
	local p = c.p
	local seat = CFrame.lookAlong(c.from.Position, c.look)
	local skip, weak = Kit.people(), FX.quality < 0.6
	for i = 1, p.count do
		local k = (i - 1) / (p.count - 1) - 0.5
		local late = math.abs(i - (p.count + 1) / 2) * 0.05
		local start = seat * C(k * 15, 6.4 - math.abs(k) * 6.4, 1.4)
		local way = seat * A(0, math.rad(p.angle * k), 0)
		local spear = Kit.mesh("LightSpear", start, 0.1, late + p.time + 1.4)
		if not weak or i % 2 == 1 then
			local gate, images = Kit.picture(SEAL, 1.9, 0.75)
			for _, image in images do image.ImageColor3 = MAIN end
			Kit.during(0.72, function(t)
				local wide = 4.6 * smooth(0, 0.18, t) * (1 - smooth(0.7, 1, t))
				gate.CFrame, gate.Size = start * A(0, 0, t * 3 * (if i % 4 < 2 then 1 else -1)), Vector3.new(wide + 0.05, wide + 0.05, 0.05)
				for _, image in images do image.ImageTransparency = 0.05 + 0.95 * smooth(0.6, 1, t) end
			end, function() gate:Destroy() end)
		end
		Kit.glow(start, 1.4, 3.2, 0.24, GOLD)
		local trail = Kit.streak(spear, 1.8, 0.42, PALE, MAIN)
		Kit.during(late + p.time, function(t)
			local s = t * (late + p.time)
			local k2 = math.clamp((s - late) / p.time, 0, 1)
			local on = way * C(0, 0.2, -p.length * k2 - 1)
			local cf = start:Lerp(on, math.min(k2 * 5, 1))
			Kit.put(spear, CFrame.lookAlong(cf.Position, way.LookVector) * A(0, 0, s * 16), Vector3.new(14, 18, 11) * math.min(s / 0.06, 1))
		end, function()
			trail.Enabled = false
			local floor = Kit.ground((way * C(0, 0.2, -p.length - 2)).Position, skip)
			Kit.put(spear, CFrame.lookAlong(floor + up(3.2), way.LookVector) * A(-0.75, 0, 0), Vector3.new(14, 18, 11)) -- it sticks in the floor
			glint(floor + up(1), 7)
			Kit.ring(floor + up(0.4), 1, 11, 0.35, WHITE, MAIN)
			if not weak or i % 2 == 1 then Kit.ray(floor, floor + up(34), 2.4, MAIN, 0.55) end
			task.delay(0.6, Kit.tween, spear, 0.4, { Transparency = 1 })
		end)
	end
	Kit.light((seat * C(0, 5, 0)).Position, MAIN, 34, 4, 0.5)
	feathers(c.from.Position, 14, 16, 3)
	Kit.shake(c.from.Position, 0.8, 0.25)
	for i = 0, 2 do task.delay(i * 0.05, Kit.sound, c.root, "Whoosh", 0.7, 1.4 + i * 0.15) end
end

-- A ray of the sun walks behind the victim.
function Light.cast.rain(c)
	local p, at = c.p, c.at
	local life = p.time + 0.9
	local holder = Kit.spot(at, 0.2, life + 0.6)
	local foot, sky = Instance.new("Attachment"), Instance.new("Attachment")
	sky.Position = Vector3.new(14, 110, 8)
	foot.Parent, sky.Parent = holder, holder
	local beams = {}
	for i, layer in { { DEEP, 1.5, 0.55 }, { MAIN, 1, 0.25 }, { WHITE, 0.45, 0.05 } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture = foot, sky, ID.Stream
		b.TextureMode, b.TextureLength, b.TextureSpeed = Enum.TextureMode.Static, 46, -2 - i
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Brightness = true, 0.75, 0, 2
		b.Color, b.Transparency, b.ZOffset = ColorSequence.new(layer[1] :: Color3), NumberSequence.new(layer[3] :: number, 0.85), i * 0.1
		b.Width0, b.Width1 = 0, 0
		b.Parent = holder
		beams[i] = { b, p.radius * 1.75 * (layer[2] :: number) }
	end
	local plate = Kit.floor(at, SEAL, p.radius, p.radius * 2.5, 0.4, life, WHITE, { bright = 1.8, close = 0.4 })
	local hot = Kit.spot(at, Vector3.new(p.radius * 1.5, 0.3, p.radius * 1.5), life + 1)
	Kit.emitter(hot, { Texture = ID.Glow, Color = GOLD, Rate = 60, Lifetime = range(0.5, 1), Speed = range(8, 24), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10), Size = seq(0.7, 0), Brightness = 4, LightEmission = 1 })
	Kit.emitter(hot, Kit.with(FEATHERS, { Rate = 5, Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180) }))
	Kit.light(hot, MAIN, 34, 6, life)
	c.ray = { at = at, goal = at, speed = p.speed }
	local mark = 0
	Kit.during(life, function(t, dt)
		local s, r = t * life, c.ray
		local way = r.goal - r.at
		if way.Magnitude > 0.05 then r.at += way.Unit * math.min(way.Magnitude, r.speed * 1.25 * dt) end
		local on = smooth(0.05, 0.4, s) * (1 - smooth(p.time + 0.42, life, s))
		for _, b in beams do b[1].Width0, b[1].Width1 = b[2] * on * (1 + 0.06 * math.sin(s * 30)), b[2] * on * 1.6 end
		holder.CFrame, hot.CFrame = C(r.at), C(r.at + up(0.4))
		plate.CFrame = C(r.at + up(0.16)) * A(0, s * 1.3, 0)
		if s > mark and s > 0.4 and s < p.time + 0.4 then
			mark = s + 0.2
			Kit.floor(r.at, ID.Crack, 4, 11, 0.12, 1.3, MAIN, { bright = 1.6, clear = 0.2, high = 0.1 })
			Kit.ring(r.at + up(0.4), 2, p.radius * 2.6, 0.35, WHITE, MAIN)
			Kit.shake(r.at, 0.6, 0.2)
		end
	end, function()
		for _, e in hot:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
	end)
	Kit.star(at + up(0.8), 12, 0.3, SHINE)
	Kit.sound(at, "Thunder", 0.6, 1.5)
	task.delay(p.time + 0.4, function()
		local r = c.ray
		glint(r.at + up(1.5), 16)
		Kit.ring(r.at + up(0.4), 3, p.radius * 4, 0.45, WHITE, MAIN)
		feathers(r.at + up(3), 14, 22, 2)
		Kit.shake(r.at, 1.7, 0.35)
		Kit.sound(r.at, "Thunder", 0.8, 1.1)
	end)
end
function Light.cue.rain(c, place: Vector3) if c.ray then c.ray.goal = place end end

-- A holy circle: walls of light all round, everything inside is healed or burnt.
function Light.cast.skill(c)
	local p, at, R = c.p, c.at, c.p.radius
	local life = p.time
	Kit.floor(at, SEAL, 4, R * 2.1, 0.5, life + 0.3, WHITE, { bright = 1.7, spin = 0.09, close = 0.35, style = Enum.EasingStyle.Back })
	Kit.floor(at, SEAL, 2, R * 1.1, 0.5, life + 0.3, MAIN, { bright = 1.4, spin = -0.16, close = 0.35, high = 0.22, clear = 0.25 })
	local holder = Kit.spot(at, 0.2, life + 0.6)
	local walls = {}
	local count = 14
	for i = 1, count do -- curtains of light stand on the rim
		local foot, top = Instance.new("Attachment"), Instance.new("Attachment")
		foot.Parent, top.Parent = holder, holder
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture = foot, top, ID.Stream
		b.TextureMode, b.TextureLength, b.TextureSpeed = Enum.TextureMode.Static, 16, 0.8
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Brightness = true, 0.8, 0, 1.6
		b.Color, b.Transparency = ColorSequence.new(PALE, MAIN), NumberSequence.new(0.35, 1)
		b.Parent = holder
		walls[i] = { b, foot, top }
	end
	local inside = Kit.spot(at + up(0.4), Vector3.new(R * 1.4, 0.3, R * 1.4), life + 1.4)
	Kit.emitter(inside, { Texture = ID.Star, Color = GOLD, Rate = 40, Lifetime = range(0.8, 1.5), Speed = range(4, 10), EmissionDirection = Enum.NormalId.Top, Size = seq(0, 1.1, 0), Brightness = 3, LightEmission = 1 })
	Kit.emitter(inside, Kit.with(FEATHERS, { Rate = 5, Speed = range(3, 7), EmissionDirection = Enum.NormalId.Top, Acceleration = up(-3) }))
	Kit.light(at + up(5), MAIN, 40, 4, life)
	Kit.during(life, function(t)
		local s = t * life
		local on = smooth(0, 0.4, s) * (1 - smooth(life - 0.25, life, s))
		for i, w in walls do
			local a = i / count * TAU + s * 0.55
			w[2].Position, w[3].Position = around(a, R * 0.97), around(a, R * 1.02, (6 + 3.4 * math.sin(s * 3 + i * 1.7)) * on)
			w[1].Width0, w[1].Width1 = 3.4 * on, 4.6 * on
		end
	end, function()
		for _, e in inside:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
	end)
	local beats = p.ticks // 2
	for i = 1, beats do task.delay(i * life / beats, function()
		Kit.ring(at + up(0.4), 3, R * 2.1, 0.5, WHITE, MAIN)
		Kit.sound(at, "Whoosh", 0.4, 1.7)
	end) end
	task.delay(life, function()
		Kit.glow(at + up(3), 10, 26, 0.4, GOLD)
		glint(at + up(3), 22)
		Kit.ring(at + up(0.6), 4, R * 3, 0.45, WHITE, MAIN)
		feathers(at + up(3), 18, 30, 4)
		Kit.shake(at, 1.8, 0.4)
		Kit.sound(at, "Thunder", 0.8, 1.3)
	end)
	Kit.sound(at, "Thunder", 0.45, 1.9)
end

-- A dash on wide wings.
function Light.cast.four(c)
	local p, from = c.p, c.from.Position
	local time = p.time
	local big = { Kit.mesh("Wing", c.from, 0.1, time + 0.6), Kit.mesh("Wing", c.from, 0.1, time + 0.6) }
	local runners = {}
	for i = 1, 4 do
		runners[i] = Kit.spot(from, 0.2, time + 0.8)
		Kit.streak(runners[i], if i > 2 then 0.55 else 0.7, 0.32, MAIN, DEEP)
	end
	Kit.during(time + 0.3, function(t)
		local s = t * (time + 0.3)
		if not c.root.Parent then return end
		local body = CFrame.lookAlong(c.root.Position, c.look)
		local open = smooth(0, 0.1, s) * (1 - smooth(time, time + 0.3, s))
		for i, part in big do
			local side = i * 2 - 3
			wing(part, body * C(side * 0.5, 1.2, 0.5), side, 1.1 - 0.6 * smooth(0.05, time, s), 10.5 * open + 0.05)
			part.Transparency = smooth(time, time + 0.3, s)
		end
		for i, part in runners do part.CFrame = body * C(({ -1, 1, -7.5, 7.5 })[i], if i > 2 then 2.2 else -0.6, 0.5) end
	end, function() end)
	Kit.path(c.from, p.length, 7, time, function(_, floor)
		feathers(floor + up(3), 5, 12, 3)
		Kit.sparks(floor + up(2), 6, 22, 0.8, 0.5, GOLD)
		Kit.ring(floor + up(0.4), 2, 12, 0.35, WHITE, MAIN)
	end)
	Kit.rush(c, p.length, time, 1.2)
	glint(from, 10)
	FX.afterimage(c.character, MAIN)
	task.delay(time * 0.5, function() if c.character.Parent then FX.afterimage(c.character, MAIN) end end)
	Kit.shake(from, 1, 0.25)
	Kit.sound(c.root, "Whoosh", 1, 1.2)
end

-- The shield of dawn: a ball of glass cells that bursts into light.
function Light.cast.five(c)
	local p = c.p
	local ball = Kit.mesh("ShieldBall", c.from, 0.1, p.time + 0.7, { Material = Enum.Material.ForceField, Color = MAIN, Transparency = 0, TextureID = "" }) -- without a picture only its edge glows, the hero stays in view
	local rim = { Kit.hoop(p.time + 0.2, MAIN, 2.4), Kit.hoop(p.time + 0.2, PALE, 2.4) }
	local plate = Kit.floor(Kit.ground(c.from.Position), SEAL, 2, 15, 0.35, p.time + 0.3, WHITE, { bright = 1.6, close = 0.25 })
	local inside = Kit.spot(c.from, 5, p.time + 1.2)
	Kit.emitter(inside, { Texture = ID.Star, Color = GOLD, Rate = 26, Lifetime = range(0.5, 1), Speed = range(1, 4), SpreadAngle = Vector2.new(180, 180), Size = seq(0, 0.9, 0), Brightness = 3, LightEmission = 1 })
	Kit.light(inside, MAIN, 22, 4, p.time)
	Kit.during(p.time, function(t)
		local s = t * p.time
		if not c.root.Parent then return end
		local at = c.root.Position
		local size = 11.5 * smooth(0, 0.22, s) * (1 + 0.025 * math.sin(s * 9)) + 1.6 * smooth(p.time - 0.3, p.time, s)
		Kit.put(ball, C(at) * A(0.2, s * 0.8, 0), size)
		local clear = 0.05 + 0.95 * smooth(p.time - 0.2, p.time, s)
		rim[1](C(at) * A(s * 1.7, 0, 0.5), size * 1.16, clear)
		rim[2](C(at) * A(1.2, s * -1.3, s * 1.1), size * 1.26, clear)
		plate.CFrame = C(at - up(2.8)) * A(0, s * 0.9, 0)
		inside.CFrame = C(at)
	end, function()
		inside.ParticleEmitter.Enabled = false
		local at = if c.root.Parent then c.root.Position else ball.Position
		Kit.move(ball, 0.34, C(at) * A(0.2, 4, 0), p.radius * 2.2)
		Kit.tween(ball, 0.34, { Transparency = 1 })
		glint(at, 24)
		Kit.glow(at, 9, 22, 0.35, GOLD)
		Kit.ring(at - up(2.4), 3, p.radius * 2.7, 0.45, WHITE, MAIN)
		Kit.sparks(at, 46, 64, 1.1, 0.7, GOLD)
		feathers(at, 16, 30, 3)
		Kit.shake(at, 2, 0.4)
		Kit.sound(c.root, "Thunder", 0.8, 1.35)
	end)
	Kit.sound(c.root, "Whoosh", 0.8, 1.6)
end

-- The sword comes slowly out of a circle in the sky, then it falls.
function Light.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.light
	local SIZE, HANG, STAND = 62, p.time - 0.24, p.time + 1.5 -- it hangs in the sky, falls, stands in the floor and turns into light
	local life = STAND + 0.9
	local face = CFrame.lookAlong(at, c.look)
	Blocks.dusk(at, S, p.time + 1.6)
	Kit.film(c, { { 0, 18, 56, 5, 36, 80 }, { 1, 30, 62, 4, 44, 82 }, { 1.6, 38, 62, 5, 26, 80 }, { 2.5, 50, 64, 9, 24, 76 }, { 3.4, 66, 58, 13, 18, 72 } })
	Kit.floor(at, SEAL, 4, R * 2.6, 0.7, life, WHITE, { bright = 1.8, spin = 0.12, close = 0.5 })
	for i = 0, 2 do task.delay(i * 0.36, function() Kit.ring(at + up(0.5), R * 3, 3, 0.36, MAIN, WHITE) end) end
	local sword = Kit.mesh("HolySword", C(at + up(120)), SIZE, life)
	local edge = Instance.new("Highlight") -- its outline can be read against the light behind it
	edge.DepthMode, edge.FillTransparency, edge.OutlineColor, edge.OutlineTransparency = Enum.HighlightDepthMode.Occluded, 1, MAIN, 1
	edge.Adornee, edge.Parent = sword, sword
	local gleam = Kit.spot(at + up(90), Vector3.new(8, 50, 3), life + 1)
	local shed = Kit.emitter(gleam, { Texture = ID.Star, Color = GOLD, Rate = 60, Lifetime = range(0.6, 1.2), Speed = range(1, 6), SpreadAngle = Vector2.new(180, 180), Size = seq(0, 2.4, 0), Brightness = 3, LightEmission = 1 })
	local fall = Kit.emitter(gleam, Kit.with(FEATHERS, { Rate = 16, Speed = range(2, 8), SpreadAngle = Vector2.new(180, 180), Lifetime = range(2.4, 3.6), Size = seq(1.7) }))
	Kit.light(gleam, MAIN, 60, 2.2, life)
	local shaft, _, beams = Kit.ray(at + up(110), at, 9, MAIN, life, { keep = true, length = 50 }) -- light falls on the place first
	local molten = false
	Kit.during(life, function(t)
		local s = t * life
		local high = 44 - 9 * smooth(0, HANG, s)
		if s > HANG then high = 35 * (1 - math.min((s - HANG) / 0.24, 1) ^ 2) - 5 * smooth(HANG, HANG + 0.24, s) end
		local gone = smooth(STAND, life, s)
		local cf = (face + up(high + gone * 9)) * A(0, (1 - smooth(0, HANG, s)) * 2.4, 0)
		Kit.put(sword, cf, Vector3.new(1.35, 1, 1.5) * SIZE * (0.4 + 0.6 * smooth(0, 0.5, s)))
		if gone > 0 and not molten then
			molten = true
			sword.TextureID, sword.Material, sword.Color = "", Enum.Material.Neon, MAIN
			Kit.sparks(cf * C(0, 28, 0), 40, 26, 1.3, 1.1, GOLD, { box = Vector3.new(7, 50, 3) })
			feathers((cf * C(0, 28, 0)).Position, 22, 18, 20)
		end
		sword.Transparency = if molten then 0.35 + 0.65 * gone else 1 - smooth(0, 0.3, s)
		edge.OutlineTransparency = math.max(1 - smooth(0.2, 0.5, s), gone)
		gleam.CFrame = cf * C(0, 28, 0)
		local on = if s < p.time then smooth(0, 0.3, s) * (1 - 0.72 * smooth(0.4, 1, s)) else 0.9 * (1 - smooth(p.time, p.time + 0.55, s)) -- the way is shown first, then the sword is what counts
		for i, b in beams do
			local wide = ({ 15, 10, 4 })[i] * on * (if s > p.time then 1.5 else 1)
			b.Width0, b.Width1 = wide * 1.5, wide
		end
	end, function() shed.Enabled, fall.Enabled = false, false end)
	Kit.sound(at, "Thunder", 0.6, 1.6)
	task.delay(p.time, function()
		Kit.star(at + up(5), 50, 0.32, SHINE)
		Kit.glow(at + up(5), 20, 44, 0.45, GOLD)
		Blocks.pillar(at, S, 120, 20, 0.5)
		Blocks.crater(at, S, R * 0.7, 13, 2)
		Blocks.embers(at + up(2), S, 70, 86, 1.5)
		Blocks.lamp(at + up(9), PALE, 12, 0.9)
		Kit.crack(at, R * 3.2, 2.6, MAIN)
		Kit.ring(at + up(0.7), 4, R * 5.2, 0.6, WHITE, MAIN)
		Kit.ring(at + up(5), 4, R * 3.6, 0.8, PALE, DEEP)
		for i = 0, 3 do -- a cross of light runs over the floor
			local way = face * A(0, i * math.pi / 2, 0)
			for j = 1, 7 do
				task.delay(j * 0.035, function()
					local spot = way * Vector3.new(0, 0, -p.cross * j / 7)
					Kit.ray(spot, spot + up(17 - j * 1.5), 6, MAIN, 0.75, { taper = 0.3 })
					Kit.floor(spot, ID.Crack, 3, 10, 0.12, 1.5, MAIN, { bright = 2 })
					Kit.sparks(spot + up(1), 5, 34, 0.9, 0.6, GOLD)
				end)
			end
		end
		feathers(at + up(12), 40, 46, 12)
		Kit.shake(at, 4.2, 0.9)
		Kit.sound(at, "Thunder", 1, 0.8)
		Kit.sound(at, "HitSound", 1, 0.5)
	end)
end

return Light
