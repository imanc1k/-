-- The ultimate of the wind hero on the screen: a gust carries everybody up through the clouds. Above them the sun and silence. One swing cuts the sea of clouds in two, and all fall
-- through the gap down to the arena. Whom it catches is decided by HeroGale after the same times (Moves.SKY). The sky is built only for those who are up there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Cloak = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("CloakFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, JADE, STORM, STONE = Color3.new(1, 1, 1), rgb(232, 246, 240), rgb(128, 196, 182), rgb(28, 92, 98), rgb(96, 104, 104)
local MOSS = rgb(64, 126, 116) -- what glows in the cracks
local AIR, DUST = colors(WHITE, PALE, JADE), colors(rgb(214, 226, 218), rgb(150, 168, 160))
local FLUFF = colors(rgb(255, 252, 244), rgb(236, 240, 248))
local S = Moves.SKY
local Sky = {}

-- A streak of air that runs from a to b and is gone. Also used by GaleFX.
function Sky.rush(a: Vector3, b: Vector3, width: number, time: number, more: { [string]: any }?)
	local m = more or {}
	local far = (b - a).Magnitude
	if far < 0.1 then return end
	local holder = Kit.spot(a, 0.2, time + 0.1)
	local tail, head = Instance.new("Attachment"), Instance.new("Attachment")
	tail.Parent, head.Parent = holder, holder
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.Texture = tail, head, ID.Lines
	beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness = true, 0.45, 0, 1.5
	beam.Color = ColorSequence.new(m.color or PALE)
	beam.Width0, beam.Width1 = width * 0.55, width
	local way = b - a -- a light bow, no ruler
	local bent = CFrame.lookAlong(Vector3.zero, way, if math.abs(way.Unit.Y) > 0.95 then V(1, 0, 0) else up(1)) * A(0, 0, rng:NextNumber(0, TAU))
	local bow = (m.bow or 0.09) * rng:NextNumber(0.4, 1)
	beam.Parent = holder
	local clear = m.clear or 0.1
	Kit.during(time, function(t)
		local h, k = 0.12 + 0.88 * (1 - (1 - t) ^ 2.4), 0.9 * t * t
		local function on(x: number): CFrame -- the point of the bow and its direction there
			return CFrame.lookAlong(a + way * x + bent.UpVector * far * bow * 4 * x * (1 - x), way.Unit + bent.UpVector * bow * 4 * (1 - 2 * x)) * A(0, math.pi / 2, 0)
		end
		head.WorldCFrame, tail.WorldCFrame = on(h), on(k)
		local curve = (h - k) * far / 3
		beam.CurveSize0, beam.CurveSize1 = curve, curve
		local c = clear + (1 - clear) * smooth(0.45, 1, t)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, c), NumberSequenceKeypoint.new(0.85, c), NumberSequenceKeypoint.new(1, 1) })
	end, function() holder:Destroy() end)
end
local rush = Sky.rush
-- Air that is pressed along the floor to all sides.
function Sky.wave(at: Vector3, size: number, power: number)
	Kit.ring(at + up(0.5), 2, size * 2.2, 0.42, PALE, STORM)
	task.delay(0.07, Kit.ring, at + up(1.4), 2, size * 1.6, 0.4, JADE, STORM)
	Kit.mist(at + up(1), math.ceil(12 * power * FX.quality), size * 0.55, size * 3, 1, DUST, { SpreadAngle = Vector2.new(180, 14), EmissionDirection = Enum.NormalId.Front })
end

-- The world above the clouds ------------------------------------------------------------------------------------------------------
local FAR, TALL, WALLS, DOWN = 430, 360, 12, 74
local LOOK = { Ambient = rgb(128, 132, 156), OutdoorAmbient = rgb(196, 190, 196), Brightness = 2.6 } :: { [string]: any }
local before: { [string]: any }? = nil
local function day(on: boolean, time: number)
	if on then
		if before or workspace:FindFirstChild("EclipseSky") then return end
		before = {}
		for key, value in LOOK do
			(before :: any)[key] = (Lighting :: any)[key];
			(Lighting :: any)[key] = value
		end
	elseif before then
		local old = before :: any
		local now = {}
		for key in LOOK do now[key] = (Lighting :: any)[key] end
		Kit.during(time, function(t)
			if before ~= old then return end
			for key, value in old do (Lighting :: any)[key] = if type(value) == "number" then now[key] + (value - now[key]) * t else now[key]:Lerp(value, t) end
		end, function()
			if before ~= old then return end
			before = nil
			for key, value in old do (Lighting :: any)[key] = value end
		end)
	end
end
Kit.night = function() -- the eclipse wants the light for itself: it gets it as it was
	local old = before
	if not old then return end
	before = nil
	for key, value in old :: any do (Lighting :: any)[key] = value end
end

local function plate(size: Vector3, cf: CFrame, color: Color3, parent: Instance, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.CFrame = material or Enum.Material.Neon, color, size, cf
	p.Parent = parent
	return p
end
local function screen(part: Part, face: Enum.NormalId, x: number, y: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.CanvasSize = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(x, y)
	gui.LightInfluence, gui.Brightness, gui.MaxDistance, gui.ResetOnSpawn, gui.ClipsDescendants = 0, 1, 2000, false, true
	gui.Parent = part
	return gui
end
local function image(parent: Instance, texture: string, size: number, color: Color3, clear: number, z: number)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Image, i.ImageColor3, i.ImageTransparency, i.ZIndex = 1, texture, color, clear, z
	i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(size, size)
	i.Parent = parent
	return i
end

local function heaven(cloud: Vector3, look: Vector3, side: Vector3): any
	local dome, sea = Instance.new("Folder"), Instance.new("Folder")
	dome.Name, sea.Name = "WindSky", "WindSea"
	dome.Parent, sea.Parent = workspace, workspace
	Later:AddItem(dome, 8)
	Later:AddItem(sea, 8)
	local face = CFrame.lookAlong(cloud, look)
	-- the sky: deep blue above, gold at the edge of the world; towers of cloud stand there
	local wide = 2 * FAR * math.tan(math.pi / WALLS) + 2
	for i = 1, WALLS do
		local turn = face * A(0, i / WALLS * TAU, 0)
		local wall = plate(V(wide, TALL, 2), turn * C(0, TALL / 2 - DOWN, -FAR), rgb(120, 170, 220), dome)
		local gui = screen(wall, Enum.NormalId.Back, 280, 430)
		local shade = Instance.new("Frame")
		shade.Size, shade.BorderSizePixel, shade.BackgroundColor3 = UDim2.fromScale(1, 1), 0, WHITE
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		local warm = 0.5 + 0.5 * math.cos(i / WALLS * TAU) -- most gold where the sun stands
		local function mix(a: Color3, b: Color3): Color3 return a:Lerp(b, warm) end
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(22, 62, 142)), ColorSequenceKeypoint.new(0.35, rgb(48, 112, 196)), ColorSequenceKeypoint.new(0.58, mix(rgb(96, 160, 220), rgb(132, 178, 214))),
			ColorSequenceKeypoint.new(0.72, mix(rgb(158, 200, 232), rgb(250, 208, 160))), ColorSequenceKeypoint.new(0.8, mix(rgb(206, 224, 238), rgb(255, 218, 158))), ColorSequenceKeypoint.new(1, mix(rgb(214, 224, 238), rgb(255, 226, 190))),
		})
		g.Parent = shade
		shade.Parent = gui
		local far = image(gui, ID.Towers, 1, mix(rgb(232, 240, 252), rgb(255, 236, 210)), 0.06, 2)
		far.AnchorPoint, far.Position, far.Size = Vector2.new(0, 1), UDim2.fromScale(-(i % 2), 0.84), UDim2.fromScale(2, 0.36)
	end
	plate(V(2 * FAR + 120, 2, 2 * FAR + 120), C(cloud + up(TALL - DOWN)), rgb(22, 62, 142), dome)
	-- the sun
	local at = cloud + look * 396 + up(58)
	local sun = plate(V(330, 330, 0.2), CFrame.lookAt(at, cloud + up(8)), WHITE, dome)
	sun.Transparency = 1
	local gui = screen(sun, Enum.NormalId.Front, 700, 700)
	image(gui, ID.Glow, 1, rgb(255, 190, 110), 0.25, 1)
	image(gui, ID.Glow, 0.55, rgb(255, 226, 170), 0.05, 2)
	image(gui, ID.Glow, 0.26, WHITE, 0, 3)
	image(gui, ID.Glow, 0.2, WHITE, 0, 4)
	-- the sea of clouds: two halves that touch along his look
	local halves = {}
	for k = -1, 1, 2 do
		local bed = plate(V(420, 1, 860), face * C(k * 211.5, -15, 0), rgb(222, 228, 242), sea, Enum.Material.SmoothPlastic)
		table.insert(halves, { part = bed, cf = bed.CFrame, side = k, bed = true })
	end
	local names = { "CloudBankA", "CloudBankB", "CloudBankC" }
	local function bank(k: number, x: number, z: number, size: number, flat: number)
		local lie = CFrame.lookAlong(face * V(k * x, -size * 0.3 - rng:NextNumber(5, 8), z), around(rng:NextNumber(0, TAU), 1))
		local part = Kit.mesh(names[rng:NextInteger(1, 3)], lie, V(size, size * flat, size), 8)
		part.Parent = sea
		table.insert(halves, { part = part, cf = part.CFrame, side = k })
	end
	local rich = FX.quality >= 0.6
	for k = -1, 1, 2 do
		for i = 0, if rich then 8 else 6 do -- the two shores: they touch, nothing is seen between them before the cut
			local size = 19 + i * 1.6
			bank(k, size * 0.62, 62 - i * 30 - i * i * 1.6, size, rng:NextNumber(0.52, 0.66))
		end
		for i = 0, if rich then 5 else 3 do bank(k, 46 + i % 2 * 14 + i * 3, 44 - i * 42, 25 + i * 1.5, rng:NextNumber(0.55, 0.75)) end
		for _, b in { { 24, 98, 32 }, { 34, 146, 42 }, { 96, 112, 44 } } do bank(k, b[1], b[2], b[3], 0.6) end -- behind him
		for i = 1, if rich then 8 else 5 do -- far away, bigger and higher towards the edge
			local a, far = 0.25 + i * 0.3, 170 + i * 67 % 150
			bank(k, 40 + far * math.sin(a), -far * math.cos(a), 34 + far * 0.09, rng:NextNumber(0.55, 0.8))
		end
	end
	-- wisps that pass by, and a few leaves he brought along
	local wisps = Kit.field(C(cloud + up(3)), V(90, 4, 90), 7 * FX.quality, S.fall - S.pierce, { Texture = ID.Dust, Color = FLUFF, LightEmission = 0.25, LightInfluence = 0, Lifetime = range(2, 3), Speed = range(2, 5), SpreadAngle = Vector2.new(80, 10), EmissionDirection = Enum.NormalId.Front, Size = seq(12, 22), Transparency = seq(1, 0.72, 0.78, 1), Rotation = range(0, 360), RotSpeed = range(-8, 8) })
	wisps:Emit(math.ceil(8 * FX.quality))
	return { dome = dome, sea = sea, halves = halves }
end

-- The film ------------------------------------------------------------------------------------------------------------------------
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local c, look, side = f.c, f.look, f.side
	local ground, cloud = c.at :: Vector3, f.cloud
	local wide = Scene.fit(1.1)
	local begin = os.clock() - f.born
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
	local function clear(at: Vector3, eye: Vector3): Vector3
		local wall = workspace:Raycast(at, eye - at, walls)
		return if wall then at + (eye - at).Unit * math.max(wall.Distance - 1.2, 4) else eye
	end
	local function later(s: number, what: () -> ()) task.delay(math.max(s - begin, 0), what) end
	-- the light of the place
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "SkyLight", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	later(S.pierce - 0.12, function()
		f.world = heaven(cloud, look, side)
		day(true, 0)
		Cloak.aura.lamp(c.character, false)
		Kit.tween(tone, 0.4, { Contrast = 0.08, Saturation = 0.12, TintColor = rgb(255, 248, 238) })
	end)
	later(S.draw + 0.1, function() Kit.tween(tone, S.cut - S.draw - 0.1, { Saturation = -0.35, Contrast = 0.18, TintColor = rgb(240, 244, 255) }) end) -- he holds his breath
	later(S.cut, function() Kit.tween(tone, 0.1, { Saturation = 0.2, Contrast = 0.2, TintColor = WHITE }) end)
	later(S.fall + 0.3, function() Cloak.aura.lamp(c.character, true) end)
	later(S.fall, function() day(false, S.land - S.fall - 0.15) end)
	later(S.fall + 0.32, function()
		if f.world then
			f.world.dome:Destroy()
			for _, h in f.world.halves do if h.bed then h.part:Destroy() end end
		end
		Kit.tween(tone, 0.8, { Saturation = 0, Contrast = 0 })
	end)
	later(S.rest - 0.1, function() if f.world then f.world.sea:Destroy() end end)
	later(S.pierce - 0.3, function() -- the lens goes through the cloud
		local mist = Kit.spot(C(ground), 6, 1.4)
		local e = Kit.emitter(mist, { Texture = ID.Dust, Color = FLUFF, LightEmission = 0.2, LightInfluence = 0, Rate = 44 * FX.quality, Lifetime = range(0.3, 0.5), Speed = range(8, 16), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(40, 40), Size = seq(10, 18), Transparency = seq(1, 0.35, 1), Rotation = range(0, 360) })
		Kit.during(0.62, function() mist.CFrame = C(workspace.CurrentCamera.CFrame * V(0, 5, -13)) end, function() e.Enabled = false end)
	end)
	local hero = c.root.Position
	local last = S.rest + 0.35
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		if c.root.Parent then hero = c.root.Position end
		if s < S.pierce - 0.02 then -- from the floor: the wind takes them, the camera is torn along
			local k = smooth(S.gather + 0.1, S.pierce, s)
			local eye = ground - look * 25 * wide + side * 11 * wide + up(3)
			eye = clear(ground + up(5), eye)
			eye += up((hero.Y - ground.Y) * 0.94 * k ^ 1.3)
			local at = (ground + up(5)):Lerp(hero + look * 7, smooth(S.gather, S.gather + 0.35, s))
			return CFrame.lookAt(eye, at) * A(0, 0, 0.1 * k), 66 + 12 * k, 14
		elseif s < S.draw then -- silence: behind him, the sun, the sea of clouds
			local k = smooth(S.pierce, S.draw, s)
			local rise = 1 - (1 - math.clamp((s - S.pierce) / 0.6, 0, 1)) ^ 3
			local eye = hero - look * (12.5 + 4 * k) * wide + side * (7.5 - 5 * k) + up(-7 + 7.4 * rise + 1.6 * k)
			eye = V(eye.X, math.max(eye.Y, cloud.Y + 7.5), eye.Z) -- the lens waits above the clouds, he bursts out of them
			return CFrame.lookAt(eye, hero + look * 16 + up(1.6 + 1.2 * k)), 62 - 4 * k, 8
		elseif s < S.cut - 0.04 then -- his face, his hand on the blade of wind
			local k = smooth(S.draw, S.cut, s)
			local eye = hero + look * (8.6 - 1.6 * k) * wide - side * (3.4 - 0.8 * k) + up(0.2)
			return CFrame.lookAt(eye, hero + up(1.1)), 48 - 6 * k, 5
		elseif s < S.fall + 0.1 then -- the cut runs to the horizon, the sea opens, far below the arena
			local k = smooth(S.cut, S.cut + 0.3, s)
			local down = smooth(S.part - 0.1, S.part + 0.45, s)
			local eye = hero - look * (17 + 7 * k) * wide + side * 5 * (1 - down) + up(9 + 5 * k + 8 * down)
			return CFrame.lookAt(eye, hero + look * (46 - 24 * down) - up(6 + 16 * down)), 66 + 10 * down, 10
		elseif s < S.land - 0.3 then -- with them, down
			local k = (s - S.fall) / (S.land - S.fall)
			local prey = f.middle() or hero
			local eye = prey + up(15 - 3 * k) - look * 10 * wide
			return CFrame.lookAt(eye, prey - up(10) + look * 3) * A(0, 0, 0.16 * math.sin(k * 4)), 78, 8
		end
		local k = smooth(S.land, S.rest, s) -- from the floor: they come down out of the open sky
		local eye = ground + side * (24 - 3 * k) * wide + look * 9 + up(3.4 + 2 * k)
		local prey = f.middle() or ground
		local high = math.clamp(prey.Y - ground.Y, 0, 60) * 0.7
		local at = (ground + up(3 + high)):Lerp((ground + hero) / 2 + up(3), smooth(S.land + 0.25, S.land + 0.7, s))
		return CFrame.lookAt(clear(ground + up(5), eye), at), 66 - 6 * k, 12
	end)
	-- what only they see: the blade, the line, the opening sea
	later(S.pierce + 0.13, function() -- a hole is torn into the cloud
		local at = V(c.root.Position.X, cloud.Y + 3, c.root.Position.Z)
		Kit.mist(at, math.ceil(12 * FX.quality), 12, 30, 1.1, FLUFF, { LightEmission = 0.25, LightInfluence = 0, Transparency = seq(0.3, 0.6, 1), SpreadAngle = Vector2.new(180, 30), EmissionDirection = Enum.NormalId.Front })
		for i = 1, 8 do rush(at + around(i, 2), at + around(i, 6) + up(24), 2, 0.35, { color = WHITE, bow = 0.2 }) end
	end)
	later(S.draw, function()
		local hand = Kit.limbs(c.character).right
		local time = S.cut - S.draw + 0.12 -- a blade of wind grows out of his hand
		local ray, tip = Kit.ray(Kit.palm(hand), Kit.palm(hand) + up(0.1), 0.6, PALE, time, { keep = true, taper = 0.15, length = 7, speed = 3 })
		Kit.during(time, function(t)
			if not hand.Parent then return end
			local at = Kit.palm(hand)
			local way = at - (hand.CFrame * V(0, hand.Size.Y / 2, 0))
			ray.CFrame = C(at)
			tip.WorldPosition = at + (if way.Magnitude > 0.1 then way.Unit else up(1)) * 9 * smooth(0.1, 0.7, t)
		end, function() ray:Destroy() end)
		for i = 1, math.ceil(12 * FX.quality) do
			task.delay(i * 0.026, function()
				if not hand.Parent then return end
				local at = Kit.palm(hand)
				local out = (around(i * 2.4, 1) + up(rng:NextNumber(-0.6, 0.9))).Unit
				rush(at + out * 9, at + out * 0.6, 0.9, 0.22, { color = if i % 3 == 0 then rgb(255, 232, 190) else WHITE })
			end)
		end
	end)
	later(S.cut, function()
		local from = f.hero() + look * 2
		local level = CFrame.lookAlong(V(from.X, cloud.Y + 1, from.Z), look)
		local blade = Kit.mesh("WindBlade", level, 1, 0.8, { Material = Enum.Material.Neon, Transparency = 0.1 })
		local edge = plate(V(0.8, 0.5, 1), level, WHITE, f.world.sea)
		local haze = plate(V(3, 0.3, 1), level, rgb(255, 250, 236), f.world.sea)
		haze.Transparency = 0.6
		local shed = 0
		Kit.during(0.42, function(t)
			local far = 380 * t ^ 1.25
			Kit.put(blade, level * C(0, 5, -far) * A(0, 0, math.pi / 2), 15 + 22 * t)
			blade.Transparency = 0.1 + 0.9 * smooth(0.7, 1, t)
			for _, p in { edge, haze } do
				p.Size = V(p.Size.X, p.Size.Y, far + 30)
				p.CFrame = level * C(0, 1.5, 30 - (far + 30) / 2)
			end
			while shed < far and shed < 200 do -- spray to both sides
				shed += 17
				Kit.mist(level * C(0, 3, -shed), math.ceil(3 * FX.quality), 13, 26, 0.9, FLUFF, { LightEmission = 0.25, LightInfluence = 0, Transparency = seq(0.3, 0.55, 1) })
			end
		end, function() blade:Destroy() end)
		Kit.tween(edge, 0.3, { Transparency = 1 })
		Kit.tween(haze, 0.22, { Transparency = 1 })
	end)
	later(S.part - 0.08, function()
		if not f.world then return end
		local edge = CFrame.lookAlong(cloud + look * 420, look) -- both halves turn about a point at the horizon, so the gap runs out there
		local inverse = edge:Inverse()
		Kit.during(1.5, function(t)
			local x = 1 - (1 - t) ^ 3.2
			local turn = { [-1] = edge * A(0, -0.125 * x, 0) * inverse, [1] = edge * A(0, 0.125 * x, 0) * inverse }
			for _, h in f.world.halves do
				if h.part.Parent then h.part.CFrame = turn[h.side] * h.cf end
			end
		end, function() end)
		for i = 1, math.ceil(12 * FX.quality) do
			local z = i * 9 - 34
			for k = -1, 1, 2 do rush(cloud + look * z + side * k * 3 - up(3), cloud + look * z + side * k * 44 + up(5), 7, 0.6, { color = WHITE, clear = 0.4 }) end
		end
	end)
end

-- What everybody sees, on the floor ---------------------------------------------------------------------------------------------------
local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Sky.cast(c: any)
	local look = c.data.look :: Vector3
	local at, R = c.at :: Vector3, c.p.radius
	local f = { c = c, look = look, side = look:Cross(up(1)), cloud = at + up(S.high), born = os.clock(), prey = {}, watched = false } :: any
	shows[c.character] = f
	f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else f.cloud end
	f.middle = function(): Vector3?
		local sum, n = Vector3.zero, 0
		for _, root in f.prey do
			if root.Parent then sum, n = sum + root.Position, n + 1 end
		end
		return if n > 0 then sum / n else nil
	end
	if c.own then watch(f) end
	Cloak.spread(c.character, 1.35)
	Kit.sound(at, "WindSky", 1.1, 1)
	Kit.sound(at, "WindGust", 1, 0.7)
	-- the air of the whole place runs together
	for i = 1, math.ceil(18 * FX.quality) do
		task.delay(i / 18 * S.gather * 0.8, function()
			local out = around(i * 2.4, R * rng:NextNumber(1.1, 1.7))
			rush(at + out + up(rng:NextNumber(0.6, 5)), at + out * 0.25 + up(1), 3, 0.32, { color = if i % 3 == 0 then JADE else PALE })
		end)
	end
	Kit.mist(at + up(0.8), math.ceil(9 * FX.quality), 9, 18, 1.1, DUST, { SpreadAngle = Vector2.new(180, 12), EmissionDirection = Enum.NormalId.Front, box = V(R * 1.6, 1, R * 1.6) })
	Cloak.leaves(at + up(0.6), 20, 12, 0.8, V(R * 1.6, 0.5, R * 1.6), { Acceleration = V(0, 9, 0) })
	Kit.shake(at, 1.4, 0.45)
	task.delay(S.gather, function() -- up
		Kit.crack(at, R * 1.9, 2.6, MOSS)
		Kit.debris(at + up(1), 14, 1.6, 46, 1.4, STONE)
		Sky.wave(at, R * 1.3, 1)
		Kit.sound(at, "WindBoom", 1.1, 1.15)
		Kit.shake(at, 3.2, 0.7)
		for i = 1, math.ceil(30 * FX.quality) do
			task.delay(i * 0.024, function()
				local out = around(i * 2.4, R * math.sqrt(rng:NextNumber(0.02, 1)) * 0.8)
				rush(at + out, at + out * 0.75 + up(rng:NextNumber(60, 130)), rng:NextNumber(3, 6), 0.5, { color = if i % 4 == 0 then JADE else WHITE, clear = 0.15 })
			end)
		end
		Cloak.leaves(at + up(1), 26, 70, 0.9, V(R, 1, R), { EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(14, 14) })
	end)
	task.delay(S.draw, function() Cloak.spread(c.character, 1.7) end)
	task.delay(S.cut, function()
		Kit.sound(if f.watched then workspace.CurrentCamera.CFrame.Position else at + up(40), "WindCut", 1.4, 1)
		if f.watched then
			Kit.sweep(CFrame.lookAlong(f.hero() + look * 3, look) * A(0, 0, 0), 16, -120, 70, 0.34, WHITE)
			Kit.shake(f.hero(), 2.4, 0.4)
		end
	end)
	task.delay(S.fall, function()
		Cloak.spread(c.character, 1.25)
		Kit.sound(if f.watched then f.hero() else at, "WindGust", 1.2, 0.75)
		for i = 1, math.ceil(30 * FX.quality) do -- the sky falls with them
			task.delay(i * 0.026, function()
				local out = around(i * 2.4, R * rng:NextNumber(0.15, 0.9))
				local top = if f.watched then (f.middle() or f.hero()).Y + 26 else at.Y + 95
				rush(V(at.X, top, at.Z) + out, V(at.X, math.max(top - 85, at.Y), at.Z) + out, rng:NextNumber(2, 4), 0.34, { color = if i % 4 == 0 then JADE else WHITE, clear = 0.25 })
			end)
		end
	end)
	task.delay(S.land, function()
		Kit.sound(at, "WindBoom", 1.6, 0.85)
		Kit.shake(at, 6, 0.9)
		Kit.crack(at, R * 3, 3, MOSS)
		Kit.star(at + up(3), 12, 0.14, AIR)
		for i = 0, 2 do task.delay(i * 0.09, Sky.wave, at + up(i), R * (1.5 + i * 0.7), 1.2 - i * 0.3) end
		for i = 1, math.ceil(16 * FX.quality) do
			local out = around(i / 16 * TAU, 1)
			rush(at + out * 3 + up(1), at + out * R * 2.4 + up(rng:NextNumber(1, 14)), 4.5, 0.45, { color = if i % 4 == 0 then JADE else WHITE })
		end
		Kit.debris(at + up(1), 24, 2.4, 74, 1.7, STONE)
		for i = 1, 10 do -- slabs of the floor stand up round the crater
			local out = around(i / 10 * TAU + rng:NextNumber(-0.2, 0.2), 1)
			if f.watched and out:Dot(f.side) > 0.45 then continue end -- the camera stands there
			local size = rng:NextNumber(3, 6)
			local foot = CFrame.lookAlong(Kit.ground(at + out * R * rng:NextNumber(0.75, 0.95)), out) * A(-0.7, 0, rng:NextNumber(-0.3, 0.3))
			local slab = FX.rock(foot * C(0, -size, 0), V(size * 1.3, size * 1.2, size * 0.7), STONE, 3.6)
			Kit.tween(slab, 0.14, { CFrame = foot }, Enum.EasingStyle.Quint)
			task.delay(2.7, Kit.tween, slab, 0.8, { CFrame = foot * C(0, -size * 1.4, 0) })
		end
		Cloak.leaves(at + up(2), 30, 60, 1)
		Cloak.feathers(at + up(4), 18, 40, 1.1)
		Kit.smoke(at + up(2), math.ceil(8 * FX.quality), 12, 40, 1.3, DUST, { LightEmission = 0.1, LightInfluence = 0.5, Transparency = seq(0.5, 0.7, 1), box = V(R, 1, R) })
		Kit.light(at + up(8), rgb(226, 246, 240), 50, 2.2, 0.7)
	end)
	task.delay(S.rest, function()
		Cloak.spread(c.character, 1)
		Kit.sound(c.root, "WindFlap", 0.8, 0.9)
		Sky.wave(Kit.ground(f.hero()), 5, 0.4)
	end)
end
function Sky.cue(c: any, _: string, list: { Model })
	local f = shows[c.character]
	if not f then return end
	for _, target in list do
		local root = Kit.rootOf(target)
		if root then
			table.insert(f.prey, root)
			if target == Players.LocalPlayer.Character then watch(f) end
		end
	end
end

return Sky
