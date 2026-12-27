-- Pictures of the events for everybody for film.mjs. Run from aura/:
--   lune run tests/event_film.luau OUT.json rain | double | teams        (PLACE as in abilities.luau)
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
local out, what = process.args[1], process.args[2]
if process.env.PLACE then Sim.import(R.deserializePlace(fs.readFile(process.env.PLACE)):GetService("ReplicatedStorage"):FindFirstChild("Shapes"), storage) end
Sim.modules()
local Tycoon = Sim.module("server", "TycoonData")
Sim.floor = 0.5
local items = {}
for _, item in Tycoon.ITEMS do if item.price < 16000 then table.insert(items, item.id) end end
local KINDS = if what == "double" then { "dragon", "ice" } else { "dragon", "ice", "atom", "water", "bolt" }
for i = 1, #KINDS do Sim.saves["p" .. i] = { coins = 0, items = items, settings = { step = 99 }, time = 0 } end
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "IslandServer.server.luau")
Sim.start("server", "HillServer.server.luau")
Sim.start("server", "EventServer.server.luau")
local players, bodies = {}, {}
for i, kind in KINDS do
	local player, spawnBody = Sim.join("Hero" .. i, CF.new(0, 3.5, 200), nil, i)
	bodies[i], players[i] = spawnBody(), player
	Sim.advance(0.5)
	player:SetAttribute("Hero", kind)
	player:SetAttribute("Entering", nil)
	Sim.advance(0.5)
	if i == 1 then for _, name in { "Tycoon", "Hill", "Event" } do Sim.start("client", name .. "Client.client.luau") end end
end
local floor = workspace:FindFirstChild("Baseplate") -- film.html paints a dark floor instead of it
local meadow = Sim.new("Part")
meadow.Name, meadow.Size, meadow.CFrame, meadow.Color, meadow.Material = "Meadow", floor.Size, floor.CFrame, floor.Color, floor.Material
meadow.Anchored, meadow.Parent, floor.Transparency = true, workspace, 1
local shot = require("./film_shot")
local frames = {}
local function stand(i: number, at: any)
	bodies[i]:FindFirstChild("HumanoidRootPart").Anchored = true
	bodies[i]:PivotTo(at)
end
local function look(from: any, to: any, wait: number)
	Sim.look = function() return CF.lookAt(from, to) end
	Sim.advance(wait)
	local f = shot(Sim)
	f.sky = { 0.36, 0.62, 0.9 }
	f.a[1], f.a[2], f.a[3], f.a[4] = 1.9, 1.9, 1.8, 1.35 -- by day
	table.insert(frames, f)
end
local begin = 8.5
workspace:SetAttribute("Call", what)
if what == "rain" then
	local at = CF.new(0, 3.2, 66)
	stand(1, at)
	stand(2, CF.new(26, 3.2, 40))
	stand(3, CF.new(-30, 3.2, 30))
	Sim.advance(begin + 26.6)
	look(V3.new(6, 9, 84), V3.new(-2, 8, 40), 0.1)
	look(V3.new(-40, 34, 120), V3.new(0, 10, 20), 1.5)
	for _, m in workspace:FindFirstChild("Tycoon"):FindFirstChild("Crates"):GetChildren() do -- one of them from close by
		local o = m:GetAttribute("Place")
		if not o then continue end
		stand(1, o * CF.new(-1, 3.2, -9) * CF.Angles(0, math.pi, 0))
		look(o * V3.new(5, 8, -22), o * V3.new(0, 4, 0), 0.05)
		break
	end
elseif what == "double" then
	stand(1, CF.new(0, 3.2, 40))
	Sim.advance(begin + 1.5)
	look(V3.new(5, 9, 58), V3.new(0, 20, 0), 1)
	local o = Tycoon.origin(players[1]:GetAttribute("Base"))
	stand(1, o * CF.new(2, 3.2, -126) * CF.Angles(0, math.pi, 0))
	look(o * V3.new(12, 9, -150), o * V3.new(0, 26, -40), 1)
else
	Sim.advance(4)
	for i, side in { "Red", "Blue", "Red", "Blue", "Red" } do players[i]:SetAttribute("EventSide", side) end
	stand(1, CF.new(2, 3.2, 16))
	stand(2, CF.new(-7, 3.2, 4) * CF.Angles(0, -2.4, 0))
	stand(3, CF.new(8, 3.2, 3) * CF.Angles(0, 1.2, 0))
	stand(4, CF.new(-14, 3.2, -4) * CF.Angles(0, -1.9, 0))
	stand(5, CF.new(15, 3.2, -6) * CF.Angles(0, 1.6, 0))
	Sim.advance(begin)
	look(V3.new(5, 9, 32), V3.new(0, 5, 0), 0.5)
	look(V3.new(0, 26, 40), V3.new(0, 2, 0), 0.5)
end
fs.writeFile(out, serde.encode("json", { fps = 1, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
