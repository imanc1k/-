-- Rain in the two modes: burning meteors (dragon) and ice lances (ice). Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local lance = ReplicatedStorage:WaitForChild("IceLance")

local ID = {
	Fire = "rbxassetid://__DRAGONFIRE__",
	Crack = "rbxassetid://__FIRECRACK__",
	Frost = "rbxassetid://__ICEFROST__",
	Flake = "rbxassetid://__ICEFLAKE__",
	Shards = "rbxassetid://__RAYSPLASH__",
	Ring = "rbxassetid://__RINGWHITE__",
	Glow = "rbxassetid://__GLOWWHITE__",
	Dust = "rbxassetid://__DUST__",
}
local EMBER, FLAME, DARK = Color3.fromRGB(255, 190, 70), Color3.fromRGB(255, 95, 20), Color3.fromRGB(190, 26, 3)
local PALE, CYAN, DEEP = Color3.fromRGB(205, 242, 255), Color3.fromRGB(110, 200, 255), Color3.fromRGB(45, 130, 245)
local LANCE = { Lance_0 = Color3.fromRGB(20, 75, 170), Lance_1 = Color3.fromRGB(45, 130, 205), Lance_2 = Color3.fromRGB(105, 180, 225) } -- neon: brighter ones glow white
local rng = Random.new()
local Rain = {}

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- What both kinds share when they land: a mark on the floor, a ring, a flash of light and flying lumps.
local function land(ground: Vector3, scale: number, mark: string, colors: { Color3 }, lumps: number): BasePart
	local plate = FX.anchor(CFrame.new(ground + Vector3.new(0, rng:NextNumber(0.05, 0.12), 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(3 * scale, 0.05, 3 * scale), 2.8)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = mark
	decal.Color3 = Color3.new(2, 2, 2)
	decal.Parent = plate
	tween(plate, 0.14, { Size = Vector3.new(12 * scale, 0.05, 12 * scale) })
	task.delay(1.5, function() tween(decal, 1.1, { Transparency = 1 }) end)

	local base = FX.anchor(CFrame.new(ground + Vector3.new(0, 0.4, 0)), Vector3.one * 0.2, 2.2)
	FX.burst(base, 1, {
		Texture = ID.Ring, Color = ColorSequence.new(colors[1], colors[2]), Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0.05), Size = NumberSequence.new(2 * scale, 15 * scale), Transparency = NumberSequence.new(0, 1), Brightness = 2.5,
	})
	local light = Instance.new("PointLight")
	light.Color = colors[2]
	light.Range = math.min(16 * scale, 36)
	light.Brightness = math.min(5 * scale, 7)
	light.Parent = base
	tween(light, 0.45, { Brightness = 0 })
	for i = 1, lumps do
		local angle, size = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(0.3, 0.7) * math.min(scale, 1.8)
		local lump = FX.anchor(CFrame.new(ground + Vector3.new(0, 0.6, 0)) * CFrame.Angles(angle, angle * 2, 0), Vector3.new(size * 1.4, size, size), 1.2)
		lump.Transparency = 0
		lump.Material = Enum.Material.Neon
		lump.Color = colors[1 + i % 3]
		lump.Anchored = false
		lump.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * rng:NextNumber(8, 22), rng:NextNumber(24, 48), math.sin(angle) * rng:NextNumber(8, 22))
		lump.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-15, 15), rng:NextNumber(-15, 15), rng:NextNumber(-15, 15))
	end
	return base
end

local function closing(ground: Vector3, scale: number, time: number, color: Color3) -- ring closing in on the spot
	local spot = FX.anchor(CFrame.new(ground + Vector3.new(0, 0.2, 0)), Vector3.one * 0.2, time + 0.1)
	FX.burst(spot, 1, {
		Texture = ID.Ring, Color = ColorSequence.new(color), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(time),
		Speed = NumberRange.new(0.01), Size = NumberSequence.new(10 * scale, 2 * scale), Transparency = NumberSequence.new(0.8, 0.2), Brightness = 2,
	})
end

local function flames(parent: Instance, count: number, size: number, speed: number)
	FX.burst(parent, count, {
		Texture = ID.Fire, Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 85, 30)), LightEmission = 0.15, Brightness = 1.7,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(22, 30), FlipbookStartRandom = true,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.45, 0.9), Speed = NumberRange.new(speed * 0.4, speed),
		SpreadAngle = Vector2.new(60, 60), Drag = 3, Acceleration = Vector3.new(0, 9, 0), Rotation = NumberRange.new(-20, 20),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 0.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1) }),
	})
end

Rain.land, Rain.closing = land, closing -- also used by AtomFX

-- Fire -------------------------------------------------------------------------
function Rain.fireLanding(ground: Vector3, scale: number)
	local base = land(ground, scale, ID.Crack, { EMBER, FLAME, DARK }, if scale > 2 then 14 else 4)
	flames(base, math.floor(6 * scale), 5.5 * scale, 11 * scale)
	if scale > 2 then -- pillar of fire and a circle of flames where the dragon went in
		for i = 0, 3 do flames(FX.anchor(CFrame.new(ground + Vector3.new(0, 3 + i * 4.5, 0)), Vector3.new(3, 1, 3), 1.3), 3, 15 - i * 2, 3) end
		for i = 1, 10 do
			local angle = i / 10 * 2 * math.pi
			flames(FX.anchor(CFrame.new(ground + Vector3.new(math.cos(angle) * 9, 1.8, math.sin(angle) * 9)), Vector3.one * 0.2, 1.3), 2, 8, 2)
		end
	end
	FX.burst(base, math.floor(10 * scale), {
		Texture = ID.Glow, Color = ColorSequence.new(EMBER, FLAME), Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(12, 34),
		SpreadAngle = Vector2.new(70, 70), Drag = 2, Acceleration = Vector3.new(0, -35, 0), Size = NumberSequence.new(0.7, 0), Brightness = 3,
	})
	FX.burst(base, math.floor(4 * scale), { -- dark smoke makes the fire read
		Texture = ID.Dust, LightEmission = 0, LightInfluence = 0.3, Color = ColorSequence.new(Color3.fromRGB(80, 60, 55)), Lifetime = NumberRange.new(0.9, 1.6),
		Speed = NumberRange.new(5 * scale, 12 * scale), SpreadAngle = Vector2.new(50, 50), Drag = 3, Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(2 * scale, 5 * scale), Transparency = NumberSequence.new(0.5, 1), ZOffset = -1,
	})
	FX.sound(base, "HitSound", math.min(0.35 * scale, 1), rng:NextNumber(0.75, 0.95) / math.max(scale * 0.6, 1))
	if scale > 2 then FX.sound(base, "Thunder", 1, 0.85) end
end

function Rain.uppercut(root: BasePart) -- a column of fire follows the rising punch
	local at = root.Position - Vector3.new(0, 2.9, 0) + root.CFrame.LookVector * 3.5
	Rain.fireLanding(at, 1.15)
	for i = 0, 3 do
		task.delay(i * 0.05, function() flames(FX.anchor(CFrame.new(at + Vector3.new(0, 2 + i * 3, 0)), Vector3.new(2, 1, 2), 1.3), 3, 7.5 - i, 4) end)
	end
end

function Rain.meteor(ground: Vector3, lean: Vector3, scale: number, fall: number)
	closing(ground, scale, fall, FLAME)
	local top = ground + lean * 1.6 + Vector3.new(rng:NextNumber(-4, 4), 38, rng:NextNumber(-4, 4))
	local size = 1.5 * scale
	local rock = FX.anchor(CFrame.lookAt(top, ground), Vector3.one * size, fall + 1)
	rock.Shape = Enum.PartType.Ball
	rock.Material = Enum.Material.Neon
	rock.Color = Color3.fromRGB(252, 158, 28)
	rock.Transparency = 0
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, size * 0.5, 0), Vector3.new(0, -size * 0.5, 0)
	a.Parent, b.Parent = rock, rock
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.FaceCamera = true
	trail.Lifetime = 0.2
	trail.Color = ColorSequence.new(EMBER, DARK)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.LightEmission = 0.5
	trail.LightInfluence = 0
	trail.Parent = rock
	tween(rock, fall, { CFrame = CFrame.lookAt(ground, ground * 2 - top) }, Enum.EasingStyle.Linear)
	for i = 0, 7 do -- a tail of flames left behind along the way
		task.delay(fall * i / 8, function()
			local puff = FX.anchor(rock.CFrame, Vector3.one * 0.2, 1.1)
			flames(puff, 2, (4 + i * 0.25) * scale, 1.5)
		end)
	end
	task.delay(fall, function()
		rock.Transparency = 1
		Rain.fireLanding(ground, scale)
	end)
end

-- Ice --------------------------------------------------------------------------
local function spear(tip: Vector3, axis: Vector3, length: number, turn: number): (Folder, (Vector3, number) -> ())
	-- the model is one stud long with its tip 0.62 below the origin
	local folder = Instance.new("Folder")
	folder.Name = "IceLance"
	local pieces: { { part: BasePart, offset: CFrame, size: Vector3 } } = {}
	for _, source in lance:GetChildren() do
		if not source:IsA("BasePart") then continue end
		local part = source:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = LANCE[source.Name] or CYAN
		part.Transparency = 0.05
		part.Parent = folder
		table.insert(pieces, { part = part, offset = source.CFrame, size = source.Size })
	end
	local rotation = CFrame.lookAlong(Vector3.zero, axis, if math.abs(axis.X) > 0.95 then Vector3.zAxis else Vector3.xAxis) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, turn, 0) -- model up = axis
	local function place(at: Vector3, time: number)
		local base = rotation + at + axis * 0.62 * length
		for _, p in pieces do
			local goal = base * (p.offset.Rotation + p.offset.Position * length)
			if time > 0 then
				tween(p.part, time, { CFrame = goal }, Enum.EasingStyle.Linear)
			else
				p.part.Size = p.size * length
				p.part.CFrame = goal
			end
		end
	end
	place(tip, 0)
	folder.Parent = workspace
	return folder, place
end

local function shatter(folder: Folder, position: Vector3, scale: number)
	local part = FX.anchor(CFrame.new(position), Vector3.one * scale, 1.6)
	FX.burst(part, math.floor(7 * scale), {
		Texture = ID.Flake, LightEmission = 0.6, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(6, 18), SpreadAngle = Vector2.new(180, 180), Drag = 2.5,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150), Size = NumberSequence.new(1.1, 0.1), Brightness = 2,
	})
	FX.sound(part, "HitSound", 0.15 * scale, rng:NextNumber(2, 2.4))
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") then tween(p, 0.25, { Transparency = 1, Size = p.Size * 0.6 }) end
	end
	task.delay(0.3, function() folder:Destroy() end)
end

Rain.spear, Rain.shatter = spear, shatter

function Rain.lance(ground: Vector3, lean: Vector3, scale: number, fall: number)
	local final = scale > 2
	closing(ground, scale, fall, CYAN)
	local top = ground + lean * 1.3 + Vector3.new(rng:NextNumber(-3, 3), if final then 48 else 34, rng:NextNumber(-3, 3))
	local axis = (top - ground).Unit
	local length = 8.5 * scale
	local folder, place = spear(top, axis, length, rng:NextNumber(0, 6.28))
	place(ground - axis * length * 0.14, fall) -- the tip ends up inside the floor
	task.delay(fall, function()
		local base = land(ground, scale, ID.Frost, { PALE, CYAN, DEEP }, if final then 14 else 4)
		FX.burst(base, math.floor(6 * scale), {
			Texture = ID.Flake, LightEmission = 0.6, Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(8, 22), SpreadAngle = Vector2.new(65, 65), Drag = 2.5,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new(1.3, 0.2), Brightness = 2,
		})
		FX.burst(base, math.floor(4 * scale), {
			Texture = ID.Dust, LightEmission = 0.1, LightInfluence = 0.2, Color = ColorSequence.new(Color3.fromRGB(165, 205, 255)), Lifetime = NumberRange.new(0.7, 1.4),
			Speed = NumberRange.new(9 * scale, 17 * scale), SpreadAngle = Vector2.new(180, 8), EmissionDirection = Enum.NormalId.Front, Drag = 4,
			Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(1.5 * scale, 4.5 * scale), Transparency = NumberSequence.new(0.45, 1),
		})
		local splash = 8 * scale
		local card = FX.anchor(CFrame.new(ground + Vector3.new(0, splash * 0.38, 0)), Vector3.one * 0.2, 1)
		FX.burst(card, 1, {
			Texture = ID.Shards, Color = ColorSequence.new(CYAN), LightEmission = 0.3, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.5), Speed = NumberRange.new(0), Size = NumberSequence.new(splash), Brightness = 1.5,
		})
		FX.sound(base, "HitSound", math.min(0.3 * scale, 1), rng:NextNumber(1.5, 1.8) / math.max(scale * 0.6, 1))
		if final then
			FX.sound(base, "Thunder", 1, 1.4)
			for i = 1, 7 do -- a crown of crystals breaks out around the giant lance
				local angle = i / 7 * 2 * math.pi + rng:NextNumber(-0.2, 0.2)
				local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local size = rng:NextNumber(6, 9)
				-- point them up and outwards: the blunt end goes into the floor
				local direction = (Vector3.yAxis + out * 0.7).Unit
				local crystal, move = spear(ground + out * 6 - direction * 1, -direction, size, angle)
				move(ground + out * 6 + direction * size * 0.75, 0.12)
				task.delay(1.3 + i * 0.05, shatter, crystal, ground + out * 7 + Vector3.new(0, 2, 0), 1)
			end
		end
	end)
	task.delay(fall + (if final then 1.6 else 0.85), shatter, folder, ground + axis * length * 0.4, scale)
end

return Rain
