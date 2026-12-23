-- The stage of the entrance, high up in the night: ten bodies of the player, one for every hero. Each steps out of his magic circle; whoever is looked at puts on his aura.
-- Only this player sees it. EntryClient leads the camera and takes everything away afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any

local GLOW, RING = "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__"
local DARK, STONE, MARBLE = Color3.fromRGB(34, 36, 52), Color3.fromRGB(62, 66, 88), Color3.fromRGB(150, 152, 168)
local WHITE = Color3.new(1, 1, 1)
local Stage = {}
Stage.TOP = CFrame.new(0, 1500, 0) -- middle of the floor; the heroes stand on an arc round it and look at it
Stage.RADIUS, Stage.STEP = 34, math.rad(10) -- studs, and from one hero to the next
Stage.WALK = 0.75 -- seconds from the circle to the place
local BEHIND = 6 -- how far behind the place the circle stands
local COUNT = #Heroes.order

-- Where hero number `i` stands, looking at the middle; `i` may lie between two of them, for the camera.
function Stage.spot(i: number): CFrame
	return Stage.TOP * CFrame.Angles(0, -(i - (COUNT + 1) / 2) * Stage.STEP, 0) * CFrame.new(0, 0, -Stage.RADIUS) * CFrame.Angles(0, math.pi, 0)
end

local R15 = { Root = "Root", W = "Waist", N = "Neck", RS = "RightShoulder", RE = "RightElbow", LS = "LeftShoulder", LE = "LeftElbow", RH = "RightHip", RK = "RightKnee", LH = "LeftHip", LK = "LeftKnee" }
local R6 = { Root = "RootJoint", N = "Neck", RS = "Right Shoulder", LS = "Left Shoulder", RH = "Right Hip", LH = "Left Hip" }
type Actor = {
	kind: string, tag: string, body: Model, root: BasePart, high: number, joints: { [string]: any }, basis: { [string]: CFrame }, born: number?, dressed: boolean, crown: { BasePart }, top: number?,
	gate: BasePart, picture: ImageLabel, lamp: PointLight, flare: number,
}

local function pose(a: Actor, want: any, weight: number) -- as in CombatClient: every joint is turned in its own axes
	for key, joint in a.joints do
		local d = want[key]
		if not d then continue end
		local cf = CFrame.fromOrientation(math.rad(d[1]), math.rad(d[2]), math.rad(d[3]))
		if key == "Root" and want.P then cf = CFrame.new(want.P[1], want.P[2], want.P[3]) * cf end
		local basis = a.basis[key]
		joint.Transform = joint.Transform:Lerp(basis:Inverse() * cf * basis, weight)
	end
end

-- Which parts hang together with the root. A body comes over the network piece by piece: limbs may be there before the torso that carries them.
local function held(character: Model): { [Instance]: boolean }
	local links: { [Instance]: { Instance } } = {}
	local function link(a: Instance?, b: Instance?)
		if not a or not b or not a:IsDescendantOf(character) or not b:IsDescendantOf(character) then return end
		links[a], links[b] = links[a] or {}, links[b] or {}
		table.insert(links[a], b)
		table.insert(links[b], a)
	end
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then
			link(d.Part0, d.Part1)
		elseif d:IsA("AnimationConstraint") or d:IsA("RigidConstraint") then -- hair and clothes hang on a RigidConstraint
			local a, b = d.Attachment0, d.Attachment1
			if a and b then link(a.Parent, b.Parent) end
		end
	end
	local found: { [Instance]: boolean } = {}
	local open: { Instance } = { character:FindFirstChild("HumanoidRootPart") }
	while #open > 0 do
		local part = table.remove(open) :: Instance
		if found[part] then continue end
		found[part] = true
		for _, other in links[part] or {} do table.insert(open, other) end
	end
	return found
end

local LIMBS15 = { "Head", "UpperTorso", "LowerTorso" }
for _, side in { "Left", "Right" } do for _, name in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do table.insert(LIMBS15, side .. name) end end
local LIMBS6 = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
-- Has the whole body arrived? First answer: head, torso and limbs, all joined; second: everything he wears as well.
function Stage.whole(character: Model): (boolean, boolean)
	local human = character:FindFirstChildOfClass("Humanoid")
	if not human or not character:FindFirstChild("HumanoidRootPart") then return false, false end
	local found = held(character)
	for _, name in if human.RigType == Enum.HumanoidRigType.R6 then LIMBS6 else LIMBS15 do
		local part = character:FindFirstChild(name)
		if not part or not found[part] then return false, false end
	end
	for _, item in character:GetChildren() do
		if item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle")
			if not handle or not found[handle] then return true, false end
		end
	end
	return true, true
end

function Stage.build(character: Model): any
	local world = Instance.new("Model")
	world.Name = "EntryStage"
	local function block(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanTouch, p.CanCollide, p.CastShadow = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or Enum.Material.Slate
		p.Parent = world
		return p
	end
	local function disc(wide: number, high: number, y: number, color: Color3, material: Enum.Material?): Part -- its upper side lies at y
		local p = block(Vector3.new(high, wide, wide), Stage.TOP * CFrame.new(0, y - high / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color, material)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function ghost(size: Vector3, cf: CFrame): Part
		local p = block(size, cf, WHITE, Enum.Material.SmoothPlastic)
		p.Transparency, p.CanQuery = 1, false
		return p
	end
	local wide = (Stage.RADIUS + BEHIND + 6) * 2
	disc(wide, 3, 0, DARK).CanCollide = true
	local rims: { BasePart } = { disc(wide + 1.2, 0.3, -0.02, WHITE, Enum.Material.Neon), disc((Stage.RADIUS - 6) * 2, 0.05, 0.03, WHITE, Enum.Material.Neon) }
	disc((Stage.RADIUS - 6) * 2 - 0.7, 0.05, 0.05, STONE, Enum.Material.Marble)
	for i = 0, COUNT do -- columns between the circles
		local at = Stage.spot(i + 0.5) * CFrame.new(0, 0, BEHIND + 1)
		block(Vector3.new(1.1, 9, 1.1), at * CFrame.new(0, 4.5, 0), MARBLE, Enum.Material.Marble)
		block(Vector3.new(1.8, 0.8, 1.8), at * CFrame.new(0, 0.4, 0), DARK)
		block(Vector3.new(1.7, 0.6, 1.7), at * CFrame.new(0, 9.2, 0), DARK)
		table.insert(rims, block(Vector3.one * 0.9, at * CFrame.new(0, 10.5, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35.3)), WHITE, Enum.Material.Neon))
	end
	local motes = Instance.new("ParticleEmitter") -- slow lights over the whole stage
	motes.Texture, motes.LightEmission, motes.LightInfluence, motes.Brightness = GLOW, 1, 0, 1.5
	motes.Rate, motes.Lifetime, motes.Speed, motes.Size = 22 * FX.quality, NumberRange.new(4, 7), NumberRange.new(0.6, 1.8), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.22), NumberSequenceKeypoint.new(1, 0) })
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Parent = ghost(Vector3.new(wide * 0.8, 1, wide * 0.5), Stage.TOP * CFrame.new(0, 0.5, -Stage.RADIUS * 0.7))
	local seal = ghost(Vector3.new(9.5, 0.05, 9.5), Stage.spot(1) * CFrame.new(0, 0.1, 0)) -- under the feet of the one who is looked at
	local function screen(part: Part, face: Enum.NormalId, bright: number): ImageLabel
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.SizingMode, gui.CanvasSize, gui.LightInfluence, gui.Brightness = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512), 0, bright
		gui.Parent = part
		local l = Instance.new("ImageLabel")
		l.BackgroundTransparency, l.Size, l.ImageTransparency = 1, UDim2.fromScale(1, 1), 1
		l.Parent = gui
		return l
	end
	local sealPicture = screen(seal, Enum.NormalId.Top, 1.3)
	world.Parent = workspace

	local was = character.Archivable
	character.Archivable = true
	local first = character:Clone()
	character.Archivable = was
	local joined = held(first)
	for _, tag in CollectionService:GetTags(first) do CollectionService:RemoveTag(first, tag) end
	for _, d in first:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Tool") then
			d:Destroy()
		elseif d:IsA("BasePart") and not joined[d] then
			d:Destroy() -- nothing carries it, it would only fall off the stage
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
			d.LocalTransparencyModifier = 0
		end
	end
	for name in first:GetAttributes() do first:SetAttribute(name, nil) end
	local human = first:FindFirstChildOfClass("Humanoid") :: Humanoid
	human.DisplayDistanceType, human.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	human.CameraOffset = Vector3.zero
	human.RequiresNeck, human.BreakJointsOnDeath = false, false
	local r6 = human.RigType == Enum.HumanoidRigType.R6

	local actors: { Actor } = {}
	for i, kind in Heroes.order do
		local hero = Heroes.list[kind]
		local body = if i == 1 then first else first:Clone()
		body.Name = "Entry_" .. kind
		local root = body:FindFirstChild("HumanoidRootPart") :: BasePart
		root.Anchored = true
		local h = body:FindFirstChildOfClass("Humanoid") :: Humanoid
		local a = { kind = kind, tag = hero.tag, body = body, root = root, high = root.Size.Y / 2 + (if r6 then 2 else h.HipHeight), joints = {}, basis = {}, born = nil, dressed = false, flare = 0 } :: any
		local byName: { [string]: any } = {}
		for _, d in body:GetDescendants() do if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then byName[d.Name] = d end end
		for key, name in (if r6 then R6 else R15) :: { [string]: string } do
			local joint = byName[name]
			if not joint then continue end
			a.joints[key], a.basis[key] = joint, if joint:IsA("Motor6D") then joint.C0.Rotation else CFrame.identity
		end
		a.crown = { body:FindFirstChild("Head") or root }
		for _, item in body:GetChildren() do
			local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
			if handle then table.insert(a.crown, handle) end
		end
		a.gate = ghost(Vector3.new(7, 7, 0.05), Stage.spot(i) * CFrame.new(0, 4.1, BEHIND))
		a.picture = screen(a.gate, Enum.NormalId.Front, 1.25)
		a.picture.Image = Circle.STYLES[kind].picture
		local holder = ghost(Vector3.one * 0.2, Stage.spot(i) * CFrame.new(0, 5.5, -4.5)) -- in front of him: in the night a body without a lamp is a black shape
		a.lamp = Instance.new("PointLight")
		a.lamp.Color, a.lamp.Range, a.lamp.Brightness = hero.main:Lerp(WHITE, 0.45), 11, 0
		a.lamp.Parent = holder
		actors[i] = a
		if i % 3 == 0 then task.wait() end -- a phone does not have to copy ten bodies in one frame
	end

	local stage = { actors = actors }
	local time, chosen = 0, -1
	local function dress(a: Actor, on: boolean) -- the effects of the game do the rest: aura, stance and entrance hang on the tag
		if a.dressed == on then return end
		a.dressed = on
		if on then CollectionService:AddTag(a.body, a.tag) else CollectionService:RemoveTag(a.body, a.tag) end
	end
	function stage.enter(i: number, quick: boolean?) -- steps out of the circle, or stands there at once
		local a = actors[i]
		if a.born then return end
		a.born = if quick then -10 else time
		a.root.CFrame = Stage.spot(i) * CFrame.new(0, a.high, if quick then 0 else BEHIND)
		a.body.Parent = workspace
		if quick then return end
		a.flare = 1
		local hero = Heroes.list[a.kind]
		local at = FX.anchor(a.gate.CFrame, Vector3.new(5, 7, 0.4), 2)
		FX.sound(at, "Whoosh", 0.7, 0.8 + i * 0.05)
		FX.burst(at, 1, { Texture = GLOW, Color = ColorSequence.new(hero.pale, hero.main), Lifetime = NumberRange.new(0.5), Speed = NumberRange.new(0), Size = NumberSequence.new(3, 9), Transparency = NumberSequence.new(0.25, 1), Brightness = 1.6 })
		FX.burst(at, 30, { Texture = GLOW, Color = ColorSequence.new(hero.pale, hero.main), Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(5, 15), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, 5, 0), Size = NumberSequence.new(0.4, 0), Brightness = 2.5 })
		task.delay(Stage.WALK, function() -- the last step
			if not world.Parent then return end
			local floor = FX.anchor(Stage.spot(i) * CFrame.new(0, 0.2, 0), Vector3.new(1, 0.1, 1), 1.5)
			FX.burst(floor, 2, { Texture = RING, Color = ColorSequence.new(hero.main), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.4, 0.6), Size = NumberSequence.new(1, 6), Transparency = NumberSequence.new(0.1, 1), Brightness = 2 })
		end)
	end
	function stage.wear(i: number, on: boolean) dress(actors[i], on) end
	function stage.choose(i: number) -- the one who is looked at; 0: nobody
		if chosen == i then return end
		chosen = i
		for k, a in actors do if k ~= i then dress(a, false) end end
		local hero = if i > 0 then Heroes.list[actors[i].kind] else nil
		local color = if hero then hero.main else Color3.fromRGB(120, 140, 230)
		for _, rim in rims do TweenService:Create(rim, TweenInfo.new(0.4), { Color = color:Lerp(Color3.new(0, 0, 0), 0.45) }):Play() end
		motes.Color = ColorSequence.new(color:Lerp(WHITE, 0.4))
		if not hero then return end
		actors[i].flare = 0.7
		seal.CFrame = Stage.spot(i) * CFrame.new(0, 0.1, 0)
		sealPicture.Image, sealPicture.ImageTransparency = Circle.STYLES[actors[i].kind].picture, 1
		TweenService:Create(sealPicture, TweenInfo.new(0.35), { ImageTransparency = 0.25 }):Play()
	end
	function stage.light(from: Vector3, way: Vector3): number? -- which hero lies under the finger
		local best, near = nil, 2.6
		for i in actors do
			local middle = Stage.spot(i).Position + Vector3.new(0, 3, 0)
			local along = (middle - from):Dot(way)
			local gap = (from + way * along - middle).Magnitude
			if along > 0 and gap < near then best, near = i, gap end
		end
		return best
	end
	local function measure(a: Actor): number -- how high over the floor his head and hair reach just now
		local best, head = 0, a.crown[1]
		for k, part in a.crown do
			local cf, half = part.CFrame, part.Size / 2
			local y = cf.Position.Y + math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z
			if k > 1 then y = math.min(y, head.Position.Y + 3.5) end -- big wings or a flag may leave the picture
			best = math.max(best, y - Stage.TOP.Position.Y)
		end
		return best
	end
	function stage.top(i: number): number -- the same without the haste of a jump; `i` may lie between two heroes
		local low = math.clamp(math.floor(i), 1, COUNT)
		local a, b = actors[low].top or 6, actors[math.min(low + 1, COUNT)].top or 6
		return a + (b - a) * math.clamp(i - low, 0, 1)
	end
	function stage.step(dt: number)
		time += dt
		seal.CFrame *= CFrame.Angles(0, dt * 0.4, 0)
		for i, a in actors do
			if not a.born then continue end
			local age = time - a.born
			local top = measure(a)
			local was = a.top or top
			a.top = was + (top - was) * (1 - math.exp(-dt * (if top > was then 6 else 1.2)))
			a.flare = math.max(a.flare - dt * 1.1, 0)
			local open = math.clamp(age / 0.35, 0, 1)
			a.picture.ImageTransparency = 1 - open * (0.5 + 0.45 * a.flare)
			a.gate.CFrame = Stage.spot(i) * CFrame.new(0, 4.1, BEHIND) * CFrame.Angles(0, 0, time * 0.25 + a.flare * 1.5)
			a.lamp.Brightness = open * (if i == chosen then 1.1 else 0.75)
			local k = math.clamp(age / Stage.WALK, 0, 1)
			a.root.CFrame = Stage.spot(i) * CFrame.new(0, a.high, BEHIND * (1 - k))
		end
	end
	function stage.pose(dt: number) -- before the physics, like all the poses of the game
		for i, a in actors do
			if not a.born or a.dressed then continue end
			local age = time - a.born
			local walk = 1 - math.clamp((age - Stage.WALK + 0.15) / 0.25, 0, 1)
			if walk > 0 then
				pose(a, Moves.dummy(time, walk, age * 9.5, true), math.min(dt * 18, 1))
			else
				pose(a, Moves.stance(a.kind, Moves.stances[a.kind].time + time + i, 0), math.min(dt * 9, 1))
			end
		end
	end
	function stage.destroy()
		for _, a in actors do
			dress(a, false)
			a.body:Destroy()
		end
		world:Destroy()
	end
	stage.choose(0)
	return stage
end

return Stage
