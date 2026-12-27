-- Shows the hill, its king, the crates from the sky and the shields of the bases. HillServer and TycoonServer decide everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Data = require(ReplicatedStorage:WaitForChild("HillData")) :: any
local Event = require(ReplicatedStorage:WaitForChild("EventData")) :: any
local Tycoon = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local remote = ReplicatedStorage:WaitForChild("Hill") :: RemoteEvent
local world = workspace:WaitForChild("Tycoon")
local player = Players.LocalPlayer
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rng = Random.new()
local GOLD, PALE, RED = Color3.fromRGB(255, 200, 70), Color3.fromRGB(255, 232, 160), Color3.fromRGB(255, 70, 60)
local GLOW, RING, FLOW, NET = "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__", "rbxassetid://__FLOW__", "rbxassetid://__SEANET__"

local function say(text: string, color: Color3, time: number) -- in the place of the messages of the tycoon
	local gui = player:FindFirstChild("PlayerGui")
	local line = gui and gui:FindFirstChild("TycoonGui")
	local bell = line and line:FindFirstChild("Say") :: BindableEvent?
	if bell then bell:Fire(text, color, time) end
end
local function colorOf(who: Player?): Color3
	local hero = who and Heroes.list[who:GetAttribute("Hero") or ""]
	return if hero then hero.main else GOLD
end
local function solid(size: Vector3, color: Color3, material: Enum.Material?): Part -- only on this screen, in nobody's way
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = size, color, material or Enum.Material.Neon
	p.Parent = workspace
	return p
end
local function ribbon(parent: BasePart, from: Vector3, to: Vector3, width: number, texture: string): Beam
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = from, to
	a.Parent, b.Parent = parent, parent
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Width0, beam.Width1 = width, width
	beam.Texture, beam.TextureMode = texture, Enum.TextureMode.Stretch
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence = true, 0.6, 0
	beam.Parent = parent
	return beam
end
local function ringOut(at: Vector3, color: Color3, wide: number)
	local spot = FX.anchor(C(at), V(4, 0.2, 4), 2.5)
	FX.burst(spot, 2, { Texture = RING, Color = ColorSequence.new(color), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.5, 0.8), Size = NumberSequence.new(2, wide), Transparency = NumberSequence.new(0, 1), Brightness = 2 })
	FX.burst(spot, 36, { Texture = GLOW, Color = ColorSequence.new(PALE, color), Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(12, 30), SpreadAngle = Vector2.new(35, 35), Acceleration = V(0, -26, 0), Size = NumberSequence.new(0.6, 0), Brightness = 2.4 })
	return spot
end

-- The hill -------------------------------------------------------------------------------------------------------------------
local disc = solid(V(0.06, 1, 1), GOLD) -- grows while somebody takes the hill
disc.Name = "HillDisc"
disc.Shape = Enum.PartType.Cylinder
disc.Transparency = 1
disc.CFrame = C(0, 0.2, 0) * A(0, 0, math.pi / 2)
local post = solid(Vector3.one * 0.2, GOLD)
post.Name = "HillBoard"
post.Transparency, post.CFrame = 1, C(0, 21.5, 0)
local gui = Instance.new("BillboardGui")
gui.Size, gui.MaxDistance, gui.LightInfluence, gui.Adornee = UDim2.fromScale(15, 5.4), 170, 0, post
gui.Parent = post
local function line(y: number, high: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromScale(0, y), UDim2.fromScale(1, high)
	l.Font, l.TextScaled = Enum.Font.GothamBlack, true
	l.TextColor3, l.TextStrokeTransparency = color, 0.25
	l.Parent = gui
	return l
end
local title, under = line(0, 0.55, GOLD), line(0.55, 0.4, Color3.new(1, 1, 1))
-- Some ultimates put a world of their own over the arena: there the hill, the crates and the bases have no place.
local WORLDS = { "StormField", "WindSky", "WaterDeep", "DrownField", "DuskField", "NightField", "TenField" } -- the folders of ThunderFX, SkyFX, OceanFX, DrownFX, DuskFX, BloomFX, TenFX
local inside = false
local function elsewhere(): boolean
	for _, name in WORLDS do
		local field = workspace:FindFirstChild(name)
		if field and not field:GetAttribute("Leaving") then return true end -- it already becomes clear: the island has to be there behind it
	end
	return false
end
local function veil(root: Instance?, gone: boolean?)
	local hide = if gone == nil then inside else gone
	for _, d in if root then root:GetDescendants() else {} do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = if hide then 1 else 0 elseif d:IsA("Beam") then d.Enabled = not hide end
	end
end

local shownProgress = 0
local beneath = false -- the own hero stands in the ring: the crown and the letters would hang right before his aim
local function clearView(hill: Instance?, body: BasePart?)
	local at = body and body.Position
	beneath = at ~= nil and at.Y < Data.HIGH and V(at.X, 0, at.Z).Magnitude < Data.RADIUS + 7
	if inside then return end
	for _, p in if hill then hill:GetChildren() else {} do
		if p.Name == "Crown" then p.LocalTransparencyModifier += ((if beneath then 1 else 0) - p.LocalTransparencyModifier) * 0.5 end
	end
end
local function paintHill(hill: Instance?)
	gui.Enabled = hill ~= nil and not inside and not beneath -- the ring itself tells him the rest: it grows, and it is red as long as somebody fights for it
	if not hill then
		shownProgress = 0
		return
	end
	local state = hill:GetAttribute("State") or "free"
	local king = Players:GetPlayerByUserId(hill:GetAttribute("King") or 0)
	local claimer = Players:GetPlayerByUserId(hill:GetAttribute("Claimer") or 0)
	local color = if state == "fight" then RED elseif claimer then colorOf(claimer) elseif king then colorOf(king) else GOLD
	if workspace:GetAttribute("Event") == "teams" then -- two teams: their colours, and a dispute is not red
		local holder = claimer or king
		local side = Event.SIDES[holder and holder:GetAttribute("EventSide") or ""]
		color = if state == "fight" or not side then (if holder then Event.list.teams.main else GOLD) else side.main
	end
	for _, p in hill:GetChildren() do if p.Name == "Ring" then p.Color = color end end
	disc.Color = color
	shownProgress = hill:GetAttribute("Progress") or 0
	local rate = hill:GetAttribute("Rate")
	title.Text = if king then king.DisplayName else "ЦАРЬ ГОРЫ"
	title.TextColor3 = if king then color else GOLD
	under.Text = if state == "fight" then "ИДЁТ БОЙ" elseif claimer then `Захватывает {claimer.DisplayName}` elseif king then (if rate then `Царь горы · +{Tycoon.text(rate)} в сек` else "Царь горы") else "Встань в круг и стой 3 секунды"
end

-- The crown above the head of the king
local crown: { { part: BasePart, at: CFrame } } = {}
for i = 1, 8 do
	local way = A(0, i * math.pi / 4, 0)
	for _, x in { { V(0.52, 0.34, 0.14), C(0, 0, 0.6), false }, { V(0.26, 0.5, 0.12), C(0, 0.36, 0.6), false }, { Vector3.one * 0.2, C(0, 0.7, 0.6), true } } do
		local p = solid(x[1], if x[3] then PALE else GOLD, if x[3] then nil else Enum.Material.Metal)
		p.Name, p.Transparency = "Crown", 1
		table.insert(crown, { part = p, at = way * x[2] })
	end
end
local wearer: Player? = nil
local function headOf(who: Player?): BasePart?
	local character = who and who.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then character:FindFirstChild("Head") :: BasePart? else nil
end

-- Crates --------------------------------------------------------------------------------------------------------------------------
type Piece = { part: BasePart, kind: string, home: CFrame }
type Chest = { model: Instance, pieces: { Piece }, place: CFrame, born: number, at: Vector3, gold: boolean, color: Color3, lamp: BasePart, ray: Beam, landed: boolean, opened: number?, burst: boolean, phase: number }
local chests: { Chest } = {}
local yard = world:WaitForChild("Crates")
local BLUE = Color3.fromRGB(120, 200, 255)
-- Seconds after somebody has touched it: it trembles until the lock bursts, the lid flies open, in the end it is gone.
local BURST, WIDE, GONE = 0.42, 1.85, 2.75
local function arrive(m: Instance)
	task.wait() -- all parts have arrived
	if not m.Parent then return end
	local at, gold, place = m:GetAttribute("At"), m:GetAttribute("Gold") == true, m:GetAttribute("Place")
	if not at or not place then return end -- opened before he came
	local color = if gold then GOLD else BLUE
	local pieces: { Piece } = {}
	for _, p in m:GetChildren() do if p:IsA("BasePart") then 
		p:SetAttribute("Whole", p.Size) -- it shrinks in the end
		table.insert(pieces, { part = p, kind = p:GetAttribute("Piece") or "Body", home = place:ToObjectSpace(p.CFrame) })
	end end
	local lamp = solid(Vector3.one * 0.2, color) -- a ray that can be seen from every base
	lamp.Name, lamp.Transparency, lamp.CFrame = "CrateLight", 1, C(at + V(0, 4, 0))
	lamp.Parent = m
	local ray = ribbon(lamp, V(0, -3.6, 0), V(0, 85, 0), if gold then 9 else 6, FLOW)
	ray.TextureMode, ray.TextureLength, ray.TextureSpeed = Enum.TextureMode.Static, 40, 0.4
	ray.Color, ray.Transparency = ColorSequence.new(color), NumberSequence.new(if gold then 0.1 else 0.25, 1)
	ray.Width1 = 1.5
	table.insert(chests, { model = m, pieces = pieces, place = place, born = m:GetAttribute("Born"), at = at, gold = gold, color = color, lamp = lamp, ray = ray, landed = false, burst = false, phase = at.X })
	if workspace:GetAttribute("Event") ~= "rain" and workspace:GetServerTimeNow() - m:GetAttribute("Born") < 2 then
		if m:GetAttribute("High") then
			say(if gold then "Золотой ящик на небесном острове! Встань в столб ветра" else "Ящик на небесном острове! Встань в столб ветра", if gold then GOLD else BLUE, 3)
		elseif gold then
			say("Упал золотой ящик! Ищи жёлтый луч", GOLD, 2.6)
		end
	end
end
yard.ChildAdded:Connect(arrive)
for _, m in yard:GetChildren() do task.spawn(arrive, m) end

local HINGE, LOCK = Data.HINGE :: Vector3, Data.LOCK :: Vector3
local function pose(c: Chest, body: CFrame, lid: number, lock: CFrame?, size: number) -- `lid`: how far it is open, `lock`: where the lock flies, seen from its place
	for _, p in c.pieces do
		local at = p.home
		if p.kind == "Lid" and lid ~= 0 then at = C(HINGE) * A(lid, 0, 0) * C(-HINGE) * at end
		if p.kind == "Lock" and lock then at = C(LOCK) * lock * C(-LOCK) * at end
		if size ~= 1 then at = C(at.Position * size) * at.Rotation end
		p.part.CFrame = c.place * body * at
	end
end
local function swing(t: number): number -- the lid: flies past its goal, comes back and settles
	if t <= 0 then return 0 end
	return WIDE * (1 - math.exp(-6.5 * t) * math.cos(t * 11))
end
local function fountain(c: Chest, who: Player?, many: number) -- coins leap out of the chest, hang for a moment and rush to the hero who has opened it
	local mouth = c.place * V(0, 2, -0.2)
	for i = 1, many do
		task.delay(i * 0.035, function()
			local coin = solid(V(0.16, 1, 1) * rng:NextNumber(0.75, 1.1), GOLD, Enum.Material.Metal)
			coin.Name, coin.Shape = "CrateCoin", Enum.PartType.Cylinder
			local a, far, high, spin = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(1, 3.6), rng:NextNumber(4, 7.5), rng:NextNumber(5, 11)
			local top = mouth + V(math.cos(a) * far, high, math.sin(a) * far)
			local born, up, fly = os.clock(), rng:NextNumber(0.42, 0.55), rng:NextNumber(0.3, 0.42)
			local tilt = A(a, a * 2, 0)
			while true do
				local t = os.clock() - born
				if t >= up + fly then break end
				local at
				if t < up then
					local k = t / up
					at = mouth:Lerp(top, 1 - (1 - k) ^ 2)
				else
					local k = (t - up) / fly
					local body = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					at = top:Lerp(if body then body.Position else c.at + V(math.cos(a) * 5, 0.3, math.sin(a) * 5), k * k * k)
				end
				coin.CFrame = C(at) * tilt * A(t * spin, t * spin * 0.6, 0)
				RunService.RenderStepped:Wait()
			end
			coin:Destroy()
		end)
	end
end
local function number(c: Chest, sum: number) -- how much it was, rises out of the chest
	local board = Instance.new("BillboardGui")
	board.Name = "CrateSum"
	board.Size, board.StudsOffsetWorldSpace, board.MaxDistance, board.LightInfluence, board.AlwaysOnTop, board.Adornee = UDim2.fromScale(9, 2), V(0, 1, 0), 120, 0, true, c.lamp
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size = 1, UDim2.fromScale(1, 1)
	l.Font, l.TextScaled, l.TextColor3, l.TextStrokeTransparency = Enum.Font.GothamBlack, true, if c.gold then PALE else GOLD, 0.2
	l.Text = `+{Tycoon.text(sum)}`
	l.Parent = board
	board.Parent = c.lamp
	TweenService:Create(board, TweenInfo.new(1.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = V(0, 5.5, 0) }):Play()
	task.delay(1.5, function() TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end)
end
local opening: { [Instance]: { who: Player, sum: number } } = {}
local function spill(c: Chest) -- the moment the lid flies open
	local told = opening[c.model]
	opening[c.model] = nil
	local near = (workspace.CurrentCamera.CFrame.Position - c.at).Magnitude < 160
	if near then
		local spot = ringOut(c.at + V(0, 2.2, 0), c.color, if c.gold then 22 else 13)
		FX.sound(spot, "HitSound", 0.7, 0.8)
		FX.sound(spot, "DawnGlint", 0.9, if c.gold then 0.8 else 1)
		local shaft = ribbon(c.lamp, V(0, -2.2, 0), V(0, 9, 0), 3.4, FLOW) -- light out of the open chest
		shaft.TextureMode, shaft.TextureLength, shaft.TextureSpeed = Enum.TextureMode.Static, 14, 1.4
		shaft.Color, shaft.Width1 = ColorSequence.new(PALE, c.color), 6.5
		shaft.Transparency = NumberSequence.new(0.35, 1)
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range = c.color, 0.7, 13
		lamp.Parent = c.lamp
		task.delay(1.6, function()
			TweenService:Create(lamp, TweenInfo.new(0.7), { Brightness = 0 }):Play()
			TweenService:Create(shaft, TweenInfo.new(0.7), { Width0 = 0, Width1 = 0 }):Play()
		end)
		fountain(c, told and told.who, math.floor((if c.gold then 26 else 14) * (0.5 + 0.5 * FX.quality)))
		if told then number(c, told.sum) end
	end
	if told and told.who == player then say(`{if c.gold then "Золотой ящик" else "Ящик"}: +{Tycoon.text(told.sum)}`, GOLD, 1.6) end
end
local function crates(server: number) -- every frame
	local eye = workspace.CurrentCamera.CFrame.Position
	for i = #chests, 1, -1 do
		local c = chests[i]
		if not c.model.Parent then
			opening[c.model] = nil
			table.remove(chests, i)
			continue
		end
		local opened = c.model:GetAttribute("Opened")
		if opened and not c.opened then
			c.opened = os.clock() -- his own clock from here on: the message may come a little late, nothing of it is left out
			c.ray.Enabled = false
			if (eye - c.at).Magnitude < 160 then FX.sound(c.lamp, "Whoosh", 0.5, 0.7) end
		end
		if c.opened then
			local t = os.clock() - c.opened
			if t >= BURST and not c.burst then
				c.burst = true
				spill(c)
			end
			local s, shake = t - BURST, math.clamp(t / BURST, 0, 1)
			if s < 0 then -- trembles harder and harder, the lid already rattles
				pose(c, C(0, 0.18 * shake * math.abs(math.sin(t * 34)), 0) * A(0.05 * shake * math.sin(t * 47), 0, 0.09 * shake * math.sin(t * 39)), 0.1 * shake * math.abs(math.sin(t * 30)), nil, 1)
			else
				local hop = if s < 0.32 then 1.1 * math.sin(s / 0.32 * math.pi) else 0
				local size = 1 - math.clamp((s - GONE + BURST + 0.35) / 0.35, 0, 1) ^ 2
				pose(c, C(0, hop, 0) * A(-0.12 * math.exp(-5 * s) * math.sin(s * 16), 0, 0), swing(s), C(s * 3, 9 * s - 17 * s * s, -8 * s) * A(-s * 13, s * 5, 0), math.max(size, 0.02))
				for _, p in c.pieces do
					if p.kind == "Lock" and s > 0.75 or size <= 0 then p.part.Transparency = 1 end
				end
				if size < 1 and size > 0 then for _, p in c.pieces do
					p.part.Size = (p.part:GetAttribute("Whole") or p.part.Size) * math.max(size, 0.02)
				end end
			end
			continue
		end
		local t = (server - c.born) / Data.FALL
		if t < 1 then
			t = math.clamp(t, 0, 1)
			pose(c, C(0, 95 * (1 - t * t), 0) * A(0, (1 - t) * 4, (1 - t) * 0.5), 0, nil, 1) -- heavier and heavier
			continue
		end
		local lies, near = server - c.born - Data.FALL, (eye - c.at).Magnitude < 160
		if not c.landed then
			c.landed = true
			pose(c, CFrame.identity, 0, nil, 1)
			if lies < 1 and near then FX.sound(ringOut(c.at + V(0, 0.4, 0), c.color, 16), "Thunder", 0.3, 2) end -- otherwise it lay there before he came
		end
		if not near then continue end
		if lies < 0.6 then -- jumps up once more, the lid claps
			pose(c, C(0, 1.1 * math.sin(math.min(lies / 0.36, 1) * math.pi), 0) * A(0, 0, 0.1 * math.sin(lies * 18) * (1 - lies / 0.6)), 0.3 * math.max(math.sin(lies * 9), 0) * (1 - lies / 0.6), nil, 1)
		else -- something in there wants to get out: it hops now and then
			local beat = (lies + c.phase) % 2.6
			if beat < 0.5 then
				local k = math.sin(beat / 0.5 * math.pi)
				pose(c, C(0, 0.35 * k, 0) * A(0, 0, 0.05 * math.sin(beat * 40) * k), 0.12 * k, nil, 1)
			elseif beat < 0.6 then
				pose(c, CFrame.identity, 0, nil, 1)
			end
		end
	end
end

-- Shields ----------------------------------------------------------------------------------------------------------------------------
type Curtain = { beams: { Beam }, shut: boolean }
local curtains: { [Instance]: Curtain } = {}
local spot = solid(V(13, 13, 0.05), GOLD) -- where he is about to run into one
spot.Name, spot.Transparency = "ShieldSpot", 1
local marks: { Decal } = {}
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	for _, picture in { RING, NET } do
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Transparency = face, picture, 1
		d.Parent = spot
		table.insert(marks, d)
	end
end
local function shields()
	for i = 1, Tycoon.BASES do
		local base = world:FindFirstChild("Base" .. i)
		local core = base and base:FindFirstChild("Core")
		local walls = core and core:FindFirstChild("Shield")
		local front = walls and walls:FindFirstChild("Front") :: BasePart?
		if not base or not walls or not front then continue end
		local mine = base:GetAttribute("Owner") == player.UserId or player:GetAttribute("Guest") == i
		local shut = base:GetAttribute("Shut") == true
		for _, wall in walls:GetChildren() do if wall:IsA("BasePart") then wall.CanCollide = shut and not mine end end
		local c = curtains[walls]
		if not c then
			c = { beams = {}, shut = false }
			curtains[walls] = c
			local low = -front.Size.Y / 2 - Data.WALL.top / 2 + front.Size.Y / 2
			for k, high in { 2.6, 7.5 } do
				local beam = ribbon(front, V(-Data.WALL.x, low + high, 0), V(Data.WALL.x, low + high, 0), if k == 1 then 6 else 13, FLOW)
				beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Static, if k == 1 then 16 else 30, if k == 1 then 0.5 else -0.3
				table.insert(c.beams, beam)
			end
			walls.Destroying:Once(function() curtains[walls] = nil end)
		end
		local hero = Heroes.list[base:GetAttribute("Kind") or ""]
		for k, beam in c.beams do
			beam.Color = ColorSequence.new(if hero then hero.main else GOLD)
			beam.Enabled = shut and not world:GetAttribute("Elsewhere")
			local clear = (if k == 1 then 0.5 else 0.78) + (if mine then 0.14 else 0)
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, clear), NumberSequenceKeypoint.new(0.88, clear), NumberSequenceKeypoint.new(1, 1) })
		end
	end
end
local bumped = 0
local function touch(root: BasePart?) -- the shield lights up where a stranger comes close to it
	local best, far = nil :: CFrame?, 9
	local owner, color = 0, GOLD
	for i = 1, if root then Tycoon.BASES else 0 do
		local base = world:FindFirstChild("Base" .. i)
		if not base or not base:GetAttribute("Shut") or base:GetAttribute("Owner") == player.UserId or player:GetAttribute("Guest") == i then continue end
		local origin = Tycoon.origin(i)
		local at = origin:PointToObjectSpace((root :: BasePart).Position)
		local w = Data.WALL
		if math.abs(at.X) > w.x + far or at.Z < w.front - far or at.Z > w.back + far or at.Y > w.top then continue end
		local x, z = math.clamp(at.X, -w.x, w.x), math.clamp(at.Z, w.front, w.back)
		local way = V(at.X - x, 0, at.Z - z)
		if way.Magnitude < 0.2 or way.Magnitude > far then continue end
		best, far = origin * C(x, at.Y + 1, z) * CFrame.lookAlong(Vector3.zero, if math.abs(way.X) > math.abs(way.Z) then V(way.X, 0, 0) else V(0, 0, way.Z)), way.Magnitude
		owner = base:GetAttribute("Owner") or 0
		local hero = Heroes.list[base:GetAttribute("Kind") or ""]
		color = if hero then hero.main else GOLD
	end
	for k, d in marks do
		d.Transparency = if best then math.clamp((if k % 2 == 1 then 0.1 else 0.35) + far / 9 * 0.8, 0, 1) else 1
		d.Color3 = color
	end
	if best then spot.CFrame = best end
	if best and far < 2.2 and os.clock() > bumped then
		bumped = os.clock() + 6
		local who = Players:GetPlayerByUserId(owner)
		say(`Щит! Это база игрока {if who then who.DisplayName else "другого игрока"}`, Color3.fromRGB(150, 215, 255), 1.8)
		FX.sound(spot, "Whoosh", 0.35, 2.4)
	end
end

local checked = 0
RunService.RenderStepped:Connect(function(dt: number)
	local now, server = os.clock(), workspace:GetServerTimeNow()
	local character = player.Character
	touch(character and character:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local other = elsewhere()
	if (world:GetAttribute("Elsewhere") == true) ~= other then
		world:SetAttribute("Elsewhere", if other then true else nil)
		veil(workspace:FindFirstChild("Island"), other)
		for _, d in world:GetChildren() do if d:IsA("BasePart") and d.Material == Enum.Material.Neon then d.LocalTransparencyModifier = if other then 1 else 0 end end -- the bright edge of the arena
	end -- only on this screen: TycoonClient hides the bases
	other = other or Scene.running() or workspace:FindFirstChild("Canyon") ~= nil -- in a film the pillars would stand before the camera; the ground of the arena opens: the bases stay, the hill would hang over the gap
	if other ~= inside then
		inside, checked = other, 0
		disc.LocalTransparencyModifier = if inside then 1 else 0
		if not inside then
			veil(world:FindFirstChild("Hill"))
			veil(world:FindFirstChild("SkyCrystal"))
			veil(yard)
		end
	end
	if now > checked then
		checked = now + 0.2
		local hill = world:FindFirstChild("Hill")
		clearView(hill, character and character:FindFirstChild("HumanoidRootPart") :: BasePart?)
		paintHill(hill)
		if inside then -- again and again: a crate may come down meanwhile
			veil(hill)
			veil(world:FindFirstChild("SkyCrystal"))
			veil(yard)
		end
		local king = hill and Players:GetPlayerByUserId(hill:GetAttribute("King") or 0)
		if king ~= wearer then wearer = king end
		shields()
	end
	local wide = disc.Size.Y / 2 / Data.RADIUS -- the disc follows softly
	wide += (shownProgress - wide) * math.min(dt * 8, 1)
	disc.Size = V(0.06, math.max(wide * Data.RADIUS * 2, 0.05), math.max(wide * Data.RADIUS * 2, 0.05))
	disc.Transparency = if wide > 0.03 then 0.55 else 1
	local head = headOf(wearer)
	local place = head and C(head.Position + V(0, 1.15 + math.sin(now * 2.2) * 0.1, 0)) * A(0, now * 0.9, 0)
	for _, c in crown do
		c.part.Transparency = if place then 0 else 1
		if place then c.part.CFrame = place * c.at end
	end
	crates(server)
end)

local events: { [string]: (...any) -> () } = {
	king = function(who: Player)
		if who == player then
			say("Ты царь горы! Стой здесь и получай монеты", GOLD, 2.6)
		else
			say(`{who.DisplayName} теперь царь горы!`, PALE, 1.8)
		end
		FX.sound(ringOut(V(0, 0.6, 0), colorOf(who), 30), "Thunder", 0.4, 1.5)
	end,
	lost = function(sum: number) say(if sum > 0 then `Ты больше не царь горы. Заработано {Tycoon.text(sum)}` else "Ты больше не царь горы", PALE, 2.4) end,
	crate = function(m: Instance?, _: boolean, who: Player, sum: number) if m then opening[m] = { who = who, sum = sum } end end, -- shown when the lid flies open
}
remote.OnClientEvent:Connect(function(what: string, ...)
	local act = events[what]
	if act then act(...) end
end)
