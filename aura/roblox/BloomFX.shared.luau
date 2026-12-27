-- The ultimate of the poison hero on the screen: silence, one drop falls from his finger, a black mirror runs over the arena, night stands round it. Stems break out of the floor and through everybody
-- he has caught, all flowers open at once, and the enemies fall apart into petals. Whom it catches is decided by HeroVenom after the same times (Moves.BLOOM).
-- The night is built only for the hero and those he has caught; everybody else sees the black floor and the field on it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Sky = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("SkyFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, VIOLET, INK, TOXIC = Color3.new(1, 1, 1), rgb(214, 184, 244), rgb(136, 72, 204), rgb(9, 5, 15), rgb(150, 232, 62)
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local S = Moves.BLOOM
local DUSK = { Color = rgb(178, 160, 190) } -- the flowers are nearly black
local LIGHT = { Ambient = rgb(112, 96, 136), OutdoorAmbient = rgb(132, 112, 160), Brightness = 1.5, ClockTime = 19.5 }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- Night all round ---------------------------------------------------------------------------------------------------------------------------
local FAR, WALLS, TOP, LOW = 170, 12, 60, 12
local function night(ground: Vector3, look: Vector3): any
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "NightField", workspace
	Later:AddItem(folder, S.rest)
	local face = CFrame.lookAlong(ground, look)
	local fading: { any } = {} -- what comes and goes: { instance, property, where it ends }
	local function ring(far: number, clear: number, picture: boolean)
		local wide = 2 * far * math.tan(math.pi / WALLS) + (if picture then 0.1 else -0.02)
		for i = 1, WALLS do
			local wall = Sky.plate(V(wide, TOP + LOW, 0.4), face * A(0, (i - 0.5) / WALLS * TAU, 0) * C(0, (TOP - LOW) / 2, -far), rgb(16, 9, 26), folder)
			table.insert(fading, { wall, "Transparency", clear })
			if not picture then continue end
			local image = Sky.image(Sky.screen(wall, Enum.NormalId.Back, 320, 256), ID.NightFar, 1, WHITE, 0, 1)
			image.AnchorPoint, image.Position, image.Size = Vector2.zero, UDim2.fromScale(-(3 - i % 4), 0), UDim2.fromScale(4, 1)
			table.insert(fading, { image, "ImageTransparency", 0 })
		end
	end
	ring(FAR, 0, true)
	ring(if FX.quality < 0.6 then 95 else 85, 0.45, false) -- haze: what stands on the arena sinks into it
	local lid = Sky.plate(V(2 * FAR + 60, 0.4, 2 * FAR + 60), C(ground + up(TOP)), rgb(4, 3, 10), folder)
	table.insert(fading, { lid, "Transparency", 0 })
	-- the moon stands behind the hero, and in the floor
	local back = -look
	local moon = Kit.spot(C(ground + back * 80 + up(15)), 0.2, S.rest)
	moon.Parent = folder
	for i, layer in { { ID.Glow, 78, rgb(126, 74, 190), 0.2 }, { ID.Glow, 40, rgb(206, 170, 246), 0.1 } } :: { any } do
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.LightInfluence, gui.Brightness, gui.MaxDistance, gui.ResetOnSpawn, gui.StudsOffsetWorldSpace = UDim2.fromScale(layer[2], layer[2]), 0, 1.4, 3000, false, look * i
		gui.Parent = moon
		table.insert(fading, { Sky.image(gui, layer[1], 1, layer[3], 1, i), "ImageTransparency", layer[4] })
	end
	local disc = Sky.plate(V(12, 12, 12), moon.CFrame, rgb(226, 208, 246), folder)
	disc.Shape = Enum.PartType.Ball
	table.insert(fading, { disc, "Transparency", 0 })
	local bed = Sky.plate(V(320, 0.1, 320), C(ground + up(0.12)), rgb(8, 5, 13), folder, Enum.Material.SmoothPlastic)
	bed.Reflectance = 0.22
	table.insert(fading, { bed, "Transparency", 0 })
	local glade = Kit.spot(C(ground), 0.2, S.rest)
	glade.Parent = folder
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = glade, glade
	local side = look:Cross(up(1))
	a.WorldCFrame = CFrame.fromMatrix(ground + back * 130 + up(0.24), look, side, look:Cross(side))
	b.WorldCFrame = a.WorldCFrame + look * 150
	local path = Instance.new("Beam")
	path.Attachment0, path.Attachment1, path.Texture, path.TextureMode, path.TextureLength, path.TextureSpeed, path.FaceCamera = a, b, ID.Glow, Enum.TextureMode.Stretch, 1, 0, false
	path.LightEmission, path.LightInfluence, path.Brightness, path.Color, path.Width0, path.Width1, path.Transparency = 0.8, 0, 1, ColorSequence.new(rgb(150, 110, 200)), 34, 14, seq(0.4, 0.55, 1)
	path.Parent = glade
	path.Enabled = false
	for _, f in fading do f[1][f[2]] = 1 end
	local world = { folder = folder }
	function world.show(on: boolean, time: number)
		for _, f in fading do Kit.tween(f[1], time, { [f[2]] = if on then f[3] else 1 }) end
		task.delay(time * 0.7, function() path.Enabled = on end)
	end
	return world
end

-- The film ------------------------------------------------------------------------------------------------------------------------------------
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local look, side, ground = f.look, f.side, f.ground :: Vector3
	local wide = Scene.fit(1.1)
	local begin = os.clock() - f.born
	local function later(s: number, what: () -> ()) task.delay(math.max(s - begin, 0), what) end
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
	local function clear(at: Vector3, eye: Vector3): Vector3
		local wall = workspace:Raycast(at, eye - at, walls)
		return if wall then at + (eye - at).Unit * math.max(wall.Distance - 1.2, 3) else eye
	end
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "NightTone", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	Kit.tween(tone, 0.9, { Saturation = -0.55, Brightness = 0, Contrast = 0.16, TintColor = rgb(214, 198, 255) }) -- the colours go first
	later(S.touch, function()
		f.world = night(ground, look)
		f.world.show(true, 0.75)
		Sky.day(true, 0, LIGHT)
		Kit.tween(tone, 0.8, { Saturation = -0.35, Brightness = -0.02, Contrast = 0.12, TintColor = rgb(236, 226, 255) })
	end)
	later(S.open, function() -- and come back with the flowers
		if FX.flashes then
			tone.Brightness, tone.Contrast = 0.1, 0.4
		end
		Kit.tween(tone, 0.5, { Saturation = 0.18, Contrast = 0.1, Brightness = 0.02 })
	end)
	later(S.rest, function() if f.world then f.world.folder:Destroy() end end)
	later(S.rest - 0.7, function()
		Kit.tween(tone, 0.65, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 })
		if f.world then
			f.world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
			f.world.show(false, 0.6)
		end
		Sky.day(false, 0.6)
	end)
	local last = S.rest + 0.1
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		local hero, finger = f.hero(), f.finger()
		if s < S.drop then -- his hand
			local k = smooth(0, S.drop, s)
			local turn = 2.75 - 2.25 * smooth(0, S.gather + 0.5, s) -- round him from behind, so that he stays in the picture
			local eye = clear(hero + up(1), hero + (look * math.cos(turn) + side * math.sin(turn)) * (9.8 - 3.4 * k) * wide + up(1.6 - 1.1 * k))
			return CFrame.lookAt(eye, (hero + up(1.2)):Lerp(finger, 0.3 + 0.45 * k)), 56 - 10 * k, 6
		elseif s < S.touch + 0.12 then -- the drop
			local at = f.drop or finger
			local low = V(at.X, f.foot.Y, at.Z)
			local eye = clear(low + up(1), low + look * 6.4 + side * 3.4 + up(1))
			return CFrame.lookAt(eye, at:Lerp(low + up(1.2), 0.45)), 58, 5
		elseif s < S.root + 0.05 then -- black runs out from under him
			local k = smooth(S.touch + 0.12, S.root + 0.05, s)
			local eye = clear(hero + up(3), hero - look * (6 + 8 * k) * wide + up(5 + 9 * k) + side * 4)
			return CFrame.lookAt(eye, ground:Lerp(hero, 0.35 - 0.25 * k) - up(1)), 66, 14
		elseif s < S.open + 0.5 then -- close to one of them, from below, the moon behind him
			local k = smooth(S.root + 0.05, S.open + 0.4, s)
			local prey = f.prey[1]
			local at = if prey and prey.Parent then prey.Position else ground + up(3)
			local eye = clear(at, at + look * (8.4 - 0.4 * k) * wide + side * (7.5 - 9.5 * k) - up(1.4 - 0.9 * k))
			return CFrame.lookAt(eye, at + up(0.5 + 0.5 * k)) * A(0, 0, 0.05 * (1 - k)), 60, 7
		elseif s < S.wither + 0.75 then -- everything opens, and they are gone
			local k = smooth(S.open + 0.5, S.wither + 0.75, s)
			local eye = clear(ground + up(9), ground + look * (33 + 7 * k) * wide + side * (20 - 9 * k) + up(12 - 5 * k))
			return CFrame.lookAt(eye, ground + up(6 + 3 * k)), 64, 18
		end
		local k = smooth(S.wither + 0.75, S.rest, s) -- he alone
		local eye = clear(hero + up(1), hero + look * (10.5 - 1.5 * k) * wide + side * (4.5 - 7 * k) + up(0.6 + 0.5 * k))
		return CFrame.lookAt(eye, hero + up(1.5)), 58, 7
	end)
end

-- What everybody sees --------------------------------------------------------------------------------------------------------------------------
local function petals(at: any, box: Vector3, count: number, speed: number, life: number, more: { [string]: any }?) -- they fly up, turn over and drift away
	Kit.burst(Kit.spot(at, box, life + 0.3), math.ceil(count * FX.quality), Kit.with({
		Texture = ID.Petal, Color = colors(WHITE), LightEmission = 0.1, LightInfluence = 0, Brightness = 1.7, Lifetime = range(life * 0.5, life), Speed = range(speed * 0.3, speed), SpreadAngle = Vector2.new(180, 180), Drag = 1.6, Acceleration = V(3, 2.4, 1),
		Rotation = range(0, 360), RotSpeed = range(-220, 220), Size = seq(0.7, 0.85, 0.5), Transparency = seq(0, 0, 1), Squash = seq(0, 0.6, -0.5, 0.4),
	}, more))
end
local Bloom = {}
function Bloom.bind(Venom: any): ((any) -> (), (any, string, { Model }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function cast(c: any)
		local look = c.data.look :: Vector3
		local at, R = c.at :: Vector3, c.p.radius
		local foot = c.data.foot or at - look * S.back
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = at, foot = foot, born = os.clock(), prey = {}, watched = false, drop = nil } :: any
		shows[c.character] = f
		local hand = Kit.limbs(c.character).right
		f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else foot + up(3) end
		f.finger = function(): Vector3 return if hand.Parent then Kit.palm(hand) + look * 0.35 else foot + look * 2.4 + up(4) end
		if c.own then watch(f) end
		local function later(s: number, what: () -> ()) task.delay(s, what) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		sound("VenomHush", 1.1, 1)
		-- the veins run empty into one finger, the drop swells there
		Venom.swell(c.character, 1.8, S.drop)
		local bead = Kit.mesh("Drop", HIDDEN, 0.1, S.touch + 0.3, { Material = Enum.Material.SmoothPlastic, Color = rgb(58, 30, 88), TextureID = "", Reflectance = 0.25 })
		if c.own then Kit.light(c.root, rgb(196, 160, 240), 15, 3.5, S.touch + 0.6) end -- all light goes to the hand
		local gleam = Kit.spot(C(0, -500, 0), 0.2, S.touch + 0.3)
		Kit.emitter(gleam, { Texture = ID.Glow, Color = colors(rgb(168, 92, 250)), LightEmission = 1, LightInfluence = 0, Rate = 20, Lifetime = range(0.2), Speed = range(0), Size = seq(0.9), Transparency = seq(1, 0.55, 1), LockedToPart = true, ZOffset = -0.3 })
		local from: Vector3? = nil
		during(S.touch, function(t)
			local s = t * S.touch
			local finger = f.finger()
			local size, p = 0.55 * smooth(0.6, S.drop, s), finger - up(0.35)
			local long = 1.1
			if s > S.drop then
				from = from or p
				local k = (s - S.drop) / (S.touch - S.drop)
				p = V((from :: Vector3).X, (from :: Vector3).Y + ((foot.Y + 0.2) - (from :: Vector3).Y) * k * k, (from :: Vector3).Z)
				long = 1.1 + 0.8 * k
				f.drop = p
			end
			Kit.put(bead, C(p - up(size * 0.6)), V(size, size * long, size))
			gleam.CFrame = C(p)
		end, function()
			bead:Destroy()
			for _, e in gleam:GetChildren() do (e :: any).Enabled = false end
		end)
		-- it touches the floor: rings, and then the black runs to all sides
		later(S.touch - 0.03, function()
			local p = f.drop or foot + look * 2.5
			local spot = V(p.X, foot.Y, p.Z)
			sound("VenomDrop", 1.4, 1)
			Venom.splash(spot, 3, { dry = true, life = 0.45, drops = 9 })
			for i = 0, 1 do task.delay(i * 0.2, Kit.ring, spot + up(0.3), 0.5, 14 + i * 44, 0.8 + 0.3 * i, PALE, VIOLET) end
			local size = if f.watched then 150 else R * 3
			Kit.floor(spot, ID.Mirror, 1, size, if f.watched then 1 else 0.8, S.rest - S.touch, WHITE, { bright = 1.1, high = 0.1, style = Enum.EasingStyle.Quad })
			Kit.shake(at, 0.9, 1)
		end)
		later(S.root - 0.1, function() sound("VenomGrow", 1.2, 1) end)
		-- the field: they come up all at once in a wave that starts where the enemies stand
		local flowers = {}
		local many = math.ceil((if f.watched then 120 else 55) * (if FX.quality < 0.6 then 0.45 else 1))
		for i = 1, many do
			local far = R * 1.1 * math.sqrt((i + 45) / 55) * -- in the middle lies the great flower
				 (if FX.quality < 0.6 then 1.45 else 1)
			local out = around(i * 2.39996 + rng:NextNumber(-0.2, 0.2), far)
			local p = at + out
			if ((p - foot) * FLAT).Magnitude < 2.6 then continue end
			local open = (p - foot) * FLAT -- the way to him stays low, so that nothing hides him
			local low = if open:Dot(look) > 0 and open:Dot(look) < 12 and math.abs(open:Dot(f.side)) < 5 then 0.5 else 1
			table.insert(flowers, { at = p, size = rng:NextNumber(2, 4.4) * low, turn = rng:NextNumber(0, TAU), lean = rng:NextNumber(-0.16, 0.16), born = S.open - 0.05 + far / 75, part = nil })
		end
		later(S.open - 0.06, function()
			local skip = Kit.people()
			sound("VenomBloom", 1.4, 1)
			Kit.shake(at, 2.6, 0.6)
			Kit.ring(at + up(0.6), 4, R * 3.4, 0.7, PALE, VIOLET)
			local time = S.rest - S.open + 0.2
			local clock = os.clock()
			during(time, function()
				local s = S.open - 0.06 + os.clock() - clock
				local sinks = 1 - smooth(S.rest - 0.55, S.rest, s)
				for _, l in flowers do
					if s < l.born or l.done and sinks == 1 then continue end
					if not l.part then
						l.at = V(l.at.X, Kit.ground(l.at + up(2), skip).Y, l.at.Z)
						l.part = Kit.mesh("NightBloom", HIDDEN, 0.01, time + 0.3, DUSK)
					end
					local k = math.min((s - l.born) / 0.55, 1)
					local rise, spread = 1 - (1 - math.min(k * 1.7, 1)) ^ 3, smooth(0.35, 1, k) + 0.22 * math.sin(math.clamp((k - 0.35) / 0.65, 0, 1) * math.pi)
					if k >= 1 then l.done = true end
					local w = l.size * (0.2 + 0.8 * spread) * sinks + 0.01
					Kit.put(l.part, C(l.at - up(0.1)) * A(l.lean, l.turn, l.lean), V(w, l.size * rise * sinks + 0.01, w))
				end
			end, function() for _, l in flowers do if l.part then l.part:Destroy() end end end)
			petals(C(at + up(2)), V(R * 1.6, 2, R * 1.6), 90, 16, 1.6)
			local air = Kit.spot(C(at + up(5)), V(R * 2.6, 10, R * 2.6), S.rest - S.open + 1)
			local e = Kit.emitter(air, { Texture = ID.Petal, Color = colors(WHITE), LightEmission = 0.1, LightInfluence = 0, Brightness = 1.7, Rate = 46 * FX.quality, Lifetime = range(0.9, 1.5), Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = V(3, 0.6, 1), Rotation = range(0, 360), RotSpeed = range(-160, 160), Size = seq(0.5, 0.6, 0.4), Transparency = seq(1, 0, 0, 1), Squash = seq(0.5, -0.5, 0.5) })
			local g = Kit.emitter(air, { Texture = ID.Glow, Color = colors(TOXIC, rgb(190, 130, 255)), LightEmission = 1, LightInfluence = 0, Rate = 26 * FX.quality, Lifetime = range(1.2, 2.2), Speed = range(0.5, 2), SpreadAngle = Vector2.new(180, 180), Size = seq(0, 0.17, 0), Brightness = 2 })
			-- when he is alone they fall behind him, never between him and the eye
			later(S.wither - S.open - 0.2, function() air.CFrame, air.Size = C(foot - look * 15 + up(7)), V(40, 14, 16) end)
			later(S.rest - S.open - 0.6, function() e.Enabled, g.Enabled = false, false end)
		end)
		later(S.wither, function() sound("VenomWither", 1.3, 1) end)
		-- the great flower: its petals crawl out flat under the enemies, close over them, and tear apart
		later(S.root - 0.2, function()
			local leaves = {}
			for ring = 1, if FX.quality < 0.6 then 1 else 2 do
				for n = 1, 8 do
					local a = (n + ring / 2) / 8 * TAU
					local out = around(a, 1)
					table.insert(leaves, { out = out, at = at + out * (4.6 - 1.4 * ring), long = R * (if ring == 1 then 1.16 else 0.92), late = 0.05 * (n % 3) + 0.12 * (ring - 1), part = Kit.mesh("NightPetal", HIDDEN, 0.01, S.rest - S.root, { Color = if ring == 1 then rgb(92, 78, 104) else rgb(150, 132, 166) }),
						rib = Kit.rope(5, at, { texture = ID.Venom, width = function(k) return 1.5 * (1 - 0.8 * k) end, life = S.rest - S.root, repeats = 0.5, speed = 1.4, lit = 0.6, bright = 2.4, color = colors(rgb(206, 150, 255)) }) })
				end
			end
			local SHUT, BURST = S.wither - 0.12, S.wither + 0.16
			local clock = os.clock()
			during(BURST + 0.55 - S.root + 0.2, function()
				local s = S.root - 0.2 + os.clock() - clock
				local tear = math.clamp((s - BURST) / 0.5, 0, 1)
				for _, l in leaves do
					local grow = smooth(0, 1, (s - (S.root - 0.2) - l.late) / 1.1)
					local shut = math.clamp((s - (S.open + 0.55) - l.late * 0.6) / (SHUT - S.open - 0.7), 0, 1) ^ 2.4
					local shiver = 0.02 * math.sin(s * 40 + l.late * 90) * smooth(SHUT, BURST, s) * (1 - tear)
					local tilt = 1.86 - 0.12 * math.sin(math.clamp(s - S.open, 0, 0.55) / 0.55 * math.pi) - 1.3 * shut + shiver + 1.1 * (1 - (1 - tear) ^ 2)
					local long = l.long * grow + 0.01
					local cf = CFrame.lookAlong(l.at + l.out * 9 * tear + up(0.3 + 5 * tear), -l.out) * A(tilt, 0, 0)
					Kit.put(l.part, cf, V(long * 1.35, long, long))
					l.part.Transparency = math.min(tear * 1.5, 1)
					local rib = {} -- light runs along the middle of it
					for j = 0, 5 do
						local k = j / 5 * 0.96
						local bend = 0.55 * k + 0.4 * k ^ 4
						rib[j + 1] = cf * V(0, math.cos(bend * 0.8) * long * k, -math.sin(bend) * long * k) + l.out * 0.3
					end
					l.rib.set(rib, grow * (1 - tear))
				end
			end, function() for _, l in leaves do l.part:Destroy() l.rib.holder:Destroy() end end)
			task.delay(S.open + 0.55 - S.root + 0.2, function() sound("VenomGrow", 1.1, 1.3) Kit.shake(at, 1.4, 0.8) end)
			task.delay(BURST - S.root + 0.2, function()
				sound("VenomBurst", 1.3, 0.7)
				Kit.shake(at, 4, 0.7)
				Kit.glow(at + up(8), 5, 26, 0.35, colors(rgb(180, 110, 255)), { Brightness = 1.6 })
				Venom.gush(at, R * 0.75, 20, 1.1)
				petals(C(at + up(8)), V(12, 12, 12), 170, 62, 1.1, { Size = seq(1.2, 1.5, 0.6), Drag = 2.6 })
			end)
		end)
	end

	-- Those who were caught: black stems lift them, buds break out of them, the flowers open, and there is nothing left but petals.
	local PLACES = { -- where on a body: limb, place, which way the flower looks (turn round x and z)
		{ "chest", V(0.15, 0.25, -0.5), -1.35, 0.15 }, { "chest", V(-0.35, 0.8, 0.1), 0.15, 0.7 }, { "chest", V(0.5, 0.7, 0.2), 0.3, -0.75 }, { "head", V(0.1, 0.5, 0), -0.1, -0.2 }, { "waist", V(0.4, 0, -0.4), -1.2, -0.7 }, { "chest", V(-0.1, 0, 0.5), 1.3, 0.2 },
		{ "right", V(0, 0, 0), 0.4, -1.3 }, { "left", V(0, 0, 0), -0.3, 1.3 },
	}
	local function cue(c: any, _: string, list: { Model })
		local f = shows[c.character]
		if not f then return end
		for _, target in list do table.insert(f.prey, Kit.rootOf(target)) end
		table.sort(f.prey, function(a, b) return (a.Position - f.foot).Magnitude < (b.Position - f.foot).Magnitude end)
		for i, target in list do
			local root = Kit.rootOf(target)
			if not root then continue end
			if target == Players.LocalPlayer.Character then watch(f) end
			local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
			local function fade(clear: number)
				for _, item in target:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = clear end end
			end
			local gone = false
			later(S.root - 0.15, function()
				local limbs = Kit.limbs(target)
				local floor = Kit.ground(root.Position)
				Venom.splash(floor, 6, { dry = true, drops = 12 })
				Kit.debris(floor, 4, 0.7, 26, 0.9, rgb(30, 24, 38))
				local time = S.wither + 0.7 - S.root
				local over = Venom.infest(target, time, { bright = 1.2 })
				-- his colours go out: a black shape with a thin violet edge
				local shade = Instance.new("Highlight")
				shade.Name, shade.DepthMode, shade.FillColor, shade.OutlineColor, shade.FillTransparency, shade.OutlineTransparency = "NightShade", Enum.HighlightDepthMode.Occluded, rgb(20, 10, 32), rgb(170, 110, 236), 1, 1
				shade.Adornee, shade.Parent = target, workspace
				Later:AddItem(shade, time + 0.5)
				Kit.tween(shade, 0.8, { FillTransparency = 0.12, OutlineTransparency = 0.1 })
				local stems, JOINTS = {}, 11
				for n = 1, if FX.quality < 0.6 then 3 else 6 do
					stems[n] = { a = n / 6 * TAU + i, high = rng:NextNumber(3.4, 6.4), turn = rng:NextNumber(5, 8.5) * (n % 2 * 2 - 1), rope = Venom.stream(JOINTS, floor, function(k) return 0.95 - 0.65 * k end, time + 0.2, { speed = 0.4 }) }
				end
				if c.own then Kit.light(root, rgb(178, 110, 255), 14, 2.4, time) end
				local buds = {}
				for n, place in PLACES do
					if FX.quality < 0.6 and n % 2 == 0 then continue end
					buds[n] = { place = place, limb = limbs[place[1]], size = rng:NextNumber(1.5, 2.3), late = n * 0.09, turn = rng:NextNumber(0, TAU), part = Kit.mesh("NightBloom", HIDDEN, 0.01, time + 0.2, DUSK) }
				end
				local clock = os.clock()
				during(time, function()
					local s = S.root - 0.15 + os.clock() - clock
					if gone or not root.Parent then return end
					local body = root.Position
					for _, stem in stems do
						local k = smooth(S.root - 0.15, S.open - 0.5, s)
						local points = {}
						for j = 0, JOINTS do
							local x = j / JOINTS * k
							points[j + 1] = V(body.X, floor.Y, body.Z) + around(stem.a + stem.turn * x, 3 * (1 - x) ^ 3 + 0.9 - 0.2 * x) + up(stem.high * x + (body.Y - floor.Y - 3) * x)
						end
						stem.rope.set(points, smooth(0, 0.12, k) * (1 + 0.15 * math.sin(s * 9 + stem.a)))
					end
					for _, bud in buds do
						local grow = smooth(S.root + 0.35 + bud.late, S.open - 0.15, s)
						local open = smooth(S.open - 0.05, S.open + 0.3, s) + 0.25 * math.sin(math.clamp((s - S.open + 0.05) / 0.45, 0, 1) * math.pi)
						if grow < 0.02 then continue end
						local size, w = bud.size * grow, bud.size * grow * (0.24 + 0.76 * open)
						local limb = bud.limb :: BasePart
						Kit.put(bud.part, limb.CFrame * C(bud.place[2]) * A(bud.place[3], 0, bud.place[4]) * A(0, bud.turn, 0) * C(0, -size * 0.42, 0), V(w, size, w))
					end
				end, function()
					over()
					for _, bud in buds do bud.part:Destroy() end
					for _, stem in stems do stem.rope.holder:Destroy() end
					shade:Destroy()
				end)
				later(S.open - 0.04, function() petals(root.CFrame, V(2, 4, 2), 26, 20, 1.8) end)
				later(S.wither, function()
					for _ = 1, 16 do
						local humanoid = target:FindFirstChildOfClass("Humanoid")
						if humanoid and humanoid.Health <= 0 then
							local n = 0
							for _, part in target:GetChildren() do
								if not part:IsA("BasePart") or part.Transparency >= 1 or n > 14 then continue end
								n += 1
								petals(part.CFrame, part.Size, 8, 13, 1.15, { Acceleration = V(5, 9, 2), Size = seq(0.9, 1.15, 0.5) })
								Kit.burst(Kit.spot(part.CFrame, part.Size, 1.6), math.ceil(3 * FX.quality), { Texture = ID.Dust, Color = colors(rgb(70, 40, 104), INK), LightEmission = 0, LightInfluence = 0, Lifetime = range(0.6, 1.2), Speed = range(1, 4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(1.4, 2.6), Transparency = seq(0.35, 1) })
							end
							Kit.debris(root.Position, 8, 1, 22, 0.8, WHITE, { name = "NightPetal", gravity = 12, spread = 1 })
							fade(1)
							gone = true
							over()
							for _, bud in buds do bud.part:Destroy() end
							for _, stem in stems do stem.rope.fade(0.4) end
							shade:Destroy()
							return
						end
						task.wait(0.04)
					end
				end)
			end)
		end
	end
	return cast, cue
end

return Bloom
