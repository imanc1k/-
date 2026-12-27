-- Pictures of the pets beside their heroes for film.mjs, one per pet and one of the two eggs. Run from aura/:   lune run tests/pet_film.luau OUT.json
-- The sizes of the shapes come from models/pets.glb: it works before Studio has imported them.
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local storage = Sim.game:GetService("ReplicatedStorage")
Sim.import(R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl")):GetService("ReplicatedStorage"):FindFirstChild("Shapes"), storage)
for _, name in { "IceLance", "DragonHead", "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do
	local m = Sim.new("MeshPart")
	m.Name, m.Parent = name, storage
end
local raw = buffer.fromstring(fs.readFile("models/pets.glb"))
local head = serde.decode("json", buffer.readstring(raw, 20, buffer.readu32(raw, 12)))
for _, node in head.nodes do
	local a = head.accessors[head.meshes[node.mesh + 1].primitives[1].attributes.POSITION + 1]
	local m = Sim.new("MeshPart")
	m.Name, m.Size = node.name, V3.new(a.max[1] - a.min[1], a.max[2] - a.min[2], a.max[3] - a.min[3])
	m.TextureID = "rbxassetid://1" -- painted
	m.Parent = storage:FindFirstChild("Shapes")
end
Sim.modules()
Sim.floor = 0.5
local Pets = Sim.module("client", "PetData")
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local player, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0))
local body = spawnBody()
Sim.advance(1)
player:SetAttribute("Hero", process.env.HERO or "dragon")
Sim.start("client", "PetClient.client.luau")
local shot = require("./film_shot")
local frames = {}
local SIDE = if process.env.BACK then V3.new(-1, 1.9, 1.3) else V3.new(-1, 1, -1)
local root = body:FindFirstChild("HumanoidRootPart")
Sim.look = function() return CF.lookAt(root.Position + V3.new(3.6, 1.2, 8.5) * SIDE, root.Position + V3.new(1.9, -1, 0) * SIDE) end
Sim.advance(1)
player:SetAttribute("Entering", nil)
for _, kind in Pets.ORDER do
	player:SetAttribute("Pet", kind)
	Sim.advance(0.9)
	table.insert(frames, shot(Sim))
end
player:SetAttribute("Pet", nil)
Sim.advance(0.2)
for i, name in { "EggCoin", "EggShard" } do
	local egg = Pets.build(storage:FindFirstChild("Shapes"), name)
	for piece, cf in Pets.pose(egg, root.CFrame * CF.new(-2 - i * 2.2, -3, 0), 0, 0) do egg.parts[piece].CFrame = cf end
	egg.model.Parent = Sim.workspace
end
Sim.advance(0.1)
table.insert(frames, shot(Sim))
fs.writeFile(process.args[1], serde.encode("json", { fps = 1, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
