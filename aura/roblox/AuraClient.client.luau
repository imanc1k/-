-- Every character has its own aura. It comes on by itself when the character is picked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any

local FIRE_TAG, ICE_TAG, ATOM_TAG = "DragonArms", "IceMode", "AtomMode"
type Style = {
	shell: string, sigil: string?, spark: string, ring: string, fps: number, width: number, height: number,
	light: Color3, ribbon: { Color3 }, sparks: { [string]: any },
}
local STYLES: { [string]: Style } = {
	[FIRE_TAG] = {
		shell = "rbxassetid://__SHELLFIRE__", sigil = "rbxassetid://__SIGILFIRE__", spark = "rbxassetid://__FIRESPARK__", ring = "rbxassetid://__FIRERING__",
		fps = 17, width = 9.6, height = 10.8, light = Color3.fromRGB(255, 125, 40), ribbon = { Color3.fromRGB(255, 200, 80), Color3.fromRGB(225, 45, 5) },
		sparks = { Rate = 26, Size = NumberSequence.new(0.55, 0.1), Speed = NumberRange.new(5, 11), Acceleration = Vector3.new(0, 6, 0) },
	},
	[ICE_TAG] = { -- the floor picture belongs to the ice mode itself
		shell = "rbxassetid://__SHELLICE__", spark = "rbxassetid://__ICEFLAKE__", ring = "rbxassetid://__FROSTRING__",
		fps = 7, width = 9, height = 10, light = Color3.fromRGB(150, 220, 255), ribbon = { Color3.fromRGB(235, 250, 255), Color3.fromRGB(90, 175, 255) },
		sparks = { Rate = 12, Size = NumberSequence.new(0.75, 0.2), Speed = NumberRange.new(2, 5), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120) },
	},
	[ATOM_TAG] = {
		shell = "rbxassetid://__SHELLATOM__", sigil = "rbxassetid://__SIGILATOM__", spark = "rbxassetid://__ATOMSPARK__", ring = "rbxassetid://__ATOMRING__",
		fps = 15, width = 9.6, height = 10.8, light = Color3.fromRGB(185, 90, 255), ribbon = { Color3.fromRGB(245, 215, 255), Color3.fromRGB(125, 40, 250) },
		sparks = { Rate = 22, Size = NumberSequence.new(0.5, 0.1), Speed = NumberRange.new(4, 9) },
	},
}
local LANCE = { Lance_0 = Color3.fromRGB(9, 38, 104), Lance_1 = Color3.fromRGB(18, 72, 140), Lance_2 = Color3.fromRGB(52, 112, 158) } -- dark, because neon shines about twice as bright as its colour
local CELL = 256 -- the bodies are 4x4 flipbooks of 16 looping frames

local rng = Random.new()

local function ghost(size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = parent
	return part
end

-- A glowing picture on one face of an invisible part.
local function screen(part: Part, face: Enum.NormalId, pixels: number, brightness: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(pixels, pixels)
	gui.LightInfluence = 0
	gui.Brightness = brightness
	gui.Parent = part
	return gui
end

local function picture(id: string, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = id
	label.ImageTransparency = 1
	label.Parent = parent
	return label
end

type Card = { part: Part, a: ImageLabel, b: ImageLabel, offset: number, alpha: number, width: number, height: number, side: number }
type Aura = { stop: (instant: boolean) -> () }
local active: { [Model]: Aura } = {}

local function startAura(character: Model, tag: string)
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

	local style = STYLES[tag]
	local feet = -(root.Size.Y / 2 + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight))
	local folder = Instance.new("Folder")
	folder.Name = "AuraFX"
	folder.Parent = workspace -- not in the character: its outline would go around these parts too

	-- Body of the aura: upright cards behind and (faintly) in front of the character that turn to the camera.
	local function card(offset: number, alpha: number, scale: number, side: number?): Card
		local part = ghost(Vector3.new(style.width * scale, style.height * scale, 0.05), folder)
		local gui = screen(part, Enum.NormalId.Front, CELL, 1.35)
		local a, b = picture(style.shell, gui), picture(style.shell, gui)
		a.ImageRectSize, b.ImageRectSize = Vector2.new(CELL, CELL), Vector2.new(CELL, CELL)
		return { part = part, a = a, b = b, offset = offset, alpha = alpha, width = style.width * scale, height = style.height * scale, side = side or 0 }
	end
	-- Fire burns low at both sides: the way ahead above the head stays free to look at.
	local cards = if tag == FIRE_TAG then { card(-1.2, 0.95, 0.45, -2), card(-1.4, 0.95, 0.5, 2) } else { card(-1.3, 0.95, 1), card(1.5, 0.2, 0.86) }

	local sigil: Part?, sigilImage: ImageLabel? = nil, nil
	if style.sigil then
		local part = ghost(Vector3.new(11, 0.05, 11), folder)
		sigil, sigilImage = part, picture(style.sigil, screen(part, Enum.NormalId.Top, 512, 1.4))
	end

	-- Coloured rim, so the character is not a black shape in front of the light.
	local rim = Instance.new("Highlight")
	rim.FillColor = style.light
	rim.OutlineColor = style.ribbon[1]
	rim.FillTransparency = 1
	rim.OutlineTransparency = 1
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Adornee = character
	rim.Parent = folder
	TweenService:Create(rim, TweenInfo.new(0.4), { FillTransparency = 0.77, OutlineTransparency = 0.15 }):Play()

	local base = ghost(Vector3.new(4, 0.2, 4), folder)
	local function emitter(props: { [string]: any }): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.LightEmission = 0.8
		e.LightInfluence = 0
		e.Brightness = 2.5
		for key, value in props do
			(e :: any)[key] = value
		end
		e.Parent = base
		return e
	end
	local sparks = emitter({
		Texture = style.spark, EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.6, 1.3), SpreadAngle = Vector2.new(14, 14),
		Transparency = NumberSequence.new(0, 1),
	})
	for key, value in style.sparks do
		(sparks :: any)[key] = value
	end
	local ring = emitter({
		Texture = style.ring, Enabled = false, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(0.55),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(2, 17), Transparency = NumberSequence.new(0, 1),
	})

	local edge: Part? = nil
	if tag == FIRE_TAG then -- small flames run round the edge of the circle
		local border = emitter({
			Texture = "rbxassetid://__DRAGONFIRE__", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(20, 28), FlipbookStartRandom = true,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 85, 30)), LightEmission = 0.15, Brightness = 1.7,
			Rate = 15, Lifetime = NumberRange.new(0.5, 0.85), Speed = NumberRange.new(0.2, 0.8), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 3, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(1, 0.15) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		})
		local ground = ghost(Vector3.new(8.6, 0.3, 8.6), folder)
		edge = ground
		border.Shape, border.ShapeStyle = Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Surface
		border.Parent = ground
	end

	local light = Instance.new("PointLight") -- hangs above the head: lights the character, not only the floor
	light.Color = style.light
	light.Range = 18
	light.Brightness = 0
	light.Parent = ghost(Vector3.one * 0.2, folder)

	-- Ribbons that climb around the body.
	local winds: { Part } = {}
	for _ = 1, if tag == ATOM_TAG then 0 else 2 do -- the atom has electrons there
		local part = ghost(Vector3.one * 0.2, folder)
		part.CFrame = root.CFrame
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, 0.28, 0), Vector3.new(0, -0.28, 0)
		a.Parent, b.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Texture, trail.TextureMode, trail.Brightness = "rbxassetid://__GLOWWHITE__", Enum.TextureMode.Stretch, 1.6 -- soft edges
		trail.Lifetime = 0.55
		trail.Color = ColorSequence.new(style.ribbon[1], style.ribbon[2])
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.LightEmission = 0.6
		trail.LightInfluence = 0
		trail.FaceCamera = true
		trail.Parent = part
		table.insert(winds, part)
	end

	-- Ice also grows a crown of spikes out of the floor.
	type Crystal = { pieces: { { part: BasePart, offset: CFrame, size: Vector3 } }, place: CFrame, length: number, delay: number, grown: number }
	local crystals: { Crystal } = {}
	if tag == ICE_TAG then
		local lance = ReplicatedStorage:WaitForChild("IceLance")
		for i = 1, 8 do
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
				part.Color = LANCE[source.Name] or style.light
				part.Transparency = 0.06
				part.Parent = folder
				table.insert(pieces, { part = part, offset = source.CFrame, size = source.Size })
			end
			-- the model's tip points down, so the last turn puts it upright
			local place = CFrame.Angles(0, i / 8 * 2 * math.pi + rng:NextNumber(-0.15, 0.15), 0) * CFrame.new(0, 0, rng:NextNumber(3, 3.6))
				* CFrame.Angles(rng:NextNumber(0.4, 0.75), 0, 0) * CFrame.Angles(math.pi, 0, 0)
			table.insert(crystals, { pieces = pieces, place = place, length = if i % 2 == 0 then rng:NextNumber(1.7, 2.3) else rng:NextNumber(2.8, 3.6), delay = i * 0.03, grown = 0 })
		end
	end

	local started = os.clock()
	local fading: number? = nil
	local lean = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt: number)
		if not root:IsDescendantOf(workspace) then -- the body is gone: nothing may stay behind on the floor
			connection:Disconnect()
			folder:Destroy()
			return
		end
		local now = os.clock()
		local age = now - started
		local grow = math.clamp(age / 0.35, 0, 1)
		grow = 1 - (1 - grow) ^ 3
		local overshoot = 1 + 0.25 * math.sin(math.min(age / 0.5, 1) * math.pi) -- flares up, then settles
		local visible = grow * (if fading then math.clamp(1 - (now - fading) / 0.35, 0, 1) else 1)
		local floor = root.Position + Vector3.new(0, feet, 0)
		base.CFrame = CFrame.new(floor + Vector3.new(0, 0.2, 0))
		if edge then edge.CFrame = base.CFrame end
		light.Brightness = visible * (0.55 + 0.12 * math.sin(now * 11) * math.sin(now * 7) + 0.8 * math.exp(-age / 0.2))
		local holder = light.Parent :: Part
		holder.CFrame = CFrame.new(floor + Vector3.new(0, 7.5, 0))

		local camera = workspace.CurrentCamera
		if camera then
			local toCamera = (camera.CFrame.Position - root.Position) * Vector3.new(1, 0, 1)
			if toCamera.Magnitude > 0.1 then
				local facing = toCamera.Unit
				-- running: the top of the flame is left behind
				local side = root.AssemblyLinearVelocity:Dot(facing:Cross(Vector3.yAxis)) / 16
				lean += (math.clamp(side, -1.3, 1.3) * 0.3 - lean) * math.min(dt * 6, 1)
				-- seen from above, the back card leans away so the flame keeps its height on the screen
				local above = math.atan2(camera.CFrame.Position.Y - root.Position.Y, toCamera.Magnitude)
				local tilt = math.clamp(above, 0, 1.2) * 0.65
				local frame = age * style.fps
				local index, blend = math.floor(frame) % 16, frame % 1
				local following = (index + 1) % 16
				for i, c in cards do
					local height = c.height * grow * overshoot * (1 + 0.025 * math.sin(now * 5 + i))
					c.part.Size = Vector3.new(c.width * (0.6 + 0.4 * grow), math.max(height, 0.1), 0.05)
					c.part.CFrame = CFrame.lookAlong(floor + facing * c.offset + facing:Cross(Vector3.yAxis) * c.side - Vector3.new(0, 0.15, 0), facing) * CFrame.Angles(if i == 1 then tilt else 0, 0, 0) * CFrame.Angles(0, 0, lean) * CFrame.new(0, height / 2, 0)
					c.a.ImageRectOffset = Vector2.new(index % 4, index // 4) * CELL
					c.b.ImageRectOffset = Vector2.new(following % 4, following // 4) * CELL
					local alpha = c.alpha * visible
					c.a.ImageTransparency = 1 - alpha * (1 - blend * blend)
					c.b.ImageTransparency = 1 - alpha * (1 - (1 - blend) ^ 2)
				end
			end
		end
		if sigil and sigilImage then
			sigil.Size = Vector3.new(11 * grow + 0.1, 0.05, 11 * grow + 0.1)
			sigil.CFrame = CFrame.new(floor + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, now * 0.9, 0)
			sigilImage.ImageTransparency = 1 - 0.85 * visible
		end
		for i, wind in winds do
			local angle = now * 6.5 + i * math.pi
			local rise = 3.2 + 2.9 * math.sin(now * 1.6 + i * 2.2)
			local radius = 2.9 - 0.18 * rise
			wind.CFrame = CFrame.new(floor + Vector3.new(math.cos(angle) * radius, rise, math.sin(angle) * radius))
		end
		for _, c in crystals do
			local size = math.clamp((age - c.delay) / 0.3, 0.02, 1)
			size = 1 - (1 - size) ^ 3
			local length = c.length * size
			local cf = CFrame.new(floor) * c.place * CFrame.new(0, -0.3 * length, 0) -- the blunt end stays in the floor
			for _, p in c.pieces do
				if c.grown ~= size then p.part.Size = p.size * length end
				p.part.CFrame = cf * (p.offset.Rotation + p.offset.Position * length)
			end
			c.grown = size
		end
	end)
	base.CFrame = CFrame.new(root.Position + Vector3.new(0, feet + 0.2, 0))
	ring:Emit(1)
	sparks:Emit(30)

	active[character] = {
		stop = function(instant)
			if instant then
				connection:Disconnect()
				folder:Destroy()
				return
			end
			fading = os.clock()
			sparks.Enabled = false
			local small = edge and edge:FindFirstChildOfClass("ParticleEmitter")
			if small then small.Enabled = false end
			TweenService:Create(rim, TweenInfo.new(0.35), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
			for _, c in crystals do
				for _, p in c.pieces do TweenService:Create(p.part, TweenInfo.new(0.35), { Transparency = 1 }):Play() end
			end
			for _, wind in winds do
				local trail = wind:FindFirstChildOfClass("Trail")
				if trail then trail.Enabled = false end
			end
			task.delay(1.4, function() -- longest particle lifetime
				connection:Disconnect()
				folder:Destroy()
			end)
		end,
	}
end

local function stopAura(character: Model)
	local aura = active[character]
	if not aura then return end
	active[character] = nil
	aura.stop(not character:IsDescendantOf(workspace))
end

do -- load the pictures early, so the first aura does not start empty
	local list: { Instance } = {}
	for _, style in STYLES do
		for _, id in { style.shell, style.sigil or style.ring } do
			local d = Instance.new("Decal")
			d.Texture = id
			table.insert(list, d)
		end
	end
	task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end

-- Seconds from picking a character to its aura: it bursts out at the peak of the entrance.
local DELAY = { [FIRE_TAG] = 0.8, [ICE_TAG] = Moves.ICE_LAND, [ATOM_TAG] = Moves.ATOM_BURST }
local shown: { [Model]: string } = {}
local function sync(character: Model, instant: boolean)
	local want: string? = nil
	if character:IsDescendantOf(workspace) then -- a removed body keeps its tags
		for tag in DELAY do
			if CollectionService:HasTag(character, tag) then want = tag end
		end
	end
	if shown[character] == want then return end
	shown[character] = want :: any
	stopAura(character)
	if not want then return end
	if not instant then task.wait(DELAY[want]) end
	if shown[character] == want then startAura(character, want) end -- unless another one was picked meanwhile
end
for tag in DELAY do
	-- deferred, so that swapping characters (one tag off, another on) counts as one change
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(character) task.defer(sync, character, false) end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(character) task.defer(sync, character, false) end)
	for _, character in CollectionService:GetTagged(tag) do task.spawn(sync, character, true) end
end
