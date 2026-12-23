-- The way into the game (EntryClient, EntryStage) with the real scripts in the pretend world: parade, looking round, buying, picking, waking up on the own base. From aura/:
--   lune run tests/entry.luau                             all checks
--   lune run tests/entry.luau frame SCREEN SCALE          are all ten heroes in the picture from hair to feet, for a body SCALE times as big
--   lune run tests/entry.luau film OUT.json SCREEN [fps]     writes parade, overview and a look at some heroes down for film.mjs
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim, Layout = require("./sim"), require("./layout")
local V3, CF, Enum = R.Vector3, R.CFrame, R.Enum
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
for _, item in place:GetService("Lighting"):GetChildren() do if item.ClassName == "BloomEffect" then Sim.import(item, Sim.game:GetService("Lighting")) end end
Sim.modules()
Sim.floor = 0.5
local film = process.args[1] == "film"
local framing = process.args[1] == "frame" -- SCREEN SCALE: does everybody's head stay in the picture, with a body of that size
local Heroes, Data = Sim.module("server", "HeroData"), Sim.module("server", "TycoonData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	if not film then print(if ok then "ok  " else "FAIL", what, extra or "") end
	if not ok then fails += 1 end
end
local function errors()
	for _, e in Sim.errors do
		print("ERROR", e)
		fails += 1
	end
	Sim.errors = {}
end

Sim.saves.p1 = { coins = 70000, items = { "gen1" }, heroes = { "wind" }, time = 0 }
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local player, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0), { Head = R.Color3.fromRGB(232, 190, 150), All = R.Color3.fromRGB(66, 70, 84), RightUpperArm = R.Color3.fromRGB(150, 40, 44), LeftUpperArm = R.Color3.fromRGB(150, 40, 44) })
local hero = spawnBody()
-- As seen in Studio: the body comes piece by piece, limbs before the torso and the head, clothes last, and HasAppearanceLoaded says yes all the time.
if framing then
	local k = tonumber(process.args[3]) or 1
	for _, part in hero:GetDescendants() do
		if part:IsA("BasePart") then part.Size *= k elseif part:IsA("Motor6D") then part.C0, part.C1 = CF.new(part.C0.Position * k), CF.new(part.C1.Position * k) end
	end
	hero:FindFirstChildOfClass("Humanoid").HipHeight = 2 * k
end
local late: { any } = {}
if not film then
	local hat = Sim.new("Accessory")
	hat.Name = "Hat"
	local handle = Sim.new("Part", hat)
	handle.Name = "Handle"
	handle.Size = V3.new(1.6, 1.4, 1.6)
	local rigid = Sim.new("RigidConstraint", handle) -- as in Studio, not a Weld
	rigid.Attachment0, rigid.Attachment1 = Sim.new("Attachment", handle), Sim.new("Attachment", hero:FindFirstChild("Head"))
	rigid.Attachment1.CFrame = CF.new(0, 0.5, 0)
	for _, name in { "LowerTorso", "UpperTorso", "Head" } do
		local part = hero:FindFirstChild(name)
		part.Parent = nil
		table.insert(late, part)
	end
	table.insert(late, hat)
end
local root, human = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
local home, camera = player:FindFirstChild("PlayerGui"), workspace.CurrentCamera
Layout.install(Sim, Layout.SCREENS[if framing then process.args[2] else process.args[3] or "pro"])
Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 14, 0)) * CF.Angles(-0.5, 0, 0) * CF.new(0, 0, 25) end
local picture = workspace.CurrentCamera.ViewportSize
workspace.CurrentCamera.ViewportSize = R.Vector2.new(1, 1) -- as in Studio: for a moment the camera has no real size yet
Sim.start("client", "EntryClient.client.luau")
Sim.task.delay(0.5, function() workspace.CurrentCamera.ViewportSize = picture end)
for _, name in { "CombatClient", "AuraClient", "TycoonClient" } do Sim.start("client", name .. ".client.luau") end
local input = Sim.game:GetService("UserInputService")
local function key(code: any)
	local i = Sim.new("InputObject")
	i.UserInputType, i.KeyCode = Enum.UserInputType.Keyboard, code
	input.InputBegan:Fire(i, false)
end
local function gui(): any return home:FindFirstChild("EntryGui") end
local function find(name: string): any return gui():FindFirstChild(name, true) end
local function dressed(): { string }
	local list = {}
	for _, kind in Heroes.order do
		local body = workspace:FindFirstChild("Entry_" .. kind)
		if body and Sim.game:GetService("CollectionService"):HasTag(body, Heroes.list[kind].tag) then table.insert(list, kind) end
	end
	return list
end
local function bodies(): number
	local n = 0
	for _, kind in Heroes.order do if workspace:FindFirstChild("Entry_" .. kind) then n += 1 end end
	return n
end
local function look(kind: string)
	gui():FindFirstChild("Choice"):FindFirstChild(kind).Activated:Fire()
end

if film then
	local Stage = Sim.module("client", "EntryStage")
	Sim.advance(0.2)
	local function clear() -- the dummies would stand on the stage
		for _, m in workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChildOfClass("Humanoid") and not string.find(m.Name, "Entry_") then m:PivotTo(CF.new(0, -900, 0)) m:FindFirstChild("HumanoidRootPart").Anchored = true end end
	end
	clear()
	workspace.ChildAdded:Connect(function() Sim.task.defer(clear) end)
	root.Anchored = true
	Sim.floor = Stage.TOP.Position.Y -- the auras look for the floor
	require("./film")(Sim, { "film", process.args[2], "entry", "entry", process.args[4] or "10", "own" }, function() end, function()
		for _, x in { { 11.2, "ice" }, { 13.4, "bolt" }, { 15.6, "demon" } } do Sim.task.delay(x[1], look, x[2]) end
	end, hero, 0)
	errors()
	return
end

Sim.advance(2)
check("nobody steps out while the body is not complete", bodies() == 0 and #late == 4, bodies())
for _, part in late do
	part.Parent = hero
	Sim.advance(0.2)
end
check("nor before the clothes are on", bodies() == 0, bodies())
Sim.advance(1)
check("the first one steps out soon afterwards", bodies() == 1, bodies())
Sim.advance(0.4)
errors()
do
	local copy, missing = workspace:FindFirstChild("Entry_dragon"), {}
	for _, item in hero:GetChildren() do if (item:IsA("BasePart") or item:IsA("Accessory")) and not (copy and copy:FindFirstChild(item.Name)) then table.insert(missing, item.Name) end end
	check("the hero on the stage has all parts and his hat", copy and #missing == 0, table.concat(missing, ","))
	local whole, dressed_ = Sim.module("client", "EntryStage").whole(copy)
	check("and they are joined", whole and dressed_)
end
check("the player is marked as choosing", player:GetAttribute("Entering") == true and player:GetAttribute("Menu") == "EntryGui")
check("nothing else is on the screen", not home:FindFirstChild("CombatGui").Enabled and not home:FindFirstChild("TycoonGui").Enabled and not home:FindFirstChild("HeroMenu").Enabled)
check("the heroes come one by one", bodies() >= 1 and bodies() <= 3, bodies())
Sim.advance(3)
check("more of them later", bodies() >= 5 and bodies() <= 8, bodies())
check("at most three auras during the parade", #dressed() <= 3, #dressed())
Sim.advance(7.5)
errors()
check("all ten stand there", bodies() == 10, bodies())
check("the choice is open", find("Choice").Visible)
check("the first hero wears his aura, nobody else", table.concat(dressed(), ",") == "dragon", table.concat(dressed(), ","))
check("a free hero can be played", find("Go").Text == "ИГРАТЬ", find("Go").Text)
check("the camera is on the stage", camera.CameraType == Enum.CameraType.Scriptable and camera.CFrame.Position.Y > 1000)

if framing then
	local size = camera.ViewportSize
	for i, kind in Heroes.order do
		look(kind)
		Sim.advance(1.2)
		local high, low, wide, rest, under = 1, 0, true, 1, false
		for n = 1, 40 do -- also while he puts on his stance and sways
			Sim.advance(0.1)
			if camera.CFrame.Position.Y < 1500.3 then under = true end
			local body, t = workspace:FindFirstChild("Entry_" .. kind), math.tan(math.rad(camera.FieldOfView) / 2)
			local function seen(p: any): (number, number)
				local q = camera.CFrame:PointToObjectSpace(p)
				return 0.5 + q.X / (-q.Z * t * 2 * size.X / size.Y), 0.5 - q.Y / (-q.Z * t * 2)
			end
			for _, part in { body:FindFirstChild("Head"), body:FindFirstChild("Hat"):FindFirstChild("Handle"), body:FindFirstChild("LeftFoot"), body:FindFirstChild("RightFoot") } do
				for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
					local h, v = seen((part.CFrame * CF.new(part.Size * V3.new(x, y, z) / 2)).Position)
					high, low = math.min(high, v), math.max(low, v)
					if n > 25 then rest = math.min(rest, v) end
					if h < 0 or h > 1 then wide = false end
				end end end
			end
		end
		local above, chip = size.Y - gui().AbsoluteSize.Y, find("Choice"):FindFirstChild(kind)
		local heading, buttons = (above + (if math.min(size.X, size.Y) <= 500 then 38 else 112)) / size.Y, 1 - (chip.Size.Y.Offset + 8) / size.Y
		check(`{kind} is in the picture`, high > 0.03 and wide and not under, string.format("%.2f to %.2f", high, low))
		check(`{kind} stands between heading and buttons`, rest > heading and low < buttons, string.format("%.2f > %.2f, %.2f < %.2f", rest, heading, low, buttons))
	end
	errors()
	print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
	return
end

for kind, words in { demon = "НУЖНО ЕЩЁ 830 000", water = "КУПИТЬ ЗА 60 000", wind = "ИГРАТЬ" } do
	look(kind)
	Sim.advance(1.5)
	check(`button of {kind}`, find("Go").Text == words, find("Go").Text)
	check(`only {kind} wears an aura`, table.concat(dressed(), ",") == kind, table.concat(dressed(), ","))
end
for _, kind in Heroes.order do look(kind) Sim.advance(1.2) end
errors()
check("the last one of a look at everybody", table.concat(dressed(), ",") == "demon")
key(Enum.KeyCode.Right)
Sim.advance(0.1)
check("the arrow goes round to the first one", find("Card"):FindFirstChildOfClass("TextLabel").Text == Heroes.list.dragon.name)
key(Enum.KeyCode.Three)
Sim.advance(0.1)
check("a digit shows a hero", find("Card"):FindFirstChildOfClass("TextLabel").Text == Heroes.list.atom.name)

-- somebody attacks him meanwhile
local before = human.Health
local enemy, enemyBody = Sim.join("Enemy", CF.new(0, 3.5, 0), nil, 2)
local foe = enemyBody()
Sim.advance(1.5)
foe:FindFirstChild("HumanoidRootPart").CFrame = root.CFrame * CF.new(0, 0, 3)
local combat = storage:FindFirstChild("Combat")
for _ = 1, 4 do
	combat.OnServerEvent:Fire(enemy)
	Sim.advance(0.7)
end
check("nobody can hurt him while he chooses", human.Health == before, human.Health)
foe:FindFirstChild("HumanoidRootPart").CFrame = CF.new(300, 3.5, 300)

-- the film of a boss in between
workspace:SetAttribute("Cutscene", true)
Sim.advance(0.5)
camera.CameraType = Enum.CameraType.Custom
Sim.advance(0.2)
check("a boss has the screen for himself", camera.CameraType == Enum.CameraType.Custom)
workspace:SetAttribute("Cutscene", nil)
Sim.advance(1.5)
check("afterwards the choice goes on", camera.CameraType == Enum.CameraType.Scriptable and camera.CFrame.Position.Y > 1000)

-- too dear, then one that can be paid
look("demon")
Sim.advance(0.5)
key(Enum.KeyCode.Return)
Sim.advance(1)
check("a hero that is too dear cannot be played", player:GetAttribute("Hero") == nil and player:GetAttribute("Coins") == 70000, player:GetAttribute("Coins"))
look("water")
Sim.advance(0.5)
root.CFrame = CF.new(80, 3.5, 0)
find("Go").Activated:Fire()
Sim.advance(0.5)
check("bought and picked with one press", player:GetAttribute("Hero") == "water" and player:GetAttribute("Coins") == 10000, `{player:GetAttribute("Hero")} {player:GetAttribute("Coins")}`)
Sim.advance(1.5)
errors()
local o = Data.origin(player:GetAttribute("Base"))
check("he wakes up on his base", (root.CFrame.Position - o.Position).Magnitude < 32, root.CFrame.Position)
check("the stage is gone", bodies() == 0 and workspace:FindFirstChild("EntryStage") == nil and gui() == nil)
check("the buttons are back", home:FindFirstChild("CombatGui").Enabled and home:FindFirstChild("TycoonGui").Enabled and player:GetAttribute("Menu") == nil and not home:FindFirstChild("HeroMenu").Enabled)
check("the camera belongs to him again", camera.CameraType == Enum.CameraType.Custom and camera.CameraSubject == human)
check("he can be hurt from now on", player:GetAttribute("Entering") == nil)
check("his real body is a hero", Sim.game:GetService("CollectionService"):HasTag(hero, Heroes.list.water.tag))
Sim.advance(3)
errors()
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
