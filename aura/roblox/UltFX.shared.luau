-- The three ultimates. Client-side visuals only; the damage follows the same times from Moves.powers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any
local tween, during, emitter, sphere, shockRing, streak = Power.tween, Power.during, Power.emitter, Power.sphere, Power.shockRing, Power.streak

local FLOW, FLAKE, GLOW = "rbxassetid://__FLOW__", "rbxassetid://__ICEFLAKE__", "rbxassetid://__GLOWWHITE__"
type Style = { name: string, boom: string, ground: string, pale: Color3, main: Color3, deep: Color3, tint: Color3, rock: Color3, cloud: Color3, shine: number }
local STYLES: { [string]: Style } = {
	dragon = {
		name = "ВЕЛИКИЙ ДРАКОН", boom = "rbxassetid://__BOOMFIRE__", ground = "rbxassetid://__GROUNDFIRE__",
		pale = Color3.fromRGB(255, 215, 120), main = Color3.fromRGB(255, 120, 25), deep = Color3.fromRGB(200, 35, 5), tint = Color3.fromRGB(255, 214, 190), rock = Color3.fromRGB(52, 38, 36), cloud = Color3.new(1, 1, 1), shine = 1.3,
	},
	ice = {
		name = "ЛЕДНИКОВЫЙ ПЕРИОД", boom = "rbxassetid://__BOOMICE__", ground = "rbxassetid://__GROUNDICE__",
		pale = Color3.fromRGB(205, 242, 255), main = Color3.fromRGB(95, 190, 255), deep = Color3.fromRGB(35, 110, 235), tint = Color3.fromRGB(190, 222, 255), rock = Color3.fromRGB(95, 165, 215), cloud = Color3.fromRGB(165, 205, 245), shine = 0.9,
	},
	atom = {
		name = "ЯДЕРНЫЙ УДАР", boom = "rbxassetid://__BOOMATOM__", ground = "rbxassetid://__GROUNDATOM__",
		pale = Color3.fromRGB(245, 215, 255), main = Color3.fromRGB(215, 85, 255), deep = Color3.fromRGB(105, 30, 235), tint = Color3.fromRGB(226, 200, 255), rock = Color3.fromRGB(44, 34, 62), cloud = Color3.fromRGB(240, 225, 255), shine = 1.15,
	},
}
local rng = Random.new()
local Ult = {}

task.spawn(function() -- the big pictures must be there before the first ultimate
	local list: { Instance } = {}
	local ids = { "rbxassetid://__CUBECOSMOS__", "rbxassetid://__CUBEGLASS__", "rbxassetid://__GALAXY__", "rbxassetid://__BURST__" }
	for _, s in STYLES do
		table.insert(ids, s.boom)
		table.insert(ids, s.ground)
	end
	for _, id in ids do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

local function up(y: number): Vector3 return Vector3.new(0, y, 0) end
local function around(angle: number, radius: number, y: number): Vector3 return Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius) end

-- Building blocks ---------------------------------------------------------------------------
local function flat(at: Vector3, texture: string, from: number, to: number, grow: number, life: number, bright: number): (Part, Decal) -- a picture lying on the floor
	local plate = FX.anchor(CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(from, 0.05, from), life + 0.1)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = texture
	decal.Color3 = Color3.new(bright, bright, bright)
	decal.Parent = plate
	tween(plate, grow, { Size = Vector3.new(to, 0.05, to) })
	task.delay(life - 0.7, function() tween(decal, 0.7, { Transparency = 1 }) end)
	return plate, decal
end

local function pillar(at: Vector3, s: Style, height: number, width: number, life: number) -- rushing column of light
	local holder = FX.anchor(CFrame.new(at), Vector3.one * 0.2, life + 0.1)
	local bottom, top = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = up(height)
	bottom.Parent, top.Parent = holder, holder
	for _, layer in { { 1, s.deep, 0.35, 2 }, { 0.62, s.main, 0.15, 3 }, { 0.26, s.pale, 0, 4 } } do
		local wide = width * (layer[1] :: number)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = bottom, top
		b.Texture = FLOW
		b.TextureMode = Enum.TextureMode.Static
		b.TextureLength = 28
		b.TextureSpeed = layer[4]
		b.FaceCamera = true
		b.LightEmission = 0.5
		b.LightInfluence = 0
		b.Brightness = 1.5
		b.Color = ColorSequence.new(layer[2] :: Color3)
		b.Transparency = NumberSequence.new(layer[3] :: number, 1)
		b.Width0, b.Width1 = 0, 0
		b.Parent = holder
		tween(b, 0.14, { Width0 = wide * 1.25, Width1 = wide * 0.8 })
		task.delay(math.max(life - 0.35, 0.15), function() tween(b, 0.35, { Width0 = 0, Width1 = 0 }) end)
	end
end

local function booms(at: Vector3, s: Style, count: number, size: number, speed: number, flatness: number, life: number) -- rolling clouds thrown outwards
	for i = 1, count do
		local angle = (i + rng:NextNumber(-0.3, 0.3)) / count * 2 * math.pi
		local p = FX.anchor(CFrame.lookAlong(at + around(angle, size * 0.15, 0), around(angle, 1, flatness)), Vector3.one * 0.2, life * 1.4)
		FX.burst(p, 1, {
			Texture = s.boom, Color = ColorSequence.new(s.cloud), LightEmission = 0, Brightness = s.shine, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(speed * 0.8, speed * 1.15), Drag = 2.6,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Lifetime = NumberRange.new(life * 0.8, life * 1.2),
			Rotation = NumberRange.new(-40, 40), RotSpeed = NumberRange.new(-14, 14), Size = NumberSequence.new(size * 0.8, size * 1.25),
		})
	end
end

local function crater(at: Vector3, s: Style, radius: number, count: number, life: number) -- slabs of floor torn up in a circle, leaning outwards
	for i = 1, count do
		local angle = (i + rng:NextNumber(-0.25, 0.25)) / count * 2 * math.pi
		local k = radius / 13 * rng:NextNumber(0.75, 1.3)
		local size = Vector3.new(2.6 * k, 3.6 * k, 1.4 * k)
		local foot = CFrame.lookAlong(at + around(angle, radius * rng:NextNumber(0.92, 1.08), 0), around(angle, 1, 0)) * CFrame.Angles(math.rad(-rng:NextNumber(28, 52)), 0, math.rad(rng:NextNumber(-14, 14)))
		local slab = FX.anchor(foot * CFrame.new(0, -size.Y, 0), size, life + 0.1)
		slab.Transparency = 0
		slab.Material = Enum.Material.Slate
		slab.Color = s.rock:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.1))
		tween(slab, 0.16, { CFrame = foot * CFrame.new(0, size.Y * 0.12, 0) }, Enum.EasingStyle.Back)
		task.delay(life - 0.6, function() tween(slab, 0.6, { CFrame = foot * CFrame.new(0, -size.Y * 1.2, 0) }) end)
	end
end

local function embers(at: Vector3, s: Style, count: number, speed: number, size: number) -- fountain of glowing drops
	FX.burst(FX.anchor(CFrame.new(at), Vector3.new(6, 0.5, 6), 2.6), count, {
		Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), Lifetime = NumberRange.new(0.9, 2.1), Speed = NumberRange.new(speed * 0.4, speed), SpreadAngle = Vector2.new(65, 65),
		Drag = 1.4, Acceleration = up(-34), Size = NumberSequence.new(size, 0), Brightness = 3,
	})
end

local function mist(at: Vector3, s: Style, radius: number, rate: number, life: number): ParticleEmitter -- sparks rising from the whole area
	local e = emitter(FX.anchor(CFrame.new(at + up(0.4)), Vector3.new(radius * 1.7, 0.4, radius * 1.7), life + 2), {
		Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), LightEmission = 0.8, Brightness = 2.5, Rate = rate, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(9, 24),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12), Size = NumberSequence.new(0.8, 0), Transparency = NumberSequence.new(0, 0.6),
	})
	task.delay(life, function() e.Enabled = false end)
	return e
end

local function lamp(at: Vector3, color: Color3, bright: number, time: number)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 58, bright
	light.Parent = FX.anchor(CFrame.new(at), Vector3.one * 0.2, time + 0.1)
	tween(light, time, { Brightness = 0 })
end

-- Screen: the world gets darker around the magic, the caster sees the name of the move. ------------------------
local function near(at: Vector3, distance: number): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < distance
end

local function dusk(at: Vector3, s: Style, time: number)
	if not near(at, 170) then return end
	local shade = Instance.new("ColorCorrectionEffect")
	shade.Name = "UltDusk"
	shade.Brightness, shade.Contrast, shade.Saturation, shade.TintColor = 0, 0, 0, Color3.new(1, 1, 1)
	shade.Parent = Lighting
	tween(shade, 0.3, { Brightness = -0.09, Contrast = 0.16, Saturation = 0.12, TintColor = s.tint })
	task.delay(time, function() tween(shade, 0.9, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }) end)
	Debris:AddItem(shade, time + 1)
end

function Ult.title(kind: string)
	local s = STYLES[kind]
	local home = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not s or not home then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltTitle"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Parent = home
	local bars = {}
	for i = 0, 1 do -- film bars slide in from the edges
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0, i)
		bar.Position = UDim2.fromScale(0, i)
		bar.Size = UDim2.fromScale(1, 0)
		bar.Parent = gui
		tween(bar, 0.2, { Size = UDim2.fromScale(1, 0.075) })
		table.insert(bars, bar)
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.2, 0.27)
	label.Size = UDim2.fromScale(0.8, 0.13)
	label.Rotation = -4
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = s.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = gui
	local paint = Instance.new("UIGradient")
	paint.Color = ColorSequence.new(Color3.new(1, 1, 1), s.main)
	paint.Rotation = 90
	paint.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = s.deep:Lerp(Color3.new(0, 0, 0), 0.45)
	stroke.Thickness = 4
	stroke.Parent = label
	tween(label, 0.28, { Position = UDim2.fromScale(0.5, 0.27) }, Enum.EasingStyle.Back)
	task.delay(1.05, function()
		tween(label, 0.3, { Position = UDim2.fromScale(0.85, 0.27), TextTransparency = 1 })
		tween(stroke, 0.3, { Transparency = 1 })
		for _, bar in bars do tween(bar, 0.3, { Size = UDim2.fromScale(1, 0) }) end
	end)
	Debris:AddItem(gui, 1.45)
end

-- Fire: a dragon climbs out of the burning circle, coils above it and dives back in. -------------------------------
local function greatDragon(ground: Vector3)
	local data, s = Moves.powers.dragon.ult, STYLES.dragon
	local time, R = data.time, data.radius
	dusk(ground, s, time + 0.8)
	Circle.ult(ground, "dragon", R * 2.2, time + 0.3)
	mist(ground, s, R, 40, time)
	pillar(ground, s, 60, 11, 0.7)
	crater(ground, s, 8, 12, time + 0.2)
	booms(ground + up(2), s, 7, 11, 34, 0.25, 0.9)
	lamp(ground + up(8), s.main, 7, time)
	local phase = rng:NextNumber(0, 2 * math.pi)
	local RISE, TURN = 0.16, 0.8
	local function wave(t: number): number return 15 + 3 * math.sin(t * 13) end
	Dragon.fly(function(t)
		local angle = phase + t * 11
		if t < RISE then
			local k = math.max(t / RISE, 0)
			return ground + around(angle, 12 * k ^ 1.5, -7 + (wave(RISE) + 7) * (1 - (1 - k) ^ 2))
		elseif t < TURN then
			return ground + around(angle, 12 + 3 * math.sin((t - RISE) / (TURN - RISE) * math.pi), wave(t))
		end
		local k = (t - TURN) / (1 - TURN)
		local height = if k < 0.5 then wave(TURN) + (42 - wave(TURN)) * math.sin(k * math.pi) else 42 * (1 - ((k - 0.5) * 2) ^ 1.8)
		return ground + around(angle, 12 * (1 - k), height)
	end, time, function(t) return 3.2 + 2 * math.min(t * 3, 1) end, 14, 0.9)
	for i = 1, data.ticks - 2 do -- geysers inside the circle, in step with the damage
		task.delay(i * time / data.ticks, function()
			local at = ground + around(i * 2.4 + phase, R * (0.35 + 0.5 * ((i * 0.37) % 1)), 0)
			pillar(at, s, 26, 4.5, 0.5)
			booms(at + up(1.5), s, 3, 8, 15, 1.2, 0.8)
		end)
	end
	task.delay(time, function() -- the dragon hits the ground
		flat(ground + up(0.2), s.ground, 10, R * 2.7, 0.2, 4.2, 1.35)
		pillar(ground, s, 110, 24, 0.75)
		crater(ground, s, R * 0.72, 20, 3.4)
		booms(ground + up(3), s, 12, 14, 36, 0.14, 1.25)
		booms(ground + up(6), s, 5, 21, 26, 1.1, 1.5)
		for i = 0, 3 do task.delay(i * 0.07, booms, ground + up(9 + i * 8), s, 2, 20 - i * 2, 7, 0.8, 1.5) end
		for i = 0, 2 do task.delay(i * 0.09, shockRing, ground + up(0.6 + i * 6), 6, R * 3.4 - i * 16, 0.75, s.pale, s.deep) end
		embers(ground + up(2), s, 70, 78, 1.5)
		mist(ground, s, R, 26, 2.6)
		local base = Rain.land(ground, 2.6, s.ground, { s.pale, s.main, s.deep }, 12)
		FX.sound(base, "Thunder", 1, 0.6)
		FX.sound(base, "HitSound", 1, 0.5)
		lamp(ground + up(10), s.main, 12, 1.1)
	end)
end

-- Ice: the field freezes, crystals grow around it, then a lance as tall as a tower falls from the sky. ----------------------
local function iceAge(ground: Vector3)
	local data, s = Moves.powers.ice.ult, STYLES.ice
	local time, R = data.time, data.radius
	dusk(ground, s, time + 0.9)
	Circle.ult(ground, "ice", R * 2.1, time + 0.2)
	flat(ground + up(0.1), s.ground, 8, R * 2.35, 0.4, time + 3.6, 1.15)
	booms(ground + up(1.5), s, 9, 9, 34, 0.08, 0.9)
	lamp(ground + up(8), s.main, 6, time)
	local start = FX.anchor(CFrame.new(ground), Vector3.one * 0.2, 4)
	FX.sound(start, "Thunder", 0.9, 1.5)
	FX.sound(start, "Whoosh", 1, 0.5)
	for i = 0, 1 do task.delay(i * 0.1, shockRing, ground + up(0.5 + i), 4, R * 2.4 - i * 9, 0.6, s.pale, s.deep) end

	local spikes: { { folder: Folder, at: Vector3 } } = {}
	local function grow(foot: Vector3, lean: Vector3, length: number, turn: number)
		local tip = (Vector3.yAxis + lean).Unit
		local folder, place = Rain.spear(foot - tip * length * 0.3, -tip, length, turn)
		place(foot + tip * length * 0.86, 0.13)
		table.insert(spikes, { folder = folder, at = foot + tip * length * 0.5 })
	end
	for ring = 1, 3 do -- crystals break out in waves, taller towards the edge
		local count = 4 + ring * 2
		task.delay(0.08 + ring * 0.1, function()
			for i = 1, count do
				local angle = (i + ring * 0.5 + rng:NextNumber(-0.2, 0.2)) / count * 2 * math.pi
				grow(ground + around(angle, ring * R * 0.28, 0), around(angle, 0.32, 0), 5.5 + ring * 2.6 + rng:NextNumber(0, 2), angle)
			end
			FX.sound(start, "HitSound", 0.5, 1.6 + ring * 0.2)
		end)
	end
	local flakes = {} -- blizzard: snow carried round the field
	for i = 1, 6 do
		local p = FX.anchor(CFrame.new(ground), Vector3.new(4, 9, 4), time + 2.4)
		table.insert(flakes, { part = p, angle = i / 6 * 2 * math.pi, snow = emitter(p, {
			Texture = FLAKE, LightEmission = 0.5, Brightness = 1.7, Rate = 15, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), Size = NumberSequence.new(1.5, 0.3), Transparency = NumberSequence.new(0, 1),
		}) })
	end
	during(time, function(t)
		for i, f in flakes do
			local a = f.angle + t * time * 5
			f.part.CFrame = CFrame.new(ground + around(a, R * (0.45 + 0.4 * (i % 2)), 5 + 4 * math.sin(a * 2)))
		end
	end, function()
		for _, f in flakes do f.snow.Enabled = false end
	end)

	local LENGTH, SKY, HANG, WAIT = 40, 80, 27, 0.35 -- the lance comes down from the sky, hangs over the field for a moment and falls
	task.delay(WAIT, function()
		local fall = time - WAIT
		pillar(ground, s, 95, 5, fall + 0.1)
		Rain.closing(ground + up(0.3), 3.4, fall, s.pale)
		Circle.open(CFrame.new(ground + up(HANG + 10)), "ice", 40, fall + 0.4) -- the lance comes through a second circle in the sky
		local folder, place = Rain.spear(ground + up(SKY), Vector3.yAxis, LENGTH, 0.4)
		during(fall, function(t)
			local height: number
			if t < 0.35 then
				height = HANG + (SKY - HANG) * (1 - t / 0.35) ^ 2
			else
				local k = math.max((t - 0.72) / 0.28, 0)
				height = HANG * (1 - k ^ 2) + (if k == 0 then 0.25 * math.sin(os.clock() * 45) else 0)
			end
			place(ground + up(height), 0)
		end, function()
			place(ground + up(-3), 0)
			task.delay(0.05, Rain.shatter, folder, ground + up(10), 3)
		end)
	end)
	task.delay(time, function() -- everything breaks at once
		for _, k in spikes do Rain.shatter(k.folder, k.at, 1.3) end
		pillar(ground, s, 110, 20, 0.7)
		crater(ground, s, R * 0.45, 14, 3)
		booms(ground + up(3), s, 11, 13, 36, 0.12, 1.2)
		booms(ground + up(7), s, 5, 18, 24, 1.1, 1.5)
		for i = 0, 2 do task.delay(i * 0.09, shockRing, ground + up(0.6 + i * 6), 6, R * 3 - i * 15, 0.75, s.pale, s.deep) end
		for i = 1, 12 do -- splinters fly in all directions
			local out = around((i + rng:NextNumber(-0.2, 0.2)) / 12 * 2 * math.pi, 1, 0.16 + 0.3 * (i % 2)).Unit
			local folder, place = Rain.spear(ground + up(4) + out * 5, -out, rng:NextNumber(5, 8), i)
			place(ground + up(4) + out * (R + 8), 0.42)
			task.delay(0.44, Rain.shatter, folder, ground + up(4) + out * (R + 6), 0.9)
		end
		local dust = FX.anchor(CFrame.new(ground + up(18)), Vector3.new(R * 1.7, 14, R * 1.7), 5)
		FX.burst(dust, 60, { -- diamond dust settles for a long time
			Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), LightEmission = 0.8, Lifetime = NumberRange.new(1.8, 3.6), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(30, 30), Size = NumberSequence.new(0.7, 0.1), Transparency = NumberSequence.new(0, 0.6), Brightness = 3,
		})
		FX.burst(dust, 26, {
			Texture = FLAKE, LightEmission = 0.5, Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(4, 9), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(35, 35),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = NumberSequence.new(1.7, 0.4), Transparency = NumberSequence.new(0, 1), Brightness = 1.8,
		})
		local base = Rain.land(ground, 2.4, s.ground, { s.pale, s.main, s.deep }, 12)
		FX.sound(base, "Thunder", 1, 1.1)
		FX.sound(base, "HitSound", 1, 0.9)
		lamp(ground + up(10), s.main, 11, 1)
	end)
end

-- Atom: a glass cube with a galaxy inside. A square opens above the raised hands and becomes a cube, it flies to the place, bursts into plates
-- that close to a huge cube, glows, presses itself together while it spins faster and faster, and goes off as a turning galaxy.
local COSMOS, GLASS, GALAXY, BURST = "rbxassetid://__CUBECOSMOS__", "rbxassetid://__CUBEGLASS__", "rbxassetid://__GALAXY__", "rbxassetid://__BURST__" -- src/cube_textures.py
local frameMesh = ReplicatedStorage:WaitForChild("CubeFrame")
local HAND, SMALL, BIG, TIGHT, HIGH = 8.2, 4.4, 17, 7.5, 13.5 -- height above the caster, size there, full size, pressed together, height above the target
local FLY, FULL, PRESS, TINY = 0.45, 1.05, 1.6, 2.3 -- seconds after the throw: it arrives, is a cube again, starts to shrink, is pressed together and only shines
local CORNER = CFrame.Angles(math.atan(1 / math.sqrt(2)), 0, 0) * CFrame.Angles(0, 0, math.pi / 4) -- stands on one corner
local FACES = { CFrame.identity, CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0), CFrame.Angles(math.pi / 2, 0, 0), CFrame.Angles(-math.pi / 2, 0, 0) }
type Cube = {
	frame: BasePart, faces: { { part: Part, images: { ImageLabel }, turn: CFrame, depth: number, clear: number } }, core: Part, halo: Part, glare: ParticleEmitter, star: ParticleEmitter, light: PointLight,
	at: Vector3, angle: number, thrown: boolean,
}
local cubes: { [Model]: Cube } = {}

local function ease(a: number, b: number, x: number): number -- 0 before a, 1 after b, soft at both ends
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function spring(a: number, b: number, x: number): number -- goes a little too far
	local t = math.clamp((x - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * t * t * t + 1.7 * t * t
end

local function newCube(at: Vector3, life: number): Cube
	local s = STYLES.atom
	local frame = frameMesh:Clone() :: BasePart
	frame.Anchored, frame.CanCollide, frame.CanQuery, frame.CanTouch, frame.CastShadow = true, false, false, false, false
	frame.Material, frame.Color = Enum.Material.Neon, s.pale
	frame.CFrame = CFrame.new(at)
	frame.Parent = workspace
	Debris:AddItem(frame, life)
	local core, halo = sphere(at, 0.1, s.pale, 0, life), sphere(at, 0.1, s.main, 0.55, life)
	local middle = Instance.new("Attachment")
	middle.Parent = core
	local function light(texture: string, bright: number, rate: number, life_: number, spin: number, front: number): ParticleEmitter -- always faces the camera
		return emitter(middle, {
			Texture = texture, Color = ColorSequence.new(s.pale, s.main), LightEmission = 1, Brightness = bright, Rate = rate, Lifetime = NumberRange.new(life_), Speed = NumberRange.new(0), LockedToPart = true, ZOffset = front,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-spin, spin), Size = NumberSequence.new(0),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		})
	end
	local cube: Cube = {
		frame = frame, faces = {}, core = core, halo = halo, light = Instance.new("PointLight"), at = at, angle = 0, thrown = false,
		glare = light(GLOW, 2, 16, 0.22, 0, -2), star = light(BURST, 1.7, 12, 0.4, 90, -5), -- behind the glass: the cube stands out against its own light
	}
	for _, layer in { { 0.93, COSMOS, 1.5, 0.28 }, { 1, GLASS, 1.7, 0 } } do -- the space inside lets the light through
		for i, turn in FACES do
			local part, images = Power.picture(layer[2], layer[3], life)
			table.insert(cube.faces, { part = part, images = images, turn = turn * CFrame.Angles(0, 0, i * math.pi / 2), depth = layer[1] :: number, clear = layer[4] :: number })
		end
	end
	cube.light.Color, cube.light.Range, cube.light.Brightness = s.main, 50, 0
	cube.light.Parent = core
	return cube
end

-- size: of the glass, heart: of the light in the middle, alpha: how much of the glass is there, shining: width of the rays around it
local function place(cube: Cube, cf: CFrame, size: Vector3, heart: number, alpha: number, shining: number)
	cube.at = cf.Position
	cube.frame.Size, cube.frame.CFrame, cube.frame.Transparency = size * 1.01, cf, 1 - alpha
	for _, f in cube.faces do
		local out = f.turn.LookVector
		local across = Vector3.new(math.abs(f.turn.RightVector:Dot(size)), math.abs(f.turn.UpVector:Dot(size)), 0.05)
		f.part.Size = Vector3.new(math.max(across.X * f.depth, 0.05), math.max(across.Y * f.depth, 0.05), 0.05)
		f.part.CFrame = cf * f.turn * CFrame.new(0, 0, -math.abs(out:Dot(size)) / 2 * f.depth)
		for _, image in f.images do image.ImageTransparency = 1 - alpha * (1 - f.clear) end
	end
	local at = CFrame.new(cube.at)
	cube.core.Size, cube.core.CFrame = Vector3.one * math.max(heart, 0.05), at
	cube.halo.Size, cube.halo.CFrame = Vector3.one * math.max(heart * 1.7, 0.05), at
	cube.glare.Size = NumberSequence.new(heart * 5.5 + shining * 0.3, heart * 7 + shining * 0.4)
	cube.star.Size = NumberSequence.new(shining * 0.8, shining)
	cube.light.Brightness = math.min(heart * 3, 14)
end
local function remove(cube: Cube)
	cube.frame:Destroy()
	for _, f in cube.faces do f.part:Destroy() end
	cube.halo:Destroy()
	cube.core.Transparency = 1
	cube.glare.Enabled, cube.star.Enabled = false, false
	cube.light.Enabled = false
end

local function suck(at: Vector3, s: Style, width: number, rate: number, life: number): (Part, ParticleEmitter) -- sparks drawn in from all around
	local p = FX.anchor(CFrame.new(at), Vector3.one * width, life + 0.6)
	return p, emitter(p, {
		Texture = GLOW, Color = ColorSequence.new(s.main, s.pale), LightEmission = 0.8, Brightness = 3, Rate = rate, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(width * 0.85, width * 1.05),
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = NumberSequence.new(width * 0.055, 0.4), Transparency = NumberSequence.new(0.7, 0),
	})
end

type Rays = { hub: Part, beams: { { beam: Beam, tip: Attachment, way: Vector3, long: number } } }
local function rays(s: Style, count: number, life: number): Rays -- blades of light in all directions, they turn with the hub
	local hub = FX.anchor(CFrame.new(0, -500, 0), Vector3.one * 0.2, life)
	local middle = Instance.new("Attachment")
	middle.Parent = hub
	local list = {}
	for i = 1, count do
		local z = 1 - 1.1 * (i - 0.5) / count -- upwards: blades that hit the floor look like panes
		local tip, b = Instance.new("Attachment"), Instance.new("Beam")
		tip.Parent = hub
		b.Attachment0, b.Attachment1 = middle, tip
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = FLOW, Enum.TextureMode.Stretch, 1, 0.8
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Brightness, b.Segments = true, 1, 0, 1.6, 1
		b.Color = ColorSequence.new(s.pale, s.main)
		b.Width0, b.Width1 = 0, 0
		b.Parent = hub
		local flatness = math.sqrt(1 - z * z)
		table.insert(list, { beam = b, tip = tip, way = Vector3.new(math.cos(i * 2.4) * flatness, z, math.sin(i * 2.4) * flatness), long = rng:NextNumber(0.6, 1.2) })
	end
	return { hub = hub, beams = list }
end
local function shine(r: Rays, cf: CFrame, length: number, width: number, alpha: number)
	r.hub.CFrame = cf
	for _, b in r.beams do
		b.tip.Position = b.way * length * b.long
		b.beam.Width0, b.beam.Width1 = width * 0.12, width * b.long
		b.beam.Transparency = NumberSequence.new(1 - alpha, 1)
	end
end

function Ult.charge(character: Model, root: BasePart, time: number)
	local s = STYLES.atom
	local cube = newCube(root.Position + up(HAND), time + Moves.powers.atom.ult.time + 0.8)
	cubes[character] = cube
	mist(root.Position - up(2.9), s, 9, 34, time)
	local _, pull = suck(root.Position + up(HAND), s, 20, 60, time)
	FX.sound(cube.core, "Whoosh", 1, 0.3)
	local facing = root.CFrame.Rotation
	during(time, function(t, dt)
		if cube.thrown then return end
		local open, deep, turn = spring(0.02, 0.3, t), spring(0.28, 0.52, t), ease(0.3, 0.6, t)
		cube.angle += dt * 14 * ease(0.35, 1, t)
		local size = SMALL * (0.8 + 0.2 * t)
		-- first a square seen from behind the caster, then it gets its depth and rises on one corner
		place(cube, (facing + root.Position + up(HAND)):Lerp(CFrame.new(root.Position + up(HAND)) * CFrame.Angles(0, cube.angle, 0) * facing * CORNER, turn),
			Vector3.new(math.max(open, 0.03), 0.25 + 0.75 * math.max(open, 0), math.max(deep, 0.02)) * size, 1.5 * ease(0.4, 1, t) * (1 + 0.08 * math.sin(os.clock() * 30)), 1, 16 * ease(0.35, 1, t))
	end, function()
		pull.Enabled = false
		task.delay(0.7, function() -- never thrown: the caster went down
			if cubes[character] ~= cube or cube.thrown then return end
			cubes[character] = nil
			remove(cube)
		end)
	end)
end

-- The glass plates: thrown out of the light like the rays of a star, then every one finds its place on a side of the big cube.
local function plates(where: () -> CFrame, time: number)
	local list = {}
	for i, turn in FACES do
		for k = 0, 3 do
			local spot = Vector3.new(if k % 2 == 0 then -0.25 else 0.25, if k < 2 then -0.25 else 0.25, -0.5)
			local part, images = Power.picture(GLASS, 1.7, time + 0.3)
			local way = turn * spot.Unit
			table.insert(list, {
				part = part, images = images, home = turn * CFrame.new(spot * BIG), far = rng:NextNumber(8, 12), wide = rng:NextNumber(1.6, 3), long = rng:NextNumber(5, 8),
				star = CFrame.lookAlong(Vector3.zero, way, if math.abs(way.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, i + k * 1.3, 0), way = way,
			})
		end
	end
	during(time, function(t)
		local cf = where()
		local out, close = 1 - (1 - math.min(t / 0.42, 1)) ^ 3, ease(0.42, 0.95, t)
		for _, p in list do
			local star = p.star + p.way * (1 + p.far * out)
			p.part.CFrame = cf * star:Lerp(p.home, close)
			p.part.Size = Vector3.new(p.wide * out, p.long * out, 0.05):Lerp(Vector3.new(BIG / 2, BIG / 2, 0.05), close) + Vector3.one * 0.02
			for _, image in p.images do image.ImageTransparency = ease(0.9, 1, t) end
		end
	end, function()
		for _, p in list do p.part:Destroy() end
	end)
end

local function flare(at: Vector3, color: Color3) -- one bright pulse for everybody close by
	if not near(at, 150) then return end
	local c = Instance.new("ColorCorrectionEffect")
	c.Brightness, c.TintColor = 0.45, color
	c.Parent = Lighting
	tween(c, 0.7, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	Debris:AddItem(c, 0.8)
end

local function galaxy(ground: Vector3, s: Style, R: number) -- the blast itself: turning spirals of light and cloud
	local hub = FX.anchor(CFrame.new(ground + up(13)), Vector3.one * 0.2, 2.8)
	for _, g in { { GALAXY, 3.3, 2.1, -95, 1.5, -8 }, { GALAXY, 1.9, 1.7, -190, 1.8, -4 }, { BURST, 6, 0.9, 40, 2, 2 }, { GLOW, 4.6, 0.7, 0, 1.6, 0 } } do -- these face everybody: picture, width, seconds, spin, brightness, how far in front
		local wide = R * (g[2] :: number)
		FX.burst(hub, 1, {
			Texture = g[1], Color = if g[1] == GALAXY then ColorSequence.new(Color3.new(1, 1, 1)) else ColorSequence.new(s.pale, s.main), Lifetime = NumberRange.new(g[3] :: number), Speed = NumberRange.new(0),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(g[4] :: number), Brightness = g[5], ZOffset = g[6],
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, wide * 0.1), NumberSequenceKeypoint.new(0.1, wide * 0.5), NumberSequenceKeypoint.new(0.3, wide * 0.82), NumberSequenceKeypoint.new(1, wide) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		})
	end
	local spill, spilled = Power.picture(GLOW, 1.8, 1) -- the same light on the floor, where the pictures that face everybody are cut off
	during(0.9, function(t)
		local wide = R * 5 * (1 - (1 - math.min(t * 3, 1)) ^ 3)
		spill.Size = Vector3.new(wide, wide, 0.05)
		spill.CFrame = CFrame.new(ground + up(0.6)) * CFrame.Angles(math.pi / 2, 0, 0)
		for _, image in spilled do image.ImageColor3, image.ImageTransparency = s.pale:Lerp(s.main, math.min(t * 1.6, 1)), t * t end
	end, function() end)
	local discs = {}
	for i, d in { { 0.9, 2.7, 0 }, { 9, 1.8, 0.2 } } do
		local part, images = Power.picture(GALAXY, 1.5, 2.1)
		table.insert(discs, { part = part, images = images, high = d[1], wide = R * d[2], lean = CFrame.Angles(d[3], i * 2, d[3] * 0.7) })
	end
	local puffs = {}
	for i = 0, 8 do -- three arms of clouds
		local p = FX.anchor(CFrame.new(ground), Vector3.one * 3, 3.4)
		local size = 8 + (i % 4) * 1.6
		table.insert(puffs, { part = p, arm = (i % 3) * 2 * math.pi / 3, k = (math.floor(i / 3) + 0.6) / 4, puff = emitter(p, {
			Texture = s.boom, Color = ColorSequence.new(s.pale, s.main), LightEmission = 0.7, Brightness = s.shine, Rate = 7, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.7, 1.1),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Size = NumberSequence.new(size * 0.8, size * 1.4),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		}) })
	end
	local comets = {}
	for i = 1, 8 do
		local p = sphere(ground, 0.9, s.pale, 0, 2.6)
		table.insert(comets, { part = p, trail = streak(p, 0.9, 0.5, s.pale, s.main), start = i * math.pi / 4, high = 3 + (i % 4) * 4 })
	end
	local blades = rays(s, 20, 2)
	during(2, function(t)
		local age = t * 2
		local grown = 1 - (1 - math.min(age / 0.75, 1)) ^ 3
		local angle = 9 * (1 - math.exp(-age * 1.1)) -- fast at first, then slower and slower
		for i, d in discs do
			local size = d.wide * (0.12 + 0.88 * grown) * (1 + 0.1 * t)
			d.part.Size = Vector3.new(size, size, 0.05)
			d.part.CFrame = CFrame.new(ground + up(d.high)) * d.lean * CFrame.Angles(0, -angle * (1 + i * 0.15), 0) * CFrame.Angles(math.pi / 2, 0, 0)
			for _, image in d.images do image.ImageTransparency = ease(0.45, 0.95, t) end
		end
		for _, p in puffs do
			local a, r = p.arm - angle * 0.9 - p.k * 2.2, R * 0.95 * p.k * grown
			p.part.CFrame = CFrame.new(ground + around(a, r, 3 + (1 - p.k) * 13 * grown))
			if t > 0.55 then p.puff.Enabled = false end
		end
		for _, c in comets do
			local a = c.start - angle * 1.5
			c.part.CFrame = CFrame.new(ground + around(a, 5 + R * 1.05 * grown, c.high + 3 * math.sin(a * 2)))
			if t > 0.6 then
				c.part.Transparency = 1
				c.trail.Enabled = false
			end
		end
		shine(blades, CFrame.new(ground + up(7)) * CFrame.Angles(0, -angle * 0.35, 0), 58 * grown, 7, 0.75 * (1 - ease(0.1, 0.5, t)))
	end, function() end)
end

Ult.PRESS = PRESS -- the camera of the caster looks closer from here on

local function nuke(character: Model?, ground: Vector3)
	local data, s = Moves.powers.atom.ult, STYLES.atom
	local time, R = data.time, data.radius
	local center = ground + up(HIGH)
	dusk(ground, s, time + 1.6)
	Circle.ult(ground, "atom", R * 1.9, time + 0.1)
	pillar(ground, s, 70, 2.4, FULL)
	local cube = character and cubes[character]
	if character then cubes[character] = nil end
	if not cube then cube = newCube(center, time + 0.8) end -- the caster is too far away to be loaded here
	local c = cube :: Cube
	c.thrown = true
	local from, start = c.at, c.angle
	local spin = CFrame.identity
	local blades = rays(s, 26, time + 0.2)
	local tail = streak(c.core, 2.2, 0.3, s.pale, s.main)
	local _, pull = suck(center, s, R * 1.5, 0, time)
	local winders = {}
	for i = 1, 3 do -- streaks that wind round the cube, closer and closer
		local p = sphere(center, 0.8, s.pale, 1, time + 0.7)
		table.insert(winders, { part = p, trail = nil :: Trail?, lean = CFrame.Angles(0.35, i * 2.1, 0) })
	end
	task.delay(FLY, function() -- bursts open
		plates(function() return CFrame.new(center) * spin end, FULL - FLY)
		shockRing(center, 3, 30, 0.45, s.pale, s.deep)
		FX.sound(c.core, "HitSound", 1, 1.7)
		FX.sound(c.core, "Whoosh", 1, 0.45)
		tail.Enabled = false
	end)
	task.delay(FULL, function() -- the big cube closes
		pull.Rate = 90
		shockRing(center, 12, 40, 0.5, s.pale, s.main)
		FX.sound(c.core, "HitSound", 0.8, 2.3)
	end)
	task.delay(PRESS, function()
		FX.sound(c.core, "Whoosh", 1, 0.32)
		Rain.closing(ground + up(0.3), 5, time - PRESS, s.pale)
	end)
	during(time, function(t, dt)
		local age = t * time
		local press, tiny = ease(PRESS, TINY, age) ^ 1.6, ease(TINY, time, age)
		start += dt * (if age < FLY then 14 elseif age < FULL then 5 else 2 + 22 * press)
		spin = CFrame.Angles(0, start, 0) * CORNER
		if age < FLY then
			local k = age / FLY
			place(c, CFrame.new(from:Lerp(center, k ^ 1.4) + up(5 * math.sin(k * math.pi))) * spin, Vector3.one * SMALL * (1 - 0.35 * k), 1.5, 1, 16 + 10 * k)
			return
		end
		local at = center - up(3.5 * press)
		local shake = tiny * 0.45
		local size = if age < FULL then BIG else BIG + (TIGHT - BIG) * press - 1.6 * tiny
		local heart = 1.6 + 2.4 * ease(FLY, PRESS, age) - 1.8 * press + 2.4 * tiny ^ 2 + 0.15 * math.sin(age * 34)
		local light = ease(FULL, PRESS, age)
		if age > time - 0.07 then size, heart = 0.3, 0.6 end -- falls into one point just before it goes off
		place(c, CFrame.new(at + Vector3.new(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake))) * spin, Vector3.one * math.max(size, 0.1), heart, ease(FULL - 0.16, FULL, age), 24 + 14 * light + 22 * press + 26 * tiny)
		shine(blades, CFrame.new(at) * CFrame.Angles(0.12, start * 0.4, 0), 12 + 16 * light + 30 * press, 2 + 3 * light + 2.5 * press, 0.35 * light + 0.5 * press)
		for i, w in winders do
			local k = ease(PRESS - 0.35, time - 0.1, age)
			if k <= 0 then continue end
			local a = i * 4.2 + 15 * k + 9 * k * k -- `lean` turns by 2.1 already: one third of a circle apart
			w.part.CFrame = CFrame.new(at) * w.lean * CFrame.new(math.cos(a) * (17 * (1 - k) + 1), 0, math.sin(a) * (17 * (1 - k) + 1))
			w.part.Transparency = 0
			if not w.trail then w.trail = streak(w.part, 0.9, 0.35, s.pale, s.main) end
		end
	end, function()
		remove(c)
		pull.Enabled = false
		for _, w in winders do
			w.part.Transparency = 1
			if w.trail then w.trail.Enabled = false end
		end
		flare(ground, s.pale)
		for i, d in { { 2.4, s.deep, 0.5, 0.95 }, { 1.7, s.main, 0.35, 0.65 }, { 1.15, s.pale, 0.05, 0.42 } } do -- light swells in three shells
			local shell = sphere(ground + up(6), 4, d[2] :: Color3, d[3] :: number, 1.1)
			if i == 1 then shell.Material = Enum.Material.ForceField end
			tween(shell, d[4] :: number, { Size = Vector3.one * R * (d[1] :: number), Transparency = 1 }, Enum.EasingStyle.Quint)
		end
		galaxy(ground, s, R)
		flat(ground + up(0.2), s.ground, 10, R * 2.5, 0.2, 5.2, 1.3)
		pillar(ground, s, 130, 30, 0.9)
		task.delay(0.12, crater, ground, s, R * 0.62, 22, 3.9) -- after the flash
		booms(ground + up(2), s, 9, 9, 50, 0.04, 1)
		for i = 0, 3 do task.delay(i * 0.1, shockRing, ground + up(0.6 + i * 7), 8, R * 3.8 - i * 20, 0.9, s.pale, s.deep) end
		embers(ground + up(2), s, 70, 88, 1.5)
		mist(ground, s, R, 26, 3)
		for i = 1, 18 do -- the glass flies apart in a spiral
			local part, images = Power.picture(GLASS, 1.8, 1.5)
			local a, size, high, tumble = i * 2.4, rng:NextNumber(1.6, 3.6), rng:NextNumber(-4, 16), rng:NextNumber(5, 11)
			during(1.3, function(t)
				local far = R * 1.35 * (1 - (1 - t) ^ 3)
				part.Size = Vector3.new(size, size, 0.05) * (1 - 0.7 * t)
				part.CFrame = CFrame.new(ground + around(a - 2.4 * t, 2 + far, math.max(8 + high * t - 14 * t * t, 0.5))) * CFrame.Angles(t * tumble, i + t * tumble, 0)
				for _, image in images do image.ImageTransparency = ease(0.6, 1, t) end
			end, function() end)
		end
		local base = Rain.land(ground, 2.6, s.ground, { s.pale, s.main, s.deep }, 14)
		FX.sound(base, "Thunder", 1, 0.45)
		FX.sound(base, "Thunder", 0.8, 0.8)
		FX.sound(base, "HitSound", 1, 0.45)
		lamp(ground + up(14), s.main, 14, 1.8)
	end)
end

function Ult.play(character: Model?, kind: string, ground: Vector3)
	if kind == "dragon" then
		greatDragon(ground)
	elseif kind == "ice" then
		iceAge(ground)
	elseif kind == "atom" then
		nuke(character, ground)
	end
end

return Ult
