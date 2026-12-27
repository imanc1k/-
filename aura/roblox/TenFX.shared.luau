-- The ultimate of the thief on the screen: his wings open, everything round them turns into deep blue night, he and those he has caught hang high over the floor. One after the other ten great blades
-- light up round them, each in the colour of its element and with a sign of it, and strike through the middle, faster and faster. Then his own long cut, and all ten colours break out of it at once.
-- Whom it catches is decided by HeroVoid after the same times (Moves.TEN). The night is built only for the hero and those he has caught; everybody else sees the blades and the cut.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Heroes, Dawn, Scene, Later, Sky = module("HeroKit"), module("CombatMoves"), module("HeroData"), module("DawnFX"), module("UltScene"), module("Later"), module("SkyFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local HIDDEN = C(0, -500, 0)
local S = Moves.TEN
local LIGHT = { Ambient = rgb(66, 76, 120), OutdoorAmbient = rgb(70, 82, 130), Brightness = 0.8, ClockTime = 0 }
local SIGNS = { dragon = "Flame", ice = "Flake", atom = "Star", wind = "Leaf", water = "Spray", poison = "Petal", earth = "DawnChip", bolt = "Plus", light = "DawnChip", demon = "FiendAsh" } -- what flies off each blade
local FILMS = { Flame = true, Spray = true }
local COUNT = Heroes.ELEMENTS
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end
-- When the i-th blade lights up and when it strikes: ever faster.
local function born(i: number): number return S.call + (S.full - S.call) * ((i - 1) / (COUNT - 1)) ^ 0.8 end
local function struck(i: number): number return S.first + (S.last - S.first) * ((i - 1) / (COUNT - 1)) ^ 0.72 end

-- The night round them ---------------------------------------------------------------------------------------------------------------------------
local FAR, WALLS, TOP, LOW = 150, 12, 130, 8
local function night(ground: Vector3, look: Vector3): any
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "TenField", workspace
	Later:AddItem(folder, S.rest)
	local face = CFrame.lookAlong(ground, look)
	local fading: { any } = {}
	local wide = 2 * FAR * math.tan(math.pi / WALLS) + 0.1
	for i = 1, WALLS do
		local wall = Sky.plate(V(wide, TOP + LOW, 0.4), face * A(0, (i - 0.5) / WALLS * TAU, 0) * C(0, (TOP - LOW) / 2, -FAR), rgb(7, 12, 40), folder)
		table.insert(fading, { wall, "Transparency", 0 })
		local image = Sky.image(Sky.screen(wall, Enum.NormalId.Back, 320, 320), ID.StormFar, 1, WHITE, 0, 1)
		image.AnchorPoint, image.Position, image.Size = Vector2.zero, UDim2.fromScale(-(3 - i % 4), 0), UDim2.fromScale(4, 1)
		image.ImageColor3 = rgb(52, 92, 210)
		table.insert(fading, { image, "ImageTransparency", 0.25 })
	end
	table.insert(fading, { Sky.plate(V(2 * FAR + 60, 0.4, 2 * FAR + 60), C(ground + up(TOP)), rgb(6, 10, 34), folder), "Transparency", 0 })
	local bed = Sky.plate(V(2 * FAR + 20, 0.1, 2 * FAR + 20), C(ground + up(0.05)), rgb(10, 18, 52), folder, Enum.Material.SmoothPlastic)
	bed.Reflectance = 0.08
	table.insert(fading, { bed, "Transparency", 0 })
	for _, f in fading do f[1][f[2]] = 1 end
	local stars = Kit.spot(C(ground + up(22)), V(110, 44, 110), S.rest) -- sparks of all colours hang in the dark
	stars.Parent = folder
	local lights = {}
	for i = 0, 3 do
		lights[i + 1] = Kit.emitter(stars, { Texture = ID.DawnChip, Color = colors(WHITE, Heroes.list[Heroes.order[i * 2 + 1]].main, Heroes.list[Heroes.order[i * 2 + 2]].main), LightEmission = 0.7, LightInfluence = 0, Brightness = 2, Rate = 22 * FX.quality, Lifetime = range(1.4, 2.4),
			Speed = range(0.5, 2), Acceleration = up(1.2), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-90, 90), Size = seq(0, 0.7, 0.5, 0) })
	end
	return { folder = folder, show = function(on: boolean, time: number)
		for _, f in fading do Kit.tween(f[1], time, { [f[2]] = if on then f[3] else 1 }) end
		if not on then for _, e in lights do e.Enabled = false end end
	end }
end

-- The film ---------------------------------------------------------------------------------------------------------------------------------------------
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local look, side, ground, stand = f.look :: Vector3, f.side :: Vector3, f.ground :: Vector3, f.stand :: Vector3
	local wide = Scene.fit(1.15)
	local begin = os.clock() - f.born
	local function later(s: number, what: () -> ()) task.delay(math.max(s - begin, 0), what) end
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "TenTone", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	Kit.tween(tone, 0.5, { Saturation = 0.1, Contrast = 0.14, TintColor = rgb(226, 234, 255) })
	local world = night(ground, look)
	world.show(true, 0.5)
	Sky.day(true, 0, LIGHT)
	later(S.cut, function() Kit.tween(tone, 0.06, { Saturation = -0.7, Contrast = 0.34 }) end)
	later(S.cut + 0.3, function() Kit.tween(tone, 0.4, { Saturation = 0.2, Contrast = 0.14 }) end)
	later(S.rest, function() world.folder:Destroy() end)
	later(S.rest - 0.55, function()
		Kit.tween(tone, 0.65, { TintColor = WHITE, Saturation = 0, Contrast = 0 })
		world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
		world.show(false, 0.5)
		Sky.day(false, 0.5)
	end)
	local middle = ground + up(S.high)
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > S.rest + 0.1 then return nil, nil, nil end
		local hero = f.hero() :: Vector3
		if s < S.call + 0.1 then -- his wings open
			local k = smooth(0, S.call + 0.1, s)
			return CFrame.lookAt(hero + look * (8.5 + 1.5 * k) * wide + side * (3.4 - 2 * k) + up(0.4 - 1.6 * k), hero + up(1.1)), 60, 9
		elseif s < S.full then -- over his shoulder: the blades light up round them
			local k = smooth(S.call + 0.1, S.full, s)
			return CFrame.lookAt(stand + up(S.high + 6 + 3 * k) - look * (11 + 4 * k) * wide + side * (9 - 3 * k), middle + up(1.5)), 66, 20
		elseif s < S.last + 0.1 then -- round the ring while they strike
			local k = (s - S.full) / (S.last + 0.1 - S.full)
			local way = A(0, 0.5 + 0.9 * k, 0) * -look
			return CFrame.lookAt(middle + way * (27 - 3 * k) * wide + up(3 - 6 * k), middle + up(0.5)), 64, 26
		elseif s < S.cut + 0.34 then -- he raises his blade and is through them
			local k = smooth(S.last + 0.1, S.cut + 0.34, s)
			return CFrame.lookAt(middle - look * 3 + side * (17 - 2 * k) * wide + up(2.4), middle - look * (6 - 8 * k)), 62, 17
		end
		local k = smooth(S.cut + 0.34, S.rest - 0.2, s) -- behind him everything breaks out in ten colours, he does not look back
		return CFrame.lookAt(hero + look * (10 + 1.5 * k) * wide - side * (3.6 - k) + up(0.6), hero + up(1.6 - 0.8 * k)), 62, 10
	end)
end

-- What everybody sees -------------------------------------------------------------------------------------------------------------------------------------------
local Ten = {}
function Ten.bind(Void: any): ((any) -> (), (any, string, { any }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function sign(kind: string, at: Vector3, count: number, speed: number, size: number)
		local hero, name = Heroes.list[kind], SIGNS[kind]
		local props = { Texture = ID[name], Color = colors(hero.pale, hero.main, hero.deep), LightEmission = 0.55, LightInfluence = 0, Brightness = 2, Lifetime = range(0.45, 0.95), Speed = range(speed * 0.3, speed), Drag = 2.4,
			SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-220, 220), Size = seq(size * 0.5, size, 0), Transparency = seq(0, 0.15, 1) }
		Kit.burst(Kit.spot(C(at), 1.4, 1.4), math.max(math.ceil(count * FX.quality), 2), if FILMS[name] then Kit.with(props, Kit.BOOK) else props)
	end
	local function cast(c: any)
		local look, at, stand = c.data.look :: Vector3, c.data.at :: Vector3, c.data.stand :: Vector3
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = at, stand = stand, born = os.clock(), watched = false } :: any
		shows[c.character] = f
		f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else stand + up(S.high) end
		if c.own then watch(f) end
		local function later(s: number, what: () -> ()) task.delay(s, what) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		Void.wings(c.character, 1, S.rest - 0.4)
		Void.crack(Kit.ground(c.from.Position), 12, 1.6)
		Void.seal(Kit.ground(c.from.Position), 18, 1.4)
		Void.comets(c.from.Position, 10, 0.9, 34, 0.9)
		sound("DawnWing", 1.4, 0.7)
		sound("ShadeRise", 1, 1.3)
		local middle = at + up(S.high)
		local LONG = 13
		local eye, irises = Kit.picture(ID.PrismEye, 2, S.cut + 1.3) -- the eye opens over them, the blades come out of it; under them turns its wheel
		during(S.cut + 1.2, function(t)
			local s = t * (S.cut + 1.2)
			local wide = 46 * smooth(S.gather, S.call + 0.3, s) * (1 + 0.35 * smooth(S.cut, S.cut + 0.25, s)) * (1 - smooth(S.cut + 0.35, S.cut + 1.1, s))
			eye.CFrame, eye.Size = C(middle + up(15)) * A(math.pi / 2, 0, 0) * A(0, 0, s * 1.6), V(wide, wide, 0.05)
			for _, image in irises do image.ImageTransparency = 0.05 end
		end, function() eye:Destroy() end)
		later(S.gather, function() Kit.floor(Kit.ground(at), ID.PrismWheel, 6, 44, 0.7, S.cut + 0.9 - S.gather, WHITE, { bright = 1.8, high = 0.2, spin = 0.1 }) end)
		for i = 1, COUNT do
			local kind = Heroes.order[i]
			local paint, pale = Heroes.list[kind].main, Heroes.list[kind].pale
			local start, hit = born(i), struck(i)
			local angle = (i * 3 % COUNT) / COUNT * TAU -- never next to the one before
			local out = CFrame.lookAlong(Vector3.zero, look) * around(angle, 1)
			local place = middle + out * S.ring + up(3.2 * math.sin(i * 2.1) + 1.5)
			local through = (middle - place).Unit
			later(start, function()
				local blade = Kit.mesh("PrismSword", HIDDEN, 0.1, S.cut + 1 - start, Void.lit(paint:Lerp(Color3.new(0, 0, 0), 0.72)))
				local core = Kit.mesh("PrismSwordLit", HIDDEN, 0.1, S.cut + 1 - start, Void.lit(paint:Lerp(pale, 0.25)))
				local rim = Void.beam(2.6, paint, S.cut + 1 - start, { bright = 1.2, clear = 0.45 })
				Void.ray(middle + up(15), place, 2.2, paint, 0.36, { grow = 0.1 })
				Void.frames(place, 6, 1.6, 10, 0.7, { paint, pale })
				sign(kind, place, 5, 9, 1.5)
				sound("DawnGlint", 0.5, 0.7 + i * 0.07)
				during(S.cut + 0.9 - start, function(t)
					local s = start + t * (S.cut + 0.9 - start)
					local grow = smooth(start, start + 0.18, s)
					local fly = math.clamp((s - hit + 0.09) / 0.12, 0, 1)
					local gone = 1 - smooth(S.cut + 0.05, S.cut + 0.5, s)
					local aim = smooth(hit - 0.4, hit - 0.12, s)
					local way = (up(1) * (1 - aim) + out * 0.35 * (1 - aim) + through * aim).Unit
					local grip = place - way * LONG * 0.4 - through * 3.4 * smooth(hit - 0.34, hit - 0.1, s) * (1 - fly) + through * (S.ring + LONG * 0.55) * fly
					if s > hit + 0.1 then grip += through * 1.2 * (1 - math.exp(-(s - hit) * 5)) end
					local cf = Kit.upright(grip, way, out:Cross(up(1))) * A(0, if aim < 1 then s * 1.6 + i else hit * 1.6 + i, 0)
					local thick = LONG * 1.25 * gone
					Kit.put(blade, cf, V(thick + 0.01, LONG * grow + 0.01, thick + 0.01))
					Kit.put(core, cf, V(thick + 0.01, LONG * grow + 0.01, thick + 0.01))
					rim.set(grip + way * LONG * 1.15 * grow, grip, gone * (1 + 0.15 * math.sin(s * 13 + i)))
				end, function()
					blade:Destroy()
					core:Destroy()
				end)
			end)
			later(hit, function() -- it goes through the middle and leaves its colour there
				Dawn.ray(place, middle - (place - middle) * 0.75, 3, paint, 0.42, { grow = 0.07 })
				Void.arc(CFrame.fromMatrix(middle, through:Cross(up(1)).Unit, through), 4, 11, 0.3, paint, if i % 2 == 0 then 70 else -70)
				Void.comets(middle, 4, 1, 40, 0.6, { way = through, spread = 34, paints = { paint, pale } })
				sign(kind, middle, 9, 24, 2.2)
				Kit.shake(middle, 0.9 + i * 0.12, 0.16)
				sound("DawnHit", 0.8, 0.75 + i * 0.05)
				Kit.light(middle, paint, 24, 1.6, 0.25)
			end)
		end
		later(S.last + 0.05, function()
			Void.sword(c.character, 2.2, S.cut + 0.8 - S.last)
			Void.draw(c.character, S.cut + 1.2 - S.last)
			sound("DawnRecall", 1, 0.8)
		end)
		later(S.cut - 0.02, function()
			local a, b = middle - look * 22, middle + look * 24
			sound("ShadeCut", 1.8, 0.9)
			local cut = Dawn.beam(3, Void.HUES[6], 1, { bright = 3 })
			for i = 1, 3 do Void.arc(CFrame.fromMatrix(middle - look * (6 - i * 3), up(1), look) * A(0, (i - 2) * 0.35, 0), 8, 20 + i * 4, 0.55, Void.HUES[i * 3], if i == 2 then -90 else 90) end
			during(0.9, function(t) cut.set(a, a:Lerp(b, math.min(t * 0.9 / 0.07, 1)), (1 + 1.4 * math.exp(-t * 16)) * (1 - smooth(0.4, 1, t))) end)
		end)
		later(S.cut + 0.3, function() -- all ten colours at once: long blades of light, comets, signs
			sound("DawnShatter", 1.6, 0.7)
			sound("ShadeFall", 1.4, 1.1)
			Kit.shake(middle, 3.4, 0.6)
			for i = 1, COUNT do
				local kind = Heroes.order[i]
				local way = (around(i / COUNT * TAU + 0.3, 1, 0.9 * math.sin(i * 2.7))).Unit
				Void.ray(middle + way * 2, middle + way * rng:NextNumber(24, 34), 4, Heroes.list[kind].main, 0.7, { grow = 0.12 })
				sign(kind, middle + way * 5, 6, 30, 2.4)
			end
			Void.comets(middle, 22, 1.6, 82, 1.3)
			Void.frames(middle, 30, 3, 60, 1.4)
			Void.ring(Kit.ground(at), 15, 16, 4, 1.6)
			local ground = Kit.ground(at)
			for i = 1, math.ceil(14 * FX.quality) do -- feathers sink slowly to the floor
				local from = middle + around(rng:NextNumber(0, TAU), rng:NextNumber(2, 10), rng:NextNumber(-3, 5))
				local part = Kit.mesh(if i % 2 == 0 then "PrismShardA" else "PrismShardB", HIDDEN, 0.1, 1.8, Void.lit(Void.hue(i / 14)))
				local drift, turn = rng:NextNumber(0.8, 1.6), rng:NextNumber(0, TAU)
				during(1.6, function(t)
					local now = t * 1.6
					local p = from + V(math.sin(now * 3 + turn) * drift, -4.4 * now, math.cos(now * 2.4 + turn) * drift)
					if p.Y < ground.Y + 0.3 then p = V(p.X, ground.Y + 0.3, p.Z) end
					Kit.put(part, C(p) * A(1.2 + 0.4 * math.sin(now * 3 + turn), turn, 0.5 * math.cos(now * 3 + turn)), V(3, 2, 2) * smooth(0, 0.15, t) * (1 - smooth(0.7, 1, t)) + Vector3.one * 0.005)
				end, function() part:Destroy() end)
			end
		end)
	end
	local function cue(c: any, _: string, list: { any })
		local f = shows[c.character]
		if not f then return end
		for i, target in list do
			local root = Kit.rootOf(target)
			if not root then continue end
			if target == Players.LocalPlayer.Character then watch(f) end
			local rope = { Dawn.beam(0.5, Void.HUES[6], S.cut - S.gather, { clear = 0.15 }), Dawn.beam(0.5, Void.HUES[8], S.cut - S.gather, { clear = 0.15 }) } -- two rings of light hold him
			during(S.cut - S.gather - 0.05, function(t)
				if not root.Parent then return end
				for n, r in rope do
					local a = t * 22 * (if n == 1 then 1 else -1) + i
					local tilt = around(a, 2.3, (if n == 1 then 0.8 else -0.6) * math.sin(a))
					r.set(root.Position + tilt, root.Position + around(a + 1.5, 2.3, (if n == 1 then 0.8 else -0.6) * math.sin(a + 1.5)), smooth(0, 0.1, t))
				end
			end)
		end
	end
	return cast, cue
end

return Ten
