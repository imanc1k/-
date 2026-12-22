-- Takes the shapes of the atom ultimate out of what Studio's 3D importer left in Workspace (cube_set.py) and moves them to ReplicatedStorage.
-- Prints the ids of the uploaded pictures for the placeholders of the injector.
-- Usage: lune run cube_place.luau IN.rbxl OUT.rbxl [test]
-- `test`: a copy for trying things out in Studio. Every ability is there at once, 900 coins, no boss. The first player starts in front of the dummies,
-- a second one to the right of them, after a respawn everybody stays at the own base. Never publish it.
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local storage, world = game:GetService("ReplicatedStorage"), game:GetService("Workspace")

local SHAPES = { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" }
local function ours(model): boolean
	for _, part in model:GetDescendants() do
		if part.ClassName == "MeshPart" and (string.sub(part.Name, 1, 4) == "Card" or table.find(SHAPES, part.Name)) then return true end
	end
	return false
end
for _, model in world:GetChildren() do
	if model.ClassName ~= "Model" or not ours(model) then continue end
	for _, part in model:GetDescendants() do
		if part.ClassName ~= "MeshPart" then continue end
		if not table.find(SHAPES, part.Name) then
			print(string.upper(string.sub(part.Name, 5)) .. "=" .. string.match(tostring(part.TextureID), "%d+"))
			continue
		end
		local old = storage:FindFirstChild(part.Name)
		if old then old:Destroy() end
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Parent = storage
	end
	model:Destroy()
end
for _, name in SHAPES do assert(storage:FindFirstChild(name), name .. " is missing") end

if process.args[3] == "test" then
	local data = storage:FindFirstChild("BossData")
	local source, n = string.gsub(data.Source, "Data%.STAY = %d+", "Data.STAY = 99999")
	assert(n == 1, "BossData has changed")
	data.Source = source
	local tycoon = game:GetService("ServerScriptService"):FindFirstChild("TycoonServer")
	source, n = string.gsub(tycoon.Source, "coins = 0, bank = 0", "coins = 900, bank = 0")
	assert(n == 1, "TycoonServer has changed")
	tycoon.Source = source
	local helper = roblox.Instance.new("Script")
	helper.Name = "TestHelper"
	helper.Source = [[
local Players = game:GetService("Players")
local SPOTS = { CFrame.new(0, 4, 8), CFrame.lookAt(Vector3.new(25, 4, -8), Vector3.new(0, 4, 8)) }
local function watch(player)
	local character = player.Character or player.CharacterAdded:Wait()
	task.delay(3, function() character:PivotTo(SPOTS[table.find(Players:GetPlayers(), player)] or SPOTS[1]) end)
	while player.Parent do
		for _, name in { "wave", "rain", "skill", "ult" } do player:SetAttribute("Has_" .. name, true) end
		player:SetAttribute("Ult", 1000)
		task.wait(1)
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do task.spawn(watch, player) end
]]
	helper.Parent = game:GetService("ServerScriptService")
end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("done")
