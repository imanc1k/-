-- The demon: horns, smoke, two shadow arms on the back; claws, blood spikes, hell chains, an eye, and arms that drag people under the floor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU, BACK = CFrame.new, CFrame.Angles, 2 * math.pi, Enum.EasingStyle.Back
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(255, 170, 190), rgb(255, 40, 90), rgb(150, 0, 45)
local HOT, BLOOD, SOOT = colors(PALE, MAIN, DEEP), colors(MAIN, DEEP), colors(rgb(96, 12, 58), rgb(20, 4, 16))
local FEET = up(2.9)

local Demon = { cast = {}, cue = {} }

-- An arm of darkness: a rope with a hand that is open or closed. o: width, scale, life
local function newArm(at: Vector3, o: { [string]: any })
	local arm = {
		rope = Kit.rope(5, at, { texture = ID.Arm, width = function(k) return o.width * (1.3 - 0.62 * k) end, life = o.life, lit = 0.15, bright = 1.35, repeats = o.repeats }),
		open = Kit.mesh("DemonHand", C(0, -500, 0), o.scale, o.life), fist = Kit.mesh("DemonGrip", C(0, -500, 0), o.scale, o.life),
	}
	-- out of `base` along `out`, to `tip`, arriving along `way`; the palm looks along `look`
	function arm.set(base: Vector3, out: Vector3, tip: Vector3, way: Vector3, look: Vector3, closed: boolean, grow: number?)
		local g = grow or 1
		local far = (tip - base).Magnitude
		local b, c = base + out * far * 0.55, tip - way * far * 0.4
		local points = {}
		for i = 0, 5 do
			local k = i / 5
			local j = 1 - k
			points[i + 1] = base * (j * j * j) + b * (3 * j * j * k) + c * (3 * j * k * k) + tip * (k * k * k)
		end
		arm.rope.set(points, g)
		local cf = Kit.upright(tip, way, look)
		Kit.put(if closed then arm.fist else arm.open, cf, o.scale * g)
		Kit.hide(if closed then arm.open else arm.fist)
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
		local arm = newArm(root.Position, { width = 0.62, scale = 1.7, life = 1e6 })
		keep(arm.rope.holder) keep(arm.open) keep(arm.fist)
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

-- The gate of the abyss: the floor opens, all arms come out at once, take hold of everybody and drag them down.
function Demon.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.demon
	local life = p.time + 1.4
	Blocks.dusk(at, S, p.time + 0.6)
	Kit.film(c, { { 0, 22, 32, 10, 5, 72 }, { 1.7, 46, 29, 6, 6, 70 }, { 3, 74, 27, 11, 2, 64 }, { 4.9, 112, 36, 14, 4, 70 } })
	Kit.crack(at, R * 2.9, 2.2, MAIN)
	Kit.crack(at, R * 2, 3, MAIN)
	local pool = Kit.floor(at, ID.Pool, 3, R * 2.35, 0.55, life, WHITE, { bright = 1.5, spin = -0.1, close = 0.8, style = BACK, high = 0.2 })
	Kit.floor(at, ID.Swirl, 3, R * 1.7, 0.6, life - 0.4, DEEP, { bright = 1.6, spin = -0.45, close = 0.6, high = 0.24, clear = 0.35 })
	Kit.ring(at + up(0.5), 4, R * 2.8, 0.5, PALE, MAIN)
	Kit.debris(at, 14, 1.6, 48, 1.3, rgb(70, 34, 50), { spread = 1 })
	Kit.smoke(at + up(1), 14, 8, 22, 1.4, SOOT, { box = Vector3.new(R, 1, R) })
	Kit.field(at + up(0.5), Vector3.new(R * 1.6, 0.4, R * 1.6), 60, p.time, { Color = HOT, Size = seq(1, 0), Speed = range(8, 24) })
	local fog = Kit.field(at + up(0.4), Vector3.new(R * 1.7, 0.4, R * 1.7), 16, p.time, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SOOT, LightEmission = 0, LightInfluence = 0.2, Size = seq(4, 7), Transparency = seq(1, 0.55, 1), Lifetime = range(1, 1.8), Speed = range(2, 5), Rotation = range(0, 360) }))
	fog.ZOffset = -1
	Kit.light(at + up(6), MAIN, 58, 5, p.time)
	Kit.shake(at, 2.6, 0.7)
	Kit.sound(at, "Thunder", 1, 0.5)

	-- who gets how many arms: three for each victim; round them a whole wood of arms shoots up at once, leans over and dives with the prey
	local jobs, list = {}, c.data.list or {}
	local prey, count = Vector3.zero, 0
	for i, target in list do
		local root = Kit.rootOf(target)
		if not root then continue end
		prey, count = prey + root.Position, count + 1
		if #jobs < 12 then
			for j = 1, (if #list > 3 then 2 else 3) do table.insert(jobs, { root = root, turn = j * 2.1 + i, high = 1.1 - j * 0.75 }) end
		end
	end
	prey = if count > 0 then prey / count else at + up(3)
	local free = math.max(math.floor((21 - #jobs) * math.clamp(FX.quality, 0.4, 1.15) + 0.5), 6)
	local reach = (A(0, 0.9, 0) * c.look).Unit -- all of them lean the same way
	for i = 1, free do
		table.insert(jobs, { turn = i * 2.4, far = R * (0.2 + 0.72 * math.sqrt((i - 0.5) / free)), tall = rng:NextNumber(8, 21), lean = rng:NextNumber(7, 17) })
	end
	for i, job in jobs do
		local arm = newArm(at, { width = if job.root then 1.5 else 0.85 + job.tall * 0.045, scale = if job.root then 3.6 else 2.4 + job.tall * 0.15, life = life })
		local late = if job.root then 0.12 + (i % 4) * 0.05 else 0.05 + (i % 5) * 0.045
		local out = around(job.turn, 1)
		local start = at + (if job.root then (job.root.Position - at) * Kit.FLAT * 0.55 + out * 1.6 else out * job.far) - up(3)
		local spin = rng:NextNumber(0, 6)
		Kit.during(life, function(t)
			local s = t * life
			local rise = smooth(late, 0.5 + late, s)
			if s > p.under + 0.4 then
				arm.rope.set({ start, start, start, start, start, start }, 0)
				Kit.hide(arm.fist)
				Kit.hide(arm.open)
			elseif job.root then
				local body = if job.root.Parent then job.root.Position else start
				local wait = start + up(12) + out * 3 + Vector3.new(math.sin(s * 5 + spin), 0, math.cos(s * 4 + spin)) * 1.4
				local grab = smooth(p.grab - 0.24, p.grab, s)
				local hold = body + out * 1.1 + up(job.high)
				local tip = (start:Lerp(wait, rise)):Lerp(hold, grab)
				local way = Kit.UP:Lerp((hold - wait).Unit, grab * 0.8)
				arm.set(start, Kit.UP, tip, way.Unit, -out, s > p.grab - 0.02, 1)
			else
				local sway = Vector3.new(math.sin(s * 2.3 + spin), 0.6 * math.sin(s * 3.1 + spin), math.cos(s * 1.9 + spin)) * 1.7
				local bend = smooth(late + 0.2, 1, s) -- first straight up, then over
				local tip = start + up((3 + job.tall) * rise * (1 - 0.18 * bend)) + reach * job.lean * bend + sway * rise
				tip = tip:Lerp(prey + up(5) + out * 4, 0.28 * smooth(p.grab - 0.1, p.grab + 0.5, s))
				local pull = smooth(p.drag - 0.15 + (i % 4) * 0.09, p.under + 0.1, s)
				tip = tip:Lerp(start:Lerp(at, 0.5) + out * 2 - up(3), pull * pull)
				local way = (Kit.UP * (1 - 0.65 * bend) + reach * 0.9 * bend):Lerp(-Kit.UP, pull)
				arm.set(start, (Kit.UP - reach * 0.25 * bend).Unit, tip, if way.Magnitude > 0.05 then way.Unit else out, (reach:Lerp(-Kit.UP, bend)).Unit, pull > 0.05 or math.sin(s * 5 + spin) > 0.75, 1)
			end
		end, function() end)
	end
	task.delay(p.grab, function() -- got them
		for _, target in list do
			local root = Kit.rootOf(target)
			if root then
				Kit.star(root.Position, 9, 0.22, HOT)
				Kit.sparks(root.Position, 20, 40, 1, 0.6, HOT)
				Kit.smoke(root.Position, 4, 4, 8, 0.7, SOOT)
			end
		end
		Kit.shake(at, 1.8, 0.35)
		Kit.sound(at, "HitSound", 1, 0.45)
	end)
	for i = 0, 2 do task.delay(p.drag + i * 0.32, function() -- with every pull the floor trembles
		Kit.ring(at + up(0.5), R * 2.4, R * (1.1 - i * 0.3), 0.35, MAIN, PALE)
		Kit.shake(at, 1.1, 0.25)
		Kit.sound(at, "HitSound", 0.6, 0.4)
	end) end
	for i = 1, 5 do task.delay(p.drag + i * 0.24, function() -- the pool closes above them
		local spot = at + around(rng:NextNumber(0, 6), rng:NextNumber(0, R * 0.6), 2.2)
		Kit.flip(spot, ID.Splash, 7, 0.6, BLOOD, { Rotation = range(0), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, LightEmission = 0.2, Brightness = 1.4 })
	end) end
	task.delay(p.under, function() -- it gets quiet, everything is drawn into the middle
		Kit.tween(pool, p.time - p.under, { Size = Vector3.new(R * 1.3, 0.05, R * 1.3) })
		for i = 0, 3 do
			task.delay(i * 0.4, function()
				Kit.ring(at + up(0.6), R * (2.2 - i * 0.3), 2, 0.4, DEEP, PALE)
				Kit.glow(at + up(1.5), 6 + i * 3, 2, 0.35, HOT)
				Kit.sound(at, "HitSound", 0.5 + i * 0.12, 0.35)
			end)
		end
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
