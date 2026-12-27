-- Shows the hill, its king, the crates from the sky and the shields of the bases. HillServer and TycoonServer decide everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Data = require(ReplicatedStorage:WaitForChild("HillData")) :: any
local Tycoon = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local remote = ReplicatedStorage:WaitForChild("Hill") :: RemoteEvent
local world = workspace:WaitForChild("Tycoon")
local player = Players.LocalPlayer
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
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
local WORLDS = { "StormField", "WindSky", "WaterDeep", "DrownField", "DuskField", "NightField" } -- the folders of ThunderFX, SkyFX, OceanFX, DrownFX, DuskFX, BloomFX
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
local function paintHill(hill: Instance?)
	gui.Enabled = hill ~= nil and not inside
	if not hill then
		shownProgress = 0
		return
	end
	local state = hill:GetAttribute("State") or "free"
	local king = Players:GetPlayerByUserId(hill:GetAttribute("King") or 0)
	local claimer = Players:GetPlayerByUserId(hill:GetAttribute("Claimer") or 0)
	local color = if state == "fight" then RED elseif claimer then colorOf(claimer) elseif king then colorOf(king) else GOLD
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
type Fall = { model: Instance, parts: { { part: BasePart, home: CFrame } }, born: number, at: Vector3, color: Color3 }
local falling: { Fall } = {}
local yard = world:WaitForChild("Crates")
local function arrive(m: Instance)
	task.wait() -- all parts have arrived
	if not m.Parent then return end
	local at, gold = m:GetAttribute("At"), m:GetAttribute("Gold")
	local color = if gold then GOLD else Color3.fromRGB(120, 200, 255)
	local parts = {}
	for _, p in m:GetChildren() do if p:IsA("BasePart") then table.insert(parts, { part = p, home = p.CFrame }) end end
	table.insert(falling, { model = m, parts = parts, born = m:GetAttribute("Born"), at = at, color = color })
	local lamp = solid(Vector3.one * 0.2, color) -- a ray that can be seen from every base
	lamp.Name, lamp.Transparency, lamp.CFrame = "CrateLight", 1, C(at + V(0, 4, 0))
	lamp.Parent = m
	local ray = ribbon(lamp, V(0, -3.6, 0), V(0, 85, 0), if gold then 9 else 6, FLOW)
	ray.TextureMode, ray.TextureLength, ray.TextureSpeed = Enum.TextureMode.Static, 40, 0.4
	ray.Color, ray.Transparency = ColorSequence.new(color), NumberSequence.new(if gold then 0.1 else 0.25, 1)
	ray.Width1 = 1.5
	if gold and workspace:GetServerTimeNow() - m:GetAttribute("Born") < 2 then say("Упал золотой ящик! Ищи жёлтый луч", GOLD, 2.6) end
end
yard.ChildAdded:Connect(arrive)
for _, m in yard:GetChildren() do task.spawn(arrive, m) end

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
	for i = #falling, 1, -1 do
		local f = falling[i]
		local t = math.clamp((server - f.born) / Data.FALL, 0, 1)
		if f.model.Parent and t < 1 then
			local lift = C(0, 95 * (1 - t * t), 0) -- heavier and heavier
			local turn = C(f.at) * A(0, (1 - t) * 4, (1 - t) * 0.5) * C(f.at):Inverse()
			for _, p in f.parts do p.part.CFrame = lift * turn * p.home end
			continue
		end
		table.remove(falling, i)
		if not f.model.Parent then continue end
		for _, p in f.parts do p.part.CFrame = p.home end
		if server - f.born > Data.FALL + 1 then continue end -- it lay there before he came
		if (workspace.CurrentCamera.CFrame.Position - f.at).Magnitude > 160 then continue end
		FX.sound(ringOut(f.at + V(0, 0.4, 0), f.color, 16), "Thunder", 0.3, 2)
	end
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
	crate = function(at: Vector3, gold: boolean, who: Player, sum: number)
		local spot = ringOut(at + V(0, 1.5, 0), if gold then GOLD else Color3.fromRGB(120, 200, 255), if gold then 20 else 11)
		FX.sound(spot, "Whoosh", 0.6, 1.9)
		for i = 1, if gold then 12 else 7 do -- coins jump out
			local coin = solid(V(0.16, 1, 1), GOLD, Enum.Material.Metal)
			coin.Shape = Enum.PartType.Cylinder
			local a, turn = i * 2.4, A(i, i * 2, 0)
			local from = C(at + V(0, 2.4, 0)) * turn
			local top, down = at + V(math.cos(a) * 2.6, 6.5 + i % 3, math.sin(a) * 2.6), at + V(math.cos(a) * 5, 0.4, math.sin(a) * 5)
			coin.CFrame = from
			TweenService:Create(coin, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = C(top) * turn * A(2, 1, 0) }):Play()
			task.delay(0.32, function()
				TweenService:Create(coin, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = C(down) * turn * A(5, 3, 0) }):Play()
				task.wait(0.4)
				coin:Destroy()
			end)
		end
		if who == player then say(`{if gold then "Золотой ящик" else "Ящик"}: +{Tycoon.text(sum)}`, GOLD, 1.6) end
	end,
}
remote.OnClientEvent:Connect(function(what: string, ...)
	local act = events[what]
	if act then act(...) end
end)
