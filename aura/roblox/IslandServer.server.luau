-- Puts the island together and gives every base the land of its owner's element (IslandShapes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Island = require(ReplicatedStorage:WaitForChild("IslandShapes")) :: any

local world = Instance.new("Folder")
world.Name = "Island" -- HillClient and CanyonFX know this name
world.Parent = workspace
local common = Instance.new("Model")
common.Name = "Common"
Island.world(common, workspace:FindFirstChild("Baseplate"))
common.Parent = world

local tycoon = workspace:WaitForChild("Tycoon")
for i = 1, Data.BASES do
	task.spawn(function()
		local base = tycoon:WaitForChild("Base" .. i)
		local shown: string?, land: Model? = nil, nil
		local function dress()
			local kind: string? = if base:GetAttribute("Owner") then base:GetAttribute("Kind") else nil
			local key = kind or "none"
			if key == shown then return end
			shown = key
			if land then land:Destroy() end
			local new = Instance.new("Model")
			new.Name = "Land" .. i
			Island.land(kind, new, Data.origin(i))
			new.Parent = world
			land = new
		end
		base:GetAttributeChangedSignal("Kind"):Connect(dress)
		base:GetAttributeChangedSignal("Owner"):Connect(dress)
		dress()
	end)
end
