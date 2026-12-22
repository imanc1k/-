-- Draws the electric aura on every tagged character and adds the toggle button (also key G).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local TAG = "ElectricAura"
local TEXTURES = {
	Energy = "rbxassetid://__ENERGY__",
	Beam = "rbxassetid://__BEAM__",
	Haze = "rbxassetid://__HAZE__",
	Spark = "rbxassetid://__SPARK__",
	Ring = "rbxassetid://__RING__",
}
local FIRE_TEXTURES = { -- used while the fire dragons are on
	Energy = "rbxassetid://__FIREENERGY__",
	Beam = "rbxassetid://__FIREBEAM__",
	Haze = "rbxassetid://__FIREHAZE__",
	Spark = "rbxassetid://__FIRESPARK__",
	Ring = "rbxassetid://__FIRERING__",
}
local ICE_TEXTURES = { -- used in ice mode
	Energy = "rbxassetid://__FROSTENERGY__",
	Beam = "rbxassetid://__BEAM__",
	Haze = "rbxassetid://__FROSTHAZE__",
	Spark = "rbxassetid://__ICEFLAKE__",
	Ring = "rbxassetid://__FROSTRING__",
}
local ICE_TAG, ICE_LIGHT = "IceMode", Color3.fromRGB(140, 225, 255)
local FIRE_TAG = "DragonArms"
local FIRE_LIGHT = Color3.fromRGB(255, 110, 25)
local BEAM_COUNT = 5
local BEAM_INTERVAL = 0.09 -- seconds between lightning re-rolls
local LIGHT_COLOR = Color3.fromRGB(70, 150, 255)

local rng = Random.new()

local function fade(peak: number): NumberSequence -- invisible -> peak -> invisible
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, peak),
		NumberSequenceKeypoint.new(0.6, peak),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.LightInfluence = 0
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

type Aura = { stop: (instant: boolean) -> () }
local active: { [Model]: Aura } = {}

local function startAura(character: Model)
	if active[character] then return end
	-- reserve the slot first: WaitForChild yields
	local cancelled = false
	active[character] = { stop = function() cancelled = true end }

	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if cancelled then return end
	if not root or not humanoid then
		active[character] = nil
		return
	end

	local onFire = CollectionService:HasTag(character, FIRE_TAG)
	local icy = not onFire and CollectionService:HasTag(character, ICE_TAG)
	local textures = if onFire then FIRE_TEXTURES elseif icy then ICE_TEXTURES else TEXTURES
	local emission = if onFire then 0.45 elseif icy then 0.7 else 1 -- fully additive fire would burn out to white

	local feet = -(root.Size.Y / 2 + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight))
	local folder = Instance.new("Folder")
	folder.Name = "AuraFX"
	folder.Parent = character

	local attachments: { Attachment } = {}
	local function attach(y: number): Attachment
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0, y, 0)
		a.Parent = root
		table.insert(attachments, a)
		return a
	end
	local center, ground = attach(feet + 3.4), attach(feet + 0.15)

	local loops: { ParticleEmitter } = {}
	local function energy(rate: number, peak: number, offset: number)
		table.insert(loops, emitter(center, {
			LightEmission = emission,
		Texture = textures.Energy,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
			LockedToPart = true,
			Rate = rate,
			Lifetime = NumberRange.new(0.8, 1.2),
			Speed = NumberRange.new(0.05),
			Rotation = NumberRange.new(-12, 12),
			Size = NumberSequence.new(6.5, 8),
			Transparency = fade(peak),
			Brightness = 2,
			ZOffset = offset,
		}))
	end
	energy(6, 0, -1.5) -- behind the body
	energy(3, if onFire then 0.8 else 0.45, 1.5) -- faint layer in front

	table.insert(loops, emitter(center, {
		LightEmission = emission,
		Texture = textures.Haze,
		LockedToPart = true,
		Rate = 6,
		Lifetime = NumberRange.new(1, 1.6),
		Speed = NumberRange.new(0.6, 1.6),
		SpreadAngle = Vector2.new(50, 50),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		Size = NumberSequence.new(5, 7),
		Transparency = fade(0.85),
		ZOffset = -2,
	}))
	local sparks = emitter(ground, {
		LightEmission = emission,
		Texture = textures.Spark,
		Rate = 28,
		Lifetime = NumberRange.new(0.5, 1.1),
		Speed = NumberRange.new(3, 8),
		SpreadAngle = Vector2.new(40, 40),
		Size = if icy then NumberSequence.new(1.1, 0.3) else NumberSequence.new(0.6, 0.15), -- ice: snowflakes
		Rotation = if icy then NumberRange.new(0, 360) else NumberRange.new(0),
		RotSpeed = if icy then NumberRange.new(-120, 120) else NumberRange.new(0),
		Transparency = NumberSequence.new(0, 1),
		Brightness = 3,
	})
	table.insert(loops, sparks)
	local ring = emitter(ground, {
		LightEmission = emission,
		Texture = textures.Ring,
		Enabled = false,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Lifetime = NumberRange.new(0.55),
		Speed = NumberRange.new(0.05),
		Size = NumberSequence.new(2, 16),
		Transparency = NumberSequence.new(0, 1),
		Brightness = 3,
	})

	local light = Instance.new("PointLight")
	light.Color = if onFire then FIRE_LIGHT elseif icy then ICE_LIGHT else LIGHT_COLOR
	light.Range = 18
	light.Brightness = 10
	light.Parent = center

	local beams: { { beam: Beam, a: Attachment, b: Attachment } } = {}
	for _ = 1, if icy then 0 else BEAM_COUNT do -- no lightning in ice
		local a, b = attach(0), attach(0)
		local beam = Instance.new("Beam")
		beam.Texture = textures.Beam
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.LightEmission = emission
		beam.LightInfluence = 0
		beam.Brightness = 3
		beam.FaceCamera = true
		beam.Segments = 8
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Parent = folder
		table.insert(beams, { beam = beam, a = a, b = b })
	end

	local crystals: { { part: BasePart, angle: number, height: number, radius: number } } = {}
	for i = 1, if icy then 7 else 0 do -- ice crystals circling the body
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(60, 150, 255):Lerp(ICE_LIGHT, rng:NextNumber())
		part.Transparency = 0.1
		local mesh = Instance.new("SpecialMesh") -- stretched into a smooth sliver
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		part.Size = Vector3.new(0.26, rng:NextNumber(1.1, 1.9), 0.26)
		part.Parent = folder
		table.insert(crystals, { part = part, angle = i / 7 * 2 * math.pi, height = feet + rng:NextNumber(0.8, 5.5), radius = rng:NextNumber(2.7, 3.6) })
	end

	local function around(minY: number, maxY: number): Vector3
		local angle, radius = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(1.4, 2.6)
		return Vector3.new(math.cos(angle) * radius, feet + rng:NextNumber(minY, maxY), math.sin(angle) * radius)
	end

	ring:Emit(1)
	sparks:Emit(35)

	local started, elapsed = os.clock(), BEAM_INTERVAL
	local connection = RunService.Heartbeat:Connect(function(dt)
		local flash = 10 * math.exp(-(os.clock() - started) / 0.15)
		local now = os.clock()
		for i, c in crystals do
			local angle = c.angle + now * 1.3
			local offset = Vector3.new(math.cos(angle) * c.radius, c.height + 0.35 * math.sin(now * 2 + i), math.sin(angle) * c.radius)
			c.part.CFrame = CFrame.new(root.Position + offset) * CFrame.Angles(0.25 * math.sin(now + i), now * 2, 0.35)
		end
		light.Brightness = 3 + rng:NextNumber(-0.7, 0.7) + flash
		elapsed += dt
		if elapsed < BEAM_INTERVAL then return end
		elapsed = 0
		for _, item in beams do
			item.beam.Enabled = rng:NextNumber() > 0.3
			item.a.Position = around(0, 2.2)
			item.b.Position = around(2.4, 6)
			item.beam.CurveSize0 = rng:NextNumber(-1, 1)
			item.beam.CurveSize1 = rng:NextNumber(-1, 1)
			local width = rng:NextNumber(0.9, 1.8)
			item.beam.Width0, item.beam.Width1 = width, width
		end
	end)

	local function cleanup()
		folder:Destroy()
		for _, a in attachments do a:Destroy() end
	end

	active[character] = {
		stop = function(instant)
			connection:Disconnect()
			for _, item in beams do item.beam.Enabled = false end
			for _, c in crystals do TweenService:Create(c.part, TweenInfo.new(0.35), { Transparency = 1 }):Play() end
			if instant then
				cleanup()
				return
			end
			for _, e in loops do e.Enabled = false end
			TweenService:Create(light, TweenInfo.new(0.5), { Brightness = 0 }):Play()
			task.delay(1.7, cleanup) -- longest particle lifetime
		end,
	}
end

local function stopAura(character: Model)
	local aura = active[character]
	if not aura then return end
	active[character] = nil
	aura.stop(not character:IsDescendantOf(workspace))
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(startAura)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(stopAura)
local function recolor(character: Model) -- dragons or ice switched on or off: restart the aura in the other colour
	if not active[character] then return end
	stopAura(character)
	if CollectionService:HasTag(character, TAG) then startAura(character) end
end
CollectionService:GetInstanceAddedSignal(FIRE_TAG):Connect(recolor)
CollectionService:GetInstanceRemovedSignal(FIRE_TAG):Connect(recolor)
CollectionService:GetInstanceAddedSignal(ICE_TAG):Connect(recolor)
CollectionService:GetInstanceRemovedSignal(ICE_TAG):Connect(recolor)
for _, character in CollectionService:GetTagged(TAG) do
	task.spawn(startAura, character)
end

-- Toggle: button on screen + key G
local toggle = ReplicatedStorage:WaitForChild("ToggleElectricAura") :: RemoteEvent
local gui = Instance.new("ScreenGui")
gui.Name = "AuraGui"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(1, 0.5)
button.Position = UDim2.new(1, -20, 0.42, 0)
button.Size = UDim2.fromOffset(84, 84)
button.BackgroundColor3 = Color3.fromRGB(12, 22, 45)
button.BackgroundTransparency = 0.2
button.Text = "АУРА"
button.TextColor3 = Color3.fromRGB(190, 225, 255)
button.TextSize = 20
button.Font = Enum.Font.GothamBold
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button
local stroke = Instance.new("UIStroke")
stroke.Color = LIGHT_COLOR
stroke.Thickness = 3
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

button.Activated:Connect(function() toggle:FireServer() end)
ContextActionService:BindAction("ToggleElectricAura", function(_, state)
	if state == Enum.UserInputState.Begin then toggle:FireServer() end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.G)
