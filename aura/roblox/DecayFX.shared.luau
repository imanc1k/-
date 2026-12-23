-- The decay on the screen. Only he and his enemy see the film: into the arm or the leg, through its cells, along its molecules, to one atom, and they all go off.
-- Everybody else sees the ray and the limb that flies apart into light. No wound, no blood: only atoms. What it does is decided by HeroAtom after the same times (burst, time).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Scene, Spark = module("HeroKit"), module("UltScene"), module("AtomSpark")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, PINK, VIOLET, INK = Color3.new(1, 1, 1), rgb(246, 214, 255), rgb(225, 85, 255), rgb(120, 40, 250), rgb(34, 6, 84)
local PLASMA, DECAY = colors(WHITE, PALE, PINK), colors(PALE, PINK, VIOLET)
local PARTS: { [string]: { string } } = {
	RightArm = { "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" }, LeftArm = { "LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm" },
	RightLeg = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }, LeftLeg = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg" },
}
local INTO, WALL, ONE, CHAIN = 0.95, 1.95, 2.95, 3.35 -- seconds: into the skin, through the wall of cells, in front of the one atom, the first ones go off
local Decay = {}

-- The world inside. It hangs high above the arena in a dark room of its own; the way goes along -Z of `o`.
local function inside(o: CFrame, life: number, burst: number)
	local strong = FX.quality >= 0.6
	for _, side in { V(1, 0, 0), V(-1, 0, 0), V(0, 1, 0), V(0, -1, 0), V(0, 0, 1), V(0, 0, -1) } do
		local wall = Kit.spot(o * C(0, 0, -90) * C(side * 150), V(300, 300, 300) - V(math.abs(side.X), math.abs(side.Y), math.abs(side.Z)) * 298, life)
		wall.Transparency, wall.Material, wall.Color = 0, Enum.Material.Neon, rgb(13, 3, 30)
	end
	local dust = Kit.spot(o * C(0, 0, -90), V(90, 60, 180), life)
	Kit.burst(dust, math.ceil(110 * FX.quality), { Texture = ID.Glow, Color = DECAY, Lifetime = range(life), Speed = range(0.5, 3), SpreadAngle = Vector2.new(180, 180), Size = seq(0.5, 0.8, 0.4), Brightness = 2, LightEmission = 1, Transparency = seq(0.3, 0.3) })
	-- the cells: a living wall that opens in the middle
	local cells = {}
	for q = -4, 4 do
		for r = -3, 3 do
			local x, y = (q + (r % 2) * 0.5) * 9.4, r * 8.1
			if x * x + y * y > (if strong then 1500 else 800) then continue end
			local far = math.sqrt(x * x + y * y)
			local cell = Kit.mesh("AtomCell", o, 9, life)
			local heart = Kit.sphere(o.Position, 1.9, if (q + r) % 3 == 0 then PALE else PINK, 0.1, life)
			table.insert(cells, { cell, heart, V(x, y, -34 - 0.007 * far * far), rng:NextNumber(0, 6), far })
		end
	end
	-- the molecules: atoms in a crystal, bonds of light between them
	local atoms = {}
	for i = 1, if strong then 15 else 9 do
		local layer = (i - 1) // 3
		local at = around(i * TAU / 3 + layer * 0.6, 13 + 2 * (i % 2)) 
		table.insert(atoms, { body = Spark.atom(life, 2, 0.32), at = V(at.X, at.Z, -58 - layer * 15), size = 5 + i % 3, late = rng:NextNumber(0, 5), gone = false })
	end
	for i, a in atoms do
		for _, j in { i + 1, i + 3 } do
			local b = atoms[j]
			if not b or j == i + 1 and i % 3 == 0 then continue end
			local from, to = (o * C(a.at)).Position, (o * C(b.at)).Position
			local bond = Kit.spot(CFrame.lookAt((from + to) / 2, to), V(0.5, 0.5, (to - from).Magnitude), life)
			bond.Transparency, bond.Material, bond.Color = 0.35, Enum.Material.Neon, VIOLET
			a.bond, b.bond = a.bond or bond, b.bond or bond
		end
	end
	-- the one it is all about
	local one, heart = Spark.atom(life, if strong then 6 else 4, 0.6), V(0, 0, -156)
	local cracks, hot = Kit.hoop(life, PALE, 3), Kit.sphere((o * C(heart)).Position, 1, WHITE, 1, life)
	local lamp = Kit.spot(o, 0.2, life)
	Kit.light(lamp, rgb(225, 170, 255), 60, 6, 1000)
	local seat = Kit.spot(o, 0.2, life)
	Kit.sound(seat, "AtomDrone", 1, 1)
	task.delay(WALL - INTO - 0.12, Kit.sound, seat, "Whoosh", 1, 0.7)
	task.delay(ONE - INTO - 0.2, Kit.sound, seat, "AtomCharge", 1, 1.5 / (burst - ONE + 0.2))
	local born = os.clock()
	Kit.during(burst - INTO, function()
		local age = os.clock() - born + INTO
		local eye = workspace.CurrentCamera.CFrame
		lamp.CFrame, seat.CFrame = eye * C(0, 3, -4), eye
		local open = smooth(INTO + 0.35, WALL, age)
		for _, c in cells do
			local wave = math.sin(age * 5 + c[4])
			local off = c[3] * V(1 + 0.75 * open, 1 + 0.75 * open, 1)
			if c[5] < 2 then off += V(0, 16 * open, -6 * open) end
			local cf = o * C(off + V(0, 0, wave * 0.8)) * A(math.pi / 2, 0, 0) * A(wave * 0.06, c[4], 0)
			Kit.put(c[1], cf, 9 * (1 + 0.03 * wave))
			c[2].CFrame, c[2].Size = cf * C(wave * 0.5, 0.6, 0.4), Vector3.one * (1.9 + 0.25 * wave)
		end
		local grown = smooth(ONE - 0.6, burst, age)
		for i, a in atoms do
			if a.gone then continue end
			a.body.place(o * C(a.at), a.size, a.size * 1.15, age * 7 + a.late)
			if age > CHAIN + (burst - 0.12 - CHAIN) * (i / #atoms) then -- one lights the next
				a.gone = true
				a.body.gone()
				if a.bond then a.bond.Transparency = 1 end
				Spark.boom((o * C(a.at)).Position, 4, false)
				if i % 2 == 1 then Kit.sound(seat, "AtomZap", 0.7, 0.7 + 0.05 * i) end
			end
		end
		local shiver = V(math.noise(age * 40, 1), math.noise(age * 40, 7), 0) * 2.4 * grown
		one.place(o * C(heart + shiver), 15 + 3 * grown + math.sin(age * 40) * grown, 19 - 4 * grown, age * (7 + 10 * grown))
		hot.CFrame, hot.Size, hot.Transparency = o * C(heart), Vector3.one * (14 + 40 * smooth(burst - 0.3, burst, age) ^ 2), 1 - smooth(burst - 0.55, burst - 0.1, age)
		cracks(o * C(heart) * A(age * 2, 0, age * 3), 38 - 12 * grown, 0.3)
	end, function() end)
end

local function middleOf(target: Model, limb: string): (BasePart?, { BasePart })
	local list: { BasePart } = {}
	for _, name in PARTS[limb] do
		local part = target:FindFirstChild(name)
		if part and part:IsA("BasePart") then table.insert(list, part) end
	end
	return list[math.min(2, #list)], list
end

function Decay.cast(c: any)
	local p, d = c.p, c.data
	local hand = Kit.limbs(c.character).right
	local target = d.target :: Model?
	local body = Kit.rootOf(target)
	if d.miss or not target or not body then -- there is nobody
		Kit.sparks(Kit.palm(hand), 10, 14, 0.6, 0.4, PLASMA)
		Kit.sound(c.root, "AtomZap", 0.5, 1.6)
		return
	end
	if d.brief or not d.limb then -- too big, or nothing left to take
		Kit.ray(Kit.palm(hand), body.Position, 1.6, PINK, 0.4)
		task.delay(0.35, function()
			local at = body.Position + (c.root.Position - body.Position).Unit * (target:GetAttribute("Radius") or 0)
			Spark.boom(at, 2.4, true)
			Kit.sound(at, "AtomBoom", 0.8, 1.3)
		end)
		return
	end
	local part, parts = middleOf(target, d.limb)
	if not part then return end
	local seat = d.seat :: CFrame
	-- outside: a thin ray finds the limb, light gathers in it
	local ray, tip = Kit.ray(Kit.palm(hand), part.Position, 0.5, PINK, p.burst, { keep = true, length = 8 })
	Kit.sound(c.root, "AtomCharge", 0.8, 1.6)
	local shells = {}
	for _, one in parts do
		local shell = Kit.spot(one.CFrame, one.Size * 1.06, p.burst + 0.1)
		shell.Material, shell.Color = Enum.Material.ForceField, PINK
		table.insert(shells, { shell, one })
	end
	local hoop = Kit.hoop(p.burst, PALE, 3)
	Kit.during(p.burst, function(t)
		if not part.Parent then return end
		local age = t * p.burst
		ray.CFrame, tip.WorldPosition = C(Kit.palm(hand)), part.Position
		for _, s in shells do
			s[1].CFrame = s[2].CFrame
			s[1].Transparency = 1 - smooth(0.1, 0.6, age)
		end
		hoop(C(part.Position) * A(age * 3, age * 4, 0), 7 - 4.4 * smooth(0, 0.7, age), 0.2)
	end, function() end)
	task.delay(p.burst, function()
		if not part.Parent then return end
		for _, one in parts do -- it flies apart into atoms that hang in the air for a while
			local size = one.Size
			Kit.burst(Kit.spot(one.CFrame, size, 2), math.ceil(34 * FX.quality), { Texture = ID.Glow, Color = PLASMA, Lifetime = range(0.6, 1.5), Speed = range(2, 13), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = V(0, 3, 0), Size = seq(0.55, 0.35, 0), Brightness = 4, LightEmission = 1 })
			for i = 1, math.ceil(7 * FX.quality) do
				local ball = Kit.sphere((one.CFrame * C(V(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5)) * size)).Position, rng:NextNumber(0.22, 0.45), if i % 3 == 0 then WHITE elseif i % 3 == 1 then PINK else VIOLET, 0, 1.3)
				Kit.tween(ball, 1.2, { Position = ball.Position + rng:NextUnitVector() * rng:NextNumber(2, 6) + up(1), Size = Vector3.one * 0.03 })
			end
		end
		Kit.star(part.Position, 9, 0.22, PLASMA)
		Kit.arcs(part.Position, 5, 5, 0.5, DECAY)
		Kit.ring(part.Position, 1, 13, 0.4, PALE, VIOLET)
		Kit.light(part.Position, PINK, 26, 5, 0.6)
		Kit.sound(part.Position, "AtomBoom", 1, 1.05)
		Kit.shake(part.Position, 2, 0.45)
	end)

	local me = Players.LocalPlayer.Character
	if me ~= c.character and me ~= target or Scene.running() then return end
	local born = os.clock()
	local o = CFrame.lookAlong(seat.Position + up(1400), seat.LookVector)
	task.delay(INTO - 0.12, inside, o, p.burst - INTO + 0.4, p.burst)
	local sideways = if string.sub(d.limb, 1, 5) == "Right" then 1 else -1
	local start = workspace.CurrentCamera.CFrame
	local flashed = 0
	local function flash(number: number)
		if flashed >= number then return end
		flashed = number
		FX.screenFlash()
	end
	Scene.play(function(): (CFrame?, number?, number?)
		local age = os.clock() - born
		local limb = if part.Parent then part.Position else seat.Position
		local way = (seat.LookVector + seat.RightVector * sideways * 0.55 + up(0.12)).Unit
		if age < INTO then -- to the limb, faster and faster
			local k = smooth(0, 0.6, age)
			local dive = smooth(0.4, INTO, age) ^ 2
			local near = CFrame.lookAt(limb + way * (7 - 6.1 * dive), limb)
			return start:Lerp(near, k), 60 - 24 * dive, 6
		elseif age < p.burst then
			if age > INTO + 0.02 then flash(1) end
			local z = 14 + 0 * age -- before the cells
			z = 14 - 40 * smooth(INTO - 0.3, WALL, age) - 40 * smooth(WALL - 0.45, WALL + 0.5, age) - 58 * smooth(WALL + 0.1, ONE + 0.1, age) + 16 * smooth(CHAIN, p.burst, age)
			local roll = 0.5 * smooth(INTO, ONE, age) + 0.04 * math.sin(age * 45) * smooth(CHAIN, p.burst, age)
			local drift = V(math.sin(age * 1.7) * 2.2, math.cos(age * 1.3) * 1.6, 0) * (1 - 0.7 * smooth(WALL + 0.4, ONE, age))
			return o * C(drift + V(0, 0, z)) * A(0, 0, roll), 66 + 14 * smooth(WALL - 0.3, WALL + 0.3, age) - 16 * smooth(ONE - 0.4, ONE + 0.2, age), 30
		elseif age < p.time - 0.05 then -- back outside: it is gone
			flash(2)
			local t = (age - p.burst) / (p.time - p.burst)
			local look = seat.Position:Lerp(limb, 0.45)
			local eye = look + (seat.LookVector + seat.RightVector * sideways * (0.75 + 0.35 * t) + up(0.16)).Unit * (6.5 + 4.5 * (1 - (1 - t) ^ 2)) * Scene.fit(1)
			return CFrame.lookAt(eye, look), 62, 8
		end
		return nil, nil, nil
	end)
end
return Decay
