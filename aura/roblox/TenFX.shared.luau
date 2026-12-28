-- The ultimate of the thief on the screen: he rises into deep blue night and throws his sword into the sky. There it breaks into its splinters, they whirl ever closer and become a black hole, a black shadow in a ring of glowing gas. It tears up the ground with grass and trees, swallows the powers of all ten elements and
-- those he has caught. Then he pulls it into his hand, everything gets dark and quiet, he closes his fist and has his sword again, and all of it breaks out behind him, with wings of light as big as a house.
-- Whom it catches is decided by HeroVoid after the same times (Moves.TEN). The night is built only for the hero and those he has caught; everybody else sees the hole and the burst.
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
local CORE = 14 -- how big the shadow is; the pictures round it are many times as wide
local GAS = { rgb(255, 244, 224), rgb(255, 178, 84), rgb(255, 104, 40), rgb(255, 60, 44), rgb(96, 136, 255) }
local FLIGHT = 0.8 -- so long a power circles until the hole has it
-- When the hole swallows the i-th power: ever faster.
local function taken(i: number): number return S.call + 0.55 + (S.full - S.call - 0.55) * (i / COUNT) ^ 0.8 end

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
	later(S.squeeze + 0.15, function() Kit.tween(tone, 0.25, { Saturation = -0.75, Contrast = 0.3 }) end) -- quiet
	later(S.cut, function() Kit.tween(tone, 0.06, { Saturation = 0.2, Contrast = 0.14 }) end)
	later(S.rest, function() world.folder:Destroy() end)
	later(S.rest - 0.55, function()
		Kit.tween(tone, 0.65, { TintColor = WHITE, Saturation = 0, Contrast = 0 })
		world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
		world.show(false, 0.5)
		Sky.day(false, 0.5)
	end)
	for i = 1, COUNT do -- the whole night flashes in the colour of the power that has come
		later(taken(i), function()
			local paint = Heroes.list[Heroes.order[i]].main
			tone.TintColor, tone.Brightness = WHITE:Lerp(paint, 0.4), 0.05
			Kit.tween(tone, 0.16, { TintColor = rgb(226, 234, 255), Brightness = 0 })
		end)
	end
	local top = stand + up(S.top)
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > S.rest + 0.1 then return nil, nil, nil end
		local hero = f.hero() :: Vector3
		if s < S.toss - 0.02 then -- up with him, from behind: his wings open, the arm goes back
			local k = smooth(0, S.toss, s)
			return CFrame.lookAt(hero - look * (12 - 1.5 * k) * wide + side * (6 - 3 * k) - up(1 + 3 * k), hero + up(1.5 + k) + look * 4), 62, 11
		elseif s < S.call - 0.05 then -- from before him: the sword flies over his head into the sky and breaks
			local k, far = smooth(S.toss - 0.02, S.tear + 0.1, s), smooth(S.tear + 0.05, S.call - 0.05, s)
			return CFrame.lookAt(hero:Lerp(top, k) + look * (17 + 11 * k + 19 * far) * wide + side * (12 - 3 * k) - up(5 + 2 * k - 10 * far), hero:Lerp(top + up(9 - 6 * far), k) + up(3 * (1 - k)) + side * k), 60, 18 + 27 * k
		elseif s < S.squeeze then -- he hangs before the hole, whoever is caught flies past him into it
			local k = smooth(S.call - 0.05, S.full, s)
			local low = smooth(S.call + 0.5, S.full, s) -- first the ground under the hole is in the picture too
			return CFrame.lookAt(top + look * (47 - 6 * k) * wide + side * (9 - 9 * k) + up(3 - 12 * low), top + up(3 + 4.5 * low) + side * (1 - k)), 58 + 4 * k, 45
		elseif s < S.cut + 0.04 then -- it is in his hand
			local k = smooth(S.squeeze, S.cut, s)
			return CFrame.lookAt(top + look * (14 - 6 * k) * wide + side * (2 - 1.5 * k) - up(1.5 - k), top + up(2)), 58, 9
		end
		local k = smooth(S.cut, S.rest - 0.6, s) ^ 0.4 -- behind him everything breaks out
		local at = hero + look * (10 + 16 * k) * wide + side * (4 - 3 * k) - up(3.2)
		local lowest = ground.Y + 3 + 5 * smooth(S.rest - 1.1, S.rest - 0.5, s) -- he comes down again: the camera stays over the floor and over the heads
		return CFrame.lookAt(V(at.X, math.max(at.Y, lowest), at.Z), hero + up(4.5 - 3 * smooth(S.rest - 1.1, S.rest - 0.5, s))), 62, 20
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
		local function later(s: number, what: any, ...: any) task.delay(s, what, ...) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		local top, ground = stand + up(S.top), Kit.ground(at)
		local side = f.side :: Vector3
		Void.wings(c.character, 1, S.rest - 0.4)
		Void.sword(c.character, 1.35, S.toss)
		Void.draw(c.character, S.toss + 0.1)
		later(S.toss, Void.sword, c.character, 0, S.cut - S.toss + 0.02)
		later(S.cut + 0.03, function() -- what was the hole is his sword again, longer than before
			Void.sword(c.character, 1.5, S.rest - S.cut - 0.3)
			Void.draw(c.character, S.rest - S.cut - 0.4)
		end)
		Void.shut(c.character, S.rest - 0.3)
		Void.crack(Kit.ground(c.from.Position), 12, 1.6)
		Void.seal(Kit.ground(c.from.Position), 18, 1.4)
		Void.comets(c.from.Position, 10, 0.9, 34, 0.9)
		sound("DawnWing", 1.4, 0.7)
		sound("ShadeRise", 1, 1.3)
		later(S.gather, function() Kit.floor(ground, ID.PrismWheel, 6, 44, 0.7, S.squeeze + 0.2 - S.gather, WHITE, { bright = 1.6, high = 0.2, spin = 0.1 }) end)

		-- The hole
		local limbs = Kit.limbs(c.character)
		local hole = stand - look * 17 + up(S.top + 12)
		local lean = CFrame.lookAlong(Vector3.zero, look) * A(-0.2, 0, 0) -- the plane of its disk; X and Z lie in it
		local function mid(s: number): Vector3 return hole:Lerp(Kit.palm(limbs.right) + up(1.6), smooth(S.squeeze, S.squeeze + 0.3, s) ^ 1.5) end
		-- First it is his sword: it flies up, turns over and grows, then its splinters let go of each other and run round one point until nothing is left but black.
		later(S.toss, function()
			local life = S.call - S.toss + 0.06
			local function pair_(name: string, x: number): any return { Kit.mesh(name, HIDDEN, 0.1, life + 0.1), Kit.mesh(name .. "Lit", HIDDEN, 0.1, life + 0.1, Void.lit(Void.tint(c.character, x))), x } end
			local hilt, pieces = pair_("PrismHilt", 0.05), {}
			for i = 1, 8 do pieces[i] = pair_("PrismSplinter" .. (i - 1) % 4 + 1, 0.05 + ((i - 1) % 4 + 1) * 0.13) end -- each of them twice: the second set shows itself only in the whirl
			local tail = Void.beam(3, Void.tint(c.character, 0.3), S.tear - S.toss + 0.1, { bright = 2.2, clear = 0.15 })
			local from = Kit.palm(limbs.right)
			local middle = hole - up(9)
			local function way(k: number): Vector3 return from:Lerp(middle, k) + up(7 * math.sin(k * math.pi)) end
			sound("Whoosh", 1.4, 0.6)
			sound("VoidCut", 1.2, 0.7)
			local broken = false
			during(life, function(t)
				local s = S.toss + t * life
				local fly = 1 - (1 - math.clamp((s - S.toss) / (S.tear - S.toss), 0, 1)) ^ 2.2
				local whirl = math.clamp((s - S.tear) / (S.call - S.tear), 0, 1)
				local long = 9 + 19 * fly
				local at_ = way(fly)
				local camera = workspace.CurrentCamera
				local flat_ = CFrame.lookAt(at_, at_ + look) -- the plane in which it turns stands before the camera
				local blade = flat_ * A(0, 0, -(1 - fly) * 4.5 * math.pi)
				local thick = V(long, long, long * 1.3)
				if whirl <= 0 then
					for n = 1, 2 do Kit.put(hilt[n], blade, thick) end
					for i = 1, 4 do for n = 1, 2 do Kit.put(pieces[i][n], blade * C(0, long * 0.03 * i * smooth(0.6, 1, fly), 0), thick) end end
					tail.set(way(math.max(fly - 0.35, 0)), at_ + up(long * 0.4 * fly), 1 - smooth(0.8, 1, fly))
					return
				end
				if not broken then
					broken = true
					for n = 1, 2 do Kit.hide(hilt[n]) end
					sound("VoidShatter", 1.6, 0.6)
					sound("VoidRecall", 1.4, 0.6)
					Void.flare(hole, 26, 0.24, nil, Void.paints(c.character, 9))
					Void.frames(hole, 14, 2.6, 44, 0.7, Void.paints(c.character, 6))
					Kit.light(hole, WHITE, 50, 3, 0.25)
					Kit.shake(top, 1.6, 0.25)
				end
				local eye = CFrame.lookAt(hole, if camera then camera.CFrame.Position else hole + look)
				local out = 19 * (0.35 + 0.65 * smooth(0, 0.3, whirl)) * (1 - whirl ^ 2.2)
				local small = 28 * (1 - 0.75 * whirl ^ 1.6)
				for i, p in pieces do
					local k = (i - 1) % 4 + 1
					local a = i / 8 * TAU + whirl ^ 1.6 * 13
					local mid_ = ({ 0.256, 0.479, 0.679, 0.936 })[k]
					local cf = eye * A(0, 0, a) * C(out, 0, 0) * A(0, 0, -0.35 * (1 - whirl)) * C(0, -mid_ * small, 0) -- points along its way
					for n = 1, 2 do Kit.put(p[n], cf, V(small, small, small * 1.3)) end
					p[2].Color = Void.tint(c.character, p[3]):Lerp(GAS[2], whirl)
				end
			end, function()
				for _, p in { hilt, table.unpack(pieces) } do
					p[1]:Destroy()
					p[2]:Destroy()
				end
			end)
			for i = 1, math.ceil(12 * FX.quality) do -- everything runs together into the point
				later(S.tear + 0.05 + (S.call - S.tear) * 0.7 * i / 12 - S.toss, function()
					local out = (around(i * 2.4, 1, rng:NextNumber(-0.8, 0.8))).Unit
					Void.ray(hole + out * 34, hole + out * 3, 1.4, Void.hue(i / 12), 0.22, { grow = 0.14 })
				end)
			end
		end)
		later(S.call - 0.08, function() -- and out of the point it opens
			for i = 1, 2 do
				local part, images = Kit.picture(ID.Ring, 2.4, 0.6)
				during(0.5, function(t)
					local wide_ = (if i == 1 then 120 else 80) * (1 - (1 - t) ^ 3) + 2
					local camera = workspace.CurrentCamera
					part.CFrame, part.Size = CFrame.lookAt(hole, if camera then camera.CFrame.Position else hole + look) * (if i == 1 then CFrame.identity else A(math.pi / 2 - 0.13, 0, 0)), V(wide_, wide_, 0.05)
					for _, image in images do image.ImageColor3, image.ImageTransparency = GAS[i + 1], smooth(0.2, 1, t) end
				end, function() part:Destroy() end)
			end
		end)
		later(S.call - 0.1, function()
			local begin = S.call - 0.1
			local life = S.cut - begin
			local shadow, shadows = Kit.picture(ID.PrismHole, 1.25, life + 0.1) -- always turned to who looks: the light bends round it from everywhere
			local disk, gas = Kit.picture(ID.PrismDisk, 1.6, life + 0.1)
			local cloud, clouds = Kit.picture(ID.PrismCloud, 1.3, life + 0.1)
			local far, bows = Kit.picture(ID.PrismSwirl, 1.7, life + 0.1) -- the stars behind it are drawn out into arcs
			local near, bends = Kit.picture(ID.PrismSwirl, 1.9, life + 0.1)
			local rim, colours = Kit.picture(ID.PrismWheel, 1.3, life + 0.1) -- the outer edge of the disk keeps the colours of his sword
			local jets = {}
			for i = 1, 4 do jets[i] = Dawn.beam(1, if i <= 2 then rgb(150, 190, 255) else WHITE, life, { bright = 2, clear = 0.1 }) end -- two rays of light shoot out along its axis
			local dust = Kit.spot(C(hole), 0.4, life)
			for i, color in GAS do
				Kit.emitter(dust, { Texture = ID.DawnChip, Color = ColorSequence.new(color), LightEmission = 1, LightInfluence = 0, Brightness = 3, Rate = 26 * FX.quality, Lifetime = range(0.6, 1.1), Speed = range(-46, -26), Shape = Enum.ParticleEmitterShape.Sphere,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, SpreadAngle = Vector2.new(34, 34), Rotation = range(0, 360), Size = seq(0.2, 0.9, 0.2), Transparency = seq(1, 0, 0.2) })
				if i == 1 then dust.Size = Vector3.one * 84 end
			end
			sound("ShadeRise", 1.8, 0.45)
			sound("Thunder", 0.8, 0.4)
			during(life, function(t)
				local s = begin + t * life
				local shut = smooth(S.squeeze, S.squeeze + 0.3, s)
				local open = smooth(begin, begin + 0.5, s)
				local k = (open + 0.16 * math.exp(-(s - begin) * 3) * math.sin((s - begin) * 15)) * (1 - 0.955 * shut)
				for i = 1, COUNT do k *= 1 + 0.05 * math.exp(-math.abs(s - taken(i)) * 14) end -- it gulps
				k = math.max(k * (1 - 0.8 * smooth(S.cut - 0.12, S.cut, s)), 0.002)
				local at_ = mid(s)
				local camera = workspace.CurrentCamera
				local face = CFrame.lookAt(at_, if camera then camera.CFrame.Position else at_ + look)
				local roll = face * A(0, 0, -0.1) -- not quite level
				local wide_ = CORE * 1024 / 150 * k
				shadow.CFrame, shadow.Size = roll, V(wide_, wide_, 0.05)
				disk.CFrame, disk.Size = roll * A(math.pi / 2 - 0.13, 0, 0) * A(0, 0, -s * 1.5), V(wide_ * 1.75, wide_ * 1.75, 0.05)
				cloud.CFrame, cloud.Size = roll * C(0, 0, 9 * k), V(230 * k, 150 * k, 0.05)
				far.CFrame, far.Size = roll * C(0, 0, 7 * k) * A(0, 0, s * 0.55), V(190 * k, 190 * k, 0.05)
				near.CFrame, near.Size = roll * C(0, 0, 4 * k) * A(0, 0, s * 1.5), V(118 * k, 118 * k, 0.05)
				rim.CFrame, rim.Size = roll * A(math.pi / 2 - 0.13, 0, 0) * C(0, 0, 0.3) * A(0, 0, -s * 0.9), V(wide_ * 1.5, wide_ * 1.5, 0.05)
				local gone = smooth(0, 0.7, shut)
				for _, image in bows do image.ImageTransparency = 0.4 + 0.6 * gone end
				for _, image in bends do image.ImageTransparency = 0.1 + 0.9 * gone end
				for _, image in colours do image.ImageTransparency = 0.55 + 0.45 * gone end
				local axis = (roll * A(-0.13, 0, 0)).UpVector
				local shot = smooth(begin + 0.25, begin + 0.6, s) * (1 - gone)
				for i, jet in jets do
					local way = axis * (if i % 2 == 0 then 1 else -1)
					local thin = if i > 2 then 0.35 else 1
					jet.set(at_ + way * CORE * 1.02 * k, at_ + way * (CORE + 62 * shot + 3 * math.sin(s * 31 + i)), math.max(shot, 0.001) * thin * (4.4 + 0.7 * math.sin(s * 43)))
				end
				for _, image in shadows do image.ImageTransparency = 0 end
				for _, image in gas do image.ImageTransparency = 0.3 end
				for _, image in clouds do image.ImageTransparency = 0.25 + 0.75 * smooth(0, 0.6, shut) end
				if shut > 0 then for _, e in dust:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end end
			end, function()
				shadow:Destroy()
				disk:Destroy()
				cloud:Destroy()
				far:Destroy()
				near:Destroy()
				rim:Destroy()
			end)
		end)
		local paints = {}
		for i = 1, COUNT do paints[i] = Heroes.list[Heroes.order[i]].main end
		-- A way into the hole: round and round in the plane of the disk, ever narrower. x: 0..1
		local function spiral(first: number, from: number, high: number, turns: number): (number) -> Vector3
			return function(x: number): Vector3
				local k = x ^ 1.7
				local far = from + (CORE * 0.7 - from) * k
				local a = first + turns * TAU * x ^ 1.4
				return hole + lean * V(math.cos(a) * far, high * (1 - k), math.sin(a) * far)
			end
		end
		for i = 1, COUNT do
			local kind = Heroes.order[i]
			local paint, pale = paints[i], Heroes.list[kind].pale
			local path = spiral(math.pi * (0.75 + 1.5 * (i * 0.37 % 1)), 46, 9 * math.sin(i * 2.1), 0.75)
			later(taken(i) - FLIGHT, function()
				for n = 0, 0 do -- one each: sword, hole and ground come first
					later(taken(i) - FLIGHT + n * 0.05, function() Void.quill(FLIGHT, 5, function(t) return path(t) + up(n * 2.2 * (1 - t)) end, nil, i + n, if n == 1 then pale else paint) end)
				end
				sign(kind, path(0), 3, 12, 2.6)
				sound("Whoosh", 0.5, 0.7 + i * 0.06)
			end)
			later(taken(i), function()
				sign(kind, hole + look * CORE, 5, 26, 3)
				Kit.light(hole + look * CORE, paint, 50, 2.6, 0.25)
				Kit.shake(top, 0.5 + 0.12 * i, 0.18)
				sound("DawnGlint", 0.7, 0.5 + i * 0.07)
			end)
		end
		-- The ground: it cracks, whole pieces of it with grass on top come loose, hang for a moment and are pulled in, stones and trees with them.
		later(S.call - 0.05, function()
			local time = S.squeeze - S.call + 0.4
			Void.crack(ground, 74, time, GAS[2])
			Void.crack(ground - look * 6, 46, time, GAS[3])
			Kit.shake(ground, 2.4, 0.6)
			sound("VoidDrop", 1.5, 0.5)
			sound("VoidFall", 1.3, 0.6)
		end)
		local SOIL = rgb(122, 84, 58)
		local clods = math.ceil(30 * FX.quality)
		for i = 1, clods do
			local kind = if i % 7 == 3 then "tree" elseif i % 3 == 0 then "stone" else "sod"
			local size = if kind == "sod" then 5 + 5 * (i * 0.29 % 1) elseif kind == "tree" then 7.5 else 1.8 + 2.4 * (i * 0.29 % 1)
			local foot = ground - look * (8 + 22 * (i * 0.37 % 1)) + side * 38 * math.sin(i * 2.4) -- never between him and the camera
			local begin = S.call - 0.05 + (S.full - S.call - 0.95) * (i * 0.61 % 1)
			later(begin, function()
				local life = 1 + 0.25 * (i * 0.43 % 1)
				local piece = if kind == "stone" then Kit.mesh("Boulder", HIDDEN, 0.1, life + 0.1, { Material = Enum.Material.Rock, TextureID = "", Color = rgb(112, 108, 124) })
					else Kit.mesh(if kind == "tree" then "LandTree" elseif i % 2 == 0 then "LandSodA" else "LandSodB", HIDDEN, 0.1, life + 0.1)
				local sense = if i % 5 == 0 then -1 else 1
				during(life, function(t)
					local free = smooth(0, 0.32, t) -- it breaks out and tilts
					local pull = smooth(0.26, 0.86, t) ^ 1.3
					local off = foot + up(6 * free + 7 * t) - hole
					local deep = off:Dot(look)
					local flat_ = (off - look * deep) * (1 - 0.72 * pull) -- it runs round the hole, ever closer
					local p = hole + CFrame.fromAxisAngle(look, sense * 3.4 * pull ^ 1.4):VectorToWorldSpace(flat_) + look * (deep + (3 - deep) * pull)
					local turn = A(0.35 * free * math.sin(i) + pull * 6, i + pull * 5, 0.35 * free * math.cos(i * 1.7))
					local k = 1 - 0.9 * smooth(0.7, 1, t)
					Kit.put(piece, C(p) * turn, V(size * k, size * k * (1 + 0.9 * smooth(0.7, 1, t)), size * k)) -- the pull draws it out
				end, function() piece:Destroy() end)
			end)
		end
		for i = 1, math.ceil(12 * FX.quality) do -- dust in long threads from the ground up into it
			later(S.call + 0.1 + (S.full - S.call - 0.3) * i / math.ceil(12 * FX.quality), function()
				local foot = ground + around(i * 2.4, 8 + 20 * (i * 0.37 % 1)) - look * 6
				Void.ray(foot, hole + (foot - hole).Unit * CORE, 2.6, SOIL:Lerp(GAS[2], 0.45), 0.55, { grow = 0.34, clear = 0.35 })
			end)
		end
		for i = 1, math.ceil(20 * FX.quality) do -- light itself is drawn in
			later(S.call + 0.2 + (S.full - S.call) * i / math.ceil(20 * FX.quality), function()
				local way = (look * rng:NextNumber(-0.2, 1) + around(rng:NextNumber(0, TAU), 1, rng:NextNumber(-0.8, 0.8))).Unit
				Void.ray(hole + way * rng:NextNumber(48, 80), hole + way * CORE, 1.3, GAS[i % #GAS + 1], 0.4, { grow = 0.22 })
			end)
		end
		later(S.squeeze, function()
			sound("DawnRecall", 1.6, 0.5)
			for i = 1, 9 do
				local way = around(i / 9 * TAU, 1, 0.8 * math.sin(i * 2.3)).Unit
				Void.ray(top + way * 26, top + look * 1.5 + up(1.5), 1.2, Void.HUES[i], 0.42, { grow = 0.3 })
			end
		end)

		-- The great wings: like his own, but of light alone and many times as big
		later(S.cut, function()
			local life = S.rest - 0.25 - S.cut
			local list = {}
			for n = 1, 14 do
				local i = (n - 1) % 7 + 1
				local even = i % 2 == 0
				local color = Void.hue(0.62 * (i - 1) / 6)
				local part, core = Kit.mesh(if even then "PrismShardA" else "PrismShardB", HIDDEN, 0.1, life + 0.1, Void.lit(color)), Kit.mesh(if even then "PrismCoreA" else "PrismCoreB", HIDDEN, 0.1, life + 0.1, Void.lit(color:Lerp(WHITE, 0.6)))
				part.Transparency = 0.35
				list[n] = { part, core, i, if n <= 7 then -1 else 1 }
			end
			Void.beat(c.character)
			sound("DawnWing", 1.8, 0.45)
			sound("Thunder", 0.8, 0.6)
			Kit.shake(top, 2, 0.4)
			Void.comets(top, 14, 1.6, 90, 0.9)
			during(life, function(t)
				local s = S.cut + t * life
				local open = (smooth(S.cut, S.cut + 0.2, s) + 0.25 * math.exp(-(s - S.cut) * 5) * math.sin((s - S.cut) * 15))
				local size = (0.3 + 0.7 * open) * (1 - smooth(S.rest - 0.65, S.rest - 0.25, s)) * 3.6
				local base = CFrame.lookAlong(f.hero() - look * 1.6 + up(0.4), look)
				for _, d in list do
					local wing = Void.wing(CFrame.identity, 0, d[4], 1.05 * open, 0.1 * math.sin(s * 3))
					local cf, long = Void.feather(wing, d[4], d[3], open, math.sin(s * 2.6 - d[3] * 0.4) * 0.8)
					if d[4] < 0 then cf *= A(0, math.pi, 0) end
					cf = base * (cf.Rotation + cf.Position * size)
					local scale = V(1.75, 1, 1.6) * long * size + Vector3.one * 0.005
					Kit.put(d[1], cf, scale)
					Kit.put(d[2], cf, scale)
				end
			end, function()
				for _, d in list do
					d[1]:Destroy()
					d[2]:Destroy()
				end
			end)
		end)

		-- He closes his fist
		later(S.cut, function()
			local foot = Kit.ground(stand)
			sound("DawnDrop", 1.8, 0.45)
			sound("ShadeFall", 1.6, 0.8)
			sound("DawnShatter", 1.6, 0.6)
			Kit.shake(top, 5, 0.8)
			for i = 1, 2 do -- the gas flies out: a flat disk through him and a ring that faces the camera
				local part, images = Kit.picture(if i == 1 then ID.PrismDisk else ID.Ring, 2.6, 1.3)
				during(1.2, function(t)
					local wide = (if i == 1 then 230 else 170) * (1 - (1 - t) ^ 3) + 2
					part.CFrame, part.Size = CFrame.lookAlong(top - look * 4, look) * (if i == 1 then A(math.pi / 2 - 0.12, 0, 0.1) else CFrame.identity) * A(0, 0, -2 * t), V(wide, wide, 0.05)
					for _, image in images do
						image.ImageTransparency = smooth(0.35, 1, t)
						if i == 2 then image.ImageColor3 = GAS[2] end
					end
				end, function() part:Destroy() end)
			end
			for i = 1, COUNT * 2 do -- all ten powers break out of it
				local kind = Heroes.order[(i - 1) % COUNT + 1]
				local way = (around(i / COUNT / 2 * TAU, 1, 0.55 * math.sin(i * 2.7)) - look * 1.1).Unit
				Void.ray(top - look * 3 + way * 4, top - look * 3 + way * rng:NextNumber(50, 84), 4, Heroes.list[kind].main, 0.8, { grow = 0.14 })
				if i <= COUNT then sign(kind, top + way * 7, 6, 50, 3.4) end
			end
			Void.comets(top, 26, 2, 110, 1.3)
			Void.frames(top, 30, 3.4, 70, 1.4)
			Kit.light(top, Void.HUES[7], 60, 4, 0.6)
			Void.crack(foot, 70, 2, Void.HUES[7])
			Void.seal(foot, 84, 1.6)
			Kit.debris(foot, 10, 1.6, 34, 1.4, rgb(40, 44, 70))
			later(0.12, function()
				local stones = {}
				for i = 1, 28 do -- two crowns of stones, none of them before the camera
					local near = i <= 12
					local out = around(i * (if near then TAU / 12 else TAU / 16), 1)
					if out:Dot(look) < 0.55 then table.insert(stones, { Kit.ground(foot + out * rng:NextNumber(if near then 15 else 24, if near then 18 else 29)), (up(1) + out * rng:NextNumber(0.4, 0.8)).Unit, rng:NextNumber(4, 6) * (if near then 1 else 1.6), Void.hue(i / 14), rng:NextNumber(0, 0.05) }) end
				end
				Void.crystals(stones, 1.8)
			end)

			-- Behind him a pillar of light stands from the floor to the clouds, and his wheel in it
			local open = S.rest - 0.35 - S.cut
			local far = stand - look * 24
			local bands = {}
			for i = -4, 4 do table.insert(bands, { Dawn.beam(1, if i == 0 then WHITE else Void.hue(0.5 + i / 9), open + 0.1, { bright = 2.2, z = -1 - math.abs(i) * 0.4 }), i, rng:NextNumber(0.8, 1.15) }) end
			local wheel, images = Kit.picture(ID.PrismWheel, 1.8, open + 0.1)
			during(open, function(t)
				local now = t * open
				local k = (smooth(0, 0.22, now) + 0.35 * math.exp(-now * 5) * math.sin(now * 14)) * (1 - smooth(open - 0.45, open, now))
				for _, d in bands do
					local i, n = d[2], math.abs(d[2])
					local foot = far + side * i * 2.2 * k
					local tall = (112 - 17 * n) * d[3]
					d[1].set(foot + side * i * 1.2 * k, foot + up(tall) - side * i * 1.6 * k, (5.5 - 0.5 * n) * k * (1 + 0.12 * math.sin(now * 17 + i * 2)))
				end
				local wide = 66 * k
				wheel.CFrame, wheel.Size = CFrame.lookAlong(far + up(S.hover + 5) - look * 2, look) * A(0, 0, now * 0.5), V(wide, wide, 0.05)
				for _, image in images do image.ImageTransparency = 0.25 end
			end, function() wheel:Destroy() end)
		end)
		later(S.cut + 0.5, function() -- colours rain from the sky
			for i = 1, math.ceil(18 * FX.quality) do
				local from = stand - look * 4 + around(rng:NextNumber(0, TAU), rng:NextNumber(4, 24), rng:NextNumber(16, 34))
				local part = Kit.mesh(if i % 2 == 0 then "PrismShardA" else "PrismShardB", HIDDEN, 0.1, 1.8, Void.lit(Void.hue(i / 18)))
				local drift, turn = rng:NextNumber(0.8, 1.6), rng:NextNumber(0, TAU)
				during(1.7, function(t)
					local now = t * 1.7
					local p = from + V(math.sin(now * 3 + turn) * drift, -8 * now, math.cos(now * 2.4 + turn) * drift)
					Kit.put(part, C(p) * A(1.2 + 0.4 * math.sin(now * 3 + turn), turn, 0.5 * math.cos(now * 3 + turn)), V(3.6, 2.4, 2.4) * smooth(0, 0.15, t) * (1 - smooth(0.7, 1, t)) + Vector3.one * 0.005)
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
			local rope = { Dawn.beam(0.5, Void.HUES[6], S.full - S.gather, { clear = 0.15 }), Dawn.beam(0.5, Void.HUES[8], S.full - S.gather, { clear = 0.15 }) } -- two rings of light hold him
			during(S.full - S.gather - 0.05, function(t)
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
