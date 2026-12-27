-- The water hero on the screen: the water that runs over his arms, the jet that cuts the floor, the rain that stands still, the two whips, the sharks, the sphere; also his plain blows.
-- What they do to people is decided by HeroTide after the same times; the ocean is in OceanFX. Shapes: src/water_meshes.py, pictures: src/water_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Heroes, Moves, Later = module("HeroKit"), module("HeroData"), module("CombatMoves"), module("Later")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, FOAM, PALE, SEA, DEEP, INK = Color3.new(1, 1, 1), rgb(226, 242, 246), rgb(150, 206, 222), rgb(58, 138, 172), rgb(16, 62, 92), rgb(6, 20, 34)
local DROPS, MIST = colors(WHITE, FOAM, PALE), colors(rgb(214, 232, 238), rgb(140, 178, 192))
local WORLD = Enum.ParticleOrientation.FacingCameraWorldUp
local FLAT = Kit.FLAT
local HIDDEN = C(0, -500, 0)
local BRIGHT = { Material = Enum.Material.Neon, Color = rgb(134, 200, 222), Transparency = 0.12, TextureID = "" } -- a drop that catches the light
local Tide = { cast = {}, cue = {} }

-- What all of it is made of --------------------------------------------------------------------------------------------------------
-- Water that is thrown up: a film of real drops, single ones that fall back, haze, a wet place on the floor.
function Tide.splash(at: Vector3, size: number, more: { [string]: any }?)
	local m = more or {}
	local life = m.life or 0.85
	for i = 1, if size > 10 and FX.quality >= 0.6 then 2 else 1 do -- two of them, turned to one another, have depth
		Kit.flip(at + up(size * 0.44) + V(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)) * size, ID.Spray, size * (1.25 - i * 0.2), life * (0.8 + i * 0.12), colors(rgb(222, 238, 244), rgb(176, 210, 224)), {
			Rotation = range(-7, 7), Orientation = WORLD, LightEmission = 0, LightInfluence = 0.15, Brightness = 1, Size = seq(size * 1.05, size * 1.2), Transparency = seq(0.05, 0.1, 0.35), ZOffset = 0.6 + i * 0.3,
		})
	end
	FX.burst(Kit.spot(at + up(0.3), V(size * 0.3, 0.2, size * 0.3), 1.6), math.floor((m.drops or size * 1.6) * FX.quality), {
		Texture = ID.Glow, Color = DROPS, LightEmission = 0.35, LightInfluence = 0, Lifetime = range(0.45, 1.05), Speed = range(size * 1.6, size * 4.2), SpreadAngle = Vector2.new(34, 34), EmissionDirection = Enum.NormalId.Top,
		Acceleration = up(-64), Size = seq(0.2, 0.17, 0.05), Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.6),
	})
	Kit.mist(at + up(size * 0.3), math.ceil(3 * FX.quality), size * 0.9, size * 0.7, 1, MIST, { LightEmission = 0.1, Transparency = seq(0.72, 0.84, 1) })
	if not m.dry then Tide.wet(at, size * 1.1, m.stay or 2) end
end
local splash = Tide.splash
function Tide.wet(at: Vector3, size: number, life: number) Kit.floor(at, ID.Wet, size * 0.35, size, 0.4, life, WHITE, { bright = 0.85, clear = 0.12, close = nil, high = 0.09 + rng:NextNumber(0, 0.05), style = Enum.EasingStyle.Quint }) end
local wet = Tide.wet
-- A rope of running water in two layers: the dark body and a thin bright vein that runs faster.
function Tide.stream(count: number, at: Vector3, width: (number) -> number, life: number, more: { [string]: any }?): any
	local m = more or {}
	local body = Kit.rope(count, at, { texture = ID.Run, width = width, life = life, repeats = m.repeats or 0.5, speed = m.speed or 1.6, glow = m.glow or 0.08, lit = 0, bright = m.bright or 1.25, clear = m.clear or 0, lean = m.lean })
	local vein = if m.plain or FX.quality < 0.6 then nil else Kit.rope(count, at, { texture = ID.Lines, width = function(k) return width(k) * 0.8 end, life = life, repeats = 0.5, speed = (m.speed or 1.6) * 1.9, color = colors(FOAM), glow = 0.6, lit = 0, bright = 1.4, clear = 0.35, z = 0.15, lean = m.lean })
	local s = { holder = body.holder, vein = vein and vein.holder }
	function s.set(points: { Vector3 }, grow: number?)
		body.set(points, grow or 1)
		if vein then vein.set(points, grow or 1) end
	end
	function s.fade(time: number)
		body.fade(time)
		if vein then vein.fade(time) end
	end
	function s.stop()
		body.holder:Destroy()
		if vein then vein.holder:Destroy() end
	end
	return s
end
local stream = Tide.stream
-- Water that shoots out of the floor in thick jets, bends and falls back. "crown": from one place to all sides, "wall": along the x axis of `foot`. size: how wide, how high.
function Tide.leap(kind: string, foot: CFrame, size: Vector3, time: number)
	local crown = kind == "crown"
	local many = if crown then (if FX.quality < 0.6 then 4 else 7) else (if FX.quality < 0.6 then 2 else 3)
	local JOINTS = 6
	local jets = {}
	for i = 1, many do
		local out = if crown then around(i / many * TAU + rng:NextNumber(-0.25, 0.25), size.X * rng:NextNumber(0.55, 1.05)) else V(rng:NextNumber(-0.12, 0.12) * size.X, 0, (if i % 2 == 0 then 1 else -1) * size.Z * rng:NextNumber(0.3, 0.9))
		local from = if crown then out * 0.12 else V(size.X * ((i - 0.5) / many - 0.5), 0, 0)
		local thick = size.Y * rng:NextNumber(0.2, 0.3)
		jets[i] = { from = from, out = out, high = size.Y * (if crown and i == many then 1.15 else rng:NextNumber(0.6, 1)), late = rng:NextNumber(0, 0.12),
			rope = stream(JOINTS, foot.Position, function(k) return thick * (1 - 0.72 * k) end, time + 0.2, { repeats = 0.5, speed = 2.2, plain = true, bright = 1.35, clear = 0.08 }) }
		if crown and i == many then jets[i].out *= 0.15 end
	end
	Kit.during(time, function(t)
		for _, jet in jets do
			local s = math.max(t * 1.55 - jet.late, 0.01) -- 1: one drop has gone up and down again
			local points = {}
			for j = 0, JOINTS do
				local age = math.max(s - 0.55, 0) + (math.min(s, 1) - math.max(s - 0.55, 0)) * j / JOINTS
				points[j + 1] = foot * (jet.from + jet.out * age + up(jet.high * 4 * age * (1 - age)))
			end
			jet.rope.set(points, smooth(0, 0.12, s) * (1 - smooth(0.62, 1.15, s)))
		end
	end, function() for _, jet in jets do jet.rope.stop() end end)
end
local leap = Tide.leap
-- A sea creature in pieces. set(frame, scale, jaws open in degrees, sway of the tail in radians, how bright 0..1)
function Tide.shark(life: number): any
	local list = {}
	for _, name in { "SeaShark", "SeaSharkTail", "SeaSharkJaw" } do list[name] = Kit.mesh(name, HIDDEN, 1, life) end
	local s = { body = list.SeaShark }
	function s.set(cf: CFrame, k: number, open: number, sway: number, shade: number?)
		local frame = cf * A(0, -sway * 0.3, 0)
		Kit.put(list.SeaShark, frame, k)
		Kit.put(list.SeaSharkTail, frame * C(0, 0.04 * k, 0.66 * k) * A(0, sway, 0), k)
		Kit.put(list.SeaSharkJaw, frame * C(0, -0.2 * k, -0.8 * k) * A(-math.rad(open), 0, 0), k)
		for _, part in list do part.Color = INK:Lerp(WHITE, shade or 1) end
	end
	function s.stop() for _, part in list do part:Destroy() end end
	return s
end

-- The aura: water comes out of one palm, runs up the arm, behind the neck and down the other one -----------------------------------------
local ARMS = { { "RightUpperArm", "RightLowerArm", "Right Arm" }, { "LeftUpperArm", "LeftLowerArm", "Left Arm" } }
local tides: { [Model]: { swell: number, goal: number } } = setmetatable({}, { __mode = "k" }) :: any -- how much water he carries: more while he gathers a power
function Tide.swell(character: Model, much: number, time: number)
	local state = tides[character]
	if not state then return end
	state.goal = much
	task.delay(time, function() if state.goal == much then state.goal = 1 end end)
end
Tide.aura = Kit.aura("water", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local rich = FX.quality >= 0.6
	local state = { swell = 1, goal = 1 }
	tides[character] = state
	local arms = {}
	local JOINTS = if rich then 12 else 8
	for i, names in ARMS do
		local upper = character:FindFirstChild(names[1]) or character:FindFirstChild(names[3]) or limbs.chest
		local lower = character:FindFirstChild(names[2]) or upper
		local one = { upper = upper, lower = lower, hand = if i == 1 then limbs.right else limbs.left, side = i * 2 - 3 } :: any
		-- the skin of water that winds round the arm, thick at the shoulder, thin at the fingers
		one.main = stream(JOINTS, root.Position, function(k) return 0.4 + 0.3 * math.sin(math.pi * math.min(k * 1.1, 1)) end, 1e6, { repeats = 0.5, speed = 1.1, plain = not rich, bright = 1.35 })
		one.thin = Kit.rope(JOINTS, root.Position, { texture = ID.Lines, width = 0.3, life = 1e6, repeats = 0.5, speed = 2.6, color = colors(FOAM), glow = 0.7, lit = 0, bright = 1.6, clear = 0.15, z = 0.1 })
		for _, holder in { one.main.holder, one.main.vein or one.main.holder, one.thin.holder } do keep(holder) end
		-- single drops loosen themselves from the fingers
		one.drip = Kit.carrier(keep, 0.3)
		Kit.emitter(one.drip, { Texture = ID.Glow, Color = DROPS, Rate = 7 * FX.quality, Lifetime = range(0.4, 0.7), Speed = range(0, 1), Acceleration = up(-26), Size = seq(0.13, 0.11, 0.03), Brightness = 2, LightEmission = 0.4, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.2) })
		arms[i] = one
	end
	local yoke = stream(if rich then 8 else 5, root.Position, function(k) return 0.62 + 0.2 * math.sin(k * math.pi) end, 1e6, { repeats = 0.5, speed = 1.1, plain = true, bright = 1.35 }) -- over the shoulders
	keep(yoke.holder)
	-- a brook that has forgotten to stay on the floor: it climbs out of the pool, once round him, and runs into his left hand
	local BROOK = if rich then 18 else 10
	local brook = stream(BROOK, root.Position, function(k) return 0.95 - 0.5 * math.abs(k * 2 - 1) ^ 1.5 end, 1e6, { repeats = 0.5, speed = 1.3, plain = not rich, bright = 1.4, lean = true })
	keep(brook.holder)
	if brook.vein then keep(brook.vein) end
	-- drops that hang round him as if they had forgotten to fall
	local hanging = {}
	for i = 1, if rich then 9 else 4 do hanging[i] = { part = keep(Kit.mesh("SeaDrop", HIDDEN, 0.3, 1e6, BRIGHT)), born = i * 0.47, angle = i * 2.4, far = 2.1 + i * 0.37 % 1.3, high = i * 0.71 % 2.6 - 1.6, size = 0.2 + i * 0.13 % 0.2 } end
	local pool = keep((Kit.floor(root.Position, ID.Wet, 1, 6.2, 0.8, 1e6, WHITE, { bright = 0.95, clear = 0.18 })))
	local last, foot = root.Position, 1
	return function(dt, t)
		state.swell += (state.goal - state.swell) * math.min(dt * 7, 1)
		local grow, much = smooth(0, 0.7, t), state.swell
		local body = root.CFrame
		for _, one in arms do
			local top, low = one.upper :: BasePart, one.lower :: BasePart
			local single = top == low
			local points, thin = {}, {}
			for j = 0, JOINTS do
				local k = j / JOINTS
				local part = if k < 0.5 or single then top else low
				local along = if single then k else (k * 2) % 1.0001
				if not single and k == 1 then along = 1.12 end
				local cf = part.CFrame * C(0, part.Size.Y * (0.5 - along), 0)
				local wide = math.max(part.Size.X, part.Size.Z) * (0.56 + 0.05 * math.sin(k * 9 - t * 5)) + 0.07 * much
				local a = one.side * (k * TAU * 1.7 - t * 2.1)
				points[j + 1] = cf * V(math.cos(a) * wide, 0, math.sin(a) * wide)
				thin[j + 1] = cf * V(math.cos(a + 2.7) * (wide + 0.06), 0, math.sin(a + 2.7) * (wide + 0.12))
			end
			one.main.set(points, grow * (0.8 + 0.2 * much))
			one.thin.set(thin, grow * (0.6 + 0.4 * much))
			one.tip = points[JOINTS + 1]
			one.drip.CFrame = C(Kit.palm(one.hand))
			one.root = points[1]
		end
		local a, b = arms[1].root, arms[2].root
		local chest = (limbs.chest :: BasePart).CFrame
		local points, joints = {}, if rich then 8 else 5
		for j = 0, joints do
			local k = j / joints
			local bow = math.sin(k * math.pi)
			points[j + 1] = a:Lerp(b, k) + chest.LookVector * -0.95 * bow + chest.UpVector * (0.35 * bow + 0.12 * math.sin(k * 7 - t * 6))
		end
		yoke.set(points, grow * (0.8 + 0.3 * much))
		local turn, base = body - body.Position, body.Position - up(2.8)
		local river, goal = {}, arms[2].tip
		for j = 0, BROOK do
			local k = j / BROOK
			local a = -0.6 + k * 5.4 + 0.12 * math.sin(t * 0.9) -- from his right side behind his back to the left hand: the front stays free
			local far = 2.5 - 0.35 * k + 0.16 * math.sin(k * 11 - t * 3.1)
			local p = base + turn * V(math.cos(a) * far, 0.1 + 3.6 * k ^ 1.3 + 0.2 * math.sin(k * 8 - t * 2.3), math.sin(a) * far)
			river[j + 1] = p:Lerp(goal, smooth(0.78, 1, k))
		end
		brook.set(river, grow * (0.85 + 0.25 * much))
		for _, h in hanging do
			local age = ((t + h.born) / 4.2) % 1
			local angle = h.angle + t * 0.22
			Kit.put(h.part, C(body.Position + around(angle, h.far, h.high + age * 1.9)), h.size * grow * math.sin(math.pi * age) ^ 0.4 * (1 + 0.09 * math.sin(t * 5 + h.angle)) + 0.001)
		end
		pool.CFrame = C(body.Position - up(2.88)) * A(0, t * 0.12, 0)
		pool.Size = V(6.2, 0.05, 6.2) * grow * (0.94 + 0.05 * math.sin(t * 1.7))
		if ((body.Position - last) * FLAT).Magnitude > 4.4 then -- every step rings
			last, foot = body.Position, -foot
			local at = body.Position - up(2.9) + body.RightVector * 0.6 * foot
			Kit.ring(at, 0.8, 5, 0.6, PALE, DEEP)
			if rich then wet(at, 3.4, 1.6) end
		end
	end
end)

function Tide.entrance(character: Model, root: BasePart)
	local floor = Kit.ground(root.Position)
	leap("crown", C(floor), V(7, 13, 7), 1)
	splash(floor, 15, { drops = 40, stay = 3 })
	task.delay(0.12, splash, floor + around(1, 4), 9)
	task.delay(0.2, splash, floor + around(3.6, 4), 9)
	Tide.swell(character, 2, 0.8)
	Kit.shake(floor, 1.3, 0.4)
	Kit.sound(root, "WaterBurst", 1, 1)
end

-- Before the release and the plain blows ---------------------------------------------------------------------------------------------------
function Tide.charge(character: Model, root: BasePart, slot: string, time: number)
	Tide.swell(character, if slot == "ult" then 2.6 else 1.9, time + 0.5)
	local floor = Kit.ground(root.Position)
	local e = Kit.spot(C(floor + up(0.3)), V(9, 0.3, 9), time + 1) -- drops rise from the floor to his hands
	Kit.emitter(e, { Texture = ID.Glow, Color = DROPS, LightEmission = 0.4, LightInfluence = 0, Rate = 60 * FX.quality, Lifetime = range(0.4, 0.7), Speed = range(5, 11), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Size = seq(0.05, 0.2, 0.08), Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1) })
	task.delay(time, function() for _, x in e:GetChildren() do (x :: any).Enabled = false end end)
	Kit.ring(floor + up(0.2), 12, 2, time, DEEP, PALE)
	Kit.sound(root, "WaterRun", 0.5, 1.5)
end
function Tide.swing(root: BasePart, index: number)
	Kit.slashes(root, index, PALE, 1.05)
	Kit.sound(root, "WaterWhip", 0.55, 1.35 + index * 0.08)
end
function Tide.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then return end
	local at = root.Position + look.Unit * 5
	local floor = Kit.ground(at)
	if index < 4 then
		splash(at - up(1), 4.6, { dry = true, life = 0.5 })
	else
		leap("crown", C(floor), V(5, 8, 5), 0.8)
		splash(floor, 12, { drops = 26 })
		Kit.sound(floor, "WaterSlam", 0.8, 1.1)
		Kit.shake(floor, 1, 0.25)
	end
end

-- R: a jet as thin as a needle cuts the floor from his feet to the end; a moment later the water comes out of the cut --------------------------------
function Tide.cast.wave(c: any)
	local p, look = c.p, c.look
	local side, skip = look:Cross(up(1)), Kit.people()
	local length = c.data.length or p.length
	local STEPS = 16
	local floor: { Vector3 } = {}
	for i = 0, STEPS do floor[i] = Kit.ground(c.from.Position + look * (3 + (length - 3) * i / STEPS) + up(2), skip) end
	local function on(k: number): Vector3
		local x = math.clamp(k, 0, 1) * STEPS
		local i = math.min(math.floor(x), STEPS - 1)
		return floor[i]:Lerp(floor[i + 1], x - i)
	end
	local all = p.cut + p.wait + p.time
	local hand = Kit.limbs(c.character).right
	Kit.sound(c.root, "WaterJet", 1, 1)
	-- the jet: white, thin, trembling
	local JOINTS = 6
	local jet = stream(JOINTS, Kit.palm(hand), function(k) return 0.75 - 0.3 * k end, p.cut + 0.2, { repeats = 0.5, speed = 6, glow = 0.35, bright = 1.9 })
	local spray = Kit.spot(C(on(0)), 0.5, p.cut + 1)
	Kit.emitter(spray, { Texture = ID.Glow, Color = DROPS, LightEmission = 0.5, LightInfluence = 0, Rate = 260 * FX.quality, Lifetime = range(0.25, 0.6), Speed = range(14, 34), SpreadAngle = Vector2.new(38, 38), EmissionDirection = Enum.NormalId.Top, Acceleration = up(-70), Size = seq(0.22, 0.14, 0.03), Brightness = 2.4, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(2) })
	Kit.emitter(spray, { Texture = ID.Dust, Color = MIST, LightEmission = 0.1, LightInfluence = 0, Rate = 40 * FX.quality, Lifetime = range(0.4, 0.7), Speed = range(4, 9), SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top, Rotation = range(0, 360), Size = seq(1.4, 3.6), Transparency = seq(0.6, 1) })
	-- the cut it leaves: black, with a thin edge of light that gets brighter until the water comes
	local cut = Kit.spot(floor[0], 0.2, all + 1.3)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = cut, cut
	a.WorldCFrame = CFrame.fromMatrix(floor[0] + up(0.1), look, side, look:Cross(side)) -- lies flat on the floor
	b.WorldCFrame = a.WorldCFrame
	local lines = {}
	for i, layer in { { DEEP, 1.5, 0.25, ID.Glow, 0.1 }, { INK, 0.5, 0, ID.Glow, 0 }, { FOAM, 0.75, 0.55, ID.Lines, 1 } } :: { any } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = a, b, layer[4], Enum.TextureMode.Stretch, 1, 0
		beam.FaceCamera, beam.Color, beam.Transparency, beam.LightEmission, beam.LightInfluence, beam.Brightness = false, ColorSequence.new(layer[1]), NumberSequence.new(layer[3]), layer[5], 0, 1.3
		beam.Width0, beam.Width1, beam.ZOffset, beam.Parent = layer[2], layer[2], i * 0.05, cut
		lines[i] = beam
	end
	Kit.during(p.cut, function(t)
		local k = 1 - (1 - t) ^ 1.4
		local at = on(k)
		if hand.Parent then
			local from, points = Kit.palm(hand), {}
			for j = 0, JOINTS do points[j + 1] = from:Lerp(at, j / JOINTS) + side * 0.14 * math.sin(t * 70 + j * 1.9) * math.sin(j / JOINTS * math.pi) end
			jet.set(points)
		end
		spray.CFrame = C(at + up(0.2))
		b.WorldCFrame = a.WorldCFrame.Rotation + at + up(0.1)
	end, function()
		jet.stop()
		for _, e in spray:GetChildren() do (e :: any).Enabled = false end
	end)
	Kit.shake(c.root.Position, 0.5, p.cut)
	-- the floor holds its breath: the edges begin to shine, single jets as thin as threads
	task.delay(p.cut, function()
		Kit.tween(lines[3], p.wait, { Width0 = 1.7, Width1 = 1.7, Brightness = 3 })
		Kit.tween(lines[1], p.wait, { Width0 = 3.4, Width1 = 3.4 })
		for i = 1, math.ceil(9 * FX.quality) do
			task.delay(rng:NextNumber(0, p.wait * 0.9), function()
				Kit.sparks(on(rng:NextNumber(0.05, 1)), 5, 40, 0.24, 0.45, DROPS, { SpreadAngle = Vector2.new(6, 6), EmissionDirection = Enum.NormalId.Top, Brightness = 2 })
			end)
		end
	end)
	-- and it comes: a wall that runs along the cut
	task.delay(p.cut + p.wait, function()
		Kit.sound(on(0.4), "WaterBurst", 1.2, 0.95)
		Kit.shake(on(0.4), 2.4, 0.6)
		for _, beam in lines do Kit.tween(beam, 0.9, { Width0 = 0, Width1 = 0 }) end
		local MANY = if FX.quality < 0.6 then 5 else 8
		for i = 1, MANY do
			local k = (i - 0.5) / MANY
			task.delay(k * p.time, function()
				local at = on(k)
				local tall = 13 + 5 * math.sin(i * 2.1) + 3 * k
				splash(at + side * rng:NextNumber(-0.6, 0.6), tall, { drops = 13, life = 1.05, dry = i % 2 == 0, stay = 2.6 })
				if i % 2 == 1 then
					leap("wall", CFrame.lookAlong(at, side) * A(0, rng:NextNumber(-0.12, 0.12), 0), V(length / MANY * 1.25, tall * 0.62, 5), 0.85)
				elseif FX.quality >= 0.6 then
					leap("wall", CFrame.lookAlong(at, -side) * A(0, rng:NextNumber(-0.12, 0.12), 0), V(length / MANY * 1.1, tall * 0.8, 5), 0.95)
				end
				Kit.debris(at, 2, 0.8, 30, 1, rgb(70, 76, 84))
			end)
		end
	end)
end

-- T: a downpour over the circle; one closes the hand, and every drop stands still in the air; then all of them fly ---------------------------------------
function Tide.cast.rain(c: any)
	local p, at, R = c.p, c.at :: Vector3, c.p.radius
	local still, shoot = p.fall, p.fall + p.still
	local all = shoot + p.shoot
	Kit.sound(at, "WaterRain", 1.1, 1)
	Kit.mark(at, R, all - 0.2, rgb(60, 176, 255), FOAM)
	-- a dark cloud overhead
	local cloud = Kit.spot(C(at + up(27)), V(R * 1.5, 1.5, R * 1.5), all + 1.5)
	local wool = Kit.emitter(cloud, { Texture = ID.CloudB, Color = colors(rgb(74, 92, 108), rgb(38, 50, 64)), LightEmission = 0, LightInfluence = 0.2, Rate = 26 * FX.quality, Lifetime = range(1.1, 1.6), Speed = range(0.5, 2), SpreadAngle = Vector2.new(180, 20), Rotation = range(-10, 10), Size = seq(9, 15), Transparency = seq(1, 0.25, 0.3, 1) })
	wool:Emit(math.ceil(9 * FX.quality))
	task.delay(shoot - 0.3, function() wool.Enabled = false end)
	-- it rains
	local sky = Kit.spot(C(at + up(25)), V(R * 1.8, 0.5, R * 1.8), still + 1)
	local rain = Kit.emitter(sky, { Texture = ID.Glow, Color = colors(FOAM, PALE), LightEmission = 0.35, LightInfluence = 0, Rate = 300 * FX.quality, Lifetime = range(0.28, 0.3), Speed = range(84), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(1, 1), Size = seq(0.36), Transparency = seq(0.2), Brightness = 1.6, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(2.6) })
	local ground = Kit.spot(C(at + up(0.4)), V(R * 1.8, 0.2, R * 1.8), still + 1)
	local rings = Kit.emitter(ground, Kit.with(Kit.BOOK, { Texture = ID.Spray, Color = colors(WHITE), LightEmission = 0.15, LightInfluence = 0, Rate = 60 * FX.quality, Lifetime = range(0.25, 0.35), Speed = range(0), Orientation = WORLD, Size = seq(1.2, 1.9), Transparency = seq(0.1, 0.5) }))
	Kit.floor(at, ID.Wet, R * 0.8, R * 2.25, 0.7, all + 1.6, WHITE, { bright = 0.95, clear = 0.05 })
	task.delay(still - 0.06, function() -- from one moment to the next
		rain.Enabled, rings.Enabled = false, false
		rain:Clear()
		Kit.ring(at + up(6), 3, R * 2.6, 0.3, WHITE, PALE)
		Kit.ring(at + up(0.4), 3, R * 2.4, 0.4, FOAM, DEEP)
	end)
	-- the drops that hang
	local drops, many = {}, math.ceil(70 * FX.quality)
	for i = 1, many do
		local out = around(i * 2.39996, R * math.sqrt((i - 0.5) / many) * 0.98, 2 + rng:NextNumber() * 13)
		drops[i] = { from = at + out, size = rng:NextNumber(1.1, 2.1), part = Kit.mesh("SeaDrop", HIDDEN, 1, all + 0.6, BRIGHT), lag = i * 0.377 % 1, side = rng:NextNumber(-1, 1), way = up(1) }
	end
	local glint = Kit.spot(C(at + up(8)), V(R * 1.8, 13, R * 1.8), all + 0.6)
	local aimed = false
	task.delay(still, function()
		for _ = 1, 5 do
			Kit.burst(glint, math.ceil(6 * FX.quality), { Texture = ID.Star, Color = colors(WHITE), Lifetime = range(0.25, 0.4), Speed = range(0), Size = seq(0, 0.8, 0), Brightness = 2, LightEmission = 1, Rotation = range(0, 90) })
			task.wait(p.still / 6)
		end
	end)
	local function aim() -- every one of them picks somebody
		local prey = Kit.near(at, R + 3, c.character)
		for i, d in drops do
			local body = if #prey > 0 then prey[i % #prey + 1] else nil
			d.goal = if body then body.Position + V(rng:NextNumber(-0.9, 0.9), rng:NextNumber(-2, 1.4), rng:NextNumber(-0.9, 0.9)) else at + around(d.lag * TAU, d.lag * 5)
			d.want = (d.goal - d.from).Unit
		end
		Kit.sound(at, "WaterShot", 1.2, 1)
	end
	local struck = 0
	Kit.during(all + 0.12, function(t)
		local s = t * (all + 0.12)
		if s > shoot - 0.34 and not aimed then
			aimed = true
			aim()
		end
		for _, d in drops do
			if d.gone then continue end
			if s < still then -- each one arrives from above and brakes
				local k = math.clamp((s - still + 0.24 + d.lag * 0.05) / 0.2, 0, 1)
				if k <= 0 then continue end
				Kit.put(d.part, C(d.from + up(20 * (1 - k) ^ 2)), V(d.size * 0.7, d.size * (1 + 2 * (1 - k)), d.size * 0.7))
				continue
			end
			local start = shoot + d.lag * p.shoot * 0.62
			local hover = d.from + up(0.12 * math.sin(s * 5 + d.lag * 40))
			if s < start then
				local turn = if d.want then smooth(shoot - 0.32, shoot - 0.04, s) else 0
				local wobble = 1 + 0.12 * math.exp(-(s - still) * 5) * math.sin((s - still) * 40)
				local way = if d.want then up(1):Lerp(-d.want, turn) else up(1) -- the round end goes first
				local pull = if d.want then -d.want * 1.2 * turn else Vector3.zero
				Kit.put(d.part, Kit.upright(hover + pull, way, c.look), V(d.size * wobble * (1 - 0.35 * turn), d.size * (1 + 0.9 * turn) / wobble, d.size * wobble * (1 - 0.35 * turn)))
			else
				local k = math.clamp((s - start) / 0.13, 0, 1)
				if k >= 1 then
					d.gone = true
					d.part:Destroy()
					struck += 1
					if struck % 6 == 1 then splash(d.goal - up(1), rng:NextNumber(4, 6.5), { dry = true, life = 0.5, drops = 7 }) end
					continue
				end
				Kit.put(d.part, Kit.upright((d.from - d.want * 1.2):Lerp(d.goal, k * k * (2 - k)), -d.want, c.look), V(d.size * 0.42, d.size * 5, d.size * 0.42))
			end
		end
	end, function()
		for _, root in Kit.near(at, R + 3, c.character, 3) do
			local floor = Kit.ground(root.Position)
			splash(floor, 11, { drops = 24 })
			leap("crown", C(floor), V(4.5, 7, 4.5), 0.75)
		end
		Kit.shake(at, 1.8, 0.35)
		Kit.sound(at, "WaterSlam", 0.9, 1.1)
	end)
end

-- G: two whips out of his hands ----------------------------------------------------------------------------------------------------------------
function Tide.cast.skill(c: any)
	local w, look = Moves.WHIP, c.look
	local side = look:Cross(up(1))
	local limbs = Kit.limbs(c.character)
	local foot = Kit.ground(c.from.Position)
	local reach = c.data.reach or 11
	local spots: { Vector3 } = c.data.spots
	local prey = {}
	for _, target in c.data.targets or {} do
		local root = Kit.rootOf(target)
		if root then table.insert(prey, root) end
	end
	Tide.swell(c.character, 2.4, w.throw)
	Kit.sound(c.root, "WaterWhip", 1, 1)
	local COUNT = if FX.quality < 0.6 then 9 else 14
	local top = foot + up(15) + look * reach * 0.8
	local ways = { -- where a whip that has caught nobody strikes
		{ 0, foot + up(3) + look * 4 }, { w.reach, foot + up(2) + look * reach * 1.6 }, { w.up, top }, { w.one, spots[1] + up(1) }, { w.one + 0.08, spots[1] + up(1) }, { w.over, top }, { w.two, spots[2] + up(1) }, { w.two + 0.08, spots[2] + up(1) },
		{ w.swing, foot - look * 4 + up(14) }, { w.throw, foot + look * (reach + 6) + up(6) }, { w.rest, foot + look * (reach + 14) + up(1) },
	}
	local function free(s: number): Vector3
		for i = 2, #ways do
			local a, b = ways[i - 1], ways[i]
			if s <= b[1] then return a[2]:Lerp(b[2], smooth(a[1], b[1], s)) end
		end
		return ways[#ways][2]
	end
	for i = 1, 2 do
		local k = i * 2 - 3
		local hand = if i == 1 then limbs.left else limbs.right
		local root = prey[i] or prey[1]
		local rope = stream(COUNT, c.root.Position, function(x) return 1 + 1.5 * math.sin(math.pi * math.min(x * 0.9 + 0.12, 1)) end, w.rest + 0.5, { repeats = 0.5, speed = 3.2, bright = 1.45 })
		local coil = if root then stream(if FX.quality < 0.6 then 6 else 10, root.Position, function() return 0.95 end, w.throw + 0.3, { repeats = 0.5, speed = 3, plain = true, bright = 1.4 }) else nil -- the end of it round his body
		local rain = Kit.spot(c.root.CFrame, 1.4, w.rest + 1)
		Kit.emitter(rain, { Texture = ID.Glow, Color = DROPS, LightEmission = 0.4, LightInfluence = 0, Rate = 90 * FX.quality, Lifetime = range(0.4, 0.8), Speed = range(2, 9), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-46), Size = seq(0.22, 0.16, 0.04), Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1) })
		local trail: { Vector3 } = {} -- where its end has been: the middle of a whip comes later than its tip
		Kit.during(w.rest + 0.25, function(t)
			local s = t * (w.rest + 0.25)
			if not hand.Parent then return end
			local from = Kit.palm(hand)
			local held = root and root.Parent and s > w.reach and s < w.throw
			local goal = if held then (root :: BasePart).Position elseif s < w.reach and root and root.Parent then from:Lerp((root :: BasePart).Position, smooth(0, w.reach, s)) else free(s) + side * k * 1.6
			table.insert(trail, 1, goal)
			while #trail > 9 do table.remove(trail) end
			local late = trail[#trail]
			local points, far = {}, (goal - from).Magnitude
			local bend = (late - goal) * 0.55 + side * k * far * 0.14 + up(far * 0.12)
			local wave = look:Cross(goal - from)
			wave = if wave.Magnitude > 0.1 then wave.Unit else side
			for j = 0, COUNT do
				local x = j / COUNT
				local bow = 4 * x * (1 - x)
				points[j + 1] = from:Lerp(goal, x) + bend * bow + wave * 0.7 * math.sin(x * 10 - s * 17 + i) * bow
			end
			local grow = smooth(0, 0.1, s) * (1 - smooth(w.throw + 0.1, w.rest + 0.2, s))
			rope.set(points, grow)
			rain.CFrame = C(goal)
			if coil then
				local on = if held then smooth(w.reach, w.reach + 0.12, s) else 0
				local ring, joints = {}, if FX.quality < 0.6 then 6 else 10
				for j = 0, joints do
					local x = j / joints
					ring[j + 1] = goal + (if root and root.Parent then root.CFrame.Rotation else CFrame.identity) * V(math.cos(x * TAU * 1.8 - s * 9) * 1.65, -1.2 + 2.6 * x, math.sin(x * TAU * 1.8 - s * 9) * 1.65)
				end
				coil.set(ring, on)
			end
		end, function()
			rope.stop()
			if coil then coil.stop() end
			for _, e in rain:GetChildren() do (e :: any).Enabled = false end
		end)
	end
	for i, moment in { w.one, w.two } do
		task.delay(moment, function()
			local at = Kit.ground(spots[i] + up(1))
			Kit.crack(at, 15, 2.2, DEEP)
			splash(at, 17, { drops = 34, stay = 2.6 })
			leap("crown", C(at), V(8, 9.5, 8), 0.85)
			for j = 1, if FX.quality < 0.6 then 1 else 3 do splash(at + around(j * 2.1 + i, 5), 8, { dry = true }) end
			Kit.debris(at, 7, 1.1, 36, 1.1, rgb(74, 80, 88))
			Kit.ring(at + up(0.4), 3, 26, 0.45, FOAM, DEEP)
			Kit.shake(at, 2.6, 0.4)
			Kit.sound(at, "WaterSlam", 1.2, 0.95 + i * 0.06)
		end)
		task.delay(moment - 0.26, Kit.sound, c.root, "WaterWhip", 0.9, 1.1)
	end
	task.delay(w.swing, Kit.sound, c.root, "WaterWhip", 1, 0.85)
	task.delay(w.throw, function()
		local at = foot + look * (reach + 2) + up(5)
		splash(at - up(3), 13, { dry = true, drops = 40 })
		for i = 1, 5 do Kit.sparks(at, 8, 70, 0.34, 0.5, DROPS, { SpreadAngle = Vector2.new(24, 24), EmissionDirection = Enum.NormalId.Front, Brightness = 2 }) end
		Kit.shake(at, 1.6, 0.3)
		Kit.sound(at, "WaterBurst", 0.7, 1.35)
	end)
end

-- Z: the floor round the prey becomes black water; two sharks bite in passing, the third one is far bigger -------------------------------------------------
local BITE = 0.42 -- a shark is out of the water for so long before and after its bite
function Tide.cast.four(c: any)
	local s, at, R = Moves.SHARKS, c.at :: Vector3, c.p.radius
	local target = Kit.rootOf(c.data.target)
	local skip = Kit.people()
	local all = s.third + s.carry + 0.5
	local show = { spot = at, dark = nil } :: any
	c.show = show
	local function here(): Vector3 return if target and target.Parent and not (target.Parent :: Model):GetAttribute("Held") then Kit.ground(target.Position, skip) else show.spot end
	-- the water
	local dark = Kit.floor(at, ID.Glow, 4, R * 3.4, 0.5, all, rgb(4, 14, 24), { bright = 1, high = 0.07, close = 0.7 })
	local lake = Kit.floor(at, ID.Wet, 4, R * 2.5, 0.5, all, WHITE, { bright = 0.9, high = 0.12, spin = 0.03, close = 0.7 })
	local lake2 = Kit.floor(at, ID.Wet, 3, R * 1.7, 0.6, all, WHITE, { bright = 0.75, high = 0.16, spin = -0.05, clear = 0.45, close = 0.7 })
	splash(at, 8, { dry = true })
	Kit.sound(at, "WaterRun", 0.9, 0.85)
	-- two fins that circle in it
	local bites = { s.first, s.second }
	for i, moment in bites do
		local shark = Tide.shark(moment + BITE + 0.4)
		local SIZE = 6.2
		local wake = Kit.spot(at, V(0.8, 0.3, 0.8), moment + 1)
		Kit.emitter(wake, Kit.with(Kit.BOOK, { Texture = ID.Spray, Color = colors(WHITE), LightEmission = 0.12, LightInfluence = 0, Rate = 26 * FX.quality, Lifetime = range(0.3, 0.45), Speed = range(0), Orientation = WORLD, Size = seq(2, 3), Transparency = seq(0.15, 0.4), Brightness = 1.2 }))
		local start = i * math.pi + Kit.yaw(c.look)
		local entered: Vector3?, goal: Vector3 = nil, at
		local wet1, wet2 = false, false
		Kit.during(moment + BITE, function(t)
			local age = t * (moment + BITE)
			local swim = moment - BITE
			local sway = math.sin(age * 13 + i) * 0.42
			if age < swim then -- round and round, only the fin cuts through the floor
				goal = here()
				local angle = start + age * 3.4
				local spot = goal + around(angle, R * (1.02 - 0.12 * age))
				local floor = Kit.ground(spot + up(1), skip)
				local ahead = around(angle + math.pi / 2, 1)
				shark.set(CFrame.lookAlong(floor - up(SIZE * (0.62 - 0.12 * smooth(0, 0.35, age))), ahead), SIZE, 4, sway, 0.75)
				wake.CFrame = C(floor + up(0.7))
				entered = floor
				return
			end
			local from = entered or goal
			if age < moment then goal = here() end
			local k = (age - swim) / (2 * BITE) -- a low leap right through him
			local way = (goal - from) * FLAT
			local dir = if way.Magnitude > 0.1 then way.Unit else c.look
			local over = from + dir * way.Magnitude * 2 * k
			local spot = V(over.X, goal.Y - SIZE * 0.55 + (SIZE * 0.55 + 3.4) * 4 * k * (1 - k), over.Z)
			local slope = (SIZE * 0.55 + 3.4) * 4 * (1 - 2 * k) / math.max(way.Magnitude * 2, 1)
			shark.set(CFrame.lookAlong(spot, dir + up(slope)) * A(0, 0, 0.5 * (i * 2 - 3)), SIZE, 42 * smooth(0.05, 0.3, k) * (1 - smooth(0.46, 0.52, k)) + 3, sway * 0.7)
			for _, e in wake:GetChildren() do (e :: any).Enabled = false end
			if k > 0.08 and not wet1 then
				wet1 = true
				splash(from, 8, { dry = true })
			elseif k > 0.86 and not wet2 then
				wet2 = true
				splash(Kit.ground(over + up(3), skip), 9, { dry = true })
			end
		end, function() shark.stop() end)
	end
	-- the shadow of the third one grows under him
	task.delay(s.second + 0.05, function()
		local plate = Kit.floor(here(), ID.Glow, 2, R * 1.9, s.third - s.second, s.third - s.second + 0.3, INK, { bright = 0.2, high = 0.2, style = Enum.EasingStyle.Quad })
		Kit.during(s.third - s.second, function() plate.CFrame = C(here() + up(0.2)) end, function() end)
		Kit.shake(at, 0.8, s.third - s.second)
		for i = 1, 6 do task.delay(i * 0.07, function() splash(here() + around(i * 2.4, 3.5), 3.4, { dry = true, life = 0.45 }) end) end
	end)
end
function Tide.cue.four(c: any, what: string, a: any, spot: Vector3, far: number?)
	local s = Moves.SHARKS
	local show = c.show
	if not show then return end
	show.spot = spot
	if what == "bite" then
		splash(spot + up(1.5), 7, { dry = true, life = 0.5, drops = 16 })
		Kit.sweep(CFrame.lookAlong(spot + up(3), c.look) * A(0, (a - 1.5) * 1.2, 0), 7, -70, 70, 0.18, FOAM)
		Kit.shake(spot, 1, 0.2)
		Kit.sound(spot, "WaterBite", 1, 1.15)
		return
	end
	-- the great one: straight up with the prey in its jaws, a bow through the air, down into the floor
	local SIZE, reach = 13, far or 14
	local shark = Tide.shark(s.carry + 0.8)
	Kit.sound(spot, "WaterBurst", 1.2, 0.8)
	Kit.sound(spot, "WaterBite", 1.2, 0.7)
	splash(spot, 23, { drops = 60, life = 1.1, stay = 2.4 })
	leap("crown", C(spot), V(9, 13, 9), 1)
	for i = 1, if FX.quality < 0.6 then 2 else 5 do splash(spot + around(i / 5 * TAU, 6.5), 10, { dry = true }) end
	Kit.crack(spot, 20, 2.4, DEEP)
	Kit.debris(spot, 9, 1.4, 44, 1.3, rgb(74, 80, 88))
	Kit.shake(spot, 3, 0.5)
	local run = Kit.spot(C(spot), V(3, 3, 3), s.carry + 1.2) -- water runs off it
	Kit.emitter(run, { Texture = ID.Glow, Color = DROPS, LightEmission = 0.4, LightInfluence = 0, Rate = 150 * FX.quality, Lifetime = range(0.4, 0.9), Speed = range(2, 10), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-50), Size = seq(0.3, 0.2, 0.05), Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1) })
	Kit.emitter(run, { Texture = ID.Dust, Color = MIST, LightEmission = 0.1, LightInfluence = 0, Rate = 20 * FX.quality, Lifetime = range(0.5, 0.8), Speed = range(0, 4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(3, 7), Transparency = seq(0.65, 1) })
	local over, down = spot + c.look * reach, false
	local life = s.carry + 0.4
	Kit.during(life, function(t)
		local age = t * life
		local k = age / s.carry
		local function on(x: number): Vector3 return spot:Lerp(over, x) + up(2 + s.high * 4 * x * (1 - x)) end -- the way of the mouth, as in HeroTide
		local mouth = on(k)
		local dir = (on(k + 0.03) - on(k - 0.03)).Unit
		local shut = if a then smooth(0, 0.1, k) else smooth(0.25, 0.4, k)
		shark.set(CFrame.lookAlong(mouth - dir * SIZE * 1.02, dir) * A(0, 0, 0.3 * math.sin(k * 3)), SIZE, 46 - 26 * shut, math.sin(age * 12) * 0.35)
		run.CFrame = C(mouth - dir * SIZE * 0.8)
		if k > 0.96 and not down then
			down = true
			local floor = Kit.ground(over + up(2))
			splash(floor, 21, { drops = 50, life = 1, stay = 2.4 })
			leap("crown", C(floor), V(8, 10, 8), 0.9)
			Kit.crack(floor, 16, 2, DEEP)
			Kit.shake(floor, 2.4, 0.4)
			Kit.sound(floor, "WaterSlam", 1.2, 0.8)
		end
	end, function()
		shark.stop()
		for _, e in run:GetChildren() do (e :: any).Enabled = false end
	end)
end

-- B: the sphere. Every blow makes it tremble and thinner; whole after its time it bursts ----------------------------------------------------------------
function Tide.cast.five(c: any)
	local p, root = c.p, c.root
	local show = { left = 1, knock = 0, over = false } :: any
	c.show = show
	local rich = FX.quality >= 0.6
	local SIZE = 5.1
	local ball = Kit.mesh("ShieldBall", root.CFrame, 1, p.time + 0.6, { Material = Enum.Material.ForceField, Color = SEA, Transparency = 0.1, TextureID = "" })
	local bands = {}
	for i = 1, if rich then 5 else 3 do -- water that runs round and round him in all directions
		bands[i] = { rope = stream(if rich then 14 else 9, root.Position, function(k) return (0.7 + 0.8 * math.sin(math.pi * k)) * (1.5 - i * 0.12) end, p.time + 0.6, { repeats = 0.5, speed = 1.8, plain = i > 2, bright = 1.35, clear = 0.12, lean = true }), tilt = A(i * 1.3, 0, i * 0.9 - 1.6), speed = (if i % 2 == 0 then -1 else 1) * (2.2 + i * 0.35) }
	end
	local haze = Kit.spot(root.CFrame, SIZE * 1.5, p.time + 1.4)
	Kit.emitter(haze, { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.2, LightInfluence = 0, Rate = 12 * FX.quality, Lifetime = range(0.8, 1.4), Speed = range(1, 3), EmissionDirection = Enum.NormalId.Top, Size = seq(0.12, 0.4), Transparency = seq(0.2, 0.3, 1) })
	Kit.emitter(haze, { Texture = ID.Glow, Color = DROPS, LightEmission = 0.4, LightInfluence = 0, Rate = 30 * FX.quality, Lifetime = range(0.4, 0.7), Speed = range(1, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-30), Size = seq(0.16, 0.04), Brightness = 2 })
	show.haze = haze
	local floor = Kit.ground(root.Position)
	leap("crown", C(floor), V(6, 7, 6), 0.7)
	splash(floor, 10, { drops = 20 })
	Kit.sound(root, "WaterRun", 1.1, 1)
	local born = os.clock()
	Kit.during(p.time + 0.5, function(t)
		if show.over or not root.Parent then
			for _, band in bands do band.rope.stop() end
			table.clear(bands)
			ball.Transparency = 1
			return
		end
		local age = t * (p.time + 0.5)
		show.knock *= 0.86
		local on = smooth(0, 0.28, age)
		local swell = 1 + 0.02 * math.sin(age * 7) + 0.14 * show.knock * math.sin(os.clock() * 46) + 0.1 * smooth(p.time - 0.35, p.time, age)
		local size = SIZE * on * swell
		ball.CFrame, ball.Size = C(root.Position), V(size, size * (2 - swell), size) * 2
		ball.Color = SEA:Lerp(FOAM, math.clamp(show.knock, 0, 1))
		for i, band in bands do
			local points, count = {}, if rich then 14 else 9
			for j = 0, count do
				local k = j / count
				local a = k * TAU * 0.78 + (os.clock() - born) * band.speed
				points[j + 1] = root.Position + band.tilt * V(math.cos(a), 0.22 * math.sin(a * 2 + age * 2 + i), math.sin(a)) * size * 1.01
			end
			band.rope.set(points, on * (0.45 + 0.55 * show.left))
		end
		haze.CFrame = C(root.Position)
	end, function()
		for _, band in bands do band.rope.stop() end
		ball:Destroy()
		for _, e in haze:GetChildren() do (e :: any).Enabled = false end
	end)
end
function Tide.cue.five(c: any, what: string, a: any)
	local show = c.show
	if not show then return end
	local at = c.root.Position :: Vector3
	if what == "touch" then
		show.left, show.knock = a, 1
		splash(at + around(rng:NextNumber(0, TAU), 4, -1), 5, { dry = true, life = 0.45 })
		Kit.ring(at, 7, 13, 0.25, FOAM, SEA)
		Kit.sound(c.root, "WaterSlam", 0.6, 1.7)
		return
	end
	show.over = true
	for _, e in show.haze:GetChildren() do (e :: any).Enabled = false end
	local floor = Kit.ground(at)
	if what == "broken" then -- it only falls down
		splash(floor, 10, { drops = 40 })
		Kit.sparks(at, 24, 22, 0.24, 0.7, DROPS, { Acceleration = up(-50), Brightness = 2 })
		Kit.sound(c.root, "WaterSlam", 1, 1.3)
		return
	end
	local R = c.p.radius
	leap("crown", C(floor), V(R, 11, R), 0.95)
	leap("crown", C(floor) * A(0, 1, 0), V(R * 0.6, 15, R * 0.6), 0.8)
	for i = 1, if FX.quality < 0.6 then 5 else 9 do
		local out = around(i / 9 * TAU, 1)
		task.delay(0.05, splash, floor + out * R * 0.45, 11, { drops = 8, dry = true })
		task.delay(0.16, splash, floor + out * R * 0.85, 8, { drops = 6, dry = true })
	end
	wet(floor, R * 2.4, 2.6)
	Kit.ring(floor + up(0.5), 5, R * 2.6, 0.4, WHITE, DEEP)
	Kit.shake(floor, 2.2, 0.4)
	Kit.sound(c.root, "WaterBurst", 1.1, 1.1)
	Tide.swell(c.character, 2.6, 0.7) -- what is left of it runs back into his arms
end

local Ocean = module("OceanFX")
Tide.cast.ult, Tide.cue.ult = Ocean.bind(Tide)
return Tide
