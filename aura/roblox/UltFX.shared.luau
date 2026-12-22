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
local tween, during, emitter, sphere, shockRing, streak = Power.tween, Power.during, Power.emitter, Power.sphere, Power.shockRing, Power.streak

local FLOW, FLAKE, GLOW = "rbxassetid://__FLOW__", "rbxassetid://__ICEFLAKE__", "rbxassetid://__GLOWWHITE__"
type Style = { name: string, boom: string, circle: string, ground: string, pale: Color3, main: Color3, deep: Color3, tint: Color3, rock: Color3, cloud: Color3, shine: number }
local STYLES: { [string]: Style } = {
	dragon = {
		name = "ВЕЛИКИЙ ДРАКОН", boom = "rbxassetid://__BOOMFIRE__", circle = "rbxassetid://__CIRCLEFIRE__", ground = "rbxassetid://__GROUNDFIRE__",
		pale = Color3.fromRGB(255, 215, 120), main = Color3.fromRGB(255, 120, 25), deep = Color3.fromRGB(200, 35, 5), tint = Color3.fromRGB(255, 214, 190), rock = Color3.fromRGB(52, 38, 36), cloud = Color3.new(1, 1, 1), shine = 1.3,
	},
	ice = {
		name = "ЛЕДНИКОВЫЙ ПЕРИОД", boom = "rbxassetid://__BOOMICE__", circle = "rbxassetid://__CIRCLEICE__", ground = "rbxassetid://__GROUNDICE__",
		pale = Color3.fromRGB(205, 242, 255), main = Color3.fromRGB(95, 190, 255), deep = Color3.fromRGB(35, 110, 235), tint = Color3.fromRGB(190, 222, 255), rock = Color3.fromRGB(95, 165, 215), cloud = Color3.fromRGB(165, 205, 245), shine = 0.9,
	},
	atom = {
		name = "ЯДЕРНЫЙ УДАР", boom = "rbxassetid://__BOOMATOM__", circle = "rbxassetid://__CIRCLEATOM__", ground = "rbxassetid://__GROUNDATOM__",
		pale = Color3.fromRGB(245, 215, 255), main = Color3.fromRGB(215, 85, 255), deep = Color3.fromRGB(105, 30, 235), tint = Color3.fromRGB(226, 200, 255), rock = Color3.fromRGB(44, 34, 62), cloud = Color3.fromRGB(240, 225, 255), shine = 1.15,
	},
}
local rng = Random.new()
local Ult = {}

task.spawn(function() -- the big pictures must be there before the first ultimate
	local list: { Instance } = {}
	for _, s in STYLES do
		for _, id in { s.boom, s.circle, s.ground } do
			local d = Instance.new("Decal")
			d.Texture = id
			table.insert(list, d)
		end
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

local function circle(at: Vector3, s: Style, size: number, life: number) -- summoning circle: one on the floor, a smaller one turning the other way above it
	local low = flat(at + up(0.16), s.circle, 2, size, 0.35, life, 1.7)
	local high = flat(at + up(3.2), s.circle, size * 1.5, size * 0.55, 0.5, life * 0.8, 1.5)
	local a, b = low.CFrame, high.CFrame
	during(life, function(t)
		low.CFrame = a * CFrame.Angles(0, t * life * 0.9, 0)
		high.CFrame = b * CFrame.Angles(0, -t * life * 1.8, 0) + up(5 * t)
	end, function() end)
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
	circle(ground, s, R * 2.2, time + 0.3)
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
	circle(ground, s, R * 2.1, time + 0.2)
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
		flat(ground + up(HANG + 10), s.circle, 4, 40, 0.3, fall + 0.5, 1.8)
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

-- Atom: the ball grows above the raised hands, falls, and a mushroom cloud rises. -------------------------------------------
type Bomb = { parts: { Part }, scales: { number }, light: PointLight, thrown: boolean, orbits: { { part: Part, trail: Trail, turn: CFrame } } }
local bombs: { [Model]: Bomb } = {}
local HAND = 11.6 -- how high the ball hangs above the caster

local function place(bomb: Bomb, at: Vector3, size: number)
	for i, p in bomb.parts do
		p.Size = Vector3.one * math.max(size * bomb.scales[i], 0.05)
		p.CFrame = CFrame.new(at) * CFrame.Angles(0, os.clock() * 3, 0)
	end
	for i, o in bomb.orbits do
		local a = os.clock() * 13 + i * 2.1
		o.part.CFrame = CFrame.new(at) * o.turn * CFrame.new(math.cos(a) * size * 0.85, 0, math.sin(a) * size * 0.85)
	end
end
local function remove(bomb: Bomb)
	for _, p in bomb.parts do p:Destroy() end
	for _, o in bomb.orbits do
		o.part.Transparency = 1
		o.trail.Enabled = false
	end
end

function Ult.charge(character: Model, root: BasePart, time: number)
	local s = STYLES.atom
	local at = root.Position + up(HAND)
	local life = time + Moves.powers.atom.ult.time + 0.8
	local bomb: Bomb = {
		parts = { sphere(at, 0.5, s.deep, 0.62, life), sphere(at, 0.4, s.main, 0.35, life), sphere(at, 0.3, s.pale, 0, life), sphere(at, 0.5, s.pale, 0.2, life) },
		scales = { 1, 0.78, 0.5, 1.25 }, light = Instance.new("PointLight"), thrown = false, orbits = {},
	}
	bomb.parts[4].Material = Enum.Material.ForceField
	bomb.light.Color, bomb.light.Range, bomb.light.Brightness = s.main, 44, 2.5
	bomb.light.Parent = bomb.parts[3]
	for i = 1, 3 do -- electrons race round it
		local p = sphere(at, 0.7, s.pale, 0, life)
		table.insert(bomb.orbits, { part = p, trail = streak(p, 0.6, 0.28, s.pale, s.main), turn = CFrame.Angles(math.rad(70), 0, i * math.pi / 3) })
	end
	bombs[character] = bomb
	local ground = root.Position - up(2.9)
	circle(ground, s, 24, time + 0.4)
	mist(ground, s, 11, 34, time)
	local pull = emitter(FX.anchor(CFrame.new(at), Vector3.one * 22, life), { -- energy is sucked in from all around
		Texture = GLOW, Color = ColorSequence.new(s.main, s.pale), LightEmission = 0.8, Brightness = 3, Rate = 60, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(19, 24),
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Size = NumberSequence.new(1.3, 0.4), Transparency = NumberSequence.new(0.7, 0),
	})
	FX.sound(bomb.parts[3], "Whoosh", 1, 0.3)
	during(time, function(t)
		if bomb.thrown then return end
		place(bomb, root.Position + up(HAND), 7.5 * math.clamp((t - 0.25) / 0.7, 0.03, 1) ^ 0.7 * (1 + 0.06 * math.sin(os.clock() * 30)))
	end, function()
		pull.Enabled = false
		task.delay(0.7, function() -- never thrown: the caster went down
			if bombs[character] ~= bomb or bomb.thrown then return end
			bombs[character] = nil
			remove(bomb)
		end)
	end)
end

local function mushroom(ground: Vector3, s: Style)
	local cap, stem = {}, {}
	local function puffs(size: number, rate: number): (Part, ParticleEmitter)
		local p = FX.anchor(CFrame.new(ground), Vector3.one * (size * 0.3), 4.2)
		return p, emitter(p, {
			Texture = s.boom, Color = ColorSequence.new(s.cloud), LightEmission = 0, Brightness = s.shine, Rate = rate, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(1, 1.4),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Rotation = NumberRange.new(-40, 40), RotSpeed = NumberRange.new(-12, 12),
			Size = NumberSequence.new(size * 0.8, size * 1.2),
		})
	end
	for i = 1, 9 do
		local p, e = puffs(if i == 9 then 17 else 13, 5)
		table.insert(cap, { part = p, puff = e, angle = i / 8 * 2 * math.pi, middle = i == 9 })
	end
	for i = 1, 5 do
		local p, e = puffs(12.5 - i * 0.6, 5)
		table.insert(stem, { part = p, puff = e, k = (i - 0.6) / 4.6 })
	end
	during(2.4, function(t)
		local rise = 1 - (1 - t) ^ 2.4
		local height = 6 + 17 * rise
		for _, c in cap do
			local a = c.angle + t * 1.2
			c.part.CFrame = CFrame.new(ground + (if c.middle then up(height + 4.5) else around(a, 3 + 9.5 * rise, height)))
		end
		for _, c in stem do c.part.CFrame = CFrame.new(ground + around(t * 9 + c.k * 7, 1.1, c.k * height)) end
	end, function()
		for _, c in cap do c.puff.Enabled = false end
		for _, c in stem do c.puff.Enabled = false end
	end)
end

local function nuke(character: Model?, ground: Vector3)
	local data, s = Moves.powers.atom.ult, STYLES.atom
	local time, R = data.time, data.radius
	dusk(ground, s, time + 1.6)
	circle(ground, s, R * 1.9, time + 0.2)
	Rain.closing(ground + up(0.3), 5, time, s.pale)
	pillar(ground, s, 70, 3, time + 0.1)
	local bomb = character and bombs[character]
	if character and bomb then
		bombs[character] = nil
		bomb.thrown = true
		local from = bomb.parts[3].Position
		local arc = math.min((from - ground).Magnitude * 0.18, 9)
		during(time, function(t)
			local k = t ^ 1.6
			place(bomb, from:Lerp(ground + up(1.5), k) + up(arc * math.sin(k * math.pi)), 7.5 * (if t > 0.9 then 1 - (t - 0.9) * 8 else 1)) -- shrinks to a point before it goes off
		end, function() remove(bomb) end)
	end
	task.delay(time, function()
		for i, d in { { 2.3, s.deep, 0.5, 0.85 }, { 1.7, s.main, 0.35, 0.6 }, { 1.15, s.pale, 0.05, 0.4 } } do -- light swells in three shells
			local shell = sphere(ground, 4, d[2] :: Color3, d[3] :: number, 1)
			if i == 1 then shell.Material = Enum.Material.ForceField end
			tween(shell, d[4] :: number, { Size = Vector3.one * R * (d[1] :: number), Transparency = 1 }, Enum.EasingStyle.Quint)
		end
		flat(ground + up(0.2), s.ground, 10, R * 2.4, 0.2, 5.2, 1.3)
		pillar(ground, s, 130, 30, 0.8)
		crater(ground, s, R * 0.62, 22, 4)
		booms(ground + up(2.5), s, 14, 12, 44, 0.06, 1.3)
		for i = 0, 3 do task.delay(i * 0.1, shockRing, ground + up(0.6 + i * 8), 8, R * 3.6 - i * 20, 0.9, s.pale, s.deep) end
		embers(ground + up(2), s, 60, 84, 1.5)
		mist(ground, s, R, 26, 3.2)
		mushroom(ground, s)
		for i = 1, 3 do -- the sign of the atom is drawn around the cloud
			local p = sphere(ground, 2, s.pale, 0, 2.6)
			local trail = streak(p, 1.7, 0.5, s.pale, s.main)
			local turn = CFrame.Angles(math.rad(62), 0, i * math.pi / 3)
			during(1.9, function(t)
				local a, r = t * 1.9 * 9 + i * 2.1, 27 * (1 - (1 - math.min(t * 3, 1)) ^ 2)
				p.CFrame = CFrame.new(ground + up(16)) * turn * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
			end, function()
				p.Transparency = 1
				trail.Enabled = false
			end)
		end
		local base = Rain.land(ground, 2.6, s.ground, { s.pale, s.main, s.deep }, 14)
		FX.sound(base, "Thunder", 1, 0.45)
		FX.sound(base, "Thunder", 0.8, 0.8)
		FX.sound(base, "HitSound", 1, 0.45)
		lamp(ground + up(14), s.main, 13, 1.6)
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
