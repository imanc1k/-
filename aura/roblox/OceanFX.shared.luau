-- The ultimate of the water hero on the screen: a wave as high as a house falls over the arena, and then it lies on the ground of the sea. Silence. A shadow passes under the light, comes
-- back out of the dark with open jaws and takes everybody. Then the sea falls apart. Whom it catches is decided by HeroTide after the same times (Moves.OCEAN).
-- The sea is built only for the hero and those he has caught; everybody else sees a hill of dark water.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Sky = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("SkyFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, FOAM, PALE, SEA, DEEP, INK = Color3.new(1, 1, 1), rgb(226, 242, 246), rgb(150, 206, 222), rgb(58, 138, 172), rgb(14, 58, 86), rgb(5, 18, 30)
local DROPS, MIST = colors(WHITE, FOAM, PALE), colors(rgb(214, 232, 238), rgb(140, 178, 192))
local HIDDEN = C(0, -500, 0)
local S = Moves.OCEAN
local BIG = 14 -- the whale: about seventy studs
local LIGHT = { Ambient = rgb(104, 150, 168), OutdoorAmbient = rgb(136, 184, 198), Brightness = 1.7, ClockTime = 19.5 }
local DARK = rgb(5, 34, 58) -- what is far away looks like this

-- The whale in its pieces. set(frame, how far the jaws are open in degrees, beat of the tail, how bright 0..1)
local function whale(life: number): any
	local list = {}
	local body = Instance.new("Model") -- what lies between it and the eye is water: the darker parts of it turn blue
	body.Name, body.Parent = "GreatWhale", workspace
	Later:AddItem(body, life)
	local haze = Instance.new("Highlight")
	haze.DepthMode, haze.FillColor, haze.FillTransparency, haze.OutlineTransparency, haze.Parent = Enum.HighlightDepthMode.Occluded, rgb(74, 146, 176), 1, 1, body
	for _, name in { "WhaleBody", "WhaleJaw", "WhaleTail", "WhaleFin", "WhaleFinL" } do list[name] = Kit.mesh(name, HIDDEN, 1, life) list[name].Parent = body end
	local w = {}
	function w.set(cf: CFrame, open: number, beat: number, shade: number)
		local frame = cf * A(beat * 0.12, 0, 0)
		Kit.put(list.WhaleBody, frame, BIG)
		Kit.put(list.WhaleJaw, frame * C(0, -0.06 * BIG, -0.42 * BIG) * A(-math.rad(open), 0, 0), BIG)
		Kit.put(list.WhaleTail, frame * C(0, 0.09 * BIG, 1.25 * BIG) * A(beat, 0, 0), BIG)
		Kit.put(list.WhaleFin, frame * C(0.45 * BIG, -0.2 * BIG, -0.25 * BIG) * A(0, 0, -0.35 + beat * 0.7), BIG)
		Kit.put(list.WhaleFinL, frame * C(-0.45 * BIG, -0.2 * BIG, -0.25 * BIG) * A(0, 0, 0.35 - beat * 0.7), BIG)
		for _, part in list do part.Color = INK:Lerp(WHITE, shade) end
		haze.FillTransparency = 1 - 0.17 * shade
	end
	function w.stop() body:Destroy() end
	return w
end

-- The place under water ------------------------------------------------------------------------------------------------------------
local FAR, WALLS, TOP, LOW = 170, 12, 60, 12
local function ring(folder: Folder, face: CFrame, far: number, color: Color3, clear: number, each: ((Part, number, number) -> ())?): { Part }
	local list = {}
	local own = 2 * far * math.tan(math.pi / WALLS)
	local wide, thick = if each then own + 2 else own, if each then 0.4 else 0.05 -- see-through walls must not lie over each other
	for i = 1, WALLS do
		local wall = Sky.plate(V(wide, TOP + LOW, thick), face * A(0, (i - 0.5) / WALLS * TAU, 0) * C(0, (TOP - LOW) / 2, -far), color, folder)
		if each then each(wall, i, own) else Sky.veil(wall, Enum.NormalId.Back, color, clear) end
		list[i] = wall
	end
	return list
end
local function net(part: Part, side: Enum.NormalId, tiles: number, color: Color3, clear: number, edge: Color3): (number) -> () -- the light that dances on the floor and under the waves; gives back what moves it
	local gui = Sky.screen(part, side, 512, 512)
	local list = {}
	for i = 1, if FX.quality < 0.6 then 1 else 2 do
		local label = Sky.image(gui, ID.Net, 1, color, clear, i)
		local many = tiles + i - 1
		label.ScaleType, label.TileSize = Enum.ScaleType.Tile, UDim2.fromScale(1 / (many + 1), 1 / (many + 1))
		label.AnchorPoint, label.Size = Vector2.zero, UDim2.fromScale((many + 1) / many, (many + 1) / many)
		list[i] = { label = label, step = 1 / many, way = i * 2 - 3 }
	end
	Sky.image(gui, ID.SeaRim, 1, edge, 0, 5)
	return function(t: number)
		for i, l in list do
			l.label.Position = UDim2.fromScale(-l.step * ((t * (0.16 + i * 0.05) * l.way) % 1), -l.step * ((t * 0.12 * i) % 1))
		end
	end
end
local function ocean(ground: Vector3, look: Vector3, side: Vector3): any
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "WaterDeep", workspace
	Later:AddItem(folder, S.rest)
	local face = CFrame.lookAlong(ground, look)
	local parts = {}
	local function take(list: { Part }) for _, p in list do table.insert(parts, { part = p, cf = p.CFrame }) end end
	take(ring(folder, face, FAR, DARK, 0, function(wall, i, own)
		local gui = Sky.screen(wall, Enum.NormalId.Back, 320, 256)
		local far = Sky.image(gui, ID.SeaFar, 1, WHITE, 0, 1)
		Sky.slice(far, 3 - i % 4, own, 2)
		Sky.fade(gui, DARK, 0.3)
	end))
	-- the water itself: the farther something is, the more of it lies in between
	for i, far in if FX.quality < 0.6 then { 95 } else { 84, 112 } do take(ring(folder, face, far, DARK, if FX.quality < 0.6 then 0.55 else 0.72 - i * 0.06)) end
	local lid = Sky.plate(V(2 * FAR + 60, 0.4, 2 * FAR + 60), C(ground + up(TOP)), DARK, folder)
	local glow = Sky.screen(lid, Enum.NormalId.Bottom, 512, 512)
	glow.Name = "WaterLid"
	local shade = Instance.new("Frame")
	shade.Size, shade.BorderSizePixel, shade.BackgroundColor3 = UDim2.fromScale(1, 1), 0, DARK
	shade.Parent = glow
	Sky.image(glow, ID.Glow, 0.7, rgb(150, 220, 232), 0, 1)
	Sky.image(glow, ID.Glow, 0.3, WHITE, 0.2, 2)
	take({ lid })
	local waves = Sky.plate(V(214, 0.2, 214), C(ground + up(TOP - 1)), WHITE, folder)
	waves.Transparency = 1
	take({ waves })
	local bed = Sky.plate(V(300, 0.1, 300), C(ground + up(0.12)), WHITE, folder)
	bed.Transparency = 1
	local moving = { net(waves, Enum.NormalId.Bottom, 4, rgb(220, 246, 250), 0.35, DARK), net(bed, Enum.NormalId.Top, 9, rgb(150, 214, 226), 0.62, rgb(8, 28, 44)) }
	for i = 1, if FX.quality < 0.6 then 3 else 7 do -- the light that falls down from above
		local ray = Kit.spot(C(ground), 0.2, S.drain)
		ray.Parent = folder
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = ray, ray
		local at = ground + around(i * 2.4, 8 + i * 6)
		a.WorldPosition, b.WorldPosition = at + up(TOP) + side * 12, at - side * 4
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = a, b, ID.Glow, Enum.TextureMode.Stretch, 0.5, 0
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.Color = true, 0.9, 0, 1, ColorSequence.new(rgb(130, 200, 214))
		beam.Width0, beam.Width1 = 5, rng:NextNumber(10, 18)
		beam.Transparency = seq(0.62, 0.8, 1)
		beam.Parent = ray
	end
	local box = Kit.spot(face * C(0, 15, -10), V(90, 30, 90), S.drain - S.flood + 1)
	box.Parent = folder
	local dust = Kit.emitter(box, { Texture = ID.Glow, Color = colors(PALE), LightEmission = 0.4, LightInfluence = 0, Rate = 60 * FX.quality, Lifetime = range(3, 4), Speed = range(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Size = seq(0.16), Transparency = seq(1, 0.45, 0.5, 1), Brightness = 1.2 })
	dust:Emit(math.ceil(150 * FX.quality))
	local bubbles = Kit.emitter(box, { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.3, LightInfluence = 0, Rate = 26 * FX.quality, Lifetime = range(1.6, 2.6), Speed = range(5, 9), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Size = seq(0.2, 0.55), Transparency = seq(0.15, 0.3, 1) })
	bubbles:Emit(math.ceil(60 * FX.quality))
	return { folder = folder, parts = parts, moving = moving, dust = dust, bubbles = bubbles }
end

-- The film -------------------------------------------------------------------------------------------------------------------------------
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local c, look, side, ground, foot = f.c, f.look, f.side, f.ground :: Vector3, f.foot :: Vector3
	local wide = Scene.fit(1.1)
	local begin = os.clock() - f.born
	local function later(s: number, what: () -> ()) task.delay(math.max(s - begin, 0), what) end
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
	local function clear(at: Vector3, eye: Vector3): Vector3
		local wall = workspace:Raycast(at, eye - at, walls)
		return if wall then at + (eye - at).Unit * math.max(wall.Distance - 1.2, 4) else eye
	end
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "SeaLight", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	later(S.flood - 0.22, function() -- foam on the lens
		local foam = Kit.spot(C(ground), 5, 1.6)
		local e = Kit.emitter(foam, { Texture = ID.Dust, Color = colors(WHITE, FOAM), LightEmission = 0.3, LightInfluence = 0, Rate = 80 * FX.quality, Lifetime = range(0.3, 0.5), Speed = range(6, 14), SpreadAngle = Vector2.new(180, 180), Size = seq(7, 13), Transparency = seq(1, 0.1, 1), Rotation = range(0, 360) })
		local b = Kit.emitter(foam, { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.4, LightInfluence = 0, Rate = 120 * FX.quality, Lifetime = range(0.5, 1), Speed = range(5, 12), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Size = seq(0.3, 0.8), Transparency = seq(0.1, 0.2, 1) })
		Kit.during(0.5, function() foam.CFrame = workspace.CurrentCamera.CFrame * C(0, -1, -10) end, function() e.Enabled, b.Enabled = false, false end)
	end)
	later(S.flood, function()
		f.world = ocean(ground, look, side)
		Sky.day(true, 0, LIGHT)
		tone.TintColor, tone.Saturation, tone.Contrast = rgb(196, 236, 246), -0.05, 0.1
		Kit.tween(tone, S.come - S.flood, { TintColor = rgb(170, 220, 238), Brightness = -0.03, Contrast = 0.18 })
		local world = f.world
		Kit.during(S.land - S.flood, function(t)
			local s = S.flood + t * (S.land - S.flood)
			for _, move in world.moving do move(s) end
			if s < S.drain then return end
			world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
			local k = (s - S.drain) / (S.land - S.drain) -- it comes down: first slowly, then all of it
			for _, h in world.parts do h.part.CFrame = h.cf - up((TOP + 2) * k ^ 1.7) end
		end, function() world.folder:Destroy() end)
	end)
	-- the great one
	local mouth = ground + up(S.mouth)
	later(S.shade - 0.95, function() -- only a shadow under the light
		local time = 1.75
		local w = whale(time + 0.2)
		Kit.during(time, function(t)
			local at = ground - look * (70 - 175 * t) + side * (-16 + 14 * t) + up(41 - 4 * t)
			w.set(CFrame.lookAlong(at, look + side * 0.08) * A(0, 0, 0.12 * math.sin(t * 5)), 3, math.sin(t * 7) * 0.24, 0.03)
		end, function() w.stop() end)
	end)
	later(S.come - 0.5, function()
		local time = S.drain + 0.25 - (S.come - 0.5)
		local w = whale(time + 0.2)
		local head = Kit.spot(C(mouth + look * 100), V(9, 7, 9), time + 1)
		local swirl = Kit.emitter(head, { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.3, LightInfluence = 0, Rate = 90 * FX.quality, Lifetime = range(0.6, 1.2), Speed = range(2, 8), SpreadAngle = Vector2.new(180, 180), Size = seq(0.4, 1.1), Transparency = seq(0.1, 0.3, 1) })
		Kit.during(time, function(t)
			local s = S.come - 0.5 + t * time
			local at, dir -- where the jaws are
			if s < S.bite then
				local k = (s - S.come + 0.5) / (S.bite - S.come + 0.5)
				local far = 120 * (1 - k) ^ 1.1 -- it does not hurry, and then it does
				at, dir = mouth + look * far + up(9 * math.sin(math.min(far / 120, 1) * math.pi / 2)) - side * 6 * math.sin(far / 120 * math.pi), -look - up(0.1 * (1 - k))
			else
				local k = (s - S.bite) / (S.drain + 0.25 - S.bite)
				at = mouth - look * (112 * k) + up(66 * k * k) - side * 26 * k * k
				dir = -look * 112 + up(132 * k * 0.55) - side * 40 * k
			end
			local open = 6 + 40 * smooth(S.come - 0.1, S.bite - 0.45, s) * (1 - smooth(S.bite - 0.1, S.bite + 0.06, s))
			local shade = 0.05 + 0.95 * smooth(S.come - 0.25, S.bite - 0.35, s)
			dir = dir.Unit
			w.set(CFrame.lookAlong(at - dir * 1.45 * BIG, dir) * A(0, 0, 0.1 * math.sin(s * 2)), open, math.sin(s * 5.4) * 0.26, shade)
			head.CFrame = C(at)
		end, function()
			w.stop()
			swirl.Enabled = false
		end)
	end)
	later(S.bite, function()
		Kit.shake(f.hero(), 4.5, 0.6)
		Kit.burst(Kit.spot(C(mouth), V(9, 7, 9), 2), math.ceil(110 * FX.quality), { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.4, LightInfluence = 0, Lifetime = range(0.6, 1.5), Speed = range(8, 34), SpreadAngle = Vector2.new(180, 180), Size = seq(0.4, 1.5), Transparency = seq(0, 0.2, 1), Drag = 3 })
		Kit.mist(mouth, math.ceil(12 * FX.quality), 13, 26, 1, MIST, { SpreadAngle = Vector2.new(180, 180), Transparency = seq(0.35, 0.7, 1) })
		if FX.flashes then
			Kit.tween(tone, 0.03, { Contrast = 0.7, Saturation = -0.9 })
			task.delay(0.1, Kit.tween, tone, 0.3, { Contrast = 0.18, Saturation = -0.05 })
		end
	end)
	later(S.drain, function() Kit.tween(tone, 0.5, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 }) end)
	later(S.drain + 0.1, function() Sky.day(false, S.land - S.drain - 0.15) end)
	local last = S.rest + 0.3
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		local hero = f.hero()
		if s < S.flood then -- the wall of water behind him
			local k = smooth(0, S.flood, s)
			local eye = clear(ground + up(5), ground + look * (17 + 3 * k) * wide - side * (9 - 2 * k) + up(2.6))
			return CFrame.lookAt(eye, (ground * 0.45 + hero * 0.55) + up(5 + 7 * smooth(0.2, 0.8, s))) * A(0, 0, 0.05 * k), 66 + 8 * k, 14
		elseif s < S.shade + 0.72 then -- silence; they hang there; something passes above
			local k = (s - S.flood) / (S.shade + 0.72 - S.flood)
			local eye = clear(ground + up(5), ground - look * (17 - 5 * k) * wide - side * (13 - 7 * k) + up(2.2 + 1.2 * k))
			return CFrame.lookAt(eye, ground + look * (6 + 14 * k) + up(13 + 9 * math.sin(k * math.pi * 0.8))), 72, 14
		elseif s < S.bite - 0.26 then -- over his shoulder into the dark
			local k = smooth(S.shade + 0.72, S.bite - 0.26, s)
			local eye = hero - look * (8.5 - 1.5 * k) * wide + side * (3.6 - 0.8 * k) + up(2.6)
			return CFrame.lookAt(eye, ground + look * 34 - side * 3 + up(12)), 58 + 8 * k, 8
		elseif s < S.bite + 0.42 then -- from the side: the jaws and they
			local k = (s - S.bite + 0.26) / 0.68
			local eye = clear(ground + up(6), ground - side * 25 * wide + look * (2 - 8 * k) + up(7))
			return CFrame.lookAt(eye, ground + look * (9 - 16 * k) + up(13 + k)), 70, 20
		elseif s < S.drain + 0.1 then -- it passes him by and goes up to the light
			local k = smooth(S.bite + 0.42, S.drain + 0.1, s)
			local eye = hero + look * 10 * wide + side * 3.5 - up(1.2)
			return CFrame.lookAt(eye, hero - look * 14 - side * (9 - 3 * k) + up(5 + 16 * k)), 76, 8
		end
		local k = smooth(S.drain, S.rest, s) -- the sea falls apart, and they lie on the wet floor
		local eye = clear(ground + up(5), ground - side * (24 - 3 * k) * wide + look * 13 + up(3 + 3 * k))
		local high = 20 * (1 - smooth(S.drain + 0.15, S.land, s))
		return CFrame.lookAt(eye, ground * 0.55 + hero * 0.45 + up(3 + high)), 70 - 6 * k, 14
	end)
end

-- What everybody sees ------------------------------------------------------------------------------------------------------------------------
local Ocean = {}
function Ocean.bind(Tide: any): ((any) -> (), (any, string, { Model }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function cast(c: any)
		local look = c.data.look :: Vector3
		local at, R = c.at :: Vector3, c.p.radius
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = at, foot = c.data.foot or at - look * 15, born = os.clock(), prey = {}, watched = false } :: any
		shows[c.character] = f
		f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else f.foot + up(3) end
		if c.own then watch(f) end
		Tide.swell(c.character, 2.8, S.flood)
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		sound("OceanFall", 1.3, 1)
		-- the floor is wet at once, water runs to him from everywhere, the wave grows behind his back
		Kit.floor(at, ID.Wet, R * 0.6, R * 2.6, S.gather, S.rest + 0.8, WHITE, { bright = 0.95 })
		Kit.shake(at, 1.6, S.flood)
		local LIFE = S.flood + 0.15
		local wave = Kit.mesh("OceanWave", HIDDEN, 1, LIFE + 0.1)
		local base = CFrame.lookAlong(at, look)
		local spray = Kit.spot(base, V(90, 2, 6), LIFE + 1.2)
		Kit.emitter(spray, Kit.with(Kit.BOOK, { Texture = ID.Spray, Color = colors(WHITE), LightEmission = 0.12, LightInfluence = 0, Rate = 60 * FX.quality, Lifetime = range(0.4, 0.7), Speed = range(6, 16), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(30, 30), Size = seq(8, 13), Transparency = seq(0.1, 0.5), Brightness = 1.15 }))
		Kit.emitter(spray, { Texture = ID.Dust, Color = MIST, LightEmission = 0.15, LightInfluence = 0, Rate = 40 * FX.quality, Lifetime = range(0.6, 1), Speed = range(4, 12), SpreadAngle = Vector2.new(60, 60), Rotation = range(0, 360), Size = seq(8, 18), Transparency = seq(0.55, 1) })
		Kit.during(LIFE, function(t)
			local s = t * LIFE
			local rise = smooth(0, S.flood * 0.75, s)
			local z = 78 - 24 * smooth(0, S.gather, s) - 80 * smooth(S.gather, LIFE, s) ^ 1.6
			Kit.put(wave, base * C(0, -2, z - 18), V(46, 3 + 33 * rise, 17))
			spray.CFrame = base * C(0, 34 * rise, z - 12)
		end, function()
			wave:Destroy()
			for _, e in spray:GetChildren() do (e :: any).Enabled = false end
		end)
		for i = 1, 8 do task.delay(i * 0.08, Tide.splash, at + around(i * 2.4, R * 0.8), 6, { dry = true, drops = 6 }) end
		task.delay(S.flood - 0.05, function()
			if f.watched then return end -- from outside: a hill of dark water
			local hill = Instance.new("Part")
			hill.Shape, hill.Name, hill.Anchored, hill.CanCollide, hill.CanQuery, hill.CanTouch, hill.CastShadow = Enum.PartType.Ball, "WaterHill", true, false, false, false, false
			hill.Material, hill.Color, hill.Transparency = Enum.Material.SmoothPlastic, DEEP, 0.3
			hill.Parent = workspace
			Later:AddItem(hill, S.land)
			local time = S.land - S.flood
			Kit.during(time, function(t)
				local s = S.flood + t * time
				local k = smooth(S.flood, S.flood + 0.4, s) * (1 - smooth(S.drain + 0.1, S.land, s)) + 0.01
				hill.CFrame, hill.Size = C(at), Vector3.one * (R + 5) * 2 * k * (1 + 0.015 * math.sin(s * 6))
			end, function() hill:Destroy() end)
			for i = 1, 10 do Tide.splash(at + around(i / 10 * TAU, R + 5), 9, { dry = true, drops = 5 }) end
		end)
		task.delay(S.shade - 0.75, sound, "OceanWhale", 0.9, 1)
		task.delay(S.bite - 0.12, sound, "OceanBite", 1.4, 1)
		task.delay(S.drain, sound, "OceanDrop", 1.4, 1)
		task.delay(S.drain + 0.05, function() -- it rains out of what was the sea
			for i = 1, math.ceil(20 * FX.quality) do
				task.delay(i * 0.02, function()
					local from = at + around(i * 2.4, R * math.sqrt(i / 20) * 1.2) + up(46)
					Kit.sparks(from, 5, 90, 0.42, 0.6, DROPS, { EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(7, 7), Brightness = 2 })
				end)
			end
		end)
		task.delay(S.land - 0.04, function()
			Kit.shake(at, 6, 0.9)
			Tide.leap("crown", C(at), V(R * 0.9, 24, R * 0.9), 1.25)
			for i = 1, if FX.quality < 0.6 then 6 else 12 do
				local out = around(i / 12 * TAU, 1)
				if f.watched and out:Dot(-f.side) > 0.3 then continue end -- the camera stands there
				task.delay(i % 3 * 0.05, Tide.splash, at + out * R * (0.45 + i % 3 * 0.28), 13 + i % 3 * 3, { drops = 9, dry = i % 3 ~= 0, stay = 3 })
			end
			Kit.ring(at + up(0.6), 6, R * 4, 0.6, WHITE, DEEP)
			Kit.mist(at + up(2), math.ceil(14 * FX.quality), 16, 44, 1.3, MIST, { SpreadAngle = Vector2.new(180, 12), EmissionDirection = Enum.NormalId.Front })
			Kit.crack(at, R * 1.8, 2.4, DEEP)
			for i = 0, 5 do Tide.wet(at + around(i * 1.05, R * 0.8), R * 1.1, 3) end
		end)
	end
	-- Those who were taken: gone in its jaws, given back by the falling sea without life, and then only water.
	local function cue(c: any, _: string, list: { Model })
		local f = shows[c.character]
		if not f then return end
		for i, target in list do
			local root = Kit.rootOf(target)
			if not root then continue end
			table.insert(f.prey, root)
			if target == Players.LocalPlayer.Character then watch(f) end
			local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
			local function fade(clear: number)
				for _, item in target:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = clear end end
			end
			later(S.flood, function() -- his last air
				local breath = Kit.spot(root.CFrame, 1, S.bite - S.flood + 2)
				local air = Kit.emitter(breath, { Texture = ID.Bubble, Color = colors(WHITE), LightEmission = 0.4, LightInfluence = 0, Rate = 16 * FX.quality, Lifetime = range(0.9, 1.6), Speed = range(5, 9), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16), Size = seq(0.2, 0.6), Transparency = seq(0, 0.2, 1) })
				Kit.during(S.bite - S.flood, function() if root.Parent then breath.CFrame = root.CFrame * C(0, 2, -0.8) end end, function() air.Enabled = false end)
			end)
			later(S.bite + 0.05, function() fade(1) end)
			later(S.drain + 0.1, function() fade(0) end)
			later(S.land + i * 0.02, function()
				Tide.splash(Kit.ground(root.Position), 12, { drops = 26 })
				for _ = 1, 14 do
					local humanoid = target:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health <= 0 then
						local limbs = {}
						for _, part in target:GetChildren() do if part:IsA("BasePart") and part.Transparency < 1 then table.insert(limbs, part) end end
						for n, part in limbs do -- he runs apart
							if n > 15 then break end
							Kit.burst(Kit.spot(part.CFrame, part.Size, 2), math.ceil(8 * FX.quality), { Texture = ID.Glow, Color = colors(WHITE, PALE, SEA), LightEmission = 0.4, LightInfluence = 0, Lifetime = range(0.6, 1.3), Speed = range(3, 11), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(70, 70), Acceleration = up(-34), Size = seq(0.45, 0.3, 0.05), Brightness = 1.8 })
						end
						fade(1)
						Tide.wet(Kit.ground(root.Position), 9, 2.4)
						return
					end
					task.wait(0.04)
				end
			end)
		end
	end
	return cast, cue
end

return Ocean
