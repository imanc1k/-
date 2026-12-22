-- Ice mode: orbs at the hands, swirling clouds under and above the player, snow. Client-side visuals only.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ID = {
	Orb = "rbxassetid://__ICEORB__",
	Spark = "rbxassetid://__ICESPARK__",
	Flare = "rbxassetid://__ICEFLARE__",
	Floor = "rbxassetid://__ICEFLOOR__",
	Frost = "rbxassetid://__ICEFROST__",
	Flake = "rbxassetid://__ICEFLAKE__",
	Cloud = "rbxassetid://__ICECLOUD__",
	Shards = "rbxassetid://__RAYSPLASH__",
	Ring = "rbxassetid://__RING__",
	Glow = "rbxassetid://__GLOWWHITE__",
}
local CYAN, DEEP = Color3.fromRGB(120, 220, 255), Color3.fromRGB(45, 110, 255)
local ORB_SIZE, FLOOR_SIZE = 3.1, 17

local Ice = {}
local rng = Random.new()

local function anchor(cf: CFrame, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.CFrame = cf
	part.Parent = parent
	return part
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 0.6
	e.LightInfluence = 0
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

local function burst(parent: Instance, count: number, props: { [string]: any })
	props.Enabled = false
	emitter(parent, props):Emit(count)
end

local function image(parent: Instance, id: string, transparency: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = id
	label.ImageTransparency = transparency
	label.Parent = parent
	return label
end

-- A glowing picture lying on the floor.
local function plate(parent: Instance, id: string, size: number, brightness: number): (Part, ImageLabel)
	local part = anchor(CFrame.new(), Vector3.new(size, 0.05, size), parent)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.LightInfluence = 0
	gui.Brightness = brightness
	gui.Parent = part
	return part, image(gui, id, 0)
end

type Orb = { core: Part, hand: BasePart, r6: boolean, side: number, gui: BillboardGui, spark: ImageLabel }
type State = {
	root: BasePart, folder: Folder, orbs: { Orb }, floor: Part, floorImage: ImageLabel, low: Part, high: Part,
	emitters: { ParticleEmitter }, lights: { PointLight }, start: number, settled: boolean, params: RaycastParams, ground: number,
}
local active: { [Model]: State } = {}

local function settle(state: State) -- clouds, floor and snow appear with the landing
	if state.settled then return end
	state.settled = true
	for _, e in state.emitters do e.Enabled = true end
	TweenService:Create(state.floorImage, TweenInfo.new(0.5), { ImageTransparency = 0.1 }):Play()
end

function Ice.start(character: Model, instant: boolean)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if active[character] or not root then return end
	local folder = Instance.new("Folder")
	folder.Name = "IceMode"
	folder.Parent = workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local floor, floorImage = plate(folder, ID.Floor, FLOOR_SIZE, 1.6)
	floorImage.ImageTransparency = 1
	local low = anchor(root.CFrame, Vector3.new(11, 0.4, 11), folder)
	local high = anchor(root.CFrame, Vector3.new(10, 0.8, 6), folder)
	local cloud = {
		Texture = ID.Cloud, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		FlipbookFramerate = NumberRange.new(0), LockedToPart = true, Enabled = false, Speed = NumberRange.new(0.1, 0.5), SpreadAngle = Vector2.new(180, 180),
		RotSpeed = NumberRange.new(-8, 8), LightEmission = 0.15,
	}
	local function clouds(parent: Part, extra: { [string]: any }): ParticleEmitter
		local props = table.clone(cloud) :: { [string]: any }
		for key, value in extra do props[key] = value end
		return emitter(parent, props)
	end
	local soft = function(peak: number)
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, peak), NumberSequenceKeypoint.new(0.7, peak), NumberSequenceKeypoint.new(1, 1) })
	end
	local emitters = {
		clouds(low, { Rate = 9, Lifetime = NumberRange.new(2, 3), Size = NumberSequence.new(4, 5.5), Transparency = soft(0.45), Color = ColorSequence.new(Color3.fromRGB(120, 165, 255)) }),
		clouds(high, { Rate = 6, Lifetime = NumberRange.new(2.5, 3.5), Size = NumberSequence.new(4.5, 6), Transparency = soft(0.3), Color = ColorSequence.new(Color3.fromRGB(215, 230, 245)) }),
		emitter(high, { -- snow
			Texture = ID.Flake, Enabled = false, Rate = 5, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(2, 3.5), EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(25, 25), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-70, 70), Size = NumberSequence.new(0.7, 0.4),
			Transparency = soft(0), Brightness = 2,
		}),
		emitter(low, { -- glitter rising from the floor
			Texture = ID.Spark, Enabled = false, Rate = 9, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(1, 3), EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new(0.7, 0), Brightness = 2,
		}),
	}

	local orbs: { Orb }, lights: { PointLight } = {}, {}
	for side, names in { [1] = { "RightHand", "Right Arm" }, [-1] = { "LeftHand", "Left Arm" } } do
		local hand = character:FindFirstChild(names[1]) or character:FindFirstChild(names[2])
		if not hand or not hand:IsA("BasePart") then continue end
		local core = anchor(hand.CFrame, Vector3.one * 0.2, folder)
		local gui = Instance.new("BillboardGui")
		gui.Adornee = core
		gui.Size = UDim2.fromScale(0, 0)
		gui.LightInfluence = 0
		gui.Brightness = 1.8
		gui.Parent = core
		image(gui, ID.Orb, 0)
		local spark = image(gui, ID.Spark, 0.1)
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(0.5, 0.5)
		spark.Size = UDim2.fromScale(0.6, 0.6)
		local light = Instance.new("PointLight")
		light.Color = CYAN
		light.Range = 13
		light.Brightness = 1.6
		light.Parent = core
		table.insert(lights, light)
		table.insert(emitters, emitter(core, { -- cold blue flames licking off the orb
			Texture = ID.Glow, Enabled = false, Color = ColorSequence.new(CYAN, DEEP), Rate = 14, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 5, 0), Size = NumberSequence.new(1.1, 0), Transparency = NumberSequence.new(0.5, 1), ZOffset = -1.5,
		}))
		table.insert(orbs, { core = core, hand = hand, r6 = hand.Name == names[2], side = side, gui = gui, spark = spark })
	end

	local state: State = {
		root = root, folder = folder, orbs = orbs, floor = floor, floorImage = floorImage, low = low, high = high, emitters = emitters,
		lights = lights, start = if instant then -10 else os.clock(), settled = false, params = params, ground = root.Position.Y - 3,
	}
	active[character] = state
	if instant then settle(state) end
end

function Ice.stop(character: Model)
	local state = active[character]
	if not state then return end
	active[character] = nil
	for _, e in state.emitters do e.Enabled = false end
	for _, light in state.lights do TweenService:Create(light, TweenInfo.new(0.4), { Brightness = 0 }):Play() end
	TweenService:Create(state.floorImage, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play()
	for _, orb in state.orbs do -- the orbs shatter
		TweenService:Create(orb.gui, TweenInfo.new(0.18), { Size = UDim2.fromScale(0, 0) }):Play()
		burst(orb.core, 10, {
			Texture = ID.Spark, Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(5, 14), SpreadAngle = Vector2.new(180, 180),
			Drag = 3, Size = NumberSequence.new(1, 0), Brightness = 2,
		})
	end
	Debris:AddItem(state.folder, 3.5)
end

function Ice.isOn(character: Model?): boolean
	return character ~= nil and active[character] ~= nil
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for character, state in active do
		if not character:IsDescendantOf(workspace) then
			Ice.stop(character)
			continue
		end
		local position = state.root.Position
		local hit = workspace:Raycast(position, Vector3.new(0, -30, 0), state.params)
		if hit then state.ground = hit.Position.Y end
		local below = Vector3.new(position.X, state.ground, position.Z)
		state.floor.CFrame = CFrame.new(below + Vector3.new(0, 0.09, 0)) * CFrame.Angles(0, now * 0.7, 0)
		state.low.CFrame = CFrame.new(below + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, now * 0.25, 0)
		state.high.CFrame = CFrame.new(position + Vector3.new(0, 8.5, 0))
		local age = now - state.start - 0.5 -- orbs grow during the flip
		local grow = math.clamp(age / 0.35, 0, 1)
		for _, orb in state.orbs do
			local cf = orb.hand.CFrame
			orb.core.CFrame = CFrame.new(cf.Position - cf.UpVector * (if orb.r6 then 1.9 else 1.1))
			local size = ORB_SIZE * (1 - (1 - grow) ^ 3) * (1 + 0.04 * math.sin(now * 4 + orb.side))
			orb.gui.Size = UDim2.fromScale(size, size)
			orb.spark.Rotation = now * 25 * orb.side
			orb.spark.ImageTransparency = 0.25 + 0.25 * math.sin(now * 6 + orb.side * 2)
		end
	end
end)

-- Entrance ---------------------------------------------------------------------
function Ice.flare(root: BasePart) -- star of light at take-off
	local part = anchor(CFrame.new(root.Position), Vector3.one * 0.2, workspace)
	Debris:AddItem(part, 1.5)
	burst(part, 1, {
		Texture = ID.Flare, Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0), Brightness = 2.5, ZOffset = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(0.25, 17), NumberSequenceKeypoint.new(1, 9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0), NumberSequenceKeypoint.new(1, 1) }),
	})
	burst(part, 26, {
		Texture = ID.Spark, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(6, 20), SpreadAngle = Vector2.new(180, 180),
		Drag = 3, Size = NumberSequence.new(1.1, 0), Brightness = 2,
	})
end

function Ice.land(character: Model) -- frost, shock ring, shards
	local state = active[character]
	if not state then return end
	settle(state)
	local ground = Vector3.new(state.root.Position.X, state.ground, state.root.Position.Z)

	local frost, label = plate(workspace, ID.Frost, 6, 1.8)
	frost.CFrame = CFrame.new(ground + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	TweenService:Create(frost, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(26, 0.05, 26) }):Play()
	task.delay(2.2, function() TweenService:Create(label, TweenInfo.new(1.3), { ImageTransparency = 1 }):Play() end)
	Debris:AddItem(frost, 3.8)

	local base = anchor(CFrame.new(ground + Vector3.new(0, 0.4, 0)), Vector3.one * 0.2, workspace)
	Debris:AddItem(base, 3)
	burst(base, 2, {
		Texture = ID.Ring, LightEmission = 1, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(0.35, 0.55),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(3, 26), Transparency = NumberSequence.new(0, 1), Brightness = 3,
	})
	burst(base, 16, {
		Texture = ID.Cloud, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, LightEmission = 0.15,
		Color = ColorSequence.new(Color3.fromRGB(150, 190, 255)), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(12, 24), SpreadAngle = Vector2.new(180, 8),
		EmissionDirection = Enum.NormalId.Front, Drag = 4, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(2.5, 6), Transparency = NumberSequence.new(0.4, 1),
	})
	burst(base, 12, {
		Texture = ID.Flake, Lifetime = NumberRange.new(0.9, 1.8), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(55, 55), Drag = 2.5,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new(1.5, 0.3), Brightness = 2,
	})
	for _ = 1, 14 do -- lumps of ice
		local angle, size = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(0.3, 0.9)
		local lump = anchor(CFrame.new(ground + Vector3.new(0, 0.8, 0)) * CFrame.Angles(angle, angle * 2, 0), Vector3.new(size * 1.4, size, size), workspace)
		lump.Transparency = 0.15
		lump.Material = Enum.Material.Neon
		lump.Color = DEEP:Lerp(CYAN, rng:NextNumber(0.2, 0.9))
		lump.Anchored = false
		lump.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * rng:NextNumber(10, 24), rng:NextNumber(20, 42), math.sin(angle) * rng:NextNumber(10, 24))
		lump.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12))
		Debris:AddItem(lump, 1.3)
	end
end

-- Punches in ice mode: crystals burst out of the floor in front of the player.
-- { ahead, aside, delay, size } of every spike that breaks out of the floor
local LINES = {
	{ { 5, 0.6, 0, 4.6 }, { 8.5, 0, 0.05, 5.2 }, { 12.5, -0.6, 0.1, 5.8 } },
	{ { 5, -0.6, 0, 4.6 }, { 8.5, 0, 0.05, 5.2 }, { 12.5, 0.6, 0.1, 5.8 } },
	{ { 4.5, 0, 0, 5.4 }, { 8, 0, 0.05, 6.4 }, { 11.5, 0, 0.1, 7.4 }, { 15.5, 0, 0.15, 8.4 } },
	{ { 4.5, 0, 0, 6 }, { 8, 3, 0.05, 6 }, { 8, -3, 0.05, 6 }, { 10, 0, 0.08, 8 }, { 13, 6, 0.12, 7 }, { 13, -6, 0.12, 7 }, { 16.5, 0, 0.16, 10 }, { 17, 8, 0.18, 7.5 }, { 17, -8, 0.18, 7.5 } },
}
function Ice.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return end
	look = look.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if root.Parent then { root.Parent } else {}
	-- a line of ice runs ahead of the blow; the slam sends out three
	local side = Vector3.new(-look.Z, 0, look.X)
	local list = LINES[index]
	local from = root.Position
	for _, spike in list do
		task.delay(spike[3], function()
			local spot = from + look * spike[1] + side * spike[2]
			local floor = workspace:Raycast(spot + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), params)
			if not floor then return end
			local size = spike[4]
			local part = anchor(CFrame.new(floor.Position + Vector3.new(0, size * 0.38, 0)), Vector3.one * 0.2, workspace)
			Debris:AddItem(part, 1.5)
			burst(part, 1, {
				Texture = ID.Shards, LightEmission = 0.3, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
				Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.6), Speed = NumberRange.new(0), Size = NumberSequence.new(size),
				Rotation = NumberRange.new(-8, 8), Brightness = 1.5,
			})
			burst(part, if index == 4 then 3 else 4, {
				Texture = ID.Flake, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(5, 14), SpreadAngle = Vector2.new(60, 60), Drag = 2,
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new(0.9, 0.2), Brightness = 2,
			})
		end)
	end
end

task.spawn(function()
	local list: { Instance } = {}
	for _, id in ID do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

return Ice
