-- Client-side visual effects for combat. Everything here is cosmetic and cleans itself up.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ID = {
	Slash = "rbxassetid://__SLASH__",
	SlashMirror = "rbxassetid://__SLASHMIRROR__",
	Impact = "rbxassetid://__IMPACT__",
	Crack = "rbxassetid://__CRACK__",
	Dust = "rbxassetid://__DUST__",
	Spark = "rbxassetid://__SPARK__",
	Ring = "rbxassetid://__RING__",
	Energy = "rbxassetid://__ENERGY__",
	Beam = "rbxassetid://__BEAM__",
	HitSound = "rbxassetid://__HITSOUND__",
	Whoosh = "rbxassetid://__WHOOSH__",
	Thunder = "rbxassetid://__THUNDER__",
}
local BLUE = Color3.fromRGB(90, 170, 255)
local rng = Random.new()
local FX = {}

task.spawn(function() -- load everything up front so the first hit is not invisible
	local list: { Instance } = {}
	for name, id in ID do
		local isSound = name == "HitSound" or name == "Whoosh" or name == "Thunder"
		local item = Instance.new(if isSound then "Sound" else "Decal") :: any
		if isSound then item.SoundId = id else item.Texture = id end
		table.insert(list, item)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function anchor(cf: CFrame, size: Vector3, life: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.CFrame = cf
	part.Parent = workspace
	Debris:AddItem(part, life)
	return part
end

local function burst(parent: Instance, count: number, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.LightEmission = 1
	e.LightInfluence = 0
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	e:Emit(count)
end

function FX.sound(parent: Instance, name: string, volume: number, speed: number)
	local s = Instance.new("Sound")
	s.SoundId = ID[name]
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMaxDistance = 120
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
end

-- Glowing crescent. `cf`: X = start side, Y = forward, Z = sweep axis.
local function slash(cf: CFrame, size: number, from: number, to: number, time: number)
	local part = anchor(cf, Vector3.new(size, size, 0.05), time + 0.4)
	local decals = {}
	for face, texture in { [Enum.NormalId.Back] = ID.Slash, [Enum.NormalId.Front] = ID.SlashMirror } do
		local d = Instance.new("Decal")
		d.Face = face
		d.Texture = texture
		d.Color3 = Color3.new(2, 2, 2) -- over 1 so bloom picks it up
		d.Parent = part
		table.insert(decals, d)
	end
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / time
		if t >= 1 or not part.Parent then
			connection:Disconnect()
			part:Destroy()
			return
		end
		local swept = 1 - (1 - t) ^ 3
		part.CFrame = cf * CFrame.Angles(0, 0, math.rad(from + (to - from) * swept))
		local s = size * (0.85 + 0.3 * swept)
		part.Size = Vector3.new(s, s, 0.05)
		for _, d in decals do d.Transparency = math.clamp((t - 0.35) / 0.65, 0, 1) end
	end)
end

function FX.swing(root: BasePart, index: number, aura: boolean)
	local cf = root.CFrame
	local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
	local scale = if aura then 1.25 else 1
	local function basis(offset: Vector3, x: Vector3, z: Vector3, tilt: number): CFrame
		return CFrame.fromMatrix(cf * offset, x, look, z) * CFrame.Angles(0, math.rad(tilt), 0)
	end
	if index == 1 then
		slash(basis(Vector3.new(0, 0.7, -1.2), right, up, -14), 8 * scale, -130, -20, 0.26)
	elseif index == 2 then
		slash(basis(Vector3.new(0, 0.7, -1.2), -right, -up, 14), 8 * scale, -130, -20, 0.26)
	elseif index == 3 then
		slash(basis(Vector3.new(0.4, 1.2, -1), -up, right, 0), 10 * scale, -120, 0, 0.32)
	else
		slash(basis(Vector3.new(0, 0.8, -0.8), right, up, -10), 13 * scale, -330, 5, 0.42)
		slash(basis(Vector3.new(0, 1.2, -0.8), right, up, 16), 10 * scale, -290, -10, 0.36)
	end
	FX.sound(root, "Whoosh", if index == 4 then 0.9 else 0.5, if index == 4 then 0.75 else 0.95 + index * 0.1)
end

function FX.trail(limb: BasePart, time: number)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position = Vector3.new(0, 0.6, 0)
	b.Position = Vector3.new(0, -0.6, 0)
	a.Parent = limb
	b.Parent = limb
	local trail = Instance.new("Trail")
	trail.Attachment0 = a
	trail.Attachment1 = b
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), BLUE)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Brightness = 3
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.18
	trail.FaceCamera = true
	trail.Parent = limb
	task.delay(time * 0.7, function() trail.Enabled = false end)
	for _, item in { a, b, trail } :: { Instance } do Debris:AddItem(item, time + 0.4) end
end

function FX.afterimage(character: Model)
	local folder = Instance.new("Folder")
	folder.Name = "Afterimage"
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			local ghost = part:Clone()
			ghost:ClearAllChildren()
			ghost.Anchored = true
			ghost.CanCollide = false
			ghost.CanQuery = false
			ghost.CanTouch = false
			ghost.CastShadow = false
			ghost.Material = Enum.Material.Neon
			ghost.Color = BLUE
			if ghost:IsA("MeshPart") then ghost.TextureID = "" end
			ghost.Transparency = 0.55
			ghost.Parent = folder
			tween(ghost, 0.3, { Transparency = 1 })
		end
	end
	folder.Parent = workspace
	Debris:AddItem(folder, 0.35)
end

function FX.flash(target: Model)
	local h = Instance.new("Highlight")
	h.FillColor = Color3.fromRGB(190, 225, 255)
	h.FillTransparency = 0.15
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = target
	h.Parent = target
	tween(h, 0.18, { FillTransparency = 1 })
	Debris:AddItem(h, 0.2)
end

function FX.damageNumber(position: Vector3, damage: number, heavy: boolean)
	local holder = anchor(CFrame.new(position + Vector3.new(rng:NextNumber(-1, 1), 2.2, rng:NextNumber(-1, 1))), Vector3.one * 0.1, 1)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(4, 2)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = holder
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.2, 0.2)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = tostring(damage)
	label.TextColor3 = if heavy then Color3.fromRGB(255, 225, 90) else Color3.new(1, 1, 1)
	label.Rotation = rng:NextNumber(-12, 12)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(15, 35, 80)
	stroke.Thickness = 3
	stroke.Parent = label
	local size = if heavy then 1.3 else 0.75
	tween(label, 0.18, { Size = UDim2.fromScale(size, size) }, Enum.EasingStyle.Back)
	tween(holder, 0.8, { Position = holder.Position + Vector3.new(0, 2.5, 0) })
	task.delay(0.45, function()
		tween(label, 0.35, { TextTransparency = 1 })
		tween(stroke, 0.35, { Transparency = 1 })
	end)
end

function FX.impact(position: Vector3, direction: Vector3, index: number, aura: boolean)
	local heavy = index == 4
	local scale = (if heavy then 2 elseif index == 3 then 1.3 else 1) * (if aura then 1.25 else 1)
	local part = anchor(CFrame.lookAt(position, position + direction), Vector3.one * 0.2, 3)

	burst(part, 1, {
		Texture = ID.Impact, Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(3 * scale, 6 * scale),
		Transparency = NumberSequence.new(0, 1), Brightness = 4, ZOffset = 2,
	})
	burst(part, if heavy then 2 else 1, {
		Texture = ID.Ring, Lifetime = NumberRange.new(0.2, 0.32), Speed = NumberRange.new(0),
		Size = NumberSequence.new(0.5, 7 * scale), Transparency = NumberSequence.new(0, 1), Brightness = 3, ZOffset = 1,
	})
	burst(part, math.floor(12 * scale), { -- long sparks thrown along the hit
		Texture = ID.Spark, Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Front,
		Lifetime = NumberRange.new(0.2, 0.45), Speed = NumberRange.new(20 * scale, 45 * scale), SpreadAngle = Vector2.new(50, 50), Drag = 5,
		Size = NumberSequence.new(1 * scale, 0), Squash = NumberSequence.new(2), Brightness = 4,
	})
	burst(part, math.floor(10 * scale), {
		Texture = ID.Spark, Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(8, 22), SpreadAngle = Vector2.new(180, 180),
		Drag = 3, Acceleration = Vector3.new(0, -25, 0), Size = NumberSequence.new(0.5, 0), Brightness = 3,
	})
	burst(part, if heavy then 5 else 2, {
		Texture = ID.Energy, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(0.22, 0.42), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(4 * scale), Transparency = NumberSequence.new(0, 1), Brightness = 3, ZOffset = 1,
	})
	local light = Instance.new("PointLight")
	light.Color = BLUE
	light.Range = math.min(12 * scale, 40)
	light.Brightness = 8 * scale
	light.Parent = part
	tween(light, 0.3, { Brightness = 0 })
	FX.sound(part, "HitSound", if heavy then 1 else 0.7, if heavy then 0.7 else 0.95 + index * 0.08)
end

local function lightningStrike(ground: Vector3, width: number)
	for i = 1, 3 do
		task.delay((i - 1) * 0.06, function()
			local base = anchor(CFrame.new(ground), Vector3.one * 0.2, 0.5)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position = Vector3.new(rng:NextNumber(-12, 12), 70, rng:NextNumber(-12, 12))
			a.Parent = base
			b.Parent = base
			local beam = Instance.new("Beam")
			beam.Attachment0 = a
			beam.Attachment1 = b
			beam.Texture = ID.Beam
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Brightness = 6
			beam.FaceCamera = true
			beam.Width0 = width * 1.4
			beam.Width1 = width
			beam.CurveSize0 = rng:NextNumber(-8, 8)
			beam.CurveSize1 = rng:NextNumber(-8, 8)
			beam.Segments = 16
			beam.Transparency = NumberSequence.new(0)
			beam.Parent = base
			task.wait(0.07)
			beam.Transparency = NumberSequence.new(0.5)
			task.wait(0.06)
			beam:Destroy()
		end)
	end
end

-- Finisher: lightning, glowing cracks, rocks torn out of the floor, dust wave.
function FX.finisher(position: Vector3, aura: boolean, ignore: { Instance })
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local floor = workspace:Raycast(position, Vector3.new(0, -14, 0), params)
	if not floor then return end
	local ground = floor.Position
	local scale = if aura then 1.3 else 1
	lightningStrike(ground, 7 * scale)

	local crack = anchor(CFrame.new(ground + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(8, 0.05, 8), 3.2)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = ID.Crack
	decal.Color3 = Color3.new(2, 2, 2)
	decal.Parent = crack
	tween(crack, 0.16, { Size = Vector3.new(22 * scale, 0.05, 22 * scale) })
	tween(decal, 0.8, { Color3 = Color3.new(0.6, 0.6, 0.6) })
	task.delay(1.9, function() tween(decal, 1.2, { Transparency = 1 }) end)

	for ring = 1, 2 do
		local count, radius = if ring == 1 then 8 else 11, (if ring == 1 then 4.5 else 7.5) * scale
		for i = 1, count do
			local angle = 2 * math.pi * i / count + rng:NextNumber(-0.15, 0.15)
			local size = rng:NextNumber(1, 2) * (if ring == 1 then 0.8 else 1.15)
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local up = ground + out * radius
			local pose = CFrame.lookAt(up, up + out) * CFrame.Angles(math.rad(rng:NextNumber(25, 50)), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.4))
			local rock = anchor(pose - Vector3.new(0, size * 1.6, 0), Vector3.new(size * 1.3, size, size * 1.5), 3)
			rock.Transparency = 0
			rock.CastShadow = true
			rock.Material = Enum.Material.Slate
			rock.Color = floor.Instance.Color:Lerp(Color3.new(0.1, 0.1, 0.12), 0.35)
			task.delay((ring - 1) * 0.05, function() tween(rock, 0.16, { CFrame = pose }, Enum.EasingStyle.Back) end)
			task.delay(1.7 + rng:NextNumber(0, 0.4), function() tween(rock, 0.7, { CFrame = pose - Vector3.new(0, size * 2, 0) }) end)
		end
	end

	local base = anchor(CFrame.new(ground + Vector3.new(0, 0.4, 0)), Vector3.one * 0.2, 4)
	burst(base, 26, { -- dust rolls outwards along the floor
		Texture = ID.Dust, LightEmission = 0, LightInfluence = 0.8, Color = ColorSequence.new(Color3.fromRGB(150, 160, 185)),
		Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(16, 34), SpreadAngle = Vector2.new(180, 8),
		EmissionDirection = Enum.NormalId.Front, Drag = 4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
		Size = NumberSequence.new(3, 9), Transparency = NumberSequence.new(0.35, 1),
	})
	burst(base, 2, {
		Texture = ID.Ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(0.35, 0.5),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(3, 34 * scale), Transparency = NumberSequence.new(0, 1), Brightness = 4,
	})
	burst(base, 45, {
		Texture = ID.Spark, Lifetime = NumberRange.new(0.6, 1.4), Speed = NumberRange.new(18, 55), SpreadAngle = Vector2.new(60, 60),
		Drag = 2, Acceleration = Vector3.new(0, -45, 0), Size = NumberSequence.new(0.9, 0), Brightness = 4,
	})
	local light = Instance.new("PointLight")
	light.Color = BLUE
	light.Range = 45
	light.Brightness = 25
	light.Parent = base
	tween(light, 0.6, { Brightness = 0 })
	FX.sound(base, "Thunder", 1, 1)
end

-- Screen feel ------------------------------------------------------------------
local shakeUntil, shakeTime, shakePower = 0, 1, 0
function FX.shake(power: number, time: number)
	shakeUntil, shakeTime, shakePower = os.clock() + time, time, power
end
RunService:BindToRenderStep("CombatShake", Enum.RenderPriority.Camera.Value + 1, function()
	local left = (shakeUntil - os.clock()) / shakeTime
	local camera = workspace.CurrentCamera
	if left <= 0 or not camera then return end
	local p, t = shakePower * left * left, os.clock() * 38
	camera.CFrame *= CFrame.new(math.noise(t, 1) * p, math.noise(t, 9) * p, 0) * CFrame.Angles(0, 0, math.noise(t, 17) * p * 0.03)
end)

local baseFov = 70
function FX.punchFov(amount: number, time: number)
	local camera = workspace.CurrentCamera
	if not camera then return end
	camera.FieldOfView = baseFov - amount
	tween(camera, time, { FieldOfView = baseFov }, Enum.EasingStyle.Quint)
end

function FX.screenFlash() -- one soft pulse, no strobing
	local c = Instance.new("ColorCorrectionEffect")
	c.Brightness = 0.12
	c.Contrast = 0.5
	c.Saturation = -0.8
	c.TintColor = Color3.fromRGB(205, 225, 255)
	c.Parent = Lighting
	tween(c, 0.35, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	Debris:AddItem(c, 0.4)
end

return FX
