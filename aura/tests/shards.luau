-- The shards of the bosses with the real server script: how they are divided, saved, loaded and spent. Run from aura/:   lune run tests/shards.luau
local R = require("@lune/roblox")
local Sim = require("./sim")
Sim.shapes()
Sim.modules()
local Shards = Sim.module("server", "ShardData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local out = Shards.share("eclipse", { a = 10, b = 300, c = 0, d = 40 })
check("divided", out.a == 15 and out.b == 20 and out.c == nil and out.d == 15)
check("alone", Shards.share("dragon", { a = 10 }).a == 5)
check("an unknown boss", next(Shards.share("", { a = 10 })) == nil)

Sim.saves.p1 = { coins = 100, items = { "gen1" }, time = 0 } -- a save from before there were shards
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local vault = Sim.game:GetService("ServerStorage"):FindFirstChild("TycoonShards")
local player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
player:SetAttribute("Hero", "dragon")
Sim.advance(3)
check("an old save has none and keeps its coins", player:GetAttribute("Shards") == 0 and player:GetAttribute("Coins") >= 100)
check("some come", vault:Invoke(player, 20) == true and player:GetAttribute("Shards") == 20)
Sim.advance(1)
check("they are in the save at once", Sim.saves.p1.shards == 20)
check("nobody can spend more than he has", vault:Invoke(player, -21) == false and player:GetAttribute("Shards") == 20)
check("spending", vault:Invoke(player, -8) == true and player:GetAttribute("Shards") == 12)
Sim.leave(player)
Sim.advance(3)
check("somebody who has left", vault:Invoke(player, 5) == false)
player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
Sim.advance(3)
check("they are still there after coming back", player:GetAttribute("Shards") == 12, player:GetAttribute("Shards"))
for _, e in Sim.errors do
	print("ERROR", e)
	fails += 1
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
