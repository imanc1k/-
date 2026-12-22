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
local ICE_TEXTURES = { -- ice has no flames or lightning: spikes, blizzard and floating shards instead
	Haze = "rbxassetid://__FROSTHAZE__",
	Spark = "rbxassetid://__ICEFLAKE__",
	Ring = "rbxassetid://__FROSTRING__",
}
local ATOM_TEXTURES = {
	Energy = "rbxassetid://__ATOMENERGY__",
	Beam = "rbxassetid://__ATOMBEAM__",
	Haze = "rbxassetid://__ATOMHAZE__",
	Spark = "rbxassetid://__ATOMSPARK__",
	Ring = "rbxassetid://__ATOMRING__",
}
local ICE_TAG, ICE_LIGHT = "IceMode", Color3.fromRGB(205, 240, 255)
local ATOM_TAG, ATOM_LIGHT = "AtomMode", Color3.fromRGB(185, 80, 255)
local LANCE = { Lance_0 = Color3.fromRGB(70, 150, 235), Lance_1 = Color3.fromRGB(150, 215, 250), Lance_2 = Color3.fromRGB(225, 246, 255) }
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
	local icy = CollectionService:HasTag(character, ICE_TAG)
	local atomic = CollectionService:HasTag(character, ATOM_TAG)
	local textures: { [string]: string } = if onFire then FIRE_TEXTURES elseif icy then ICE_TEXTURES elseif atomic then ATOM_TEXTURES else TEXTURES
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
	if not icy then
		energy(6, 0, -1.5) -- behind the body
		energy(3, if onFire then 0.8 else 0.45, 1.5) -- faint layer in front
	end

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
	light.Color = if onFire then FIRE_LIGHT elseif icy then ICE_LIGHT elseif atomic then ATOM_LIGHT else LIGHT_COLOR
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

	-- Ice: a crown of spikes grows out of the floor, shards float around, ribbons of wind race around the body.
	local crystals: { { pieces: { { part: BasePart, offset: CFrame, size: Vector3 } }, place: CFrame, length: number, floats: boolean, delay: number, grown: number } } = {}
	local winds: { Part } = {}
	if icy then
		local lance = ReplicatedStorage:WaitForChild("IceLance")
		for i = 1, 14 do
			local floats = i > 9
			local n = if floats then i - 9 else i
			local angle = n / (if floats then 5 else 9) * 2 * math.pi + rng:NextNumber(-0.15, 0.15)
			local pieces = {}
			for _, source in lance:GetChildren() do
				if not source:IsA("BasePart") then continue end
				local part = source:Clone()
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				part.Material = Enum.Material.Neon
				part.Color = LANCE[source.Name] or ICE_LIGHT
				part.Transparency = 0.08
				part.Parent = folder
				table.insert(pieces, { part = part, offset = source.CFrame, size = source.Size })
			end
			-- the model's tip points down, so the last turn puts it upright
			local place = CFrame.Angles(0, angle, 0)
				* CFrame.new(0, if floats then 1.6 + n * 0.75 else 0, if floats then 3.3 else rng:NextNumber(2.9, 3.6))
				* CFrame.Angles(if floats then 0 else rng:NextNumber(0.35, 0.7), 0, 0) * CFrame.Angles(math.pi, 0, 0)
			table.insert(crystals, { pieces = pieces, place = place, length = if floats then 1.5 else rng:NextNumber(2.4, 4.4), floats = floats, delay = i * 0.025, grown = 0 })
		end
		for _ = 1, 4 do
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Transparency = 1
			part.Size = Vector3.one * 0.2
			part.CFrame = root.CFrame
			part.Parent = folder
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position = Vector3.new(0, 0.17, 0), Vector3.new(0, -0.17, 0)
			a.Parent, b.Parent = part, part
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a, b
			trail.Lifetime = 0.6
			trail.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 220, 255))
			trail.Transparency = NumberSequence.new(0.35, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.LightEmission = 0.5
			trail.LightInfluence = 0
			trail.FaceCamera = true
			trail.Parent = part
			table.insert(winds, part)
		end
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
		local age = now - started
		local floor = CFrame.new(root.Position + Vector3.new(0, feet, 0))
		for i, c in crystals do
			local grow = math.clamp((age - c.delay) / 0.3, 0.02, 1)
			grow = 1 - (1 - grow) ^ 3
			local length = c.length * grow
			local base = if c.floats
				then floor * CFrame.Angles(0, now * 1.4, 0) * CFrame.new(0, 0.3 * math.sin(now * 2 + i), 0) * c.place
				else floor * c.place * CFrame.new(0, -0.3 * length, 0) -- the blunt end stays in the floor
			for _, p in c.pieces do
				if c.grown ~= grow then p.part.Size = p.size * length end
				p.part.CFrame = base * (p.offset.Rotation + p.offset.Position * length)
			end
			c.grown = grow
		end
		for i, wind in winds do
			local angle = now * 6 + i * math.pi / 2
			local radius = 2.5 + 0.5 * math.sin(now * 1.7 + i)
			wind.CFrame = floor + Vector3.new(math.cos(angle) * radius, 3.1 + 2.7 * math.sin(now * 1.2 + i * 1.9), math.sin(angle) * radius)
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
			for _, c in crystals do
				for _, p in c.pieces do TweenService:Create(p.part, TweenInfo.new(0.35), { Transparency = 1 }):Play() end
			end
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
local function recolor(character: Model) -- another character picked: restart the aura in the other colour
	if not active[character] then return end
	stopAura(character)
	if CollectionService:HasTag(character, TAG) then startAura(character) end
end
for _, tag in { FIRE_TAG, ICE_TAG, ATOM_TAG } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(recolor)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(recolor)
end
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
