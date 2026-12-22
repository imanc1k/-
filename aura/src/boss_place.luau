-- Prepares the models that Studio's 3D importer left in Workspace (Scene = boss.glb, BossCaveMesh = cave.glb) and moves them to ReplicatedStorage.
-- Usage: lune run boss_place.luau IN.rbxl OUT.rbxl [first]   `first`: seconds until the first visit, for test copies only
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local CFrame, Color3 = roblox.CFrame, roblox.Color3
local input, output, first = process.args[1], process.args[2], process.args[3]
local game = roblox.deserializePlace(fs.readFile(input))
local storage, world = game:GetService("ReplicatedStorage"), game:GetService("Workspace")
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models half round, the scripts want the front at -Z

local LOOK = { -- the importer drops plain colours
	Claws = { 28, 26, 36 }, TeethTop = { 219, 203, 173 }, TeethLow = { 219, 203, 173 },
	["Sphere.001"] = { 0, 0, 5 }, ["Sphere.003"] = { 0, 0, 5 },
	Sphere = { 70, 190, 255, true }, ["Sphere.002"] = { 70, 190, 255, true }, ["Sphere.004"] = { 150, 215, 255, true }, Crystals = { 60, 165, 245, true },
}
local function take(from: string, name: string)
	local model = world:FindFirstChild(from) or storage:FindFirstChild(name)
	assert(model, from .. " is missing")
	local old = storage:FindFirstChild(name)
	if old and old ~= model then old:Destroy() end
	model.Name, model.Parent = name, storage
	return model
end

local dragon = take("Scene", "ThunderDragon")
dragon.PrimaryPart.PivotOffset = TURN
local poses = dragon:FindFirstChild("InitialPoses")
if poses then poses:Destroy() end
for _, part in dragon:GetDescendants() do
	if not part:IsA("BasePart") then continue end
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	local look = LOOK[part.Name]
	if look then
		part.Color = Color3.fromRGB(look[1], look[2], look[3])
		part.Material = if look[4] then roblox.Enum.Material.Neon else roblox.Enum.Material.SmoothPlastic
	end
end
local cave = take("BossCaveMesh", "BossCaveMesh")
cave.WorldPivotData = TURN
for _, model in { dragon, cave } do -- wings and the vault are seen from both sides
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then part.DoubleSided = true end
	end
end

if first then
	local data = storage:FindFirstChild("BossData")
	local source, n = string.gsub(data.Source, "Data%.STAY = %d+", "Data.STAY = " .. first)
	assert(n == 1, "BossData has changed")
	data.Source = source
end
fs.writeFile(output, roblox.serializePlace(game))
print("done")
