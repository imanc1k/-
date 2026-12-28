-- The bots (training dummies and shadows of CombatServer) keep apart and never lift each other into the sky. Run from aura/:
--   lune run tests/bots.luau
local process, R = require("@lune/process"), require("@lune/roblox")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local FLAT = V3.new(1, 0, 1)
local workspace = Sim.workspace
Sim.shapes()
Sim.modules()
Sim.floor = 0.5
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end
Sim.start("server", "CombatServer.server.luau")
local player, spawnBody = Sim.join("Me", CF.new(100, 3.5, 100))
local me = spawnBody()
Sim.advance(1)
local foe = Sim.game:GetService("ServerStorage"):FindFirstChild("Foe")
local all = {}
for i = 1, 4 do table.insert(all, foe:Invoke({ name = "Тень", home = V3.new(100, 3.5, 120), color = R.Color3.new(), health = 70, sight = 60 })) end
local function root(m: any): any return m:FindFirstChild("HumanoidRootPart") end
local function nearest(): number
	local least = 1e9
	for i, a in all do for j = i + 1, #all do least = math.min(least, ((root(a).Position - root(all[j]).Position) * FLAT).Magnitude) end end
	return least
end
check("they begin in one place", nearest() < 0.5, nearest())
Sim.advance(4)
check("and go apart, although all want the same player", nearest() > 3, nearest())
local reach = 0
for _, m in all do reach = math.max(reach, ((root(m).Position - root(me).Position) * FLAT).Magnitude) end
check("they still come to him", reach < 14, reach)
check("each is air to the others", root(all[1]).CollisionGroup == "Bots" and all[2]:FindFirstChild("Head").CollisionGroup == "Bots")
root(all[1]).CFrame = CF.new(100, 60, 120)
root(all[1]).Anchored = false
local high = 0
for _ = 1, 30 do
	if root(all[1]).Position.Y > 30 then root(all[1]).AssemblyLinearVelocity = V3.new(0, 25, 0) end -- something keeps him up
	Sim.advance(0.1)
end
high = root(all[1]).Position.Y
check("who hangs in the sky is brought back", high < 10, high)
for _, e in Sim.errors do print("ERROR", e) fails += 1 end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
