-- The thief on the screen: splintered wings of light on black bones that run through all colours and take the colour of whatever he has stolen, a sword as long as he is tall, half night and half light,
-- black armour with burning seams, a wheel of light under his feet and an eye over his head that swallows light; the theft, the feathers, the blade, the dive, the mirror; also his plain blows.
-- What it does to people is decided by HeroVoid after the same times; the ultimate is in TenFX. Shapes: src/prism_meshes.py, pictures: src/prism_textures.py.
-- An iPhone shows neon without any glow round it: every glow here is a beam or a picture of its own, and the shapes have their full colour without help.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Heroes, Dawn, Later = module("HeroKit"), module("HeroData"), module("DawnFX"), module("Later")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local SHINE = if game:GetService("UserInputService").TouchEnabled then 1 else 0.74 -- on a PC neon glows by itself: full colours would burn out to white there
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local Void = { cast = {}, cue = {}, ELEMENTS = {} }
Void.HUES = { rgb(255, 58, 72), rgb(255, 126, 30), rgb(255, 214, 46), rgb(96, 236, 76), rgb(36, 232, 190), rgb(44, 190, 255), rgb(70, 104, 255), rgb(168, 74, 255), rgb(255, 66, 200) } -- the same as KEYS in src/prism_textures.py
for i = 1, Heroes.ELEMENTS do Void.ELEMENTS[i] = Heroes.list[Heroes.order[i]].main end
local HUES, ELEMENTS = Void.HUES, Void.ELEMENTS
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end
local function flat(way: Vector3, other: Vector3): Vector3
	way *= FLAT
	return if way.Magnitude > 0.05 then way.Unit else other
end
local function toned(c: Color3): Color3 return Color3.new(c.R * SHINE, c.G * SHINE, c.B * SHINE) end
local function lit(color: Color3): { [string]: any } return { TextureID = "", Color = toned(color), Material = Enum.Material.Neon } end -- a shape of pure light
Void.lit = lit

-- Colours ------------------------------------------------------------------------------------------------------------------------------------
function Void.hue(x: number): Color3 -- all colours in a ring: 0 and 1 are the same
	local k = x % 1 * #HUES
	local i = math.floor(k)
	return HUES[i % #HUES + 1]:Lerp(HUES[(i + 1) % #HUES + 1], k - i)
end
local hue = Void.hue
local states: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
-- The colour he has right now, `x` further round the ring: all of them, or shades of the hero he has robbed.
function Void.tint(character: Model, x: number): Color3
	local s = states[character]
	local now = hue(os.clock() * 0.07 + x)
	if not s or s.mix < 0.01 then return now end
	local wave = 0.5 + 0.5 * math.cos(x * TAU * 1.5)
	return now:Lerp(s.main:Lerp(s.pale, 0.8 * wave), s.mix)
end
local tint = Void.tint
function Void.paints(character: Model, count: number): { Color3 }
	local list = {}
	for i = 1, count do list[i] = tint(character, i / count) end
	return list
end

-- Rays with a point: `Void.beam` as Dawn.beam, thin where it begins (a tail); `Void.ray` as Dawn.ray, thin where it ends (a blade).
local function pointed(r: any, first: number, last: number): any
	local list = {}
	for _, item in r.holder:GetChildren() do if item:IsA("Beam") then table.insert(list, item) end end
	local set = r.set
	function r.set(a: Vector3, b: Vector3, k: number?)
		set(a, b, k)
		for _, item in list do item.Width0, item.Width1 = item.Width0 * first, item.Width1 * last end
	end
	return r
end
function Void.beam(width: number, color: Color3, life: number, more: { [string]: any }?): any return pointed(Dawn.beam(width, color, life, more), 0.05, 1.2) end
function Void.ray(a: Vector3, b: Vector3, width: number, color: Color3, life: number, more: { [string]: any }?, goal: BasePart?)
	local r, grow = pointed(Dawn.beam(width, color, life + 0.05, more), 1.25, 0.05), (if more then more.grow else nil) or 0.06
	during(life, function(t)
		local now = t * life
		if goal and goal.Parent then b = goal.Position end
		r.set(a, a:Lerp(b, math.min(now / grow, 1)), (1 + 0.8 * math.exp(-now * 22)) * (1 - smooth(0.35, 1, t)))
	end)
end

-- What all of it is made of -------------------------------------------------------------------------------------------------------------------
-- Comets: long sparks that fly off and draw a thin line behind them. more: way, spread, paints, fall
function Void.comets(at: Vector3, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	local m = more or {}
	local paints = m.paints or HUES
	local first = rng:NextInteger(1, #paints)
	for i = 1, math.max(math.ceil(count * FX.quality), 1) do
		local paint = paints[(first + i * 2) % #paints + 1]
		local part = Kit.mesh("VoidComet", HIDDEN, 0.1, life + 0.1, lit(paint:Lerp(WHITE, 0.15)))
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
-- Hollow squares of light that tumble away.
function Void.frames(at: any, count: number, size: number, speed: number, life: number, paints: { Color3 }?, more: { [string]: any }?)
	local list = paints or HUES
	local first = rng:NextInteger(1, #list)
	for i = 0, 2 do
		Kit.burst(if typeof(at) == "Vector3" then Kit.spot(C(at), 1, life + 0.2) else at, math.max(math.ceil(count / 3 * FX.quality), 1), Kit.with({
			Texture = ID.PrismFrame, Color = ColorSequence.new(list[(first + i * 3) % #list + 1]), LightEmission = 0.8, LightInfluence = 0, Brightness = 2.2, Lifetime = range(life * 0.5, life), Speed = range(speed * 0.3, speed), Drag = 2.5,
			SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-260, 260), Size = seq(size * 0.4, size, 0),
		}, more))
	end
end
function Void.crack(at: Vector3, size: number, life: number, paint: Color3?) Kit.floor(at, ID.DawnCrack, size * 0.5, size, 0.07, life, paint or HUES[6], { bright = 1.8, high = 0.1 + rng:NextNumber(0, 0.03), close = false }) end
function Void.seal(at: Vector3, size: number, life: number, paint: Color3?) -- the wheel of all colours strikes the floor
	Kit.floor(at, ID.PrismWheel, size * 0.25, size, 0.16, life, paint or WHITE, { bright = 1.9, high = 0.16 + rng:NextNumber(0, 0.03), spin = 0.12 })
end
-- A burst of thin blades of light, never a ball: the middle stays free.
function Void.flare(at: Vector3, size: number, life: number, look: Vector3?, paints: { Color3 }?)
	local turn, list = rng:NextNumber(0, TAU), paints or HUES
	for i = 1, math.max(math.ceil(9 * FX.quality), 4) do
		local way = if look then (look * 1.4 + V(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1))).Unit else (around(turn + i * 0.72, 1, rng:NextNumber(-0.2, 1.1))).Unit
		Void.ray(at + way * size * 0.12, at + way * size * rng:NextNumber(0.6, 1.15), size * 0.075, list[(i - 1) % #list + 1], life, { grow = 0.05 })
	end
end
-- A crescent of light, the trace of a cut. `frame`: its middle, the crescent bends towards +Y and lies in the plane X-Y; it grows from `from` to `to` and turns by `turn` degrees.
function Void.arc(frame: CFrame, from: number, to: number, time: number, paint: Color3, turn: number?)
	local part, images = Kit.picture(ID.PrismCut, 2.2, time + 0.1)
	local hot = {}
	for _, image in images do -- the white edge lies over the colour
		image.ImageColor3 = paint
		local edge = image:Clone()
		edge.Image, edge.ImageColor3, edge.ImageTransparency = ID.Slash, paint:Lerp(WHITE, 0.8), 0.1
		edge.Parent = image.Parent
		table.insert(hot, edge)
	end
	during(time, function(t)
		local grown = 1 - (1 - t) ^ 3
		local size = (from + (to - from) * grown) * 2
		part.CFrame, part.Size = frame * A(0, 0, math.rad((turn or 0) * grown)), V(size, size, 0.05)
		for _, image in images do image.ImageTransparency = smooth(0.35, 1, t) end
		for _, image in hot do image.ImageTransparency = 0.1 + 0.9 * smooth(0.2, 0.75, t) end
	end, function() part:Destroy() end)
end
-- Stones of light break out of the floor, one after the other or all at once. list: { place, way up, size, colour, late }
function Void.crystals(list: { any }, life: number)
	for _, d in list do
		task.delay(d[5] or 0, function()
			local part = Kit.mesh("PrismCrystal", HIDDEN, 0.1, life + 0.1, lit(d[4]))
			local heart = if FX.quality >= 0.6 then Kit.mesh("PrismCrystal", HIDDEN, 0.1, life + 0.1, lit(d[4]:Lerp(WHITE, 0.7))) else nil
			if heart then part.Transparency = 0.45 end -- one looks into the stone
			local cf, size = Kit.upright(d[1], d[2], V(rng:NextNumber(-1, 1), 0.1, rng:NextNumber(-1, 1)).Unit), d[3]
			during(life, function(t)
				local now = t * life
				local k = smooth(0, 0.09, now) * (1 + 0.25 * math.exp(-now * 11) * math.cos(now * 38)) * (1 - smooth(life - 0.35, life, now))
				Kit.put(part, cf * C(0, size * (k - 0.35), 0), V(size * 0.95 * k, size * k, size * 0.95 * k) + Vector3.one * 0.005)
				if heart then Kit.put(heart, cf * C(0, size * (k - 0.42), 0) * A(0, 0.5, 0), V(size * 0.42 * k, size * 0.88 * k, size * 0.42 * k) + Vector3.one * 0.005) end
			end, function()
				part:Destroy()
				if heart then heart:Destroy() end
			end)
		end)
	end
end
function Void.ring(at: Vector3, radius: number, count: number, size: number, life: number, character: Model?) -- a crown of stones round a place, leaning outwards
	local list, first = {}, rng:NextNumber(0, TAU)
	count = math.max(math.ceil(count * (0.5 + 0.5 * FX.quality)), 5)
	for i = 1, count do
		local a = first + i / count * TAU
		local out = around(a, 1)
		list[i] = { Kit.ground(at + out * radius * rng:NextNumber(0.85, 1.05)), (up(1) + out * rng:NextNumber(0.4, 0.8)).Unit, size * rng:NextNumber(0.65, 1.15), if character then tint(character, i / count) else hue(i / count), rng:NextNumber(0, 0.05) }
	end
	Void.crystals(list, life)
end
-- A feather flies: `path(t)` gives its place for 0..1, it always points ahead.
function Void.quill(time: number, size: number, path: (number) -> (Vector3, Vector3?), done: ((Vector3, Vector3) -> ())?, n: number?, paint: Color3?, face: Vector3?)
	local color = paint or hue((n or 1) / 9)
	local part = Kit.mesh(if (n or 1) % 2 == 0 then "PrismShardA" else "PrismShardB", HIDDEN, 0.1, time + 0.3, lit(color))
	local core = Kit.mesh(if (n or 1) % 2 == 0 then "PrismCoreA" else "PrismCoreB", HIDDEN, 0.1, time + 0.3, lit(color:Lerp(WHITE, 0.8)))
	local tail = Void.beam(size * 0.16, color, time + 0.28, { clear = 0.1, bright = 2.2 })
	local last, way = path(0), up(1)
	during(time, function(t)
		local p, aim = path(t)
		local back = path(math.max(t - 0.14, 0))
		if aim then way = aim elseif (p - last).Magnitude > 0.02 then way = (p - last).Unit end
		last = p
		local cf, k = Kit.upright(p - way * size * 0.5, way, face or up(1)), math.min(0.2 + t * 5, 1)
		Kit.put(part, cf, V(size * 1.35, size, size * 2) * k)
		Kit.put(core, cf, V(size * 1.35, size, size * 2) * k)
		tail.set(back, p, if aim then 0 else 1)
	end, function()
		part:Destroy()
		core:Destroy()
		local from = path(0.86)
		during(0.2, function(t) tail.set(from:Lerp(last, t), last, 1 - t) end)
		if done then done(last, way) end
	end)
end

-- The two signs of the devourer: a tear in the air and a small black hole.
-- A tear stands along `axis` and always turns its broad side to the camera, or, with `face`, lies in one plane.
function Void.rift(at: Vector3, axis: Vector3, tall: number, wide: number, life: number, paint: Color3, face: Vector3?)
	local part, images = Kit.picture(ID.PrismRift, 2, life + 0.1)
	for _, image in images do image.ImageColor3 = paint:Lerp(WHITE, 0.25) end
	during(life, function(t)
		local now = t * life
		local open = smooth(0, 0.09, now) * (1 + 0.3 * math.exp(-now * 9) * math.sin(now * 34)) * (1 - smooth(life - 0.13, life, now))
		local camera = workspace.CurrentCamera
		if camera and (camera.CFrame.Position - at).Magnitude < 9 then open = 0 end -- one never flies through it
		local normal = face or (if camera then camera.CFrame.Position - at else V(0, 0, 1))
		local x = axis:Cross(normal)
		x = if x.Magnitude > 0.01 then x.Unit else V(1, 0, 0)
		part.CFrame, part.Size = CFrame.fromMatrix(at, x, axis), V(wide * open + 0.01, tall * (0.55 + 0.45 * math.min(open, 1)) + 0.01, 0.05)
	end, function() part:Destroy() end)
end
-- A hole opens, swallows what is near and falls into itself. `goal`: a part it stays on.
function Void.hole(at: Vector3, size: number, life: number, character: Model?, goal: BasePart?)
	local s = if character then states[character] else nil
	local shade = if s then WHITE:Lerp(s.main:Lerp(WHITE, 0.35), s.mix) else WHITE
	local ring, rings = Kit.picture(ID.PrismHole, 1.4, life + 0.1)
	local disk, gas = Kit.picture(ID.PrismDisk, 1.7, life + 0.1)
	for _, list in { rings, gas } do for _, image in list do image.ImageColor3 = shade end end
	for i = 1, math.ceil(8 * FX.quality) do
		local way = around(i * 2.4, 1, 0.8 * math.sin(i * 1.9)).Unit
		task.delay(life * 0.55 * i / 8, function() Void.ray(at + way * size * 5, at + way * size, size * 0.22, hue(i / 8), 0.2, { grow = 0.12 }) end)
	end
	during(life, function(t)
		local now = t * life
		if goal and goal.Parent then at = goal.Position end
		local k = smooth(0, 0.12, now) * (1 + 0.25 * math.exp(-now * 8) * math.sin(now * 30)) * (1 - smooth(life - 0.1, life, now)) + 0.003
		local camera = workspace.CurrentCamera
		local face = CFrame.lookAt(at, if camera then camera.CFrame.Position else at + V(0, 0, 1)) * A(0, 0, -0.16)
		local wide = size * 1024 / 150 * k
		ring.CFrame, ring.Size = face, V(wide, wide, 0.05)
		disk.CFrame, disk.Size = face * A(math.pi / 2 - 0.3, 0, 0) * A(0, 0, -now * 9), V(wide * 0.95, wide * 0.95, 0.05)
	end, function()
		ring:Destroy()
		disk:Destroy()
	end)
end

-- The light of his sword without its body: a blade that flies, falls or stands somewhere. path: where its hand is (point along +Y) and how long it is, 0 to 1.
function Void.ghost(life: number, paint: Color3, path: (number) -> (CFrame, number), clear: number?)
	local part = Kit.mesh("PrismBrandLit", HIDDEN, 0.1, life + 0.1, lit(paint:Lerp(WHITE, 0.4)))
	during(life, function(t)
		local cf, long = path(t)
		part.Transparency = math.max(clear or 0.2, smooth(0.75, 1, t))
		Kit.put(part, cf, V(long, long, long * 1.4) + Vector3.one * 0.005)
	end, function() part:Destroy() end)
end
-- A blade falls out of the sky, sticks in the floor and goes out.
function Void.plant(foot: Vector3, lean: Vector3, long: number, stay: number, paint: Color3)
	local way = (lean - up(1)).Unit
	local fall, whole = 0.13, 0.13 + stay
	Void.ghost(whole, paint, function(t)
		local now = t * whole
		local k = math.min(now / fall, 1)
		local shiver = 0.05 * math.exp(-math.max(now - fall, 0) * 11) * math.sin(now * 80) * k
		return Kit.upright(foot - way * (long * 0.9 + 22 * (1 - k * k)), way, V(0, 0, 1)) * A(0, 0, shiver), long
	end, 0.08)
	task.delay(fall, function()
		Void.flare(foot + up(0.3), long * 0.5, 0.22, nil, { paint, paint:Lerp(WHITE, 0.5) })
		Kit.floor(foot, ID.PrismWheel, long * 0.3, long * 0.75, 0.1, stay, paint, { bright = 1.7, high = 0.2 })
	end)
end
-- The wheel of all colours stands up in the air and turns: the sign that a power of his has struck.
function Void.dial(at: Vector3, size: number, life: number, paint: Color3, goal: BasePart?)
	local part, images = Kit.picture(ID.PrismWheel, 1.8, life + 0.1)
	for _, image in images do image.ImageColor3 = paint:Lerp(WHITE, 0.35) end
	during(life, function(t)
		local now = t * life
		if goal and goal.Parent then at = goal.Position end
		local camera = workspace.CurrentCamera
		local wide = size * (1 - math.exp(-now * 16) * math.cos(now * 22)) * (1 - 0.6 * smooth(0.75, 1, t)) + 0.01
		part.CFrame, part.Size = CFrame.lookAt(at, if camera then camera.CFrame.Position else at + V(0, 0, 1)) * A(0, 0, now * 3 + 2 * math.exp(-now * 9)), V(wide, wide, 0.05)
		for _, image in images do image.ImageTransparency = 0.1 + 0.9 * smooth(0.6, 1, t) end
	end, function() part:Destroy() end)
end
-- A flower of feathers opens out of one point.
function Void.bloom(at: Vector3, size: number, life: number, character: Model)
	local count = math.max(math.ceil(12 * FX.quality), 6)
	local list = {}
	for i = 1, count do list[i] = Kit.mesh(if i % 2 == 0 then "PrismShardA" else "PrismShardB", HIDDEN, 0.1, life + 0.1, lit(tint(character, i / count):Lerp(WHITE, 0.12))) end
	during(life, function(t)
		local now = t * life
		local camera = workspace.CurrentCamera
		local face = CFrame.lookAt(at, if camera then camera.CFrame.Position else at + V(0, 0, 1))
		for i, part in list do
			local inner = i % 2 == 0
			local on = smooth(if inner then 0.05 else 0, if inner then 0.26 else 0.18, now)
			local long = size * (if inner then 0.62 else 1) * on * (1 + 0.12 * math.sin(math.min(now * 9, math.pi)))
			local cf = face * A(0, 0, i / count * TAU + now * 0.9) * A(-0.9 + 0.75 * on, 0, 0) * C(0, size * 0.08 + size * 0.7 * smooth(0.7, 1, t), 0)
			part.Transparency = smooth(0.6, 1, t)
			Kit.put(part, cf, V(long * 1.7, long, long) + Vector3.one * 0.005)
		end
	end, function() for _, part in list do part:Destroy() end end)
end

-- What he wears ------------------------------------------------------------------------------------------------------------------------------------
function Void.wings(character: Model, open: number, time: number) -- they spread for a while
	local s = states[character]
	if not s then return end
	local mark = os.clock()
	s.goal, s.mark = open, mark
	task.delay(time, function() if s.mark == mark then s.goal = 0 end end)
end
function Void.beat(character: Model) -- one hard beat of the wings
	local s = states[character]
	if s then s.beat = os.clock() end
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
function Void.shut(character: Model, time: number) -- the eye over his head is gone for so long
	local s = states[character]
	if s then s.blind = os.clock() + time end
end
function Void.draw(character: Model, time: number) -- the blade points ahead for so long, afterwards it hangs behind him again
	local s = states[character]
	if s then s.drawn = math.max(s.drawn, os.clock() + time) end
end
local FEATHERS = 7
local ARM = 2.5 -- how long the bone of a wing is
local function bone(k: number): Vector3 return V(k, 0.86 * k ^ 0.7 - 0.24 * k ^ 3, 0) end -- the same curve as in src/prism_meshes.py
function Void.wing(chest: CFrame, mid: number, side: number, open: number, flap: number): CFrame
	return chest * C(side * 0.42, 0.5 + mid, 0.62) * A(0, side * -(0.5 - 0.34 * open + flap * 0.14), 0) * A(0.12, 0, 0) * A(0, 0, side * (-0.3 + 0.62 * open + flap * 0.2))
end
function Void.feather(root: CFrame, side: number, i: number, open: number, sway: number): (CFrame, number)
	local k = (i - 1) / (FEATHERS - 1) -- 0: the outermost
	local at = bone(1 - 0.78 * k) * ARM
	local shut, wide = 118 + 42 * k, 14 + 108 * k ^ 0.85
	local angle = math.rad(shut + (wide - shut) * open) + sway * (0.03 + 0.06 * open)
	local long = (4.7 - 2.3 * k) * (0.8 + 0.35 * open) * (if i % 2 == 0 then 0.86 else 1)
	return root * C(side * at.X, at.Y, 0.04 + 0.05 * i) * A(0, 0, -side * angle), long
end
Void.aura = Kit.aura("void", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local state = { open = 0.5, goal = 0, full = 1, much = 1, edge = 1, blade = 1, beat = -9, drawn = 0, point = 0, mix = 0, blind = 0, main = WHITE, pale = WHITE, flash = 0 } :: any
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
	local rich = FX.quality >= 0.6
	local mine: { BasePart }, glows: { { any } } = {}, {} -- everything that hangs on him; what changes its colour, and how far round the ring
	local function wearing(name: string, props: { [string]: any }?): BasePart
		local part = keep(Kit.mesh(name, HIDDEN, 0.1, 1e6, props))
		table.insert(mine, part)
		return part
	end
	local function glowing(name: string, x: number, white: number?): BasePart
		local part = wearing(name, lit(WHITE))
		table.insert(glows, { part, x, white or 0 })
		return part
	end
	local function pair(name: string, x: number, left: boolean?): { BasePart } return { wearing("Prism" .. name .. (if left then "L" else "")), glowing("Prism" .. name .. "Lit" .. (if left then "L" else ""), x, 0.1) } end
	local function wear(list: { BasePart }, cf: CFrame, size: Vector3) for _, part in list do Kit.put(part, cf, size) end end
	local plate, crown, blade = pair("Plate", 0), pair("Crown", 0.1), pair("Hilt", 0.02)
	local cuffs, caps, bones = { pair("Bracer", 0.05), pair("Bracer", 0.05) }, { pair("Pauldron", 0.05), pair("Pauldron", 0.05, true) }, { pair("Bone", 0), pair("Bone", 0, true) }
	local shards, cores, plumes = {}, {}, {}
	for i = 1, 2 do
		for n = 1, FEATHERS do
			local x, kind = 0.62 * (1 - (n - 1) / (FEATHERS - 1)), if n % 2 == 0 then "A" else "B"
			local at = (i - 1) * FEATHERS + n
			shards[at] = glowing("PrismShard" .. kind, x)
			if rich or n % 2 == 1 then cores[at] = glowing("PrismCore" .. kind, x, 0.72) end
		end
	end
	-- his blade: four splinters over the hilt, and a sheet of light round them
	local splinters = {}
	for i = 1, 4 do splinters[i] = { wearing("PrismSplinter" .. i), wearing(`PrismSplinter{i}Lit`, lit(WHITE)) } end
	local shine = Kit.carrier(keep, 0.2)
	table.insert(mine, shine)
	local root0, tip0 = Instance.new("Attachment"), Instance.new("Attachment")
	root0.Parent, tip0.Parent = shine, shine
	local sheet = Instance.new("Beam")
	sheet.Attachment0, sheet.Attachment1, sheet.Texture, sheet.TextureMode, sheet.TextureLength, sheet.TextureSpeed = root0, tip0, ID.PrismPlume, Enum.TextureMode.Stretch, 1, 0
	sheet.FaceCamera, sheet.LightEmission, sheet.LightInfluence, sheet.Brightness, sheet.ZOffset, sheet.Width0, sheet.Width1, sheet.Transparency = true, 1, 0, 1.2, -0.3, 1.5, 2.4, NumberSequence.new(0.45, 0.7)
	sheet.Parent = shine
	-- light behind the wings: this is what glows on every device
	local back = Kit.carrier(keep, 0.2)
	table.insert(mine, back)
	for i = 1, if rich then 6 else 2 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = back, back
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = a, b, ID.PrismPlume, Enum.TextureMode.Stretch, 1, 0
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset, beam.Transparency = true, 1, 0, 1.3, -0.6, NumberSequence.new(0.35, 0.75)
		beam.Parent = back
		plumes[i] = { a = a, b = b, beam = beam }
	end
	local dust = Kit.carrier(keep, V(7, 5, 3)) -- small squares of light and sparks hang round him
	table.insert(mine, dust)
	for i = 0, 2 do
		Kit.emitter(dust, { Texture = if i == 1 then ID.DawnChip else ID.PrismFrame, Color = colors(HUES[i * 3 + 1], HUES[i * 3 + 2], HUES[i * 3 + 3]), LightEmission = 0.8, LightInfluence = 0, Brightness = 2.2, Rate = if i == 1 then 7 else 2.2, Lifetime = range(1, 2), Speed = range(0.2, 1.1),
			Acceleration = up(1.2), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-120, 120), Size = if i == 1 then seq(0, 0.3, 0.2, 0) else seq(0, 0.75, 0.6, 0) })
	end
	-- the wheel under his feet and the eye over his head
	local wheel = keep(FX.anchor(HIDDEN, V(8.5, 0.05, 8.5), 1e6))
	table.insert(mine, wheel)
	local disc = Instance.new("Decal")
	disc.Face, disc.Texture, disc.Transparency, disc.Parent = Enum.NormalId.Top, ID.PrismWheel, 1, wheel
	local eye, irises = Kit.picture(ID.PrismEye, 1.9, 1e6)
	keep(eye)
	table.insert(mine, eye)
	-- what he has stolen: three stones turn round his left hand in the colour of its hero
	local loot = {}
	for i = 1, 3 do loot[i] = wearing("PrismCrystal", lit(WHITE)) end
	local floor, looked, painted, faded, gone = root.Position.Y - 3, -1, -1, 0, false
	local own = character == game:GetService("Players").LocalPlayer.Character
	return function(dt, t)
		local hidden = chest.LocalTransparencyModifier > 0.9 or chest.Transparency > 0.9 -- under the ground, turned into something else, taken by an ultimate: nothing of him may hang in the air
		if hidden ~= gone then
			gone = hidden
			Void.aura.veil(character, hidden)
			for _, e in dust:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = not hidden end end
			for _, p in plumes do p.beam.Enabled = not hidden end
			sheet.Enabled = not hidden
			if hidden then for _, part in mine do Kit.hide(part) end end
		end
		if hidden then return end
		local now = os.clock()
		state.open += (state.goal - state.open) * math.min(dt * 10, 1)
		state.much += (state.full - state.much) * math.min(dt * 9, 1)
		state.blade += (state.edge - state.blade) * math.min(dt * 16, 1)
		state.point += ((if now < state.drawn then 1 else 0) - state.point) * math.min(dt * 18, 1)
		local arrive, grow = 1 - smooth(0, 0.6, t), 0.3 + 0.7 * smooth(0.05, 0.5, t) -- the pieces come flying and close round him
		local speed = (root.AssemblyLinearVelocity * FLAT).Magnitude
		local run = math.min(speed / 22, 1)
		local beaten = math.clamp((now - state.beat) / 0.45, 0, 1)
		local flap = math.sin(t * 2.1) * (0.35 + 0.45 * state.open) + 2.6 * math.sin(beaten * TAU) * (1 - beaten)
		local open = math.clamp(0.7 + 0.06 * math.sin(t * 2.1 - 0.5) - 0.24 * run + 0.3 * state.open, 0, 1)

		wear(plate, chest.CFrame * C(0, 0.04 + mid * 0.2, -4 * arrive), V(1.03 * chest.Size.X / 2, chest.Size.Y / 1.72, 1.05 * chest.Size.Z) * grow)
		wear(crown, head.CFrame * C(0, 0.06 + 2 * arrive, 0), V(0.62, 0.6, 0.62) * grow * (if old then 1 else 0.98))
		for i = 1, 2 do
			local side = if i == 1 then 1 else -1
			local low = if arms[i].Name == "Right Arm" or arms[i].Name == "Left Arm" then -0.42 else -0.06
			wear(cuffs[i], arms[i].CFrame * C(side * 3 * arrive, low, 0) * A(0, -side * math.pi / 2, 0), V(0.54, 0.46, 0.54) * grow)
			wear(caps[i], shoulders[i].CFrame * C(side * (0.02 + 3 * arrive), if old then 0.5 else 0.32, 0) * A(0, -side * math.pi / 2, 0) * A(-0.1, 0, 0), V(0.86, 0.8, 0.88) * grow)
			local wing = Void.wing(chest.CFrame, mid, side, open, flap)
			wear(bones[i], wing, V(ARM, ARM, ARM * 1.1) * grow)
			for n = 1, FEATHERS do
				local cf, long = Void.feather(wing, side, n, open, math.sin(t * 2.1 - 0.5 - n * 0.3) - flap * 0.6)
				local size, at = long * grow * math.max(state.much, 0.01), (i - 1) * FEATHERS + n
				if side < 0 then cf *= A(0, math.pi, 0) end -- the hooks of both wings look down
				local scale = V(size * 1.75, size, size * 1.6)
				Kit.put(shards[at], cf, scale)
				if cores[at] then Kit.put(cores[at], cf, scale) end
				local p = plumes[(i - 1) * #plumes / 2 + (n + 1) // 2]
				if n % 2 == 1 and p and (n + 1) // 2 <= #plumes / 2 then
					p.a.WorldPosition, p.b.WorldPosition = (cf * C(0, -size * 0.12, 0.3 * (if side < 0 then -1 else 1))).Position, (cf * C(0, size * 1.25, 0.3 * (if side < 0 then -1 else 1))).Position
					p.beam.Width0, p.beam.Width1 = size * 0.5, size * 0.75
					p.x = 0.62 * (1 - (n - 1) / (FEATHERS - 1))
				end
			end
		end
		back.CFrame = root.CFrame
		dust.CFrame = root.CFrame * C(0, 1, 0.8)
		if now - looked > 0.1 then
			looked = now
			floor = Kit.ground(root.Position).Y
		end
		local high = root.Position.Y - floor
		-- The sword goes on where the arm ends: he only lifts the wrist so far that its point stays over the floor.
		local palm = (arms[1].CFrame * C(0, if old then -0.95 else -0.5, 0)).Position
		local k = math.max(state.blade, 0.001) * grow
		local long = 6.6 * k
		local ahead = arms[1].CFrame:VectorToWorldSpace(V(0, -0.94, -0.34 * state.point)) + root.CFrame:VectorToWorldSpace(V(0.9, 0, 0)) * (1 - state.point)
		local flatly = ahead * FLAT
		flatly = if flatly.Magnitude > 0.05 then flatly.Unit else root.CFrame.RightVector
		local lowest = math.clamp((palm.Y - floor - 0.5) / math.max(long, 1), -0.2, 0.95)
		local steep = math.max(ahead.Unit.Y, -lowest)
		local way = (flatly * math.sqrt(1 - steep * steep) + up(steep)).Unit
		state.way = if state.way then state.way:Lerp(way, math.min(dt * (12 + 40 * state.point), 1)) else way
		way = if state.way.Magnitude > 0.1 then state.way.Unit else way
		local grip = Kit.upright(palm, way, root.CFrame.LookVector * 0.86 - up(0.5)) -- its broad side to the camera
		if state.point > 0.5 ~= state.tight then -- the splinters snap together, or let go of each other
			state.tight, state.turned = state.point > 0.5, now
		end
		local since = now - (state.turned or -9)
		wear(blade, grip, V(6.4 * math.min(k, 1.5), long, 6.4 * math.min(k, 1.5)))
		local loose = 1 - state.point
		for i, pieces in splinters do
			local apart = loose * (0.016 * i + 0.011 * math.sin(t * 1.9 - i * 0.9)) + 0.05 * i * math.exp(-since * 9) * math.sin(math.min(since * 14, math.pi)) * (if state.tight then 1 else 0)
			local spin = if state.tight then 0 else TAU * smooth(0.05 * i, 0.4 + 0.07 * i, since) -- letting go, each of them turns once round itself
			local cf = grip * C(loose * 0.05 * math.sin(t * 1.4 - i * 1.1), long * apart, 0) * A(0, spin + loose * 0.16 * math.sin(t * 1.3 - i * 0.8), 0)
			for _, part in pieces do Kit.put(part, cf, V(6.4 * math.min(k, 1.5), long, 6.4 * math.min(k, 1.5))) end
		end
		shine.CFrame = grip
		root0.WorldPosition, tip0.WorldPosition = palm + way * long * 0.08, palm + way * long * (1.06 + 0.06 * loose)
		sheet.Width0, sheet.Width1 = 1.7 * k, 2.4 * k

		local near = 1 - smooth(5, 14, high)
		wheel.CFrame = C(root.Position.X, floor + 0.09, root.Position.Z) * A(0, t * 0.5, 0)
		disc.Transparency = 1 - 0.85 * near * smooth(0.2, 0.7, t)
		local camera = workspace.CurrentCamera
		local over = head.Position + up(4.3 + 0.15 * math.sin(t * 1.7)) -- so high that it never hides whom he aims at
		if camera then eye.CFrame = CFrame.lookAt(over, camera.CFrame.Position) * A(0, 0, -t * 1.3) end
		local width = (2.5 + 0.12 * math.sin(t * 3) + 1.6 * state.flash) * smooth(0.3, 0.8, t) * (if now < state.blind then 0.001 else 1)
		eye.Size = V(width, width, 0.05)
		state.flash *= math.exp(-dt * 5)

		local kind = Heroes.stolen(character)
		local hero = kind and Heroes.list[kind]
		if hero then
			if state.kind ~= kind then state.flash = 1 end
			local h, sat, value = hero.main:ToHSV() -- his colour, but as strong as it can be: brown or sand would only look white
			state.main = Color3.fromHSV(h, math.min(sat * 1.3 + 0.12, 1), math.max(value, 0.85))
			state.pale = Color3.fromHSV((h + 0.05) % 1, math.min(sat * 1.1 + 0.08, 1), 1)
		end
		state.kind = kind
		state.mix += ((if hero then 1 else 0) - state.mix) * math.min(dt * 5, 1)
		if own and math.abs(state.point - faded) > 0.04 then -- in a fight one looks through one's own wings
			faded = state.point
			for _, list in { shards, cores } do for _, part in list do part.Transparency = 0.32 * faded end end
		end
		if now - painted > 0.05 then -- colours need not change with every picture
			painted = now
			for _, g in glows do g[1].Color = toned(tint(character, g[2]):Lerp(WHITE, math.min(g[3] + 0.3 * state.flash, 1))) end
			for _, p in plumes do p.beam.Color = ColorSequence.new(tint(character, p.x or 0)) end
			local whole = WHITE:Lerp(state.pale:Lerp(state.main, 0.5), state.mix)
			for i, pieces in splinters do -- all colours along the blade, and a pulse of light that runs from the hand to the point
				local pulse = math.exp(-((t * 2.4 - i) % 6) * 3.2)
				pieces[2].Color = toned(tint(character, 0.05 + i * 0.13):Lerp(WHITE, math.min(0.1 + 0.55 * pulse + 0.3 * state.flash + 0.6 * math.exp(-(now - (state.turned or -9)) * 7), 1)))
			end
			sheet.Color = colors(tint(character, 0.1), tint(character, 0.55))
			disc.Color3 = Color3.new(whole.R * 1.5, whole.G * 1.5, whole.B * 1.5)
			for _, image in irises do image.ImageColor3 = whole end
		end
		for i, part in loot do
			if not hero then
				if part.CFrame.Position.Y > -400 then Kit.hide(part) end
				continue
			end
			local a = t * 4 + i / 3 * TAU
			part.Color = toned(hero.main:Lerp(WHITE, 0.15))
			Kit.put(part, C(Kit.palm(limbs.left) + around(a, 1.1, 0.3 * math.sin(a * 0.5 + i))) * A(0.3, a * 1.5, 0), V(0.55, 0.42, 0.55))
		end
	end
end)

-- What gives a blow its weight for the one who strikes: the picture jumps towards it.
local function kick(c: any, at: Vector3, power: number, time: number?)
	Kit.shake(at, power, time or 0.35)
	if c.own then FX.punchFov(4 + 3 * power, 0.4) end
end

function Void.entrance(character: Model, root: BasePart) -- the eye opens in the sky, all colours pour out of it into one place, and out of that he opens his wings
	local floor = Kit.ground(root.Position)
	Kit.sound(root, "VoidGlint", 0.8, 0.8)
	local sky, images = Kit.picture(ID.PrismEye, 1.9, 1.3)
	during(1.2, function(t)
		local wide = 15 * smooth(0, 0.2, t) * (1 - smooth(0.6, 1, t))
		sky.CFrame, sky.Size = C(floor + up(16)) * A(math.pi / 2, 0, 0) * A(0, 0, t * 7), V(wide, wide, 0.05)
		for _, image in images do image.ImageTransparency = smooth(0.7, 1, t) end
	end, function() sky:Destroy() end)
	for i = 1, 9 do
		task.delay(0.1 + i * 0.04, function()
			local a = i / 9 * TAU
			Void.ray(floor + around(a, 3.6, 15.5), floor + around(a + 0.5, 1.6), 1.1, hue(i / 9), 0.5, { grow = 0.1 })
		end)
	end
	task.delay(0.55, function()
		if not root.Parent then return end
		Void.wings(character, 1, 1.1)
		Void.beat(character)
		Void.seal(floor, 17, 1.6)
		Void.crack(floor, 12, 1.4, HUES[8])
		Void.flare(floor + up(1), 13, 0.5)
		Void.ring(floor, 7, 10, 2.2, 1.1)
		comets(floor + up(2.4), 14, 1.1, 44, 1)
		Void.frames(floor + up(3), 14, 1.5, 22, 1)
		Kit.shake(floor, 2.4, 0.4)
		Kit.sound(root, "VoidWing", 1.1, 0.8)
		Kit.sound(root, "VoidDrop", 0.8, 0.7)
	end)
end

function Void.charge(character: Model, root: BasePart, slot: string, time: number)
	local list = Void.paints(character, 6)
	if slot == "ult" then
		Void.wings(character, 1, time + 5.6)
		Void.beat(character)
		return
	end
	Void.draw(character, time + 0.9)
	Kit.sound(root, "VoidGlint", 0.6, if slot == "skill" then 0.7 else 1)
	if slot == "rain" or slot == "four" then
		Void.wings(character, 1, time + 1)
		if slot == "rain" then Void.beat(character) end
	end
	if slot == "five" then return end
	Kit.floor(Kit.ground(root.Position), ID.PrismWheel, 15, 5, math.max(time, 0.2), time + 0.25, list[1], { bright = 1.5, high = 0.2, close = 0.2 }) -- the light runs together under him
	local limbs = Kit.limbs(character)
	local hand = if slot == "wave" then limbs.left else limbs.right
	for i = 1, 8 do -- and in his hand
		task.delay(time * 0.7 * (i - 1) / 8, function()
			if not root.Parent then return end
			local at = Kit.palm(hand)
			Void.ray(at + around(i * 2.3, rng:NextNumber(3, 5), rng:NextNumber(-1.4, 3)), at, 0.42, list[i % #list + 1], 0.18, { grow = 0.12 })
		end)
	end
end

-- His plain blows -----------------------------------------------------------------------------------------------------------------------------
function Void.swing(root: BasePart, index: number)
	local character = root.Parent :: Model
	Void.draw(character, 0.95)
	Kit.sound(root, "Whoosh", 0.8, 0.8 + index * 0.06)
	if index == 4 then
		Void.sword(character, 1.45, 0.7)
		Void.wings(character, 1, 0.5)
	end
end
function Void.strike(root: BasePart, index: number)
	local character = root.Parent :: Model
	local look = flat(root.CFrame.LookVector, -Vector3.zAxis)
	local side = look:Cross(up(1))
	local at = root.Position + up(0.5)
	local a, b = tint(character, 0), tint(character, 0.22)
	for i = 1, if index == 4 then 3 else 2 do -- his blade strikes more than once: swords of light follow it, each in its own colour
		task.delay(0.045 * i, function()
			local from, to = if index < 3 then 80 else -35, if index < 3 then -80 else 120
			if index == 2 or index == 4 then from, to = to, from end
			local shift = if index == 4 then side * (i - 2) * 3.4 else V(0, 0, 0)
			Void.ghost(0.24, tint(character, 0.2 + i * 0.27), function(t)
				local a = math.rad(from + (to - from) * smooth(0, 0.8, t))
				local way = if index < 3 then look * math.cos(a) + side * math.sin(a) + up(0.12 * i) else look * math.cos(a) + up(math.sin(a)) + side * 0.18 * (i - 1.5)
				return Kit.upright(at + shift + way.Unit * (1.4 + 0.5 * i), way, up(1)), 7.6 + 0.9 * i
			end, 0.1)
		end)
	end
	if index < 3 then -- from side to side: two crescents, one inside the other
		local way = if index == 1 then 1 else -1
		local tilt = CFrame.fromMatrix(at + look * 1.6, side, look, side:Cross(look)) * A(math.rad(24), math.rad(16 * way), 0) -- lifted a little: from behind one looks onto it
		Void.arc(tilt * A(0, 0, math.rad(55 * way)), 5, 9.5, 0.3, a, -75 * way)
		Void.arc(tilt * A(0, 0, math.rad(30 * way)) * C(0, 0, 0.35), 3.8, 7.2, 0.26, b, -60 * way)
		comets(at + look * 6, 4, 0.6, 30, 0.45, { way = (look - side * way * 0.6).Unit, spread = 34, paints = { a, b } })
		Kit.sound(root, "VoidCut", 0.45, 1.3 + index * 0.1)
	elseif index == 3 then -- upwards
		local stand = CFrame.fromMatrix(at + look * 1.4 + up(0.6), up(1), look, up(1):Cross(look)) * A(0, 0.7, 0)
		Void.arc(stand * A(0, 0, math.rad(60)), 5, 9.5, 0.32, a, -80)
		Void.arc(stand * C(0, 0, 0.5) * A(0, 0, math.rad(40)), 4, 7.4, 0.28, b, -70)
		comets(at + look * 4, 6, 0.7, 34, 0.55, { way = (up(1.4) + look * 0.5).Unit, spread = 30, paints = { a, b } })
		Kit.sound(root, "VoidCut", 0.5, 1.1)
	else -- the whole sword comes down: the floor breaks open and stones of light run on from there
		local goal = Kit.ground(root.Position + look * 7)
		local stand = CFrame.fromMatrix(at + look * 1.2, up(1), look, up(1):Cross(look)) * A(0, -0.6, 0)
		Void.arc(stand * A(0, 0, math.rad(-50)), 7, 11.5, 0.36, a, 80)
		Void.arc(stand * A(0, 0.3, math.rad(-35)), 5.5, 9, 0.3, b, 70)
		Void.seal(goal, 11, 1, a)
		Void.crack(goal, 15, 1.3, b)
		Void.flare(goal + up(0.4), 9, 0.34, nil, Void.paints(character, 5))
		local list = {}
		for i = 1, math.ceil(8 * (0.5 + 0.5 * FX.quality)) do
			local s = if i % 2 == 0 then 1 else -1
			local way = side * s * rng:NextNumber(0.35, 0.8)
			list[i] = { Kit.ground(root.Position + look * (4 + i * 1.3) + side * s * 1.5), (up(1) + way + look * 0.3).Unit, rng:NextNumber(1.1, 1.7) + i * 0.1, tint(character, i / 9), i * 0.018 }
		end
		Void.crystals(list, 0.75)
		Kit.debris(goal, 8, 0.7, 26, 0.8, rgb(40, 44, 70))
		comets(goal + up(0.6), 9, 0.9, 40, 0.8, { paints = Void.paints(character, 4) })
		Kit.light(goal + up(3), a, 20, 2, 0.35)
		Kit.shake(goal, 2.6, 0.4)
		Kit.sound(root, "VoidDrop", 1, 0.8)
		Kit.sound(root, "VoidCut", 0.6, 0.8)
	end
end

-- R. The theft ----------------------------------------------------------------------------------------------------------------------------------------
-- A claw of light as big as a man shoots out of his hand, closes round the enemy and tears his power out of him.
function Void.cast.wave(c: any)
	local p = c.p
	local limbs = Kit.limbs(c.character)
	local goal = c.data.target and Kit.rootOf(c.data.target)
	local s = { over = false }
	c.grip = s
	Void.draw(c.character, 0)
	Kit.sound(c.root, "VoidRecall", 1, 0.7)
	Kit.sound(c.root, "VoidRise", 0.7, 1.6)
	local a, b = tint(c.character, 0.35), tint(c.character, 0.65)
	local life = p.fly + p.home + 0.12
	local claw = Kit.mesh("PrismHand", HIDDEN, 0.1, life)
	local shine = Kit.mesh("PrismHandLit", HIDDEN, 0.1, life, lit(a:Lerp(WHITE, 0.25)))
	local ropes = {}
	for i = 1, 3 do ropes[i] = Void.beam(if i == 1 then 1.5 else 0.8, if i == 1 then a elseif i == 2 then b else tint(c.character, 0.05), life, { bright = 2 }) end
	local start = Kit.palm(limbs.left)
	local function spot(): Vector3 return if goal and goal.Parent then goal.Position + up(0.3) else c.at + up(1.5) end
	Void.arc(CFrame.lookAlong(start + c.look * 1.5, up(1), c.look), 1, 3.4, 0.24, a, 60)
	during(life - 0.03, function(t)
		local now = t * (life - 0.03)
		local hand, there = Kit.palm(limbs.left), spot()
		local way = there - hand
		way = if way.Magnitude > 0.5 then way.Unit else c.look
		local k = math.min(now / p.fly, 1) ^ 1.7 -- slow at first, then it snaps shut
		local pull = if goal then smooth(p.fly + 0.05, p.fly + p.home, now) else smooth(p.fly, life - 0.03, now) -- with the power back into his hand
		local shut = smooth(p.fly * 0.8, p.fly + 0.04, now)
		local reach = k * (1 - pull ^ 1.6)
		local tip = hand:Lerp(there, reach) + up(3.2 * math.sin(reach * math.pi)) -- in a bow, so that he sees it fly
		local size = (2 + 6 * k) * (1 - 0.72 * pull) * (1 + 0.22 * math.exp(-math.max(now - p.fly, 0) * 16) * shut)
		local cf = Kit.upright(tip - way * size * (0.95 - 0.25 * shut), way, up(1)) * A(0, (1 - k) * 5, 0)
		local grown = V(size * (1.15 - 0.45 * shut), size, size * (1 + 0.8 * shut))
		Kit.put(claw, cf, grown)
		Kit.put(shine, cf, grown)
		local wrist = cf.Position
		for i, r in ropes do
			local turn = i * 2.1 + now * 16
			local off = if i == 1 then V(0, 0, 0) else (c.look:Cross(up(1)) * math.cos(turn) + up(math.sin(turn))) * 0.8
			r.set(hand, wrist + off, 1 - 0.5 * pull)
		end
	end, function()
		claw:Destroy()
		shine:Destroy()
	end)
	task.delay(p.fly, function()
		local there = spot()
		if goal then
			Void.flare(there, 7, 0.26, nil, { a, b, WHITE })
			Void.arc(CFrame.lookAlong(there, up(1), c.look), 2, 6.5, 0.3, a, 90)
			comets(there, 7, 0.8, 32, 0.5, { paints = { a, b } })
			kick(c, there, 1.8, 0.3)
			Kit.sound(there, "VoidHit", 1, 0.6)
			Kit.sound(there, "VoidCut", 0.6, 0.7)
		else
			Void.frames(there, 8, 1, 12, 0.5)
		end
	end)
end
function Void.cue.wave(c: any, what: string, target: any, kind: string?)
	if c.grip then c.grip.over = true end
	local root = Kit.rootOf(target)
	if what ~= "loot" or not root or not kind or not Heroes.list[kind] then return end
	local p, hero = c.p, Heroes.list[kind]
	local limbs = Kit.limbs(c.character)
	local from = root.Position + up(0.6)
	local paints = { hero.main, hero.pale, hero.main }
	comets(from, 9, 1, 34, 0.7, { paints = paints })
	Void.frames(from, 9, 1.1, 18, 0.7, paints)
	Kit.sound(from, "VoidShatter", 0.9, 1)
	-- the power itself: a stone of light in the colour of its hero, torn out of the chest, with three trails twisted round it
	Void.dial(from, 11, p.home + 0.15, hero.main, root) -- the wheel turns behind him like a lock that is being opened
	local stone, heart = Kit.mesh("PrismCrystal", HIDDEN, 0.1, p.home + 0.2, lit(hero.main)), Kit.mesh("PrismCrystal", HIDDEN, 0.1, p.home + 0.2, lit(hero.pale:Lerp(WHITE, 0.6)))
	stone.Transparency = 0.25
	local rays = {}
	for i = 1, 3 do rays[i] = Void.beam(0.8, if i == 1 then hero.pale else hero.main, p.home + 0.25, { bright = 2.2 }) end
	local function path(t: number): Vector3 return from:Lerp(Kit.palm(limbs.left), t) + up(4.2 * math.sin(t * math.pi)) end
	during(p.home, function(t)
		local k = math.max(t - 0.12, 0) / 0.88 -- it holds on for a moment
		k = k * k
		local at, size = path(k), 1.7 * smooth(0, 0.15, t) * (1 - 0.45 * t)
		local cf = C(at) * A(t * 6, t * 8, 0)
		Kit.put(stone, cf, V(size * 1.3, size, size * 1.3))
		Kit.put(heart, cf, V(size * 0.7, size * 0.8, size * 0.7))
		for i, r in rays do
			local a = t * 12 + i / 3 * TAU
			r.set(path(math.max(k - 0.34, 0)) + around(a - 1.4, 1, 0.5 * math.sin(a - 1.4)), at + around(a, 0.4, 0.3 * math.sin(a)), 1)
		end
	end, function()
		stone:Destroy()
		heart:Destroy()
		if not c.root.Parent then return end
		local hand, floor = Kit.palm(limbs.left), Kit.ground(c.root.Position)
		Void.wings(c.character, 1, 0.8) -- the attribute comes now: wings, seams, wheel and eye take the colour
		Void.beat(c.character)
		Void.bloom(hand, 4.2, 0.6, c.character)
		Void.seal(floor, 14, 0.9, hero.main)
		Void.ring(floor, 5.5, 8, 1.3, 0.8, nil)
		comets(hand, 10, 0.8, 28, 0.6, { paints = paints, fall = 2 })
		Void.flare(hand, 5.5, 0.28, nil, paints)
		Kit.light(c.root, hero.main, 16, 2, 0.5)
		kick(c, hand, 1, 0.25)
		Kit.sound(c.root, "VoidGlint", 1.1, 1.1)
		Kit.sound(c.root, "VoidWing", 0.9, 1)
	end)
end

-- T. The feathers ---------------------------------------------------------------------------------------------------------------------------------------
-- They leave the wings, stand round him like the hands of a clock, and then every one goes off like a shot.
function Void.cast.rain(c: any)
	local p, list = c.p, c.data.list :: { any }
	Kit.sound(c.root, "VoidWing", 1.2, 1)
	task.delay(0.04, Void.plumes, c.character, p.fan + 0.5)
	local side = c.look:Cross(up(1))
	local middle = c.root.Position + up(2.6) + c.look * 2.4 -- before him: nothing may stand between him and the camera
	local face = CFrame.fromMatrix(middle, side, up(1), -c.look)
	local wheel, images = Kit.picture(ID.PrismWheel, 1.7, p.fan + p.count * p.gap + 0.5)
	local whole = p.fan + p.count * p.gap + 0.3
	during(whole, function(t)
		local now = t * whole
		local wide = 11.5 * smooth(0, p.fan * 0.7, now)
		wheel.CFrame, wheel.Size = face * C(0, 0, 0.3) * A(0, 0, now * 2.4), V(wide, wide, 0.05)
		for _, image in images do
			image.ImageColor3, image.ImageTransparency = tint(c.character, 0):Lerp(WHITE, 0.6), 0.15 + 0.85 * smooth(whole - 0.3, whole, now)
		end
	end, function() wheel:Destroy() end)
	for i = 1, p.count do
		local goal = list[i]
		local root = if typeof(goal) == "Instance" then Kit.rootOf(goal) else nil
		local last = if root then root.Position elseif typeof(goal) == "Vector3" then goal else c.at
		local paint, wait = tint(c.character, i / p.count), p.fan + (i - 1) * p.gap
		local time, own = wait + p.fly, last + around(i * 2, 0.7, 0.4)
		local function stand(now: number): (Vector3, Vector3)
			local a = i / p.count * TAU + now * 2.4
			local out = side * math.cos(a) + up(math.sin(a))
			return middle + out * (2 + 4.4 * smooth(0, p.fan * 0.8, now)), out
		end
		local fired = stand(wait)
		Void.quill(time, 4, function(t)
			local now = t * time
			if now <= wait then
				local at, out = stand(now)
				local aim = smooth(wait - 0.09, wait, now)
				return at - (own - at).Unit * aim * 0.8, out:Lerp((own - at).Unit, aim).Unit
			end
			if root and root.Parent then own = root.Position + around(i * 2, 0.7, 0.4) end
			return fired:Lerp(own, ((now - wait) / p.fly) ^ 1.5)
		end, function(at, way)
			local final = i == p.count
			comets(at, if final then 9 else 3, if final then 1 else 0.6, if final then 38 else 26, 0.5, { way = -way, spread = 50, paints = { paint, paint:Lerp(WHITE, 0.5) } })
			Void.flare(at, if final then 9 else 4.4, if final then 0.32 else 0.2, if final then nil else -way, { paint, paint:Lerp(WHITE, 0.4) })
			if final then
				local floor = Kit.ground(at)
				Void.seal(floor, 13, 0.9)
				Void.ring(floor, 5, 8, 1.6, 0.8, c.character)
				Void.bloom(at + up(2.5), 7.5, 0.75, c.character)
				Void.arc(CFrame.lookAlong(at, up(1), way), 2, 7, 0.3, paint, 90)
				kick(c, at, 1.8, 0.35)
				Kit.sound(at, "VoidShatter", 1, 0.8)
			else
				if not root then Void.crack(Kit.ground(at), 4, 0.8, paint) end
				Kit.shake(at, 0.7, 0.1)
			end
			Kit.sound(at, "VoidHit", 0.5, 0.8 + i * 0.06)
		end, i, paint, c.look)
		task.delay(wait, function()
			Void.ray(fired, fired:Lerp(own, 0.35), 0.9, paint, 0.16, { grow = 0.04 })
			Kit.sound(fired, "Whoosh", 0.5, 1.3 + i * 0.05)
		end)
	end
end

-- G. The blade ----------------------------------------------------------------------------------------------------------------------------------------------
-- His sword grows as tall as a tower, hangs there for a blink and falls: behind it the floor opens in all colours.
function Void.cast.skill(c: any)
	local p, far = c.p, c.data.far :: number
	local root = c.root :: BasePart
	local limbs = Kit.limbs(c.character)
	local from = root.Position
	local floor = Kit.ground(from)
	local side = c.look:Cross(up(1))
	Void.sword(c.character, 0, 0.72)
	if c.own then FX.widen(9, 0.9) end
	Void.wings(c.character, -0.9, 0.9) -- folded: he must see what lies before him
	Kit.sound(root, "VoidCut", 1.3, 0.6)
	Kit.sound(root, "VoidRecall", 0.8, 1.2)
	local blade, edge = Kit.mesh("PrismBrand", HIDDEN, 0.1, 1.05), Kit.mesh("PrismBrandLit", HIDDEN, 0.1, 1.05, lit(tint(c.character, 0)))
	local rim = Void.beam(4.5, tint(c.character, 0.1), 1, { bright = 1.4, clear = 0.35 })
	local size = far + 4
	local function pose(k: number): CFrame -- k: 0 over his head, 1 on the floor
		local angle = math.rad(108 * (1 - k) - 2)
		local way = c.look * math.cos(angle) + up(math.sin(angle))
		return Kit.upright(Kit.palm(limbs.right) + c.look * (3 + 3 * k) + up(5 * (1 - k)), way, side) * A(0, -math.pi / 2 + 0.6, 0) -- it hangs before him, turned a little, so that one sees how broad it is
	end
	local function fall(now: number): number return math.clamp((now - p.fall * 0.45) / (p.fall * 0.55), 0, 1) ^ 2.2 end -- it grows, then it falls faster and faster
	for i = 1, math.ceil(7 * FX.quality) do -- the way it has come stands in the air for a moment, like a fan of all colours
		task.delay(p.fall * (0.5 + 0.5 * i / 7), function()
			local cf = pose(i / 7.5)
			Void.ray(cf.Position + cf.UpVector * size * 0.06, cf.Position + cf.UpVector * size, 2.8, tint(c.character, i / 7), 0.34, { clear = 0.3, grow = 0.01 })
		end)
	end
	during(0.95, function(t)
		local now = t * 0.95
		local grow, out = 0.14 + 0.86 * smooth(0, p.fall * 0.5, now), 1 - smooth(0.68, 0.94, now)
		local shiver = 0.012 * math.exp(-math.max(now - p.fall, 0) * 12) * math.sin(now * 90) * (if now > p.fall then 1 else 0)
		local cf = pose(fall(now) + shiver)
		local long = size * grow
		cf *= C(0, long * 0.14, 0) -- the end of the hilt is in his hand
		long *= 0.88
		Kit.put(blade, cf, V(long * 0.62 * out + 0.01, long, long * 0.7 * out + 0.01))
		Kit.put(edge, cf, V(long * 0.62 * out + 0.01, long, long * 0.7 * out + 0.01))
		rim.set(cf.Position + cf.UpVector * long * 1.05, cf.Position + cf.UpVector * long * 0.1, out)
	end, function()
		blade:Destroy()
		edge:Destroy()
	end)
	task.delay(p.fall, function()
		local a, b = floor + c.look * 3, Kit.ground(from + c.look * far)
		kick(c, floor + c.look * 10, 3.4, 0.5)
		Kit.sound(a, "VoidDrop", 1.3, 0.6)
		Kit.sound(a, "VoidFall", 1, 1)
		local _, seam = Dawn.seam(a, b, 6, 1.9, tint(c.character, 0), 1.8, 0.15)
		local _, hot = Dawn.seam(a, b, 2.6, 1.5, WHITE, 2, 0.19)
		Kit.tween(seam, 1.8, { Transparency = 1 })
		Kit.tween(hot, 1.3, { Transparency = 1 })
		local count = math.max(math.ceil(7 * FX.quality), 4)
		for i = 1, count do -- seven swords of light fall after it, one behind the other, and stay in the floor
			local s = if i % 2 == 0 then 1 else -1
			task.delay(0.06 + 0.055 * i, function()
				local foot = Kit.ground(from + c.look * (5 + (far - 5) * i / count) + side * s * (3 + 0.3 * i))
				Void.plant(foot, side * -s * 0.32 - c.look * 0.12, 10 + 7 * i / count, 0.95 - 0.04 * i, tint(c.character, i / count))
				Kit.sound(foot, "VoidHit", 0.45, 0.8 + 0.08 * i)
			end)
		end
		Void.dial(b + up(9), 19, 0.9, tint(c.character, 0.05)) -- and at its end the wheel rises: so high that he sees it over his own head
		local steps, list = math.ceil(far / 3.6), {}
		for i = 1, steps do -- stones break out along both sides of the cut, all colours one after the other
			for s = -1, 1, 2 do
				if FX.quality < 0.6 and (i + s) % 4 == 0 then continue end
				local ground = Kit.ground(from + c.look * (3 + i * 3.6) + side * s * rng:NextNumber(2.6, 3.6 + 0.2 * i))
				table.insert(list, { ground, (up(1) + side * s * rng:NextNumber(0.4, 0.8) + c.look * 0.25).Unit, rng:NextNumber(1.3, 2.4) + 2.2 * i / steps, tint(c.character, i / steps), i * 0.012 })
			end
		end
		Void.crystals(list, 1.15)
		for i = 1, math.ceil(9 * (0.5 + 0.5 * FX.quality)) do -- light shoots up out of the cut like a curtain, wider and wider
			task.delay(i * 0.014, function()
				for s = -1, 1, 2 do
					local foot = Kit.ground(from + c.look * far * (i / 9) + side * s * (1.4 + 0.35 * i))
					Void.ray(foot, foot + up(rng:NextNumber(9, 13) + i * 0.6) + side * s * (4 + 0.8 * i), 3.2, tint(c.character, i / 9 + 0.05 * s), 0.55, { grow = 0.09, clear = 0.1 })
				end
			end)
		end
		Kit.path(CFrame.lookAlong(from, c.look), far, math.ceil(far / 7), 0.12, function(i, ground)
			Void.crack(ground, 11, 1.3, tint(c.character, i / 6))
			Kit.debris(ground, 3, 0.8, 26, 0.9, rgb(40, 44, 70))
			comets(ground + up(0.5), 3, 0.9, 34, 0.8, { way = up(1), spread = 50, paints = Void.paints(c.character, 4) })
			Kit.light(ground + up(3), tint(c.character, i / 6), 14, 1.4, 0.35)
		end)
		Void.frames(Kit.spot(CFrame.lookAlong((a + b) / 2 + up(1.5), c.look), V(5, 2, far * 0.8), 1.3), 24, 1.5, 16, 1, Void.paints(c.character, 6))
	end)
end

-- Z. The tear --------------------------------------------------------------------------------------------------------------------------------------------------
-- He cuts the air open and is gone. Round the enemy one tear after the other opens, out of each comes his blade; he steps out behind them, and then every cut bursts at once.
local function veil(character: Model, on: boolean) -- his aura sees it and hides as well
	for _, item in character:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = if on then 1 else 0 end end
end
function Void.cast.four(c: any)
	local p, look = c.p, c.data.look :: Vector3
	local root = c.root :: BasePart
	local side = look:Cross(up(1))
	local middle, out = c.data.at + up(3), c.data.out + up(3) :: Vector3
	local door = c.from.Position + look * 3.4 + up(0.6)
	Void.draw(c.character, p.time + 0.5)
	Void.rift(door, up(1), 10.5, 5.4, 0.42, tint(c.character, 0.55))
	Void.arc(CFrame.lookAlong(door, look) * A(0, 0, 1.2), 2, 6, 0.24, tint(c.character, 0.5), 90)
	comets(door, 7, 0.8, 30, 0.45, { way = -look, spread = 50, paints = Void.paints(c.character, 4) })
	Kit.sound(root, "VoidCut", 1.2, 0.8)
	Kit.sound(root, "VoidRise", 0.8, 1.7)
	if c.own then
		FX.widen(12, p.out)
		local tone = Instance.new("ColorCorrectionEffect") -- as long as he is gone the world is dark
		tone.Name, tone.Parent = "RiftTone", game:GetService("Lighting")
		Later:AddItem(tone, p.time + 0.5)
		Kit.tween(tone, 0.12, { Saturation = -0.35, Contrast = 0.22, TintColor = rgb(176, 184, 236) })
		task.delay(p.time - 0.03, Kit.tween, tone, 0.12, { Saturation = 0, Contrast = 0, TintColor = WHITE })
	end
	task.delay(p.enter, function()
		if not c.character.Parent then return end
		veil(c.character, true)
		Void.flare(door, 5, 0.2, nil, Void.paints(c.character, 5))
		task.delay(p.out - p.enter, veil, c.character, false) -- whatever happens he is seen again
	end)
	for i = 1, p.cuts do
		local start = p.first + (i - 1) * p.gap
		local a = i * 2.51 + math.atan2(look.Z, look.X)
		local from = middle + around(a, 8.5, ({ 2.6, -0.4, 3.4, 0.8, 5 })[(i - 1) % 5 + 1])
		local to = middle + (middle - from) * 0.95
		local way, paint = (to - from).Unit, tint(c.character, i / p.cuts)
		task.delay(start - 0.09, Void.rift, from, (up(1) + side * math.sin(i * 2.2) * 0.5).Unit, 8, 3.4, 0.36, paint)
		task.delay(start - 0.03, function()
			local blade, edge = Kit.mesh("PrismBrand", HIDDEN, 0.1, 0.3), Kit.mesh("PrismBrandLit", HIDDEN, 0.1, 0.3, lit(paint:Lerp(WHITE, 0.3)))
			during(0.13, function(t)
				local cf = Kit.upright(from:Lerp(to, t) - way * 4, way, up(1)) * A(0, i, 0)
				local size = V(6, 9, 6) * (1 - 0.6 * smooth(0.7, 1, t))
				Kit.put(blade, cf, size)
				Kit.put(edge, cf, size)
			end, function()
				blade:Destroy()
				edge:Destroy()
			end)
			local scar = Void.beam(1.5, paint, p.time - start + 0.3, { bright = 2.6 }) -- the cut hangs in the air until the end
			during(p.time - start + 0.2, function(t)
				local now = t * (p.time - start + 0.2)
				local late = smooth(p.time - start - 0.05, p.time - start + 0.2, now)
				scar.set(from, from:Lerp(to, math.min(now / 0.09, 1)), (0.45 + 1.2 * math.exp(-now * 14) + 1.6 * math.sin(late * math.pi)) * (1 - late))
			end)
			Void.arc(CFrame.lookAlong(middle, up(1), way) * A(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.7, 0.7), 0), 3, 8, 0.24, paint, if i % 2 == 0 then 80 else -80)
			comets(middle, 3, 0.7, 34, 0.4, { way = way, spread = 26, paints = { paint } })
			Kit.shake(middle, 0.9, 0.12)
			Kit.sound(middle, "VoidCut", 0.8, 1.1 + i * 0.1)
		end)
	end
	task.delay(p.out - 0.1, function()
		Void.rift(out - look * 1.6 + up(0.6), up(1), 10.5, 5.4, 0.5, tint(c.character, 0.3))
		Void.dial(middle, 12, p.time - p.out + 0.2, tint(c.character, 0.5))
	end)
	task.delay(p.out, function()
		Void.wings(c.character, 1, 0.6)
		Void.beat(c.character)
		Kit.sound(root, "VoidWing", 1.1, 1.1)
	end)
end
function Void.cue.four(c: any, _: string, at: Vector3)
	local p = c.p
	local middle = at + up(3)
	kick(c, middle, 3.6, 0.5)
	Kit.sound(at, "VoidShatter", 1.5, 0.7)
	Kit.sound(at, "VoidDrop", 1.2, 0.6)
	Kit.sound(at, "VoidFall", 0.9, 1.1)
	Void.seal(at, p.radius * 2.6, 1.3)
	Void.crack(at, p.radius * 2.3, 1.7, tint(c.character, 0.5))
	Void.flare(middle, p.radius * 1.3, 0.36, nil, Void.paints(c.character, 9))
	for i = 1, 2 do Void.arc(CFrame.lookAlong(at + up(0.5 + i * 0.7), up(1), if i == 1 then c.look else -c.look), 3, p.radius * 1.15, 0.4, tint(c.character, i * 0.4), 60) end
	Void.ring(at, p.radius * 0.5, 8, 1.9, 1.1, c.character)
	task.delay(0.07, Void.ring, at, p.radius * 0.85, 13, 2.9, 1.2, c.character)
	for i = 1, math.ceil(16 * FX.quality) do -- the air itself was glass and flies apart
		local way = around(i * 2.4, 1, 0.9 * math.sin(i * 1.7) + 0.3).Unit
		local size, fast, paint = rng:NextNumber(0.6, 1.5), rng:NextNumber(16, 30), tint(c.character, i / 16)
		local pane = Kit.mesh("VoidPane", HIDDEN, 0.1, 1.1, lit(paint:Lerp(WHITE, 0.25)))
		pane.Transparency = 0.3
		during(rng:NextNumber(0.6, 0.95), function(t)
			local flown = fast * (1 - math.exp(-t * 3)) / 3 * 1.5
			Kit.put(pane, C(middle + way * (1.5 + flown) - up(7 * t * t)) * A(i + t * 7, i * 2 + t * 5, 0), V(size, size * 0.8, 0.3) * (1 - smooth(0.55, 1, t)) + Vector3.one * 0.005)
		end, function() pane:Destroy() end)
	end
	Kit.debris(at, 10, 0.9, 34, 1, rgb(40, 44, 70))
	Kit.light(at + up(3), tint(c.character, 0.5), 26, 2.4, 0.45)
	comets(middle, 15, 1.2, 50, 1, { paints = Void.paints(c.character, 9) })
	Void.frames(middle, 18, 1.7, 34, 1, Void.paints(c.character, 6))
end

-- B. The mirror -----------------------------------------------------------------------------------------------------------------------------------------------------
-- Six panes of coloured glass turn round him, a ring of light runs along their upper and lower edge.
function Void.cast.five(c: any)
	local p = c.p
	local root = c.root :: BasePart
	local s = { over = false, flash = 1 } :: any
	c.mirror = s
	Kit.sound(root, "VoidGlass", 1.1, 1.2)
	Kit.sound(root, "VoidRecall", 0.7, 1.5)
	Void.seal(Kit.ground(root.Position), 13, p.time + 0.2)
	local guards = {} -- six swords of light go round the glass and wait
	for i = 1, 6 do guards[i] = Kit.mesh("PrismBrandLit", HIDDEN, 0.1, p.time + 0.8, lit(tint(c.character, i / 6 + 0.08):Lerp(WHITE, 0.15))) end
	s.guards = guards
	local panes = {}
	for i = 1, 6 do
		local paint = tint(c.character, i / 6)
		panes[i] = { out = Kit.mesh("VoidPane", HIDDEN, 0.1, p.time + 0.8, lit(paint)), edge = Kit.mesh("VoidComet", HIDDEN, 0.1, p.time + 0.8, lit(paint:Lerp(WHITE, 0.6))),
			top = Void.beam(0.5, paint, p.time + 0.7, { bright = 2 }), low = Void.beam(0.5, paint, p.time + 0.7, { bright = 2 }) }
	end
	during(p.time + 0.6, function(t)
		if not root.Parent then return end
		local now = t * (p.time + 0.6)
		s.flash *= 0.88
		local on = smooth(0, 0.1, now) * (1 - smooth(p.time, p.time + 0.25, now))
		local reach = 4.3 + 3 * (1 - on) + 0.7 * s.flash
		for i, part in guards do
			local a = i / 6 * TAU - now * 2.6
			local out = around(a, 1)
			local long = 5.4 * on + 0.01
			part.Transparency = 0.12
			Kit.put(part, Kit.upright(root.Position + out * (reach + 2) + up(2.6 + 0.3 * math.sin(now * 5 + i)), out * (0.12 + 0.5 * s.flash) - up(1), out) , V(long, long, long * 1.3))
		end
		local function corner(i: number): Vector3 return root.Position + around((i + 0.5) / 6 * TAU + now * 1.6, reach * 1.155) end
		for i, pane in panes do
			local at = root.Position + around(i / 6 * TAU + now * 1.6, reach, 0.2)
			local cf = CFrame.lookAt(at, V(root.Position.X, at.Y, root.Position.Z))
			Kit.put(pane.out, cf, V(reach * 0.62, 2.9 * on + 0.01, 1.2))
			pane.out.Transparency = 0.74 - 0.5 * s.flash
			local a, b = corner(i - 1), corner(i)
			Kit.put(pane.edge, C(b + up(0.2)), V(0.7, 5.8 * on + 0.01, 0.7))
			pane.top.set(a + up(2.9 * on + 0.2), b + up(2.9 * on + 0.2), on * (1 + s.flash))
			pane.low.set(a - up(2.7 * on), b - up(2.7 * on), on * (1 + s.flash))
		end
	end, function()
		for _, pane in panes do
			pane.out:Destroy()
			pane.edge:Destroy()
		end
		for _, part in guards do part:Destroy() end
	end)
end
function Void.cue.five(c: any, what: string, attacker: any)
	local s, root = c.mirror, c.root :: BasePart
	if not s or not root.Parent then return end
	if what == "out" then
		Kit.sound(root, "VoidGlass", 0.6, 0.9)
		Void.frames(Kit.spot(root.CFrame, V(7, 5, 7), 1), 15, 1.3, 14, 0.7, Void.paints(c.character, 6))
		return
	end
	s.flash = 1
	local other = Kit.rootOf(attacker)
	if not other then return end
	local way = flat(other.Position - root.Position, c.look)
	local at = root.Position + way * 4.4 + up(0.6)
	Kit.sound(at, "VoidShatter", 1.2, 1.2)
	Kit.sound(at, "VoidHit", 0.9, 0.6)
	kick(c, at, 2.4, 0.35)
	for i = -2, 2 do Void.ray(at + V(0, i * 0.9, 0), other.Position + V(0, i * 0.3, 0), if i == 0 then 2.4 else 0.9, if i == 0 then WHITE else tint(c.character, i * 0.2 + 0.5), 0.36, { grow = 0.05 }, other) end
	Void.arc(CFrame.lookAlong(at, up(1), way), 2, 7, 0.32, tint(c.character, 0.2), 60)
	for i = -1, 1 do -- the blow comes back as three swords
		local from = at + way:Cross(up(1)) * i * 2.6 + up(1.4 - math.abs(i))
		Void.ghost(0.26, tint(c.character, 0.5 + i * 0.3), function(t)
			local goal = other.Position
			local fly = (goal - from).Unit
			return Kit.upright(from:Lerp(goal - fly * 5, smooth(0, 0.55, t) ^ 1.4), fly, up(1)), 6
		end, 0.1)
	end
	Void.dial(other.Position, 9, 0.45, tint(c.character, 0.6), other)
	Void.flare(other.Position, 8, 0.32, way, Void.paints(c.character, 5))
	comets(other.Position, 10, 0.9, 42, 0.7, { way = way, spread = 38, paints = Void.paints(c.character, 5) })
	Void.frames(at, 9, 1.4, 22, 0.7, Void.paints(c.character, 5))
end

Void.cast.ult, Void.cue.ult = module("TenFX").bind(Void)

return Void
