-- Pictures of the hill, the crates and the shield for film.mjs. Run from aura/:
--   lune run tests/hill_film.luau OUT.json hill | fight | crate | shield | home        (PLACE as in abilities.luau)
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
local out, what = process.args[1], process.args[2]
Sim.modules()
local Tycoon = Sim.module("server", "TycoonData")
Sim.floor = 0.5
local items = {}
for _, item in Tycoon.ITEMS do if item.price < 16000 then table.insert(items, item.id) end end
Sim.saves.p1 = { coins = 0, items = items, time = 0 }
Sim.saves.p2 = Sim.saves.p1
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "HillServer.server.luau", function(s) return if what == "crate" then (string.gsub(s, "Data%.FIRST", "1.2", 1)) else s end)
local function join(id: number, name: string, hero: string): (any, any)
	local player, spawnBody = Sim.join(name, CF.new(0, 3.5, 200), nil, id)
	local body = spawnBody()
	Sim.advance(1)
	player:SetAttribute("Hero", hero)
	return player, body
end
local a, me = join(1, "Hero", process.env.HERO or "dragon")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "HillClient.client.luau")
local _, other = join(2, "Guest", process.env.OTHER or "ice")
local shot = require("./film_shot")
local frames = {}
local function stand(body: any, at: any)
	body:FindFirstChild("HumanoidRootPart").Anchored = true
	body:PivotTo(at)
end
local function look(from: any, to: any, wait: number?)
	Sim.look = function() return CF.lookAt(from, to) end
	Sim.advance(wait or 0.6)
	table.insert(frames, shot(Sim))
end
local floor = V3.new(0, 3.2, 0)
if what == "hill" then
	look(V3.new(0, 14, 40), V3.new(0, 8, 0))
	stand(me, CF.new(2, 3.2, 3))
	look(V3.new(4, 9, 24), V3.new(0, 6, 0), 2)
	look(V3.new(4, 9, 24), V3.new(0, 6, 0), 3)
	look(V3.new(2, 7, 15), V3.new(2, 4, 3))
elseif what == "fight" then
	stand(me, CF.new(4, 3.2, 2) * CF.Angles(0, 1.57, 0))
	Sim.advance(4)
	stand(other, CF.new(-3, 3.2, 1) * CF.Angles(0, -1.57, 0))
	look(V3.new(4, 9, 24), V3.new(0, 6, 0), 1)
elseif what == "crate" then
	for _ = 1, 200 do
		if #workspace:FindFirstChild("Tycoon"):FindFirstChild("Crates"):GetChildren() > 0 then break end
		Sim.advance(0.1)
	end
	local at = workspace:FindFirstChild("Tycoon"):FindFirstChild("Crates"):GetChildren()[1]:GetAttribute("At")
	stand(me, CF.new(at + V3.new(9, 3.2, 6)))
	look(at + V3.new(8, 9, 22), at + V3.new(0, 6, 0), 0.9)
	look(at + V3.new(8, 9, 22), at + V3.new(0, 6, 0), 1.2)
	stand(me, CF.new(at + V3.new(3, 3.2, 3)))
	look(at + V3.new(6, 7, 14), at + V3.new(0, 3, 0), 0.5)
elseif what == "shield" then
	local o = Tycoon.origin(2)
	stand(me, o * CF.new(0, 3.2, -60))
	look(o * V3.new(8, 12, -86), o * V3.new(0, 10, 0), 2)
	stand(me, o * CF.new(0, 3.2, -34) * CF.Angles(0, math.pi, 0))
	look(o * V3.new(3, 7, -48), o * V3.new(0, 5, -30), 1)
else
	local o = Tycoon.origin(1)
	stand(me, o * CF.new(0, 3.2, -16))
	look(o * V3.new(-3, 9, -3), o * V3.new(0, 4, -26), 2)
end
fs.writeFile(out, serde.encode("json", { fps = 1, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
