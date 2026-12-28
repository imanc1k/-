-- Takes the shapes out of what Studio's 3D importer left in Workspace and moves them to ReplicatedStorage: those of the atom ultimate (cube_set.py) one by one,
-- those of the ten heroes and of the lord of the eclipse (merge_glb.py, titan_meshes.py) into the folder Shapes. Cards only carry pictures: they go.
-- Prints the ids of the uploaded pictures for the placeholders of the injector.
-- Usage: lune run cube_place.luau IN.rbxl OUT.rbxl [test | play | show [HERO,HERO [side]] | titan | base]
-- All of these are copies for trying things out in Studio, never publish one: every hero and ability is there at once, plenty of coins. The first player starts in front of
-- the dummies, a second one to the right of them, after a respawn everybody stays at the own base.
-- `test`: no boss comes. `play`: the eclipse comes after a minute and a half, the dragon of the cave later.
-- `show`: no boss, and the hero does all his powers by himself, one hero after the other, for a recording. The Output gets a line for each: unix time, hero, power.
-- `base`: a look through the hero menu and the buttons of every hero, then the whole base is built piece by piece and a camera flies round it.
-- `titan`: the eclipse comes at once, the lord of the eclipse shows every blow, gets furious and is beaten; a camera watches.
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local storage, world = game:GetService("ReplicatedStorage"), game:GetService("Workspace")

local SHAPES = { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" }
local folder = storage:FindFirstChild("Shapes") or roblox.Instance.new("Folder")
folder.Name = "Shapes"
folder.Parent = storage
local function picture(part): string -- the id of its picture; newer Studios keep it as Content, pictures with see-through places may come as a SurfaceAppearance
	local skin = part:FindFirstChildWhichIsA("SurfaceAppearance")
	for _, at in { { part, "TextureContent" }, { part, "TextureID" }, { skin, "ColorMapContent" }, { skin, "ColorMap" } } do
		local ok, found = pcall(function() return string.match(tostring(at[1][at[2]]), "%d%d%d+") end)
		if ok and found then return found end
	end
	error(part.Name .. " has no picture")
end
local OURS = { "GolemTorso", "SuitFirePlate", "CrateBody", "PetDragonBody", "FiendCoil", "VoidPlate", "PrismPlate", "MapCrystal", "LairGate", "DemonGate", "FireGate", "AtomGate", "PoisonGate", "LightGate" } -- one mesh out of every file
local function ours(model): boolean
	for _, part in model:GetDescendants() do
		if part.ClassName == "MeshPart" and (string.sub(part.Name, 1, 4) == "Card" or table.find(SHAPES, part.Name) or table.find(OURS, part.Name) or model.Name == "Scene") then return true end
	end
	return false
end
for _, model in world:GetChildren() do
	if model.ClassName ~= "Model" or not ours(model) then continue end
	local bones = {}
	for _, d in model:GetDescendants() do if d.ClassName == "Bone" then table.insert(bones, d) end end
	for _, part in model:GetDescendants() do
		if part.ClassName ~= "MeshPart" then continue end
		if string.sub(part.Name, 1, 4) == "Card" then
			print(string.upper(string.sub(part.Name, 5)) .. "=" .. picture(part))
			continue
		end
		local home = if table.find(SHAPES, part.Name) then storage else folder
		local old = home:FindFirstChild(part.Name)
		if old then old:Destroy() end
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		for _, bone in bones do -- Studio hangs the bones of all skinned shapes on one part of the model: each goes to its own shape
			if string.match(bone.Name, "^(.*)Joint%d+$") ~= part.Name then continue end
			assert(bone.Parent.ClassName == "Part", bone.Name .. " hangs on another bone")
			bone.CFrame = part.CFrame:Inverse() * bone.Parent.CFrame * bone.CFrame
			bone.Parent = part
		end
		for _, joint in part:GetChildren() do if joint.ClassName == "Motor6D" then joint:Destroy() end end
		part.CFrame = roblox.CFrame.new()
		part.Parent = home
	end
	model:Destroy()
end
for name, count in { FiendCoil = 14, FiendCoilCore = 14, FiendLash = 14, FiendLashCore = 14, FiendGreat = 26, FiendGreatCore = 26 } do
	local part = folder:FindFirstChild(name)
	assert(not part or #part:GetChildren() >= count, name .. " has no bones")
end
for _, name in SHAPES do assert(storage:FindFirstChild(name), name .. " is missing") end
local scripts = game:GetService("ServerScriptService")
for _, name in { "HeroWind", "HeroWater", "HeroPoison", "HeroLight", "HeroEarth", "HeroDemon", "HeroBolt" } do -- heroes that have been written anew under another name
	local old = storage:FindFirstChild(name)
	if old then old:Destroy() end
end
local before = scripts:FindFirstChild("TestHelper")
if before then before:Destroy() end

game:GetService("StarterPlayer").EnableMouseLockOption = false -- our own shift lock works for everybody (ShiftLock)
local slab = world:FindFirstChild("SpawnLocation") -- the bright square in the middle of the arena: it stays where it is, nobody has to see it
if slab then
	slab.Transparency = 1
	for _, d in slab:GetChildren() do if d.ClassName == "Decal" then d.Transparency = 1 end end
end

local function patch(item: any, from: string, to: string, times: number?)
	local source, n = string.gsub(item.Source, from, to)
	assert(n == (times or 1), `{item.Name} has changed: {from}`)
	item.Source = source
end
local mode = process.args[3]
if mode then
	world:SetAttribute("FreeHeroes", true) -- here the hero may be changed at any time
	local FIRST = { test = { 99999, 99999 }, show = { 99999, 99999 }, base = { 99999, 99999 }, play = { 90, 240 }, titan = { 16, 99999 } } -- the eclipse, the dragon
	patch(storage:FindFirstChild("TitanData"), "Data%.STAY = %d+", "Data.STAY = " .. FIRST[mode][1])
	patch(storage:FindFirstChild("BossData"), "Data%.STAY = %d+", "Data.STAY = " .. FIRST[mode][2])
	patch(scripts:FindFirstChild("TycoonServer"), "coins = 0, shards = 0, bank = 0", "coins = 90000000, shards = 5000, bank = 0")
	local helper = roblox.Instance.new("Script")
	helper.Name = "TestHelper"
	helper.Source = [[
local Players = game:GetService("Players")
local Heroes = require(game:GetService("ReplicatedStorage"):WaitForChild("HeroData"))
local SPOTS = { CFrame.new(0, 4, 8), CFrame.lookAt(Vector3.new(25, 4, -8), Vector3.new(0, 4, 8)) }
local function watch(player)
	local character = player.Character or player.CharacterAdded:Wait()
	task.delay(3, function() character:PivotTo(SPOTS[table.find(Players:GetPlayers(), player)] or SPOTS[1]) end)
	player:SetAttribute("Costume", true) -- the costumes are seen without the base
	while player.Parent do
		for _, slot in Heroes.SLOTS do player:SetAttribute("Has_" .. slot, true) end
		for kind in Heroes.list do player:SetAttribute("Own_" .. kind, true) end
		player:SetAttribute("Ult", 1000)
		task.wait(1)
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do task.spawn(watch, player) end
]]
	helper.Parent = scripts
end
local function clientScript(name: string): any
	for _, d in game:GetDescendants() do if d.ClassName == "LocalScript" and d.Name == name then return d end end
	error("no " .. name)
end
if mode and mode ~= "play" then clientScript("EntryClient"):Destroy() end -- these begin by themselves
if mode == "titan" then
	local server = scripts:FindFirstChild("TitanServer")
	patch(server, "local rng = Random%.new%(%)", 'local rng = Random.new()\nlocal SHOW = { "smash", "stomp", "laser", "meteors", "hole", "thorns", "laser", "meteors" }')
	patch(server, "local name = choice%[", "local name = table.remove(SHOW, 1) or choice[")
	patch(server, "previous = name\n", [[previous = name
		if #SHOW == 2 then task.delay(3, function() f.humanoid.Health = f.humanoid.MaxHealth * 0.4 end) elseif #SHOW == 0 then task.delay(5, function() f.humanoid.Health = 0 end) end
]])
	clientScript("TitanClient").Source ..= [==[

task.spawn(function() -- the show of the test copy
	local player, camera = Players.LocalPlayer, workspace.CurrentCamera
	local label = Instance.new("TextLabel")
	label.Size, label.Position, label.BackgroundTransparency = UDim2.fromOffset(200, 16), UDim2.new(1, -204, 0, 2), 1 -- small: it is on the videos that people watch
	label.TextXAlignment, label.TextTransparency, label.TextColor3, label.TextSize, label.Font = Enum.TextXAlignment.Right, 0.35, Color3.new(1, 1, 1), 11, Enum.Font.Code
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Parent = false, true, 500, player:WaitForChild("PlayerGui")
	label.Parent = gui
	local name, from, frames, worst, on = "wait", os.clock(), 0, 0, true
	local function stand()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(CFrame.lookAt(Vector3.new(0, 4, 27), Vector3.new(0, 4, 0)))
		if not Ui.running() then -- the usual camera of the player, a little from the side; the game itself moves it back and up (TitanView)
			camera.CameraType = Enum.CameraType.Custom
			camera.CFrame = CFrame.new(0, 5.5, 27) * CFrame.Angles(0, math.rad(14), 0) * CFrame.Angles(math.rad(-12), 0, 0) * CFrame.new(0, 0, 12.5) * (added or CFrame.identity)
		end
	end
	remote.OnClientEvent:Connect(function(what, a, b)
		if what == "mark" then return end
		print(string.format("SHOW fps titan %s mean %.0f worst frame %.0f ms", name, frames / (os.clock() - from), worst * 1000))
		name = if what == "attack" then a elseif what == "leave" then (if a then "fall" else "sink") else what
		from, frames, worst = os.clock(), 0, 0
		print(`SHOW {DateTime.now().UnixTimestampMillis} titan {name}`)
		if what ~= "soon" then stand() end
		if what == "leave" then
			task.wait(9)
			on = false
			label.Text = "SHOW DONE"
			print(`SHOW {DateTime.now().UnixTimestampMillis} done done`)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		frames += 1
		worst = math.max(worst, dt)
		if on then label.Text = string.format("titan %s %.1f  fps %d", name, os.clock() - from, frames / (os.clock() - from)) end
	end)
	task.spawn(function() -- whoever is thrown far away comes back at once: he leaves when the arena stays empty
		while on do
			task.wait(1)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and not Ui.running() and (root.Position - Vector3.new(0, 4, 27)).Magnitude > 16 then stand() end
		end
	end)
end)
]==]
	scripts:FindFirstChild("TestHelper").Source ..= [[
task.spawn(function() -- nothing can kill the hero
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then humanoid.MaxHealth, humanoid.Health = 1e6, 1e6 end
		end
	end
end)
]]
end
if mode == "show" then
	patch(scripts:FindFirstChild("CombatServer"), "fights = true", "fights = false", 3) -- nobody disturbs the show
	clientScript("CombatClient").Source ..= string.gsub([==[

task.spawn(function() -- the show of the test copy
	local HEROES, SIDE = "@HEROES@", @SIDE@
	local TIMES = { wave = 4, rain = 5.6, skill = 6.4, four = 5, five = 6.4, ult = 13 }
	local SPOT = CFrame.new(0, 4, 8)
	local label = Instance.new("TextLabel")
	label.Size, label.Position, label.BackgroundTransparency = UDim2.fromOffset(200, 16), UDim2.new(1, -204, 0, 2), 1 -- small: it is on the videos that people watch
	label.TextXAlignment, label.TextTransparency, label.TextColor3, label.TextSize, label.Font = Enum.TextXAlignment.Right, 0.35, Color3.new(1, 1, 1), 11, Enum.Font.Code
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Parent = false, true, 500, player:WaitForChild("PlayerGui")
	label.Parent = gui
	local camera = workspace.CurrentCamera
	while not player:GetAttribute("Base") or not player:GetAttribute("Own_demon") do task.wait(0.5) end
	for left = 14, 1, -1 do
		label.Text = "SHOW IN " .. left
		task.wait(1)
	end
	hud.open(false)
	local function dummy(): Vector3
		local best, near = Vector3.new(0, 3, -8), 1e9
		for _, model in workspace:GetDescendants() do
			local humanoid = model:IsA("Humanoid") and model.Parent ~= player.Character and model.Health > 0 and model.Parent
			local part = humanoid and humanoid:FindFirstChild("HumanoidRootPart")
			local far = if part then (part.Position - SPOT.Position).Magnitude else 1e9
			if far < near then best, near = part.Position, far end
		end
		return best
	end
	local function stand()
		local character = player.Character or player.CharacterAdded:Wait()
		local humanoid = character:WaitForChild("Humanoid")
		if humanoid.Health <= 0 then
			character = player.CharacterAdded:Wait()
			humanoid = character:WaitForChild("Humanoid")
			task.wait(1.5)
		end
		humanoid.Health = humanoid.MaxHealth
		local goal = dummy()
		local place = CFrame.lookAt(SPOT.Position, Vector3.new(goal.X, SPOT.Y, goal.Z))
		character:FindFirstChild("HumanoidRootPart").AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(place)
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.lookAt(place * Vector3.new(3.4, 6.4, 13), place * Vector3.new(0, 1, -7))
		return goal, place
	end
	for _, kind in string.split(if HEROES == "" then table.concat(Heroes.order, ",") else HEROES, ",") do
		stand()
		if modeOf(player.Character) ~= kind then remote:FireServer(kind) end
		print(`SHOW {DateTime.now().UnixTimestampMillis} {kind} enter`)
		label.Text = kind .. " enter"
		task.wait(3.4)
		for _, slot in Heroes.SLOTS do
			local goal, place = stand()
			task.wait(0.35)
			if SIDE and slot ~= "ult" then
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(place * Vector3.new(27, 11, 4), place * Vector3.new(0, 1, -9))
			end
			local from, frames, worst, was = os.clock(), 0, 0, os.clock()
			print(`SHOW {DateTime.now().UnixTimestampMillis} {kind} {slot}`)
			Aim.quick = function() return goal end -- not to the cursor: somebody may be moving it
			cast(slot, goal)
			local link = RunService.RenderStepped:Connect(function()
				local now = os.clock()
				frames += 1
				worst, was = math.max(worst, now - was), now
				label.Text = string.format("%s %s %.1f  fps %d", kind, slot, now - from, frames / (now - from))
			end)
			task.wait(TIMES[slot])
			link:Disconnect()
			print(string.format("SHOW fps %s %s mean %.0f worst frame %.0f ms", kind, slot, frames / (os.clock() - from), worst * 1000))
		end
	end
	label.Text = "SHOW DONE"
	print(`SHOW {DateTime.now().UnixTimestampMillis} done done`)
end)
]==], "@(%u+)@", { HEROES = process.args[4] or "", SIDE = tostring(process.args[5] == "side") })
end
if mode == "base" then
	patch(scripts:FindFirstChild("CombatServer"), "fights = true", "fights = false", 3)
	clientScript("CombatClient").Source ..= [==[

task.spawn(function() -- the show of the test copy
	local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
	local label = Instance.new("TextLabel")
	label.Size, label.Position, label.BackgroundTransparency = UDim2.fromOffset(300, 20), UDim2.new(0.5, -150, 0, 2), 0.4
	label.BackgroundColor3, label.TextColor3, label.TextSize, label.Font = Color3.new(), Color3.new(1, 1, 1), 14, Enum.Font.Code
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Parent = false, true, 500, player:WaitForChild("PlayerGui")
	label.Parent = gui
	local function say(words: string)
		label.Text = words
		print(`SHOW {DateTime.now().UnixTimestampMillis} {words}`)
	end
	while not player:GetAttribute("Base") or not player:GetAttribute("Own_demon") do task.wait(0.5) end
	say("start wait")
	task.wait(8)
	hud.open(true)
	for _, kind in Heroes.order do
		hud.look(kind)
		say("menu " .. kind)
		task.wait(2.4)
	end
	hud.open(false)
	for _, kind in Heroes.order do
		if modeOf(player.Character) ~= kind then remote:FireServer(kind) end
		say("buttons " .. kind)
		task.wait(2.8)
	end
	local origin = Data.origin(player:GetAttribute("Base"))
	local camera = workspace.CurrentCamera
	local from = os.clock()
	local flying = false
	RunService:BindToRenderStep("ShowCamera", Enum.RenderPriority.Camera.Value, function()
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 60
		local t = if flying then (os.clock() - from) / 14 * 2 * math.pi else 0
		camera.CFrame = CFrame.lookAt(origin * Vector3.new(math.sin(t) * 66, if flying then 34 else 44, -math.cos(t) * 66), origin * Vector3.new(0, 2, 0))
	end)
	for _, item in Data.ITEMS do
		local character = player.Character
		if character then character:PivotTo(origin * CFrame.new(item.pad[1], 3.5, item.pad[2])) end
		say("build " .. item.id)
		task.wait(2.2)
	end
	from, flying = os.clock(), true
	say("flight round")
	task.wait(14)
	say("done done")
	label.Text = "SHOW DONE"
end)
]==]
end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("done")
