-- Pictures of the rebirth for film.mjs: the altar, the golden light, the gifts, the stars of somebody else. Run from aura/:
--   lune run tests/rebirth_film.luau OUT.json altar | dawn | shield | blink | heal | stars        (PLACE as in abilities.luau, HERO)
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local storage = Sim.game:GetService("ReplicatedStorage")
local out, what = process.args[1], process.args[2]
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
Sim.modules()
local Data = Sim.module("server", "TycoonData")
Sim.floor = 0.5
local all = {}
for _, item in Data.ITEMS do table.insert(all, item.id) end
local GIFT = { shield = 1, blink = 2, heal = 3 }
Sim.saves.p1 = { coins = 5000, items = if GIFT[what] or what == "stars" then { "gen1" } else all, time = 0, rebirths = if GIFT[what] then 3 else nil, settings = { step = 99 } }
Sim.saves.p2 = { coins = 0, items = { "gen1" }, time = 0, rebirths = 4, settings = { step = 99 } }
Sim.start("server", "CombatServer.server.luau", function(s) return (string.gsub(s, "for _, info in DUMMIES do", "for _, info in {} do", 1)) end)
Sim.start("server", "TycoonServer.server.luau")
local function join(id: number, name: string, hero: string): (any, any)
	local player, body = Sim.join(name, CF.new(0, 3.5, 200), nil, id)
	local model = body()
	Sim.advance(1)
	player:SetAttribute("Hero", hero)
	return player, model
end
local player, me = join(1, "Hero", process.env.HERO or "ice")
for _, file in { "CombatClient", "TycoonClient", "RebirthClient" } do Sim.start("client", file .. ".client.luau") end
Sim.advance(1.5)
player:SetAttribute("Entering", nil)
local remote, fight = storage:FindFirstChild("Tycoon"), storage:FindFirstChild("Combat")
local shot = require("./film_shot")
local frames = {}
local root = me:FindFirstChild("HumanoidRootPart")
local o = Data.origin(player:GetAttribute("Base"))
local function look(from: any, to: any, wait: number)
	Sim.look = function() return CF.lookAt(from, to) end
	Sim.advance(wait)
	table.insert(frames, shot(Sim))
end
if what == "altar" or what == "dawn" then
	local high = Data.high(4)
	Sim.floor = 0.5 + high
	root.CFrame = o * CF.new(-9, high + 3, 30)
	look(o * V3.new(-17, high + 11, 53), o * V3.new(0, high + 3, 36.4), 1)
	if what == "dawn" then
		root.CFrame = o * CF.new(0, high + 3, 36.4)
		Sim.advance(0.4)
		remote:FireServer("rebirth")
		Sim.floor = 0.5
		for _, wait in { 0.35, 0.3, 0.4, 0.6 } do look(o * V3.new(5, 9, -52), o * V3.new(0, 9, 0), wait) end
	end
elseif what == "stars" then
	local guest, other = join(2, "Guest", "dragon")
	Sim.advance(1)
	guest:SetAttribute("Entering", nil)
	print(guest:GetAttribute("Rebirths"), guest:GetAttribute("Entering"))
	root.CFrame = CF.new(2, 3.5, 60)
	other:FindFirstChild("HumanoidRootPart").CFrame = CF.new(-4, 3.5, 54) * CF.Angles(0, math.pi, 0)
	look(V3.new(4, 9, 72), V3.new(-1, 4, 55), 2.5)
else
	remote:FireServer("settings", { gift = GIFT[what] })
	root.CFrame = CF.new(-8, 3.5, 60) * CF.Angles(0, -math.pi / 2, 0)
	look(V3.new(-1, 9, 77), V3.new(3, 3.5, 60), 1.5)
	if what == "heal" then me:FindFirstChildOfClass("Humanoid").Health = 30 end
	fight:FireServer("gift", V3.new(1, 0, 0))
	for _, wait in { 0.08, 0.15, 0.35, 0.8 } do look(V3.new(-1, 9, 77), V3.new(3, 3.5, 60), wait) end
end
fs.writeFile(out, serde.encode("json", { fps = 1, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
