-- The training yard of a base has a dummy of its own: it comes with the yard, comes back when it is beaten, and goes with the player. Run from aura/:
--   lune run tests/dojo.luau
local R = require("@lune/roblox")
local Sim = require("./sim")
local fails = 0
local function check(what: string, ok: any)
	print(if ok then "ok  " else "FAIL", what)
	if not ok then fails += 1 end
end
Sim.shapes()
Sim.modules()
local Data = Sim.module("server", "TycoonData")
Sim.saves.p1 = { coins = 0, items = { "gen1", "dojo" }, heroes = {}, time = 0 }
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "CombatServer.server.luau")
local player, spawnBody = Sim.join("Hero", R.CFrame.new(0, 3.5, 200), nil, 1)
spawnBody()
Sim.advance(1)
local function own(): any return Sim.workspace:FindFirstChild("Мой манекен") end
check("before the element is chosen there is none", own() == nil)
player:SetAttribute("Hero", "ice")
Sim.advance(1)
local item = Data.byId.dojo
local yard = (Data.origin(player:GetAttribute("Base")) * R.CFrame.new(item.x, 0, item.z)).Position
local dummy = own()
check("then it stands in the yard", dummy and ((dummy:FindFirstChild("HumanoidRootPart").CFrame.Position - yard) * R.Vector3.new(1, 0, 1)).Magnitude < 4)
if dummy then
	dummy:FindFirstChildOfClass("Humanoid").Health = 0
	Sim.advance(5)
	check("beaten, it comes back", own() ~= nil and own() ~= dummy)
end
local many = 0
for _, m in Sim.workspace:GetChildren() do if m.Name == "Мой манекен" then many += 1 end end
check("only one", many == 1)
Sim.game:GetService("Players").PlayerRemoving:Fire(player)
Sim.advance(6)
check("it leaves with him", own() == nil)
for _, e in Sim.errors do check(e, false) end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
