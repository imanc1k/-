-- What is sold for Robux. The numbers come from the Creator Hub (Monetization > Passes, Developer Products); a thing with id 0 is not sold and not shown.
local Shop = {}

export type Good = { key: string, pass: boolean, id: number, name: string, about: string, sign: string?, picture: { string }?, minutes: number? }
-- pass: bought once, for ever. The others work for `minutes` of play and can be bought again: the time adds up and waits while the player is away.
-- picture: the element and the power whose painted icon is shown (HeroIcons).
Shop.GOODS = {
	{ key = "Double", pass = true, id = 2133131171, name = "МОНЕТЫ x2", about = "База и победы приносят вдвое больше. Навсегда", sign = "x2" },
	{ key = "Auto", pass = true, id = 2132857543, name = "АВТОСБОР", about = "Монеты сами идут из кассы к тебе. Навсегда", picture = { "bolt", "four" } },
	{ key = "Power", pass = false, id = 3751919090, name = "УРОН x2", about = "Бьёшь вдвое сильнее 15 минут", picture = { "wind", "skill" }, minutes = 15 },
	{ key = "Life", pass = false, id = 3751919195, name = "ЖИЗНИ x2", about = "Вдвое больше здоровья 15 минут", picture = { "demon", "rain" }, minutes = 15 },
} :: { Good }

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
