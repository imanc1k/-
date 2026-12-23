-- Dash and skills of the characters (the ultimates are in UltFX). Client-side visuals only; the timing comes from Moves.powers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any

local ID = {
	Glow = "rbxassetid://__GLOWWHITE__",
	Ring = "rbxassetid://__RINGWHITE__",
	Flake = "rbxassetid://__ICEFLAKE__",
	Frost = "rbxassetid://__ICEFROST__",
	Dust = "rbxassetid://__DUST__",
}
local LILAC, PINK, VIOLET = Color3.fromRGB(240, 215, 255), Color3.fromRGB(225, 85, 255), Color3.fromRGB(110, 35, 245)
local FEET = Vector3.new(0, 2.9, 0)
local rng = Random.new()
local Power = {}

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- Calls `step(t, dt)` every frame with t from 0 to 1, then `done`.
local function during(time: number, step: (number, number) -> (), done: () -> ())
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		local t = (os.clock() - start) / time
		if t < 1 then step(t, dt) return end
		connection:Disconnect()
		done()
	end)
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Rate *= FX.quality
	e.Parent = parent
	return e
end

local function sphere(at: Vector3, size: number, color: Color3, transparency: number, life: number): Part
	local p = FX.anchor(CFrame.new(at), Vector3.one * size, life)
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	return p
end

local function shockRing(at: Vector3, from: number, to: number, time: number, a: Color3, b: Color3)
	FX.burst(FX.anchor(CFrame.new(at), Vector3.one * 0.2, time + 0.2), 1, {
		Texture = ID.Ring, Color = ColorSequence.new(a, b), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(time),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(from, to), Transparency = NumberSequence.new(0, 1), Brightness = 3,
	})
end

-- A ribbon of light behind a part: a wide soft one and a thin bright one inside it, a single one looks like a strip of paper. Switching the wide one off switches off both.
-- The round soft glow is stretched over the whole ribbon: without a picture its edges are as hard as those of a plank.
local function ribbon(part: BasePart, width: number, life: number, a: Color3, b: Color3, clear: number): Trail
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.new(0, width * 0.8, 0), Vector3.new(0, -width * 0.8, 0) -- the outer part of the glow can hardly be seen
	top.Parent, bottom.Parent = part, part
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = top, bottom
	t.Texture, t.TextureMode, t.Brightness = ID.Glow, Enum.TextureMode.Stretch, 1.6
	t.FaceCamera = true
	t.Lifetime = life
	t.Color = ColorSequence.new(a, b)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.4, 1 - (1 - clear) * 0.6), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new(1, 0)
	t.LightEmission = if math.max(a.R, a.G, a.B) < 0.5 then 0.2 else 0.9 -- dark ribbons must stay dark
	t.LightInfluence = 0
	t.Parent = part
	return t
end
local function streak(part: BasePart, width: number, life: number, a: Color3, b: Color3): Trail
	if width < 0.4 or FX.quality < 0.6 then return ribbon(part, width, life, a, b, 0.1) end
	local wide, thin = ribbon(part, width, life, a:Lerp(b, 0.75), b, 0.62), ribbon(part, width * 0.34, life * 0.85, a, a:Lerp(b, 0.6), 0.08)
	wide:GetPropertyChangedSignal("Enabled"):Connect(function() thin.Enabled = wide.Enabled end)
	return wide
end

-- A glowing picture on both sides of an invisible plate. The front of the part shows it, the top of the part is its top.
local function picture(texture: string, bright: number, life: number): (Part, { ImageLabel })
	local part = FX.anchor(CFrame.new(0, -500, 0), Vector3.new(1, 1, 0.05), life)
	local images = {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(512, 512)
		gui.LightInfluence = 0
		gui.Brightness = bright
		gui.Parent = part
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = texture
		image.Parent = gui
		table.insert(images, image)
	end
	return part, images
end

-- also used by MagicCircle and UltFX
Power.tween, Power.during, Power.emitter, Power.sphere, Power.shockRing, Power.streak, Power.picture = tween, during, emitter, sphere, shockRing, streak, picture

-- Dash: a ring of air where it begins, streaks along the way, nothing that hides the hero. `way`: where to. ---------------------------
local function puff(feet: Vector3, count: number, speed: number, size: number)
	FX.burst(FX.anchor(CFrame.new(feet + Vector3.new(0, 0.4, 0)), Vector3.new(1.5, 0.2, 1.5), 1), count, {
		Texture = ID.Dust, LightEmission = 0.1, LightInfluence = 0.4, Color = ColorSequence.new(Color3.fromRGB(190, 195, 210)), Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(speed * 0.4, speed), SpreadAngle = Vector2.new(70, 70), Drag = 4, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(1, size), Transparency = NumberSequence.new(0.5, 1),
	})
end
local function gust(cf: CFrame, to: number, time: number, color: Color3) -- a thin ring that stands across the axis Y of `cf`
	FX.burst(FX.anchor(cf, Vector3.one * 0.2, time + 0.2), 1, {
		Texture = ID.Ring, Color = ColorSequence.new(Color3.new(1, 1, 1), color), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(time),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(1, to), Transparency = NumberSequence.new(0.25, 1), Brightness = 2,
	})
end
function Power.dash(character: Model, root: BasePart, color: Color3, way: Vector3)
	puff(root.Position - FEET, 6, 7, 2.4)
	local along = CFrame.lookAlong(root.Position, way)
	gust(along * CFrame.new(0, 0, 0.8) * CFrame.Angles(-math.pi / 2, 0, 0), 7, 0.28, color)
	local parts = {}
	for i = 1, 4 do
		local p = FX.anchor(root.CFrame, Vector3.one * 0.2, Moves.dash.time + 0.5)
		table.insert(parts, { part = p, trail = streak(p, 0.2 + (i % 2) * 0.08, 0.24, Color3.new(1, 1, 1), color), offset = Vector3.new((i - 2.5) * 0.9, 1.7 - (i * 5 % 4) * 1.1, 0.4) })
	end
	during(Moves.dash.time + 0.05, function()
		local cf = CFrame.lookAlong(root.Position, way)
		for _, s in parts do s.part.CFrame = cf * CFrame.new(s.offset) end
	end, function()
		for _, s in parts do s.trail.Enabled = false end
	end)
	for i = 0, 2 do
		task.delay(i * 0.06, function() if character.Parent then FX.afterimage(character, color) end end)
	end
	FX.sound(root, "Whoosh", 0.7, 1.45)
end
function Power.hop(root: BasePart, color: Color3) -- the second jump
	gust(CFrame.new(root.Position - FEET), 8, 0.35, color)
	FX.sound(root, "Whoosh", 0.45, 1.8)
end
function Power.land(root: BasePart, speed: number) -- a hard landing
	puff(root.Position - FEET, 7, math.clamp(speed * 0.16, 8, 16), 3)
end

-- Atom ---------------------------------------------------------------------------------
local function blackHole(origin: CFrame)
	local data = Moves.powers.atom.skill
	local center = origin * Vector3.new(0, 2.6, -data.ahead)
	local ground = center - Vector3.new(0, 5.5, 0)
	local core = sphere(center, 0.5, Color3.new(0, 0, 0), 0, data.time + 0.6)
	core.Material = Enum.Material.SmoothPlastic
	core.Reflectance = 0
	local halo = sphere(center, 0.6, VIOLET, 0.78, data.time + 0.6)
	local flat = FX.anchor(CFrame.new(center), Vector3.one * 0.2, data.time + 1)
	local rings = {
		emitter(flat, { -- rings falling into the hole
			Texture = ID.Ring, Color = ColorSequence.new(VIOLET, PINK), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 6, Lifetime = NumberRange.new(0.7),
			Speed = NumberRange.new(0.05), Size = NumberSequence.new(data.radius * 1.7, 3), Transparency = NumberSequence.new(1, 0.1), LightEmission = 0.6, Brightness = 2,
		}),
		emitter(flat, { -- bright edge
			Texture = ID.Ring, Color = ColorSequence.new(LILAC, PINK), Rate = 14, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
			Size = NumberSequence.new(8.4, 7.4), Transparency = NumberSequence.new(0.2, 0.6), LightEmission = 0.8, Brightness = 3, ZOffset = 0.5,
		}),
	}
	local dust = {}
	for i = 1, 9 do -- matter spiralling in
		local p = sphere(center, 0.45, if i % 2 == 0 then PINK else LILAC, 0, data.time + 1)
		table.insert(dust, { part = p, trail = streak(p, 0.4, 0.35, LILAC, VIOLET), phase = i / 9, tilt = CFrame.Angles(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35)), last = 1 })
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = PINK, 26, 0.8
	light.Parent = flat
	FX.sound(flat, "Whoosh", 1, 0.35)
	during(data.time, function(t)
		local age = t * data.time
		local grow = math.min(age / 0.3, 1) * (if t > 0.92 then (1 - t) / 0.08 else 1) -- collapses just before the blast
		core.Size = Vector3.one * math.max(5.4 * grow, 0.1)
		halo.Size = Vector3.one * math.max((7.2 + 0.4 * math.sin(age * 18)) * grow, 0.1)
		for _, d in dust do
			local k = (age * 0.9 + d.phase) % 1
			local fresh = k < d.last -- starts again outside: no streak across the hole
			d.last = k
			d.trail.Enabled = not fresh and k > 0.08
			local radius = 2.5 + 14 * (1 - k) ^ 1.5
			local angle = d.phase * 6.28 + age * 3 + 7 * k * k
			d.part.CFrame = CFrame.new(center) * d.tilt * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			d.part.Transparency = if k < 0.08 then 1 else 0
		end
	end, function()
		core:Destroy()
		halo:Destroy()
		light.Brightness = 0
		for _, e in rings do e.Enabled = false end
		for _, d in dust do
			d.part.Transparency = 1
			d.trail.Enabled = false
		end
		Atom.blast(ground, 1.95)
		shockRing(center, 4, 44, 0.6, LILAC, VIOLET)
	end)
end

function Power.play(character: Model?, kind: string, origin: CFrame)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if kind == "atom" then
		blackHole(origin)
	end
end

return Power
