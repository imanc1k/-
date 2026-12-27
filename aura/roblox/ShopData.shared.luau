-- What is sold for Robux. The numbers come from the Creator Hub (Monetization > Passes, Developer Products); a thing with id 0 is not sold and not shown.
local Shop = {}

export type Good = { key: string, pass: boolean, id: number, name: string, about: string, sign: string?, picture: { string }?, minutes: number?, hero: string?, price: number? }
-- hero: he belongs to whoever has the pass. price: what the button beside him says, the site has the last word.
-- pass: bought once, for ever. The others work for `minutes` of play and can be bought again: the time adds up and waits while the player is away.
-- picture: the element and the power whose painted icon is shown (HeroIcons).
Shop.GOODS = {
	{ key = "Double", pass = true, id = 2133139526, name = "МОНЕТЫ x2", about = "База и победы приносят вдвое больше. Навсегда", sign = "x2" },
	{ key = "Auto", pass = true, id = 2133001814, name = "АВТОСБОР", about = "Монеты сами идут из кассы к тебе. Навсегда", picture = { "bolt", "four" } },
	{ key = "Power", pass = false, id = 3752210312, name = "УРОН x2", about = "Бьёшь вдвое сильнее 15 минут", picture = { "wind", "skill" }, minutes = 15 },
	{ key = "Life", pass = false, id = 3752210554, name = "ЖИЗНИ x2", about = "Вдвое больше здоровья 15 минут", picture = { "demon", "rain" }, minutes = 15 },
	-- 300 Robux. The pass is not made on the site yet: with the number 0 the hero can only be had for shards.
	{ key = "Void", pass = true, id = 0, name = "ПОГЛОТИТЕЛЬ", about = "Особый герой: крадёт способности врагов. Навсегда", picture = { "void", "wave" }, hero = "void", price = 300 },
} :: { Good }

function Shop.byKey(key: any): Good?
	for _, good in Shop.GOODS do if good.key == key and good.id > 0 then return good end end
	return nil
end
function Shop.byId(id: number, pass: boolean): Good?
	for _, good in Shop.GOODS do if good.id == id and id > 0 and good.pass == pass then return good end end
	return nil
end
function Shop.hero(kind: string): Good? -- how this hero is sold for Robux
	for _, good in Shop.GOODS do if good.hero == kind and good.id > 0 then return good end end
	return nil
end
function Shop.open(): boolean -- is anything sold at all
	for _, good in Shop.GOODS do if good.id > 0 then return true end end
	return false
end

return Shop
