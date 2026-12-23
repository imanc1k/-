-- Takes the shapes out of what Studio's 3D importer left in Workspace and moves them to ReplicatedStorage: those of the atom ultimate (cube_set.py) one by one,
-- those of the ten heroes and of the lord of the eclipse (hero_meshes.py, titan_meshes.py) into the folder Shapes. Cards only carry pictures: they go.
-- Prints the ids of the uploaded pictures for the placeholders of the injector.
-- Usage: lune run cube_place.luau IN.rbxl OUT.rbxl [test | show [HERO,HERO [side]]]
-- `test`: a copy for trying things out in Studio. Every hero and ability is there at once, plenty of coins, no boss. The first player starts in front of the dummies,
-- a second one to the right of them, after a respawn everybody stays at the own base. Never publish it.
-- `show`: the same, and the hero does all his powers by himself, one hero after the other, for a recording. The Output gets a line for each: unix time, hero, power.
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local storage, world = game:GetService("ReplicatedStorage"), game:GetService("Workspace")

local SHAPES = { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" }
local folder = storage:FindFirstChild("Shapes") or roblox.Instance.new("Folder")
folder.Name = "Shapes"
folder.Parent = storage
local function ours(model): boolean
	for _, part in model:GetDescendants() do
		if part.ClassName == "MeshPart" and (string.sub(part.Name, 1, 4) == "Card" or table.find(SHAPES, part.Name) or model.Name == "Scene") then return true end
	end
	return false
end
for _, model in world:GetChildren() do
	if model.ClassName ~= "Model" or not ours(model) then continue end
	for _, part in model:GetDescendants() do
		if part.ClassName ~= "MeshPart" then continue end
		if string.sub(part.Name, 1, 4) == "Card" then
			print(string.upper(string.sub(part.Name, 5)) .. "=" .. string.match(tostring(part.TextureID), "%d+"))
			continue
		end
		local home = if table.find(SHAPES, part.Name) then storage else folder
		local old = home:FindFirstChild(part.Name)
		if old then old:Destroy() end
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.CFrame = roblox.CFrame.new()
		part.Parent = home
	end
	model:Destroy()
end
for _, name in SHAPES do assert(storage:FindFirstChild(name), name .. " is missing") end
local scripts = game:GetService("ServerScriptService")
local before = scripts:FindFirstChild("TestHelper")
if before then before:Destroy() end

local mode = process.args[3]
if mode == "test" or mode == "show" then
	local data = storage:FindFirstChild("BossData")
	local source, n = string.gsub(data.Source, "Data%.STAY = %d+", "Data.STAY = 99999")
	assert(n == 1, "BossData has changed")
	data.Source = source
	local tycoon = scripts:FindFirstChild("TycoonServer")
	source, n = string.gsub(tycoon.Source, "coins = 0, bank = 0", "coins = 90000000, bank = 0")
	assert(n == 1, "TycoonServer has changed")
	tycoon.Source = source
	local helper = roblox.Instance.new("Script")
	helper.Name = "TestHelper"
	helper.Source = [[
local Players = game:GetService("Players")
local Heroes = require(game:GetService("ReplicatedStorage"):WaitForChild("HeroData"))
local SPOTS = { CFrame.new(0, 4, 8), CFrame.lookAt(Vector3.new(25, 4, -8), Vector3.new(0, 4, 8)) }
local function watch(player)
	local character = player.Character or player.CharacterAdded:Wait()
	task.delay(3, function() character:PivotTo(SPOTS[table.find(Players:GetPlayers(), player)] or SPOTS[1]) end)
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
if mode == "show" then
	local client
	for _, d in game:GetDescendants() do
		if d.ClassName == "LocalScript" and d.Name == "CombatClient" then client = d end
	end
	client.Source ..= string.gsub([==[

task.spawn(function() -- the show of the test copy
	local HEROES, SIDE = "@HEROES@", @SIDE@
	local TIMES = { wave = 4, rain = 5.6, skill = 6.4, four = 5, five = 6.4, ult = 13 }
	local SPOT = CFrame.new(0, 4, 8)
	local label = Instance.new("TextLabel")
	label.Size, label.Position, label.BackgroundTransparency = UDim2.fromOffset(420, 26), UDim2.new(0.5, -210, 0, 4), 0.4
	label.BackgroundColor3, label.TextColor3, label.TextSize, label.Font = Color3.new(), Color3.new(1, 1, 1), 18, Enum.Font.Code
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
		character:PivotTo(CFrame.lookAt(SPOT.Position, Vector3.new(goal.X, SPOT.Y, goal.Z)))
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.lookAt(SPOT.Position + Vector3.new(4, 7, 13), SPOT.Position + Vector3.new(0, 1, -6))
		return goal
	end
	for _, kind in string.split(if HEROES == "" then table.concat(Heroes.order, ",") else HEROES, ",") do
		stand()
		if modeOf(player.Character) ~= kind then remote:FireServer(kind) end
		print(`SHOW {DateTime.now().UnixTimestampMillis} {kind} enter`)
		label.Text = kind .. " enter"
		task.wait(3.4)
		for _, slot in Heroes.SLOTS do
			local goal = stand()
			task.wait(0.35)
			if SIDE and slot ~= "ult" then
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = CFrame.lookAt(SPOT.Position + Vector3.new(27, 11, 4), SPOT.Position + Vector3.new(0, 1, -9))
			end
			local from, frames, worst, was = os.clock(), 0, 0, os.clock()
			print(`SHOW {DateTime.now().UnixTimestampMillis} {kind} {slot}`)
			cast(slot, if slot == "ult" then goal else nil)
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
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("done")
