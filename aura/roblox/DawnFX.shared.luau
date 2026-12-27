-- The light hero on the screen: porcelain with golden seams, a broken halo of splinters behind his head, folded wings of glass that only open in his powers; the prism, the feathers, the three lines,
-- the scales, the stained glass; also his plain blows. No round shapes and no white screens: light is always a sharp edge here. What it does to people is decided by HeroDawn after the same times;
-- the ultimate is in DuskFX. Shapes: src/dawn_meshes.py, pictures: src/dawn_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit = module("HeroKit")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, GOLD = Color3.new(1, 1, 1), rgb(255, 238, 200), rgb(255, 184, 74)
local HOT = colors(WHITE, PALE, GOLD)
local GLASS = { rgb(255, 84, 84), rgb(255, 150, 58), rgb(255, 212, 78), rgb(84, 214, 128), rgb(66, 190, 232), rgb(92, 116, 255), rgb(186, 96, 246) } -- the seven colours, as in the feathers and the windows
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local Dawn = { cast = {}, cue = {}, GLASS = GLASS }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end
local function flat(way: Vector3, other: Vector3): Vector3
	way *= FLAT
	return if way.Magnitude > 0.05 then way.Unit else other
end

-- What all of it is made of ----------------------------------------------------------------------------------------------------------
-- A ray with sharp edges between two places that may move. more: bright, clear, z
function Dawn.beam(width: number, color: Color3, life: number, more: { [string]: any }?): any
	local m = more or {}
	local holder = Kit.spot(HIDDEN, 0.2, life)
	local x, y = Instance.new("Attachment"), Instance.new("Attachment")
	x.Parent, y.Parent = holder, holder
	local beams = {}
	for i, layer in { { color, 1, m.bright or 2.4 }, { WHITE:Lerp(color, 0.25), 0.34, 2.6 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = x, y
		beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = ID.DawnRay, Enum.TextureMode.Stretch, 1, 0
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset = true, 0.75, 0, layer[3] :: number, (m.z or 0.2) + i * 0.1
		beam.Color, beam.Transparency = ColorSequence.new(layer[1] :: Color3), NumberSequence.new(m.clear or 0)
		beam.Parent = holder
		beams[i] = { beam = beam, wide = width * (layer[2] :: number) }
	end
	local r = { holder = holder }
	function r.set(a: Vector3, b: Vector3, k: number?) -- k: how wide it is now
		if not holder.Parent then return end
		holder.CFrame = C(a)
		x.WorldPosition, y.WorldPosition = a, b
		for _, layer in beams do
			local wide = layer.wide * (k or 1)
			layer.beam.Width0, layer.beam.Width1 = wide, wide
		end
	end
	return r
end
-- One that shoots from a to b, stays a moment and gets thin. `goal`: a part it stays on. more: also grow (seconds)
function Dawn.ray(a: Vector3, b: Vector3, width: number, color: Color3, life: number, more: { [string]: any }?, goal: BasePart?)
	local r = Dawn.beam(width, color, life + 0.05, more)
	local grow = (if more then more.grow else nil) or 0.06
	during(life, function(t)
		local now = t * life
		if goal and goal.Parent then b = goal.Position end
		r.set(a, a:Lerp(b, math.min(now / grow, 1)), (1 + 0.8 * math.exp(-now * 22)) * (1 - smooth(0.35, 1, t)))
	end)
	return r
end
local ray = Dawn.ray
-- Pieces of coloured glass that fly apart. more: way (they all go there), colors, spread, up
function Dawn.shards(at: Vector3, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	local m = more or {}
	local paints = m.colors or GLASS
	local first = rng:NextInteger(1, #paints)
	for i = 0, math.min(2, #paints - 1) do -- the small ones are pictures
		local paint = paints[(first + i * 2) % #paints + 1]
		Kit.burst(Kit.spot(if m.way then CFrame.lookAlong(at, m.way) else C(at), m.box or 0.6, life + 0.2), math.max(math.ceil(count * 1.4 * FX.quality), 1), {
			Texture = ID.DawnChip, Color = colors(WHITE:Lerp(paint, 0.55), paint), LightEmission = 0.35, LightInfluence = 0, Brightness = 1.7, Lifetime = range(life * 0.5, life), Speed = range(speed * 0.4, speed), Drag = 1.5,
			SpreadAngle = if m.way then Vector2.new(m.spread or 24, m.spread or 24) else Vector2.new(180, 180), EmissionDirection = Enum.NormalId.Front, Rotation = range(0, 360), RotSpeed = range(-500, 500),
			Acceleration = up(-28), Size = seq(size * 0.75, size * 0.6, 0), Transparency = seq(0, 0.1, 0.5),
		})
	end
	for i = 1, math.max(math.floor(count * 0.6 * FX.quality), 1) do
		local paint = paints[(first + i) % #paints + 1]
		local part = Kit.mesh("DawnChip", HIDDEN, 0.1, life + 0.1, { TextureID = "", Color = paint, Material = Enum.Material.Neon, Transparency = 0.18 })
		local out = if m.way then (m.way * (0.7 + rng:NextNumber(0, 0.6)) + V(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1), rng:NextNumber(-1, 1)) * math.tan(math.rad(m.spread or 24))) * speed else around(rng:NextNumber(0, TAU), speed * rng:NextNumber(0.3, 0.8), speed * rng:NextNumber(0.3, 0.9))
		local turn, scale = A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), size * rng:NextNumber(0.6, 1.4)
		local floor = m.floor
		during(life, function(t)
			local now = t * life
			local p = at + out * now * (1 - 0.35 * t) + up(-26 * now * now)
			if floor and p.Y < floor + 0.15 then p = V(p.X, floor + 0.15, p.Z) end
			Kit.put(part, C(p) * turn * A(now * 9, now * 6 + i, 0), scale * (1 - smooth(0.7, 1, t)) + 0.01)
		end, function() part:Destroy() end)
	end
end
local shards = Dawn.shards
function Dawn.spark(at: Vector3, count: number, speed: number, more: { [string]: any }?) -- short straight splinters of light
	Kit.sparks(at, math.ceil(count * FX.quality), speed, 0.42, 0.35, HOT, Kit.with({ Brightness = 2.4 }, more))
end
function Dawn.crack(at: Vector3, size: number, life: number) -- gold runs through the floor as through a mended cup
	Kit.floor(at, ID.DawnCrack, size * 0.5, size, 0.07, life, GOLD, { bright = 1.5, high = 0.1 + rng:NextNumber(0, 0.03), close = false })
end
-- A line on the floor. Gives back the part and the picture.
function Dawn.seam(a: Vector3, b: Vector3, wide: number, life: number, color: Color3, bright: number, high: number?): (Part, Decal)
	local way = flat(b - a, -Vector3.zAxis)
	local part = FX.anchor(CFrame.lookAlong((a + b) / 2 + up(high or 0.12), way), V(wide, 0.05, math.max(((b - a) * FLAT).Magnitude, 0.2)), life)
	local decal = Instance.new("Decal")
	decal.Face, decal.Texture, decal.Color3 = Enum.NormalId.Top, ID.DawnSeam, Color3.new(color.R * bright, color.G * bright, color.B * bright)
	decal.Parent = part
	return part, decal
end

-- What he wears ---------------------------------------------------------------------------------------------------------------------------
local states: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Dawn.wings(character: Model, open: number, time: number) -- they spread for a while
	local s = states[character]
	if not s then return end
	local mark = os.clock()
	s.goal, s.mark = open, mark
	task.delay(time, function() if s.mark == mark then s.goal = 0 end end)
end
function Dawn.plumes(character: Model, on: boolean) -- the feathers are away
	local s = states[character]
	if s then s.full = if on then 1 else 0 end
end
local FEATHERS = 5
-- Where a feather of the wings is. side: 1 right, -1 left; i: 1 the uppermost
local function feather(chest: CFrame, mid: number, side: number, i: number, open: number, sway: number): (CFrame, number)
	local k = (i - 1) / (FEATHERS - 1)
	local shut, wide = math.rad(174 - 13 * k), math.rad(38 + 92 * k)
	local angle = shut + (wide - shut) * open + sway * (0.03 + 0.05 * open) * (1 + k)
	local long = (2.7 - 0.55 * k) * (1 + 0.62 * open)
	return chest * C(side * (0.34 + 0.16 * k * (1 - open)), 0.5 + mid - 0.12 * k, 0.62 + 0.07 * i) * A(0, -side * (0.12 + 0.36 * open), 0) * A(0, 0, -side * angle), long
end
Dawn.aura = Kit.aura("light", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local state = { open = 0, goal = 0, full = 1, much = 1 } :: any
	states[character] = state
	local function limb(...: string): BasePart
		for _, name in { ... } do
			local found = character:FindFirstChild(name)
			if found and found:IsA("BasePart") then return found end
		end
		return root
	end
	local chest = limb("UpperTorso", "Torso")
	local old = chest.Name == "Torso" -- a body of six parts
	local mid = if old then 0 else -0.2
	local head = limb("Head")
	local plate = keep(Kit.mesh("DawnPlate", HIDDEN, 0.1, 1e6))
	local arms = { limb("RightLowerArm", "Right Arm"), limb("LeftLowerArm", "Left Arm") }
	local shoulders = { limb("RightUpperArm", "Right Arm"), limb("LeftUpperArm", "Left Arm") }
	local cuffs, caps, plumes = {}, {}, {}
	for i = 1, 2 do
		cuffs[i], caps[i] = keep(Kit.mesh("DawnBracer", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("DawnPauldron", HIDDEN, 0.1, 1e6))
		for n = 1, FEATHERS do plumes[(i - 1) * FEATHERS + n] = keep(Kit.mesh(if (n + i) % 2 == 0 then "DawnFeatherA" else "DawnFeatherB", HIDDEN, 0.1, 1e6, { Transparency = 0.12 })) end
	end
	-- the halo: once a ring, now seven splinters that never quite find together
	local HALO = { { -78, 0.62, 0.1 }, { -50, 0.9, 0 }, { -21, 0.7, 0.16 }, { 4, 1.15, 0 }, { 33, 0.6, 0.2 }, { 55, 0.95, 0.04 }, { 84, 0.55, 0.14 } }
	local halo = {}
	for i = 1, #HALO do halo[i] = keep(Kit.mesh("DawnSplinter", HIDDEN, 0.1, 1e6, { TextureID = "", Color = rgb(255, 198, 104), Material = Enum.Material.Neon })) end
	local dust = Kit.carrier(keep, V(2.4, 3.6, 1.6))
	Kit.emitter(dust, { Texture = ID.DawnChip, Color = colors(PALE, GOLD), LightEmission = 0.6, LightInfluence = 0, Brightness = 1.6, Rate = 5 * FX.quality, Lifetime = range(0.9, 1.6), Speed = range(0.2, 0.8), Acceleration = up(1), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-90, 90), Size = seq(0, 0.2, 0.14, 0) })
	local foot, last = 1, root.Position
	return function(dt, t)
		state.open += (state.goal - state.open) * math.min(dt * 11, 1)
		state.much += (state.full - state.much) * math.min(dt * 14, 1)
		local arrive = 1 - smooth(0, 0.6, t) -- the pieces come flying and close round him
		local grow = 0.3 + 0.7 * smooth(0.05, 0.5, t)
		Kit.put(plate, chest.CFrame * C(0, 0.04 + mid * 0.2, -4 * arrive), V(1.02 * chest.Size.X / 2, chest.Size.Y / 1.72, 1.04 * chest.Size.Z) * grow)
		for i = 1, 2 do
			local side = if i == 1 then 1 else -1
			local low = if arms[i].Name == "Right Arm" or arms[i].Name == "Left Arm" then -0.42 else -0.06
			Kit.put(cuffs[i], arms[i].CFrame * C(side * 3 * arrive, low, 0) * A(0, -side * math.pi / 2, 0), V(0.55, 0.5, 0.55) * grow)
			Kit.put(caps[i], shoulders[i].CFrame * C(side * (0.02 + 3 * arrive), if old then 0.5 else 0.32, 0) * A(0, -side * math.pi / 2, 0) * A(-0.14, 0, 0), V(0.8, 0.66, 0.84) * grow)
			for n = 1, FEATHERS do
				local cf, long = feather(chest.CFrame, mid, side, n, state.open, math.sin(t * 1.7 + n * 0.5))
				local size = long * grow * math.max(state.much, 0.001)
				Kit.put(plumes[(i - 1) * FEATHERS + n], cf, V(size * 1.25, size, size))
			end
		end
		for i, h in HALO do
			local turn = math.rad(h[1]) + 0.05 * math.sin(t * 0.8 + i * 1.7)
			local out = 0.98 + h[3] + 0.07 * math.sin(t * 1.3 + i * 2.1) + 3 * arrive + 0.35 * state.open
			Kit.put(halo[i], head.CFrame * C(0, 0.02, 0.62) * A(-0.12, 0, 0) * A(0, 0, -turn) * C(0, out, 0), V(0.9, h[2], 0.9) * grow)
		end
		dust.CFrame = root.CFrame
		if ((root.Position - last) * FLAT).Magnitude > 5.2 then -- a step leaves a mended crack
			last, foot = root.Position, -foot
			local at = V(root.Position.X, root.Position.Y - 2.95, root.Position.Z) + root.CFrame.RightVector * 0.6 * foot
			if math.abs(Kit.ground(root.Position).Y - at.Y) < 0.6 then Kit.floor(at, ID.DawnCrack, 1, 2.4, 0.06, 0.8, GOLD, { bright = 1.1, high = 0.12 }) end
		end
	end
end)

-- A window: a frame and coloured glass in it. set(where it stands, size), show(how clear the glass is), crack(0..1), drop()
local function window(life: number): any
	local frame, glass = Kit.mesh("DawnFrame", HIDDEN, 0.1, life), Kit.mesh("DawnGlass", HIDDEN, 0.1, life, { Transparency = 0.3, Material = Enum.Material.Neon, Color = rgb(150, 150, 150) })
	local torn = FX.anchor(HIDDEN, V(1, 1, 0.1), life)
	local cracks = {}
	for i, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Color3, d.Transparency, d.Parent = face, ID.DawnCrack, PALE, 1, torn
		cracks[i] = d
	end
	local w = { cf = HIDDEN, size = Vector3.one }
	function w.set(cf: CFrame, size: Vector3)
		w.cf, w.size = cf, size
		Kit.put(frame, cf, size)
		Kit.put(glass, cf, size)
		torn.CFrame, torn.Size = cf * C(0, 0.75 * size.Y, 0), V(0.98 * size.X, 1.4 * size.Y, 0.12)
	end
	function w.crack(k: number) for _, d in cracks do d.Transparency = 1 - k end end
	function w.drop() -- the glass is gone, the frame falls to dust
		glass:Destroy()
		torn:Destroy()
		Kit.tween(frame, 0.45, { Transparency = 1 })
	end
	return w
end

function Dawn.entrance(character: Model, root: BasePart) -- a church window grows out of the floor, he breaks through it
	local floor = Kit.ground(root.Position)
	local look = flat(root.CFrame.LookVector, -Vector3.zAxis)
	local w = window(1.6)
	Kit.sound(root, "DawnGlint", 0.8, 1)
	ray(floor + up(46), floor, 2.4, PALE, 0.5, { bright = 1.8 })
	during(0.55, function(t) w.set(CFrame.lookAlong(floor + look * 2.6 - up(6 * (1 - smooth(0, 0.5, t))), look), V(4.4, 3.8, 4.4)) end, function()
		w.drop()
		shards(floor + look * 2.6 + up(3.4), 16, 0.8, 30, 1, { way = look, spread = 34, box = V(3.6, 4, 0.2), floor = floor.Y })
		Dawn.crack(floor + look * 2, 12, 1.6)
		Dawn.wings(character, 1, 0.7)
		Kit.shake(floor, 1.6, 0.3)
		Kit.sound(root, "DawnShatter", 1, 1)
	end)
end

function Dawn.charge(character: Model, root: BasePart, slot: string, time: number)
	if slot == "ult" or slot == "skill" then return end
	Kit.sound(root, "DawnGlint", 0.7, if slot == "four" then 0.7 else 1.1)
	if slot == "rain" then Dawn.wings(character, 1, time + 0.9) end
	local limbs = Kit.limbs(character)
	for i = 1, 5 do -- splinters of light run together in his hand
		task.delay(time * 0.6 * (i - 1) / 5, function()
			if not root.Parent then return end
			local hand = Kit.palm(limbs.right)
			ray(hand + around(i * 2.3, rng:NextNumber(2, 3.4), rng:NextNumber(-1.4, 2)), hand, 0.3, if i % 2 == 0 then GOLD else GLASS[rng:NextInteger(1, 7)], 0.16, { grow = 0.12 })
		end)
	end
end

function Dawn.swing(root: BasePart, index: number)
	Kit.slashes(root, index, rgb(255, 206, 124), 0.8)
	Kit.sound(root, "Whoosh", 0.6, 1.1 + index * 0.08)
end
function Dawn.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then return end
	look = look.Unit
	local fist = root.Position + look * 2 + up(0.6)
	if index < 4 then
		for i = -1, 1 do
			local way = (CFrame.Angles(0, i * 0.2, 0) * look + up((if index == 3 then 0.5 else 0) + i * (if index == 2 then -0.12 else 0.12))).Unit
			ray(fist, fist + way * (6.5 - math.abs(i)), 0.55, if i == 0 then PALE else GLASS[(index * 2 + i * 2) % 7 + 1], 0.2, { grow = 0.05 })
		end
		shards(fist + look * 4, 4, 0.45, 20, 0.5, { way = look, spread = 40 })
		Kit.sound(root, "DawnHit", if index == 3 then 0.8 else 0.55, 1 + index * 0.06)
	else -- a sword of light comes down into the floor
		local at = Kit.ground(root.Position + look * 6.5)
		local sword = Kit.mesh("DawnSword", HIDDEN, 0.1, 0.8, { TextureID = "", Color = rgb(255, 214, 134), Material = Enum.Material.Neon })
		during(0.7, function(t)
			local down = math.min(t / 0.1, 1)
			Kit.put(sword, CFrame.lookAlong(at + up(8.4 + 9 * (1 - down) - 1.4 * down), look) * A(math.pi, 0, 0) * A(0, 0, 0.12), V(7 * (1 - smooth(0.4, 1, t)) + 0.01, 7.4, 7))
		end, function() sword:Destroy() end)
		Dawn.crack(at, 13, 1.4)
		shards(at + up(0.6), 10, 0.7, 26, 0.9, { floor = at.Y })
		for i = 1, 5 do ray(at + up(0.3), at + around(i / 5 * TAU + 0.3, 8, 0.4), 0.5, GLASS[i], 0.3) end
		Kit.light(at + up(3), GOLD, 18, 2.2, 0.35)
		Kit.shake(at, 1.8, 0.3)
		Kit.sound(root, "DawnDrop", 0.8, 1.2)
	end
end

-- R. The prism --------------------------------------------------------------------------------------------------------------------------------
function Dawn.cast.wave(c: any)
	local p = c.p
	local at, list = c.data.prism :: Vector3, c.data.list :: { any }
	local limbs = Kit.limbs(c.character)
	local side = c.look:Cross(up(1))
	local life = p.split + p.count * p.gap + 0.55
	local prism = Kit.mesh("DawnPrism", HIDDEN, 0.1, life + 0.2, { Transparency = 0.14 })
	local face = CFrame.lookAlong(at, c.look)
	local pure = Dawn.beam(0.95, rgb(255, 236, 206), life + 0.1, { bright = 2 })
	Dawn.wings(c.character, 0.55, life * 0.8)
	Kit.sound(c.root, "DawnRay", 1, 0.8)
	during(life, function(t)
		local now = t * life
		local hit = math.exp(-math.max(now - p.split, 0) * 9) * (if now > p.split then 1 else 0)
		local size = 3.1 * smooth(0, 0.12, now) * (1 - smooth(life - 0.16, life, now)) + 0.01
		Kit.put(prism, face * A(0, 0.5 + now * 2.2, 0) * A(0.16, 0, 0.12), size * (1 + 0.12 * hit))
		local hand = Kit.palm(limbs.right)
		pure.set(hand, hand:Lerp(at, smooth(p.split - 0.12, p.split, now)), if now < p.split - 0.12 then 0 else (1 + 0.6 * hit) * (1 - smooth(life - 0.35, life - 0.1, now)))
	end, function()
		prism:Destroy()
		shards(at, 6, 0.5, 16, 0.6)
	end)
	for i = 1, p.count do
		task.delay(p.split + (i - 1) * p.gap, function()
			local goal = list[i]
			local root = if typeof(goal) == "Instance" then Kit.rootOf(goal) else nil
			local spot = if root then root.Position elseif typeof(goal) == "Vector3" then goal else at + c.look * 20
			local from = at + side * (i - 4) * 0.16 + up((4 - i) * 0.12)
			local paint = GLASS[i]
			-- it bends once on its way: first out of the prism like a fan, then to him
			local knee = from:Lerp(spot, 0.34) + side * (i - 4) * 1.7 + up(1.6 - math.abs(i - 4) * 0.3)
			ray(from, knee, 0.8, paint, 0.42, { grow = 0.03 })
			task.delay(0.03, function()
				ray(knee, spot, 0.8, paint, 0.4, { grow = 0.05 }, root)
				task.delay(0.05, function()
					shards(spot, 4, 0.5, 18, 0.55, { colors = { paint } })
					Dawn.spark(spot, 5, 22)
					local floor = Kit.ground(spot)
					Kit.floor(floor, ID.DawnCrack, 1.5, 4.4, 0.06, 0.9, paint, { bright = 1.3 })
					if i == 1 or i == 4 or i == p.count then Kit.shake(spot, 0.6, 0.15) end
				end)
			end)
			Kit.sound(at, "DawnHit", 0.5, 0.8 + i * 0.09)
		end)
	end
end

-- T. The feathers -----------------------------------------------------------------------------------------------------------------------------------
function Dawn.cast.rain(c: any)
	local p = c.p
	local spots = c.data.spots :: { Vector3 }
	local root = c.root :: BasePart
	local s = { list = {}, over = false } :: any
	c.fan = s
	Kit.sound(root, "DawnWing", 1.1, 1)
	Dawn.wings(c.character, 1, 0.8)
	task.delay(0.05, Dawn.plumes, c.character, false)
	local from = root.Position + up(1.2)
	for i, spot in spots do
		local way = (spot + up(0.8) - from).Unit
		local part = Kit.mesh(if i % 2 == 0 then "DawnFeatherA" else "DawnFeatherB", HIDDEN, 0.1, p.time + p.stay + 1.6, { Transparency = 0.06 })
		local one = { part = part, spot = spot, way = way, late = (i % 3) * 0.03, stand = CFrame.identity } :: any
		s.list[i] = one
		local paint = GLASS[(i - 1) % 7 + 1]
		local size = V(4.4, 3.9, 4)
		-- where it stands afterwards: point down, leaning towards him
		one.stand = CFrame.lookAlong(spot + up(3), flat(way, c.look)) * A(math.pi - 0.36, 0, 0) * A(0, i * 1.3, 0)
		one.size = size
		local time = p.time - one.late
		task.delay(one.late, function()
			ray(from, spot + up(0.7), 0.42, paint, time + 0.12, { grow = time * 0.9, clear = 0.25 })
			during(time, function(t)
				local at = from:Lerp(spot + up(0.8), t)
				Kit.put(part, Kit.upright(at - way * 3, way, up(1)) * A(0, t * 9 + i, 0), size * math.min(0.4 + t * 2, 1))
			end, function()
				if s.over then return end
				Kit.put(part, one.stand, size)
				Dawn.crack(spot, 3.4, p.stay * 0.5)
				shards(spot + up(0.3), 2, 0.35, 12, 0.4, { colors = { paint } })
				local born = os.clock()
				local turn = i * 1.7
				during(p.stay + 1, function() -- it still trembles, now and then light runs over it
					if s.over or not part.Parent then return end
					local now = os.clock() - born
					Kit.put(part, one.stand * A(0.14 * math.exp(-now * 6) * math.sin(now * 46), 0, 0), size)
					part.Transparency = 0.06 + 0.12 * math.max(math.sin(now * 3 + turn), 0)
				end)
			end)
		end)
	end
	task.delay(p.time, function()
		Kit.sound(c.at, "DawnGlass", 0.8, 1.2)
		Kit.shake(root.Position + c.look * 14, 0.8, 0.2)
	end)
end
function Dawn.cue.rain(c: any, what: string)
	local s, p = c.fan, c.p
	if not s or s.over then return end
	s.over = true
	if what == "out" then
		for i, one in s.list do
			shards(one.spot + up(1.4), 3, 0.5, 10, 0.6, { colors = { GLASS[(i - 1) % 7 + 1] }, floor = one.spot.Y })
			one.part:Destroy()
		end
		Kit.sound(c.at, "DawnGlass", 0.6, 1)
		Dawn.plumes(c.character, true)
		return
	end
	local root = c.root :: BasePart
	Kit.sound(root, "DawnRecall", 1.2, 1)
	Dawn.wings(c.character, 1, p.fly + 0.55)
	for i, one in s.list do
		local start = one.part.CFrame.Position
		local paint = GLASS[(i - 1) % 7 + 1]
		local r = Dawn.beam(0.5, paint, p.fly + 0.4, { clear = 0.15 })
		during(p.fly + 0.24, function(t)
			local now = t * (p.fly + 0.24)
			local k = math.min(now / p.fly, 1) ^ 1.7
			local home = root.Position + up(1.2)
			local at = start:Lerp(home, k)
			local way = home - start
			way = if way.Magnitude > 0.5 then way.Unit else up(1)
			if k < 1 then
				Kit.put(one.part, Kit.upright(at - way * 2, way, up(1)) * A(0, now * 22 + i, 0), one.size)
				r.set(at - way * math.min((at - start).Magnitude, 9), at, 1)
			else
				one.part.Transparency = 1
				r.set(at - way * 9 * (1 - (now - p.fly) / 0.24), at, 1 - (now - p.fly) / 0.24)
			end
		end, function() one.part:Destroy() end)
	end
	task.delay(p.fly, function()
		Dawn.plumes(c.character, true)
		if not root.Parent then return end
		Dawn.spark(root.Position + up(0.6), 14, 26)
		Kit.sound(root, "DawnGlint", 0.9, 1.3)
	end)
end

-- G. The three lines --------------------------------------------------------------------------------------------------------------------------------------
function Dawn.cast.skill(c: any) c.figure = { lines = {}, points = {} } end
function Dawn.cue.skill(c: any, what: string, a: any, b: any)
	local s, p = c.figure, c.p
	if not s then return end
	if what == "line" then
		local from, to = a :: Vector3, b :: Vector3
		local n = #s.lines + 1
		local x, y = Kit.ground(from), Kit.ground(to)
		local way = flat(y - x, c.look)
		local life = p.stay * 3 + 1.4
		local paint = ({ GLASS[2], GLASS[5], GLASS[7] })[n] or GOLD
		local part, decal = Dawn.seam(x - way * 1.5, y + way * 1.5, 2.6, life, GOLD, 1.7, 0.12 + n * 0.012)
		local edge = Dawn.beam(0.8, paint, life, { bright = 2 })
		local over = os.clock()
		s.lines[n] = { part = part, decal = decal, edge = edge, from = x, to = y }
		Kit.sound(c.root, "DawnDash", 1, 0.9 + n * 0.12)
		if FX.quality >= 0.6 then FX.afterimage(c.character, paint) end
		ray(from, to + way * 2, 2.6, PALE, 0.34, { grow = p.time })
		Dawn.wings(c.character, 0.8, 0.45)
		during(life - 0.1, function(_, _)
			if s.done then return end
			local now = os.clock() - over
			local k = math.min(now / p.time, 1)
			edge.set(x + up(0.35), x:Lerp(y, k) + up(0.35), 1 + 0.25 * math.sin(now * 17 + n))
		end)
		task.delay(p.time, function()
			shards(to, 5, 0.5, 18, 0.5, { way = way, spread = 40 })
			Kit.shake(to, 0.9, 0.18)
			for i = 1, 3 do -- little flames of light along it
				if s.done then return end
				Kit.burst(Kit.spot(CFrame.lookAlong((x + y) / 2 + up(0.3), way), V(0.4, 0.2, (y - x).Magnitude), 1.2), math.ceil(7 * FX.quality), {
					Texture = ID.DawnChip, Color = colors(PALE, GOLD), LightEmission = 0.7, LightInfluence = 0, Brightness = 2, Lifetime = range(0.4, 0.9), Speed = range(1.5, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12), Rotation = range(0, 360), Size = seq(0.45, 0.25, 0),
				})
				task.wait(0.6)
			end
		end)
		return
	end
	s.done = true
	local function clean(time: number)
		for _, line in s.lines do
			Kit.tween(line.decal, time, { Transparency = 1 })
			line.edge.holder:Destroy()
		end
	end
	if what == "out" then
		clean(0.4)
		return
	end
	-- everything between the lines stands up in coloured light
	local hull, middle = a :: { Vector3 }, b :: Vector3
	clean(0.9)
	Kit.sound(middle, "DawnFlare", 1.6, 1)
	Kit.shake(middle, 3.4, 0.5)
	Kit.light(middle + up(5), GOLD, 34, 3, 0.6)
	local HIGH = 9
	for i, from in hull do -- walls of stained glass along the edges
		local to = hull[i % #hull + 1]
		local x, y = Kit.ground(from), Kit.ground(to)
		local far = ((y - x) * FLAT).Magnitude
		if far < 2 then continue end
		local face = CFrame.lookAlong((x + y) / 2, flat(y - x, c.look):Cross(up(1)))
		local many = math.clamp(math.floor(far / 4), 2, if FX.quality < 0.6 then 3 else 5)
		local panes = {}
		for n = 1, many do
			panes[n] = { part = FX.anchor(HIDDEN, V(1, 1, 0.1), 1), tall = HIGH * rng:NextNumber(0.55, 1), late = rng:NextNumber(0, 0.12), off = ((n - 0.5) / many - 0.5) * far }
			panes[n].part.Material, panes[n].part.Color, panes[n].part.Transparency = Enum.Material.Neon, GLASS[(i * 3 + n * 2) % 7 + 1], 0.35
		end
		during(0.85, function(t)
			for _, pane in panes do
				local tall = pane.tall * (1 - (1 - math.clamp((t - pane.late) / 0.18, 0, 1)) ^ 3) + 0.05
				pane.part.Size, pane.part.CFrame = V(far / many - 0.12, tall, 0.1), face * C(pane.off, tall / 2, 0)
				pane.part.Transparency = 0.35 + 0.65 * smooth(0.4, 1, t)
			end
		end)
		ray(x + up(0.4), y + up(0.4), 2.2, PALE, 0.55)
	end
	for i = 1, math.ceil(20 * FX.quality) do -- spears of glass out of the floor inside
		local one, two = hull[rng:NextInteger(1, #hull)], hull[rng:NextInteger(1, #hull)]
		local spot = one:Lerp(two, rng:NextNumber()):Lerp(middle, rng:NextNumber(0.15, 0.95))
		spot = V(spot.X, middle.Y, spot.Z)
		local paint = GLASS[i % 7 + 1]
		local tall = rng:NextNumber(3.5, 8)
		local part = Kit.mesh("DawnSplinter", HIDDEN, 0.1, 1.1, { TextureID = "", Color = paint, Material = Enum.Material.Neon, Transparency = 0.12 })
		local cf = C(spot) * A(rng:NextNumber(-0.3, 0.3), i, rng:NextNumber(-0.3, 0.3))
		task.delay(rng:NextNumber(0, 0.09), during, 0.8, function(t)
			local k = 1 - (1 - math.min(t / 0.14, 1)) ^ 3
			Kit.put(part, cf * C(0, tall * (k * 0.5 - 0.1), 0), V(3.4 * (1 - smooth(0.45, 1, t)) + 0.01, tall * k + 0.01, 3.4 * (1 - smooth(0.45, 1, t)) + 0.01))
		end, function() part:Destroy() end)
	end
	shards(middle + up(1), 14, 0.8, 34, 1, { floor = middle.Y })
	Dawn.crack(middle, 18, 1.6)
end

-- Z. The scales ----------------------------------------------------------------------------------------------------------------------------------------------
function Dawn.cast.four(c: any)
	local p = c.p
	local root = Kit.rootOf(c.data.target)
	if not root then -- nobody there: they only shimmer and are gone
		Dawn.spark(c.at + up(3), 10, 16)
		return
	end
	local life = p.time + 2.2
	local post, beam = Kit.mesh("DawnPost", HIDDEN, 0.1, life), Kit.mesh("DawnBeam", HIDDEN, 0.1, life)
	local pans = { Kit.mesh("DawnPan", HIDDEN, 0.1, life), Kit.mesh("DawnPan", HIDDEN, 0.1, life) }
	local s = { weight = 0, shown = 0, tilt = 0, kick = 0, root = root } :: any
	c.scales = s
	local side = c.look:Cross(up(1))
	Kit.mark(root, 6, p.time, GOLD, PALE)
	local born, seat = os.clock(), root.Position
	local load = Kit.spot(HIDDEN, V(2, 0.3, 2), life) -- what lies in the pan: light that gets more and more
	local glow = Kit.emitter(load, { Texture = ID.DawnChip, Color = HOT, LightEmission = 0.7, LightInfluence = 0, Brightness = 2.2, Rate = 0, Lifetime = range(0.5, 0.9), Speed = range(0.5, 2.5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Rotation = range(0, 360), Size = seq(0.6, 0.4, 0) })
	local pillar = Dawn.beam(3.2, GOLD, life, { bright = 1.5, clear = 0.45 }) -- the light that presses down on him: the heavier the pan, the wider
	local pile = {}
	for i = 1, 7 do pile[i] = Kit.mesh("DawnChip", HIDDEN, 0.1, life, { TextureID = "", Color = if i % 2 == 0 then GOLD else GLASS[i], Material = Enum.Material.Neon, Transparency = 0.1 }) end
	local HANG, ARM = 9.6, 3.6
	Kit.sound(root, "DawnScale", 1.1, 1)
	Dawn.wings(c.character, 0.6, 0.6)
	local thread = Dawn.beam(0.5, GOLD, life, { bright = 1.9, clear = 0.15 }) -- from him to the pan: his blows go in there
	function s.pan(): Vector3 return pans[1].Position end
	during(life - 0.1, function(_, dt)
		local now = os.clock() - born
		if root.Parent then seat = seat:Lerp(root.Position, math.min(dt * 12, 1)) end
		s.shown += (s.weight - s.shown) * math.min(dt * 7, 1)
		s.kick *= math.exp(-dt * 7)
		s.tilt += ((0.05 + 0.3 * s.shown) - s.tilt) * math.min(dt * 5, 1)
		local fell = if s.fall then os.clock() - s.fall else -1
		local come = 1 - (1 - math.min(now / 0.3, 1)) ^ 3
		local gone = if s.out then smooth(0, 0.4, os.clock() - s.out) else 0
		local tilt = if fell >= 0 then -0.5 * math.min(fell / 0.2, 1) else s.tilt + 0.05 * math.sin(now * 2.6) + s.kick * 0.18 * math.sin(now * 34)
		local grow = (0.4 + 0.6 * come) * (1 - gone) + 0.001
		local face = CFrame.lookAlong(seat + side * ARM + up(HANG + 14 * (1 - come) + 5 * gone), c.look) -- the pan with the weight hangs right over his head
		Kit.put(post, face, V(7, 5.4, 7) * grow)
		Kit.put(beam, face * A(0, 0, tilt), V(ARM * 2.1, 6, 7) * grow)
		for i, part in pans do
			local hand = if i == 1 then -1 else 1
			local tip = face * A(0, 0, tilt) * C(hand * ARM * grow, 0, 0)
			if i == 1 and fell >= 0 then continue end
			local at = CFrame.lookAlong(tip.Position, c.look) * A(0, 0, 0.1 * math.sin(now * 2.2 + i))
			Kit.put(part, at, V(3.7, 3.1, 3.7) * grow)
			if i == 1 then
				local dish = at * C(0, -3.05 * grow, 0)
				load.CFrame = dish
				for n, chip in pile do
					local k = math.clamp(s.shown * 7.5 - n + 1, 0, 1) * grow
					Kit.put(chip, dish * C(math.cos(n * 2.4) * 0.8, 0.15 + n * 0.1, math.sin(n * 2.4) * 0.8) * A(n, n * 2, 0), 0.95 * k + 0.001)
				end
				local eye = Kit.palm(Kit.limbs(c.character).right)
				thread.set(eye, dish.Position, if c.root.Parent then (0.4 + 1.4 * s.kick) * (1 - gone) else 0)
			end
		end
		pillar.set(seat + up(HANG - 2), Kit.ground(seat, Kit.people()) + up(0.1), if fell >= 0 or not root.Parent then 0 else (0.35 + 0.9 * s.shown + 0.5 * s.kick) * come * (1 - gone))
		glow.Rate = if fell >= 0 or s.out then 0 else 26 * s.shown * FX.quality
	end, function()
		pillar.holder:Destroy()
		for _, part in { post, beam, pans[1], pans[2] } do part:Destroy() end
	end)
	s.pans, s.pile, s.thread = pans, pile, thread
end
function Dawn.cue.four(c: any, what: string, k: number?)
	local s, p = c.scales, c.p
	if not s then return end
	if what == "weight" then
		s.weight, s.kick = k or 0, 1
		if s.root.Parent then
			ray(s.root.Position, s.pan() - up(2.6), 0.55, GOLD, 0.22)
			Kit.sound(s.root, "DawnScale", 0.5, 1.2 + 0.7 * (k or 0))
		end
		return
	elseif what == "out" then
		s.out = os.clock()
		return
	end
	-- the pan tears off and comes down
	local power = k or 0
	s.fall = os.clock()
	s.thread.holder:Destroy()
	for _, chip in s.pile do chip:Destroy() end
	local pan = s.pans[1]
	local start = pan.Position + up(1.6)
	local size = V(3.7, 3.1, 3.7) * (1 + 0.8 * power)
	during(p.fall, function(t)
		local floor = Kit.ground(if s.root.Parent then s.root.Position else start)
		Kit.put(pan, CFrame.lookAlong(start:Lerp(floor + up(size.Y * 1.02), t ^ 2.2) + up(1.5 * math.sin(t * math.pi) * (1 - t)), c.look), size)
	end, function()
		local floor = Kit.ground(if s.root.Parent then s.root.Position else start)
		Kit.sound(floor, "DawnDrop", 1.3 + 0.7 * power, 1.1 - 0.3 * power)
		Kit.shake(floor, 2 + 3.4 * power, 0.35 + 0.3 * power)
		Dawn.crack(floor, 11 + 13 * power, 2)
		shards(floor + up(1), 9 + 12 * power, 0.6 + 0.4 * power, 26 + 16 * power, 0.9, { floor = floor.Y })
		Dawn.spark(floor + up(1), 14 + 16 * power, 36, { SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top })
		Kit.debris(floor, 4 + 4 * power, 0.5 + 0.4 * power, 28, 0.9, rgb(222, 206, 176), { spread = 0.8 })
		for i = 1, 4 + math.floor(4 * power) do ray(floor + up(0.4), floor + around(i * 2.4, 7 + 7 * power, 0.5), 0.6 + 0.5 * power, if i % 2 == 0 then GOLD else PALE, 0.36) end
		Kit.light(floor + up(4), GOLD, 20 + 14 * power, 2.6, 0.4)
		pan.Transparency = 1
		s.out = os.clock()
	end)
end

-- B. The stained glass ------------------------------------------------------------------------------------------------------------------------------------------
local BAYS = { -0.82, 0, 0.82 }
function Dawn.cast.five(c: any)
	local p, root = c.p, c.root :: BasePart
	local s = { panes = {}, torn = 0, hit = 0, frame = CFrame.lookAlong(root.Position, c.look), over = false } :: any
	c.wall = s
	for i in BAYS do s.panes[i] = window(p.time + 1) end
	Kit.sound(root, "DawnGlass", 1.1, 0.9)
	Dawn.wings(c.character, 0.45, p.time)
	local born = os.clock()
	during(p.time + 0.6, function(_, dt)
		if s.over then return end
		local now = os.clock() - born
		if root.Parent then
			local look = flat(root.CFrame.LookVector, s.frame.LookVector)
			s.frame = CFrame.lookAlong(root.Position, s.frame.LookVector:Lerp(look, math.min(dt * 16, 1)))
		end
		s.hit *= math.exp(-dt * 9)
		for i, turn in BAYS do
			local come = 1 - (1 - math.clamp((now - math.abs(i - 2) * 0.06) / 0.2, 0, 1)) ^ 3
			local foot = s.frame * A(0, turn, 0) * C(0, -2.95 - 5 * (1 - come), -5 + 0.7 * s.hit)
			s.panes[i].set(foot * A(-0.05 * s.hit * math.sin(now * 40), 0, 0), V(3.9, (3.5 - (if i == 2 then 0 else 0.5)) * (0.2 + 0.8 * come), 3.9))
		end
	end)
end
function Dawn.cue.five(c: any, what: string, a: any, b: any, d: any)
	local s, p = c.wall, c.p
	if not s or s.over then return end
	if what == "crack" then
		s.torn, s.hit = a, 1
		for _, pane in s.panes do pane.crack(math.min(0.25 + a, 1)) end
		local at = s.frame * V(rng:NextNumber(-2, 2), 1, -5.4)
		shards(at, 4, 0.45, 16, 0.5, { way = s.frame.LookVector, spread = 50 })
		Dawn.spark(at, 6, 20)
		Kit.sound(c.root, "DawnCrack", 0.6 + 0.5 * a, 1.2 - 0.3 * a)
		Kit.shake(at, 0.7 + a, 0.16)
		return
	end
	s.over = true
	for _, pane in s.panes do pane.drop() end
	if what == "out" then return end
	local frame, list, power = a :: CFrame, b :: { Model }, d :: number
	local floor = Kit.ground(frame.Position)
	Kit.sound(c.root, "DawnShatter", 1.2 + 0.6 * power, 1.1 - 0.25 * power)
	Kit.shake(frame.Position, 1.8 + 3 * power, 0.4)
	Dawn.wings(c.character, 1, 0.5)
	for i, turn in BAYS do shards((frame * A(0, turn, 0) * C(0, 0.6, -5)).Position, 7 + 6 * power, 0.7, 42, 0.8, { way = (frame * A(0, turn * 0.6, 0)).LookVector, spread = 20, box = V(3.4, 4, 0.2), floor = floor.Y }) end
	-- big pieces that know where to go
	local count = math.ceil((8 + 8 * power) * math.max(FX.quality, 0.5))
	for i = 1, count do
		local root = Kit.rootOf(list[(i - 1) % math.max(#list, 1) + 1])
		local from = (frame * A(0, BAYS[i % 3 + 1], 0) * C(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 2.4), -5)).Position
		local to = if root then root.Position + V(rng:NextNumber(-1, 1), rng:NextNumber(-1.6, 1.6), rng:NextNumber(-1, 1)) else frame.Position + (frame.LookVector * p.reach + frame.RightVector * rng:NextNumber(-12, 12)) - up(1.5)
		local paint = GLASS[i % 7 + 1]
		local part = Kit.mesh("DawnChip", HIDDEN, 0.1, 0.6, { TextureID = "", Color = paint, Material = Enum.Material.Neon, Transparency = 0.1 })
		local way = (to - from).Unit
		ray(from, to, 0.4, paint, p.fly + 0.14, { grow = p.fly, clear = 0.2 })
		during(p.fly, function(t) Kit.put(part, Kit.upright(from:Lerp(to, t), way, up(1)) * A(0, t * 12, 0), V(1, 2, 1) * (1.2 + 0.8 * power)) end, function()
			part:Destroy()
			if i <= #list or i % 3 == 0 then shards(to, 4, 0.5, 20, 0.5, { colors = { paint }, way = way, spread = 60 }) end
		end)
	end
	Dawn.crack(Kit.ground(frame * V(0, 0, -6)), 12 + 6 * power, 1.4)
end

-- X --------------------------------------------------------------------------------------------------------------------------------------------------------------------
Dawn.cast.ult, Dawn.cue.ult = module("DuskFX").bind(Dawn)
return Dawn
