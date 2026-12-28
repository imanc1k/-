-- Puts the island together and gives every base the land of its owner's element (IslandShapes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Island = require(ReplicatedStorage:WaitForChild("IslandShapes")) :: any

-- By day the island is at its brightest. The ultimates with a world of their own and the eclipse bring their evening along (ClockTime in SkyFX, TitanSky and the others).
local Lighting = game:GetService("Lighting") :: any
Lighting.ClockTime, Lighting.Brightness = 14.2, 2.4
Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(112, 116, 132), Color3.fromRGB(148, 154, 170)

local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any

local world = Instance.new("Folder")
world.Name = "Island" -- HillClient and CanyonFX know this name
world.Parent = workspace
local common = Instance.new("Model")
common.Name = "Common"
Island.world(common, workspace:FindFirstChild("Baseplate"))
local Boss = require(ReplicatedStorage:WaitForChild("BossData")) :: any
Island.lair(common, Boss.CAVE, Boss.RADIUS)
common.Parent = world

local tycoon = workspace:WaitForChild("Tycoon")
local crystal, colors = Instance.new("Model"), {}
crystal.Name = "SkyCrystal" -- HillClient hides it with the hill, TycoonClient turns it
for i = 1, Heroes.ELEMENTS do table.insert(colors, Heroes.list[Heroes.order[i]].main) end
Island.crystal(crystal, colors)
crystal.Parent = tycoon
for i = 1, Data.BASES do
	task.spawn(function()
		local base = tycoon:WaitForChild("Base" .. i)
		local shown: string?, land: Model? = nil, nil
		local function dress()
			local kind: string = base:GetAttribute("Owner") and base:GetAttribute("Kind") or Heroes.order[(i - 1) % Heroes.ELEMENTS + 1] -- a free base lies in the land of an element as well, never on bare grass
			if kind == shown then return end
			shown = kind
			if land then land:Destroy() end
			local new = Instance.new("Model")
			new.Name = "Land" .. i
			Island.land(kind, new, Data.origin(i), i)
			Island.piers(new, Data.origin(i), Heroes.list[kind].main)
			new.Parent = world
			land = new
		end
		base:GetAttributeChangedSignal("Kind"):Connect(dress)
		base:GetAttributeChangedSignal("Owner"):Connect(dress)
		dress()
	end)
end
