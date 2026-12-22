-- Takes the shapes of the atom ultimate out of what Studio's 3D importer left in Workspace (cube_set.py) and moves them to ReplicatedStorage.
-- Prints the ids of the uploaded pictures for the placeholders of the injector.
-- Usage: lune run cube_place.luau IN.rbxl OUT.rbxl [test]
-- `test`: a copy for trying things out in Studio. Every ability is there at once, the player stands in front of the dummies, no boss. Never publish it.
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local storage, world = game:GetService("ReplicatedStorage"), game:GetService("Workspace")

local SHAPES = { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" }
for _, model in world:GetChildren() do
	if model.ClassName ~= "Model" or not (model:FindFirstChild("CubeFrame", true) or model:FindFirstChild("VortexMain", true)) then continue end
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
	local helper = roblox.Instance.new("Script")
	helper.Name = "TestHelper"
	helper.Source = [[
local Players = game:GetService("Players")
local function watch(player)
	player.CharacterAdded:Connect(function(character)
		task.wait(3)
		character:PivotTo(CFrame.new(0, 4, 8))
	end)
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
