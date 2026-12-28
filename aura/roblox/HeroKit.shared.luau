-- What the effects of the newer heroes are built of: shapes, ropes, serpents, lightning, smoke, floor pictures, auras. Client-side visuals only.
-- Shapes come from src/hero_meshes.py and src/titan_meshes.py and src/wave_dragon.py and src/ice_meshes.py and src/atom_meshes.py and src/wind_meshes.py and src/water_meshes.py and src/venom_meshes.py and src/stone_meshes.py (folder ReplicatedStorage.Shapes), pictures from src/hero_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Blocks = require(ReplicatedStorage:WaitForChild("UltBlocks")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local shapes = ReplicatedStorage:WaitForChild("Shapes")
local tween, during = Power.tween, Power.during
local rng = Random.new()
local Kit = { FX = FX, tween = tween, during = during, streak = Power.streak, sphere = Power.sphere, picture = Power.picture, Blocks = Blocks, rng = rng }

local function id(name: string): string return "rbxassetid://" .. name end
Kit.ID = {
	Glow = id("__GLOWWHITE__"), Ring = id("__RINGWHITE__"), Dust = id("__DUST__"), Flow = id("__FLOW__"), Stream = id("__STREAM__"), Bolt = id("__BOLT__"), BoltB = id("__BOLTB__"), Flake = id("__ICEFLAKE__"),
	Arm = id("__ARM__"), Scales = id("__SCALES__"), Chain = id("__CHAIN__"), Vine = id("__VINE__"), Smoke = id("__SMOKE__"), Splash = id("__SPLASH__"), Arc = id("__ARC__"), Blast = id("__BLAST__"),
	Flame = id("__FLAME__"), Wisp = id("__WISP__"), Twister = id("__TWISTER__"), Swirl = id("__SWIRL__"), Slash = id("__SLASHWHITE__"), Rune = id("__RUNE__"), Pool = id("__POOL__"), Crack = id("__CRACKWHITE__"),
	Puddle = id("__PUDDLE__"), Claw = id("__CLAW__"), Bubble = id("__BUBBLE__"), Feather = id("__FEATHER__"), Star = id("__STAR__"), Halo = id("__HALO__"), Wasp = id("__WASP__"), Hole = id("__HOLE__"),
	Eclipse = id("__ECLIPSE__"), Rift = id("__RIFT__"), Impact = id("__IMPACTWHITE__"),
}
local ID = Kit.ID
-- The pictures of src/nuke_textures.py. One that has no number yet (not uploaded) gives way to an older one; in the pretend world no picture has a number.
local function fresh(name: string, other: string): string return if string.match(ID.Glow, "%d$") and not string.match(name, "%d$") then other else id(name) end
ID.HoleDisc, ID.HoleHalo, ID.AccelRing, ID.PlasmaBeam, ID.Puff = fresh("__HOLEDISC__", ID.Swirl), fresh("__HOLEHALO__", ID.Ring), fresh("__ACCELRING__", ID.Ring), fresh("__PLASMABEAM__", ID.Stream), fresh("__NUKEPUFF__", ID.Smoke)
-- The same for those of src/wind_textures.py.
ID.Lines, ID.Leaf, ID.Scarf = fresh("__WINDLINES__", ID.Stream), fresh("__WINDLEAF__", ID.Feather), fresh("__STORMSCARF__", ID.Stream)
ID.SkyA, ID.SkyB, ID.SkyC, ID.Deck = fresh("__SKYPARTA__", ID.Flow), fresh("__SKYPARTB__", ID.Flow), fresh("__SKYPARTC__", ID.Flow), fresh("__CLOUDDECK__", ID.Flow) -- src/sky_pictures.py
ID.CloudA, ID.CloudB, ID.CloudC, ID.CloudD = fresh("__CLOUDPICA__", ID.Dust), fresh("__CLOUDPICB__", ID.Dust), fresh("__CLOUDPICC__", ID.Dust), fresh("__CLOUDPICD__", ID.Dust)
ID.Run, ID.Spray, ID.Net, ID.SeaFar, ID.Wet, ID.SeaRim = fresh("__WATERFLOW__", ID.Stream), fresh("__WATERSPRAY__", ID.Splash), fresh("__SEANET__", ID.Flow), fresh("__SEAFAR__", ID.Flow), fresh("__WATERWET__", ID.Puddle), fresh("__SEARIM__", ID.Halo) -- src/water_textures.py
ID.Venom, ID.Veins, ID.Hide = fresh("__VENOMFLOW__", ID.Stream), fresh("__VENOMVEINS__", ID.Vine), fresh("__VIPERSKIN__", ID.Scales) -- src/venom_textures.py
ID.Mirror, ID.Petal, ID.Shed, ID.NightFar = fresh("__VENOMPOOL__", ID.Puddle), fresh("__NIGHTPETAL__", ID.Feather), fresh("__SHEDSKIN__", ID.Scales), fresh("__NIGHTFAR__", ID.Flow)
ID.LineA, ID.LineB, ID.LineC, ID.Scar, ID.Burn = fresh("__STORMLINEA__", ID.Bolt), fresh("__STORMLINEB__", ID.BoltB), fresh("__STORMLINEC__", ID.Bolt), fresh("__STORMSCAR__", ID.Bolt), fresh("__STORMBURN__", ID.Crack) -- src/storm_textures.py
ID.Soot, ID.Plus, ID.Minus, ID.Shade, ID.StormFar = fresh("__STORMSOOT__", ID.Crack), fresh("__STORMPLUS__", ID.Star), fresh("__STORMMINUS__", ID.Glow), fresh("__STORMSHADE__", ID.Glow), fresh("__STORMFAR__", ID.Flow)
ID.Riven, ID.Seam, ID.Crater = fresh("__STONERIFT__", ID.Crack), fresh("__STONESEAM__", ID.Stream), fresh("__STONECRATER__", ID.Crack) -- src/stone_textures.py
ID.DawnRay, ID.DawnSeam, ID.DawnCrack, ID.DawnPanes, ID.DawnChip = fresh("__DAWNSHINE__", ID.Stream), fresh("__DAWNSEAM__", ID.Stream), fresh("__DAWNSPLIT__", ID.Crack), fresh("__DAWNPANES__", ID.Flow), fresh("__DAWNCHIP__", ID.Star) -- src/dawn_textures.py
ID.FiendTail, ID.FiendArm, ID.FiendPrint, ID.FiendThread, ID.FiendRift = fresh("__FIENDTAIL__", ID.Arm), fresh("__VOIDARM__", fresh("__FIENDARM__", ID.Arm)), fresh("__VOIDPRINT__", fresh("__FIENDPRINT__", ID.Claw)), fresh("__VOIDTHREAD__", fresh("__FIENDTHREAD__", ID.Chain)), fresh("__VOIDRIFT__", fresh("__FIENDRIFT__", ID.Hole)) -- src/fiend_textures.py
ID.FiendWater, ID.FiendDeep, ID.FiendWood, ID.FiendAsh, ID.FiendFar = fresh("__VOIDWATER__", fresh("__FIENDWATER__", ID.Pool)), fresh("__VOIDDEEP__", fresh("__FIENDDEEP__", ID.Flow)), fresh("__VOIDWOOD__", fresh("__FIENDWOOD__", ID.Flow)), fresh("__VOIDASH__", fresh("__FIENDASH__", ID.Star)), fresh("__VOIDFAR__", fresh("__FIENDFAR__", ID.Flow))
ID.PrismWheel, ID.PrismEye, ID.PrismFrame, ID.PrismPlume, ID.PrismCut = fresh("__PRISMWHEEL__", ID.Halo), fresh("__PRISMEYE__", ID.Swirl), fresh("__PRISMFRAME__", ID.Star), fresh("__PRISMPLUME__", ID.Stream), fresh("__PRISMCUT__", ID.Slash) -- src/prism_textures.py
ID.PrismSwirl = fresh("__PRISMSWIRL__", ID.PrismDisk) -- light bent into threads round the black hole
ID.PrismRift = fresh("__PRISMRIFT__", ID.Slash) -- a tear in the air
ID.PrismHole, ID.PrismDisk, ID.PrismCloud = fresh("__PRISMHOLE__", ID.Halo), fresh("__PRISMDISK__", ID.Swirl), fresh("__PRISMCLOUD__", ID.Swirl) -- the black hole of the thief
ID.VoidSkin = fresh("__VOIDSKIN__", "") -- src/void_textures.py: the same in violet, and the palette for the shapes of his powers
ID.DawnSun, ID.DawnFar, ID.DawnShadeA, ID.DawnShadeB = fresh("__DAWNSUN__", ID.Glow), fresh("__DAWNFAR__", ID.Flow), fresh("__DAWNSHADEA__", ID.Glow), fresh("__DAWNSHADEB__", ID.Glow)
task.spawn(function()
	local list: { Instance } = {}
	for _, texture in ID do
		if texture == "" then continue end
		local d = Instance.new("Decal")
		d.Texture = texture
		table.insert(list, d)
	end
	for _, item in shapes:GetChildren() do table.insert(list, item) end -- the first one must not be a grey lump
	game:GetService("ContentProvider"):PreloadAsync(list)
	local pictures = {}
	for _, texture in ID do table.insert(pictures, texture) end
	task.wait(1)
	Kit.develop(pictures, 5)
	Kit.dress()
end)

local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
Kit.UP, Kit.FLAT = UP, FLAT
local C, A = CFrame.new, CFrame.Angles
local function up(y: number): Vector3 return Vector3.new(0, y, 0) end
local function around(angle: number, radius: number, y: number?): Vector3 return Vector3.new(math.cos(angle) * radius, y or 0, math.sin(angle) * radius) end
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Kit.up, Kit.around, Kit.smooth = up, around, smooth
local function range(a: number, b: number?): NumberRange return NumberRange.new(a, b or a) end
local function seq(...: number): NumberSequence -- values at equal distances
	local list, keys = { ... }, {}
	if #list == 1 then return NumberSequence.new(list[1]) end
	for i, v in list do table.insert(keys, NumberSequenceKeypoint.new((i - 1) / (#list - 1), v)) end
	return NumberSequence.new(keys)
end
local function colors(...: Color3): ColorSequence
	local list, keys = { ... }, {}
	if #list == 1 then return ColorSequence.new(list[1]) end
	for i, v in list do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#list - 1), v)) end
	return ColorSequence.new(keys)
end
Kit.range, Kit.seq, Kit.colors = range, seq, colors
local BOOK = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot }
local function with(a: { [string]: any }, b: { [string]: any }?): { [string]: any }
	local out = table.clone(a)
	for key, value in b or {} do out[key] = value end
	return out
end
Kit.with, Kit.BOOK = with, BOOK
local PUFF = if ID.Puff == ID.Smoke then BOOK.FlipbookLayout else Enum.ParticleFlipbookLayout.Grid8x8
local function boxless(props: { [string]: any }?): { [string]: any }? -- `box` is for the carrier, not for the particles
	if not props or not props.box then return props end
	local out = table.clone(props)
	out.box = nil
	return out
end

-- Sizes of pictures are given as their full width here, Roblox wants half of it. Soft glows keep their number: only their middle can be seen.
local function sized(props: { [string]: any }): { [string]: any }
	if not props.Size or props.Texture == ID.Glow or props.Texture == ID.Star then return props end
	local keys = {}
	for _, k in props.Size.Keypoints do table.insert(keys, NumberSequenceKeypoint.new(k.Time, k.Value / 2, k.Envelope / 2)) end
	return with(props, { Size = NumberSequence.new(keys) })
end
local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter return Power.emitter(parent, sized(props)) end
local function burst(parent: Instance, count: number, props: { [string]: any }) FX.burst(parent, count, sized(props)) end
Kit.emitter, Kit.burst = emitter, burst
function Kit.ring(at: Vector3, from: number, to: number, time: number, a: Color3, b: Color3) Power.shockRing(at, from / 2, to / 2, time, a, b) end

-- What the shared parts of an ultimate need to know about the newer heroes.
local FIRE, FROST = id("__BOOMFIRE__"), id("__BOOMICE__")
local BOOMS: { [string]: { any } } = { -- coloured explosions have depth, a grey one that is only dyed looks flat
	demon = { FIRE, Color3.fromRGB(255, 96, 150) }, earth = { FIRE, Color3.fromRGB(232, 188, 150) }, bolt = { FIRE, Color3.fromRGB(255, 226, 150) }, poison = { FROST, Color3.fromRGB(150, 96, 210) },
	water = { FROST, Color3.fromRGB(150, 230, 255) }, wind = { FROST, Color3.fromRGB(128, 190, 176) }, light = { FIRE, Color3.fromRGB(255, 240, 190) }, void = { FROST, Color3.fromRGB(120, 180, 255) },
}
for kind, hero in Heroes.list do
	if not Blocks.STYLES[kind] then
		local boom = BOOMS[kind]
		Blocks.STYLES[kind] = {
			name = hero.title or hero.powers.ult.name, boom = if boom then boom[1] else ID.Blast, ground = ID.Crack, pale = hero.pale, main = hero.main, deep = hero.deep,
			tint = Color3.new(1, 1, 1):Lerp(hero.main, 0.22), rock = hero.dark:Lerp(Color3.fromRGB(110, 105, 110), 0.45), cloud = if boom then boom[2] else hero.main, shine = 1.2,
		}
	end
end

-- Shapes --------------------------------------------------------------------------------------------------
-- They were modelled round a useful point (the wrist, the shoulder, the foot), a MeshPart only knows the middle of its box: this is the way from one to the other.
local OFFSET: { [string]: Vector3 } = {
	AtomCell = Vector3.zero,
	AtomReactor = Vector3.zero,
	AtomPalm = Vector3.new(0.061, 0.144, 0.040), AtomPalmL = Vector3.new(-0.061, 0.144, 0.040),
	AtomVeins = Vector3.new(0, 0.010, 0.002),
	AtomCluster = Vector3.new(0.030, 0, -0.003),
	AbyssEye = Vector3.new(0, 0.000, 0),
	Boulder = Vector3.new(0.015, 0.002, 0.014),
	Crescent = Vector3.new(0, 0.000, 0.042),
	Crown = Vector3.new(0.001, 0.248, -0.018),
	DemonGrip = Vector3.new(0.030, 0.098, 0.175),
	DemonHand = Vector3.new(0.029, 0.233, 0.103),
	Drop = Vector3.new(0, 0.500, 0),
	EyeLid = Vector3.new(0, 0.278, 0.076),
	FrostBall = Vector3.new(-0.073, 0.013, 0.009),
	HolySword = Vector3.new(0, 0.493, 0),
	Horns = Vector3.new(0.002, 0.341, 0.001),
	IceBall = Vector3.new(-0.023, -0.050, 0.042),
	IceBlade = Vector3.new(0, 0.400, -0.002),
	IceBladeCore = Vector3.new(0, 0.495, 0),
	IceBurst = Vector3.new(0.020, 0.375, -0.002),
	IceCrown = Vector3.new(0.008, 0.483, 0.043),
	IceGauntlet = Vector3.new(-0.113, 0.157, 0),
	IceMirror = Vector3.new(0, 0.549, 0.038),
	IceMirrorGlass = Vector3.new(0, 0.500, 0),
	IcePauldron = Vector3.new(-0.384, 0.286, -0.003),
	IceSpear = Vector3.new(0, 0, 0),
	IceSpireA = Vector3.new(0.014, 0.490, 0.021),
	IceSpireB = Vector3.new(-0.019, 0.490, -0.005),
	IceTomb = Vector3.new(-0.014, 0.467, 0.033),
	IceWave = Vector3.new(0.001, 0.530, -0.310),
	LeviJaw = Vector3.new(0.001, -0.016, 0.175),
	LeviTop = Vector3.new(0, 0.093, 0.064),
	LightSpear = Vector3.new(-0.001, 0.000, 0),
	Lotus = Vector3.new(0, 0.222, 0.009),
	Shard = Vector3.new(-0.004, 0.000, -0.012),
	Shark = Vector3.new(0.000, 0.086, -0.016),
	ShieldBall = Vector3.new(0, 0.000, 0),
	SnakeJaw = Vector3.new(0, -0.016, 0.235),
	SnakeTop = Vector3.new(-0.005, 0.043, 0.068),
	StoneFist = Vector3.new(0.015, -0.148, 0.023),
	StonePalm = Vector3.new(0.089, 0.266, 0.005),
	StonePalmL = Vector3.new(-0.089, 0.266, 0.005),
	StonePillar = Vector3.new(-0.006, 0.513, -0.032),
	Thorn = Vector3.new(0.003, 0.490, 0.076),
	TitanArm = Vector3.new(0.008, -0.392, -0.119),
	TitanArmCore = Vector3.new(0.006, -0.391, 0.025),
	TitanForearm = Vector3.new(0, -0.459, -0.167),
	TitanForearmCore = Vector3.new(-0.009, -0.475, 0.003),
	TitanHand = Vector3.new(-0.007, -0.316, 0.143),
	TitanHandCore = Vector3.new(-0.005, -0.301, 0.110),
	TitanHead = Vector3.new(0, 0.330, 0.151),
	TitanHeadCore = Vector3.new(0.000, 0.054, 0.112),
	TitanShin = Vector3.new(0.000, -0.465, 0.068),
	TitanShinCore = Vector3.new(0.005, -0.474, 0.166),
	TitanThigh = Vector3.new(0.014, -0.351, 0.039),
	TitanThighCore = Vector3.new(-0.004, -0.362, 0.044),
	TitanTorso = Vector3.new(0, 0.829, -0.160),
	TitanTorsoCore = Vector3.new(-0.009, 0.694, -0.007),
	Torus = Vector3.new(0, 0.000, 0),
	Tsunami = Vector3.new(0, 0.363, -0.049),
	VineCoil = Vector3.new(-0.018, 0.476, -0.020),
	Wing = Vector3.new(-0.554, 0.205, 0.016),
	HawkBody = Vector3.new(0.000, -0.037, -0.208),
	HawkWing = Vector3.new(-0.785, -0.019, -0.346),
	HawkWingL = Vector3.new(0.785, -0.019, -0.346),
	HawkTip = Vector3.new(-1.062, -0.004, -0.401),
	HawkTipL = Vector3.new(1.062, -0.004, -0.401),
	WindMantle = Vector3.new(0.000, -0.121, -0.057),
	WindBlade = Vector3.new(0.000, 0.000, 0.561),
	StormCloak1 = Vector3.new(0.000, -0.374, 0.178),
	StormCloak2 = Vector3.new(0.000, -0.385, 0.142),
	StormCloak3 = Vector3.new(0.000, -0.395, 0.104),
	StormCloak4 = Vector3.new(0.000, -0.416, 0.065),
	StormCloak5 = Vector3.new(0.000, -0.437, 0.047),
	StormCloak6 = Vector3.new(-0.013, -0.737, 0.020),
	SeaShark = Vector3.new(0.000, 0.179, 0.236),
	SeaSharkTail = Vector3.new(0.000, 0.220, -0.599),
	SeaSharkJaw = Vector3.new(0.000, -0.020, 0.187),
	WhaleBody = Vector3.new(0.000, 0.053, 0.272),
	WhaleJaw = Vector3.new(0.000, -0.263, 0.630),
	WhaleTail = Vector3.new(0.000, 0.001, -0.664),
	WhaleFin = Vector3.new(-0.748, -0.060, -0.141),
	WhaleFinL = Vector3.new(0.748, -0.060, -0.141),
	OceanWave = Vector3.new(0.000, 0.542, -0.527),
	SeaDrop = Vector3.new(-0.007, 0.117, 0.000),
	ViperTop = Vector3.new(0.000, 0.010, 0.105),
	ViperJaw = Vector3.new(0.000, -0.088, 0.415),
	StingLink = Vector3.new(0.000, 0.068, 0.583),
	StingTip = Vector3.new(0.000, 0.120, 0.894),
	NightPetal = Vector3.new(0.000, 0.368, 0.366),
	NightBloom = Vector3.new(0.000, 0.428, 0.000),
	NightBud = Vector3.new(0.000, 0.479, 0.009),
	RockFist = Vector3.new(-0.094, 0.016, 0.002),

	RockPlateA = Vector3.new(-0.004, -0.020, 0.815),

	RockPlateB = Vector3.new(-0.018, -0.079, 0.917),

	RockSlab = Vector3.new(0.012, 0.008, -0.075),

	RockLump = Vector3.new(0.052, 0.062, 0.023),

	RockRidge = Vector3.new(-0.015, 0.121, -0.003),

	CanyonA = Vector3.new(-0.000, -0.502, -0.120),

	CanyonB = Vector3.new(-0.000, -0.503, -0.073),

	CanyonVein = Vector3.new(0.305, -0.407, 0.000),

	GolemTorso = Vector3.new(0.006, -0.422, -0.028),

	GolemHead = Vector3.new(-0.005, 0.315, 0.093),

	GolemEyes = Vector3.new(-0.000, 0.290, 0.300),

	GolemArm = Vector3.new(0.019, -0.490, -0.010),

	GolemFore = Vector3.new(0.003, -0.490, -0.004),

	FiendHorns = Vector3.new(0, 0.642, 0.075), -- src/fiend_meshes.py
	FiendCage = Vector3.new(-0.003, 0.152, -0.122),
	FiendHeart = Vector3.new(-0.004, 0.090, 0.010),
	FiendCoil = Vector3.zero, -- src/tendril_meshes.py: these are laid by their bones
	FiendCoilCore = Vector3.zero,
	FiendLash = Vector3.zero,
	FiendLashCore = Vector3.zero,
	FiendGreat = Vector3.zero,
	FiendGreatCore = Vector3.zero,
	FiendGauntlet = Vector3.new(0, -0.156, 0.167),
	FiendPauldron = Vector3.new(-0.002, 0.283, 0.460),
	FiendHand = Vector3.new(0.024, 0.266, 0.187),
	FiendFist = Vector3.new(0.046, 0.058, 0.214),
	FiendGate = Vector3.new(0, 1.237, -0.030),
	FiendTorso = Vector3.new(0, -0.376, -0.135),
	FiendHead = Vector3.new(-0.005, 0.735, 0.023),
	FiendArm = Vector3.new(0.001, -0.495, -0.098),
	FiendFore = Vector3.new(0, -0.467, -0.077),
	FiendShroud = Vector3.new(0.009, -0.935, 0.002),
	DawnPlate = Vector3.new(0, -0.062, 0.043), -- src/dawn_meshes.py
	DawnPauldron = Vector3.new(0.001, 0.095, 0.460),
	DawnBracer = Vector3.new(-0.002, 0.099, 0.031),
	DawnSplinter = Vector3.new(-0.010, -0.003, 0),
	DawnFeatherA = Vector3.new(-0.054, 0.495, 0),
	DawnFeatherB = Vector3.new(-0.054, 0.495, 0),
	DawnPrism = Vector3.new(0, 0, 0),
	DawnPost = Vector3.new(0, -0.120, 0),
	DawnBeam = Vector3.new(0, -0.015, 0),
	DawnPan = Vector3.new(0, -0.564, -0.002),
	DawnFrame = Vector3.new(0, 0.878, 0),
	DawnGlass = Vector3.new(0, 0.749, 0),
	DawnSword = Vector3.new(0, 0.425, 0),
	DawnChip = Vector3.new(0, 0, 0),
	PrismShardA = Vector3.new(-0.110, 0.499, 0.000), -- src/prism_meshes.py
	PrismShardB = Vector3.new(-0.057, 0.499, 0.000),
	PrismCoreA = Vector3.new(-0.093, 0.483, 0.000),
	PrismCoreB = Vector3.new(-0.065, 0.491, 0.000),
	PrismBone = Vector3.new(-0.541, 0.456, -0.005),
	PrismBoneLit = Vector3.new(-0.512, 0.351, 0.000),
	PrismBoneL = Vector3.new(0.541, 0.456, -0.005),
	PrismBoneLitL = Vector3.new(0.512, 0.351, 0.000),
	PrismBrand = Vector3.new(0.000, 0.423, 0.000), -- the new sword
	PrismBrandLit = Vector3.new(0.000, 0.414, 0.000),
	PrismHilt = Vector3.new(0.000, 0.026, 0.000),
	PrismHiltLit = Vector3.new(0.000, 0.365, 0.000),
	PrismSplinter1 = Vector3.new(0.000, 0.256, 0.000),
	PrismSplinter1Lit = Vector3.new(0.000, 0.212, 0.000),
	PrismSplinter2 = Vector3.new(0.000, 0.479, 0.000),
	PrismSplinter2Lit = Vector3.new(0.000, 0.437, 0.000),
	PrismSplinter3 = Vector3.new(0.000, 0.679, 0.000),
	PrismSplinter3Lit = Vector3.new(0.000, 0.637, 0.000),
	PrismSplinter4 = Vector3.new(0.000, 0.936, 0.000),
	PrismSplinter4Lit = Vector3.new(0.000, 0.918, 0.000),
	LandSodA = Vector3.new(0.011, -0.294, -0.008), -- src/land_meshes.py
	LandSodB = Vector3.new(-0.001, -0.380, -0.013),
	LandTree = Vector3.new(-0.000, 0.481, -0.006),
	PrismPlate = Vector3.new(0.000, -0.049, 0.084),
	PrismPlateLit = Vector3.new(0.006, -0.049, 0.152),
	PrismPauldron = Vector3.new(0.011, 0.490, 0.526),
	PrismPauldronLit = Vector3.new(-0.003, 0.496, 0.539),
	PrismPauldronL = Vector3.new(-0.011, 0.490, 0.526),
	PrismPauldronLitL = Vector3.new(0.003, 0.496, 0.539),
	PrismBracer = Vector3.new(0.001, 0.161, 0.090),
	PrismBracerLit = Vector3.new(0.000, 0.573, 0.251),
	PrismCrown = Vector3.new(0.000, 1.283, -0.017),
	PrismCrownLit = Vector3.new(0.000, 1.294, 0.040),
	PrismCrystal = Vector3.new(0.025, 0.000, 0.000),
	PrismHand = Vector3.new(0.158, 0.608, -0.020),
	PrismHandLit = Vector3.new(0.162, 0.826, -0.068),
	PrismArc = Vector3.new(0.000, 0.411, 0.000),
	PrismArrow = Vector3.new(0.000, 0.500, 0.000),
	VoidFeatherA = Vector3.new(-0.077, 0.500, 0.000), -- src/void_meshes.py
	VoidFeatherB = Vector3.new(-0.044, 0.500, 0.000),
	VoidWing = Vector3.new(-0.699, 0.324, 0.005),
	VoidWingL = Vector3.new(0.699, 0.324, 0.005),
	VoidBlade = Vector3.new(0.000, 0.415, 0.000),
	VoidPlate = Vector3.new(0.000, -0.049, 0.107),
	VoidPauldron = Vector3.new(-0.003, 0.324, 0.482),
	VoidPauldronL = Vector3.new(0.003, 0.324, 0.482),
	VoidBracer = Vector3.new(0.012, 0.441, 0.199),
	VoidCrown = Vector3.new(0.000, 0.979, 0.064),
	VoidPane = Vector3.new(0.000, 0.000, 0.000),
	VoidComet = Vector3.new(0.000, 0.000, 0.000),
	StormRod = Vector3.new(-0.021, 0.000, 0.000), -- src/storm_meshes.py
	StormBracer = Vector3.new(-0.001, 0.010, 0.151),
	StormPauldron = Vector3.new(-0.004, 0.020, 0.427),
	StormDrum = Vector3.new(0, 0, 0),
	BoltLimbA = Vector3.new(0.066, 0.052, 0.050),
	BoltLimbB = Vector3.new(-0.054, -0.073, 0.004),
	BoltLimbC = Vector3.new(0.121, -0.003, 0.039),

	WyrmBody = Vector3.new(0, 0.156, -0.060),
	WyrmBodyCore = Vector3.new(0, 0, 0),
	WyrmClaw = Vector3.new(0, -0.378, 0.061),
	WyrmHead = Vector3.new(0, 0.330, -0.028),
	WyrmHeadCore = Vector3.new(0, 0.050, 0.059),
	WyrmJaw = Vector3.new(0, -0.064, 0.225),
	WyrmJawCore = Vector3.new(0, 0.004, 0.300),
	WyrmTail = Vector3.new(-0.013, 0.043, -0.206),
}
-- The shape of that name, or a plain spire while the meshes of a newer hero are not in the place yet: a missing picture must not break the game.
function Kit.shape(name: string): MeshPart return (shapes:FindFirstChild(name) or shapes:FindFirstChild("IceSpireB")) :: MeshPart end
local TURN = A(0, math.pi, 0) -- the importer turns everything half round
-- Where the part has to be so that the shape stands at `cf`: its top is up, it looks along -Z. `scale`: a number or one for each axis.
local function place(name: string, cf: CFrame, scale: any): (CFrame, Vector3)
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * scale
	local shape = Kit.shape(name)
	return cf * TURN * C(OFFSET[shape.Name] * s), shape.Size * s
end
Kit.place = place
function Kit.mesh(name: string, cf: CFrame, scale: any, life: number, props: { [string]: any }?): MeshPart
	local part = Kit.shape(name):Clone()
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	part.CFrame, part.Size = place(name, cf, scale)
	for key, value in props or {} do (part :: any)[key] = value end
	part.Parent = workspace
	Later:AddItem(part, life)
	return part
end
-- The first wave must not be over before its shape has come: a hardly visible speck of every shape that somebody's hero uses hangs in front of the camera, so it is ready
-- on the graphics card (see BeamPictures in CombatFX).
local USES: { [string]: { string } } = {
	dragon = { "Drop", "Torus", "LeviTop", "LeviJaw", "IceSpireA", "Thorn", "Boulder", "WyrmHead", "WyrmHeadCore", "WyrmJaw", "WyrmJawCore", "WyrmBody", "WyrmBodyCore", "WyrmClaw", "WyrmTail" }, ice = { "FrostBall", "IceSpireA", "IceSpireB", "IcePauldron", "IceGauntlet", "IceCrown", "IceWave", "IceSpear", "IceMirror", "IceMirrorGlass", "IceBall", "IceBlade", "IceBladeCore", "IceTomb", "IceBurst" }, atom = { "Torus" }, wind = { "Crescent", "Torus" },
	atom = { "AtomReactor", "AtomVeins", "AtomCluster", "AtomCell", "AtomPalm", "AtomPalmL" },
	wind = { "WindMantle", "StormCloak1", "StormCloak2", "StormCloak3", "StormCloak4", "StormCloak5", "StormCloak6", "HawkBody", "HawkWing", "HawkWingL", "HawkTip", "HawkTipL", "WindBlade", "Boulder" },
	water = { "SeaShark", "SeaSharkTail", "SeaSharkJaw", "WhaleBody", "WhaleJaw", "WhaleTail", "WhaleFin", "WhaleFinL", "OceanWave", "SeaDrop", "ShieldBall" }, poison = { "ViperTop", "ViperJaw", "StingLink", "StingTip", "NightPetal", "NightBloom", "NightBud", "Drop" }, earth = { "RockFist", "RockPlateA", "RockPlateB", "RockSlab", "RockLump", "RockRidge", "CanyonA", "CanyonB", "CanyonVein", "GolemTorso", "GolemHead", "GolemEyes", "GolemArm", "GolemFore" },
	void = { "PrismShardA", "PrismShardB", "PrismCoreA", "PrismCoreB", "PrismBone", "PrismBoneLit", "PrismBoneL", "PrismBoneLitL", "PrismBrand", "PrismBrandLit", "PrismHilt", "PrismHiltLit", "PrismSplinter1", "PrismSplinter1Lit", "PrismSplinter2", "PrismSplinter2Lit", "PrismSplinter3", "PrismSplinter3Lit", "PrismSplinter4", "PrismSplinter4Lit", "PrismPlate", "PrismPlateLit", "PrismPauldron", "PrismPauldronLit", "PrismPauldronL", "PrismPauldronLitL", "PrismBracer", "PrismBracerLit", "PrismCrown", "PrismCrownLit", "PrismCrystal", "PrismHand", "PrismHandLit", "PrismArc", "PrismArrow", "VoidPane", "VoidComet", "LandSodA", "LandSodB", "LandTree" },
	bolt = { "StormRod", "StormBracer", "StormPauldron", "StormDrum", "BoltLimbA", "BoltLimbB", "BoltLimbC" }, light = { "DawnPlate", "DawnPauldron", "DawnBracer", "DawnSplinter", "DawnFeatherA", "DawnFeatherB", "DawnPrism", "DawnPost", "DawnBeam", "DawnPan", "DawnFrame", "DawnGlass", "DawnSword", "DawnChip" }, demon = { "FiendCoil", "FiendCoilCore", "FiendLash", "FiendLashCore", "FiendGreat", "FiendGreatCore", "FiendHorns", "FiendCage", "FiendHeart", "FiendGauntlet", "FiendPauldron", "FiendHand", "FiendFist", "FiendGate", "FiendTorso", "FiendHead", "FiendArm", "FiendFore", "FiendShroud" },
	titan = { "TitanHead", "TitanHeadCore", "TitanTorso", "TitanTorsoCore", "TitanArm", "TitanArmCore", "TitanForearm", "TitanForearmCore", "TitanHand", "TitanHandCore", "TitanThigh", "TitanThighCore", "TitanShin", "TitanShinCore", "Boulder", "Shard" },
}
-- The same for the pictures of particles: one that nobody has looked at for a while is taken off the graphics card again and comes back seconds late. So those of every hero in
-- the place keep flying along the lower edge of what the camera sees, too small and too faint for an eye.
local FILMS = { Smoke = true, Splash = true, Arc = true, Flame = true, Wisp = true, Twister = true, Spray = true } -- pictures of 4 x 4 steps
local PICTURES: { [string]: { string } } = {
	dragon = { "Flame", "Smoke", "Splash" }, ice = { "Flake", "Smoke", "Splash" }, atom = { "Puff", "Ring", "Smoke" }, wind = { "Leaf", "Smoke", "Dust", "Feather" }, water = { "Spray", "Bubble", "Dust" },
	poison = { "Spray", "Petal", "Smoke", "Dust" }, earth = { "CloudA", "CloudB", "CloudC", "Dust" }, bolt = { "CloudA", "CloudB", "Plus", "Minus", "Dust" }, light = { "DawnChip", "Dust" }, demon = { "FiendAsh", "FiendPrint", "Dust" }, void = { "PrismFrame", "DawnChip", "Star" },
}
local specks: { [string]: BasePart } = {}
local gallery: Part? = nil
local shown: { [string]: boolean } = {}
local function show(texture: string, layout: Enum.ParticleFlipbookLayout?)
	if shown[texture] then return end
	shown[texture] = true
	emitter(gallery :: Part, { Texture = texture, FlipbookLayout = layout or Enum.ParticleFlipbookLayout.None, Rate = 1, Lifetime = range(4), Speed = range(0), Size = seq(0.12), Transparency = seq(0.98), LockedToPart = true })
end
function Kit.warm(kind: string)
	local first = next(specks) == nil
	if not gallery then
		local part = Instance.new("Part")
		part.Name, part.Transparency, part.Size, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "PictureSpecks", 1, Vector3.new(6, 0.1, 0.1), true, false, false, false, false
		part.Parent = workspace
		gallery = part
	end
	for _, name in PICTURES[kind] or {} do show(ID[name], if name == "Puff" then PUFF elseif FILMS[name] then BOOK.FlipbookLayout elseif name == "Wasp" then Enum.ParticleFlipbookLayout.Grid2x2 else nil) end
	local style = Blocks.STYLES[kind]
	if style and style.boom then show(style.boom, BOOK.FlipbookLayout) end -- the explosion of the ultimate
	for _, name in USES[kind] or {} do
		if specks[name] then continue end
		local part = Kit.shape(name):Clone()
		part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "ShapeSpeck", true, false, false, false, false
		part.Size, part.Transparency, part.Parent = part.Size * math.min(0.03, 0.12 / part.Size.Magnitude), 0.96, workspace
		specks[name] = part
	end
	if not first then return end
	task.spawn(function()
		while true do
			local eye = workspace.CurrentCamera.CFrame
			for _, part in specks do part.CFrame = eye * C(0, 0, -6) end
			if gallery then gallery.CFrame = eye * C(0, -3.4, -6) end
			task.wait(0.4)
		end
	end)
end
function Kit.put(part: BasePart, cf: CFrame, scale: any)
	local goal, size = place(part.Name, cf, scale)
	part.CFrame = goal
	if (part.Size - size).Magnitude > 0.01 then part.Size = size end
end
function Kit.move(part: BasePart, time: number, cf: CFrame, scale: any, style: Enum.EasingStyle?)
	local goal, size = place(part.Name, cf, scale)
	tween(part, time, { CFrame = goal, Size = size }, style)
end
function Kit.hide(part: BasePart) part.CFrame = C(0, -500, 0) end
function Kit.neon(color: Color3, clear: number?): { [string]: any } return { Material = Enum.Material.Neon, Color = color, Transparency = clear or 0 } end -- only for shapes without a picture: Crown, Crescent, Drop, Torus
-- Dark stone gets lost in the night: a warm edge and a little fill bring its shape out. Gives back a function that takes the parts one after another; weak devices go without.
function Kit.rim(life: number, fill: Color3, edge: Color3, clear: number?): (BasePart) -> BasePart
	if FX.quality < 0.6 then return function(part) return part end end
	local group, rim = Instance.new("Model"), Instance.new("Highlight")
	group.Name = "Rim"
	rim.DepthMode, rim.FillColor, rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = Enum.HighlightDepthMode.Occluded, fill, clear or 0.8, edge, 0.2
	rim.Parent, group.Parent = group, workspace
	Later:AddItem(group, life)
	return function(part)
		if group.Parent then part.Parent = group end
		return part
	end
end
-- A frame at `at` whose top points along `top` and that looks as much along `look` as it can.
function Kit.upright(at: Vector3, top: Vector3, look: Vector3): CFrame
	top = if top.Magnitude > 0.001 then top.Unit else UP
	local side = look:Cross(top)
	if side.Magnitude < 0.01 then side = Vector3.xAxis:Cross(top) end
	if side.Magnitude < 0.01 then side = Vector3.zAxis:Cross(top) end
	side = side.Unit
	return CFrame.fromMatrix(at, side, top, side:Cross(top))
end
function Kit.yaw(look: Vector3): number return math.atan2(-look.X, -look.Z) end
function Kit.yawed(look: Vector3): CFrame return A(0, Kit.yaw(look), 0) end
-- A shape that shoots out of the floor, stays and sinks again. `foot`: where it stands, its top is where it grows to.
function Kit.grow(name: string, foot: CFrame, scale: any, time: number, stay: number, props: { [string]: any }?): MeshPart
	local tall = (Kit.shape(name) :: BasePart).Size.Y * (if typeof(scale) == "Vector3" then scale.Y else scale)
	local part = Kit.mesh(name, foot * C(0, -tall * 1.05, 0), scale, time + stay + 0.6, props)
	Kit.move(part, time, foot, scale, Enum.EasingStyle.Back)
	task.delay(time + stay, function() if part.Parent then Kit.move(part, 0.5, foot * C(0, -tall * 1.15, 0), scale, Enum.EasingStyle.Quad) end end)
	return part
end

-- Particles ------------------------------------------------------------------------------------------------
local function spot(at: any, size: any, life: number): Part
	return FX.anchor(if typeof(at) == "CFrame" then at else C(at), if typeof(size) == "Vector3" then size else Vector3.one * size, life)
end
Kit.spot = spot
function Kit.flip(at: any, texture: string, size: number, life: number, color: ColorSequence, more: { [string]: any }?, count: number?) -- pictures that play once
	burst(spot(at, 0.2, life + 0.3), count or 1, with(with({
		Texture = texture, Color = color, LightEmission = 0.4, Brightness = 2, Lifetime = range(life * 0.85, life), Speed = range(0), Rotation = range(0, 360), Size = seq(size * 0.6, size), ZOffset = 1,
	}, BOOK), more))
end
function Kit.smoke(at: any, count: number, size: number, speed: number, life: number, color: ColorSequence, more: { [string]: any }?)
	burst(spot(at, (more and more.box) or size * 0.3, life + 0.4), count, with(with({
		Texture = ID.Smoke, Color = color, LightEmission = 0.05, LightInfluence = 0.15, Brightness = 1, Lifetime = range(life * 0.6, life), Speed = range(speed * 0.4, speed), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Rotation = range(0, 360), RotSpeed = range(-30, 30), Size = seq(size * 0.5, size, size * 1.25), Transparency = seq(0.25, 0.5, 1),
	}, BOOK), boxless(more)))
end
-- A billow of a nuclear blast: white hot, then fire, then dark smoke that comes apart; the picture has its own colours. Gives the settings of one particle.
function Kit.fume(size: number, life: number, more: { [string]: any }?): { [string]: any }
	return with({
		Texture = ID.Puff, Color = if ID.Puff == ID.Smoke then ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 180)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(230, 90, 110)), ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 45, 120)) }) else ColorSequence.new(Color3.new(1, 1, 1)),
		FlipbookLayout = PUFF, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, LightEmission = 0.1, LightInfluence = 0, Brightness = 1.1, Lifetime = range(life * 0.85, life), Speed = range(0), SpreadAngle = Vector2.new(180, 180), Drag = 4,
		Rotation = range(-35, 35), RotSpeed = range(-12, 12), Size = seq(size * 0.5, size, size * 1.25), Transparency = seq(0, 0, 0.35),
	}, more)
end
function Kit.billow(at: any, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	burst(spot(at, size * 0.25, life + 0.3), count, Kit.fume(size, life, with({ Speed = range(speed * 0.4, speed) }, more)))
end
function Kit.mist(at: any, count: number, size: number, speed: number, life: number, color: ColorSequence, more: { [string]: any }?) -- thin and soft, for water and wind
	burst(spot(at, (more and more.box) or size * 0.3, life + 0.4), count, with({
		Texture = ID.Dust, Color = color, LightEmission = 0.3, LightInfluence = 0, Brightness = 1.2, Lifetime = range(life * 0.6, life), Speed = range(speed * 0.4, speed), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Rotation = range(0, 360), RotSpeed = range(-40, 40), Size = seq(size * 0.5, size, size * 1.3), Transparency = seq(0.6, 0.75, 1),
	}, boxless(more)))
end
function Kit.sparks(at: any, count: number, speed: number, size: number, life: number, color: ColorSequence, more: { [string]: any }?)
	burst(spot(at, (more and more.box) or 0.4, life + 0.3), count, with({
		Texture = ID.Glow, Color = color, Orientation = Enum.ParticleOrientation.VelocityParallel, Lifetime = range(life * 0.4, life), Speed = range(speed * 0.35, speed), SpreadAngle = Vector2.new(180, 180), Drag = 2.5,
		Size = seq(size, 0), Squash = seq(1.6), Brightness = 4, ZOffset = 0.5,
	}, boxless(more)))
end
function Kit.glow(at: any, from: number, to: number, life: number, color: ColorSequence, more: { [string]: any }?) -- one soft flash
	burst(spot(at, 0.2, life + 0.2), 1, with({ Texture = ID.Glow, Color = color, Lifetime = range(life), Speed = range(0), Size = seq(from, to), Transparency = seq(0, 1), Brightness = 4, ZOffset = 1.5 }, more))
end
function Kit.star(at: any, size: number, life: number, color: ColorSequence, texture: string?) -- a hard flash with spikes
	burst(spot(at, 0.2, life + 0.2), 1, { Texture = texture or ID.Impact, Color = color, Lifetime = range(life), Speed = range(0), Rotation = range(0, 360), Size = seq(size * 0.5, size), Transparency = seq(0, 1), Brightness = 5, ZOffset = 2 })
end
function Kit.light(at: any, color: Color3, reach: number, bright: number, time: number): PointLight
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, reach, bright * 0.4 -- more than about 3 burns the floor white
	light.Parent = if typeof(at) == "Instance" then at else spot(at, 0.2, time + 0.1)
	if time > 100 then return light end -- a lamp that stays
	tween(light, time, { Brightness = 0 })
	Later:AddItem(light, time + 0.1)
	return light
end
-- Rising sparks, drops or bubbles from a whole area until it is over.
function Kit.field(at: any, box: Vector3, rate: number, time: number, props: { [string]: any }): (ParticleEmitter, Part)
	local part = spot(at, box, time + 3)
	local e = emitter(part, with({ Texture = ID.Glow, LightEmission = 1, Brightness = 3, Rate = rate, EmissionDirection = Enum.NormalId.Top, Lifetime = range(0.7, 1.4), Speed = range(5, 14), SpreadAngle = Vector2.new(12, 12), Size = seq(0.7, 0) }, props))
	task.delay(time, function() e.Enabled = false end)
	return e, part
end

-- A picture that a particle shows for the first time comes one or two seconds late, even when it is preloaded. So for a while every one of them flies in front of the camera
-- as a speck that nobody can see.
function Kit.develop(pictures: { string }, time: number)
	local part = spot(C(0, -300, 0), 0.2, time + 1)
	for _, texture in pictures do
		emitter(part, { Texture = texture, Rate = 4, Lifetime = range(0.6), Speed = range(0), Size = seq(0.015), Transparency = seq(0.96), LockedToPart = true })
	end
	during(time, function()
		local camera = workspace.CurrentCamera
		if camera then part.CFrame = camera.CFrame * C(0, 0, -6) end
	end, function() part:Destroy() end)
end
-- The same for the shapes: they are white until their picture has reached the graphics card. All of them hang there for some seconds, one of each picture stays for good.
function Kit.dress()
	local folder = Instance.new("Folder")
	folder.Name = "ShapeSpecks"
	local specks, seen, extra = {}, {}, {}
	for _, shape in shapes:GetChildren() do
		if not shape:IsA("MeshPart") then continue end
		local speck = shape:Clone()
		speck.Size, speck.Transparency, speck.Anchored = shape.Size / math.max(shape.Size.X, shape.Size.Y, shape.Size.Z) * 0.02, 0.9, true
		speck.CanCollide, speck.CanQuery, speck.CanTouch, speck.CastShadow = false, false, false, false
		speck.Parent = folder
		if seen[shape.TextureID] then table.insert(extra, speck) else table.insert(specks, speck) end
		seen[shape.TextureID] = true
	end
	-- and the pictures of ropes: a Beam is a white plank until then
	local hook = Instance.new("Part")
	hook.Name, hook.Transparency, hook.Size, hook.Anchored = "RopeSpecks", 1, Vector3.one * 0.1, true
	hook.CanCollide, hook.CanQuery, hook.CanTouch, hook.CastShadow = false, false, false, false
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = Vector3.new(0, 0.04, 0)
	a.Parent, b.Parent = hook, hook
	for _, texture in { ID.FiendTail, ID.FiendArm, ID.FiendThread, ID.Run, ID.Lines, ID.Scarf, ID.Venom, ID.Veins, ID.Hide, ID.LineA, ID.LineB, ID.LineC, ID.Scar, ID.DawnRay, ID.DawnSeam, ID.PlasmaBeam } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture, beam.Segments = a, b, texture, 1
		beam.Width0, beam.Width1, beam.Transparency, beam.FaceCamera = 0.04, 0.04, NumberSequence.new(0.97), true
		beam.Parent = hook
	end
	hook.Parent = folder
	table.insert(specks, hook)
	folder.Parent = workspace
	local start = os.clock()
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			for _, list in { specks, extra } do
				for i, speck in list do speck.CFrame = camera.CFrame * C((i % 12 - 6) * 0.05, 0, -6) end
			end
		end
		if #extra > 0 and os.clock() - start > 8 then
			for _, speck in extra do speck:Destroy() end
			table.clear(extra)
		end
		task.wait(0.3)
	end
end
-- How much something as wide as `size` hides the own hero: 1 right in front of him, 0 beside or behind him.
function Kit.covers(at: Vector3, size: number): number
	local character, camera = Players.LocalPlayer.Character, workspace.CurrentCamera
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not camera then return 0 end
	local from = camera.CFrame.Position
	local way = root.Position - from
	local along = (at - from):Dot(way) / math.max(way.Magnitude, 0.1)
	if along < 0 or along > way.Magnitude + 3 then return 0 end
	local beside = (from + way.Unit * along - at).Magnitude
	return 1 - smooth(0.35, 0.75, beside / math.max(size, 0.1))
end

-- Floor pictures -------------------------------------------------------------------------------------------
-- more: spin (turns per second), turn (angle at the start), bright, close (seconds to shrink), high (lift above the floor), clear
function Kit.floor(at: Vector3, texture: string, from: number, to: number, grow: number, life: number, color: Color3, more: { [string]: any }?): (Part, Decal)
	local m = more or {}
	local start = C(at + up(m.high or 0.12)) * A(0, m.turn or rng:NextNumber(0, 6.28), 0)
	local plate = FX.anchor(start, Vector3.new(from, 0.05, from), life + 0.1)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = texture
	local bright = m.bright or 1.6
	decal.Color3 = Color3.new(color.R * bright, color.G * bright, color.B * bright)
	decal.Transparency = m.clear or 0
	decal.Parent = plate
	tween(plate, grow, { Size = Vector3.new(to, 0.05, to) }, m.style)
	local fade = m.close or 0.6
	task.delay(math.max(life - fade, 0), function()
		tween(decal, fade, { Transparency = 1 })
		if m.close then tween(plate, fade, { Size = Vector3.new(to * 0.1, 0.05, to * 0.1) }) end
	end)
	if m.spin then
		local clock = os.clock()
		during(life, function() plate.CFrame = start * A(0, (os.clock() - clock) * m.spin * 6.28, 0) end, function() end)
	end
	return plate, decal
end
-- The mark of a hero on whomever his power holds: a ring on the floor that closes while the time runs out and a thin stream of light above him.
-- Most of these powers sit on one body thirty steps away, without it the player does not see from his own camera whom he has got and for how long.
-- Gives back what takes it off before its time.
function Kit.mark(on: any, radius: number, time: number, main: Color3, pale: Color3?): () -> ()
	local body = typeof(on) == "Instance" and (on :: BasePart) or nil
	local place = if body then (body :: BasePart).Position else on :: Vector3
	local floor = Kit.ground(place, Kit.people())
	local light = main:Lerp(pale or Color3.new(1, 1, 1), 0.35)
	local edge, edgeSkin = Kit.floor(floor, ID.Ring, radius, radius * 2, 0.18, time, main, { bright = 1.2, high = 0.16, close = 0.25 })
	local clock, clockSkin = Kit.floor(floor, ID.Ring, radius * 2, radius * 2, 0.05, time, light, { bright = 1.25, high = 0.2, close = 0.2 })
	local foot = Kit.spot(floor, 0.2, time + 0.4)
	local low, top = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = up(15)
	low.Parent, top.Parent = foot, foot
	local stream = Instance.new("Beam")
	stream.Attachment0, stream.Attachment1, stream.FaceCamera, stream.Segments = low, top, true, 1
	stream.Width0, stream.Width1 = math.clamp(radius * 0.5, 1.8, 3.6), 0.8
	stream.Texture, stream.TextureMode, stream.TextureLength, stream.TextureSpeed = ID.Flow, Enum.TextureMode.Wrap, 9, 0.9
	stream.Color, stream.LightEmission, stream.LightInfluence, stream.Brightness = ColorSequence.new(light, main), 0.55, 0, 1.6
	stream.Transparency = seq(0.3, 0.55, 1)
	stream.Parent = foot
	-- light that winds up round the one who is held: he is small from afar, this is not
	local rich = FX.quality >= 0.6
	local bands = {}
	for i = 1, if rich then 2 else 1 do
		bands[i] = Kit.rope(9, floor, { texture = ID.Stream, width = function(k) return 1.1 * (1 - 0.75 * k) end, speed = 2.4, color = colors(light, main), life = time + 0.3, glow = 0.7, lit = 0, bright = 2, clear = 0.08 })
	end
	local motes = Kit.emitter(foot, { Texture = ID.Glow, Color = colors(light, main), LightEmission = 0.9, LightInfluence = 0, Brightness = 2.4, Rate = 26 * FX.quality, Lifetime = range(0.6, 1.1), Speed = range(5, 11), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = seq(0.15, 0.42, 0), Squash = seq(1.8) })
	local over, born, beat = false, os.clock(), 0
	local wide, tall = math.clamp(radius * 0.42, 2, 3.4), 7.5
	local function off()
		if over then return end
		over = true
		motes.Enabled = false
		for _, band in bands do band.fade(0.2) end
		for _, skin in { edgeSkin, clockSkin } do tween(skin, 0.2, { Transparency = 1 }) end
		tween(stream, 0.2, { Width0 = 0, Width1 = 0 })
	end
	during(time, function(t)
		if over then return end
		if body then
			if not body.Parent then off() return end
			local at = body.Position
			floor = Vector3.new(at.X, floor.Y + (math.min(Kit.ground(at, Kit.people()).Y, at.Y) - floor.Y) * 0.4, at.Z)
		end
		foot.CFrame = C(floor)
		local rise = math.min((os.clock() - born) / 0.35, 1)
		for i, band in bands do
			local points = {}
			for n = 0, 9 do
				local k = n / 9
				local a = (os.clock() - born) * 3.4 + i * math.pi + k * 5.6
				points[n + 1] = floor + Vector3.new(math.cos(a), 0, math.sin(a)) * wide * (1 - 0.35 * k) + up(0.4 + tall * rise * k)
			end
			band.set(points, rise)
		end
		if t * time > beat then -- it beats faster as the time runs out
			beat = t * time + 0.75 - 0.4 * t
			if rich then Kit.ring(floor + up(0.3), radius * 0.5, radius * 2, 0.4, light, main) end
		end
		edge.CFrame = C(floor + up(0.16)) * A(0, t * time * 0.8, 0)
		clock.CFrame = C(floor + up(0.2)) * A(0, -t * time * 0.8, 0)
		if os.clock() - born > 0.1 then
			local wide = radius * 2 * (1 - 0.72 * t)
			clock.Size = Vector3.new(wide, 0.05, wide)
		end
	end, off)
	return off
end
function Kit.crack(at: Vector3, size: number, life: number, glow: Color3) -- the floor breaks, the light in the cracks goes out later
	Kit.floor(at, ID.Crack, size * 0.3, size, 0.14, life, Color3.new(0.1, 0.09, 0.1), { bright = 1, high = 0.08, turn = 0 })
	Kit.floor(at, ID.Crack, size * 0.3, size * 0.96, 0.14, life * 0.6, glow, { bright = 2.6, high = 0.11, turn = 0 })
end

-- Stones that fly and fall ---------------------------------------------------------------------------------
-- more: name (a shape instead of a rock), spread (how flat), props, gravity
function Kit.debris(at: Vector3, count: number, size: number, speed: number, life: number, color: Color3, more: { [string]: any }?)
	local m = more or {}
	count = math.max(math.floor(count * FX.quality + 0.5), 1)
	local list = {}
	for i = 1, count do
		local k = size * rng:NextNumber(0.5, 1.3)
		local cf = C(at) * A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		local part = if m.name then Kit.mesh(m.name, cf, k, life + 0.1, m.props) else FX.rock(cf, Vector3.new(k, k * 0.8, k * 0.9), color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.25)), life + 0.1)
		if m.props and not m.name then for key, value in m.props do (part :: any)[key] = value end end
		local way = around((i + rng:NextNumber(-0.4, 0.4)) / count * 6.28, m.spread or 0.6, 1).Unit * speed * rng:NextNumber(0.5, 1.1)
		table.insert(list, { part = part, size = part.Size, way = way, spin = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8)), cf = cf })
	end
	local pull = m.gravity or 70
	during(life, function(t)
		local s = t * life
		for _, d in list do
			local y = math.max(d.way.Y * s - pull * s * s / 2, -1.2)
			d.part.CFrame = C(at + Vector3.new(d.way.X * s, y, d.way.Z * s)) * A(d.spin.X * s, d.spin.Y * s, d.spin.Z * s) * d.cf.Rotation
			if t > 0.7 then d.part.Size = d.size * (1 - (t - 0.7) / 0.3) end
		end
	end, function() end)
end

-- Lightning ------------------------------------------------------------------------------------------------
-- The jagged line is in the picture, so one bolt is only two beams. more: hold (seconds before it fades), flicker
function Kit.bolt(a: Vector3, b: Vector3, width: number, main: Color3, deep: Color3, life: number, more: { [string]: any }?)
	local m = more or {}
	local holder = spot(a, 0.2, life + 0.05)
	local x, y = Instance.new("Attachment"), Instance.new("Attachment")
	x.Parent, y.Parent = holder, holder
	y.WorldPosition = b
	local list = {}
	for i, layer in { { deep, 1, 0.15 }, { main, 0.55, 0 }, { Color3.new(1, 1, 1), 0.22, 0 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = x, y
		beam.Texture = if i == 2 or i == 3 then ID.Bolt else ID.BoltB
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = math.max((b - a).Magnitude / (m.length or 26), 0.6)
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 3
		beam.Color = ColorSequence.new(layer[1] :: Color3)
		beam.Transparency = NumberSequence.new(layer[3] :: number)
		beam.Width0, beam.Width1 = width * (layer[2] :: number), width * (layer[2] :: number)
		beam.ZOffset = i * 0.1
		beam.Parent = holder
		TweenService:Create(beam, TweenInfo.new(life, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { Width0 = 0, Width1 = 0 }):Play() -- stays thick and collapses at the end
		table.insert(list, beam)
	end
	if m.flicker then
		task.spawn(function()
			while holder.Parent do
				for _, beam in list do beam.TextureSpeed = rng:NextNumber(-6, 6) end
				task.wait(0.04)
			end
		end)
	end
	return holder
end
function Kit.arcs(at: any, count: number, size: number, life: number, color: ColorSequence, more: { [string]: any }?) -- little flickering discharges
	burst(spot(at, (more and more.box) or size * 0.4, life + 0.2), count, with(with({
		Texture = ID.Arc, Color = color, Lifetime = range(life * 0.5, life), Speed = range(0, 2), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(size * 0.7, size), Brightness = 5, ZOffset = 1,
	}, BOOK), boxless(more)))
end

-- Ropes: a smooth tube through a row of points. o: texture, width (number or function of 0..1), color, life, glow, bright, repeats ----------------
function Kit.rope(count: number, at: Vector3, o: { [string]: any })
	local holder = spot(at, 0.2, o.life)
	local attachments, beams = {}, {}
	for i = 0, count do
		local a = Instance.new("Attachment")
		a.Parent = holder
		attachments[i] = a
	end
	local function wide(k: number): number return if type(o.width) == "function" then o.width(k) else o.width end
	local along: { Color3 }? = o.along -- colours that run from one end of the rope to the other, not from joint to joint
	local function shade(k: number): Color3
		local list = along :: { Color3 }
		local x = k * (#list - 1)
		local i = math.min(math.floor(x), #list - 2)
		return list[i + 1]:Lerp(list[i + 2], x - i)
	end
	for i = 1, count do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = attachments[i - 1], attachments[i]
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = o.texture, Enum.TextureMode.Stretch, o.repeats or 1, o.speed or 0
		b.FaceCamera, b.Segments = true, 8
		b.LightEmission, b.LightInfluence, b.Brightness = o.glow or 0, o.lit or 0.2, o.bright or 1.3
		b.Color, b.Transparency = o.color or ColorSequence.new(Color3.new(1, 1, 1)), NumberSequence.new(o.clear or 0)
		if along then b.Color = ColorSequence.new(shade((i - 1) / count), shade(i / count)) end
		if o.fade then b.Transparency = NumberSequence.new(o.fade((i - 1) / count), o.fade(i / count)) end
		b.Width0, b.Width1 = wide((i - 1) / count), wide(i / count)
		b.ZOffset = o.z or 0
		b.Parent = holder
		if o.repeats == 0.5 then b:SetTextureOffset(i % 2 * 0.5) end -- half of the picture on each piece: the next one goes on where this one ends
		beams[i] = b
	end
	local rope = { holder = holder, beams = beams, count = count, wide = wide }
	local thin: { number } = {} -- `lean`: narrow where the ribbon runs away from the camera; a wide one would turn over there and tear
	function rope.set(points: { Vector3 }, grow: number?) -- points[1] .. points[count + 1]
		if not holder.Parent then return end
		local eye = if o.lean then workspace.CurrentCamera.CFrame.Position else nil
		if eye and not grow then grow = 1 end
		for i = 0, count do
			local p = points[i + 1]
			local tangent = (points[math.min(i + 2, count + 1)] - points[math.max(i, 1)])
			tangent = if tangent.Magnitude > 0.001 then tangent.Unit else UP
			local side = tangent:Cross(if math.abs(tangent.Y) < 0.95 then UP else Vector3.xAxis).Unit
			attachments[i].WorldCFrame = CFrame.fromMatrix(p, tangent, side:Cross(tangent), side)
			thin[i] = if eye then math.clamp(tangent:Cross((p - eye).Unit).Magnitude * 1.25, 0.2, 1) else 1
			if i > 0 then
				local far = (p - points[i]).Magnitude / 3
				beams[i].CurveSize0, beams[i].CurveSize1 = far, far
				if grow then beams[i].Width0, beams[i].Width1 = wide((i - 1) / count) * grow * thin[i - 1], wide(i / count) * grow * thin[i] end
			end
		end
	end
	function rope.fade(time: number)
		for _, b in beams do tween(b, time, { Width0 = 0, Width1 = 0 }) end
	end
	return rope
end
-- Points on a curve from a to b that hangs or bulges by `bend`.
function Kit.curve(a: Vector3, b: Vector3, bend: Vector3, count: number): { Vector3 }
	local out = {}
	for i = 0, count do
		local t = i / count
		out[i + 1] = a:Lerp(b, t) + bend * (4 * t * (1 - t))
	end
	return out
end

-- Spikes along the back of a rope, so that a body is more than a hose. o: shape, color, high and long (of the width of the body), from and step (joints)
function Kit.spikes(rope: any, at: Vector3, life: number, o: { [string]: any }): ({ Vector3 }, number) -> ()
	local list: { [number]: MeshPart } = {}
	for i = o.from or 2, rope.count - 1, (o.step or 1) * (if FX.quality < 0.6 then 2 else 1) do
		list[i] = Kit.mesh(o.shape or "Thorn", C(at), 0.05, life, with({ TextureID = "", Color = o.color }, o.props or {}))
	end
	return function(points, grow)
		for i, part in list do
			local p, way = points[i + 1], points[math.min(i + 2, #points)] - points[i]
			if way.Magnitude < 0.05 or grow < 0.06 then Kit.hide(part) continue end
			local wide = rope.wide(i / rope.count) * grow
			local frame = CFrame.lookAlong(p, way, if math.abs(way.Unit.Y) > 0.95 then Vector3.xAxis else UP)
			local tall = (o.high or 0.6) * (0.75 + 0.25 * math.sin(i * 2.1))
			Kit.put(part, frame * C(0, wide * 0.34, 0) * A(o.lean or 0.75, 0, 0), Vector3.new(wide * 0.16, wide * tall, wide * (o.long or 0.5)))
		end
	end
end

-- Where a ribbon turns to the camera its pieces gape: a round picture of the same skin at every joint closes the gaps, as a pencil with a round tip would.
function Kit.joints(rope: any, life: number, texture: string, color: Color3, bright: number): ({ Vector3 }, number) -> ()
	local plates = {}
	for i = 1, if FX.quality < 0.6 then 0 else rope.count - 1 do -- weak devices do without
		local part, images = Power.picture(texture, bright, life)
		images[1].ImageColor3 = color
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(0.5, 0), images[1];
		(images[2].Parent :: Instance):Destroy() -- nobody sees the back
		plates[i] = part
	end
	return function(points, grow)
		local eye = workspace.CurrentCamera.CFrame.Position
		for i, part in plates do
			local p, way = points[i + 1], points[i + 2] - points[i]
			local size = rope.wide(i / rope.count) * grow * 0.97
			local look = eye - p
			if size < 0.1 or look.Magnitude < 1 then Kit.hide(part) continue end
			local along = if way.Magnitude < 0.05 or math.abs(way.Unit:Dot(look.Unit)) > 0.98 then UP else way
			part.Size, part.CFrame = Vector3.new(size, size, 0.05), CFrame.lookAt(p - look.Unit * 0.12, eye, along)
		end
	end
end

-- A creature made of a rope and a head with a moving jaw. o: head ("Snake" or "Levi"), size (of the head), count, width, texture, color, life, props, spikes, round (closed joints for a body that winds a lot)
function Kit.serpent(at: Vector3, o: { [string]: any })
	local rope = Kit.rope(o.count or 10, at, with({ texture = ID.Scales, width = o.size * 0.42 }, o))
	local top = Kit.mesh(o.head .. "Top", C(at), o.size, o.life, o.props)
	local jaw = Kit.mesh(o.head .. "Jaw", C(at), o.size, o.life, o.props)
	local back = if o.spikes then Kit.spikes(rope, at, o.life, o.spikes) else nil
	local joints = if o.round then Kit.joints(rope, o.life, ID.Scales, o.color.Keypoints[1].Value, 1.3) else nil
	local s = { rope = rope, top = top, jaw = jaw, size = o.size }
	function s.set(points: { Vector3 }, open: number, grow: number?, look: Vector3?) -- the last point is the neck, `open` in degrees
		local g = grow or 1
		local neck, before = points[#points], points[#points - 1]
		local way = look or (neck - before)
		way = if way.Magnitude > 0.001 then way.Unit else UP
		local head = CFrame.lookAlong(neck + way * o.size * 0.3 * g, way, if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP)
		rope.set(points, g)
		if back then back(points, g) end
		if joints then joints(points, g) end
		Kit.put(top, head * A(math.rad(open * 0.55), 0, 0), o.size * g)
		Kit.put(jaw, head * A(math.rad(-open * 0.45), 0, 0), o.size * g)
		s.mouth = head
	end
	function s.fade(time: number)
		rope.fade(time)
		tween(top, time, { Transparency = 1 })
		tween(jaw, time, { Transparency = 1 })
	end
	return s
end

-- A sweeping blow: a crescent of light that turns round `cf` (X: where it starts, Y: ahead, Z: axis). ----------------------------------
function Kit.sweep(cf: CFrame, size: number, from: number, to: number, time: number, color: Color3, texture: string?)
	local part, images = Power.picture(texture or ID.Slash, 3, time + 0.4)
	for _, image in images do image.ImageColor3 = color end
	during(time, function(t)
		local swept = 1 - (1 - t) ^ 3
		part.CFrame = cf * A(0, 0, math.rad(from + (to - from) * swept))
		local s = size * (0.8 + 0.35 * swept)
		part.Size = Vector3.new(s, s, 0.05)
		for _, image in images do image.ImageTransparency = math.clamp((t - 0.35) / 0.65, 0, 1) end
	end, function() part:Destroy() end)
end
-- A thin soft hoop of light that lies round the Y axis of a frame: the picture keeps its edge from every side, a glowing Torus shape looks like a flat board.
function Kit.hoop(life: number, color: Color3, bright: number?): (CFrame, number, number) -> ()
	local part, images = Power.picture(ID.Ring, bright or 2, life)
	for _, image in images do image.ImageColor3 = color end
	return function(cf, width, clear)
		part.CFrame, part.Size = cf * A(math.pi / 2, 0, 0), Vector3.new(width, width, 0.05)
		for _, image in images do image.ImageTransparency = clear end
	end
end
function Kit.slashes(root: BasePart, index: number, color: Color3, scale: number?) -- the blows of a combo
	local cf, k = root.CFrame, scale or 1
	local right, top, look = cf.RightVector, cf.UpVector, cf.LookVector
	local function basis(offset: Vector3, x: Vector3, z: Vector3, tilt: number): CFrame return CFrame.fromMatrix(cf * offset, x, look, z) * A(0, math.rad(tilt), 0) end
	if index == 1 then
		Kit.sweep(basis(Vector3.new(0, 0.7, -1.4), right, top, -16), 9 * k, -130, -20, 0.26, color)
	elseif index == 2 then
		Kit.sweep(basis(Vector3.new(0, 0.7, -1.4), -right, -top, 16), 9 * k, -130, -20, 0.26, color)
	elseif index == 3 then
		Kit.sweep(basis(Vector3.new(0.4, 1.2, -1), -top, right, 0), 11 * k, -120, 0, 0.32, color)
	else
		Kit.sweep(basis(Vector3.new(0, 0.8, -0.8), right, top, -10), 14 * k, -330, 5, 0.42, color)
		Kit.sweep(basis(Vector3.new(0, 1.2, -0.8), right, top, 18), 11 * k, -290, -10, 0.36, color)
	end
end

-- The floor ---------------------------------------------------------------------------------------------------
function Kit.people(): { Instance } -- everybody, so that a look at the floor does not stop at a head
	local list: { Instance } = {}
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then table.insert(list, item) end
	end
	return list
end
function Kit.ground(at: Vector3, skip: { Instance }?): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip or Kit.people()
	local hit = workspace:Raycast(at + up(2), Vector3.new(0, -40, 0), params)
	if hit and hit.Instance:IsA("SpawnLocation") and hit.Instance.Transparency > 0.95 then -- the unseen plate where the heroes appear: the floor is under it
		local list = table.clone(params.FilterDescendantsInstances)
		table.insert(list, hit.Instance)
		params.FilterDescendantsInstances = list
		hit = workspace:Raycast(at + up(2), Vector3.new(0, -40, 0), params)
	end
	return if hit then hit.Position else Vector3.new(at.X, at.Y - 3, at.Z)
end
-- Something runs ahead: `step` is called at `steps` places with the floor and a frame that looks along the way.
function Kit.path(from: CFrame, length: number, steps: number, time: number, step: (number, Vector3, CFrame) -> ())
	local skip = Kit.people()
	local look = (from.LookVector * FLAT).Unit
	for i = 1, steps do
		task.delay((i - 1) / steps * time, function()
			local floor = Kit.ground(from.Position + look * ((i - 0.5) / steps * length + 2), skip)
			step(i, floor, CFrame.lookAlong(floor, look))
		end)
	end
end
-- A straight ray: a wide coloured beam and a white one inside it.
function Kit.ray(a: Vector3, b: Vector3, width: number, main: Color3, life: number, more: { [string]: any }?): (Part, Attachment, { Beam })
	local m = more or {}
	local holder = spot(a, 0.2, life + 0.05)
	local x, y = Instance.new("Attachment"), Instance.new("Attachment")
	x.Parent, y.Parent = holder, holder
	y.WorldPosition = b
	local beams = {}
	for i, layer in { { main:Lerp(Color3.new(0, 0, 0), 0.2), 1.7, 0.4, m.texture or ID.Stream }, { main, 1.1, 0.05, m.texture or ID.Stream }, { Color3.new(1, 1, 1), 0.38, 0, ID.Stream } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Texture = x, y, layer[4]
		beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Static, (m.length or 18) * (1.3 - i * 0.2), (m.speed or 4) * (0.6 + i * 0.25) -- the layers slide over each other
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness = true, 0.8, 0, 2.5
		beam.Color, beam.Transparency = ColorSequence.new(layer[1] :: Color3), NumberSequence.new(layer[3] :: number)
		beam.Width0, beam.Width1, beam.ZOffset = width * (layer[2] :: number), width * (layer[2] :: number) * (m.taper or 1), i * 0.1
		beam.Parent = holder
		if not m.keep then tween(beam, life, { Width0 = 0, Width1 = 0 }) end
		table.insert(beams, beam)
	end
	return holder, y, beams
end

-- People -----------------------------------------------------------------------------------------------------
function Kit.near(at: Vector3, radius: number, skip: Instance?, most: number?): { BasePart }
	local list = {}
	for _, item in workspace:GetChildren() do
		local humanoid = item:IsA("Model") and item ~= skip and item:FindFirstChildOfClass("Humanoid")
		local root = humanoid and item:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 and (root.Position - at).Magnitude < radius + (item:GetAttribute("Radius") or 0) then table.insert(list, root) end
	end
	table.sort(list, function(a, b) return (a.Position - at).Magnitude < (b.Position - at).Magnitude end)
	while most and #list > most do table.remove(list) end
	return list
end
function Kit.rootOf(model: Instance?): BasePart? return if model then model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil end
local LIMBS = {
	head = { "Head" }, chest = { "UpperTorso", "Torso" }, waist = { "LowerTorso", "Torso" }, right = { "RightHand", "Right Arm" }, left = { "LeftHand", "Left Arm" }, rightFoot = { "RightFoot", "Right Leg" }, leftFoot = { "LeftFoot", "Left Leg" },
}
function Kit.limbs(character: Model): { [string]: BasePart }
	local out = {}
	for key, names in LIMBS do
		out[key] = character:FindFirstChild(names[1]) or character:FindFirstChild(names[2] or names[1]) or character:FindFirstChild("HumanoidRootPart")
	end
	return out :: any
end
function Kit.palm(limb: BasePart): Vector3 -- middle of the hand, for both kinds of bodies
	return limb.Position - limb.CFrame.UpVector * (if limb.Name == "Right Arm" or limb.Name == "Left Arm" then 1 else 0.1)
end
function Kit.shake(at: Vector3, power: number, time: number)
	local camera = workspace.CurrentCamera
	local far = if camera then (camera.CFrame.Position - at).Magnitude else 1e3
	if far < 130 then FX.shake(power * math.clamp(1.25 - far / 130, 0.15, 1), time) end
end
function Kit.sound(at: any, name: string, volume: number, speed: number)
	FX.sound(if typeof(at) == "Instance" then at else spot(at, 0.2, 5.4), name, volume, speed)
end

-- A hero shoots straight ahead and stops at walls. Only his own client moves him, everybody else sees where he is. Gives back how far he gets.
function Kit.rush(c: any, length: number, time: number, high: number?): number
	local root, from = c.root, c.from.Position
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Kit.people()
	local wall = workspace:Raycast(from, c.look * (length + 2), params)
	local far = if wall then math.max((wall.Position - from).Magnitude - 2.5, 0) else length
	if c.own then
		during(time, function(t)
			if not root.Parent or root.Anchored then return end
			root.CFrame = CFrame.lookAlong(from + c.look * far * (1 - (1 - t) ^ 1.6) + up((high or 0) * math.sin(t * math.pi)), c.look)
			root.AssemblyLinearVelocity = Vector3.zero
		end, function() end)
	end
	return far
end

-- The ultimate as a short film for the one who casts it: things as high as a tower do not fit into the view of a player. `keys`: { seconds, degrees round the place
-- (0: from behind the hero), distance, height of the camera, height it looks at, field of view }; the camera glides from one to the next and flies back at the end.
local SETTLED, PATIENCE = 0.5, 9 -- the server carries a new body to its base a moment after it has appeared
function Kit.film(c: any, keys: { { number } }): (boolean, number?)
	if not c.own or Scene.running() then return false end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Kit.people()
	local side = 1
	local function way(angle: number): Vector3 return A(0, math.rad(angle * side), 0) * -c.look end
	local room = {}
	for i = 1, 2 do -- goes round the side where there is more room
		side = i * 2 - 3
		local wall = workspace:Raycast(c.at + up(6), way(50) * 50, params)
		room[i] = if wall then wall.Distance else 50
	end
	side = if room[1] == room[2] then (if rng:NextNumber() < 0.5 then 1 else -1) elseif room[2] > room[1] then 1 else -1
	local wide, last = Scene.fit(1.2), keys[#keys][1]
	local me = Players.LocalPlayer
	local body, born = me.Character, nil :: number?
	local function mourns(age: number): boolean -- `stay`: whoever has died in what is filmed goes on watching the place until the new body stands on its base
		if not c.stay or age > last + PATIENCE then return false end
		local new = me.Character
		if new == body then
			local humanoid = body and body:FindFirstChildOfClass("Humanoid")
			return not humanoid or humanoid.Health <= 0
		end
		if not born and new and new:FindFirstChild("HumanoidRootPart") then born = age end
		return not born or age - born < SETTLED
	end
	local function shot(age: number): (CFrame?, number?, number?)
		if age > last and not mourns(age) or not (c.stay or c.character.Parent) then return nil, nil, nil end
		local a, b = keys[1], keys[2]
		for i = 2, #keys do
			a, b = keys[i - 1], keys[i]
			if age <= b[1] then break end
		end
		local t = math.clamp((age - a[1]) / (b[1] - a[1]), 0, 1)
		local k = (t + smooth(0, 1, t)) / 2
		local function mix(i: number): number return a[i] + (b[i] - a[i]) * k end
		local look = c.at + up(mix(5))
		local off = way(mix(2) + math.max(age - last, 0) * 5) * mix(3) * wide + up(mix(4) - mix(5)) -- slowly on when it lasts longer
		local wall = workspace:Raycast(look, off, params) -- not through a building
		if wall then off = off.Unit * math.max(wall.Distance - 1.5, 6) end
		return CFrame.lookAt(look + off, look), mix(6), off.Magnitude
	end
	Kit.shot = { at = c.at, view = shot, born = os.clock() }
	Scene.play(shot)
	return true, side
end
-- Where the camera will be `later` seconds from now if a film about this place is running, otherwise where it is.
function Kit.eye(at: Vector3, later: number): Vector3
	local now = Kit.shot
	if now and Scene.running() and (now.at - at).Magnitude < 2 then
		local cf = now.view(os.clock() - now.born + later)
		if cf then return cf.Position end
	end
	return workspace.CurrentCamera.CFrame.Position
end

-- Auras: `build` makes everything that belongs to the hero, `keep` marks it for removal, the returned function runs every frame. A coloured edge and a soft lamp
-- behind him come with every aura: the arena is dark, and a hero in black clothes would be a black shape.
type Aura = { items: { Instance }, link: RBXScriptConnection?, gone: RBXScriptConnection? }
function Kit.aura(kind: string, build: (Model, BasePart, { [string]: BasePart }, (any) -> any, boolean) -> ((number, number) -> ())?)
	local hero = Heroes.list[kind]
	local on: { [Model]: Aura } = {}
	local module = {}
	function module.isOn(character: Model?): boolean return character ~= nil and on[character] ~= nil end
	function module.stop(character: Model)
		local a = on[character]
		if not a then return end
		on[character] = nil
		if a.link then a.link:Disconnect() end
		if a.gone then a.gone:Disconnect() end
		for _, item in a.items do
			if item:IsA("ParticleEmitter") then item.Enabled = false end
			for _, e in item:GetDescendants() do
				if e:IsA("ParticleEmitter") or e:IsA("Trail") or e:IsA("Beam") or e:IsA("PointLight") then (e :: any).Enabled = false end
			end
			if item:IsA("BasePart") then tween(item, 0.3, { Transparency = 1, Size = item.Size * 0.2 }) elseif item:IsA("Highlight") then tween(item, 0.3, { FillTransparency = 1, OutlineTransparency = 1 }) end
			Later:AddItem(item, 0.9)
		end
	end
	function module.lamp(character: Model, lit: boolean) -- his own light goes out where it would only dazzle, like close to white clouds
		local a = on[character]
		if not a then return end
		for _, item in a.items do
			local light = item:FindFirstChildOfClass("PointLight")
			if light then light.Enabled = lit end
		end
	end
	function module.veil(character: Model, hidden: boolean) -- he cannot be seen now: neither can the edge and the lamp that belong to him
		local a = on[character]
		for _, item in if a then a.items else {} do
			if item:IsA("Highlight") then item.Enabled = not hidden end
			for _, e in item:GetChildren() do if e:IsA("PointLight") or e:IsA("ParticleEmitter") then e.Enabled = not hidden end end
		end
	end
	function module.start(character: Model, instant: boolean)
		if on[character] then return end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then return end
		local a: Aura = { items = {}, link = nil, gone = nil }
		on[character] = a
		local began = os.clock()
		local rim, lamp, light = Instance.new("Highlight"), spot(root.Position, 0.2, 1e6), Instance.new("PointLight")
		rim.DepthMode, rim.FillColor, rim.OutlineColor, rim.FillTransparency, rim.OutlineTransparency = Enum.HighlightDepthMode.Occluded, hero.main, hero.pale, 1, 1
		rim.Adornee, rim.Parent = character, workspace
		local pale = hero.main.R * 0.3 + hero.main.G * 0.6 + hero.main.B * 0.1 -- light colours need less of both
		tween(rim, 0.6, { FillTransparency = if hero.calm then 1 else 0.77 + 0.07 * pale, OutlineTransparency = if hero.calm then 0.65 else 0.25 }) -- more colour, and the clothes turn into one flat patch
		light.Color, light.Range, light.Brightness, light.Parent = (hero.lamp or hero.main):Lerp(Color3.new(1, 1, 1), 0.2), 14, if hero.calm then 0.14 else 1.05 - 0.6 * pale, lamp
		table.insert(a.items, rim)
		table.insert(a.items, lamp)
		local step = build(character, root, Kit.limbs(character), function(item) table.insert(a.items, item) return item end, instant)
		a.gone = character.AncestryChanged:Connect(function()
			if not character:IsDescendantOf(workspace) then module.stop(character) end
		end)
		a.link = RunService.RenderStepped:Connect(function(dt)
			if not root.Parent then return end
			lamp.CFrame = root.CFrame * C(0, 3, 4.5)
			if step then step(dt, os.clock() - began) end
		end)
	end
	return module
end
-- An invisible carrier for particles that is moved by the aura itself.
function Kit.carrier(keep: (any) -> any, size: any): Part
	local part = spot(C(0, -500, 0), size, 1e6)
	return keep(part)
end

return Kit
