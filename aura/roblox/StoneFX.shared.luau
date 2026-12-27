-- The earth hero on the screen: the gauntlet of stone plates on his right arm, the slab he knocks out of the floor, the floor that folds like a book, the way under the ground, the golem behind his back,
-- the weight; also his plain blows. What they do to people is decided by HeroStone after the same times; the canyon is in CanyonFX. Shapes: src/stone_meshes.py, pictures: src/stone_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Later, Scene = module("HeroKit"), module("CombatMoves"), module("Later"), module("UltScene")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, AMBER = Color3.new(1, 1, 1), rgb(255, 176, 84)
local SAND, DUSK = colors(rgb(176, 154, 128), rgb(112, 96, 80)), colors(rgb(104, 88, 74), rgb(58, 49, 43))
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local STONE = { Material = Enum.Material.Rock }
local EMBER = { Material = Enum.Material.Neon, Color = rgb(224, 122, 42), TextureID = "" } -- on the body: darker, it only smoulders
local GLOWS = { Material = Enum.Material.Neon, Color = AMBER, TextureID = "" }
local PUFFS = { ID.CloudA, ID.CloudB, ID.CloudC, ID.CloudD }
local Stone = { cast = {}, cue = {} }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- What all of it is made of --------------------------------------------------------------------------------------------------------
-- Sand and dust: soft billows, never a clean cloud. more: box, up (blows upwards), and any setting of the particles
function Stone.sand(at: any, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	local m = more or {}
	for i = 1, 2 do
		Kit.mist(at, math.ceil(count * FX.quality / 2), size, speed, life, m.Color or (if i == 1 then SAND else DUSK), Kit.with({
			Texture = PUFFS[rng:NextInteger(1, 4)], LightEmission = 0, LightInfluence = 0.25, Brightness = 1, Drag = 4, Transparency = seq(0.35, 0.55, 0.8, 1), RotSpeed = range(-25, 25), Size = seq(size * 0.45, size, size * 1.35),
		}, more))
	end
end
local sand = Stone.sand
-- Dust that is pressed along the floor to all sides.
function Stone.gust(at: Vector3, size: number, life: number)
	sand(at + up(0.9), size * 0.9, size * 0.42, size * 3.4, life, { SpreadAngle = Vector2.new(180, 12), EmissionDirection = Enum.NormalId.Front, Drag = 5 })
end
function Stone.lumps(at: Vector3, count: number, size: number, speed: number, life: number, more: { [string]: any }?) -- honest stones, heavy
	Kit.debris(at, count, size, speed, life, WHITE, Kit.with({ name = "RockLump", props = STONE, gravity = 84 }, more))
end
local lumps = Stone.lumps
function Stone.crater(at: Vector3, size: number, life: number, grow: number?): (Part, Decal) return Kit.floor(at, ID.Crater, size * 0.35, size, grow or 0.12, life, WHITE, { bright = 1.25, high = 0.07 + rng:NextNumber(0, 0.05), style = Enum.EasingStyle.Quint }) end
local crater = Stone.crater
-- A picture that lies along a way. Its length runs from one end of the picture to the other.
function Stone.strip(at: Vector3, look: Vector3, wide: number, long: number, texture: string, life: number, color: Color3, bright: number, high: number?): (Part, Decal)
	local part = FX.anchor(CFrame.lookAlong(at + up(high or 0.1), look), V(wide, 0.05, long), life + 0.1)
	local decal = Instance.new("Decal")
	decal.Face, decal.Texture, decal.Color3 = Enum.NormalId.Top, texture, Color3.new(color.R * bright, color.G * bright, color.B * bright)
	decal.Parent = part
	task.delay(math.max(life - 0.5, 0), Kit.tween, decal, 0.5, { Transparency = 1 })
	return part, decal
end
local strip = Stone.strip
function Stone.slam(at: Vector3, size: number, life: number?) -- something very heavy hits the floor
	crater(at, size * 1.7, life or 2.2)
	lumps(at, size * 0.8, size * 0.085, 24 + size * 1.6, 1.1, { spread = 0.9 })
	lumps(at, size * 0.8, size * 0.035, 34 + size * 1.8, 1, { spread = 0.7 })
	Stone.gust(at, size, 1.1)
	sand(at + up(1), size * 0.35, size * 0.5, size * 1.6, 1.1, { SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top })
end
local slam = Stone.slam
local function slabAt(at: Vector3, top: Vector3, face: Vector3): CFrame return Kit.upright(at, top, face) end -- its smooth side, the old floor, looks along `face`

-- Everything of a person that can be seen, on or off.
local function fade(character: Model, clear: number)
	for _, item in character:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = clear end end
end

-- The gauntlet -----------------------------------------------------------------------------------------------------------------------------
local states: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Stone.swell(character: Model, much: number, time: number) -- the plates stand off, light shows between them, then they lock
	local s = states[character]
	if not s then return end
	s.goal = much
	local mark = os.clock()
	s.mark = mark
	task.delay(time, function() if s.mark == mark then s.goal = 0 end end)
end
Stone.aura = Kit.aura("earth", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local rich = FX.quality >= 0.6
	local state = { swell = 0, goal = 0, under = false } :: any
	states[character] = state
	local hand = limbs.right :: BasePart
	local lower = (character:FindFirstChild("RightLowerArm") or hand) :: BasePart
	local upper = (character:FindFirstChild("RightUpperArm") or hand) :: BasePart
	local old = hand.Name == "Right Arm" -- a body of six parts: the whole arm is one
	local fist = keep(Kit.mesh("RockFist", HIDDEN, 0.1, 1e6, STONE))
	local core = keep(Kit.mesh("RockLump", HIDDEN, 0.1, 1e6, EMBER))
	local plates = {}
	local function add(limb: BasePart, name: string, n: number, y: number, size: number, off: number)
		for i = 1, n do table.insert(plates, { part = keep(Kit.mesh(name, HIDDEN, 0.1, 1e6, STONE)), limb = limb, turn = (i + off) / n * TAU, y = y, size = size, late = #plates * 0.09 }) end
	end
	add(lower, "RockPlateA", 3, if old then -0.42 else -0.05, 0.92, 0)
	add(lower, "RockPlateB", if rich then 3 else 0, if old then 0.12 else 0.42, 0.88, 0.5)
	local cap = { part = keep(Kit.mesh("RockPlateA", HIDDEN, 0.1, 1e6, STONE)), limb = upper }
	-- the rest of the body: breastplate, a crest of slabs on the back, the other shoulder, a belt, shin guards; every one hangs on its limb and comes off along `out`
	local function limb(...: string): BasePart
		for _, name in { ... } do
			local found = character:FindFirstChild(name)
			if found and found:IsA("BasePart") then return found end
		end
		return root
	end
	local chest, hips = limb("UpperTorso", "Torso"), limb("LowerTorso", "Torso")
	local mid = if chest.Name == "Torso" then 0 else -0.2 -- the upper half of a body of fifteen parts sits higher
	local wear, embers, moons = {}, {}, {}
	local function put(on: BasePart, name: string, at: CFrame, size: any, out: Vector3, glows: boolean?)
		local item = { part = keep(Kit.mesh(name, HIDDEN, 0.1, 1e6, if glows then EMBER else STONE)), limb = on, at = at, size = size, out = out, late = #wear * 0.13 }
		table.insert(if glows then embers else wear, item)
	end
	for side = -1, 1, 2 do
		put(chest, "RockPlateA", C(side * 0.5, 0.42 + mid, -0.12) * A(0.1, -side * 0.28, side * 0.16), V(0.6, 1.12, 0.62), V(side * 0.5, 0.2, -1))
		put(chest, "RockSlab", C(side * 0.56, 0.72 + mid, 0.72) * A(0.5, 0, -side * 0.42), V(0.62, 1.35, 0.8), V(side * 0.6, 0.5, 1))
	end
	put(chest, "RockLump", C(0, 0.5 + mid, -0.52) * A(0, 0, 0.78), V(0.42, 0.42, 0.34), FLAT * 0, true)
	put(chest, "RockSlab", C(0, 0.95 + mid, 0.78) * A(0.42, 0, 0), V(0.72, 1.75, 0.95), V(0, 0.6, 1))
	put(chest, "RockSlab", C(0, 0.05 + mid, 0.72) * A(0.8, 0, 0), V(0.66, 1.1, 0.8), V(0, 0, 1))
	put(chest, "RockLump", C(0, 0.5 + mid, 0.52), V(0.8, 1.1, 0.3), FLAT * 0, true)
	local left = limb("LeftUpperArm", "Left Arm")
	put(left, "RockPlateA", C(-0.1, if left.Name == "Left Arm" then 0.62 else 0.42, 0) * A(0, math.pi / 2, 0) * A(-0.62, 0, 0) * C(0, 0, 0.36), 0.88, V(-1, 0.4, 0))
	if rich then
		local wrist = limb("LeftLowerArm", "Left Arm")
		put(wrist, "RockPlateB", C(0, if wrist.Name == "Left Arm" then -0.42 else -0.1, 0) * A(0, math.pi / 2, 0) * C(0, 0, 0.14), 0.8, V(-1, 0, 0))
		local belt = if hips.Name == "Torso" then -0.86 else -0.02
		put(hips, "RockPlateB", C(0, belt - 0.02, -0.08), V(0.62, 0.72, 0.64), V(0, 0, -1))
		put(chest, "RockPlateB", C(0, -0.36 + mid, -0.1), V(0.62, 0.7, 0.58), V(0, -0.3, -1))
		put(hips, "RockPlateB", C(0, belt, 0.08) * A(0, math.pi, 0), V(0.8, 0.66, 0.62), V(0, 0, 1))
		for side = -1, 1, 2 do
			put(hips, "RockPlateB", C(side * 0.55, belt, 0) * A(0, -side * 1.15, 0), V(0.56, 0.5, 0.66), V(side, 0, 0))
			local shin = if side < 0 then limb("LeftLowerLeg", "Left Leg") else limb("RightLowerLeg", "Right Leg")
			put(shin, "RockPlateA", C(0, if string.find(shin.Name, " ") then -0.42 else 0.02, 0.04) * A(0, -side * 0.25, 0), V(0.58, 1.2, 0.72), V(0, 0, -1))
		end
		for i = 1, 4 do moons[i] = keep(Kit.mesh("RockLump", HIDDEN, 0.1, 1e6, STONE)) end -- small stones that cannot fall near him
	end
	local trickle, feet = Kit.carrier(keep, 0.7), Kit.carrier(keep, V(2.4, 0.2, 2.4))
	Kit.emitter(trickle, { Texture = ID.Dust, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Rate = 9 * FX.quality, Lifetime = range(0.4, 0.8), Speed = range(0, 0.5), Acceleration = up(-9), Rotation = range(0, 360), Size = seq(0.5, 1), Transparency = seq(0.45, 0.7, 1) })
	Kit.emitter(trickle, { Texture = ID.Glow, Color = colors(rgb(150, 126, 100)), LightEmission = 0, LightInfluence = 0.2, Rate = 16 * FX.quality, Lifetime = range(0.5, 0.7), Speed = range(0, 0.8), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-22), Size = seq(0.16, 0.12) })
	local walk = Kit.emitter(feet, { Texture = ID.CloudB, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Rate = 0, Lifetime = range(0.5, 0.9), Speed = range(1, 3), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60), Rotation = range(0, 360), Size = seq(1, 2.6), Transparency = seq(0.55, 0.75, 1) })
	local last, foot = root.Position, 1
	return function(dt, t)
		state.swell += (state.goal - state.swell) * math.min(dt * (if state.goal > state.swell then 9 else 16), 1) -- opens, and shuts with a snap
		if state.under then
			for _, item in { fist, core, cap.part } do Kit.hide(item) end
			for _, plate in plates do Kit.hide(plate.part) end
			for _, list in { wear, embers } do for _, item in list do Kit.hide(item.part) end end
			for _, moon in moons do Kit.hide(moon) end
			trickle.CFrame, walk.Rate = HIDDEN, 0
			return
		end
		local grow, much = smooth(0.1, 0.6, t), state.swell
		local arrive = 1 - smooth(0, 0.7, t)
		Kit.put(fist, hand.CFrame * C(0, if old then -0.95 else -0.2, 0), 1.72 * grow + 0.01)
		Kit.put(core, lower.CFrame * C(0, if old then -0.3 else 0.1, 0), V(1.3, 1.9, 1.3) * (grow * (0.75 + 0.2 * math.min(much, 1.2))))
		for _, plate in plates do
			local beat = (t + plate.late * 2) % 3.4 -- every few seconds one after another lifts, turns a little and locks again
			local loose = math.sin(math.clamp(beat / 0.55, 0, 1) * math.pi) ^ 2 * 0.16
			local off = loose + 0.42 * much + 3.5 * arrive
			local cf = plate.limb.CFrame * C(0, plate.y, 0) * A(0, plate.turn + loose * 1.4 + 0.5 * much + arrive * 3, 0) * C(0, 0, -off) * A(-0.18 * math.min(much, 1.4), 0, 0)
			Kit.put(plate.part, cf, plate.size * (0.4 + 0.6 * grow))
		end
		-- the shoulder: one great plate that points away from the body
		local out = upper.CFrame
		Kit.put(cap.part, out * C(0.12 + 0.2 * much + 2 * arrive, if old then 0.55 else 0.42, 0) * A(0, -math.pi / 2, 0) * A(-0.62, 0, 0) * C(0, 0, 0.42), 1.16 * grow + 0.01)
		for _, item in wear do
			local beat = (t + item.late * 2 + 1.2) % 4.6
			local off = 0.07 * math.sin(math.clamp(beat / 0.6, 0, 1) * math.pi) ^ 2 + 0.26 * much + 3 * (1 - smooth(0, 0.7, t - item.late * 0.4))
			Kit.put(item.part, item.limb.CFrame * C(item.out * off) * item.at, item.size * (0.3 + 0.7 * grow))
		end
		for i, item in embers do Kit.put(item.part, item.limb.CFrame * item.at, item.size * (grow * (0.86 + 0.1 * math.sin(t * 2.1 + i) + 0.2 * math.min(much, 1.2)))) end
		for i, moon in moons do
			local a = i / 4 * TAU + t * 0.55
			local far = 2.5 + 0.35 * math.sin(i * 2.4) + 0.5 * much
			Kit.put(moon, C(root.Position) * C(math.cos(a) * far, -0.7 + i * 0.42 + 0.22 * math.sin(t * 1.3 + i * 2), math.sin(a) * far) * A(t * 0.5 + i, t * 0.4 + i * 2, 0), (0.26 + 0.09 * (i % 3)) * grow + 0.01)
		end
		trickle.CFrame = C(Kit.palm(hand))
		local floor = root.Position.Y - 2.88
		feet.CFrame = C(root.Position.X, floor, root.Position.Z)
		walk.Rate = if (root.AssemblyLinearVelocity * FLAT).Magnitude > 4 then 12 * FX.quality else 0
		if ((root.Position - last) * FLAT).Magnitude > 4.4 then -- the floor gives way under every step
			last, foot = root.Position, -foot
			local at = V(root.Position.X, floor - 0.1, root.Position.Z) + root.CFrame.RightVector * 0.6 * foot
			if math.abs(Kit.ground(root.Position).Y - floor) < 0.6 then
				crater(at, 3.8, 1.5, 0.06)
				if rich then lumps(at, 2, 0.24, 9, 0.5) end
			end
		end
	end
end)

function Stone.entrance(character: Model, root: BasePart) -- the floor stands up round him and lies down again, the plates fly to his arm
	local floor = Kit.ground(root.Position)
	slam(floor, 12)
	for i = 1, 7 do
		local out = around(i / 7 * TAU, 1)
		local size = rng:NextNumber(4.6, 6.6)
		local part = Kit.mesh("RockSlab", HIDDEN, size, 1.7, STONE)
		during(1.5, function(t)
			local k = smooth(0, 0.16, t) * (1 - smooth(0.62, 1, t) ^ 2)
			local tilt = 0.15 + 1.1 * k
			local top = out * math.cos(tilt) + up(math.sin(tilt))
			Kit.put(part, slabAt(floor + out * 5.4 + top * size * 0.42 - up(1.6 * (1 - k)), top, up(math.cos(tilt)) - out * math.sin(tilt)), size)
		end, function() part:Destroy() end)
	end
	Stone.swell(character, 1.4, 0.75)
	task.delay(0.75, Kit.sound, root, "StoneLock", 0.8, 0.9)
	Kit.shake(floor, 1.8, 0.5)
	Kit.sound(root, "StoneLeap", 0.9, 0.85)
end

local slabs: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any -- the one that stands before him and waits for the blow
local SLAB = V(10.4, 9.4, 9)
local function tear(character: Model, floor: Vector3, look: Vector3, time: number): any -- it comes out of the floor
	local s = { part = Kit.mesh("RockSlab", HIDDEN, SLAB, 3, STONE), at = floor + look * 5.5, look = look }
	slabs[character] = s
	crater(s.at, 13, 2.6, 0.1)
	sand(s.at + up(0.5), 8, 4, 12, 0.9, { box = V(9, 0.4, 2), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top })
	lumps(s.at, 9, 0.7, 26, 0.8, { spread = 0.5 })
	during(time, function(t)
		if s.flies then return end
		local k = 1 - (1 - t) ^ 2.4
		local shiver = V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * 0.07 * (1 - t)
		Kit.put(s.part, CFrame.lookAlong(s.at + up(-5 + 9.3 * k) + shiver, look) * A(0.24 * (1 - k), 0, 0), SLAB)
	end)
	return s
end

function Stone.charge(character: Model, root: BasePart, slot: string, time: number)
	Stone.swell(character, if slot == "ult" then 1.7 elseif slot == "four" then 1.4 else 1.1, time)
	local floor = Kit.ground(root.Position)
	local look = (root.CFrame.LookVector * FLAT).Unit
	if slot == "wave" then
		tear(character, floor, look, time * 0.9)
		Kit.sound(root, "StoneTear", 1, 1)
		return
	end
	Kit.sound(root, "StoneLock", 0.8, if slot == "ult" then 0.7 else 1)
	crater(floor, if slot == "ult" then 9 else 6.5, time + 0.9, time)
	-- pebbles leave the floor before something heavy happens
	local many = math.ceil((if slot == "ult" then 14 else 7) * FX.quality)
	for i = 1, many do
		local at = floor + around(i / many * TAU + rng:NextNumber(-0.3, 0.3), rng:NextNumber(2.4, if slot == "ult" then 8 else 5))
		local size, high = rng:NextNumber(0.2, 0.6), rng:NextNumber(1.4, 4)
		local part = Kit.mesh("RockLump", C(at), size, time + 0.5, STONE)
		during(time + 0.3, function(t)
			local s = t * (time + 0.3)
			local y = if s < time then high * (1 - (1 - s / time) ^ 2) else high * (1 - ((s - time) / 0.3) ^ 2)
			part.CFrame = C(at + up(y)) * A(s * 3 + i, s * 2, i)
		end, function() part:Destroy() end)
	end
end

function Stone.swing(root: BasePart, index: number)
	Kit.slashes(root, index, rgb(206, 180, 146), 0.95)
	Kit.sound(root, "Whoosh", 0.7, 0.5 + index * 0.05)
end
function Stone.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then return end
	look = look.Unit
	if index < 4 then
		local floor = Kit.ground(root.Position + look * 5)
		crater(floor, if index == 3 then 9 else 6, 1.4)
		lumps(floor, if index == 3 then 6 else 3, 0.5, 20, 0.7)
		sand(floor + up(0.8), 4, 2.6, 9, 0.7)
		Kit.sound(root, "StonePunch", if index == 3 then 0.7 else 0.4, 1.35)
	else -- both the floor and everybody on it jump
		local floor = Kit.ground(root.Position)
		slam(floor, 13)
		Kit.shake(floor, 1.6, 0.3)
		Kit.sound(root, "StonePunch", 1, 0.95)
	end
end

-- R. The slab flies ----------------------------------------------------------------------------------------------------------------------------
function Stone.cast.wave(c: any)
	local length, time, look = c.data.length, c.data.time, c.look
	local floor = Kit.ground(c.from.Position)
	local s = slabs[c.character] or tear(c.character, floor, look, 0.05)
	slabs[c.character], s.flies = nil, true
	local part = s.part
	c.slab = part
	local from = floor + up(4.3)
	local fist = from + look * 3.6
	sand(fist, 7, 3.2, 16, 0.6)
	Kit.star(fist, 7, 0.16, colors(rgb(255, 236, 206)))
	lumps(fist, 7, 0.5, 30, 0.7)
	Kit.shake(fist, 1.5, 0.3)
	Kit.sound(c.root, "StonePunch", 1.2, 1.1)
	local tail = Kit.spot(C(from), V(9, 5, 1), time + 1.6)
	local stream = Kit.emitter(tail, { Texture = ID.CloudA, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Rate = 70 * FX.quality, Lifetime = range(0.6, 1.1), Speed = range(1, 5), SpreadAngle = Vector2.new(180, 180), Drag = 2, Rotation = range(0, 360), RotSpeed = range(-40, 40), Size = seq(2.4, 5, 6.4), Transparency = seq(0.45, 0.65, 1) })
	local gone, step = 0, 7
	local side = look:Cross(up(1))
	during(time, function(t)
		local far = 2 + (length - 2) * t
		local at = from + look * (far + 1.4)
		local wild = math.sin(t * 40) * 0.03
		Kit.put(part, CFrame.lookAlong(at, look) * A(0.16 + wild, wild * 2, wild), SLAB)
		tail.CFrame = C(at - look * 1.5 - up(1.5)) * CFrame.lookAlong(Vector3.zero, look)
		if far - gone > step then -- it ploughs the floor
			gone += step
			local spot = Kit.ground(floor + look * (gone - 1) + up(1))
			crater(spot, 10, 2.2, 0.05)
			for hand = -1, 1, 2 do lumps(spot + side * hand * 4, 2, 0.8, 24, 0.8, { spread = 0.4 }) end
			Kit.shake(spot, 0.8, 0.15)
		end
	end, function()
		stream.Enabled = false
		task.delay(0.12, function() part:Destroy() end)
	end)
end
function Stone.cue.wave(c: any, _: string, at: Vector3)
	local look = c.look
	if c.slab then c.slab:Destroy() end
	slam(at, 15, 2.6)
	for i = 1, math.ceil(7 * math.max(FX.quality, 0.5)) do -- the slab itself, in pieces
		local size = rng:NextNumber(2, 4.4)
		local part = Kit.mesh(if i % 3 == 0 then "RockLump" else "RockSlab", HIDDEN, size, 1.6, STONE)
		local way = look * rng:NextNumber(4, 26) + look:Cross(up(1)) * rng:NextNumber(-20, 20) + up(rng:NextNumber(18, 40))
		local spin, start = V(rng:NextNumber(-7, 7), rng:NextNumber(-4, 4), rng:NextNumber(-7, 7)), at + up(rng:NextNumber(1, 7))
		during(1.5, function(t)
			local s = t * 1.5
			local y = math.max(start.Y + way.Y * s - 42 * s * s, at.Y + size * 0.12)
			local rest = if y <= at.Y + size * 0.13 then 0.6 else 1
			part.CFrame = C(start.X + way.X * s, y, start.Z + way.Z * s) * A(spin.X * s * rest, spin.Y * s * rest, spin.Z * s * rest)
			if t > 0.75 then Kit.put(part, part.CFrame, size * (1 - (t - 0.75) / 0.25) + 0.01) end
		end, function() part:Destroy() end)
	end
	Kit.shake(at, 2.8, 0.5)
	Kit.sound(at, "StoneRam", 1.3, 1)
end

-- T. The floor folds ---------------------------------------------------------------------------------------------------------------------------------
function Stone.cast.rain(c: any)
	local p, at, look = c.p, c.at, c.look
	local side = look:Cross(up(1))
	local high, wide = p.radius * 1.12, p.radius * 1.12
	local leaves = {}
	for hand = -1, 1, 2 do
		for n = -1, 1, 2 do
			table.insert(leaves, { out = side * hand, shift = look * n * wide * 0.48, part = Kit.mesh("RockSlab", HIDDEN, 1, 2.6, STONE), size = V(wide * rng:NextNumber(1.02, 1.1), high * rng:NextNumber(1.05, 1.2), 8), late = rng:NextNumber(0, 0.05) })
		end
	end
	crater(at, p.radius * 2.7, 2.6, p.fold)
	Kit.mark(at, p.radius, p.fold + p.shut, AMBER) -- brown stone on brown stone: the edge of the trap has to be seen from afar
	local gap, dark = strip(at, look, 5, wide * 2.1, ID.Riven, 2.4, WHITE, 1, 0.16)
	Kit.tween(gap, p.fold, { Size = V(8, 0.05, wide * 2.2) })
	dark.Parent = gap
	Kit.field(C(at + up(0.3)), V(p.radius * 1.7, 0.3, p.radius * 1.7), 60 * FX.quality, p.fold + 0.2, { Texture = ID.CloudC, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Brightness = 1, Size = seq(0.8, 2.4), Transparency = seq(0.5, 1), Speed = range(2, 6), Rotation = range(0, 360) })
	Kit.shake(at, 0.9, p.fold)
	Kit.sound(at, "StoneTear", 0.8, 0.9)
	task.delay(p.fold, Kit.sound, at, "StoneTrap", 1.3, 1)
	c.free = nil
	local born = os.clock()
	during(p.fold + p.shut + p.stay + 1.1, function()
		local s = os.clock() - born
		for i, leaf in leaves do
			local a
			local fall, sink = 0, 0
			if s < p.fold then
				a = 0.09 * smooth(0, p.fold, s) + 0.025 * math.sin(s * 60 + i * 2)
			else
				local k = math.clamp((s - p.fold - leaf.late) / (p.shut - leaf.late), 0, 1)
				a = 0.09 + (1.5 - 0.09) * k ^ 2.2
				if c.free then
					fall = math.clamp((os.clock() - c.free) / 0.4, 0, 1)
					sink = smooth(0.45, 0.95, os.clock() - c.free)
					a = 1.5 - 1.45 * fall ^ 2
				end
			end
			local top = leaf.out * math.cos(a) + up(math.sin(a))
			local face = up(math.cos(a)) - leaf.out * math.sin(a)
			local hinge = at + leaf.shift + leaf.out * (0.9 * math.sin(a)) + up(0.12 - 2.2 * sink)
			Kit.put(leaf.part, slabAt(hinge + top * leaf.size.Y * 0.46, top, face), leaf.size)
		end
	end, function() for _, leaf in leaves do leaf.part:Destroy() end end)
end
function Stone.cue.rain(c: any, what: string)
	local at, R = c.at :: Vector3, c.p.radius
	if what == "shut" then
		Kit.star(at + up(R), 11, 0.16, colors(rgb(255, 232, 196)))
		sand(C(at + up(R * 0.9)) * CFrame.lookAlong(Vector3.zero, c.look), 14, 4, 22, 0.9, { box = V(1, R, R * 1.8) })
		sand(at + up(R * 1.6), 6, 4, 26, 1, { box = V(1, 1, R), SpreadAngle = Vector2.new(18, 18), EmissionDirection = Enum.NormalId.Top })
		lumps(at + up(R), 12, 0.7, 30, 1)
		Stone.gust(at, R * 1.2, 1)
		Kit.shake(at, 2.8, 0.4)
	else
		c.free = os.clock()
		task.delay(0.36, function()
			slam(at, R * 1.3, 1.6)
			Kit.shake(at, 1.4, 0.3)
			Kit.sound(at, "StoneRam", 0.8, 1.2)
		end)
	end
end

-- G. Under the ground ----------------------------------------------------------------------------------------------------------------------------------
local function dive(character: Model, on: boolean)
	local state = states[character]
	if state then state.under = on end
	Stone.aura.veil(character, on)
	fade(character, if on then 1 else 0)
end
function Stone.cast.skill(c: any)
	local p, character, root = c.p, c.character, c.root :: BasePart
	local floor = Kit.ground(root.Position)
	slam(floor, 9, 2)
	Kit.shake(floor, 1.2, 0.3)
	Kit.sound(root, "StoneTear", 1, 1.1)
	Kit.sound(root, "StoneDig", 1.1, 1)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local loud = if humanoid then Scene.hush(humanoid) else function() end
	dive(character, true)
	local prow = {} -- plates that ride over him, like the bow of a ship
	for i = 1, 3 do prow[i] = { part = Kit.mesh("RockSlab", HIDDEN, 1, p.time + 1, STONE), turn = (i - 2) * 0.85, size = V(4.4, 4.2, 5) * (if i == 2 then 1.15 else 0.9) } end
	local hill = Kit.mesh("RockRidge", HIDDEN, 1, p.time + 1, STONE)
	local cloud = Kit.spot(C(floor), V(4, 0.4, 4), p.time + 2)
	local dust = Kit.emitter(cloud, { Texture = ID.CloudB, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Rate = 42 * FX.quality, Lifetime = range(0.5, 1), Speed = range(2, 7), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60), Drag = 2, Rotation = range(0, 360), Size = seq(1.4, 3.4, 4.2), Transparency = seq(0.45, 0.7, 1) })
	local over = false
	function c.rise()
		if over then return end
		over = true
		dust.Enabled = false
		for _, x in prow do x.part:Destroy() end
		hill:Destroy()
		dive(character, false)
		loud()
	end
	local last, face, foot = floor, c.look, 1
	local skip = Kit.people()
	during(p.time + 0.8, function(_, dt)
		if over or not root.Parent then return end
		local at = Kit.ground(root.Position, skip)
		local way = root.AssemblyLinearVelocity * FLAT
		if way.Magnitude > 3 then face = face:Lerp(way.Unit, math.min(dt * 10, 1)).Unit end
		local s = os.clock()
		for i, x in prow do
			local out = A(0, x.turn, 0) * face
			local tilt = 0.5 + 0.07 * math.sin(s * 26 + i * 2)
			local top = -out * math.cos(tilt) + up(math.sin(tilt))
			Kit.put(x.part, slabAt(at + out * (2.3 - 0.4 * math.abs(i - 2)) - top * 1 + up(0.35 + 0.12 * math.sin(s * 21 + i)), -top, out * math.sin(tilt) + up(math.cos(tilt))), x.size)
		end
		Kit.put(hill, CFrame.lookAlong(at - face * 1.4 - up(0.5), face:Cross(up(1))), V(5, 3.6 + 0.4 * math.sin(s * 19), 6))
		cloud.CFrame = C(at - face * 1.5 + up(0.3))
		if (at - last).Magnitude > 3.6 then -- the ground closes behind him, but one sees where he was
			local spot = last
			last, foot = at, -foot
			crater(spot, 7.5, 2.4, 0.08)
			local size = rng:NextNumber(1.7, 2.8)
			local bump = Kit.mesh("RockRidge", HIDDEN, 1, 1.5, STONE)
			local turned = CFrame.lookAlong(spot, face) * A(0, 1.57 + rng:NextNumber(-0.5, 0.5), 0) * C(0.5 * foot, 0, 0)
			during(1.2, function(t)
				local k = smooth(0, 0.12, t) * (1 - smooth(0.45, 1, t))
				Kit.put(bump, turned * C(0, -1.4 + 1.2 * k, 0), V(4.4, size * 1.5, size * 1.8))
			end, function() bump:Destroy() end)
			lumps(spot, 2, 0.45, 15, 0.6)
			Kit.shake(spot, 0.35, 0.12)
		end
	end, c.rise)
end
function Stone.cue.skill(c: any, _: string, at: Vector3)
	if c.rise then c.rise() end
	Stone.swell(c.character, 1.2, 0.3)
	slam(at, 15, 2.4)
	sand(at + up(1), 12, 5.5, 34, 1.2, { SpreadAngle = Vector2.new(14, 14), EmissionDirection = Enum.NormalId.Top, Drag = 3 })
	for i = 1, 6 do -- the floor opens like a flower round the place where he comes out
		local out = around(i / 6 * TAU + 0.3, 1)
		local size = rng:NextNumber(4.2, 5.8)
		local part = Kit.mesh("RockSlab", HIDDEN, size, 1.6, STONE)
		during(1.4, function(t)
			local k = 1 - (1 - math.min(t / 0.13, 1)) ^ 3
			local back = smooth(0.4, 1, t)
			local tilt = 1.05 * k * (1 - 0.75 * back)
			local top = out * math.cos(tilt) + up(math.sin(tilt))
			Kit.put(part, slabAt(at + out * (2.6 + 1.6 * k) + top * size * 0.4 - up(0.4 + 2.4 * back), top, up(math.cos(tilt)) - out * math.sin(tilt)), size)
		end, function() part:Destroy() end)
	end
	Kit.shake(at, 2.8, 0.45)
	Kit.sound(at, "StoneLeap", 1.4, 1)
end

-- Z. The golem ------------------------------------------------------------------------------------------------------------------------------------------------
local SIZE = 3.9
local SHOULDER = 4.9 -- how high its shoulders are over the floor
local SEAT = V(10.5, 0, -4.5)
function Stone.cast.four(c: any)
	local p, root = c.p, c.root :: BasePart
	local time = p.time + 1.4
	local g = { parts = {}, fists = {}, blow = nil :: any, over = nil :: number?, hurt = 0 }
	c.golem = g
	local function part(name: string, size: any, props: any?): any
		local x = { part = Kit.mesh(name, HIDDEN, size, time + 1, props or STONE), size = size, cf = HIDDEN }
		table.insert(g.parts, x)
		return x
	end
	local torso, head, eyes = part("GolemTorso", SIZE), part("GolemHead", SIZE * 1.02), part("GolemEyes", SIZE * 1.02, GLOWS)
	local arms = {}
	for hand = -1, 1, 2 do
		arms[hand] = { upper = part("GolemArm", SIZE), fore = part("GolemFore", SIZE), fist = part("RockFist", SIZE * 0.78), at = nil :: Vector3? }
	end
	local rocks = {}
	for i = 1, 5 do rocks[i] = part("RockLump", rng:NextNumber(2.4, 3.8)) end
	local floor = Kit.ground(root.Position)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local seat = floor + look * SEAT.Z * -1 + look:Cross(up(1)) * SEAT.X -- stands beside him and a little ahead: he himself stays in the picture, and so do the enemies
	slam(seat, 13, 2.4)
	Kit.shake(floor, 1.8, 0.7)
	Kit.sound(root, "StoneGolem", 1.3, 1)
	local cloud = Kit.spot(C(seat), V(7, 0.5, 6), time + 1)
	local dust = Kit.emitter(cloud, { Texture = ID.CloudA, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Rate = 12 * FX.quality, Lifetime = range(0.7, 1.2), Speed = range(1, 4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(70, 70), Rotation = range(0, 360), Size = seq(2, 4.4), Transparency = seq(0.6, 0.78, 1) })
	local skip = Kit.people()
	local born, trail = os.clock(), seat
	local yaw = Kit.yaw(look)
	local lean, turn = 0, 0
	during(time + 0.6, function(_, dt)
		local now = os.clock()
		local s = now - born
		if g.over then return end
		if not root.Parent then return end
		local want = root.CFrame.LookVector * FLAT
		if want.Magnitude > 0.1 then yaw += ((Kit.yaw(want) - yaw + math.pi) % TAU - math.pi) * math.min(dt * 9, 1) end
		local face = A(0, yaw, 0)
		local ground = Kit.ground(root.Position, skip)
		local goal = ground + face * SEAT
		seat = seat:Lerp(goal, math.min(dt * 8, 1))
		cloud.CFrame = C(seat + up(0.3))
		if (seat - trail).Magnitude > 5 then trail = seat crater(seat, 9, 1.3) end
		local rise = 1 - (1 - math.clamp(s / 0.55, 0, 1)) ^ 3
		local breath = 0.12 * math.sin(s * 2.4)
		-- a blow: back, down on the place, back again
		local b = g.blow
		local fists, bent, twist = {}, 0, 0
		for hand = -1, 1, 2 do fists[hand] = seat + face * V(hand * 6.2, 2.4 + breath + 0.25 * math.sin(s * 2.4 + hand), -3.4) end
		if b then
			local t = now - b.born
			local hit = if t < p.late then math.clamp((t - 0.07) / (p.late - 0.07), 0, 1) ^ 2 else 1 - smooth(p.late + 0.12, p.late + 0.42, t)
			local cock = math.sin(math.clamp(t / p.late, 0, 1) * math.pi)
			for hand = -1, 1, 2 do
				if b.hand ~= 0 and b.hand ~= hand then continue end
				local rest = fists[hand]
				local target = b.at + up(1.5) + face * V(if b.hand == 0 then hand * 2 else 0, 0, 0)
				fists[hand] = rest:Lerp(target, hit) + up(cock * (if b.hand == 0 then 9 else 3.5)) + face * V(hand * cock * 1.5, 0, cock * 2.5)
			end
			bent, twist = 0.42 * hit - 0.18 * cock, -b.hand * (0.45 * hit - 0.3 * cock)
			if t > p.late + 0.5 then g.blow = nil end
		end
		lean += (bent - lean) * math.min(dt * 24, 1)
		turn += (twist - turn) * math.min(dt * 24, 1)
		local shake = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * 0.25 * math.max(1 - (now - g.hurt) / 0.25, 0)
		local body = C(seat + up(SHOULDER - 10 * (1 - rise) + breath) + shake) * face * A(0, turn, 0) * A(-lean, 0, 0)
		torso.cf = body
		local nod = body * C(0, 0.42 * SIZE, -0.24 * SIZE) * A(0.05 - lean * 0.5, -turn * 0.7, 0)
		head.cf, eyes.cf = nod, nod
		for hand, arm in arms do
			local a = body * V(hand * 0.98 * SIZE, 0.02 * SIZE, -0.05 * SIZE)
			local e = fists[hand] - up(10 * (1 - rise))
			local way = e - a
			local far = math.max(way.Magnitude, 0.1)
			local one, two = 1.02 * SIZE, 1.1 * SIZE
			local stretch = math.max(far / (one + two) * 1.02, 1)
			one, two = one * stretch, two * stretch
			local x = math.clamp((one * one - two * two + far * far) / (2 * far), -one, one)
			local bow = math.sqrt(math.max(one * one - x * x, 0))
			local pole = face * V(hand * 0.9, -0.55, 0.5) -- the elbows point outwards and back
			pole -= way.Unit * pole:Dot(way.Unit)
			local elbow = a + way.Unit * x + (if pole.Magnitude > 0.05 then pole.Unit else up(-1)) * bow
			arm.upper.cf, arm.upper.size = Kit.upright(a, a - elbow, face * V(0, 0, -1)), V(SIZE, one, SIZE)
			arm.fore.cf, arm.fore.size = Kit.upright(elbow, elbow - e, face * V(0, 0, -1)), V(SIZE, two * 0.95, SIZE)
			arm.fist.cf = Kit.upright(e, elbow - e, face * V(0, 0.2, -1))
		end
		for i, rock in rocks do
			local a = i / 5 * TAU + 0.6
			rock.cf = C(seat + face * V(math.cos(a) * 3.4, -0.3 + 0.15 * math.sin(s * 7 + i), math.sin(a) * 2.6)) * A(i, i * 2 + s * 0.3, 0)
		end
		local clear = if c.own then 0.62 * Kit.covers(seat + up(5), 5) else 0 -- never a wall before his own eyes
		for _, x in g.parts do
			Kit.put(x.part, x.cf, x.size)
			x.part.Transparency = clear
		end
	end, function() for _, x in g.parts do x.part:Destroy() end dust.Enabled = false end)
	function g.fall(broken: boolean)
		if g.over then return end
		g.over = os.clock()
		dust.Enabled = false
		slam(seat, if broken then 15 else 11, 2)
		sand(seat + up(5), 12, 6, 12, 1.3, { box = V(8, 7, 6) })
		Kit.shake(seat, 2, 0.4)
		Kit.sound(seat, if broken then "StoneRam" else "StoneTrap", 1, 0.85)
		for i, x in g.parts do -- it loses what held it together
			local from = x.part.CFrame
			local out = (from.Position - seat) * FLAT
			local way = (if out.Magnitude > 0.1 then out.Unit else around(i, 1)) * rng:NextNumber(3, if broken then 16 else 7) + up(rng:NextNumber(2, if broken then 22 else 8))
			local spin = V(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
			if x == eyes then x.part.Transparency = 1 continue end
			during(1.1, function(t)
				local q = t * 1.1
				local y = math.max(from.Y + way.Y * q - 40 * q * q, seat.Y - 0.5) - 3.5 * smooth(0.6, 1, t)
				x.part.CFrame = C(from.X + way.X * q, y, from.Z + way.Z * q) * from.Rotation * A(spin.X * q, spin.Y * q, spin.Z * q)
			end, function() x.part:Destroy() end)
		end
	end
end
function Stone.cue.four(c: any, what: string, a: any, at: Vector3?)
	local g = c.golem
	if not g or g.over then return end
	if what == "punch" then
		local both = a == Moves.COMBO
		g.blow = { born = os.clock(), at = at, hand = if both then 0 elseif a % 2 == 1 then 1 else -1 }
		Kit.sound(at, "StonePunch", if both then 1.3 else 1, if both then 0.8 else 0.95)
		task.delay(c.p.late, function()
			slam(at :: Vector3, if both then 14 else 9.5, 1.7)
			Kit.shake(at :: Vector3, if both then 2.6 else 1.4, 0.3)
		end)
	elseif what == "crack" then
		g.hurt = os.clock()
		lumps(c.root.Position + up(4), 5, 0.6, 16, 0.8)
		Kit.sound(c.root, "StoneLock", 0.9, 0.8)
	else
		g.fall(a == true)
	end
end

-- B. The weight -------------------------------------------------------------------------------------------------------------------------------------------------
function Stone.cast.five(c: any)
	local p, at, R = c.p, c.at :: Vector3, c.p.radius
	Kit.sound(at, "StonePress", 1.4, 1)
	local life = p.time + 1.6
	local rim, many = {}, if FX.quality < 0.6 then 8 else 13
	for i = 1, many do
		local out = around(i / many * TAU + rng:NextNumber(-0.1, 0.1), 1)
		rim[i] = { out = out, size = V(TAU * R / many * 1.25, rng:NextNumber(4.6, 6.4), 8), part = Kit.mesh("RockSlab", HIDDEN, 1, life, STONE), extra = rng:NextNumber(0.75, 1.25), way = out * rng:NextNumber(2, 7) + up(rng:NextNumber(34, 58)), spin = V(rng:NextNumber(-5, 5), rng:NextNumber(-5, 5), rng:NextNumber(-5, 5)) }
	end
	Kit.mark(at, R, p.time, AMBER)
	local bed = strip(at, c.look, R * 2.2, R * 2.2, ID.Glow, p.time + 0.4, Color3.new(0, 0, 0), 1, 0.05) -- the deeper, the darker
	local list = c.data.list or {}
	local gap = (p.time - 0.5) / math.max(p.steps - 1, 1)
	for n = 1, p.steps do
		task.delay(0.04 + (n - 1) * gap, function()
			crater(at, R * (1.35 + 0.4 * n), life - (n - 1) * gap - 0.5)
			Stone.gust(at, R * (0.75 + 0.15 * n), 0.9)
			for _, target in list do
				local root = Kit.rootOf(target)
				if not root then continue end
				local spot = Kit.ground(root.Position)
				crater(spot, 5.5 + 2 * n, p.time - (n - 1) * gap + 0.4)
				lumps(spot, 4, 0.4, 13, 0.6)
			end
			for i = 1, math.ceil(16 * FX.quality) do -- the air itself is pressed down
				local spot = at + around(rng:NextNumber(0, TAU), R * math.sqrt(rng:NextNumber()))
				local line = Kit.spot(C(spot + up(17)), 0.2, 0.5)
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Parent, b.Parent = line, line
				b.Position = up(rng:NextNumber(5, 10))
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode, beam.TextureSpeed, beam.FaceCamera = a, b, ID.Stream, Enum.TextureMode.Stretch, 0, true
				beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.Color, beam.Width0, beam.Width1, beam.Transparency = 0.1, 0, 1.1, ColorSequence.new(rgb(196, 172, 142)), 0.7, 0.1, seq(0.45, 1)
				beam.Parent = line
				Kit.tween(line, 0.2, { CFrame = C(spot) }, Enum.EasingStyle.Quad)
				task.delay(0.2, function() beam.Enabled = false end)
			end
			Kit.shake(at, 1 + 0.6 * n, 0.3)
		end)
	end
	local born = os.clock()
	during(life - 0.1, function()
		local s = os.clock() - born
		local deep = 0
		for n = 1, p.steps do deep += (1 - (1 - math.clamp((s - 0.04 - (n - 1) * gap) / 0.14, 0, 1)) ^ 3) / p.steps end
		for _, x in rim do
			if s < p.time then
				local tilt = 0.12 + 0.62 * deep * x.extra
				local top = -x.out * math.cos(tilt) + up(math.sin(tilt)) -- the edge that looks at the middle is broken off and stands up
				Kit.put(x.part, slabAt(at + x.out * (R + 1.4) + up(-0.8 + 1.5 * deep * x.extra) + top * 0.6, -top, up(math.cos(tilt)) + x.out * math.sin(tilt)), x.size)
				x.from, x.whole = x.part.CFrame, x.part.Size
			else
				local q = s - p.time
				local pos = x.from.Position + x.way * q - up(48 * q * q)
				x.part.Size = x.whole * (1 - 0.8 * smooth(0, 0.4, q)) -- it breaks up in the air: nothing big flies into anybody's eyes
				x.part.CFrame = C(pos.X, math.max(pos.Y, at.Y - 1.5 * q), pos.Z) * x.from.Rotation * A(x.spin.X * q, x.spin.Y * q, x.spin.Z * q)
			end
		end
	end, function() for _, x in rim do x.part:Destroy() end end)
	task.delay(p.time, function()
		bed.CFrame = HIDDEN
		slam(at, R * 1.5, 1.8)
		sand(at + up(1), 18, 7, 42, 1.4, { box = V(R, 1, R), SpreadAngle = Vector2.new(16, 16), EmissionDirection = Enum.NormalId.Top, Drag = 3 })
		lumps(at + up(0.5), 22, 1.3, 62, 1.5, { spread = 0.35 })
		Kit.shake(at, 3.4, 0.5)
		Kit.sound(at, "StoneThrow", 1.4, 1)
	end)
end

Stone.cast.ult, Stone.cue.ult = module("CanyonFX").bind(Stone)

return Stone
