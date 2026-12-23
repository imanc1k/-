-- What all three ultimates are built of: colours, light columns, clouds, torn up floor, sparks, dusk. Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local tween, emitter = Power.tween, Power.emitter

local STREAM, GLOW = "rbxassetid://__STREAM__", "rbxassetid://__GLOWWHITE__" -- src/light_textures.py
export type Style = { name: string, boom: string, ground: string, pale: Color3, main: Color3, deep: Color3, tint: Color3, rock: Color3, cloud: Color3, shine: number }
local STYLES: { [string]: Style } = {
	dragon = {
		name = "ВЕЛИКИЙ ДРАКОН", boom = "rbxassetid://__BOOMFIRE__", ground = "rbxassetid://__GROUNDFIRE__",
		pale = Color3.fromRGB(255, 215, 120), main = Color3.fromRGB(255, 120, 25), deep = Color3.fromRGB(200, 35, 5), tint = Color3.fromRGB(255, 214, 190), rock = Color3.fromRGB(86, 64, 58), cloud = Color3.new(1, 1, 1), shine = 1.3,
	},
	ice = {
		name = "ЛЕДНИКОВЫЙ ПЕРИОД", boom = "rbxassetid://__BOOMICE__", ground = "rbxassetid://__GROUNDICE__",
		pale = Color3.fromRGB(205, 242, 255), main = Color3.fromRGB(95, 190, 255), deep = Color3.fromRGB(35, 110, 235), tint = Color3.fromRGB(190, 222, 255), rock = Color3.fromRGB(95, 165, 215), cloud = Color3.fromRGB(165, 205, 245), shine = 0.9,
	},
	atom = {
		name = "ЯДЕРНЫЙ УДАР", boom = "rbxassetid://__BOOMATOM__", ground = "rbxassetid://__GROUNDATOM__",
		pale = Color3.fromRGB(245, 215, 255), main = Color3.fromRGB(215, 85, 255), deep = Color3.fromRGB(105, 30, 235), tint = Color3.fromRGB(226, 200, 255), rock = Color3.fromRGB(92, 74, 126), cloud = Color3.fromRGB(240, 225, 255), shine = 1.15,
	},
}
local rng = Random.new()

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
		b.Texture = STREAM
		b.TextureMode = Enum.TextureMode.Static
		b.TextureLength = 44
		b.TextureSpeed = layer[4]
		b.FaceCamera = true
		b.LightEmission = 0.5
		b.LightInfluence = 0
		b.Brightness = 1.5
		b.Color = ColorSequence.new(layer[2] :: Color3)
		b.Transparency = NumberSequence.new(layer[3] :: number, 1)
		b.Width0, b.Width1 = 0, 0
		b.Parent = holder
		tween(b, 0.14, { Width0 = wide * 1.9, Width1 = wide * 1.3 })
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
		local size = Vector3.new(2.9 * k, 3.8 * k, 1.8 * k)
		local foot = CFrame.lookAlong(at + around(angle, radius * rng:NextNumber(0.92, 1.08), 0), around(angle, 1, 0)) * CFrame.Angles(math.rad(-rng:NextNumber(28, 52)), 0, math.rad(rng:NextNumber(-14, 14)))
		local slab = FX.rock(foot * CFrame.new(0, -size.Y, 0), size, s.rock:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.1)), life + 0.1, if i % 3 == 0 then 3 else 1)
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
	light.Color, light.Range, light.Brightness = color, 58, bright * 0.45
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
	Later:AddItem(shade, time + 1)
end

local function ease(a: number, b: number, x: number): number -- 0 before a, 1 after b, soft at both ends
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function spring(a: number, b: number, x: number): number -- goes a little too far
	local t = math.clamp((x - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * t * t * t + 1.7 * t * t
end

return {
	STYLES = STYLES, up = up, around = around, ease = ease, spring = spring,
	flat = flat, pillar = pillar, booms = booms, crater = crater, embers = embers, mist = mist, lamp = lamp, near = near, dusk = dusk,
}
