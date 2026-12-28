-- Rewards for coming in, the tasks of the day, the bonus for friends and the tables of the best, with the real server scripts. Run from aura/:
--   lune run tests/daily.luau
local R = require("@lune/roblox")
local Sim = require("./sim")
Sim.shapes()
Sim.modules()
local Data, Tycoon = Sim.module("server", "DailyData"), Sim.module("server", "TycoonData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end
local DAY = 86400
Sim.later = DAY - os.time() % DAY + 3600 -- one o'clock in the morning: midnight does not come in the middle of the test
Sim.saves.p1 = { coins = 500, items = { "gen1", "gen2" }, heroes = {}, settings = { step = 99 }, time = 0 } -- a save from before
Sim.saves.p2 = { coins = 7, items = { "gen1" }, settings = { step = 99 }, time = 0 }
Sim.boards.Best_wins = { ["77"] = 50, ["1"] = 9 }
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "DailyServer.server.luau")
local remote = Sim.game:GetService("ReplicatedStorage"):FindFirstChild("Daily")
local function enter(id: number): any
	local player, body = Sim.join("P" .. id, R.CFrame.new(id * 5, 3.5, 200), nil, id)
	body()
	player:SetAttribute("Hero", "dragon")
	Sim.advance(3)
	return player
end
local function coins(p: any): number return p:GetAttribute("Coins") end
local function claim(p: any): number -- what it brought
	local before, money = p:GetAttribute("Shards"), coins(p)
	remote.OnServerEvent:Fire(p, "claim")
	Sim.advance(0.5)
	check("a day brings no coins", coins(p) == money)
	return p:GetAttribute("Shards") - before
end
local function again(p: any, later: number): any
	Sim.leave(p)
	Sim.advance(2)
	Sim.later += later
	return enter(p.UserId)
end

-- Seven days in a row
local a = enter(1)
local income: number
check("an old save keeps its coins and gets day 1", coins(a) == 500 and a:GetAttribute("DayReady") == true and a:GetAttribute("DayRow") == 1, coins(a))
check("day 1 pays", claim(a) == Data.DAYS[1].shards)
check("only once", claim(a) == 0 and not a:GetAttribute("DayReady"))
check("shards and day lie in the same save", Sim.saves.p1.coins >= 500 and Sim.saves.p1.shards == Data.DAYS[1].shards and Sim.saves.p1.daily.row == 1 and #Sim.saves.p1.items == 2)
a = again(a, 0)
check("nothing more after coming back on the same day", not a:GetAttribute("DayReady") and claim(a) == 0)
for day = 2, 7 do
	a = again(a, DAY)
	check(`day {day}`, a:GetAttribute("DayRow") == day and claim(a) == Data.DAYS[day].shards)
end
check("the seventh day also brings the strength", a:GetAttribute("Boost_Power") ~= nil and a:GetAttribute("Boost_Life") ~= nil)
Sim.later += DAY
Sim.advance(12)
check("midnight while he plays: the row begins again after the seventh", a:GetAttribute("DayReady") == true and a:GetAttribute("DayRow") == 1)
claim(a)
a = again(a, DAY)
claim(a)
a = again(a, 2 * DAY)
check("a missed day: from the beginning", a:GetAttribute("DayRow") == 1 and a:GetAttribute("DayReady") == true)
a = again(a, -5 * DAY)
check("a clock that runs backwards gives nothing", not a:GetAttribute("DayReady") and claim(a) == 0)
a = again(a, 5 * DAY)

-- The tasks of the day
local pool = {}
for date = 1, 40 do
	local list = Data.quests(date)
	assert(#list == 3 and list[1].what ~= list[2].what and list[2].what ~= list[3].what and list[1].what ~= list[3].what)
	for _, q in list do pool[q.what] = true end
end
check("all kinds of tasks come", pool.beat and pool.crate and pool.hill and pool.king and pool.play)
local function find(what: string): number? for i, q in Data.quests(a:GetAttribute("QuestDate")) do if q.what == what then return i end end return nil end
while not (find("beat") and find("crate") and find("king")) do a = again(a, DAY) end
local pay = Sim.game:GetService("ServerStorage"):FindFirstChild("TycoonPay")
local beat, crate, king = find("beat") :: number, find("crate") :: number, find("king") :: number
local function quest(i: number): any return Data.quests(a:GetAttribute("QuestDate"))[i] end
local function kill(p: any, name: string) p:SetAttribute(name, (p:GetAttribute(name) or 0) + 1) Sim.advance(0.05) end
income = a:GetAttribute("Income")
for _ = 1, quest(beat).count - 1 do kill(a, "Trained") end
check("the task counts", a:GetAttribute("Quest" .. beat) == quest(beat).count - 1, a:GetAttribute("Quest" .. beat))
a = again(a, 0)
check("it is remembered", a:GetAttribute("Quest" .. beat) == quest(beat).count - 1)
local before = coins(a)
kill(a, "Trained")
Sim.advance(0.5)
check("done: paid", coins(a) - before == Tycoon.reward(income, true) + Data.coins(Data.QUEST, income), coins(a) - before)
before = coins(a)
kill(a, "Trained")
check("not twice", coins(a) - before == Tycoon.reward(income, true) and a:GetAttribute("Quest" .. beat) == quest(beat).count)
for _ = 1, quest(crate).count do pay:Invoke(a, "crate", false) end
Sim.advance(0.5)
before = coins(a)
for _ = 1, quest(king).count do a:SetAttribute("King", true) Sim.advance(0.1) a:SetAttribute("King", nil) Sim.advance(0.1) end
Sim.advance(0.5)
check("all three: the last one and the prize", coins(a) - before == Data.coins(Data.QUEST, income) + Data.coins(Data.ALL, income), coins(a) - before)
Sim.later += DAY
Sim.advance(12)
check("the next day brings new ones", a:GetAttribute("Quest" .. (find("beat") or find("crate") or find("king")) :: number) == 0)
while not (find("hill") and find("play")) do a = again(a, DAY) end
local hill, play = find("hill") :: number, find("play") :: number
for _ = 1, 5 do pay:Invoke(a, "hill", false) end
Sim.advance(60)
check("seconds on the hill and in the game", a:GetAttribute("Quest" .. hill) == 5 and a:GetAttribute("Quest" .. play) >= 55, a:GetAttribute("Quest" .. play))

-- Friends
Sim.friends["1 2"], Sim.friends["3 1"], Sim.friends["1 4"], Sim.friends["5 1"] = true, true, true, true
local base = a:GetAttribute("Income")
local b = enter(2)
check("a friend: ten per cent more for both", a:GetAttribute("Friends") == 1 and math.abs(a:GetAttribute("Income") - base * 1.1) < 1e-6 and b:GetAttribute("Friends") == 1, a:GetAttribute("Income"))
check("the coins stay whole", coins(a) % 1 == 0 and (pay:Invoke(a, "crate", false) :: number) % 1 == 0 and coins(a) % 1 == 0)
for id = 3, 5 do
	Sim.saves["p" .. id] = { coins = 0, items = { "gen1" }, settings = { step = 99 }, time = 0 }
	enter(id)
end
check("never more than thirty", a:GetAttribute("Friends") == 4 and math.abs(a:GetAttribute("Income") - base * 1.3) < 1e-6, a:GetAttribute("Income"))
check("strangers get nothing for each other", b:GetAttribute("Friends") == 1)
for _, p in Sim.game:GetService("Players"):GetPlayers() do if p ~= a then Sim.leave(p) end end
Sim.advance(1)
check("they have gone: as before", a:GetAttribute("Friends") == 0 and a:GetAttribute("Income") == base)

-- The best
check("the hill is in the save", Sim.saves.p1.daily ~= nil and a:GetAttribute("Best_hill") == 5)
kill(a, "Kills")
kill(a, "BossWins")
check("his own numbers", a:GetAttribute("Best_wins") == 1 and a:GetAttribute("Best_bosses") == 1)
local tops: any
remote.OnClientEvent:Connect(function(what, value) if what == "tops" then tops = value end end)
Sim.advance(Data.REFRESH + 2)
remote.OnServerEvent:Fire(a, "tops")
Sim.advance(0.5)
check("the table: the best first, with names", tops.wins[1].id == 77 and tops.wins[1].name == "Name77" and tops.wins[1].value == 50 and tops.wins[2].id == 1 and tops.wins[2].value == 9)
check("who is here stands in it at once", tops.bosses[1].id == 1 and tops.bosses[1].name == "P1" and tops.bosses[1].value == 1)
a = again(a, 0)
check("written down when he leaves, never lowered", Sim.boards.Best_bosses["1"] == 1 and Sim.boards.Best_hill["1"] == 5 and Sim.boards.Best_wins["1"] == 9)
check("his numbers come back", a:GetAttribute("Best_wins") == 1 and a:GetAttribute("Best_hill") == 5)

-- Nonsense, a newcomer, a cloud that does not answer
for _, x in { 5, "x", {}, true } :: { any } do remote.OnServerEvent:Fire(a, x, x) end
Sim.saves.p6 = { coins = 3, items = { "gen1" }, settings = { step = 99 }, daily = { day = "x", row = -4, wins = 0 / 1, done = 7 }, time = 0 }
local odd = enter(6)
check("a broken entry does no harm", odd:GetAttribute("DayRow") == 1 and coins(odd) == 3)
Sim.start("server", "TrialServer.server.luau")
Sim.advance(1)
local new, newBody = Sim.join("P8", R.CFrame.new(40, 3.5, 200), nil, 8)
newBody()
Sim.advance(3)
new:SetAttribute("Hero", "dragon") -- as at the entrance: his save has been read by then
Sim.advance(2)
check("in the trial there is nothing to take", new:GetAttribute("Trial") ~= nil and claim(new) == 0 and new:GetAttribute("DayReady") == true)
for _, e in Sim.errors do
	print("ERROR", e)
	fails += 1
end
Sim.errors = {}
Sim.offline = true
local lost = Sim.saves.p1.daily.day
Sim.leave(a)
Sim.advance(30)
check("without the cloud nothing is broken", Sim.saves.p1.daily.day == lost)
for _, e in Sim.errors do
	if string.find(e, "does not answer", 1, true) then continue end
	print("ERROR", e)
	fails += 1
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
