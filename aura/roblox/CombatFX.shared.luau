-- Client-side visual effects for combat. Everything here is cosmetic and cleans itself up.
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any

local ID = {
	Slash = "rbxassetid://__SLASH__",
	SlashMirror = "rbxassetid://__SLASHMIRROR__",
	Impact = "rbxassetid://__IMPACT__",
	Crack = "rbxassetid://__CRACK__",
	Dust = "rbxassetid://__DUST__",
	Spark = "rbxassetid://__SPARK__",
	Ring = "rbxassetid://__RING__",
	Energy = "rbxassetid://__ENERGY__",
	Bolt = "rbxassetid://__BOLT__", -- src/light_textures.py
	BoltB = "rbxassetid://__BOLTB__",
	RayFull = "rbxassetid://__RAYFULL__",
	RayBroken = "rbxassetid://__RAYBROKEN__",
	RayStar = "rbxassetid://__RAYSTAR__",
	RayDisc = "rbxassetid://__RAYDISC__",
	RayRing = "rbxassetid://__RAYRING__",
	RaySpikes = "rbxassetid://__RAYSPIKES__",
	RaySplash = "rbxassetid://__RAYSPLASH__",
	AtomCrack = "rbxassetid://__ATOMCRACK__",
	FireCrack = "rbxassetid://__FIRECRACK__",
	IceFrost = "rbxassetid://__ICEFROST__",
	IceFlake = "rbxassetid://__ICEFLAKE__",
	Fire = "rbxassetid://__DRAGONFIRE__",
	RingWhite = "rbxassetid://__RINGWHITE__",
	GlowWhite = "rbxassetid://__GLOWWHITE__",
	ImpactWhite = "rbxassetid://__IMPACTWHITE__",
	HitSound = "rbxassetid://__HITSOUND__",
	Whoosh = "rbxassetid://__WHOOSH__",
	Thunder = "rbxassetid://__THUNDER__",
	AtomCharge = "rbxassetid://__ATOMCHARGE__", -- src/atom_sounds.py
	AtomBoom = "rbxassetid://__ATOMBOOM__",
	AtomZap = "rbxassetid://__ATOMZAP__",
	AtomDrone = "rbxassetid://__ATOMDRONE__",
	AtomBlink = "rbxassetid://__ATOMBLINK__",
	WindGust = "rbxassetid://__WINDGUST__", -- src/wind_sounds.py
	WindHawk = "rbxassetid://__WINDHAWK__",
	WindFlap = "rbxassetid://__WINDFLAP__",
	WindVoid = "rbxassetid://__WINDVOID__",
	WindClap = "rbxassetid://__WINDCLAP__",
	WindCut = "rbxassetid://__WINDCUT__",
	WindSky = "rbxassetid://__WINDSKY__",
	WaterJet = "rbxassetid://__WATERJET__", WaterBurst = "rbxassetid://__WATERBURST__", WaterRain = "rbxassetid://__WATERRAIN__", WaterShot = "rbxassetid://__WATERSHOT__", -- src/water_sounds.py
	WaterWhip = "rbxassetid://__WATERWHIP__", WaterSlam = "rbxassetid://__WATERSLAM__", WaterRun = "rbxassetid://__WATERRUN__", WaterBite = "rbxassetid://__WATERBITE__",
	OceanFall = "rbxassetid://__OCEANFALL__", OceanWhale = "rbxassetid://__OCEANWHALE__", OceanBite = "rbxassetid://__OCEANBITE__", OceanDrop = "rbxassetid://__OCEANDROP__",
	VenomHiss = "rbxassetid://__VENOMHISS__", VenomBite = "rbxassetid://__VENOMBITE__", VenomBurst = "rbxassetid://__VENOMBURST__", VenomNest = "rbxassetid://__VENOMNEST__", VenomShed = "rbxassetid://__VENOMSHED__", VenomTail = "rbxassetid://__VENOMTAIL__", VenomSting = "rbxassetid://__VENOMSTING__", -- src/venom_sounds.py
	VenomPlague = "rbxassetid://__VENOMPLAGUE__", VenomHush = "rbxassetid://__VENOMHUSH__", VenomDrop = "rbxassetid://__VENOMDROP__", VenomGrow = "rbxassetid://__VENOMGROW__", VenomBloom = "rbxassetid://__VENOMBLOOM__", VenomWither = "rbxassetid://__VENOMWITHER__",
	StoneLock = "rbxassetid://__STONELOCK__", StoneTear = "rbxassetid://__STONETEAR__", StoneRam = "rbxassetid://__STONERAM__", StoneTrap = "rbxassetid://__STONETRAP__", StoneDig = "rbxassetid://__STONEDIG__", StoneLeap = "rbxassetid://__STONELEAP__", StoneGolem = "rbxassetid://__STONEGOLEM__", StonePunch = "rbxassetid://__STONEPUNCH__", -- src/stone_sounds.py
	StonePress = "rbxassetid://__STONEPRESS__", StoneThrow = "rbxassetid://__STONETHROW__", CanyonStamp = "rbxassetid://__CANYONSTAMP__", CanyonCrack = "rbxassetid://__CANYONCRACK__", CanyonOpen = "rbxassetid://__CANYONOPEN__", CanyonFall = "rbxassetid://__CANYONFALL__", CanyonShut = "rbxassetid://__CANYONSHUT__", CanyonRest = "rbxassetid://__CANYONREST__",
	StormSpark = "rbxassetid://__STORMSPARK__", StormRod = "rbxassetid://__STORMROD__", StormCall = "rbxassetid://__STORMCALL__", StormDrum = "rbxassetid://__STORMDRUM__", StormDash = "rbxassetid://__STORMDASH__", StormPull = "rbxassetid://__STORMPULL__", StormClash = "rbxassetid://__STORMCLASH__", StormCage = "rbxassetid://__STORMCAGE__", StormZap = "rbxassetid://__STORMZAP__", StormHit = "rbxassetid://__STORMHIT__", ThunderRise = "rbxassetid://__THUNDERRISE__", ThunderFreeze = "rbxassetid://__THUNDERFREEZE__", ThunderRun = "rbxassetid://__THUNDERRUN__", ThunderTouch = "rbxassetid://__THUNDERTOUCH__", ThunderBoom = "rbxassetid://__THUNDERBOOM__", -- src/storm_sounds.py
	FiendReach = "rbxassetid://__FIENDREACH__", FiendGrab = "rbxassetid://__FIENDGRAB__", FiendThrow = "rbxassetid://__FIENDTHROW__", FiendTear = "rbxassetid://__FIENDTEAR__", FiendBeat = "rbxassetid://__FIENDBEAT__", FiendSqueeze = "rbxassetid://__FIENDSQUEEZE__", FiendBurst = "rbxassetid://__FIENDBURST__", FiendGate = "rbxassetid://__FIENDGATE__", FiendBind = "rbxassetid://__FIENDBIND__", FiendBurn = "rbxassetid://__FIENDBURN__", FiendRise = "rbxassetid://__FIENDRISE__", FiendRake = "rbxassetid://__FIENDRAKE__", FiendHit = "rbxassetid://__FIENDHIT__", DrownHush = "rbxassetid://__DROWNHUSH__", DrownTouch = "rbxassetid://__DROWNTOUCH__", DrownSwarm = "rbxassetid://__DROWNSWARM__", DrownPull = "rbxassetid://__DROWNPULL__", DrownStill = "rbxassetid://__DROWNSTILL__",
	DawnGlint = "rbxassetid://__DAWNGLINT__", DawnRay = "rbxassetid://__DAWNRAY__", DawnWing = "rbxassetid://__DAWNWING__", DawnRecall = "rbxassetid://__DAWNRECALL__", DawnDash = "rbxassetid://__DAWNDASH__", DawnFlare = "rbxassetid://__DAWNFLARE__", DawnScale = "rbxassetid://__DAWNSCALE__", DawnDrop = "rbxassetid://__DAWNDROP__", DawnGlass = "rbxassetid://__DAWNGLASS__", DawnCrack = "rbxassetid://__DAWNCRACK__", DawnShatter = "rbxassetid://__DAWNSHATTER__", DawnHit = "rbxassetid://__DAWNHIT__", ShadeDark = "rbxassetid://__SHADEDARK__", ShadeRise = "rbxassetid://__SHADERISE__", ShadeCut = "rbxassetid://__SHADECUT__", ShadeFall = "rbxassetid://__SHADEFALL__", -- src/dawn_sounds.py
	WindRift = "rbxassetid://__WINDRIFT__", WindSlash = "rbxassetid://__WINDSLASH__",
	WindBoom = "rbxassetid://__WINDBOOM__",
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

-- A beam is a plain white plank until its picture has reached the graphics card, and a flash of lightning is over by then.
-- So a speck of every beam picture hangs in front of the camera all the time, too small and too faint to be seen.
task.spawn(function()
	local speck = Instance.new("Part")
	speck.Name, speck.Transparency, speck.Size = "BeamPictures", 1, Vector3.one * 0.1
	speck.Anchored, speck.CanCollide, speck.CanQuery, speck.CanTouch, speck.CastShadow = true, false, false, false, false
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = Vector3.new(0, 0.04, 0)
	a.Parent, b.Parent = speck, speck
	for _, id in { ID.GlowWhite, ID.Bolt, ID.BoltB, "rbxassetid://__STREAM__", "rbxassetid://__FLOW__", "rbxassetid://__ARM__", "rbxassetid://__SCALES__", "rbxassetid://__CHAIN__", "rbxassetid://__VINE__" } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.Segments = a, b, id, 1
		beam.Width0, beam.Width1, beam.Transparency, beam.FaceCamera = 0.04, 0.04, NumberSequence.new(0.97), true
		beam.Parent = speck
	end
	speck.Parent = workspace
	while true do
		local camera = workspace.CurrentCamera
		if camera then speck.CFrame = camera.CFrame * CFrame.new(0, 0, -6) end
		task.wait(0.4)
	end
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
	Later:AddItem(part, life)
	return part
end

-- How much is drawn: everybody picks it in the settings, "auto" goes down by itself when the pictures come too slowly.
local LEVELS = { LOW = 0.35, MEDIUM = 0.65, HIGH = 1, ULTRA = 1.45 }
FX.quality, FX.level, FX.shakes, FX.flashes = 1, "HIGH", true, true
local full = 1 -- what `FX.quality` is for things close by
function FX.setQuality(name: string)
	FX.level, full = name, LEVELS[name] or 1
	FX.quality = full
end
-- What happens far away is drawn with fewer pieces, and not at all once it is too small to be seen.
local THIN, GONE = 130, 340 -- studs from the camera
function FX.unseen(place: Vector3): boolean return (workspace.CurrentCamera.CFrame.Position - place).Magnitude > GONE end
function FX.at(place: Vector3?, draw: (...any) -> (), ...)
	if place and (workspace.CurrentCamera.CFrame.Position - place).Magnitude > THIN then FX.quality = full * 0.5 end
	task.spawn(draw, ...)
	FX.quality = full
end

local function burst(parent: Instance, count: number, props: { [string]: any })
	if count > 3 then count = math.max(math.floor(count * FX.quality + 0.5), 3) end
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

FX.anchor, FX.burst = anchor, burst -- also used by RainFX

local ROCKS = { "RockA", "RockB", "RockC" } -- src/rock_meshes.py, the first one is a splinter with its point up
function FX.rock(cf: CFrame, size: Vector3, color: Color3, life: number, kind: number?): BasePart -- a broken stone, it stays where it is until somebody moves it
	local mesh = ReplicatedStorage:FindFirstChild(ROCKS[kind or rng:NextInteger(1, #ROCKS)])
	local rock = (if mesh then mesh:Clone() else Instance.new("Part")) :: BasePart
	rock.Anchored, rock.CanCollide, rock.CanQuery, rock.CanTouch, rock.CastShadow = true, false, false, false, false
	rock.Material, rock.Color, rock.Size, rock.CFrame = Enum.Material.Slate, color, size, cf
	rock.Parent = workspace
	Later:AddItem(rock, life)
	return rock
end

-- What is played instead while a sound of its own is not in the game yet: { name, volume, speed }.
local INSTEAD = { AtomCharge = { "Whoosh", 0.9, 0.4 }, AtomBoom = { "Thunder", 1, 0.55 }, AtomZap = { "HitSound", 0.7, 1.6 }, AtomDrone = { "Thunder", 0.6, 0.35 }, AtomBlink = { "Whoosh", 0.8, 1.7 },
	WindGust = { "Whoosh", 1, 0.5 }, WindHawk = { "Whoosh", 1, 1.6 }, WindFlap = { "Whoosh", 0.7, 0.7 }, WindVoid = { "Whoosh", 0.9, 0.35 }, WindClap = { "Thunder", 1, 1.3 }, WindRift = { "Thunder", 1, 0.5 }, WindSlash = { "Whoosh", 0.7, 1.6 }, WindCut = { "Whoosh", 1, 1.9 }, WindSky = { "Whoosh", 0.3, 0.3 }, WindBoom = { "Thunder", 1, 0.7 },
	WaterJet = { "Whoosh", 1, 1.8 }, WaterBurst = { "Thunder", 0.8, 0.9 }, WaterRain = { "Whoosh", 0.7, 1.1 }, WaterShot = { "HitSound", 0.8, 1.4 }, WaterWhip = { "Whoosh", 1, 0.7 }, WaterSlam = { "HitSound", 1, 0.5 }, WaterRun = { "Whoosh", 0.6, 0.6 }, WaterBite = { "HitSound", 1, 0.7 },
	OceanFall = { "Thunder", 1, 0.4 }, OceanWhale = { "Thunder", 0.8, 0.25 }, OceanBite = { "HitSound", 1, 0.3 }, OceanDrop = { "Thunder", 1, 0.6 },
	VenomHiss = { "Whoosh", 0.6, 1.9 }, VenomBite = { "HitSound", 1, 0.8 }, VenomBurst = { "Thunder", 0.7, 1 }, VenomNest = { "Whoosh", 0.7, 0.5 }, VenomShed = { "Whoosh", 1, 1.4 }, VenomTail = { "Thunder", 0.6, 0.5 }, VenomSting = { "HitSound", 1, 0.5 },
	VenomPlague = { "Whoosh", 0.7, 0.4 }, VenomHush = { "Whoosh", 0.8, 0.3 }, VenomDrop = { "HitSound", 0.8, 0.35 }, VenomGrow = { "Thunder", 0.6, 0.4 }, VenomBloom = { "Thunder", 1, 0.7 }, VenomWither = { "Whoosh", 1, 0.45 },
	StoneLock = { "HitSound", 0.6, 0.6 }, StoneTear = { "Thunder", 0.8, 0.7 }, StoneRam = { "Thunder", 1, 0.9 }, StoneTrap = { "HitSound", 1, 0.35 }, StoneDig = { "Thunder", 0.6, 0.35 }, StoneLeap = { "Thunder", 1, 0.8 }, StoneGolem = { "Thunder", 0.9, 0.4 }, StonePunch = { "HitSound", 1, 0.4 },
	StonePress = { "Thunder", 0.8, 0.45 }, StoneThrow = { "Thunder", 1, 0.7 }, CanyonStamp = { "HitSound", 1, 0.3 }, CanyonCrack = { "Thunder", 0.8, 1.1 }, CanyonOpen = { "Thunder", 1, 0.35 }, CanyonFall = { "Whoosh", 1, 0.3 }, CanyonShut = { "Thunder", 1, 0.5 }, CanyonRest = { "Thunder", 0.4, 0.4 },
	StormSpark = { "Thunder", 0.5, 1.8 }, StormRod = { "HitSound", 1, 1.3 }, StormCall = { "Thunder", 1, 1 }, StormDrum = { "HitSound", 1, 0.3 }, StormDash = { "Whoosh", 1, 1.8 }, StormPull = { "Whoosh", 0.7, 0.5 }, StormClash = { "Thunder", 1, 1.2 }, StormCage = { "Thunder", 0.8, 1.4 }, StormZap = { "HitSound", 0.8, 1.6 }, StormHit = { "HitSound", 0.7, 1.2 }, ThunderRise = { "Thunder", 0.5, 0.4 }, ThunderFreeze = { "Thunder", 1, 1.3 }, ThunderRun = { "Whoosh", 0.7, 1.7 }, ThunderTouch = { "HitSound", 0.6, 1.8 }, ThunderBoom = { "Thunder", 1, 0.45 },
	FiendReach = { "Whoosh", 0.9, 1 }, FiendGrab = { "HitSound", 0.9, 0.7 }, FiendThrow = { "Thunder", 0.8, 1.2 }, FiendTear = { "HitSound", 0.9, 0.8 }, FiendBeat = { "HitSound", 0.4, 0.5 }, FiendSqueeze = { "HitSound", 0.9, 0.55 }, FiendBurst = { "HitSound", 1, 0.9 }, FiendGate = { "Whoosh", 0.9, 0.45 }, FiendBind = { "Whoosh", 0.8, 1.5 }, FiendBurn = { "HitSound", 0.5, 1.1 }, FiendRise = { "Thunder", 0.9, 0.7 }, FiendRake = { "Whoosh", 1, 0.8 }, FiendHit = { "HitSound", 0.7, 0.9 }, DrownHush = { "Thunder", 0.6, 0.35 }, DrownTouch = { "HitSound", 0.8, 0.5 }, DrownSwarm = { "Thunder", 0.8, 0.6 }, DrownPull = { "Thunder", 1, 0.45 }, DrownStill = { "HitSound", 0.5, 0.4 },
	DawnGlint = { "HitSound", 0.5, 2 }, DawnRay = { "Whoosh", 0.7, 1.9 }, DawnWing = { "Whoosh", 0.8, 1.2 }, DawnRecall = { "Whoosh", 0.8, 1.6 }, DawnDash = { "Whoosh", 1, 2 }, DawnFlare = { "Thunder", 0.8, 1.5 }, DawnScale = { "HitSound", 0.6, 0.6 }, DawnDrop = { "Thunder", 1, 0.6 }, DawnGlass = { "HitSound", 0.7, 1.7 }, DawnCrack = { "HitSound", 0.7, 2.1 }, DawnShatter = { "HitSound", 1, 1.5 }, DawnHit = { "HitSound", 0.6, 1.5 }, ShadeDark = { "Thunder", 0.6, 0.35 }, ShadeRise = { "Thunder", 0.7, 0.45 }, ShadeCut = { "Whoosh", 1, 2.2 }, ShadeFall = { "Whoosh", 0.8, 0.5 } }
function FX.sound(parent: Instance, name: string, volume: number, speed: number)
	local other = INSTEAD[name]
	if other and not string.match(ID[name], "%d$") then name, volume, speed = other[1], volume * other[2], speed * other[3] end
	local s = Instance.new("Sound")
	s.SoundId = ID[name]
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMaxDistance = 120
	s.Parent = parent
	s:Play()
	Later:AddItem(s, 5.5)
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

-- The light a hand or a foot leaves behind it: a coloured glow with a thin bright line inside. One wide white ribbon looks like a sheet of paper.
function FX.trail(limb: BasePart, time: number, color: Color3?)
	local main = color or BLUE
	for _, layer in { { 0.75, 0.45, 0.2, 0.15 }, { 0.26, 0.15, 0.15, 0.75 } } do -- half its width, how clear it is, how long it stays, how white
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, layer[1], 0), Vector3.new(0, -layer[1], 0)
		a.Parent, b.Parent = limb, limb
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Texture, trail.TextureMode = ID.GlowWhite, Enum.TextureMode.Stretch -- soft edges
		trail.Color = ColorSequence.new(main:Lerp(Color3.new(1, 1, 1), layer[4]), main)
		trail.Transparency, trail.WidthScale = NumberSequence.new(layer[2], 1), NumberSequence.new(1, 0.3)
		trail.Brightness, trail.LightEmission, trail.LightInfluence = 2, 1, 0
		trail.Lifetime, trail.FaceCamera = layer[3], true
		trail.Parent = limb
		task.delay(time * 0.7, function() trail.Enabled = false end)
		for _, item in { a, b, trail } :: { Instance } do Later:AddItem(item, time + 0.4) end
	end
end

function FX.afterimage(character: Model, color: Color3?)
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
			ghost.Color = color or BLUE
			if ghost:IsA("MeshPart") then ghost.TextureID = "" end
			ghost.Transparency = 0.55
			ghost.Parent = folder
			tween(ghost, 0.3, { Transparency = 1 })
		end
	end
	folder.Parent = workspace
	Later:AddItem(folder, 0.35)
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
	Later:AddItem(h, 0.2)
end

function FX.damageNumber(position: Vector3, damage: number | string, heavy: boolean, color: Color3?)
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
	label.TextColor3 = if color then color elseif heavy then Color3.fromRGB(255, 225, 90) else Color3.new(1, 1, 1)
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
	light.Brightness = math.min(1.1 * scale, 1.8) -- lamps stay weak everywhere: a few of them together burn the floor and the hero white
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
			beam.Texture = if i % 2 == 0 then ID.Bolt else ID.BoltB
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.Color = ColorSequence.new(Color3.fromRGB(200, 222, 255))
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Brightness = 6
			beam.FaceCamera = true
			beam.Width0 = width * 2.2
			beam.Width1 = width * 1.5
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
			local rock = FX.rock(pose - Vector3.new(0, size * 1.6, 0), Vector3.new(size * 1.3, size * 1.2, size * 1.5), floor.Instance.Color:Lerp(Color3.new(0.1, 0.1, 0.12), 0.35), 3)
			rock.CastShadow = true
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
	light.Brightness = 2
	light.Parent = base
	tween(light, 0.6, { Brightness = 0 })
	FX.sound(base, "Thunder", 1, 1)
end

-- Golden wave -------------------------------------------------------------------
local ORANGE, YELLOW = Color3.fromRGB(255, 95, 10), Color3.fromRGB(255, 210, 25)

local PALETTE: { [string]: { Color3 } } = { -- light, deep
	normal = { YELLOW, ORANGE },
	ice = { Color3.fromRGB(150, 232, 255), Color3.fromRGB(40, 120, 255) },
	dragon = { Color3.fromRGB(255, 135, 20), Color3.fromRGB(205, 32, 4) },
	atom = { Color3.fromRGB(225, 85, 255), Color3.fromRGB(95, 25, 235) },
	boss = { Color3.fromRGB(178, 160, 255), Color3.fromRGB(70, 60, 240) }, -- the dragon of the cave
	titan = { Color3.fromRGB(255, 110, 90), Color3.fromRGB(205, 8, 42) }, -- the lord of the eclipse
}
local function palette(mode: string?): (Color3, Color3)
	local colors = PALETTE[mode or "normal"]
	if colors then return colors[1], colors[2] end
	local hero = (require(ReplicatedStorage:WaitForChild("HeroData")) :: any).list[mode]
	return hero.main, hero.deep
end

function FX.waveCharge(root: BasePart, time: number, offset: Vector3, mode: string?) -- light gathers at the hands
	local a = Instance.new("Attachment")
	a.Position = offset
	a.Parent = root
	local light = Instance.new("PointLight")
	local pale, deep = palette(mode)
	light.Color = pale
	light.Range = 16
	light.Brightness = 0
	light.Parent = a
	tween(light, time, { Brightness = 1.2 })
	for _, props in {
		{ Texture = ID.GlowWhite, Rate = 40, Lifetime = NumberRange.new(0.15), Speed = NumberRange.new(0), Size = NumberSequence.new(1.6, 3.2), LockedToPart = true, ZOffset = 1 },
		{ Texture = ID.RingWhite, Rate = 14, Lifetime = NumberRange.new(0.3), Speed = NumberRange.new(0), Size = NumberSequence.new(3.6, 0.3), LockedToPart = true, ZOffset = 1 },
	} :: { { [string]: any } } do
		local e = Instance.new("ParticleEmitter")
		for key, value in props do
			(e :: any)[key] = value
		end
		e.Color = ColorSequence.new(pale, deep)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Brightness = 3
		e.Transparency = NumberSequence.new(0.6, 0)
		e.Parent = a
		task.delay(time, function() e.Enabled = false end)
	end
	Later:AddItem(a, time + 0.35)
end

function FX.goldImpact(position: Vector3, scale: number, mode: string?)
	local part = anchor(CFrame.new(position), Vector3.one * 0.2, 2)
	local gold = ColorSequence.new(palette(mode))
	if mode == "ice" then
		burst(part, 10, {
			Texture = ID.IceFlake, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(8, 22), SpreadAngle = Vector2.new(180, 180), Drag = 3,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150), Size = NumberSequence.new(1.5, 0.2), Brightness = 2, ZOffset = 1,
		})
	end
	burst(part, 1, {
		Texture = ID.ImpactWhite, Color = gold, Lifetime = NumberRange.new(0.2), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(6 * scale, 13 * scale), Transparency = NumberSequence.new(0, 1), Brightness = 4, ZOffset = 2,
	})
	burst(part, math.floor(24 * scale), {
		Texture = ID.GlowWhite, Color = gold, Orientation = Enum.ParticleOrientation.VelocityParallel, Lifetime = NumberRange.new(0.25, 0.6),
		Speed = NumberRange.new(25, 60), SpreadAngle = Vector2.new(180, 180), Drag = 4, Size = NumberSequence.new(1.4, 0), Squash = NumberSequence.new(2), Brightness = 4,
	})
	FX.sound(part, "HitSound", math.min(scale, 1), 0.65 / math.min(scale, 1) ^ 0.7)
end

-- A widening blast that runs along `origin`: rock walls on both sides, rings, neon shards and speed lines.
function FX.wave(origin: CFrame, wave: { [string]: number }, ignore: { Instance }, mode: string?)
	local ice, fire, atom = mode == "ice", mode == "dragon", mode == "atom"
	local far, near = palette(mode)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local steps, stepLength = wave.steps, wave.length / wave.steps

	local head = anchor(origin, Vector3.one * 0.2, 3)
	local light = Instance.new("PointLight")
	light.Color = if ice then Color3.fromRGB(90, 185, 255) elseif fire then Color3.fromRGB(255, 95, 20) elseif atom then Color3.fromRGB(190, 80, 255) else Color3.fromRGB(255, 170, 40)
	light.Range = 40
	light.Brightness = 1.4
	light.Parent = head
	burst(head, 2, {
		Texture = ID.ImpactWhite, Color = ColorSequence.new(far, near), Lifetime = NumberRange.new(0.22), Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(5, 14), Transparency = NumberSequence.new(0, 1), Brightness = 4, ZOffset = 2,
	})
	FX.sound(head, "Thunder", 1, if ice then 1.5 elseif fire or atom then 0.8 else 1.15)
	FX.sound(head, "Whoosh", 1, 0.6)
	tween(head, steps * wave.stepTime, { CFrame = origin * CFrame.new(0, 4, -wave.length) }, Enum.EasingStyle.Linear)
	task.delay(steps * wave.stepTime, function() tween(light, 0.7, { Brightness = 0 }) end)

	local function neon(className: string, cf: CFrame, size: Vector3, color: Color3, life: number): BasePart
		local p = Instance.new(className) :: BasePart
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Size = size
		p.CFrame = cf
		p.Parent = workspace
		Later:AddItem(p, life)
		return p
	end

	local stones: Instance = workspace -- dark stones are black holes at night, so a line of light runs round those of fire and atom
	if (fire or atom) and FX.quality >= 0.6 then
		local group, rim = Instance.new("Model"), Instance.new("Highlight")
		rim.DepthMode, rim.FillColor, rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = Enum.HighlightDepthMode.Occluded, near, if atom then 0.6 else 0.86, far, 0.15
		rim.Parent, group.Parent = group, workspace
		Later:AddItem(group, 5)
		stones = group
	end

	task.spawn(function()
		for i = 1, steps do
			local k = i / steps
			local half = (wave.startWidth + (wave.endWidth - wave.startWidth) * k) / 2
			local color = near:Lerp(far, math.min(k * 1.6, 1))
			local at = origin * CFrame.new(0, 0, -i * stepLength)
			local floor = workspace:Raycast(at.Position + Vector3.new(0, 6, 0), Vector3.new(0, -24, 0), params)
			local groundY = if floor then floor.Position.Y else at.Position.Y - 3
			local base = CFrame.new(at.Position.X, groundY, at.Position.Z) * origin.Rotation

			-- shards: a spiky star that bursts out and leans along the blast
			local core = base * CFrame.new(0, half * 0.75, 0)
			local spin = rng:NextNumber(0, 2 * math.pi)
			for j = 1, if fire or atom then 0 else 4 do -- the dragon or the big atom takes this place
				local angle = spin + j * math.pi / 2 + rng:NextNumber(-0.35, 0.35)
				local length = half * rng:NextNumber(0.9, 1.35)
				local thick = half * rng:NextNumber(0.28, 0.45)
				local out = core:VectorToWorldSpace(Vector3.new(math.cos(angle), math.sin(angle), -0.55).Unit)
				local pose = CFrame.lookAlong(core.Position, out) * CFrame.Angles(0, 0, rng:NextNumber(0, 6.28))
				local shard = neon(if j % 2 == 0 then "WedgePart" else "CornerWedgePart", pose, Vector3.new(thick, thick, 0.5) * 0.4, color, 0.75)
				shard.Transparency = 0.05
				tween(shard, 0.12, { Size = Vector3.new(thick, thick * 0.6, length), CFrame = pose * CFrame.new(0, 0, -length * 0.5) }, Enum.EasingStyle.Back)
				task.delay(0.28 + k * 0.1, function()
					tween(shard, 0.32, { Size = Vector3.new(0.05, 0.05, length * 1.3), Transparency = 1, CFrame = pose * CFrame.new(0, 0, -length * 0.9) })
				end)
			end

			-- ring standing across the path
			local ringSize = if (fire or atom) and i % 5 ~= 0 then 0.05 else half * 2.3 -- few rings in the fire wave: they would hide the dragon
			local ring = anchor(core, Vector3.new(ringSize * 0.5, ringSize * 0.5, 0.05), 0.8)
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local d = Instance.new("Decal")
				d.Face = face
				d.Texture = ID.RingWhite
				d.Color3 = Color3.new(color.R * 2.5, color.G * 2.5, color.B * 2.5)
				d.Parent = ring
				task.delay(0.2, function() tween(d, 0.5, { Transparency = 1 }) end)
			end
			tween(ring, 0.6, { Size = Vector3.new(ringSize * 1.15, ringSize * 1.15, 0.05), CFrame = core * CFrame.new(0, 0, -3) })

			-- speed lines
			for _ = 1, 3 do
				local angle, radius = rng:NextNumber(0, math.pi), half * rng:NextNumber(0.9, 1.7)
				local start = base * CFrame.new(math.cos(angle) * radius, math.sin(angle) * radius + 0.5, rng:NextNumber(-3, 3))
				local line = neon("Part", start, Vector3.new(0.12, 0.12, rng:NextNumber(5, 12)), far, 0.5)
				tween(line, 0.45, { CFrame = start * CFrame.new(0, 0, -rng:NextNumber(16, 30)), Transparency = 1, Size = Vector3.new(0.03, 0.03, 14) })
			end

			-- jagged rock walls, taller towards the far end
			if floor then
				local rockColor = if ice then Color3.fromRGB(125, 195, 240) elseif fire then Color3.fromRGB(226, 146, 96) elseif atom then Color3.fromRGB(98, 62, 150) else floor.Instance.Color:Lerp(Color3.fromRGB(48, 30, 20), 0.75)
				if (ice or fire or atom) and i % 2 == 0 then -- frozen or burning trail
					local frost = anchor(base * CFrame.new(0, 0.05 + i * 0.003, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(half, 0.05, half), 4)
					local d = Instance.new("Decal")
					d.Face = Enum.NormalId.Top
					d.Texture = if ice then ID.IceFrost elseif atom then ID.AtomCrack else ID.FireCrack
					d.Color3 = Color3.new(2, 2, 2)
					d.Parent = frost
					tween(frost, 0.2, { Size = Vector3.new(half * 3, 0.05, half * 3) })
					task.delay(2.4, function() tween(d, 1.3, { Transparency = 1 }) end)
				end
				for side = -1, 1, 2 do
					for n = 1, 2 do
						local height = (1.6 + 7 * k) * rng:NextNumber(0.75, 1.2)
						local width = 1.6 + 2.2 * k
						if ice then height, width = height * 1.45, width * 0.62 end -- slender crystals instead of boulders
						local pose = base * CFrame.new(side * (half + rng:NextNumber(-0.3, 0.9)), height * 0.3, (n - 1.5) * stepLength * 0.5)
							* CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6.28), 0) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25))
						local deep, block = pose - Vector3.new(0, height, 0), Vector3.new(width, height, width * 1.2)
						local rock = if ice then neon(if n == 1 then "WedgePart" else "CornerWedgePart", deep, block, rockColor, 3.4) else FX.rock(deep, block, rockColor, 3.4, 1)
						if not ice then
							rock.CastShadow = true
							if fire then rock.Material = Enum.Material.CrackedLava end
							rock.Parent = stones
						else
							rock.Transparency = 0.12
							if n == 1 then rock.Color = near:Lerp(far, rng:NextNumber(0.15, 0.6)) else rock.Material = Enum.Material.Ice end
						end
						tween(rock, 0.14, { CFrame = pose }, Enum.EasingStyle.Back)
						task.delay(1.9 + k * 0.4, function() tween(rock, 0.8, { CFrame = pose - Vector3.new(0, height * 1.3, 0) }) end)
					end
					-- loose pebbles, simulated on this device only
					local pebble = neon("Part", base * CFrame.new(side * (half + 1), 1.5, 0), Vector3.one * rng:NextNumber(0.35, 0.9), rockColor, 2.6)
					pebble.Material = if ice then Enum.Material.Ice elseif fire then Enum.Material.CrackedLava else Enum.Material.Slate
					pebble.Anchored = false
					pebble.CanCollide = true
					pebble.AssemblyLinearVelocity = origin:VectorToWorldSpace(Vector3.new(side * rng:NextNumber(10, 26), rng:NextNumber(16, 38), -rng:NextNumber(5, 25)))
					pebble.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-15, 15), rng:NextNumber(-15, 15), rng:NextNumber(-15, 15))
				end
				local dust = anchor(base * CFrame.new(0, 0.8, 0), Vector3.new(half * 2, 0.2, 2), 2.4)
				for side = -1, if fire then 1 else -2, 2 do -- walls of flame
					local wall = anchor(base * CFrame.new(side * half, 1 + k, 0), Vector3.new(1, 0.4, stepLength), 1.6)
					local size = 5 + 8 * k
					burst(wall, 3, {
						Texture = ID.Fire, Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 85, 30)), LightEmission = 0.15, Brightness = 1.7,
						FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(22, 30), FlipbookStartRandom = true,
						Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(1, 4), Acceleration = Vector3.new(0, 7, 0),
						Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 0.2) }),
						Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1) }),
					})
				end
				if ice then
					burst(dust, 4, {
						Texture = ID.IceFlake, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(6, 18), SpreadAngle = Vector2.new(60, 60), Drag = 2,
						Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new(1.6, 0.2), Brightness = 2,
					})
				end
				burst(dust, 3, {
					Texture = ID.Dust, LightEmission = 0.1, LightInfluence = 0.7, Color = ColorSequence.new(if ice then Color3.fromRGB(165, 205, 255) elseif fire then Color3.fromRGB(80, 60, 55) elseif atom then Color3.fromRGB(120, 70, 170) else Color3.fromRGB(170, 135, 100)),
					Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(60, 60), Drag = 3,
					Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(2 + 3 * k, 5 + 7 * k), Transparency = NumberSequence.new(0.55, 1),
				})
			end
			task.wait(wave.stepTime)
		end
	end)
end

-- Light rain ----------------------------------------------------------------------
-- One ray: star in the sky -> disc -> ray hits the ground -> ring fades while the ray breaks into dashes.
function FX.ray(ground: Vector3, top: Vector3, scale: number, fall: number) -- `top`: a point of the magic circle
	local axis = (top - ground).Unit
	local flat = CFrame.lookAlong(top, axis, Vector3.xAxis) -- front face points up the ray

	local sky = anchor(CFrame.new(top), Vector3.one * 0.2, 2)
	burst(sky, 1, {
		Texture = ID.RayStar, LightEmission = 0.4, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.12),
		Speed = NumberRange.new(0), Size = NumberSequence.new(4.5 * scale, 6 * scale), Brightness = 2,
	})

	local function plate(texture: string, from: number, to: number, time: number, hold: number)
		local part = anchor(flat, Vector3.new(from, from, 0.05), time + hold + 0.1)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local d = Instance.new("Decal")
			d.Face = face
			d.Texture = texture
			d.Color3 = Color3.new(1.6, 1.6, 1.6)
			d.Parent = part
			task.delay(hold, function() tween(d, time, { Transparency = 1 }) end)
		end
		tween(part, time + hold, { Size = Vector3.new(to, to, 0.05), CFrame = flat * CFrame.Angles(0, 0, 1.2) })
	end

	local function column(texture: string, width: number, time: number, update: (number) -> (number, number, number))
		-- upright card that turns to the camera; `update` returns its lower end, upper end (0..1 along the ray) and fade
		local part = anchor(CFrame.new(ground), Vector3.new(width, 1, 0.05), time + 0.2)
		local decals: { Decal } = {}
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local d = Instance.new("Decal")
			d.Face = face
			d.Texture = texture
			d.Color3 = Color3.new(1.8, 1.8, 1.8)
			d.Parent = part
			table.insert(decals, d)
		end
		local start = os.clock()
		local function step(): boolean
			local t = (os.clock() - start) / time
			local camera = workspace.CurrentCamera
			if t >= 1 or not part.Parent or not camera then return false end
			local low, high, fade = update(t)
			local a, b = ground:Lerp(top, low), ground:Lerp(top, high)
			local middle = (a + b) / 2
			local side = axis:Cross(camera.CFrame.Position - middle)
			if side.Magnitude > 0.01 then part.CFrame = CFrame.fromMatrix(middle, side.Unit, axis) end
			part.Size = Vector3.new(width, math.max((b - a).Magnitude, 0.05), 0.05)
			for _, d in decals do d.Transparency = fade end
			return true
		end
		step()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			if not step() then
				connection:Disconnect()
				part:Destroy()
			end
		end)
	end

	task.delay(fall * 0.5, function()
		plate(ID.RayDisc, 5 * scale, 8 * scale, 0.05, 0.05)
		local drop = fall * 0.5 / 0.2
		column(ID.RayFull, 6 * scale, 0.2, function(t) return 1 - math.min(t / drop, 1), 1, 0 end)
	end)
	task.delay(fall * 0.5 + 0.09, function() plate(ID.RayRing, 8 * scale, 11 * scale, 0.4, 0.06) end)
	task.delay(fall * 0.5 + 0.2, function()
		column(ID.RayBroken, 5 * scale, 0.26, function(t) return 0, 1 - 0.55 * t, math.clamp((t - 0.5) * 2, 0, 1) end)
	end)

	task.delay(fall, function()
		-- floor: glowing crack, shockwave, rolling dust, flying stones
		local crack = anchor(CFrame.new(ground + Vector3.new(0, rng:NextNumber(0.05, 0.12), 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), Vector3.new(3 * scale, 0.05, 3 * scale), 2.6)
		local mark = Instance.new("Decal")
		mark.Face = Enum.NormalId.Top
		mark.Texture = ID.FireCrack
		mark.Color3 = Color3.new(2, 2, 2)
		mark.Parent = crack
		tween(crack, 0.14, { Size = Vector3.new(12 * scale, 0.05, 12 * scale) })
		tween(mark, 1.2, { Color3 = Color3.new(0.7, 0.7, 0.7) })
		task.delay(1.4, function() tween(mark, 1, { Transparency = 1 }) end)

		local base = anchor(CFrame.new(ground + Vector3.new(0, 0.35, 0)), Vector3.one * 0.2, 2)
		burst(base, 1, {
			Texture = ID.RingWhite, Color = ColorSequence.new(YELLOW, ORANGE), Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0.05), Size = NumberSequence.new(2 * scale, 15 * scale),
			Transparency = NumberSequence.new(0, 1), Brightness = 3,
		})
		burst(base, math.floor(7 * scale), {
			Texture = ID.Dust, LightEmission = 0.1, LightInfluence = 0.3, Color = ColorSequence.new(Color3.fromRGB(215, 175, 135)),
			Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(9 * scale, 18 * scale), SpreadAngle = Vector2.new(180, 8),
			EmissionDirection = Enum.NormalId.Front, Drag = 4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
			Size = NumberSequence.new(1.5 * scale, 4.5 * scale), Transparency = NumberSequence.new(0.35, 1),
		})
		for i = 1, if scale > 2 then 14 else 4 do
			local angle = rng:NextNumber(0, 2 * math.pi)
			local size = rng:NextNumber(0.35, 0.75) * math.min(scale, 1.8)
			local rock = anchor(CFrame.new(ground + Vector3.new(0, 0.6, 0)) * CFrame.Angles(angle, angle * 2, 0), Vector3.new(size * 1.3, size, size), 1.3)
			rock.Transparency = 0
			rock.Material = if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Slate -- every other stone glows
			rock.Color = if i % 2 == 0 then ORANGE else Color3.fromRGB(105, 80, 68)
			rock.Anchored = false
			rock.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * rng:NextNumber(8, 20), rng:NextNumber(28, 52), math.sin(angle) * rng:NextNumber(8, 20))
			rock.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-15, 15), rng:NextNumber(-15, 15), rng:NextNumber(-15, 15))
		end

		local splash, spikes = 9 * scale, 10 * scale
		local a = anchor(CFrame.new(ground + Vector3.new(0, splash * 0.38, 0)), Vector3.one * 0.2, 2)
		burst(a, 1, {
			Texture = ID.RaySplash, LightEmission = 0.3, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.42), Speed = NumberRange.new(0),
			Rotation = NumberRange.new(-8, 8), Size = NumberSequence.new(splash), Brightness = 1.6, ZOffset = 1,
		})
		local b = anchor(CFrame.new(ground + Vector3.new(0, spikes * 0.38, 0)), Vector3.one * 0.2, 2)
		burst(b, 1, {
			Texture = ID.RaySpikes, LightEmission = 0, LightInfluence = 0.25, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.75), Speed = NumberRange.new(0),
			Rotation = NumberRange.new(-14, 14), Size = NumberSequence.new(spikes),
		})
		burst(a, math.floor(6 * scale), {
			Texture = ID.GlowWhite, Color = ColorSequence.new(YELLOW), Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(12, 32),
			SpreadAngle = Vector2.new(70, 70), Drag = 2, Acceleration = Vector3.new(0, -40, 0), Size = NumberSequence.new(0.7, 0), Brightness = 3,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 205, 90)
		light.Range = math.min(16 * scale, 34)
		light.Brightness = math.min(0.8 * scale, 1.2)
		light.Parent = a
		tween(light, 0.35, { Brightness = 0 })
		FX.sound(a, "HitSound", 0.3 * scale, rng:NextNumber(1.1, 1.4) / math.max(scale, 1))
		if scale > 2 then
			FX.sound(a, "Thunder", 1, 1)
			local w = anchor(CFrame.new(ground + Vector3.new(0, 0.3, 0)), Vector3.one * 0.2, 2)
			burst(w, 2, {
				Texture = ID.RingWhite, Color = ColorSequence.new(YELLOW), Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0.05), Size = NumberSequence.new(4, 38), Transparency = NumberSequence.new(0, 1), Brightness = 4,
			})
		end
	end)
end

-- Screen feel ------------------------------------------------------------------
local shakeUntil, shakeTime, shakePower = 0, 1, 0
function FX.shake(power: number, time: number)
	if not FX.shakes then return end
	shakeUntil, shakeTime, shakePower = os.clock() + time, time, power
end
RunService:BindToRenderStep("CombatShake", Enum.RenderPriority.Camera.Value + 1, function()
	local left = (shakeUntil - os.clock()) / shakeTime
	local camera = workspace.CurrentCamera
	if left <= 0 or not camera then return end
	local p, t = shakePower * left * left, os.clock() * 38
	camera.CFrame *= CFrame.new(math.noise(t, 1) * p, math.noise(t, 9) * p, 0) * CFrame.Angles(0, 0, math.noise(t, 17) * p * 0.03)
end)

local wide = 0
function FX.punchFov(amount: number, time: number)
	local camera = workspace.CurrentCamera
	if not camera or not FX.shakes then return end
	camera.FieldOfView = Scene.view + wide - amount
	tween(camera, time, { FieldOfView = Scene.view + wide }, Enum.EasingStyle.Quint)
end

local widenings = 0
function FX.widen(amount: number, time: number) -- shows more of the sky for a while
	widenings += 1
	local mine = widenings
	wide = amount
	tween(workspace.CurrentCamera, 0.45, { FieldOfView = Scene.view + wide })
	task.delay(time, function()
		if widenings ~= mine then return end
		wide = 0
		tween(workspace.CurrentCamera, 0.6, { FieldOfView = Scene.view })
	end)
end
function FX.view(more: number) -- a wider view for as long as something very big stands there; 0 gives the usual one back
	Scene.view = 70 + more
	local camera = workspace.CurrentCamera
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then tween(camera, 1, { FieldOfView = Scene.view + wide }) end
end

function FX.screenFlash() -- one soft pulse, no strobing
	if not FX.flashes then return end
	local c = Instance.new("ColorCorrectionEffect")
	c.Brightness = 0.12
	c.Contrast = 0.5
	c.Saturation = -0.8
	c.TintColor = Color3.fromRGB(205, 225, 255)
	c.Parent = Lighting
	tween(c, 0.35, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	Later:AddItem(c, 0.4)
end

return FX
