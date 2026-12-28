-- Pictures of the island for film.mjs: up to eight players with whole bases. Run from aura/:
--   lune run tests/island_film.luau OUT.json HERO,HERO... "x,y,z,tx,ty,tz[,fov]" ...     inside the base of the first one; with a w in front: on the map        (PLACE as in abilities.luau)
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local workspace = Sim.workspace
Sim.modules()
local Data = Sim.module("server", "TycoonData")
Sim.floor = 0.5
local shapes = Sim.new("Folder") -- film_meshes.py brings the look, here only the names are needed
shapes.Name, shapes.Parent = "Shapes", Sim.game:GetService("ReplicatedStorage")
for _, name in string.split(fs.readFile("roblox/MapShapes.shared.luau"), "\n\tMap") do
	local shape = Sim.new("MeshPart")
	shape.Name, shape.TextureID, shape.Parent = "Map" .. string.match(name, "^%w*"), "map", shapes
end
local KINDS = string.split(process.args[2], ",")
local items = {}
for _, item in Data.ITEMS do table.insert(items, item.id) end
for i = 1, 10 do Sim.saves["p" .. i] = { coins = 0, items = items, heroes = { KINDS[i] }, time = 0 } end
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "IslandServer.server.luau")
local function join(i: number): any
	local player, spawnBody = Sim.join("Hero" .. i, CF.new(0, 3.5, 0), nil, i)
	spawnBody()
	Sim.advance(0.6)
	player:SetAttribute("Hero", KINDS[i])
	Sim.advance(0.6)
	return player
end
local player = join(1)
for i = 2, #KINDS do join(i) end
local origin = Data.origin(player:GetAttribute("Base"))
local parts = {}
for _, m in workspace:FindFirstChild("Island"):GetChildren() do table.insert(parts, `{m.Name} {#m:GetDescendants()}`) end
print(table.concat(parts, ", "))
local floor = workspace:FindFirstChild("Baseplate") -- film.html paints a dark floor instead of it
local meadow = Sim.new("Part")
meadow.Name, meadow.Size, meadow.CFrame, meadow.Color, meadow.Material = "Meadow", floor.Size, floor.CFrame, floor.Color, floor.Material
meadow.Anchored, meadow.Parent, floor.Transparency = true, workspace, 1
Sim.advance(9) -- the sparks need a while
local shot = require("./film_shot")
local frames = {}
for i = 3, #process.args do
	local text, onMap = string.gsub(process.args[i], "^w", "")
	local n = {}
	for _, x in string.split(text, ",") do table.insert(n, tonumber(x)) end
	local o = if onMap > 0 then CF.identity else origin
	Sim.look = function() return CF.lookAt(o * V3.new(n[1], n[2], n[3]), o * V3.new(n[4], n[5], n[6])) end
	workspace.CurrentCamera.FieldOfView = n[7] or 70
	Sim.advance(0.1)
	local f = shot(Sim)
	f.sky = { 0.36, 0.62, 0.9 }
	f.a[1], f.a[2], f.a[3], f.a[4] = 1.9, 1.9, 1.8, 1.35 -- by day
	table.insert(frames, f)
end
fs.writeFile(process.args[1], serde.encode("json", { fps = 1, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
