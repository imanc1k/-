-- The demon: horns, smoke, two shadow arms on the back; claws, blood spikes, hell chains, an eye, and arms that drag people under the floor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Later = require(ReplicatedStorage:WaitForChild("Later")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU, BACK = CFrame.new, CFrame.Angles, 2 * math.pi, Enum.EasingStyle.Back
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(255, 170, 190), rgb(255, 40, 90), rgb(150, 0, 45)
local HOT, BLOOD, SOOT = colors(PALE, MAIN, DEEP), colors(MAIN, DEEP), colors(rgb(96, 12, 58), rgb(20, 4, 16))
local FEET = up(2.9)

local Demon = { cast = {}, cue = {} }

-- An arm of darkness: one beam that bends by itself, so there are no joints to be seen, light that streams along it, and a hand that is open or closed.
-- o: width (at the wrist), scale (of the hand), life, rim (a Kit.rim that lights the hands)
local FLESH, STREAM = colors(rgb(226, 70, 104), rgb(232, 112, 206), rgb(170, 116, 255)), colors(rgb(255, 30, 70), rgb(255, 60, 170), rgb(170, 70, 255))
local function facing(at: Vector3, way: Vector3): CFrame -- a beam leaves an attachment along its X axis
	local side = way:Cross(if math.abs(way.Y) < 0.95 then Kit.UP else Vector3.xAxis).Unit
	return CFrame.fromMatrix(at, way, side:Cross(way), side)
end
local function newArm(at: Vector3, o: { [string]: any })
	local holder = Kit.spot(at, 0.2, o.life)
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent, to.Parent = holder, holder
	local ribbons: { [Beam]: number } = {}
	local function ribbon(texture: string, wide: number, props: { [string]: any })
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureLength = from, to, texture, Enum.TextureMode.Stretch, 1
		b.FaceCamera, b.Segments = true, if FX.quality < 0.6 then 14 else 26
		for key, value in props do (b :: any)[key] = value end
		b.Parent = holder
		ribbons[b] = wide
	end
	ribbon(ID.Arm, 1, { Color = FLESH, LightEmission = 0, LightInfluence = 0.15, Brightness = 1.3, Transparency = NumberSequence.new(0) })
	if FX.quality >= 0.6 then ribbon(ID.Stream, 2.8, { Color = STREAM, LightEmission = 1, LightInfluence = 0, Brightness = 1, Transparency = seq(0.72, 0.84, 0.92), TextureSpeed = 0.9, ZOffset = -0.5 }) end
	local rim = o.rim or function(part) return part end
	local arm = { holder = holder, open = rim(Kit.mesh("DemonHand", C(0, -500, 0), o.scale, o.life)), fist = rim(Kit.mesh("DemonGrip", C(0, -500, 0), o.scale, o.life)) }
	-- out of `base` along `out`, to `tip`, arriving along `way`; the palm looks along `look`
	function arm.set(base: Vector3, out: Vector3, tip: Vector3, way: Vector3, look: Vector3, closed: boolean, grow: number?)
		local g = grow or 1
		local far = (tip - base).Magnitude
		from.WorldCFrame, to.WorldCFrame = facing(base, out), facing(tip, way)
		for b, wide in ribbons do
			b.CurveSize0, b.CurveSize1 = far * 0.55, far * 0.4
			b.Width0, b.Width1 = o.width * 1.9 * wide * g, o.width * wide * g
		end
		Kit.put(if closed then arm.fist else arm.open, Kit.upright(tip, way, look), o.scale * g)
		Kit.hide(if closed then arm.open else arm.fist)
	end
	function arm.gone()
		for b in ribbons do b.Enabled = false end
		Kit.hide(arm.open)
		Kit.hide(arm.fist)
	end
	return arm
end

local function claw(at: Vector3, size: number, life: number) -- four cuts in the air
	Kit.burst(Kit.spot(at, 0.2, life + 0.2), 1, {
		Texture = ID.Claw, Color = HOT, Lifetime = range(life), Speed = range(0), Rotation = range(-35, 35), Size = seq(size * 0.75, size), Transparency = seq(0, 0.1, 1), Brightness = 4, ZOffset = 2,
	})
end

Demon.aura = Kit.aura("demon", function(character, root, limbs, keep)
	local head = limbs.head
	local size = math.max(head.Size.Y, 1) * 1.5
	local horns = keep(Kit.mesh("Horns", head.CFrame, 0.1, 1e6))
	local eyes = {}
	for i = 1, 2 do
		local eye = keep(Kit.spot(head.Position, Vector3.new(0.24, 0.1, 0.06), 1e6))
		eye.Transparency, eye.Material, eye.Color = 0, Enum.Material.Neon, rgb(255, 60, 90)
		Kit.streak(eye, 0.16, 0.28, rgb(255, 120, 150), MAIN)
		eyes[i] = eye
	end
	local back = Kit.carrier(keep, Vector3.new(1.8, 1.4, 0.5))
	Kit.emitter(back, Kit.with(Kit.BOOK, {
		Texture = ID.Smoke, Color = SOOT, LightEmission = 0, LightInfluence = 0.2, Rate = 9, Lifetime = range(0.8, 1.3), Speed = range(1.5, 3), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20),
		Rotation = range(0, 360), Size = seq(0.9, 2, 2.6), Transparency = seq(0.45, 0.7, 1), ZOffset = -1.5,
	}))
	Kit.emitter(back, { Texture = ID.Glow, Color = BLOOD, Rate = 8, Lifetime = range(0.6, 1.1), Speed = range(2, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Size = seq(0.34, 0), Brightness = 3, LightEmission = 1 })
	local pool = keep((Kit.floor(root.Position, ID.Pool, 1, 6.5, 0.6, 1e6, WHITE, { bright = 1.1, clear = 0.25 })))
	local arms = {}
	for i = 1, 2 do
		local arm = newArm(root.Position, { width = 0.36, scale = 1.7, life = 1e6 })
		keep(arm.holder) keep(arm.open) keep(arm.fist)
		arms[i] = arm
	end
	return function(_, t)
		local grow = smooth(0, 0.7, t)
		Kit.put(horns, head.CFrame * C(0, head.Size.Y * 0.22, 0), size * grow)
		for i, eye in eyes do eye.CFrame = head.CFrame * C((i * 2 - 3) * 0.24, head.Size.Y * 0.08, -math.min(head.Size.Z, 1.25) * 0.5 - 0.03) * A(0, 0, (i * 2 - 3) * 0.35) end
		local body = root.CFrame
		back.CFrame = body * C(0, 1, 0.7)
		pool.CFrame = C(root.Position - up(root.Size.Y / 2 + (if limbs.leftFoot.Name == "Left Leg" then 2 else character:GetAttribute("Hip") or 2)) + up(0.12)) * A(0, -t * 0.8, 0)
		for i, arm in arms do
			local s = i * 2 - 3
			local wave = math.sin(t * 2.1 + i * 1.9)
			local base = body * Vector3.new(s * 0.45, 0.35, 0.5)
			local tip = body * Vector3.new(s * (2.5 + 0.35 * wave), 2.5 + 0.5 * math.sin(t * 1.7 + i), 0.9 + 0.35 * math.cos(t * 1.4 + i))
			arm.set(base, body:VectorToWorldSpace(Vector3.new(s * 0.75, 0.2, 0.75).Unit), tip, body:VectorToWorldSpace(Vector3.new(s * -0.1, 0.95, -0.4 - 0.2 * wave).Unit), body.LookVector, false, grow)
		end
	end
end)

function Demon.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	Kit.floor(floor, ID.Pool, 1, 15, 0.45, 1.7, WHITE, { bright = 1.4, spin = -0.25, close = 0.5 })
	for i = 1, 7 do
		local angle = i / 7 * TAU
		local foot = CFrame.lookAlong(floor + around(angle, 5.6), around(angle, 1)) * A(-0.35, 0, 0)
		task.delay(0.25 + i * 0.03, Kit.grow, "Thorn", foot, rng:NextNumber(3.4, 5), 0.14, 0.6)
	end
	Kit.smoke(floor + up(1), 12, 5, 12, 1, SOOT)
	task.delay(0.25, function()
		Kit.sparks(floor + up(1), 26, 34, 0.8, 0.9, HOT)
		Kit.ring(floor + up(0.4), 2, 26, 0.45, PALE, MAIN)
		Kit.shake(floor, 1.4, 0.4)
	end)
	Kit.sound(root, "Whoosh", 1, 0.4)
end

function Demon.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1.08)
	Kit.sound(root, "Whoosh", if index == 4 then 0.9 else 0.55, if index == 4 then 0.6 else 0.8 + index * 0.08)
end
function Demon.strike(root: BasePart, index: number)
	local ahead = root.CFrame * CFrame.new(0, 0.6, -4.6)
	claw(ahead.Position, if index == 4 then 6.5 else 3.8, 0.3)
	Kit.sparks(ahead, if index == 4 then 22 else 9, 34, 0.7, 0.45, HOT)
	if index == 4 then -- three hands tear out of the floor
		local floor = Kit.ground(ahead.Position)
		Kit.crack(floor, 17, 1.4, MAIN)
		Kit.smoke(floor + up(1), 6, 4.5, 10, 0.8, SOOT)
		for i = -1, 1 do
			local foot = CFrame.lookAlong(floor, root.CFrame.LookVector * Kit.FLAT) * C(i * 3.4, 0.5, -math.abs(i) * -1.2 - 2) * A(-0.5, 0, -i * 0.25)
			Kit.grow("DemonHand", foot, 5 - math.abs(i), 0.12, 0.42)
		end
	end
end

-- Claws of the abyss: hands break out along the way and tear the floor open.
function Demon.cast.wave(c)
	Kit.path(c.from, c.p.length, 6, c.p.time, function(i, floor, cf) -- every hand is larger than the one before
		local side = if i % 2 == 0 then 1 else -1
		local size = 6.5 + i * 1.7
		local s = size / 7
		Kit.floor(floor, ID.Claw, 7, 11 + i * 2, 0.12, 1.5, MAIN, { bright = 3, turn = Kit.yaw(c.look) + side * 0.4, high = 0.15 })
		Kit.crack(floor, 10 + i * 1.6, 1.8, MAIN)
		local foot = cf * C(side * (3.2 + i * 0.55), 0, 0)
		local hand = Kit.mesh("DemonHand", foot * C(0, -7 * s, 0) * A(-0.3, 0, 0), size, 1.4)
		Kit.move(hand, 0.13, foot * C(0, s, -0.4) * A(-0.15, 0, side * 0.2), size, BACK)
		task.delay(0.26, Kit.move, hand, 0.14, foot * C(-side * 1.2 * s, 0.6 * s, -2.4 * s) * A(-1.25, side * 0.3, 0), size)
		task.delay(0.4, function() -- the blow
			local palm = floor + (foot.Position - floor) * 0.6
			Kit.ring(palm + up(0.5), 1, size * 1.5, 0.3, PALE, MAIN)
			Kit.sparks(palm + up(0.6), 8, 30, 0.8, 0.5, HOT, { SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top })
		end)
		task.delay(0.8, Kit.move, hand, 0.45, foot * C(-side * 1.2 * s, -5 * s, -1.4 * s) * A(-1.25, side * 0.3, 0), size)
		Kit.smoke(floor + up(1), 3, 5, 9, 0.8, SOOT)
		Kit.sparks(floor + up(0.6), 9, 32, 0.8, 0.6, HOT, { SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top })
		Kit.debris(floor, 3, 1, 26, 0.8, rgb(70, 40, 52))
		if i % 2 == 1 then Kit.light(floor + up(2), MAIN, 20, 5, 0.6) end
		Kit.shake(floor, 1, 0.2)
	end)
	Kit.sound(c.root, "Thunder", 0.7, 0.75)
end

-- Blood spikes: ring after ring, the largest one in the middle at the end.
function Demon.cast.rain(c)
	local at, R = c.at, c.p.radius
	Kit.floor(at, ID.Pool, 4, R * 2.35, 0.4, 2.5, WHITE, { bright = 1.4, spin = -0.12, close = 0.5 })
	Kit.field(at + up(0.4), Vector3.new(R * 1.5, 0.3, R * 1.5), 34, 1.5, { Color = BLOOD, Size = seq(0.7, 0) })
	Kit.light(at + up(3), MAIN, 34, 4, 2.4)
	for ring = 1, 4 do
		task.delay((ring - 1) * c.p.time / 4, function()
			local r, count = R * (0.16 + 0.22 * (ring - 1)), 2 + ring * 2
			for i = 1, count do
				local angle = (i + ring * 0.5 + rng:NextNumber(-0.2, 0.2)) / count * TAU
				local size = rng:NextNumber(4.4, 6.6) + (4 - ring) * 0.8
				local foot = CFrame.lookAlong(at + around(angle, r), around(angle, 1)) * A(-0.14 - ring * 0.12, 0, 0) * A(0, rng:NextNumber(0, 6), 0)
				Kit.grow("Thorn", foot, size, 0.11, 1.5 - ring * 0.14)
			end
			Kit.sparks(at + up(1), 14, 30, 0.8, 0.6, HOT, { box = Vector3.new(r * 2, 0.5, r * 2), SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top })
			Kit.smoke(at + up(0.6), 4, 4, 6, 0.8, SOOT, { box = Vector3.new(r * 2, 0.5, r * 2) })
			Kit.shake(at, 0.9, 0.2)
			Kit.sound(at, "HitSound", 0.5, 0.6)
		end)
	end
	task.delay(c.p.time, function()
		Kit.grow("Thorn", CFrame.lookAlong(at, c.look), Vector3.new(17, 15, 17), 0.13, 0.75)
		for i = 1, 5 do
			local angle = i / 5 * TAU
			Kit.grow("Thorn", CFrame.lookAlong(at + around(angle, 3), around(angle, 1)) * A(-0.45, 0, 0), 9, 0.13, 0.65)
		end
		Kit.ring(at + up(0.5), 3, R * 2.6, 0.45, PALE, MAIN)
		Kit.star(at + up(5), 13, 0.24, HOT)
		Kit.sparks(at + up(3), 34, 52, 1.1, 0.9, HOT)
		Kit.debris(at, 8, 1.3, 42, 1.1, rgb(60, 30, 44))
		Kit.crack(at, R * 2.2, 1.8, MAIN)
		Kit.shake(at, 2.4, 0.5)
		Kit.sound(at, "Thunder", 0.8, 0.7)
	end)
end

-- Hell chains: they fly out of three gates, a fist at the end of each, and tear everybody back.
function Demon.cast.skill(c)
	local p, list = c.p, c.data.list or {}
	local count, total = math.max(#list, 3), p.fly + p.time + 0.3
	local ahead = CFrame.lookAlong(c.from.Position, c.look)
	for i = 1, count do
		local target = Kit.rootOf(list[i])
		local side = i - (count + 1) / 2
		local place = C(side * 5.4, 6.2 - side * side * 1.4, 0.6) -- in an arc over the shoulders: right behind the hero the gates would hide the chains
		local gate, images = Kit.picture(ID.Pool, 1.5, total + 0.2)
		local rope = Kit.rope(5, c.from.Position, { texture = ID.Chain, width = 1.9, life = total + 0.1, repeats = 2, lit = 0.15, bright = 2.1 })
		local fist = Kit.mesh("DemonGrip", C(0, -500, 0), 4.4, total + 0.1)
		local miss = ahead * Vector3.new(side * 7, -0.5, -p.range * 0.82)
		Kit.during(total, function(t)
			local s = t * total
			local seat = CFrame.lookAlong(if c.root.Parent then c.root.Position else c.from.Position, c.look) * place
			local open = smooth(0, 0.1, s) * (1 - smooth(total - 0.2, total, s))
			gate.CFrame, gate.Size = seat * A(0, 0, -s * 5), Vector3.new(4.2 * open + 0.05, 4.2 * open + 0.05, 0.05)
			for _, image in images do image.ImageTransparency = 1 - open end
			local goal = if target and target.Parent then target.Position + up(0.3) else miss
			local k = 1 - (1 - math.min(s / p.fly, 1)) ^ 2
			local tip = seat.Position:Lerp(goal, k)
			if not target and s > p.fly then tip = goal:Lerp(seat.Position, smooth(p.fly, p.fly + p.time, s)) end
			local loose = (1 - smooth(p.fly * 0.7, p.fly + 0.06, s)) * 2.4
			local points = {}
			for j = 0, 5 do
				local q = j / 5
				points[j + 1] = seat.Position:Lerp(tip, q) + Vector3.new(0, math.sin(q * 9 - s * 34) * loose * q * (1 - q) * 3, 0) + seat.RightVector * math.cos(q * 8 - s * 30 + i) * loose * q * (1 - q) * 2.4
			end
			rope.set(points, 1 - smooth(total - 0.14, total, s))
			Kit.put(fist, Kit.upright(tip, tip - seat.Position, -Kit.UP), 4.4 * open)
		end, function() end)
		task.delay(p.fly, function() -- it bites
			local at = if target and target.Parent then target.Position else miss
			Kit.star(at, 6, 0.18, HOT)
			Kit.sparks(at, 14, 34, 0.8, 0.5, HOT)
			Kit.sound(at, "HitSound", 0.7, 0.75)
		end)
	end
	Kit.sound(c.root, "Whoosh", 1, 0.7)
	task.delay(p.fly + p.time, function()
		local at = (ahead * CFrame.new(0, 0, -6)).Position
		if #list > 0 then
			claw(at, 7, 0.32)
			Kit.ring(at - up(2.4), 2, 18, 0.35, PALE, MAIN)
			Kit.sparks(at, 24, 44, 1, 0.7, HOT)
			Kit.shake(at, 1.8, 0.35)
		end
	end)
end

-- Into the shadow, out of it behind somebody.
function Demon.cast.four(c)
	local from, to = c.from.Position, c.data.to :: CFrame
	local a, b = Kit.ground(from), Kit.ground(to.Position)
	FX.afterimage(c.character, DEEP)
	Kit.floor(a, ID.Pool, 1, 9, 0.12, 0.85, WHITE, { bright = 1.4, close = 0.4 })
	Kit.smoke(from, 9, 4.5, 11, 0.7, SOOT)
	Kit.sparks(from, 14, 30, 0.8, 0.5, HOT)
	local runner = Kit.spot(a, 0.2, 0.9) -- a long shadow with red edges runs over the floor
	Kit.streak(runner, 3.4, 0.4, rgb(110, 6, 50), rgb(20, 2, 12))
	Kit.streak(runner, 0.5, 0.45, PALE, MAIN)
	Kit.during(0.17, function(t) runner.CFrame = C(a:Lerp(b, t) + up(0.5)) end, function()
		Kit.floor(b, ID.Pool, 1, 11, 0.12, 1, WHITE, { bright = 1.4, close = 0.4 })
		Kit.smoke(b + up(1.5), 7, 4, 10, 0.7, SOOT)
		for i = 1, 4 do
			local angle = i / 4 * TAU + 0.4
			Kit.grow("DemonHand", CFrame.lookAlong(b + around(angle, 3.6), around(angle, 1)) * A(-0.4, 0, 0), 3, 0.1, 0.25)
		end
	end)
	if c.own then
		task.delay(0.12, function()
			if c.root.Parent and not c.root.Anchored then c.root.CFrame, c.root.AssemblyLinearVelocity = to, Vector3.zero end
		end)
	end
	task.delay(0.2, function()
		local hit = (to * CFrame.new(0, 0.4, -4)).Position
		claw(hit, 8, 0.34)
		Kit.sweep(CFrame.fromMatrix((to * CFrame.new(0, 0.6, -1)).Position, to.RightVector, to.LookVector, to.UpVector) * A(0, -0.5, 0), 12, -140, 10, 0.28, MAIN)
		Kit.sweep(CFrame.fromMatrix((to * CFrame.new(0, 0.6, -1)).Position, -to.RightVector, to.LookVector, -to.UpVector) * A(0, -0.5, 0), 12, -140, 10, 0.28, PALE)
		Kit.sparks(hit, 26, 46, 1, 0.6, HOT)
		Kit.star(hit, 8, 0.2, HOT)
		Kit.shake(hit, 1.5, 0.3)
		Kit.sound(c.root, "HitSound", 0.9, 0.6)
	end)
	Kit.sound(c.root, "Whoosh", 0.9, 1.3)
end

-- The eye opens above the hero, looks at the victims and burns them with its gaze.
function Demon.cast.five(c)
	local p = c.p
	local life = p.time + 0.9
	local eye, top, low = Kit.mesh("AbyssEye", C(0, -500, 0), 0.1, life), Kit.mesh("EyeLid", C(0, -500, 0), 0.1, life), Kit.mesh("EyeLid", C(0, -500, 0), 0.1, life)
	local other, up2, low2 = Kit.mesh("AbyssEye", C(0, -500, 0), 0.1, life), Kit.mesh("EyeLid", C(0, -500, 0), 0.1, life), Kit.mesh("EyeLid", C(0, -500, 0), 0.1, life) -- the same one looks back: the caster stands behind it
	local halo, images = Kit.picture(ID.Hole, 1.6, life)
	local dust = Kit.spot(c.from, 3, life)
	Kit.emitter(dust, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SOOT, LightEmission = 0, LightInfluence = 0.2, Rate = 12, Lifetime = range(0.6, 1), Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(2, 3.6), Transparency = seq(0.5, 0.75, 1), ZOffset = -2 }))
	c.eye = { gaze = c.look, goal = c.look, side = c.look * Kit.FLAT, at = c.from.Position + c.look * Kit.FLAT * 11 + up(7), kick = 0 } -- it hangs in front of him: above his head nobody would see it
	Kit.during(life, function(t, dt)
		local s, e = t * life, c.eye
		local size = 6 * smooth(0, 0.35, s) * (1 - smooth(p.time + 0.45, life, s))
		local open = smooth(0.18, 0.5, s) * (1 - smooth(p.time + 0.1, p.time + 0.4, s))
		if c.root.Parent then
			e.side = e.side:Lerp(c.root.CFrame.LookVector * Kit.FLAT, math.min(dt * 4, 1))
			e.at = c.root.Position + e.side * 12 + up(7.6 + 0.4 * math.sin(s * 2.6))
		end
		e.gaze = e.gaze:Lerp(e.goal, math.min(dt * 12, 1))
		e.kick = math.max(e.kick - dt * 5, 0)
		local cf = CFrame.lookAlong(e.at - e.gaze.Unit * e.kick * 0.9, e.gaze.Unit)
		local lift = math.rad(4 + 50 * open)
		for i, part in { eye, other } do
			local side = cf * A(0, (i - 1) * math.pi, 0) * C(0, 0, -size * 0.03)
			Kit.put(part, side, size)
			Kit.put(if i == 1 then top else up2, side * A(lift, 0, 0), size * 0.9)
			Kit.put(if i == 1 then low else low2, side * A(-lift, 0, 0) * A(0, 0, math.pi), size * 0.9)
		end
		dust.CFrame = cf
		local wide = size * 2.9
		halo.CFrame, halo.Size = cf * A(0, 0, -s * 1.7), Vector3.new(wide + 0.05, wide + 0.05, 0.05)
		for _, image in images do image.ImageTransparency = 1 - open * 0.95 end
	end, function() halo:Destroy() end)
	Kit.light(dust, MAIN, 24, 1.6, life)
	Kit.sound(c.root, "Thunder", 0.6, 0.55)
end
function Demon.cue.five(c, targets: { Model }, final: boolean)
	local e = c.eye
	if not e then return end
	for i, target in targets do
		local root = Kit.rootOf(target)
		if not root then continue end
		local way = root.Position - e.at
		if i == 1 and way.Magnitude > 0.1 then e.goal = way.Unit end
		e.kick = if final then 1 else 0.45
		local from = e.at + way.Unit * 3
		Kit.ray(from, root.Position, if final then 3.2 else 1.5, MAIN, if final then 0.42 else 0.24)
		Kit.star(from, if final then 7 else 4, 0.2, HOT)
		Kit.star(root.Position, if final then 9 else 4.5, 0.22, HOT)
		Kit.sparks(root.Position, if final then 26 else 8, 36, 0.8, 0.5, HOT)
		if final then
			Kit.crack(Kit.ground(root.Position), 13, 1.4, MAIN)
			Kit.smoke(root.Position, 5, 4, 9, 0.8, SOOT)
		end
	end
	if #targets > 0 then
		Kit.sound(targets[1]:FindFirstChild("HumanoidRootPart") or c.root, "HitSound", if final then 0.9 else 0.45, if final then 0.5 else 1.3)
		Kit.shake(e.at, if final then 1.6 else 0.4, 0.2)
	end
end

-- The gate of the abyss: the floor opens under the prey and all arms burst out at once on one side of the pool. They sweep across the sky towards it like grass in the wind,
-- take hold of it, lift it up, pull twice and drag it down. The pool closes, one huge hand crushes what it has got, and the abyss spits everybody out.
local function victims(c): { any } -- who is held: the root and the limbs an arm can close round
	local out = {}
	for _, target in c.data.list or {} do
		local root = Kit.rootOf(target)
		if root then table.insert(out, { target = target, root = root, limbs = Kit.limbs(target) }) end
	end
	return out
end
function Demon.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.demon
	local life = p.time + 1.4
	Blocks.dusk(at, S, p.time + 0.6)
	local prey, taken = victims(c), false
	for _, v in prey do taken = taken or v.target == Players.LocalPlayer.Character end -- whoever is dragged down sees it from outside as well: under the floor there is nothing but darkness
	local _, turn = Kit.film(if taken then Kit.with(c, { own = true, stay = true }) else c, {
		{ 0, 22, 32, 10, 5, 72 }, { 0.6, 48, 31, 4, 10, 72 }, { p.drag, 64, 25, 3.5, 10, 66 }, { p.under, 78, 29, 10, 5, 68 }, { p.time - 0.2, 92, 31, 5, 11, 70 }, { p.time + (if taken then 0.35 else 0.5), 108, 42, 11, 9, 72 },
	})
	local side = turn or 1
	local toEye = A(0, math.rad(57 * side), 0) * -c.look -- where the camera of the film stands meanwhile
	local reach = A(0, math.rad(147 * side), 0) * -c.look -- all arms go this way: across the picture, away from the hero

	Kit.crack(at, R * 2.9, 2.2, MAIN)
	Kit.crack(at, R * 2, 3, MAIN)
	local pool = Kit.floor(at, ID.Pool, 3, R * 2.35, 0.4, life, WHITE, { bright = 1.25, spin = -0.1, close = 0.8, style = BACK, high = 0.2 })
	Kit.floor(at, ID.Swirl, 3, R * 1.7, 0.5, life - 0.4, DEEP, { bright = 1.6, spin = -0.45, close = 0.6, high = 0.24, clear = 0.35 })
	Kit.ring(at + up(0.5), 4, R * 2.8, 0.5, PALE, MAIN)
	Kit.debris(at, 14, 1.6, 48, 1.3, rgb(70, 34, 50), { spread = 1 })
	Kit.field(at + up(0.5), Vector3.new(R * 1.6, 0.4, R * 1.6), 60, p.time, { Color = HOT, Size = seq(1, 0), Speed = range(8, 24) })
	local fog = Kit.field(at + up(0.4), Vector3.new(R * 1.7, 0.4, R * 1.7), 14, p.time, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SOOT, LightEmission = 0, LightInfluence = 0.2, Size = seq(3, 5), Transparency = seq(1, 0.6, 1), Lifetime = range(1, 1.8), Speed = range(1, 3), Rotation = range(0, 360) }))
	fog.ZOffset = -1
	for i = 0, 2 do -- the breath of the abyss: dark red below, violet above, behind the arms
		task.delay(0.1 + i * 0.7, Kit.mist, at - reach * R * 0.35 - toEye * R * 0.5 + up(5 + i * 2), 6, 22, 5, 2.4, colors(rgb(255, 40, 90), rgb(150, 30, 150), rgb(60, 16, 90)), { box = Vector3.new(R * 1.3, 8, R * 1.3), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 35), ZOffset = -8, Transparency = seq(1, 0.8, 0.86, 1), Brightness = 1.4 })
	end
	Kit.light(at + up(7), rgb(255, 50, 120), 54, 4.5, p.under)
	Kit.shake(at, 2.6, 0.7)
	Kit.sound(at, "Thunder", 1, 0.5)

	-- Who gets how many arms. The rest is a wood of arms in rows: short and low in front, long and high behind.
	local rim = Kit.rim(life, rgb(255, 84, 136), rgb(255, 170, 205), 0.66)
	local jobs = {}
	local each = if #prey > 3 then 2 elseif #prey > 1 then 3 else 5
	for i, v in prey do
		for j, limb in { "left", "right", "waist", "leftFoot", "head" } do
			if j <= each and #jobs < 14 then table.insert(jobs, { root = v.root, limb = v.limbs[limb] or v.root, spread = (j - (each + 1) / 2) * 0.62 + i * 0.1, scale = if j == 3 then 3.4 else 2.7 }) end
		end
		if FX.quality >= 0.6 then -- it must be seen among all those hands
			local edge = Instance.new("Highlight")
			edge.Adornee, edge.DepthMode, edge.FillColor, edge.FillTransparency, edge.OutlineColor, edge.OutlineTransparency = v.target, Enum.HighlightDepthMode.Occluded, PALE, 0.72, WHITE, 0.15
			edge.Parent = workspace
			Later:AddItem(edge, p.under)
		end
	end
	local free = math.max(math.floor(17 * math.clamp(FX.quality, 0.4, 1.2) + 0.5), 7)
	for i = 1, free do
		local k = (i - 0.5) / free
		local lane, steep, long = ((i * 0.618) % 1) * 2 - 1, math.rad(rng:NextNumber(38, 54)), 11 + 17 * k + rng:NextNumber(-1.5, 1.5)
		local foot = -reach * R * (0.98 - 0.72 * ((i * 0.381) % 1)) + toEye * R * 0.66 * lane
		table.insert(jobs, {
			foot = foot, scale = 2.4 + 1.8 * k,
			goal = foot + (reach * math.cos(steep) + up(math.sin(steep))) * long, -- side by side like grass in the wind
		})
	end
	table.insert(jobs, { foot = -reach * R * 0.95 + toEye * R * 0.7, goal = reach * R * 0.5 + toEye * R * 0.42 + up(10), scale = 6.8, great = true }) -- the great one in front, low over the pool, its hand turned up
	local center = up(9)
	for i, job in jobs do
		local arm = newArm(at, { width = job.scale * 0.19, scale = job.scale, life = life, rim = rim })
		local late = if job.root then 0.12 + (i % 5) * 0.04 elseif job.great then 0.3 else 0.04 + (i % 7) * 0.035
		local spin = rng:NextNumber(0, 6)
		local out = if job.root then A(0, job.spread, 0) * -reach else Vector3.zero
		local start = at + (if job.root then (job.root.Position - at) * Kit.FLAT + out * R * 0.5 else job.foot) - up(2)
		if job.goal then -- not through the prey
			local gap = job.goal - center
			if gap.Magnitude < 5.5 then job.goal = center + (gap - reach * 6).Unit * 5.5 end
		end
		Kit.during(life, function(t)
			local s = t * life
			if s > p.under + 0.35 then
				arm.gone()
				return
			end
			local rise = math.clamp((s - late) / 0.42, 0, 1)
			rise = 1 + 2.2 * (rise - 1) ^ 3 + 1.2 * (rise - 1) ^ 2 -- shoots a little too far
			local bend = smooth(late + 0.1, late + 0.6, s)
			local pull = smooth(p.drag + (i % 4) * 0.06, p.under, s) ^ 2
			local jerk = 1.2 * math.sin(math.pi * math.clamp((s - p.drag) / 0.4, 0, 1)) -- the first pull
			local sway = Vector3.new(math.sin(s * 2.3 + spin), 0.7 * math.sin(s * 3.1 + spin), math.cos(s * 1.9 + spin)) * (if job.great then 0.6 else 1.1)
			local below = at + (start - at) * 0.35 - up(5)
			if job.root then
				local limb = if job.limb.Parent then job.limb.Position else start
				local way = (-out * 0.85 - up(0.3)).Unit
				local grab = smooth(p.grab - 0.22, p.grab, s)
				local wait = limb + out * 6 + up(3) + sway
				local hold = limb - way * 0.3 * job.scale
				local tip = start:Lerp(wait:Lerp(hold, grab), rise)
				arm.set(start, (Kit.UP + out * 0.35).Unit, tip, Kit.UP:Lerp(way, bend).Unit, (-Kit.UP - out * 0.4).Unit, s > p.grab - 0.03, 1)
			else
				local tip = start:Lerp(at + job.goal + sway, rise) + up(5 * math.sin(math.pi * math.clamp(rise, 0, 1)) * (1 - bend)) - up(jerk)
				if job.great then
					tip = tip:Lerp(at + center + up(3), 0.35 * pull)
				else
					tip = tip:Lerp(at + center - reach * 2, 0.16 * smooth(p.grab, p.grab + 0.5, s))
				end
				tip = tip:Lerp(below, pull)
				local root = if job.great then (reach * 0.85 + up(0.55)).Unit else Kit.UP:Lerp(reach, 0.3 * bend).Unit
				local way = if job.great then (Kit.UP * 0.9 + reach * 0.3).Unit else Kit.UP:Lerp(reach + up(0.25), 0.85 * bend).Unit
				local look = at + center - tip
				arm.set(start, root, tip, way:Lerp(-Kit.UP, pull).Unit, if look.Magnitude > 1 then look.Unit else reach, pull > 0.03 or math.sin(s * 4.4 + spin) > 0.8, 1)
			end
		end, arm.gone)
	end
	if FX.quality >= 0.6 then -- and the small ones that never get out: they claw at the edge
		for i = 1, 9 do
			local angle, size = i * 2.4, rng:NextNumber(1.7, 2.6)
			local foot = CFrame.lookAlong(at + around(angle, R * rng:NextNumber(0.72, 1)), around(angle, 1)) * A(-0.35, 0, 0)
			local hand, fist = rim(Kit.mesh("DemonHand", C(0, -500, 0), size, p.under + 0.6)), rim(Kit.mesh("DemonGrip", C(0, -500, 0), size, p.under + 0.6))
			local spin = rng:NextNumber(0, 6)
			Kit.during(p.under + 0.5, function(t)
				local s = t * (p.under + 0.5)
				local high = size * (0.35 * smooth(0.2 + (i % 4) * 0.1, 0.6 + (i % 4) * 0.1, s) + 0.12 * math.sin(s * 5 + spin) - 1.3 * smooth(p.drag + 0.4, p.under + 0.4, s) - 0.5)
				local closed = math.sin(s * 6 + spin) > 0.3
				Kit.put(if closed then fist else hand, foot * C(0, high, 0) * A(-0.3 * math.sin(s * 3 + spin), 0.4 * math.sin(s * 2 + spin), 0), size)
				Kit.hide(if closed then hand else fist)
			end, function() end)
		end
	end

	task.delay(p.grab, function() -- got them
		for _, v in prey do
			Kit.star(v.root.Position, 9, 0.22, HOT)
			Kit.sparks(v.root.Position, 20, 40, 1, 0.6, HOT)
			Kit.ring(v.root.Position, 2, 13, 0.3, PALE, MAIN)
		end
		Kit.shake(at, 1.8, 0.35)
		Kit.sound(at, "HitSound", 1, 0.45)
	end)
	for i = 0, 2 do task.delay(p.drag + i * 0.36, function() -- with every pull the floor trembles
		Kit.ring(at + up(0.5), R * 2.4, R * (1.1 - i * 0.3), 0.35, MAIN, PALE)
		Kit.shake(at, 1.1 + i * 0.4, 0.25)
		Kit.sound(at, "HitSound", 0.6 + i * 0.15, 0.4)
	end) end
	for i = 1, 5 do task.delay(p.under - 0.35 + i * 0.12, function() -- the pool closes above them
		local spot = at + around(rng:NextNumber(0, 6), rng:NextNumber(0, R * 0.45), 2.2)
		Kit.flip(spot, ID.Splash, 7, 0.6, BLOOD, { Rotation = range(0), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, LightEmission = 0.2, Brightness = 1.4 })
	end) end
	task.delay(p.under - 0.12, function() -- it gets quiet; out of the middle comes one huge hand, opens, and crushes everything
		local rest = p.time - p.under + 0.12
		Kit.tween(pool, rest, { Size = Vector3.new(R * 1.5, 0.05, R * 1.5) })
		local size = 19
		local hand, fist = Kit.mesh("DemonHand", C(at - up(size)), size, rest + 0.1), Kit.mesh("DemonGrip", C(0, -500, 0), size, rest + 0.1)
		rim(hand)
		rim(fist)
		local stand = Kit.upright(at + up(4), Kit.UP, toEye) -- the palm is turned to the camera
		local crush = rest - 0.42
		Kit.during(rest + 0.08, function(t)
			local s = t * (rest + 0.08)
			local high = smooth(0, 0.42, s)
			local shiver = around(s * 60, 0.12 * smooth(crush, rest, s))
			local cf = C(up(-size * 1.4 * (1 - high)) + shiver) * stand * A(0, 0, 0.06 * math.sin(s * 7))
			Kit.put(if s < crush then hand else fist, cf, size)
			Kit.hide(if s < crush then fist else hand)
		end, function() end)
		for i = 0, 2 do task.delay(i * 0.3, function()
			Kit.ring(at + up(0.6), R * (2 - i * 0.35), 3, 0.35, DEEP, PALE)
			Kit.sound(at, "HitSound", 0.5 + i * 0.12, 0.35)
		end) end
		task.delay(crush, function()
			Kit.star(at + up(13), 20, 0.4, HOT)
			Kit.ring(at + up(12), 24, 4, 0.35, PALE, MAIN)
			Kit.light(at + up(12), MAIN, 44, 6, 0.4)
			Kit.shake(at, 1.6, 0.4)
			Kit.sound(at, "HitSound", 1, 0.3)
		end)
	end)
	task.delay(p.time, function() -- and the abyss spits them out
		Blocks.pillar(at, S, 90, 15, 1)
		Blocks.booms(at + up(4), S, 9, 12, 34, 0.35, 0.9)
		Blocks.embers(at + up(2), S, 60, 74, 1.5)
		Kit.star(at + up(6), 34, 0.3, HOT)
		Kit.ring(at + up(0.8), 4, R * 3.6, 0.6, PALE, MAIN)
		Kit.ring(at + up(3), 4, R * 2.8, 0.75, MAIN, DEEP)
		for i = 1, 16 do
			local angle = i / 16 * TAU
			local far = if i % 2 == 0 then R * 0.78 else R * 0.5
			Kit.grow("Thorn", CFrame.lookAlong(at + around(angle, far), around(angle, 1)) * A(-0.55, 0, 0), if i % 2 == 0 then 10 else 14, 0.14, 0.55)
		end
		Kit.debris(at + up(1), 18, 1.8, 64, 1.5, rgb(64, 26, 42), { spread = 0.9 })
		Kit.smoke(at + up(3), 12, 10, 30, 1.6, SOOT)
		Blocks.lamp(at + up(6), MAIN, 9, 0.9)
		Kit.shake(at, 4, 0.9)
		Kit.sound(at, "Thunder", 1, 0.65)
	end)
end


return Demon
