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
	Head = { Head = { limb = "Head", old = "Head", made = V(1, 1, 1), at = C(), low = C(), long = 1 } },
	Thigh = both("Thigh", "UpperLeg", "Leg", V(1, 1.2, 1), C(), C(0, 0.45, 0), 0.5, true),
	Shin = both("Shin", "LowerLeg", "Leg", V(1, 1.2, 1), C(), C(0, -0.4, 0), 0.5, false),
	Shoe = both("Shoe", "Foot", "Leg", V(1, 0.3, 1), C(), C(0, -0.85, 0), 0.15, false),
	Sleeve = both("Sleeve", "UpperArm", "Arm", V(1, 1.17, 1), C(), C(0, 0.45, 0), 0.5, true),
	Cuff = both("Cuff", "LowerArm", "Arm", V(1, 1.05, 1), C(), C(0, -0.4, 0), 0.5, true),
	Shoulder = both("Shoulder", "UpperArm", "Arm", V(1, 1.17, 1), C(0, 0.2, 0), C(0, 0.6, 0), 0.5, true),
}
Costume.list = {
	dragon = { name = "Воин дракона", mesh = "SuitFire", pieces = { "Plate", "Belt", "Head", "Thigh", "Shin", "Shoe", "Sleeve", "Cuff", "Shoulder" } },
	ice = { name = "Повелитель мороза", mesh = "SuitIce", pieces = { "Plate", "Belt", "Thigh", "Shin", "Shoe", "Sleeve", "Cuff" }, without = { CuffRight = true } }, -- the aura gives him a gauntlet of ice there, and a crown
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
	if waist and waist:IsA("BasePart") then
		local wide = waist.Size.X / 2
		local leg = character:FindFirstChild("RightUpperLeg")
		local scale = V(wide, if leg and leg:IsA("BasePart") then leg.Size.Y / 1.2 else 1, wide)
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
