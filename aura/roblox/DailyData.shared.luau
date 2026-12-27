-- Why to come back tomorrow and with whom: rewards for seven days in a row, three tasks a day, more coins beside friends, tables of the best.
-- All numbers are here. DailyServer counts, TycoonServer pays and saves, DailyClient shows.
local Data = {}

export type Prize = { flat: number, seconds: number, boosts: { [string]: number }? }
function Data.coins(prize: Prize, income: number): number return math.floor(prize.flat + income * prize.seconds) end -- something for everybody, and more for a bigger base

-- Seven days in a row: from half a minute of the income up to ten minutes. boosts: seconds of what the shop sells (ShopData). The seventh is meant to become a rare egg as soon as there are pets.
Data.DAYS = {
	{ flat = 100, seconds = 30 },
	{ flat = 150, seconds = 45 },
	{ flat = 200, seconds = 60, boosts = { Life = 600 } },
	{ flat = 300, seconds = 90 },
	{ flat = 400, seconds = 120, boosts = { Power = 600 } },
	{ flat = 600, seconds = 180 },
	{ flat = 1500, seconds = 600, boosts = { Power = 900, Life = 900 } },
} :: { Prize }
local LENGTH = 86400
function Data.today(time: number): number return time // LENGTH end -- a day begins at midnight UTC, the same for everybody
function Data.left(time: number): number return LENGTH - time % LENGTH end
function Data.turn(day: number, row: number, today: number): (number, boolean) -- day: when he took the last one, row: which one it was. Gives the one that is shown, and may it be taken
	if today <= day then return math.max(row, 1), false end -- also when a clock runs backwards
	if today == day + 1 then return row % #Data.DAYS + 1, true end
	return 1, true
end

-- Three tasks a day, the same for everybody: friends can do them together. Nothing that needs a second player or a big base.
export type Quest = { what: string, count: number, text: string }
Data.POOL = {
	{ what = "beat", count = 10, text = "Победи 10 врагов" },
	{ what = "crate", count = 3, text = "Открой 3 ящика" },
	{ what = "hill", count = 60, text = "Продержись на горе минуту" },
	{ what = "king", count = 3, text = "Захвати гору 3 раза" },
	{ what = "play", count = 900, text = "Поиграй 15 минут" },
} :: { Quest }
Data.QUEST = { flat = 100, seconds = 60 } :: Prize
Data.ALL = { flat = 250, seconds = 150 } :: Prize -- on top when all three are done
function Data.quests(date: number): { Quest }
	local list = {}
	local skip = date * 3 % #Data.POOL + 1 -- two of the five have a rest, every day others
	local other = (skip + date // #Data.POOL % (#Data.POOL - 1)) % #Data.POOL + 1
	for i, quest in Data.POOL do if i ~= skip and i ~= other then table.insert(list, quest) end end
	return list
end

-- Friends on the same server: so much more of the income for each, and at most.
Data.FRIEND, Data.FRIENDS = 0.1, 3
function Data.company(count: number): number return 1 + Data.FRIEND * math.min(count, Data.FRIENDS) end

-- The tables. key: in the save, in the attribute Best_KEY and in the name of the ordered store.
Data.TABLES = {
	{ key = "wins", name = "ПОБЕДЫ" },
	{ key = "hill", name = "ВРЕМЯ НА ГОРЕ" },
	{ key = "bosses", name = "БОССЫ" },
}
Data.PLACES = 20
Data.REFRESH, Data.WRITE = 120, 300 -- seconds between two looks at the tables, and between two entries in them

return Data
