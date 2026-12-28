-- Nobody leaves the island, and nothing of it stands in the dragon's way. Run from aura/: lune run tests/edge.luau
local process, R = require("@lune/process"), require("@lune/roblox")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
Sim.shapes()
Sim.modules()
local Island, Boss = Sim.module("server", "IslandShapes"), Sim.module("server", "BossData")
local Data = Sim.module("server", "TycoonData")
local failed = 0
local function check(what: string, ok: boolean, more: any?)
	print(if ok then "ok  " else "FAIL", what, more or "")
	if not ok then failed += 1 end
end
local world = Sim.new("Model")
Island.world(world, nil)
for i = 1, Data.BASES do Island.land(({ "earth", "dragon", "ice" })[i % 3 + 1], world, Data.origin(i), i) end
local function inside(p: any, at: any): boolean
	local q, s = p.CFrame:PointToObjectSpace(at), p.Size / 2
	return math.abs(q.X) <= s.X and math.abs(q.Y) <= s.Y and math.abs(q.Z) <= s.Z
end
local walls, solid = {}, {}
for _, p in world:GetDescendants() do
	if p.Name == "Edge" then table.insert(walls, p) elseif p:IsA("BasePart") and p.CanCollide and p.Name ~= "Sea" and p.Position.Y > -1 then table.insert(solid, p) end
end
local open = {}
for degree = 0, 359.5, 0.5 do
	local a, shut = math.rad(degree), false
	for far = 320, 540, 2 do
		for _, w in walls do if inside(w, V3.new(math.sin(a) * far, 20, -math.cos(a) * far)) then shut = true break end end
		if shut then break end
	end
	if not shut then table.insert(open, degree) end
end
check("the edge is closed all round", #open == 0, table.concat(open, " "))
local cave, blocked = Boss.CAVE.Position, {}
for _, list in { solid, walls } do
	for _, p in list do
		for x = -40, 40, 8 do for z = -40, 40, 8 do
			if x * x + z * z < 1700 and inside(p, cave + V3.new(x, 8, z)) then blocked[p.Name .. " " .. tostring(p.Position)] = true end
		end end
		for z = cave.Z + 40, -90, 3 do for x = -5, 5, 5 do
			if inside(p, V3.new(x, 3, z)) then blocked[p.Name .. " " .. tostring(p.Position)] = true end
		end end
	end
end
local names = {}
for n in blocked do table.insert(names, n) end
check("the road to the dragon and its cave are free", #names == 0, table.concat(names, "; "))
print(if failed == 0 then "ALL PASSED" else "FAILED")
process.exit(if failed == 0 then 0 else 1)
