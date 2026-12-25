-- The ultimate of the wind hero on the screen: a gust carries everybody up through the clouds. Above them the sun and silence. One swing cuts the sea of clouds in two, and all fall
-- through the gap down to the arena. Whom it catches is decided by HeroGale after the same times (Moves.SKY). The sky is built only for those who are up there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Cloak = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("CloakFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, JADE, STORM, STONE = Color3.new(1, 1, 1), rgb(236, 242, 242), rgb(166, 204, 204), rgb(60, 92, 104), rgb(96, 104, 104)
local MOSS = rgb(58, 62, 64) -- what glows in the cracks
local AIR, DUST = colors(WHITE, PALE, JADE), colors(rgb(232, 224, 212), rgb(158, 154, 154))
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
	task.delay(0.07, Kit.ring, at + up(1.4), 2, size * 1.6, 0.4, WHITE, STORM)
	Kit.mist(at + up(1), math.ceil(12 * power * FX.quality), size * 0.55, size * 3, 1, DUST, { SpreadAngle = Vector2.new(180, 14), EmissionDirection = Enum.NormalId.Front })
end

-- The world above the clouds ------------------------------------------------------------------------------------------------------
local FAR, TALL, WALLS, DOWN = 430, 424, 12, 80
local LOOK = { Ambient = rgb(128, 132, 156), OutdoorAmbient = rgb(196, 190, 196), Brightness = 2.6, ClockTime = 19.5 } :: { [string]: any }
local before: { [string]: any }? = nil
local function day(on: boolean, time: number, look: { [string]: any }?) -- `look`: another light than that of the sky (OceanFX)
	if on then
		if before or workspace:FindFirstChild("EclipseSky") then return end
		before = {}
		for key, value in look or LOOK do
			(before :: any)[key] = (Lighting :: any)[key];
			(Lighting :: any)[key] = value
		end
	elseif before then
		local old = before :: any
		local now = {}
		for key in old do now[key] = (Lighting :: any)[key] end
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
-- One wall of a round horizon shows its part of a wide picture. The wall is `more` studs wider than its part: it ends behind its neighbours, so no edge is seen.
local function slice(label: ImageLabel, piece: number, own: number, more: number)
	local wide = own + more
	local over = 0.004 * 4 * own -- the outermost points of a picture fade into nothing: a dark line where it begins again. They stay outside
	label.AnchorPoint, label.Size, label.Position = Vector2.zero, UDim2.fromScale((4 * own + 2 * over) / wide, 1), UDim2.fromScale((more / 2 - piece * own - over) / wide, 0)
end
-- The wall fades into the colour of the lid over it, or the corners of the ring are seen
local function fade(gui: SurfaceGui, color: Color3, deep: number): Frame
	local frame, gradient = Instance.new("Frame"), Instance.new("UIGradient")
	frame.Size, frame.BorderSizePixel, frame.BackgroundColor3, frame.ZIndex = UDim2.fromScale(1, deep), 0, Color3.new(1, 1, 1), 4
	gradient.Rotation, gradient.Color, gradient.Transparency = 90, ColorSequence.new(color), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(1, 1) })
	gradient.Parent, frame.Parent = frame, gui
	return frame
end
local function image(parent: Instance, texture: string, size: number, color: Color3, clear: number, z: number)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Image, i.ImageColor3, i.ImageTransparency, i.ZIndex = 1, texture, color, clear, z
	i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(size, size)
	i.Parent = parent
	return i
end

-- A see-through wall as one single sheet: a part would show its thin sides as lines where two of them meet, and another black than the pictures.
local function veil(part: Part, face: Enum.NormalId, color: Color3, clear: number): Frame
	part.Transparency = 1
	local frame = Instance.new("Frame")
	frame.Size, frame.BorderSizePixel, frame.BackgroundColor3, frame.BackgroundTransparency = UDim2.fromScale(1, 1), 0, color, clear
	frame.Parent = screen(part, face, 64, 64)
	return frame
end
Sky.veil = veil
Sky.day, Sky.plate, Sky.screen, Sky.image, Sky.slice, Sky.fade = day, plate, screen, image, slice, fade -- also for the ocean
local SKIES = { ID.SkyA, ID.SkyB, ID.SkyC }
local BANKS = { ID.CloudA, ID.CloudB, ID.CloudC, ID.CloudD }
local DECK, LONG = 380, 380 / 6 -- the picture of the sea from above covers so many studs, one piece of it is so long
-- One bank of cloud: a picture that always looks at the camera. src/sky_pictures.py
local function puff(at: Vector3, wide: number, color: Color3, parent: Instance): (BasePart, ImageLabel)
	local part = Kit.spot(C(at), 0.2, 9)
	part.Parent = parent
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.LightInfluence, gui.Brightness, gui.MaxDistance, gui.ResetOnSpawn = UDim2.fromScale(wide, wide * 0.75), 0, 1, 3000, false
	gui.Parent = part
	local label = image(gui, BANKS[rng:NextInteger(1, 4)], 1, color, 0, 1)
	return part, label
end
local function heaven(cloud: Vector3, look: Vector3, side: Vector3): any
	local dome, sea = Instance.new("Folder"), Instance.new("Folder")
	dome.Name, sea.Name = "WindSky", "WindSea"
	dome.Parent, sea.Parent = workspace, workspace
	Later:AddItem(dome, 9)
	Later:AddItem(sea, 9)
	local face = CFrame.lookAlong(cloud, look)
	-- the sky: one picture of the whole horizon in three pieces, the sun stands ahead of him
	local wide = 2 * FAR * math.tan(math.pi / WALLS) + 2
	for i = 1, WALLS do
		local turn = face * A(0, (i - 0.5) / WALLS * TAU, 0)
		local wall = plate(V(wide, TALL, 2), turn * C(0, TALL / 2 - DOWN, -FAR), rgb(120, 160, 210), dome)
		local gui = screen(wall, Enum.NormalId.Back, 280, 508)
		local piece = (2 - i) % 12 -- from left to right, the first one begins 60 degrees left of the sun
		local sky = image(gui, SKIES[piece // 4 + 1], 1, WHITE, 0, 1)
		sky.AnchorPoint, sky.Position, sky.Size = Vector2.zero, UDim2.fromScale(-(piece % 4), 0), UDim2.fromScale(4, 1)
	end
	local lid = screen(plate(V(2 * FAR + 120, 2, 2 * FAR + 120), C(cloud + up(TALL - DOWN)), rgb(40, 84, 176), dome), Enum.NormalId.Bottom, 400, 400)
	local blue = Instance.new("Frame")
	blue.Size, blue.BorderSizePixel, blue.BackgroundColor3 = UDim2.fromScale(1, 1), 0, rgb(44, 95, 182)
	blue.Parent = lid
	image(lid, ID.Glow, 0.8, rgb(150, 190, 236), 0.35, 1)
	-- the sea of clouds. Every piece knows how far ahead it lies: the gap runs along it to the horizon
	local pieces = {}
	local rich = FX.quality >= 0.6
	local function pale(gui: SurfaceGui) -- the banks stand in the same light mist: what is seen between them must not look like a slab
		local mist = Instance.new("Frame")
		mist.Size, mist.BorderSizePixel, mist.BackgroundColor3, mist.ZIndex = UDim2.fromScale(1, 1), 0, rgb(250, 232, 220), 0
		mist.Parent = gui
	end
	local BED = -28 -- below the foot of the banks: where one of them dips into it there is a straight edge
	for k = -1, 1, 2 do
		for row = 0, 7 do
			local z = 95 - row * LONG
			local bed = plate(V(LONG + 0.2, 1, DECK), face * C(k * DECK / 2, BED, z) * A(0, -math.pi / 2, 0), -- on a floor the width of a SurfaceGui runs along Z
				 rgb(104, 108, 138), sea, Enum.Material.SmoothPlastic)
			for _, under in { false, true } do
				local gui = screen(bed, if under then Enum.NormalId.Bottom else Enum.NormalId.Top, 600, 100)
				local top = image(gui, ID.Deck, 1, if under then rgb(58, 64, 92) else rgb(255, 250, 246), 0.55, 1)
				if not under then pale(gui) end
				top.AnchorPoint, top.Size, top.Position = Vector2.zero, UDim2.fromScale(1, 6), UDim2.fromScale(0, -(if under then row % 6 else 5 - row % 6))
			end
			table.insert(pieces, { part = bed, cf = bed.CFrame, side = k, ahead = -z, far = 0, more = 70 })
		end
		local back = plate(V(DECK, 1, DECK), face * C(k * DECK / 2, BED, 95 + LONG / 2 + DECK / 2) * A(0, -math.pi / 2, 0), rgb(104, 108, 138), sea, Enum.Material.SmoothPlastic) -- and behind him as far as the sky, or its edge is seen
		for _, under in { false, true } do
			local gui = screen(back, if under then Enum.NormalId.Bottom else Enum.NormalId.Top, 600, 600)
			image(gui, ID.Deck, 1, if under then rgb(58, 64, 92) else rgb(255, 250, 246), 0.55, 1)
			if not under then pale(gui) end
		end
		table.insert(pieces, { part = back, cf = back.CFrame, side = k, ahead = 0, far = 0, more = 70 })
	end
	local HAZE = rgb(255, 226, 190)
	local function bank(k: number, x: number, y: number, z: number, size: number, shade: Color3?, deep: number?)
		local far = math.clamp((-z - 60) / 330, 0, 1)
		local part, label = puff(face * V(k * x, y + size * 0.1, z), size, (shade or WHITE):Lerp(HAZE, far * 0.5), sea)
		label.Rotation = rng:NextNumber(-5, 5)
		table.insert(pieces, { part = part, cf = part.CFrame, side = k, ahead = -z, far = if deep then 0 else x, more = -13 * (deep or 0), deep = deep, size = size, label = label })
	end
	for k = -1, 1, 2 do
		for i = 0, if rich then 13 else 8 do -- along the line of the cut
			local z = 78 - i * (if rich then 26 else 42) - i * i * 0.7
			bank(k, 9 + rng:NextNumber(0, 10), -8, z, 50 + i * 3 + rng:NextNumber(0, 14))
			if rich or i % 2 == 0 then bank(k, 48 + rng:NextNumber(0, 24), -8, z - 12, 66 + i * 4 + rng:NextNumber(0, 20)) end
		end
		for i = 1, if rich then 11 else 6 do -- all round, bigger the farther
			local a, far = i / (if rich then 11 else 6) * math.pi + rng:NextNumber(-0.1, 0.1), 105 + i * 97 % 190
			bank(k, 34 + far * math.sin(a), -8, -far * math.cos(a) * (if a > math.pi / 2 then 0.6 else 1), 80 + far * 0.32)
		end
		for i = 0, if rich then 10 else 5 do -- the walls of the gap, seen only when it is open
			local z = 60 - i * (if rich then 32 else 62)
			for deep = 1, if rich then 2 else 1 do bank(k, 24 + deep * 9 + rng:NextNumber(-4, 4), -12 - deep * 17, z - deep * 11, 62 + i * 3, WHITE:Lerp(rgb(104, 108, 150), deep * 0.4), deep) end
		end
	end
	local wisps = Kit.field(C(cloud + up(5)), V(110, 6, 110), 5 * FX.quality, S.part - S.pierce, { Texture = ID.Dust, Color = FLUFF, LightEmission = 0.2, LightInfluence = 0, Lifetime = range(2, 3), Speed = range(3, 7), SpreadAngle = Vector2.new(80, 10), EmissionDirection = Enum.NormalId.Front, Size = seq(12, 24), Transparency = seq(1, 0.84, 0.88, 1), Rotation = range(0, 360), RotSpeed = range(-8, 8) })
	wisps:Emit(math.ceil(6 * FX.quality))
	return { dome = dome, sea = sea, pieces = pieces, face = face }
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
	later(S.pierce - 0.05, function()
		f.world = heaven(cloud, look, side)
		day(true, 0)
		Cloak.aura.lamp(c.character, false)
		Kit.tween(tone, 0.4, { Contrast = 0.08, Saturation = 0.12, TintColor = rgb(255, 248, 238) })
	end)
	later(S.draw + 0.1, function() Kit.tween(tone, S.cut - S.draw - 0.1, { Saturation = -0.35, Contrast = 0.18, TintColor = rgb(240, 244, 255) }) end) -- he holds his breath
	later(S.part + 0.35, function() Kit.tween(tone, 0.5, { Saturation = 0.15, Contrast = 0.12, Brightness = 0, TintColor = rgb(255, 248, 238) }) end)
	later(S.fall + 0.3, function() Cloak.aura.lamp(c.character, true) end)
	later(S.fall, function() day(false, S.land - S.fall - 0.25) end)
	later(S.fall + 0.3, function() -- the lens is under the clouds now: the banks from above hang below, dark, with a bright rim along the gap
		local world = f.world
		if not world then return end
		for _, h in world.pieces do
			if h.label and h.part.Parent then
				local rim = h.far < 24 and not h.deep
				h.part.CFrame += up(-(h.size :: number) * (if rim then 0.1 else 0.16) - 4)
				h.label.ImageColor3 = if rim then rgb(214, 196, 190) elseif h.deep then rgb(128, 128, 160) else rgb(84, 90, 122)
			end
		end
		local glow = plate(V(210, 1, 620), world.face * C(0, 60, -120), WHITE, world.sea)
		glow.Name, glow.Transparency = "WindGap", 1
		local gui = screen(glow, Enum.NormalId.Bottom, 210, 620)
		for i = 1, 2 do image(gui, ID.Glow, 1.3 - i * 0.25, rgb(255, 224, 178), 0, 1.4) end
		for i = 1, if FX.quality < 0.6 then 3 else 6 do -- the sun falls through the gap down to the floor
			local ray = Kit.spot(C(ground), 0.2, S.rest - S.fall)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = ray, ray
			local x, z = rng:NextNumber(-34, 34), -40 + i * 22 % 100
			a.WorldPosition = cloud - look * -z + side * x + up(20)
			b.WorldPosition = ground - look * (-z * 0.4 + 34) + side * (x * 0.6 - 10)
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = a, b, ID.Glow, Enum.TextureMode.Stretch, 1, 0
			beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.Color = true, 0.8, 0, 1, ColorSequence.new(rgb(255, 226, 184))
			beam.Width0, beam.Width1 = 14, rng:NextNumber(24, 40)
			beam.Transparency = seq(0.62, 0.7, 0.85)
			beam.Parent = ray
			task.delay(S.rest - S.fall - 1, Kit.tween, beam, 0.7, { Width0 = 0, Width1 = 0 })
		end
	end)
	later(S.land - 0.27, function() -- on the floor: only the banks and the light in the gap hang over the place
		if not f.world then return end
		f.world.dome:Destroy()
		for _, h in f.world.pieces do if not h.label then h.part:Destroy() end end
	end)
	later(S.rest - 0.55, function() -- it closes again
		if not f.world then return end
		for _, h in f.world.pieces do
			if h.label then Kit.tween(h.label, 0.5, { ImageTransparency = 1 }) end
		end
	end)
	later(S.rest + 0.1, function()
		if f.world then f.world.sea:Destroy() end
		Kit.tween(tone, 0.4, { Saturation = 0, Contrast = 0 })
	end)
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
			local eye = hero - look * (12.5 + 4 * k) * wide + side * (7.5 - 4 * k) + up(-7 + 7.4 * rise + 1.6 * k)
			eye = V(eye.X, math.max(eye.Y, cloud.Y + 9), eye.Z) -- the lens waits above the clouds, he bursts out of them
			return CFrame.lookAt(eye, hero + look * 16 + up(2.6 + 0.8 * k)), 62 - 4 * k, 8
		elseif s < S.cut - 0.1 then -- his face, his hand on the blade of wind
			local k = smooth(S.draw, S.cut, s)
			local eye = hero + look * (8.6 - 1.6 * k) * wide - side * (3.4 - 0.8 * k) + up(0.2)
			return CFrame.lookAt(eye, hero + up(1.1)), 48 - 6 * k, 5
		elseif s < S.part then -- the blow, and then nothing: everybody hangs there with a line of light across him
			local k = smooth(S.cut - 0.1, S.part, s)
			local eye = hero - look * (11 - 2 * k) * wide + side * (8 - 1.5 * k) + up(3.4)
			return CFrame.lookAt(eye, hero + look * 13 + up(0.6)), 58 - 7 * k, 6
		elseif s < S.fall + 0.3 then -- the sea is torn open to the horizon
			local k = 1 - (1 - math.clamp((s - S.part) / 0.5, 0, 1)) ^ 3
			local down = smooth(S.part + 0.45, S.fall + 0.25, s)
			local eye = hero - look * (9 + 15 * k) * wide + side * 6.5 * (1 - k) + up(3.4 + 15 * k + 7 * down)
			return CFrame.lookAt(eye, hero + look * (30 - 12 * down) - up(4 * k + 15 * down)), 58 + 18 * k, 10
		elseif s < S.land - 0.26 then -- under them: they come down out of the light
			local k = (s - S.fall) / (S.land - S.fall)
			local prey = f.middle() or hero
			local eye = prey - up(13 - 3 * k) + look * 9 * wide + side * 5
			eye = V(eye.X, math.max(eye.Y, ground.Y + 3), eye.Z)
			return CFrame.lookAt(eye, prey + up(5)) * A(0, 0, 0.12 * math.sin(k * 4)), 74, 6
		end
		local k = smooth(S.land, S.rest, s) -- on the floor
		local eye = ground + side * (25 - 3 * k) * wide + look * 9 + up(3.2 + 3 * k)
		local prey = f.middle() or ground
		local high = math.clamp(prey.Y - ground.Y, 0, 60) * 0.7
		local at = (ground + up(4 + high)):Lerp((ground + hero) / 2 + up(3.5), smooth(S.land + 0.35, S.land + 0.9, s))
		return CFrame.lookAt(clear(ground + up(5), eye), at), 68 - 8 * k, 12
	end)
	-- what only they see: the blade, the line, the opening sea
	later(S.pierce + 0.13, function() -- a hole is torn into the cloud
		local at = V(c.root.Position.X, cloud.Y + 3, c.root.Position.Z)
		Kit.mist(at, math.ceil(12 * FX.quality), 12, 30, 1.1, FLUFF, { LightEmission = 0.25, LightInfluence = 0, Transparency = seq(0.3, 0.6, 1), SpreadAngle = Vector2.new(180, 30), EmissionDirection = Enum.NormalId.Front })
		for i = 1, 8 do
			local out = around(i, 1)
			if out:Dot((side * 7.5 - look * 12.5).Unit) > 0.3 then continue end -- the camera stands there: a line before the lens is a white sheet
			rush(at + out * 2, at + out * 6 + up(24), 2, 0.35, { color = WHITE, bow = 0.2 })
		end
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
				if out:Dot((look * 8.6 - side * 3.4).Unit) > 0.3 then return end -- not before the lens
				rush(at + out * 9, at + out * 0.6, 0.9, 0.22, { color = if i % 3 == 0 then rgb(255, 232, 190) else WHITE })
			end)
		end
	end)
	later(S.cut, function()
		if FX.flashes then -- the world loses its colours until the blow arrives
			Kit.tween(tone, 0.02, { Saturation = -1, Contrast = 0.75, Brightness = -0.24, TintColor = WHITE })
		end
		local level = CFrame.lookAlong(V(f.hero().X, cloud.Y - 4, f.hero().Z), look)
		-- the edge of the blow: a curtain of torn cloud runs along the line, thin as a hair and faster than the eye
		local line = Kit.spot(level, 0.2, 1.2)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = line, line
		for i, l in { { 0.5, WHITE, 0 }, { 5, rgb(255, 226, 178), 0.62 } } do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.Texture = a, b, ID.Stream
			beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
			beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness = true, 1, 0, 2
			beam.Width0, beam.Width1, beam.Color, beam.Transparency, beam.ZOffset = l[1] :: number, l[1] :: number, ColorSequence.new(l[2] :: Color3), NumberSequence.new(l[3] :: number), i
			beam.Parent = line
			Kit.tween(beam, S.part - S.cut + 0.1, { Width0 = 0, Width1 = (l[1] :: number) * 0.4 })
		end
		a.WorldPosition = level * V(0, 6, 4)
		local far = Kit.spot(level, 0.2, 1.2)
		local foot, top = Instance.new("Attachment"), Instance.new("Attachment")
		foot.Parent, top.Parent = far, far
		foot.WorldPosition, top.WorldPosition = level * V(0, 0, -400), level * V(0, 0, -400)
		for _, l in { { 3, WHITE, 0 }, { 26, rgb(255, 226, 178), 0.6 } } do -- and on, up through the sun
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.Texture = foot, top, ID.Glow
			beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
			beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness = true, 1, 0, 2
			beam.Width0, beam.Width1, beam.Color, beam.Transparency = l[1] :: number, l[1] :: number, ColorSequence.new(l[2] :: Color3), NumberSequence.new(l[3] :: number)
			beam.Parent = far
			Kit.tween(beam, S.part - S.cut + 0.15, { Width0 = 0, Width1 = 0 })
		end
		task.delay(0.1, function() Kit.during(0.12, function(t) top.WorldPosition, foot.WorldPosition = level * V(26 * t, 330 * t, -400), level * V(-3 * t, -40 * t, -400) end, function() end) end)
		local shed = 0
		Kit.during(0.26, function(t)
			local far = 390 * t
			b.WorldPosition = level * V(0, 6, -far)
			while shed < far and shed < 300 do
				shed += if FX.quality < 0.6 then 44 else 24
				Kit.mist(level * C(0, 7, -shed), math.ceil(2 * FX.quality), 7 + shed * 0.05, 18, 0.7, FLUFF, { LightEmission = 0.3, LightInfluence = 0, Transparency = seq(0.45, 0.7, 1), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(14, 14) })
			end
		end, function() end)
	end)
	later(S.part, function() -- and now it happens
		if not f.world then return end
		Kit.tween(tone, 0.28, { Saturation = 0, Contrast = 0.16, Brightness = 0 })
		local world = f.world
		local time = 1.9
		Kit.during(time, function(t)
			local now = t * time
			for _, h in world.pieces do
				if not h.part.Parent then continue end
				local own = math.max(now - math.max(h.ahead, 0) / 520, 0) -- the wave needs its time to the horizon
				if own <= 0 then continue end
				local x = 1 - math.exp(-(if h.label then 3.4 else 9) * own) -- the flat bed is gone before its edge can be seen
				local off = side * h.side * (54 + h.more - 22 * math.clamp(h.ahead / 400, 0, 1)) * x * (1 - math.clamp(h.far / 520, 0, 0.6))
				if h.label then
					local roll = math.max(1 - h.far / 90, 0) -- the edge is thrown up and rolls back
					off += up(roll * 15 * math.sin(math.min(own * 2.3, math.pi)) * math.exp(-own * 0.7))
					h.label.Rotation = h.label.Rotation + h.side * roll * 0.35 * math.exp(-own * 2)
					local size = 1 + 0.22 * roll * x
					h.label.Size = UDim2.fromScale(size, size)
				end
				h.part.CFrame = h.cf + off
			end
		end, function() end)
		for i = 0, if FX.quality < 0.6 then 5 else 11 do -- the air that does it: plumes on both sides, one after the other
			local z = -30 + i * (if FX.quality < 0.6 then 58 else 28)
			task.delay(math.max(z, 0) / 520, function()
				for k = -1, 1, 2 do
					local at = CFrame.lookAlong(cloud + look * z + side * k * 9 - up(5), (side * k + up(0.75)).Unit)
					Kit.mist(at, math.ceil(5 * FX.quality), 17 + i, 70, 1.5, FLUFF, { LightEmission = 0.12, LightInfluence = 0, Brightness = 1, Transparency = seq(0.1, 0.5, 1), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(22, 22), Drag = 2.4 })
				end
			end)
		end
		for i = 1, 3 do -- the blow of air itself
			local hoop = Kit.hoop(0.7, WHITE, 1)
			local ring = CFrame.lookAlong(cloud + look * (i * 26 - 10) + up(5), look) * A(math.pi / 2, 0, 0)
			task.delay(i * 0.05, function() Kit.during(0.6, function(t) hoop(ring, 10 + 110 * (1 - (1 - t) ^ 2.5), 0.45 + 0.55 * t) end, function() end) end)
		end
		Kit.shake(f.hero(), 5, 0.9)
	end)
end

-- What becomes of those who were caught -----------------------------------------------------------------------------------------------
-- The blow goes through them: a line of light, a moment of nothing, then the wind bursts out of them and throws them down like stones. Nothing is left of the dead but wind.
local function strike(f: any, target: Model, root: BasePart, number: number)
	local tilt = ({ 0.5, -0.65, 0.15, -0.3, 0.85 })[number % 5 + 1]
	local across = CFrame.lookAlong(Vector3.zero, f.look) * A(0, 0, tilt)
	local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
	later(S.cut + 0.03 + number * 0.02, function()
		local time = S.part - S.cut
		local holder = Kit.spot(root.CFrame, 0.2, time + 0.6)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = holder, holder
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode = a, b, ID.Stream, Enum.TextureMode.Stretch
		beam.TextureLength, beam.TextureSpeed, beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, true, 1, 0, 3
		beam.Color, beam.Transparency, beam.ZOffset = colors(WHITE, rgb(255, 236, 200)), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0), NumberSequenceKeypoint.new(0.65, 0), NumberSequenceKeypoint.new(1, 1) }), 2
		beam.Parent = holder
		local edge = Instance.new("Highlight")
		edge.Adornee, edge.DepthMode, edge.FillColor, edge.OutlineColor, edge.FillTransparency, edge.OutlineTransparency = target, Enum.HighlightDepthMode.Occluded, rgb(255, 240, 214), WHITE, 0.75, 0.1
		edge.Parent = workspace
		Later:AddItem(edge, time + 0.5)
		Kit.during(time + 0.12, function(t)
			local s = t * (time + 0.12)
			local long = 15 * (1 - (1 - math.min(s / 0.09, 1)) ^ 2)
			local middle = if root.Parent then root.Position else holder.Position
			a.WorldPosition, b.WorldPosition = middle + across * V(-long / 2, 0, 0), middle + across * V(long / 2, 0, 0)
			local thick = if s < time then 0.9 - 0.62 * smooth(0.05, 0.35, s) else 2.4 * (1 - (s - time) / 0.12)
			beam.Width0, beam.Width1 = thick, thick
		end, function() holder:Destroy() end)
		Kit.sound(root.Position, "WindSlash", 0.5, 1.1 + number % 3 * 0.12)
	end)
	later(S.part + number * 0.03, function()
		local at = root.Position
		Kit.star(at, 7, 0.14, colors(WHITE, rgb(255, 238, 206), JADE))
		for i = 1, math.ceil(9 * FX.quality) do
			local out = across * V((if i % 2 == 0 then 1 else -1) * rng:NextNumber(0.7, 1), rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.5, 0.5))
			rush(at + out, at + out * rng:NextNumber(11, 20), 1.6, 0.34, { color = if i % 3 == 0 then JADE else WHITE, bow = 0.16 })
		end
		Kit.mist(at, math.ceil(5 * FX.quality), 5, 24, 0.8, AIR, { SpreadAngle = Vector2.new(180, 180) })
	end)
	later(S.fall, function() -- like a stone out of the sky: a cone of pressed air before him, a tail behind him
		local time = S.land - S.fall
		local tail = Kit.spot(root.CFrame, 0.6, time + 1.4)
		local smoke = Kit.emitter(tail, { Texture = ID.Dust, Color = colors(WHITE, rgb(226, 230, 238), rgb(150, 160, 178)), LightEmission = 0.15, LightInfluence = 0, Rate = 110 * FX.quality, Lifetime = range(0.5, 0.8), Speed = range(0, 3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(3, 5, 9), Transparency = seq(0.45, 0.72, 1), Brightness = 1.1 })
		local cone = Kit.hoop(time + 0.05, WHITE, 1.4)
		Kit.during(time, function(t)
			if not root.Parent then return end
			tail.CFrame = C(root.Position + up(1.5))
			cone(C(root.Position - up(2.6)), 3.4 + 0.5 * math.sin(t * 70), 1 - 0.3 * smooth(0.3, 0.7, t))
		end, function() smoke.Enabled = false end)
	end)
	later(S.land, function()
		local limbs, at = {}, root.Position
		for _, part in target:GetChildren() do if part:IsA("BasePart") and part.Transparency < 1 then table.insert(limbs, { cf = part.CFrame, size = part.Size, color = part.Color }) end end
		local floor = Kit.ground(at)
		Kit.crack(floor, 13, 2.8, MOSS)
		Kit.debris(floor + up(0.6), 7, 1.4, 46, 1.3, STONE)
		Kit.smoke(floor + up(1), math.ceil(3 * FX.quality), 7, 26, 1, DUST, { LightEmission = 0.1, Transparency = seq(0.45, 0.7, 1) })
		for _ = 1, 14 do
			local humanoid = target:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health <= 0 then
				for _, item in target:GetDescendants() do
					if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = 1 end
				end
				for i, l in limbs do -- he turns into wind: every limb goes up as dust and leaves
					if i > 15 then break end
					Kit.burst(Kit.spot(l.cf, l.size, 2.4), math.ceil(7 * FX.quality), { Texture = ID.Glow, Color = colors(WHITE, l.color:Lerp(WHITE, 0.35), JADE), LightEmission = 0.55, LightInfluence = 0, Lifetime = range(0.9, 1.9), Speed = range(1, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50), Acceleration = V(rng:NextNumber(-6, 6), 13, rng:NextNumber(-6, 6)), Drag = 0.6, Size = seq(0.5, 0.32, 0), Brightness = 1.8 })
				end
				Kit.burst(Kit.spot(C(at), V(3, 4, 3), 2.4), math.ceil(12 * FX.quality), { Texture = ID.Leaf, Color = colors(WHITE), LightInfluence = 0.25, Lifetime = range(1, 2), Speed = range(3, 9), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, 7, 0), Rotation = range(0, 360), RotSpeed = range(-240, 240), Size = seq(0.8, 0.4), Brightness = 1.3 })
				return
			end
			task.wait(0.04)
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
	Kit.sound(if f.watched then SoundService else at, "WindSky", 1.2, 1)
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
		Kit.sound(if f.watched then SoundService else at + up(40), "WindCut", 1.3, 1)
		if f.watched then
			Kit.sweep(CFrame.lookAlong(f.hero() + look * 4, look) * A(0, 0.5, -0.5), 17, -130, 60, 0.3, WHITE)
			Kit.shake(f.hero(), 1.6, 0.2)
		end
	end)
	task.delay(S.part, function() Kit.sound(if f.watched then SoundService else at + up(60), "WindRift", 1.5, 1) end)
	task.delay(S.fall, function()
		Cloak.spread(c.character, 1.25)
		Kit.sound(if f.watched then f.hero() else at, "WindGust", 1.2, 0.75)
		for i = 1, math.ceil((if f.watched then 14 else 30) * FX.quality) do -- the sky falls with them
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
			strike(f, target, root, #f.prey)
			if target == Players.LocalPlayer.Character then watch(f) end
		end
	end
end

return Sky
