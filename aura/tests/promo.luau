-- Promo codes with the real server scripts: the owner makes them, everybody gets the shards once, nobody guesses. Run from aura/:   lune run tests/promo.luau
local R = require("@lune/roblox")
local Sim = require("./sim")
Sim.shapes()
Sim.modules()
local Promo = Sim.module("server", "PromoData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end
check("how a code is kept", Promo.clean(" new Year2027 ") == "NEWYEAR2027" and Promo.clean("AB") == nil and Promo.clean("ГОД2027") == nil and Promo.clean(string.rep("A", 17)) == nil and Promo.clean(5) == nil and Promo.clean("A-B-C") == nil)

Sim.saves.p2 = { coins = 40, items = { "gen1" }, shards = 7, settings = { step = 99 }, time = 0 } -- a save from before there were codes
for _, file in { "CombatServer", "TycoonServer", "AdminServer", "PromoServer" } do Sim.start("server", file .. ".server.luau") end
local remote = Sim.game:GetService("ReplicatedStorage"):FindFirstChild("Promo")
local function come(id: number): any
	local player, body = Sim.join("P" .. id, R.CFrame.new(id * 5, 3.5, 200), nil, id)
	body()
	player:SetAttribute("Hero", "dragon")
	Sim.advance(3)
	return player
end
local function told(who: any, what: string): any -- the last answer to him
	for _, list in { Sim.others, Sim.sent } do
		for i = #list, 1, -1 do
			local s = list[i]
			for n = 1, 4 do if s[n] == "Promo" then
				local at = if s[n + 1] == who then n + 2 else n + 1
				if s[at] == what then return { s[at + 1], s[at + 2] } end
			end end
		end
	end
	return {}
end
local function ask(who: any, ...: any): any
	table.clear(Sim.others)
	table.clear(Sim.sent)
	remote.OnServerEvent:Fire(who, ...)
	Sim.advance(0.6)
	return if (...) == "enter" then told(who, "answer") else told(who, "note")
end
local function shards(who: any): number return who:GetAttribute("Shards") end

local owner, friend = come(1), come(2)
check("an old save keeps what it had", shards(friend) == 7)
check("no codes yet", ask(friend, "enter", "TIKTOK")[1] == "unknown")

-- Making them
ask(friend, "make", "HACK", 1000, 0)
ask(friend, "drop", "HACK")
check("only the owner makes codes", Sim.saves.codes == nil)
do -- the first three, as people will write them
	local third = come(4)
	check("Imanc1k", ask(third, "enter", "Imanc1k")[1] == "ok" and shards(third) == 20, shards(third))
	check("100 visits", ask(third, "enter", "100 visits ")[1] == "ok" and shards(third) == 50, shards(third))
	check("Release", ask(third, "enter", "Release")[1] == "ok" and shards(third) == 100, shards(third))
	check("each only once", ask(third, "enter", "100VISITS")[1] == "used" and shards(third) == 100)
	Sim.leave(third)
end
check("he makes one", ask(owner, "make", "tiktok", 25, 0)[2] == true and Sim.saves.codes.TIKTOK.shards == 25 and Sim.saves.codes.RELEASE.shards == 50)
for _, junk in { { "ТИКТОК", 25, 0 }, { "AB", 25, 0 }, { "GOOD", 0, 0 }, { "GOOD", 1001, 0 }, { "GOOD", 0 / 0, 0 }, { "GOOD", 5, -1 }, { "GOOD", 5, 366 }, { "GOOD", "5", 0 }, { "GOOD", 2.5, 0 }, {} } :: { { any } } do
	check("refused", ask(owner, "make", junk[1], junk[2], junk[3])[2] == false)
end
check("nothing of that was kept", Sim.saves.codes.GOOD == nil)

-- Typing them in
Sim.advance(6)
local answer = ask(friend, "enter", " TikTok ")
check("it brings its shards", answer[1] == "ok" and answer[2] == 25 and shards(friend) == 32, shards(friend))
check("shards and code lie in the same save at once", Sim.saves.p2.shards == 32 and Sim.saves.p2.codes[1] == "TIKTOK" and Sim.saves.p2.coins >= 40)
check("only once", ask(friend, "enter", "TIKTOK")[1] == "used" and shards(friend) == 32)
for _ = 1, 5 do remote.OnServerEvent:Fire(owner, "enter", "TIKTOK") end
Sim.advance(2)
check("five at the same moment count as one", shards(owner) == 25, shards(owner))
Sim.leave(friend)
Sim.advance(3)
friend = come(2)
check("not again after coming back", ask(friend, "enter", "TIKTOK")[1] == "used" and shards(friend) == 32)

-- The end of a code
check("one for a day", ask(owner, "make", "DAY", 10, 1)[2] == true)
Sim.later += 86401
check("the next day it is over", ask(friend, "enter", "DAY")[1] == "over" and shards(friend) == 32)
Sim.later -= 86401
check("deleted", ask(owner, "drop", "DAY")[2] == true and Sim.saves.codes.DAY == nil and Sim.saves.codes.TIKTOK ~= nil)
check("then nobody knows it", ask(friend, "enter", "DAY")[1] == "unknown")
Sim.saves.codes.OTHER = { shards = 5, ends = 0 } -- made on another server
Sim.advance(6)
check("a code from another server is found", ask(friend, "enter", "OTHER")[1] == "ok" and shards(friend) == 37)

-- Trouble
for _, junk in { 5, {}, string.rep("A", 200), "" } :: { any } do check("junk", ask(friend, "enter", junk)[1] == "letters") end
Sim.advance(61)
Sim.offline = true
check("the cloud does not answer", ask(friend, "enter", "OTHER2")[1] == "cloud" and ask(owner, "make", "CLOUD", 5, 0)[2] == false)
local poor = come(3) -- his save cannot be read
Sim.advance(40)
Sim.offline = false
check("without a save there are no shards", ask(poor, "enter", "TIKTOK")[1] == "nosave" and shards(poor) == 0, ask(poor, "enter", "TIKTOK")[1])
for i = 1, Promo.TRIES do ask(friend, "enter", "GUESS" .. i) end
check("who guesses has to wait", ask(friend, "enter", "GUESS")[1] == "often")
Sim.advance(Promo.REST)
check("then he may again", ask(friend, "enter", "GUESS")[1] == "unknown")
for i = 1, Promo.LIST + 2 do ask(owner, "make", "MANY" .. i, 1, 0) end
local many = 0
for _ in Sim.saves.codes do many += 1 end
check("not without end", many == Promo.LIST, many)
for _, e in Sim.errors do
	if string.find(e, "the cloud does not answer", 1, true) then continue end -- that was on purpose
	print("ERROR", e)
	fails += 1
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
