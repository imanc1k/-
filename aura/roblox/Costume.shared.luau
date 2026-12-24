-- The costumes of the heroes: a whole outfit in the style of the element, for the eye only (no health, no damage). The pieces are welded to the limbs by the server,
-- inside the character: so everybody sees them, they need no work while he walks, and whatever hides, copies or removes a body takes them along.
-- They go with what the aura of the hero already wears; the face and the hair stay free. Shapes: src/costume_meshes.py. The coat swings in CostumeClient.
local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local PI = math.pi
local Costume = { FOLDER = "Costume", TAILS = 3 }

local OFFSET = { -- middles of the shapes, written by src/costume_meshes.py
	SuitFirePlate = Vector3.new(0.002, 0.191, -0.009),
	SuitFireBelt = Vector3.new(0.000, -0.487, 0.086),
	SuitFireThigh = Vector3.new(-0.152, -0.020, 0.000),
	SuitFireShin = Vector3.new(0.000, 0.146, 0.122),
	SuitFireShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitFireSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitFireCuff = Vector3.new(-0.014, -0.030, 0.000),
	SuitFireShoulder = Vector3.new(-0.105, 0.213, 0.000),
	SuitFireHead = Vector3.new(-0.000, 0.596, 0.008),
	SuitFireTail1 = Vector3.new(-0.000, -0.430, 0.018),
	SuitFireTail2 = Vector3.new(-0.000, -0.430, 0.053),
	SuitFireTail3 = Vector3.new(0.000, -0.666, 0.033),
	SuitIcePlate = Vector3.new(-0.028, 0.229, -0.030),
	SuitIceBelt = Vector3.new(-0.000, -0.188, 0.047),
	SuitIceThigh = Vector3.new(-0.111, -0.020, 0.000),
	SuitIceShin = Vector3.new(0.023, -0.058, -0.007),
	SuitIceShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitIceSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitIceCuff = Vector3.new(0.011, -0.014, 0.009),
	SuitIceTail1 = Vector3.new(-0.000, -0.430, 0.046),
	SuitIceTail2 = Vector3.new(-0.000, -0.430, 0.013),
	SuitIceTail3 = Vector3.new(-0.001, -0.743, 0.013),
	SuitAtomPlate = Vector3.new(-0.000, 0.135, -0.002),
	SuitAtomBelt = Vector3.new(-0.000, 0.030, 0.008),
	SuitAtomThigh = Vector3.new(-0.087, -0.020, 0.000),
	SuitAtomShin = Vector3.new(-0.000, -0.114, 0.053),
	SuitAtomShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitAtomSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitAtomCuff = Vector3.new(-0.000, -0.055, 0.000),
	SuitAtomShoulder = Vector3.new(-0.065, 0.140, 0.000),
	SuitAtomTail1 = Vector3.new(-0.000, -0.430, 0.056),
	SuitAtomTail2 = Vector3.new(-0.000, -0.430, 0.057),
	SuitAtomTail3 = Vector3.new(0.000, -0.487, 0.013),
	SuitWindPlate = Vector3.new(0.013, -0.030, 0.050),
	SuitWindBelt = Vector3.new(0.001, -0.230, 0.071),
	SuitWindThigh = Vector3.new(-0.189, -0.020, 0.000),
	SuitWindShin = Vector3.new(-0.000, 0.055, -0.000),
	SuitWindShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitWindSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitWindCuff = Vector3.new(-0.005, -0.055, 0.000),
	SuitWaterPlate = Vector3.new(0.001, 0.221, -0.083),
	SuitWaterBelt = Vector3.new(-0.000, -0.472, 0.055),
	SuitWaterThigh = Vector3.new(-0.142, -0.020, 0.000),
	SuitWaterShin = Vector3.new(-0.000, -0.077, 0.080),
	SuitWaterShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitWaterSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitWaterCuff = Vector3.new(-0.004, -0.055, -0.000),
	SuitWaterShoulder = Vector3.new(-0.160, 0.407, 0.000),
	SuitWaterHead = Vector3.new(-0.000, 0.364, 0.065),
	SuitWaterTail1 = Vector3.new(-0.000, -0.430, 0.045),
	SuitWaterTail2 = Vector3.new(-0.000, -0.430, 0.021),
	SuitWaterTail3 = Vector3.new(-0.002, -0.552, 0.016),
	SuitPoisonPlate = Vector3.new(-0.000, 0.111, -0.209),
	SuitPoisonBelt = Vector3.new(-0.001, -0.056, 0.090),
	SuitPoisonThigh = Vector3.new(-0.187, -0.024, 0.000),
	SuitPoisonShin = Vector3.new(-0.000, -0.114, -0.001),
	SuitPoisonShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitPoisonSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitPoisonCuff = Vector3.new(-0.168, -0.055, 0.000),
	SuitPoisonShoulder = Vector3.new(-0.305, 0.468, 0.000),
	SuitPoisonTail1 = Vector3.new(-0.000, -0.430, 0.050),
	SuitPoisonTail2 = Vector3.new(-0.000, -0.430, 0.029),
	SuitPoisonTail3 = Vector3.new(-0.000, -0.719, 0.033),
	SuitEarthPlate = Vector3.new(-0.025, 0.188, -0.021),
	SuitEarthBelt = Vector3.new(-0.000, -0.424, 0.066),
	SuitEarthThigh = Vector3.new(-0.178, -0.090, 0.027),
	SuitEarthShin = Vector3.new(0.014, -0.064, 0.027),
	SuitEarthShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitEarthSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitEarthCuff = Vector3.new(-0.000, -0.055, 0.000),
	SuitBoltPlate = Vector3.new(0.000, 0.176, -0.031),
	SuitBoltBelt = Vector3.new(-0.000, -0.195, 0.041),
	SuitBoltThigh = Vector3.new(-0.175, -0.020, 0.000),
	SuitBoltShin = Vector3.new(-0.000, -0.002, 0.080),
	SuitBoltShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitBoltSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitBoltTail1 = Vector3.new(-0.000, -0.430, 0.049),
	SuitBoltTail2 = Vector3.new(-0.000, -0.430, 0.009),
	SuitBoltTail3 = Vector3.new(-0.000, -0.551, 0.012),
	SuitLightPlate = Vector3.new(-0.000, 0.073, 0.086),
	SuitLightBelt = Vector3.new(-0.000, -0.542, 0.086),
	SuitLightThigh = Vector3.new(-0.195, -0.040, 0.000),
	SuitLightShin = Vector3.new(-0.000, 0.011, 0.068),
	SuitLightShoe = Vector3.new(0.000, -0.003, 0.008),
	SuitLightSleeve = Vector3.new(0.000, -0.040, 0.000),
	SuitLightCuff = Vector3.new(-0.000, -0.220, 0.000),
	SuitDemonPlate = Vector3.new(-0.000, 0.245, -0.083),
	SuitDemonBelt = Vector3.new(-0.000, -0.445, 0.020),
	SuitDemonThigh = Vector3.new(-0.158, -0.052, -0.048),
	SuitDemonShin = Vector3.new(0.002, 0.068, 0.147),
	SuitDemonShoe = Vector3.new(0.000, -0.003, 0.118),
	SuitDemonSleeve = Vector3.new(0.000, -0.040, 0.000),
}
-- The limb of both kinds of bodies a piece hangs on, the size it was made for, and where it is on the limb. A body of six parts has one part for a whole leg or arm.
type Place = { limb: string, old: string, made: Vector3, at: CFrame, low: CFrame, long: number, side: number? }
local TURN = A(0, PI, 0)
local function both(name: string, limb: string, old: string, made: Vector3, at: CFrame, low: CFrame, long: number, turned: boolean): { [string]: Place }
	local out = {}
	for i, side in { "Right", "Left" } do
		local turn = if turned and i == 2 then TURN else CFrame.identity
		out[name .. side] = { limb = side .. limb, old = side .. " " .. old, made = made, at = at * turn, low = low * turn, long = long }
	end
	return out
end
local PLACES: { [string]: { [string]: Place } } = {
	Plate = { Plate = { limb = "UpperTorso", old = "Torso", made = V(2, 1.72, 1), at = C(), low = C(), long = 1 } },
	Belt = { Belt = { limb = "LowerTorso", old = "Torso", made = V(2, 0.4, 1), at = C(), low = C(0, -0.8, 0), long = 0.2 } },
	Head = { Head = { limb = "Head", old = "Head", made = V(1, 1, 1), at = C(0, 0.18, 0), low = C(0, 0.18, 0), long = 1 } }, -- on the forehead: lower down a real face has its eyes
	Thigh = both("Thigh", "UpperLeg", "Leg", V(1, 1.2, 1), C(), C(0, 0.45, 0), 0.5, true),
	Shin = both("Shin", "LowerLeg", "Leg", V(1, 1.2, 1), C(), C(0, -0.4, 0), 0.5, false),
	Shoe = both("Shoe", "Foot", "Leg", V(1, 0.3, 1), C(), C(0, -0.85, 0), 0.15, false),
	Sleeve = both("Sleeve", "UpperArm", "Arm", V(1, 1.17, 1), C(), C(0, 0.45, 0), 0.5, true),
	Cuff = both("Cuff", "LowerArm", "Arm", V(1, 1.05, 1), C(), C(0, -0.4, 0), 0.5, true),
	Shoulder = both("Shoulder", "UpperArm", "Arm", V(1, 1.17, 1), C(0, 0.2, 0), C(0, 0.6, 0), 0.5, true),
}
local BASIC = { "Plate", "Belt", "Thigh", "Shin", "Shoe", "Sleeve" }
local function with(...: string): { string }
	local all = table.clone(BASIC)
	for _, name in { ... } do table.insert(all, name) end
	return all
end
-- What a hero does not have here he gets from his aura: a crown, a cloak, horns, bracers. tails: the coat behind the legs.
Costume.list = {
	dragon = { name = "Воин дракона", mesh = "SuitFire", pieces = with("Head", "Cuff", "Shoulder"), tails = true },
	ice = { name = "Повелитель мороза", mesh = "SuitIce", pieces = with("Cuff"), without = { CuffRight = true }, tails = true },
	atom = { name = "Хранитель ядра", mesh = "SuitAtom", pieces = with("Cuff", "Shoulder"), tails = true },
	wind = { name = "Странник бурь", mesh = "SuitWind", pieces = with("Cuff") },
	water = { name = "Владыка морей", mesh = "SuitWater", pieces = with("Head", "Cuff", "Shoulder"), tails = true },
	poison = { name = "Ночной цветок", mesh = "SuitPoison", pieces = with("Cuff", "Shoulder"), tails = true },
	earth = { name = "Страж гор", mesh = "SuitEarth", pieces = with("Cuff"), without = { CuffRight = true } },
	bolt = { name = "Громовержец", mesh = "SuitBolt", pieces = BASIC, tails = true },
	light = { name = "Хранитель рассвета", mesh = "SuitLight", pieces = with("Cuff") },
	demon = { name = "Владыка бездны", mesh = "SuitDemon", pieces = BASIC },
} :: { [string]: any }

local function piece(folder: Instance, shapes: Instance, name: string, scale: Vector3): (BasePart?, CFrame)
	local shape = shapes:FindFirstChild(name)
	if not shape then return nil, CFrame.identity end -- its shape is not in this place yet
	local part = shape:Clone() :: MeshPart
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = false, false, false, false, true, true
	part.Material, part.Color, part.Size = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), shape.Size * scale
	part.Parent = folder
	return part, TURN * C(OFFSET[name] * scale) -- the importer turns everything half round
end
local function join(part: BasePart, limb: BasePart, at: CFrame, swings: string?)
	local joint = Instance.new(if swings then "Motor6D" else "Weld") :: any
	joint.Name, joint.Part0, joint.Part1, joint.C0, joint.C1 = swings or "Hold", limb, part, if swings then CFrame.identity else at, if swings then at:Inverse() else CFrame.identity
	part.CFrame = limb.CFrame * at
	joint.Parent = part
	return joint
end

-- From the middle of the waist down to the soles. By the joints: the shapes of a real body overlap, so their sizes say too much.
local JOINTS = { { "LowerTorso", nil, "RightHip" }, { "RightUpperLeg", "RightHip", "RightKnee" }, { "RightLowerLeg", "RightKnee", "RightAnkle" }, { "RightFoot", "RightAnkle" } } :: { any }
local function legs(character: Model): number
	local down = 0
	for _, j in JOINTS do
		local limb = character:FindFirstChild(j[1])
		if not limb or not limb:IsA("BasePart") then return 2.5 end -- a body of six parts
		local top = j[2] and limb:FindFirstChild(j[2] .. "RigAttachment") :: Attachment?
		local low = j[3] and limb:FindFirstChild(j[3] .. "RigAttachment") :: Attachment?
		if (j[2] and not top) or (j[3] and not low) then
			local leg = character:FindFirstChild("RightUpperLeg") :: BasePart
			return 2.5 * leg.Size.Y / 1.2
		end
		down += (if top then top.Position.Y else 0) - (if low then low.Position.Y else -limb.Size.Y / 2)
	end
	return math.clamp(down, 0.8, 6)
end

function Costume.off(character: Model)
	local folder = character:FindFirstChild(Costume.FOLDER)
	if folder then folder:Destroy() end
end
function Costume.wear(character: Model, kind: string): boolean
	Costume.off(character)
	local suit, shapes = Costume.list[kind], game:GetService("ReplicatedStorage"):FindFirstChild("Shapes")
	if not suit or not shapes then return false end
	local folder = Instance.new("Folder")
	folder.Name = Costume.FOLDER
	folder:SetAttribute("Kind", kind)
	folder:SetAttribute("Tails", if suit.tails then Costume.TAILS else 0)
	for _, what in suit.pieces do
		for name, place in PLACES[what] do
			if suit.without and suit.without[name] then continue end
			local limb = character:FindFirstChild(place.limb)
			local new = limb ~= nil
			limb = limb or character:FindFirstChild(place.old)
			if not limb or not limb:IsA("BasePart") then continue end
			local size = if new then limb.Size else limb.Size * V(1, place.long, 1)
			local scale = size / place.made
			if what == "Head" then scale = Vector3.one * math.max(limb.Size.Y, 1.15) * 1.02 end -- an old head is wider than it looks
			if what == "Belt" then scale = V(scale.X, math.sqrt(scale.X * scale.Z), scale.Z) end
			local part, own = piece(folder, shapes, suit.mesh .. what, scale)
			if part then join(part, limb, (if new then place.at else place.low) * own) end
		end
	end
	-- the coat behind the legs: every piece hangs on the one above it
	local waist = character:FindFirstChild("LowerTorso") or character:FindFirstChild("Torso")
	if suit.tails and waist and waist:IsA("BasePart") then
		local wide = waist.Size.X / 2
		local scale = V(wide, legs(character) / 2.5, wide)
		local above, from = waist, C(0, if waist.Name == "Torso" then -0.75 else 0.05, waist.Size.Z / 2 + 0.17)
		for i = 1, Costume.TAILS do
			local part, own = piece(folder, shapes, suit.mesh .. "Tail" .. i, scale)
			if not part then break end
			local joint = join(part, above, own, "CoatTail" .. i)
			joint.C0 = from -- the joint is the upper edge, there it bends
			part.CFrame = above.CFrame * from * own
			above, from = part, own:Inverse() * C(0, -0.8 * scale.Y, 0.012)
		end
	end
	folder.Parent = character
	return true
end

return Costume
