-- Takes the shapes out of what Studio's 3D importer left in Workspace and moves them to ReplicatedStorage: those of the atom ultimate (cube_set.py) one by one,
-- those of the ten heroes and of the lord of the eclipse (hero_meshes.py, titan_meshes.py) into the folder Shapes. Cards only carry pictures: they go.
-- Prints the ids of the uploaded pictures for the placeholders of the injector.
-- Usage: lune run cube_place.luau IN.rbxl OUT.rbxl [test]
-- `test`: a copy for trying things out in Studio. Every hero and ability is there at once, plenty of coins, no boss. The first player starts in front of the dummies,
-- a second one to the right of them, after a respawn everybody stays at the own base. Never publish it.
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

if process.args[3] == "test" then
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
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("done")
