-- The cloak of the storm: what the wind hero wears. A mantle of feathers, a long torn cloak of six pieces that swing like the links of a chain, a scarf, leaves and dust under his feet.
-- The cloak can leave his shoulders (the hawk of GaleFX) or open into wings. Shapes: src/wind_meshes.py. Client-side only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, JADE, STORM = Color3.new(1, 1, 1), rgb(232, 246, 240), rgb(128, 196, 182), rgb(28, 92, 98)
local LONG = { 0.72, 0.74, 0.76, 0.8, 0.84, 1.5 } -- the pieces from the shoulders to the hem, as in wind_meshes.py
local FLAT = Kit.FLAT
local Cloak = {}
type Worn = { root: BasePart, away: number, back: number, wings: any?, grown: number, wide: number }
local worn: { [Model]: Worn } = {}

-- A pair of great wings out of two pieces each; `set` lays them at a frame that looks ahead. flap: up (+) or down (-), sweep: laid back (0 .. 1.3), in radians.
function Cloak.pinions(life: number, thick: number?): any
	local parts = {}
	for _, side in { 1, -1 } do
		local tail = if side == 1 then "L" else "" -- the importer turns the shapes half round
		local tip = Kit.spot(C(0, -500, 0), 0.2, life + 0.6)
		local trail = Kit.streak(tip, 0.34 * (thick or 1), if thick then 0.5 else 0.32, WHITE, JADE)
		trail.Enabled = false
		table.insert(parts, { side = side, arm = Kit.mesh("HawkWing" .. tail, C(0, -500, 0), 0.05, life), hand = Kit.mesh("HawkTip" .. tail, C(0, -500, 0), 0.05, life), tip = tip, trail = trail })
	end
	local wings = { parts = parts }
	function wings.set(cf: CFrame, k: number, flap: number, sweep: number, late: number) -- late: how far the hands follow behind the beat
		for _, w in parts do
			local s = w.side
			local arm = cf * C(s * 0.2 * k, 0, 0) * A(0, -s * sweep * 0.75, 0) * A(0, 0, s * flap)
			local wrist = arm * C(s * 1.3 * k, 0.02 * k, -0.2 * k)
			local hand = wrist * A(0, -s * sweep * 0.5, 0) * A(0, 0, s * late)
			Kit.put(w.arm, arm, k)
			Kit.put(w.hand, hand, k)
			w.tip.CFrame = hand * C(s * 2 * k, 0.05 * k, 0)
			w.trail.Enabled = k > 0.6
		end
	end
	function wings.hide()
		for _, w in parts do
			Kit.hide(w.arm)
			Kit.hide(w.hand)
			w.trail.Enabled = false
		end
	end
	function wings.destroy()
		for _, w in parts do
			w.arm:Destroy()
			w.hand:Destroy()
			w.trail.Enabled = false
		end
	end
	return wings
end
function Cloak.leaves(at: any, count: number, speed: number, size: number, box: any?, more: any?)
	Kit.burst(Kit.spot(at, box or 1, 2), math.ceil(count * FX.quality), Kit.with({
		Texture = ID.Leaf, Color = colors(WHITE), LightEmission = 0, LightInfluence = 0.25, Lifetime = range(0.8, 1.6), Speed = range(speed * 0.35, speed), SpreadAngle = Vector2.new(180, 180), Drag = 2.4,
		Acceleration = V(0, -6, 0), Rotation = range(0, 360), RotSpeed = range(-260, 260), Size = seq(size, size * 0.8), Transparency = seq(0, 0, 1), Brightness = 1.3, Squash = seq(0, 0.6, -0.4, 0.3),
	}, more))
end
function Cloak.feathers(at: any, count: number, speed: number, size: number)
	Kit.burst(Kit.spot(at, 1.5, 1.6), math.ceil(count * FX.quality), {
		Texture = ID.Feather, Color = colors(PALE, JADE, STORM), LightEmission = 0.1, LightInfluence = 0.2, Lifetime = range(0.6, 1.2), Speed = range(speed * 0.4, speed), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Acceleration = V(0, -5, 0), Rotation = range(0, 360), RotSpeed = range(-160, 160), Size = seq(size, size * 0.6), Transparency = seq(0, 0.1, 1), Brightness = 1.3,
	})
end

-- The cloak is gone for `time` seconds and then grows out of the mantle again.
function Cloak.take(character: Model, time: number)
	local w = worn[character]
	if w then w.away, w.back = os.clock(), os.clock() + time end
end
function Cloak.home(character: Model) -- earlier than thought
	local w = worn[character]
	if w then w.back = math.min(w.back, os.clock()) end
end
function Cloak.spread(character: Model, wide: number) -- 1: as always; more in the great moments
	local w = worn[character]
	if w then w.wide = wide end
end
-- One beat of a wing as a bird does it. q: 0 .. 1. Down fast, spread wide, the hand bent up by the air it presses; up slower, half folded, the hand hanging.
-- Gives back: height of the arm, how far it is folded, the hand against the arm, and how hard it presses just now.
local DOWN = 0.4
function Cloak.beat(q: number): (number, number, number, number)
	if q < DOWN then
		local k = q / DOWN
		local push = math.sin(math.pi * k ^ 0.8)
		return 0.86 - 1.34 * smooth(0, 1, k), -0.14 * push, 0.5 * push, push
	end
	local k = (q - DOWN) / (1 - DOWN)
	local lift = math.sin(math.pi * k)
	return -0.48 + 1.34 * smooth(0, 1, k), 0.62 * lift, -0.62 * lift, 0
end
-- It opens into wings until the function it returns is called. That one takes: folded (0 .. 1).
function Cloak.wings(character: Model, life: number, pressed: ((number) -> ())?): ((number) -> (), () -> ())
	Cloak.take(character, life)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local chest = Kit.limbs(character).chest
	local wings = Cloak.pinions(life + 0.5, 1.5)
	local begun, long, hard = 0, 0.56, 1 -- the beat that is going on
	local fold, over, turned = 0, false, 0
	local gone = 0
	Cloak.feathers(root.Position + up(1), 12, 16, 0.9)
	Kit.during(life + 0.4, function(t, dt)
		if not chest.Parent then return end
		local s = t * (life + 0.4)
		if over then gone += dt end
		local open = smooth(0, 0.28, s) * (1 - smooth(0, 0.22, gone))
		if open < 0.02 then
			wings.hide()
			return
		end
		turned += ((if over then 1 else fold) - turned) * (1 - math.exp(-14 * dt))
		if s >= begun + long + (if s < 1.5 then 0 else 0.55) then -- some strong beats, then he sails and beats now and then
			begun, long, hard = s, if s < 1.5 then 0.56 else 0.74, if s < 1.5 then 1 else 0.72
			if pressed and not over then pressed(hard) end
		end
		local q = math.min((s - begun) / long, 1)
		local arm, folded, hand = Cloak.beat(q)
		local on = hard * (if s < 1.5 then 1 else smooth(0, 0.16, q) * (1 - smooth(0.78, 1, q))) * (1 - turned)
		local sail = 0.2 + 0.03 * math.sin(s * 3.1) -- held still the wings stand a little up and tremble
		wings.set(chest.CFrame * C(0, 0.35, 0.75) * A(-0.12, 0, 0), 2.5 * (0.15 + 0.85 * open), (sail + (arm - sail) * on) * (1 - turned) + 0.1 * turned, 0.12 + folded * on + 1.1 * turned + 0.8 * (1 - open), 0.06 * (1 - turned) + (hand - 0.06) * on + 0.03 * math.sin(s * 17) * (1 - turned))
	end, function() wings.destroy() end)
	return function(k) fold = k end, function()
		if over then return end
		over = true
		Cloak.home(character)
		if root.Parent then Cloak.feathers(root.Position + up(1), 8, 12, 0.8) end
	end
end

Cloak.aura = Kit.aura("wind", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any, instant: boolean)
	local strong = FX.quality >= 0.6
	local chest = limbs.chest :: BasePart
	local top = if chest.Name == "Torso" then 1 else 0.8
	local w: Worn = { root = root, away = -10, back = -10, grown = 0, wide = 1 }
	worn[character] = w
	local mantle = keep(Kit.mesh("WindMantle", chest.CFrame, 0.05, 1e6))
	local pieces: { MeshPart }, ways: { Vector3 }, looks: { Vector3 } = {}, {}, {}
	for i = 1, #LONG do
		pieces[i] = keep(Kit.mesh("StormCloak" .. i, chest.CFrame, 0.05, 1e6))
		ways[i], looks[i] = V(0, -1, 0), root.CFrame.LookVector
	end
	local scarf = {}
	for i = 1, 2 do
		local rope = Kit.rope(5, root.Position, { texture = ID.Scarf, width = function(k) return 0.36 + 0.5 * k * (1.1 - k) end, life = 1e6, glow = 0, lit = 0.35, bright = 1.05, lean = true })
		keep(rope.holder)
		scarf[i] = { rope = rope, points = nil }
	end
	local feet = Kit.carrier(keep, V(4.4, 0.2, 4.4))
	Kit.emitter(feet, { Texture = ID.Leaf, Color = colors(WHITE), LightInfluence = 0.25, LightEmission = 0, Rate = if strong then 5 else 2, Lifetime = range(1.1, 1.9), Speed = range(1.2, 3), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50),
		Acceleration = V(0, 1.2, 0), Drag = 0.6, Rotation = range(0, 360), RotSpeed = range(-200, 200), Size = seq(0, 0.5, 0.45, 0), Squash = seq(0, 0.7, -0.4, 0.4), Brightness = 1.3 })
	Kit.emitter(feet, { Texture = ID.Dust, Color = colors(rgb(196, 214, 206)), LightInfluence = 0.3, LightEmission = 0.05, Rate = if strong then 7 else 3, Lifetime = range(0.7, 1.2), Speed = range(1, 2.4), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(0, 180),
		Rotation = range(0, 360), RotSpeed = range(-60, 60), Size = seq(1.2, 3, 3.6), Transparency = seq(1, 0.82, 1) })
	local airs = {} -- two thin lines of air that run past him now and then
	for i = 1, if strong then 2 else 1 do
		local part = keep(Kit.spot(root.Position, 0.2, 1e6))
		Kit.streak(part, 0.09, 0.45, WHITE, JADE)
		airs[i] = part
	end
	local was, speed, time = root.Position, V(0, 0, 0), 0
	return function(dt, t)
		if not chest.Parent then return end
		time += dt
		local pos = root.Position
		local move = (pos - was) / math.max(dt, 1e-3)
		was = pos
		if move.Magnitude < 260 then speed = speed:Lerp(move, 1 - math.exp(-9 * dt)) end
		local grow = if instant then 1 else smooth(0.1, 0.7, t)
		local body = chest.CFrame
		local floor = pos.Y - 3.3
		Kit.put(mantle, body * C(0, top - 0.02, 0.02), 1.02 * math.max(grow, 0.05))
		-- the cloak
		local now = os.clock()
		local want = if now < w.back then 0 else 1
		w.grown += (want - w.grown) * (1 - math.exp(-(if want == 1 then 9 else 30) * dt))
		local size = w.grown * grow
		local look, back = body.LookVector, -body.LookVector
		local at = body * V(0, top - 0.24, 0.5)
		local drag = -speed * 0.05
		if drag.Magnitude > 2.4 then drag = drag.Unit * 2.4 end
		local wide = 1 + (w.wide - 1) * 0.6
		for i, part in pieces do
			local late = i / #pieces
			local gust = math.sin(time * 3.1 - i * 0.85) * 0.16 + math.sin(time * 5.3 - i * 1.3) * 0.07 * (1 + speed.Magnitude * 0.03)
			local goal = V(0, -1, 0) + back * (0.42 + 0.3 * late + (w.wide - 1) * 0.7 + gust * (0.4 + late)) + drag * (0.5 + 0.7 * late) + body.RightVector * math.sin(time * 2.2 - i * 0.7) * 0.07 * late
			local ahead = goal:Dot(look)
			if ahead > -0.16 then goal -= look * (ahead + 0.16) end -- never through his legs
			ways[i] = ways[i]:Lerp(goal.Unit, 1 - math.exp(-(17 - i * 1.7) * dt)).Unit
			looks[i] = looks[i]:Lerp(look, 1 - math.exp(-(15 - i * 1.7) * dt))
			if looks[i].Magnitude < 0.2 then looks[i] = look end
			local long = LONG[i] * w.wide
			local low = at.Y + ways[i].Y * long - floor
			if low < 0 and w.wide <= 1 then ways[i] = (ways[i] + up(math.min(-low / long, 0.95))).Unit end -- lies down on the floor
			if size < 0.03 then
				Kit.hide(part)
			else
				Kit.put(part, Kit.upright(at, -ways[i], looks[i]) * A(0, 0, math.sin(time * 2.7 - i * 0.9) * 0.03), V(wide * (0.4 + 0.6 * size), w.wide * size, 1))
			end
			at += ways[i] * long * math.max(size, 0.03)
		end
		-- the scarf
		for i, s in scarf do
			local start = body * V(i * 0.5 - 1.05, top + 0.16, 0.42)
			local points = s.points
			if not points or (points[1] - start).Magnitude > 25 then
				points = {}
				for j = 0, 5 do points[j + 1] = start + back * j * 0.7 end
				s.points = points
			end
			points[1] = start
			for j = 2, 6 do
				local flow = back * 0.8 + drag * 0.8 + body.RightVector * (0.3 * math.sin(time * 4.4 - j * 1.1 + i) + (i - 1.5) * 0.3) + up(-0.1 + 0.34 * math.sin(time * 5.6 - j * 0.95 + i * 1.7))
				local next_ = points[j]:Lerp(points[j - 1] + flow.Unit * 0.74, math.min(dt * 13, 1))
				local way = next_ - points[j - 1]
				points[j] = points[j - 1] + (if way.Magnitude > 0.01 then way.Unit else back) * 0.74
			end
			s.rope.set(points, grow)
		end
		feet.CFrame = C(pos.X, floor + 0.5, pos.Z)
		for i, part in airs do
			local a = time * (3.2 + i * 0.7) + i * 2.4
			part.CFrame = C(pos + around(a, 2.6 + 0.6 * math.sin(time * 0.9 + i), -1.4 + i * 1.1 + math.sin(a * 0.5 + i) * 1.1))
		end
	end
end)

-- He appears: a gust throws dust and leaves up, the cloak comes down out of the sky on his shoulders.
function Cloak.entrance(_: Model, root: BasePart)
	local floor = Kit.ground(root.Position)
	Kit.ring(floor + up(0.4), 2, 26, 0.5, PALE, STORM)
	Kit.mist(floor + up(0.8), math.ceil(10 * FX.quality), 6, 30, 0.9, colors(PALE, rgb(150, 178, 168)), { SpreadAngle = Vector2.new(180, 20), EmissionDirection = Enum.NormalId.Front })
	Cloak.leaves(floor + up(1), 22, 26, 0.8, V(5, 1, 5), { Acceleration = V(0, 4, 0) })
	Cloak.feathers(root.Position + up(3), 10, 14, 0.9)
	local wings = Cloak.pinions(1)
	Kit.during(0.9, function(t)
		local k = 1 - (1 - math.min(t / 0.5, 1)) ^ 2
		if not root.Parent then return end
		wings.set(root.CFrame * C(0, 9 - 7.4 * k, 1.2), 3 - 2.4 * smooth(0.45, 1, t), 0.9 - 1.2 * k, 0.1 + 1.1 * smooth(0.5, 1, t), 0.3 - 0.6 * k)
	end, wings.destroy)
	Kit.shake(floor, 1.1, 0.4)
	Kit.sound(root, "WindFlap", 1, 0.8)
	Kit.sound(root, "WindGust", 0.7, 1.1)
end

return Cloak
