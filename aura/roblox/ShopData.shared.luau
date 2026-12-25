-- What is sold for Robux. The numbers come from the Creator Hub (Monetization > Passes, Developer Products); a thing with id 0 is not sold and not shown.
-- Only comfort and coins, never strength in the fight.
local Shop = {}

export type Good = { key: string, pass: boolean, id: number, name: string, about: string, sign: string?, coins: number, minutes: number?, least: number? }
-- pass: bought once, for ever. The others are bought as often as one likes and bring `minutes` of the income, never less than `least`.
Shop.GOODS = {
	{ key = "Double", pass = true, id = 0, name = "МОНЕТЫ x2", about = "База и победы приносят вдвое больше. Навсегда", sign = "x2", coins = 1 },
	{ key = "Auto", pass = true, id = 0, name = "АВТОСБОР", about = "Монеты сами идут из кассы к тебе. Навсегда", sign = "АВТО", coins = 1 },
	{ key = "Bag", pass = false, id = 0, name = "МЕШОК МОНЕТ", about = "Доход базы за 10 минут сразу", coins = 3, minutes = 10, least = 1000 },
	{ key = "Chest", pass = false, id = 0, name = "СУНДУК МОНЕТ", about = "Доход базы за 45 минут сразу", coins = 6, minutes = 45, least = 6000 },
} :: { Good }

function Shop.coins(good: Good, income: number): number return math.max(math.floor(income * (good.minutes or 0) * 60), good.least or 0) end
function Shop.byKey(key: any): Good?
	for _, good in Shop.GOODS do if good.key == key and good.id > 0 then return good end end
	return nil
end
function Shop.byId(id: number, pass: boolean): Good?
	for _, good in Shop.GOODS do if good.id == id and id > 0 and good.pass == pass then return good end end
	return nil
end
function Shop.open(): boolean -- is anything sold at all
	for _, good in Shop.GOODS do if good.id > 0 then return true end end
	return false
end

return Shop
