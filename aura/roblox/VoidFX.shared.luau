-- The thief on the screen: wings of blue light whose feathers open and close, a long white blade, dark blue armour, small sparks in the colours of all ten elements; the theft, the feathers, the blade,
-- the dive, the mirror; also his plain blows. What it does to people is decided by HeroVoid after the same times; the ultimate is in TenFX. Shapes: src/void_meshes.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Heroes, Dawn = module("HeroKit"), module("HeroData"), module("DawnFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, BLUE, DEEP = Color3.new(1, 1, 1), rgb(200, 235, 255), rgb(56, 146, 255), rgb(20, 54, 200)
local HOT = colors(WHITE, PALE, BLUE)
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local LIT = { Material = Enum.Material.Neon, Color = rgb(176, 176, 176) } -- the shape keeps its own picture and glows with it
local Void = { cast = {}, cue = {}, ELEMENTS = {} }
for i = 1, Heroes.ELEMENTS do Void.ELEMENTS[i] = Heroes.list[Heroes.order[i]].main end
local ELEMENTS = Void.ELEMENTS
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end
local function flat(way: Vector3, other: Vector3): Vector3
	way *= FLAT
	return if way.Magnitude > 0.05 then way.Unit else other
end

-- What all of it is made of -------------------------------------------------------------------------------------------------------------------
-- Comets: long sparks that fly off and draw a thin line behind them. more: way, spread, paints, fall
function Void.comets(at: Vector3, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	local m = more or {}
	local paints = m.paints or ELEMENTS
	local first = rng:NextInteger(1, #paints)
	for i = 1, math.max(math.ceil(count * FX.quality), 1) do
		local paint = paints[(first + i * 3) % #paints + 1]
		local part = Kit.mesh("VoidComet", HIDDEN, 0.1, life + 0.1, { TextureID = "", Color = paint:Lerp(WHITE, 0.25), Material = Enum.Material.Neon })
		local out = if m.way then m.way * rng:NextNumber(0.5, 1.2) + V(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 1), rng:NextNumber(-1, 1)) * math.tan(math.rad(m.spread or 24)) else around(rng:NextNumber(0, TAU), rng:NextNumber(0.4, 1), rng:NextNumber(-0.3, 1))
		local own, late = rng:NextNumber(0.6, 1.3), rng:NextNumber(0.75, 1)
		during(life * late, function(t)
			local now = t * life * late
			local slow = 1 - math.exp(-now * 4)
			local p = at + out * speed * slow / 4 - up((m.fall or 7) * now * now)
			local v = out * speed * math.exp(-now * 4) - up(2 * (m.fall or 7) * now)
			local k = size * own * (1 - smooth(0.45, 1, t))
			Kit.put(part, Kit.upright(p, if v.Magnitude > 0.1 then v.Unit else up(1), V(1, 0, 0)), V(k, k * (1.2 + v.Magnitude * 0.06), k) + Vector3.one * 0.005)
		end, function() part:Destroy() end)
	end
end
local comets = Void.comets
function Void.glitter(at: any, count: number, speed: number, life: number, more: { [string]: any }?) -- tiny lights of every colour
	for i = 1, 3 do
		Kit.burst(at, math.max(math.ceil(count / 3 * FX.quality), 1), Kit.with({
			Texture = ID.DawnChip, Color = colors(WHITE, ELEMENTS[rng:NextInteger(1, #ELEMENTS)]), LightEmission = 0.7, LightInfluence = 0, Brightness = 2.4, Lifetime = range(life * 0.5, life), Speed = range(speed * 0.3, speed), Drag = 2,
			SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-300, 300), Size = seq(0.34, 0.26, 0),
		}, more))
	end
end
function Void.crack(at: Vector3, size: number, life: number) Kit.floor(at, ID.DawnCrack, size * 0.5, size, 0.07, life, BLUE, { bright = 1.7, high = 0.1 + rng:NextNumber(0, 0.03), close = false }) end
-- A burst of thin blades of light, never a ball: the middle stays free.
function Void.flare(at: Vector3, size: number, life: number, look: Vector3?)
	local turn = rng:NextNumber(0, TAU)
	for i = 1, math.max(math.ceil(7 * FX.quality), 4) do
		local way = if look then (look * 1.4 + V(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1))).Unit else (around(turn + i * 0.9, 1, rng:NextNumber(-0.2, 1.1))).Unit
		Dawn.ray(at + way * size * 0.12, at + way * size * rng:NextNumber(0.6, 1.1), size * 0.055, if i % 3 == 0 then PALE else BLUE, life, { grow = 0.05 })
	end
end
-- A feather flies: `path(t)` gives its place for 0..1, it always points ahead.
function Void.quill(time: number, size: number, path: (number) -> Vector3, done: ((Vector3, Vector3) -> ())?, n: number?)
	local part = Kit.mesh(if (n or 1) % 2 == 0 then "VoidFeatherA" else "VoidFeatherB", HIDDEN, 0.1, time + 0.3, LIT)
	local tail = Dawn.beam(size * 0.09, BLUE, time + 0.28, { clear = 0.2, bright = 2 })
	local last, way = path(0), up(1)
	during(time, function(t)
		local p, back = path(t), path(math.max(t - 0.22, 0))
		if (p - last).Magnitude > 0.02 then way = (p - last).Unit end
		last = p
		Kit.put(part, Kit.upright(p - way * size * 0.6, way, up(1)) * A(0, t * 9 + (n or 0), 0), V(size * 1.5, size, size * 1.5) * math.min(0.3 + t * 4, 1))
		tail.set(back, p, smooth(0, 0.2, t))
	end, function()
		part:Destroy()
		local from = path(0.8)
		during(0.2, function(t) tail.set(from:Lerp(last, t), last, 1 - t) end)
		if done then done(last, way) end
	end)
end

-- What he wears ------------------------------------------------------------------------------------------------------------------------------------
local states: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Void.wings(character: Model, open: number, time: number) -- they spread for a while
	local s = states[character]
	if not s then return end
	local mark = os.clock()
	s.goal, s.mark = open, mark
	task.delay(time, function() if s.mark == mark then s.goal = 0 end end)
end
function Void.plumes(character: Model, time: number) -- the feathers have flown away and grow again
	local s = states[character]
	if not s then return end
	s.much = 0.02
	s.full = 0
	task.delay(time, function() s.full = 1 end)
end
function Void.sword(character: Model, scale: number, time: number) -- his blade is longer for a while, or gone (0)
	local s = states[character]
	if not s then return end
	local mark = os.clock()
	s.edge, s.edgeMark = scale, mark
	task.delay(time, function() if s.edgeMark == mark then s.edge = 1 end end)
end
local FEATHERS = 7
local ARM = 2.15 -- how long the bone of a wing is
local function bone(k: number): Vector3 return V(k, 0.78 * k ^ 0.62 - 0.24 * k ^ 3, 0) end -- the same curve as in src/void_meshes.py
function Void.wing(chest: CFrame, mid: number, side: number, open: number, flap: number): (CFrame, CFrame) -- the wing as a frame, for the bone and for the feathers
	local back = 0.62 - 0.34 * open + flap * 0.12
	local root = chest * C(side * 0.26, 0.42 + mid, 0.6) * A(0, side * -back, 0) * A(0.1 + 0.1 * open, 0, 0) * A(0, 0, side * (0.34 - 0.3 * open + flap * 0.16))
	return root, root
end
function Void.feather(root: CFrame, side: number, i: number, open: number, sway: number): (CFrame, number)
	local k = (i - 1) / (FEATHERS - 1) -- 0: the outermost
	local at = bone(0.97 - 0.74 * k) * ARM
	local shut, wide = 142 + 30 * k, 52 + 112 * k ^ 0.9
	local angle = math.rad(shut + (wide - shut) * open) + sway * (0.03 + 0.05 * open)
	local long = (3.1 - 1.15 * k) * (0.86 + 0.5 * open)
	return root * C(side * at.X, at.Y - 0.05, 0.05 + 0.03 * i) * A(0, 0, -side * angle), long
end
Void.aura = Kit.aura("void", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local state = { open = 0.25, goal = 0, full = 1, much = 1, edge = 1, blade = 1 } :: any
	states[character] = state
	local function limb(...: string): BasePart
		for _, name in { ... } do
			local found = character:FindFirstChild(name)
			if found and found:IsA("BasePart") then return found end
		end
		return root
	end
	local chest, head = limb("UpperTorso", "Torso"), limb("Head")
	local old = chest.Name == "Torso" -- a body of six parts
	local mid = if old then 0 else -0.2
	local arms, shoulders = { limb("RightLowerArm", "Right Arm"), limb("LeftLowerArm", "Left Arm") }, { limb("RightUpperArm", "Right Arm"), limb("LeftUpperArm", "Left Arm") }
	local plate, crown, blade = keep(Kit.mesh("VoidPlate", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("VoidCrown", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("VoidBlade", HIDDEN, 0.1, 1e6, LIT))
	local cuffs, caps, bones, plumes = {}, {}, {}, {}
	for i = 1, 2 do
		cuffs[i], caps[i] = keep(Kit.mesh("VoidBracer", HIDDEN, 0.1, 1e6)), keep(Kit.mesh(if i == 1 then "VoidPauldron" else "VoidPauldronL", HIDDEN, 0.1, 1e6))
		bones[i] = keep(Kit.mesh(if i == 1 then "VoidWing" else "VoidWingL", HIDDEN, 0.1, 1e6, LIT))
		for n = 1, FEATHERS do plumes[(i - 1) * FEATHERS + n] = keep(Kit.mesh(if n % 2 == 0 then "VoidFeatherA" else "VoidFeatherB", HIDDEN, 0.1, 1e6, Kit.with(LIT, { Transparency = 0.06 }))) end
	end
	local dust = Kit.carrier(keep, V(5, 4.4, 2)) -- the small sparks of all the elements
	for i = 0, 2 do
		Kit.emitter(dust, { Texture = ID.DawnChip, Color = colors(WHITE, ELEMENTS[i * 3 + 1], ELEMENTS[i * 3 + 2]), LightEmission = 0.7, LightInfluence = 0, Brightness = 2.4, Rate = 5 * FX.quality, Lifetime = range(0.8, 1.7), Speed = range(0.3, 1.4),
			Acceleration = up(1.4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-200, 200), Size = seq(0, 0.3, 0.2, 0) })
	end
	-- what he has stolen turns round his left hand in the colour of its hero
	local loot = {}
	for i = 1, 3 do loot[i] = keep(Kit.mesh("VoidComet", HIDDEN, 0.1, 1e6, { TextureID = "", Material = Enum.Material.Neon })) end
	return function(dt, t)
		state.open += (state.goal - state.open) * math.min(dt * 10, 1)
		state.much += (state.full - state.much) * math.min(dt * 9, 1)
		state.blade += (state.edge - state.blade) * math.min(dt * 16, 1)
		local arrive, grow = 1 - smooth(0, 0.6, t), 0.3 + 0.7 * smooth(0.05, 0.5, t) -- the pieces come flying and close round him
		local run = math.min((root.AssemblyLinearVelocity * FLAT).Magnitude / 22, 1)
		local flap = math.sin(t * 2.1) * (0.5 + 0.5 * state.open)
		local open = 0.42 + 0.1 * math.sin(t * 2.1 - 0.5) - 0.16 * run + (1 - 0.42) * state.open
		Kit.put(plate, chest.CFrame * C(0, 0.04 + mid * 0.2, -4 * arrive), V(1.03 * chest.Size.X / 2, chest.Size.Y / 1.72, 1.05 * chest.Size.Z) * grow)
		Kit.put(crown, head.CFrame * C(0, 0.06 + 2 * arrive, 0), V(0.62, 0.6, 0.62) * grow * (if old then 1 else 0.98))
		for i = 1, 2 do
			local side = if i == 1 then 1 else -1
			local low = if arms[i].Name == "Right Arm" or arms[i].Name == "Left Arm" then -0.42 else -0.06
			Kit.put(cuffs[i], arms[i].CFrame * C(side * 3 * arrive, low, 0) * A(0, -side * math.pi / 2, 0), V(0.54, 0.46, 0.54) * grow)
			Kit.put(caps[i], shoulders[i].CFrame * C(side * (0.02 + 3 * arrive), if old then 0.5 else 0.32, 0) * A(0, -side * math.pi / 2, 0) * A(-0.1, 0, 0), V(0.72, 0.66, 0.74) * grow)
			local wing = Void.wing(chest.CFrame, mid, side, math.clamp(open, 0, 1), flap)
			Kit.put(bones[i], wing, V(ARM, ARM, ARM) * grow)
			for n = 1, FEATHERS do
				local cf, long = Void.feather(wing, side, n, math.clamp(open, 0, 1), math.sin(t * 2.1 - 0.5 - n * 0.3))
				local size = long * grow * math.max(state.much, 0.01)
				Kit.put(plumes[(i - 1) * FEATHERS + n], cf, V(size * 1.6, size, size))
			end
		end
		local grip = arms[1].CFrame * C(0, if old then -0.95 else -0.5, 0) * A(-math.pi / 2 + 0.12, 0, 0)
		local k = math.max(state.blade, 0.001) * grow
		Kit.put(blade, grip, V(5.4 * math.min(k, 1.3), 5.6 * k, 5.4 * math.min(k, 1.3)))
		dust.CFrame = root.CFrame * C(0, 1, 0.8)
		local kind = Heroes.stolen(character)
		for i, part in loot do
			if not kind or not Heroes.list[kind] then
				if part.CFrame.Position.Y > -400 then Kit.hide(part) end
				continue
			end
			local a = t * 5 + i / 3 * TAU
			part.Color = Heroes.list[kind].main:Lerp(WHITE, 0.2)
			local hand = Kit.palm(limbs.left)
			Kit.put(part, Kit.upright(hand + around(a, 0.95, 0.35 * math.sin(a * 0.5 + i)), around(a + 1.5, 1), up(1)), V(0.7, 0.85, 0.7))
		end
	end
end)

function Void.entrance(character: Model, root: BasePart) -- ten lights fall out of the sky into one place, and out of it he opens his wings
	local floor = Kit.ground(root.Position)
	Kit.sound(root, "DawnGlint", 0.8, 0.8)
	for i, paint in ELEMENTS do
		task.delay(i * 0.035, function()
			local from = floor + around(i / 10 * TAU, 9, 17)
			Dawn.ray(from, floor + up(2.4), 0.55, paint, 0.42, { grow = 0.16 })
		end)
	end
	task.delay(0.55, function()
		if not root.Parent then return end
		Void.wings(character, 1, 0.9)
		Void.crack(floor, 13, 1.6)
		Void.flare(floor + up(1), 11, 0.45)
		comets(floor + up(2.4), 14, 1, 40, 1)
		Kit.shake(floor, 1.8, 0.3)
		Kit.sound(root, "DawnWing", 1.1, 0.8)
	end)
end

function Void.charge(character: Model, root: BasePart, slot: string, time: number)
	if slot == "ult" then
		Void.wings(character, 1, time + 5.6)
		return
	end
	Kit.sound(root, "DawnGlint", 0.6, if slot == "skill" then 0.7 else 1)
	if slot == "rain" then Void.wings(character, 1, time + 0.5) elseif slot == "four" then Void.wings(character, 1, time + 0.9) end
	if slot == "five" then return end
	local limbs = Kit.limbs(character)
	local hand = if slot == "wave" then limbs.left else limbs.right
	for i = 1, 6 do -- the sparks run together in his hand
		task.delay(time * 0.6 * (i - 1) / 6, function()
			if not root.Parent then return end
			local at = Kit.palm(hand)
			Dawn.ray(at + around(i * 2.3, rng:NextNumber(2, 3.4), rng:NextNumber(-1.4, 2)), at, 0.26, if i % 2 == 0 then BLUE else ELEMENTS[rng:NextInteger(1, #ELEMENTS)], 0.16, { grow = 0.12 })
		end)
	end
end

function Void.swing(root: BasePart, index: number)
	Kit.slashes(root, index, rgb(70, 150, 255), 1)
	Kit.sound(root, "Whoosh", 0.7, 0.95 + index * 0.07)
end
function Void.strike(root: BasePart, index: number)
	local look = flat(root.CFrame.LookVector, -Vector3.zAxis)
	local fist = root.Position + look * 2 + up(0.6)
	if index < 4 then
		local side = look:Cross(up(1)) * (if index == 2 then -1 else 1)
		for i = 0, 2 do -- the edge of the blade leaves three lines in the air
			local a, b = fist + look * (3.4 + i * 1.5) - side * (4.2 - i * 0.5) + up(if index == 3 then -1.6 else 1.1 - i * 0.2), fist + look * (4.4 + i * 1.5) + side * (4.2 - i * 0.5) + up(if index == 3 then 3.4 else -0.5 + i * 0.2)
			Dawn.ray(a, b, 0.42 - i * 0.1, if i == 0 then PALE elseif i == 1 then BLUE else ELEMENTS[(index * 3) % 10 + 1], 0.2, { grow = 0.06 })
		end
		comets(fist + look * 3.6, 3, 0.55, 26, 0.45, { way = look, spread = 40 })
		Kit.sound(root, "ShadeCut", 0.35, 1.5 + index * 0.1)
	else
		local at = Kit.ground(root.Position + look * 7)
		Dawn.ray(at + up(11), at, 1.1, PALE, 0.28, { grow = 0.04 })
		Void.crack(at, 13, 1.3)
		Void.flare(at + up(0.4), 9, 0.32)
		comets(at + up(0.6), 9, 0.85, 34, 0.8)
		Kit.light(at + up(3), BLUE, 18, 2, 0.35)
		Kit.shake(at, 1.8, 0.3)
		Kit.sound(root, "DawnDrop", 0.8, 1)
	end
end

-- R. The theft ----------------------------------------------------------------------------------------------------------------------------------------
function Void.cast.wave(c: any)
	local p = c.p
	local limbs = Kit.limbs(c.character)
	local goal = c.data.target and Kit.rootOf(c.data.target)
	c.grip = { over = false }
	local s = c.grip
	Kit.sound(c.root, "DawnRecall", 0.9, 0.8)
	local function spot(): Vector3 return if goal and goal.Parent then goal.Position + up(0.4) else c.at + up(1.5) end
	local life = p.fly + 0.5
	local side = c.look:Cross(up(1))
	for i = 1, 5 do -- five threads like the fingers of a hand: they fly round him and close
		local a = i / 5 * TAU
		local paint = if i % 2 == 0 then PALE else BLUE
		local thread = { Dawn.beam(0.34, paint, life, { bright = 2 }), Dawn.beam(0.28, paint, life, { bright = 2 }) }
		local claw = Kit.mesh("VoidComet", HIDDEN, 0.1, life, { TextureID = "", Color = PALE, Material = Enum.Material.Neon })
		during(life - 0.05, function(t)
			local now = t * (life - 0.05)
			local k, close = smooth(0, p.fly, now), smooth(p.fly * 0.7, p.fly + 0.12, now)
			local hand, there = Kit.palm(limbs.left), spot()
			local wide = 2.6 * math.sin(math.min(k, 1) * math.pi * 0.62) * (1 - 0.62 * close)
			local off = (side * math.cos(a) + up(math.sin(a))) * wide
			local tip = hand:Lerp(there, k) + off
			local knee = hand:Lerp(tip, 0.55) + off * 0.8
			local thin = if s.over or not goal then 1 - smooth(p.fly, life - 0.05, now) else 1 - smooth(p.fly + 0.12, p.fly + 0.4, now)
			thread[1].set(hand, knee, thin)
			thread[2].set(knee, tip, thin)
			local way = tip - knee
			Kit.put(claw, Kit.upright(tip, if way.Magnitude > 0.1 then way.Unit else c.look, up(1)), V(1.3, 1.7, 1.3) * thin + Vector3.one * 0.005)
		end, function() claw:Destroy() end)
	end
	task.delay(p.fly, function()
		local there = spot()
		if goal then
			Void.flare(there, 5, 0.25)
			Kit.shake(there, 0.8, 0.2)
			Kit.sound(there, "DawnHit", 0.8, 0.8)
		else
			Void.glitter(Kit.spot(C(there), 1, 1), 9, 10, 0.6)
		end
	end)
end
function Void.cue.wave(c: any, what: string, target: any, kind: string?)
	if c.grip then c.grip.over = true end
	local root = Kit.rootOf(target)
	if what ~= "loot" or not root or not kind or not Heroes.list[kind] then return end
	local p, hero = c.p, Heroes.list[kind]
	local limbs = Kit.limbs(c.character)
	local from = root.Position + up(0.5)
	comets(from, 6, 0.8, 26, 0.6, { paints = { hero.main, hero.pale } })
	Kit.sound(from, "DawnShatter", 0.7, 1.3)
	-- the power itself: a heart of light in the colour of its hero, sparks turn round it on the way to the hand of the thief
	local core = Kit.mesh("VoidPane", HIDDEN, 0.1, p.home + 0.2, { TextureID = "", Color = hero.main:Lerp(WHITE, 0.2), Material = Enum.Material.Neon })
	local rays = {}
	for i = 1, 3 do rays[i] = Dawn.beam(0.42, if i == 1 then hero.pale else hero.main, p.home + 0.25, { bright = 2.2 }) end
	local function path(t: number): Vector3
		local hand = Kit.palm(limbs.left)
		return from:Lerp(hand, t) + up(3.4 * math.sin(t * math.pi))
	end
	during(p.home, function(t)
		local k = t * t * 0.6 + t * 0.4
		local at = path(k)
		Kit.put(core, C(at) * A(t * 7, t * 9, 0), V(0.5, 0.7, 0.9) * (1 - 0.4 * t))
		for i, r in rays do
			local a = t * 14 + i / 3 * TAU
			r.set(path(math.max(k - 0.3, 0)) + around(a - 1.4, 0.7, 0.4 * math.sin(a - 1.4)), at + around(a, 0.35, 0.3 * math.sin(a)), 1)
		end
	end, function()
		core:Destroy()
		if not c.root.Parent then return end
		local hand = Kit.palm(limbs.left)
		comets(hand, 7, 0.6, 20, 0.5, { paints = { hero.main, hero.pale, WHITE }, fall = 2 })
		Void.flare(hand, 3.4, 0.22)
		Kit.sound(c.root, "DawnGlint", 1, 1.3)
	end)
end

-- T. The feathers ---------------------------------------------------------------------------------------------------------------------------------------
function Void.cast.rain(c: any)
	local p, list = c.p, c.data.list :: { any }
	Kit.sound(c.root, "DawnWing", 1.1, 1.1)
	task.delay(0.06, Void.plumes, c.character, 0.5)
	local from, side = c.root.Position + up(1.6), c.look:Cross(up(1))
	for i = 1, p.count do
		local goal = list[i]
		local root = if typeof(goal) == "Instance" then Kit.rootOf(goal) else nil
		local last = if root then root.Position elseif typeof(goal) == "Vector3" then goal else c.at
		local k = (i - (p.count + 1) / 2) / ((p.count - 1) / 2) -- -1 .. 1
		local start = from + side * k * 3 + up(1.8 * (1 - k * k)) - c.look
		local fan = from + side * k * 11 + up(5.5 - 3.4 * k * k) + c.look * 6
		local time = p.fan + p.fly + (i - 1) * p.gap
		local turn = p.fan / time
		Void.quill(time, 3, function(t)
			if root and root.Parent then last = root.Position + around(i * 2, 0.7, 0.4) end
			local a, b = start:Lerp(fan, t), fan:Lerp(last, t) -- out of the wing, round a corner, home
			return a:Lerp(b, t ^ (1.2 + turn))
		end, function(at, way)
			comets(at, 3, 0.5, 22, 0.45, { way = -way, spread = 50, paints = { BLUE, PALE, ELEMENTS[i % 10 + 1] } })
			Void.flare(at, 3, 0.18, -way)
			if not root then Void.crack(Kit.ground(at), 3.4, 0.8) end
			if i % 3 == 0 then Kit.shake(at, 0.5, 0.12) end
			Kit.sound(at, "DawnHit", 0.4, 0.9 + i * 0.06)
		end, i)
	end
end

-- G. The blade ----------------------------------------------------------------------------------------------------------------------------------------------
function Void.cast.skill(c: any)
	local p, far = c.p, c.data.far :: number
	local root = c.root :: BasePart
	local limbs = Kit.limbs(c.character)
	local from = root.Position
	local floor = Kit.ground(from)
	local side = c.look:Cross(up(1))
	Void.sword(c.character, 0, 0.42)
	Kit.sound(root, "ShadeCut", 1.3, 0.8)
	local blade = Kit.mesh("VoidBlade", HIDDEN, 0.1, 0.75, LIT)
	local rim = Dawn.beam(1.6, BLUE, 0.7, { bright = 2.4, clear = 0.1 })
	local size = (far + 4) / 1
	local function pose(k: number): CFrame -- k: 0 over his head, 1 on the floor
		local hand = Kit.palm(limbs.right)
		local angle = math.rad(100 * (1 - k) - 3)
		local way = c.look * math.cos(angle) + up(math.sin(angle))
		return Kit.upright(hand, way, side) * A(0, math.pi / 2, 0)
	end
	for i = 1, math.ceil(5 * FX.quality) do -- the way it has come stands in the air for a moment, like a fan
		task.delay(p.fall * i / 6, function()
			local cf = pose((i / 5) ^ 1.6)
			Dawn.ray(cf.Position + cf.UpVector * size * 0.3, cf.Position + cf.UpVector * size, 1.1, if i % 2 == 0 then DEEP else BLUE, 0.26, { clear = 0.35, grow = 0.01 })
		end)
	end
	during(0.7, function(t)
		local now = t * 0.7
		local k = math.min(now / p.fall, 1) ^ 1.6
		local grow, out = 0.35 + 0.65 * smooth(0, p.fall * 0.8, now), 1 - smooth(0.34, 0.68, now)
		local cf = pose(k)
		Kit.put(blade, cf + cf.UpVector * size * grow * 0.15, V(size * 0.62 * out + 0.01, size * grow * 0.86, size * 0.62 * out + 0.01))
		rim.set(cf.Position + cf.UpVector * size * 0.12, cf.Position + cf.UpVector * size * grow, out)
	end, function() blade:Destroy() end)
	task.delay(p.fall, function()
		local a, b = floor + c.look * 3, Kit.ground(from + c.look * far)
		Kit.shake(a, 2.2, 0.35)
		Kit.sound(a, "DawnDrop", 1, 0.8)
		local _, seam = Dawn.seam(a, b, 2.6, 1.7, BLUE, 2, 0.16)
		Kit.tween(seam, 1.6, { Transparency = 1 })
		Kit.path(CFrame.lookAlong(from, c.look), far, math.ceil(far / 5), 0.12, function(i, ground)
			Void.crack(ground, 7, 1.2)
			for s = -1, 1, 2 do -- the floor throws light up on both sides of the cut
				local way = (side * s * rng:NextNumber(0.5, 0.9) + up(1) + c.look * 0.4).Unit
				Dawn.ray(ground + side * s * 0.5, ground + way * rng:NextNumber(4, 7.5), 0.5, if (i + s) % 3 == 0 then ELEMENTS[i % 10 + 1] else BLUE, 0.34, { grow = 0.08 })
			end
			comets(ground + up(0.5), 3, 0.7, 26, 0.7, { way = up(1), spread = 50 })
		end)
	end)
end

-- Z. The dive ----------------------------------------------------------------------------------------------------------------------------------------------------
function Void.cast.four(c: any)
	local p = c.p
	local root = c.root :: BasePart
	local floor = Kit.ground(c.from.Position)
	Void.wings(c.character, 1, p.time + 0.5)
	Void.crack(floor, 8, 1)
	comets(floor + up(0.4), 6, 0.7, 24, 0.6, { way = up(1), spread = 60 })
	Kit.sound(root, "DawnWing", 1.2, 0.8)
	local tips = {}
	for i = 1, 4 do tips[i] = { beam = Dawn.beam(if i > 2 then 0.8 else 0.4, if i > 2 then PALE else BLUE, p.time + 0.4, { bright = 2, clear = 0.15 }), places = {} } end
	during(p.time + 0.2, function() -- light runs from the ends of his wings, from his body and from the blade
		if not root.Parent then return end
		local cf = root.CFrame
		for i, tip in tips do
			local now = if i == 1 then cf * V(4.6, 3, 1.5) elseif i == 2 then cf * V(-4.6, 3, 1.5) elseif i == 3 then cf * V(0, -1, 0.5) else cf * V(0.6, 1, 0.5)
			table.insert(tip.places, now)
			if #tip.places > 9 then table.remove(tip.places, 1) end
			tip.beam.set(tip.places[1], now, 1)
		end
	end)
end
function Void.cue.four(c: any, _: string, at: Vector3)
	local p = c.p
	Kit.shake(at, 2.6, 0.4)
	Kit.sound(at, "DawnDrop", 1.2, 0.7)
	Void.crack(at, p.radius * 2.2, 1.6)
	Void.flare(at + up(0.6), p.radius * 1.2, 0.36)
	Kit.light(at + up(3), BLUE, 22, 2, 0.4)
	comets(at + up(0.8), 12, 1, 42, 0.9)
	local first = rng:NextNumber(0, TAU)
	for i = 1, 9 do -- feathers of light stand in the floor round him and go out
		local a = first + i / 9 * TAU
		local spot = Kit.ground(at + around(a, p.radius * 0.72))
		local out = around(a, 1)
		local part = Kit.mesh(if i % 2 == 0 then "VoidFeatherA" else "VoidFeatherB", HIDDEN, 0.1, 1.3, LIT)
		local cf = Kit.upright(spot - up(0.4), (up(1) + out * 0.55).Unit, out)
		during(1.2, function(t)
			local now = t * 1.2
			local k = smooth(0, 0.12, now) * (1 + 0.12 * math.exp(-now * 9) * math.sin(now * 50)) * (1 - smooth(0.7, 1.2, now))
			Kit.put(part, cf * A(0, i, 0), V(6 * k + 0.01, 3.9 * k + 0.01, 6 * k + 0.01))
		end, function() part:Destroy() end)
	end
end

-- B. The mirror -----------------------------------------------------------------------------------------------------------------------------------------------------
function Void.cast.five(c: any)
	local p = c.p
	local root = c.root :: BasePart
	local s = { over = false, flash = 0 } :: any
	c.mirror = s
	Kit.sound(root, "DawnGlass", 0.9, 1.4)
	local panes = {}
	for i = 1, 6 do
		local out = Kit.mesh("VoidPane", HIDDEN, 0.1, p.time + 0.8, Kit.with(LIT, { Transparency = 0.55 }))
		local edge = Kit.mesh("VoidComet", HIDDEN, 0.1, p.time + 0.8, { TextureID = "", Color = PALE, Material = Enum.Material.Neon })
		panes[i] = { out = out, edge = edge }
	end
	during(p.time + 0.6, function(t)
		if not root.Parent then return end
		local now = t * (p.time + 0.6)
		s.flash *= 0.86
		local on = smooth(0, 0.14, now) * (1 - smooth(p.time, p.time + 0.25, now))
		for i, pane in panes do
			local a = i / 6 * TAU + now * 1.5
			local at = root.Position + around(a, 3.5 + 0.9 * (1 - on) + 0.5 * s.flash, 0.3 + 0.12 * math.sin(now * 5 + i))
			local cf = CFrame.lookAt(at, V(root.Position.X, at.Y, root.Position.Z))
			Kit.put(pane.out, cf, V(2.1, 2.3 * on + 0.01, 1.4) * (1 + 0.1 * s.flash))
			pane.out.Transparency = 0.62 - 0.4 * s.flash
			Kit.put(pane.edge, cf * C(1.2, 0, 0), V(0.6, 4.4 * on + 0.01, 0.6))
		end
	end, function()
		for _, pane in panes do
			pane.out:Destroy()
			pane.edge:Destroy()
		end
	end)
end
function Void.cue.five(c: any, what: string, attacker: any)
	local s, root = c.mirror, c.root :: BasePart
	if not s or not root.Parent then return end
	if what == "out" then
		Kit.sound(root, "DawnGlass", 0.5, 1)
		Void.glitter(Kit.spot(root.CFrame, V(5, 4, 5), 1), 12, 8, 0.6)
		return
	end
	s.flash = 1
	local other = Kit.rootOf(attacker)
	if not other then return end
	local way = flat(other.Position - root.Position, c.look)
	local at = root.Position + way * 3.6 + up(0.6)
	Kit.sound(at, "DawnShatter", 1, 1.5)
	Kit.shake(at, 1.6, 0.25)
	for i = -1, 1 do Dawn.ray(at, other.Position + V(0, i * 0.7, 0), if i == 0 then 1 else 0.45, if i == 0 then PALE else BLUE, 0.3, { grow = 0.06 }, other) end
	Void.flare(at, 6, 0.26, way)
	comets(at, 8, 0.8, 34, 0.6, { way = way, spread = 38 })
end

Void.cast.ult, Void.cue.ult = module("TenFX").bind(Void)

return Void
