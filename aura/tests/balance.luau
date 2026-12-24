-- How long a player needs for everything: plays the tycoon with the real numbers (TycoonData, HeroData) and prints a timetable. Run from aura/:
--   lune run tests/balance.luau
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local function module(name: string, env: any): any
	return luau.load(fs.readFile("roblox/" .. name .. ".shared.luau"), { debugName = name, environment = env })()
end
local Data = module("TycoonData", { Vector3 = R.Vector3, CFrame = R.CFrame })
local prices: { any } = {} -- HeroData needs the whole game: the prices are read as text
for kind, name, price in string.gmatch(fs.readFile("roblox/HeroData.shared.luau"), "\n\t(%w+) = {\n%s*tag = \"%w+\", name = \"([^\"]+)\", price = (%d+)") do
	if tonumber(price) :: number > 0 then table.insert(prices, { kind = kind, name = name, price = tonumber(price) }) end
end
table.sort(prices, function(a, b) return a.price < b.price end)
assert(#prices == 7, "seven heroes are for sale")

local function clock(t: number): string return string.format("%d:%02d:%02d", t // 3600, t % 3600 // 60, t % 60) end
local function play(name: string, share: number, quiet: boolean?): { [string]: number } -- share: part of the time spent on beating dummies, one in 9 s
	local owned: { [string]: boolean }, coins, t, done = {}, 0, 0, {}
	local function earn(price: number)
		local income = Data.income(owned)
		local rate = income + share * Data.reward(income, true) / 9
		if coins < price then
			local wait = (price - coins) / math.max(rate, 0.001)
			t += wait
			coins = price
		end
		coins -= price
		t += 4 -- walking to the pad
	end
	if not quiet then print("\n" .. name) end
	while true do
		local best: any = nil
		for _, item in Data.ITEMS do
			if Data.open(item, owned) and (not best or item.price < best.price) then best = item end
		end
		if not best then break end
		earn(best.price)
		owned[best.id] = true
		done[best.id] = t
		if not quiet then print(string.format("%9s  %-26s %9s   +%s/s", clock(t), best.name, Data.text(best.price), Data.text(Data.income(owned)))) end
	end
	done.base = t
	for _, hero in prices do
		earn(hero.price)
		if not quiet then print(string.format("%9s  hero %-21s %9s", clock(t), hero.name, Data.text(hero.price))) end
	end
	done.all = t
	return done
end
local idle = play("only waits", 0)
local fighter = play("fights half of the time", 0.5)
local fails = 0
local function check(what: string, ok: boolean)
	print(if ok then "ok  " else "FAIL", what)
	if not ok then fails += 1 end
end
print("")
check("the first power within two minutes", idle.wave < 130 and idle.wave > 45)
check("three powers within half an hour", idle.skill < 1800)
check("the ultimate after one to two hours", idle.ult > 3600 and idle.ult < 7200)
check("the base takes at least an hour and a half also for a fighter", fighter.base > 5000)
check("everything, the heroes too: a few evenings", fighter.all > 4 * 3600 and idle.all < 9 * 3600)
print(if fails == 0 then "\nall good" else "\nsomething fails")
