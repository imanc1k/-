-- Pictures of a base for film.mjs: buys the first N things and looks at it from given places. Run from aura/:
--   lune run tests/base_film.luau OUT.json HERO N "x,y,z,tx,ty,tz[,fov]" ...     places and targets inside the base (TycoonData)       (PLACE as in abilities.luau)
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
local out, hero, count = process.args[1], process.args[2], tonumber(process.args[3])
Sim.shapes()
Sim.modules()
local Data, Heroes = Sim.module("server", "TycoonData"), Sim.module("server", "HeroData")
Sim.floor = 0.5
local items, heroes = {}, {}
local list = table.clone(Data.ITEMS)
table.sort(list, function(a, b) return a.price < b.price end)
for i, item in list do if i <= count then table.insert(items, item.id) end end
for i, kind in Heroes.order do if i <= 7 then table.insert(heroes, kind) end end
Sim.saves.p1 = { coins = tonumber(process.env.COINS or "0"), items = items, heroes = heroes, time = 0 }
Sim.start("server", "TycoonServer.server.luau")
local player, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0))
local body = spawnBody()
Sim.advance(1)
player:SetAttribute("Hero", hero)
Sim.start("client", "TycoonClient.client.luau")
Sim.advance(1.5)
local origin = Data.origin(player:GetAttribute("Base"))
local at = string.split(process.env.STAND or "0,3,-22", ",")
body:FindFirstChild("HumanoidRootPart").Anchored = true
body:PivotTo(origin * CF.new(tonumber(at[1]), tonumber(at[2]), tonumber(at[3])) * CF.Angles(0, math.pi, 0))
local parts, lamps = 0, 0
for _, d in workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. player:GetAttribute("Base")):GetDescendants() do
	if d:IsA("BasePart") then parts += 1 elseif d.ClassName == "PointLight" then lamps += 1 end
end
if process.env.COUNT then
	for _, m in workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. player:GetAttribute("Base")):FindFirstChild("Builds"):GetChildren() do print(m.Name, #m:GetChildren()) end
end
print(`{parts} parts, {lamps} lamps`)
local frames = {}
local shot = require("./film_shot")
for i = 4, #process.args do
	local n = {}
	for _, x in string.split(process.args[i], ",") do table.insert(n, tonumber(x)) end
	Sim.look = function() return CF.lookAt(origin * V3.new(n[1], n[2], n[3]), origin * V3.new(n[4], n[5], n[6])) end
	workspace.CurrentCamera.FieldOfView = n[7] or 70
	Sim.advance(0.6)
	table.insert(frames, shot(Sim))
end
fs.writeFile(out, serde.encode("json", { fps = 1, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
