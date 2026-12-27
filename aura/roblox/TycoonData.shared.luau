-- The tycoon: what can be built, what it costs, what it gives. x/z are studs inside the base: -z is the entrance, +z the back wall; level is the storey (none: the ground).
local Data = {}

export type Item = { id: string, name: string, price: number, needs: string?, income: number?, unlock: string?, times: number?, help: string?, x: number, z: number, level: number?, pad: { number } } -- pad: x, z, storey

Data.BASES = 10
Data.RING = 240 -- distance of the bases from the arena
Data.GROW = 1.4 -- the base is drawn on a small plan and stands so much larger: wide ways, high rooms. Everything below is the plan, `Data.plan` keeps it for BaseShapes; at the end of the list it grows
Data.THING = 1.2 -- the things that stand in the rooms grow less, so there is more room round them (BaseShapes)
Data.SIZE = 60 -- width; the entrance is SIZE / 2 in front of the middle
Data.BACK = 46 -- the back wall is so far behind the middle
Data.LEVEL = 15 -- height of a storey
Data.FRONT = -14 -- here the house begins, in front of it is the open yard
Data.STAIRS = { { foot = { -12, 40.6 }, top = { 12, 40.6 }, wide = 7 }, { foot = { 12, 32.8 }, top = { -12, 32.8 }, wide = 7 }, { foot = { -12, 40.6 }, top = { 12, 40.6 }, wide = 7 } } -- one staircase at the back wall: each flight begins where the last one ends
Data.LANDING = 15.5 -- to the left and right of the staircase, the free lane in front of it is at z = 26
Data.PORTAL = { -23.5, 36 } -- a ring on every storey
Data.COLLECT = { 0, 3 } -- pad in front of the vault
Data.VAULT = { 0, 11 }
Data.BELT = 11 -- z of the conveyor

-- Prices follow the simulation in tests/balance.luau: the first power after a minute, all six within half an hour, the whole base in about an hour.
-- The ids are in the saves: never rename them.
Data.ITEMS = {
	-- the yard and the ground floor
	{ id = "gen1", name = "Источник силы", price = 0, income = 2, x = -14.5, z = 19, pad = { -11, 4 } },
	{ id = "gen2", name = "Источник силы II", price = 50, needs = "gen1", income = 3, x = 14.5, z = 19, pad = { 11, 4 } },
	{ id = "wave", name = "1-я способность", price = 120, needs = "gen2", unlock = "wave", x = -21, z = 2, pad = { -11, 0 } },
	{ id = "walls", name = "Стены", price = 200, needs = "gen2", income = 1, x = 0, z = 0, pad = { -8, -20 } },
	{ id = "gen3", name = "Источник силы III", price = 280, needs = "wave", income = 6, x = -23.5, z = 19, pad = { -11, 4 } },
	{ id = "gate", name = "Врата", price = 450, needs = "walls", income = 3, x = 0, z = -29, pad = { 8, -20 } },
	{ id = "rain", name = "2-я способность", price = 600, needs = "gen3", unlock = "rain", x = 21, z = 2, pad = { 11, 0 } },
	{ id = "path", name = "Дорога фонарей", price = 700, needs = "gate", income = 2, x = 0, z = 0, pad = { 8, -20 } },
	{ id = "gen4", name = "Источник силы IV", price = 900, needs = "rain", income = 14, x = 23.5, z = 19, pad = { 11, 4 } },
	{ id = "heal", name = "Источник жизни", price = 1000, needs = "gen4", help = "Встань в источник, и он вылечит", x = 23.5, z = 36, pad = { 23.5, 36 } },
	{ id = "towers", name = "Башни", price = 1300, needs = "gate", income = 8, x = 0, z = 0, pad = { -8, -20 } },
	{ id = "skill", name = "3-я способность", price = 1800, needs = "gen4", unlock = "skill", x = -21, z = -10.5, pad = { -11, -8 } },
	{ id = "bowls", name = "Огненные чаши", price = 1600, needs = "path", income = 3, x = 0, z = -34, pad = { 8, -20 } },
	{ id = "garden", name = "Сад сакуры", price = 2000, needs = "towers", income = 4, x = 0, z = 0, pad = { -8, -20 } },
	{ id = "boost", name = "Ускоритель: доход x1,5", price = 2600, needs = "skill", times = 1.5, help = "Доход базы вырос в полтора раза!", x = 0, z = 11, pad = { 0, -6 } },
	{ id = "four", name = "4-я способность", price = 4000, needs = "boost", unlock = "four", x = 21, z = -10.5, pad = { 11, -8 } },
	{ id = "floor2", name = "ВТОРОЙ ЭТАЖ", price = 5000, needs = "four", help = "Второй этаж открыт! Поднимись по лестнице", x = 0, z = 0, pad = { 0, -6 } },
	{ id = "five", name = "5-я способность", price = 11000, needs = "gen5", unlock = "five", x = -17.5, z = -22.5, pad = { -9.5, -14 } },
	{ id = "ult", name = "УЛЬТА", price = 16000, needs = "five", unlock = "ult", x = 17.5, z = -22.5, pad = { 9.5, -14 } },
	{ id = "heart", name = "Сердце базы: доход x2", price = 30000, needs = "ult", times = 2, help = "Доход базы вырос в 2 раза!", x = 0, z = 19.5, pad = { 0, -18 } },
	{ id = "statues", name = "Стражи дороги", price = 8000, needs = "garden", income = 6, x = 0, z = -56, pad = { -8, -20 } },
	{ id = "arches", name = "Аллея арок", price = 10000, needs = "bowls", income = 6, x = 0, z = 0, pad = { 8, -20 } },
	{ id = "dojo", name = "Тренировочный двор", price = 9000, needs = "four", income = 5, help = "Слева от ворот тебя ждёт свой манекен!", x = -30, z = -52, pad = { 11, 0 } },
	{ id = "pond", name = "Священный пруд", price = 14000, needs = "statues", income = 8, x = 30, z = -52, pad = { -8, -20 } },
	{ id = "beacons", name = "Огни на башнях", price = 18000, needs = "arches", income = 8, x = 0, z = 0, pad = { 8, -20 } },
	-- the second floor
	{ id = "gen5", name = "Великий источник", price = 6000, needs = "floor2", income = 40, x = -14.5, z = 19, level = 2, pad = { -11, 4, 2 } },
	{ id = "rooms", name = "Колонны и балкон", price = 7000, needs = "floor2", income = 5, x = 0, z = 0, level = 2, pad = { 0, 4, 2 } },
	{ id = "hall", name = "Зал стихий", price = 9000, needs = "rooms", income = 5, help = "Зал стихий: здесь загорается каждая твоя стихия", x = 0, z = 0, level = 2, pad = { 0, 4, 2 } },
	{ id = "gen6", name = "Великий источник II", price = 15000, needs = "gen5", income = 25, x = 14.5, z = 19, level = 2, pad = { 11, 4, 2 } },
	{ id = "banners", name = "Знамёна", price = 12000, needs = "rooms", income = 5, x = 0, z = 0, level = 2, pad = { -10, -4, 2 } },
	{ id = "throne", name = "Трон", price = 18000, needs = "hall", income = 8, x = 0, z = -6, level = 2, pad = { 0, 4, 2 } },
	{ id = "suit", name = "Костюм героя", price = 45000, needs = "throne", help = "Костюм надет! Встань в арку ещё раз, чтобы снять его", x = -13, z = -9.4, level = 2, pad = { -13, -9.4, 2 } }, -- only looks: no income, no strength
	{ id = "gen7", name = "Великий источник III", price = 24000, needs = "gen6", income = 30, x = -23.5, z = 19, level = 2, pad = { -11, 4, 2 } },
	{ id = "roof", name = "ТРЕТИЙ ЭТАЖ", price = 30000, needs = "gen6", help = "Третий этаж открыт! Поднимись по второй лестнице", x = 0, z = 0, level = 2, pad = { 10, -4, 2 } },
	{ id = "gen8", name = "Великий источник IV", price = 36000, needs = "gen7", income = 40, x = 23.5, z = 19, level = 2, pad = { 11, 4, 2 } },
	-- the third floor
	{ id = "rooms3", name = "Витражи", price = 32000, needs = "roof", income = 10, x = 0, z = 0, level = 3, pad = { 0, 4, 3 } },
	{ id = "gen11", name = "Звёздный источник", price = 36000, needs = "rooms3", income = 30, x = -22.5, z = 20, level = 3, pad = { -14.5, 20, 3 } },
	{ id = "lamps", name = "Люстры", price = 34000, needs = "rooms3", income = 10, x = 0, z = 0, level = 3, pad = { 0, -8, 3 } },
	{ id = "library", name = "Библиотека стихий", price = 40000, needs = "rooms3", income = 15, x = -25, z = 4, level = 3, pad = { -18, 4, 3 } },
	{ id = "trove", name = "Сокровищница", price = 45000, needs = "rooms3", income = 20, x = 0, z = 20, level = 3, pad = { 0, 12, 3 } },
	{ id = "forge", name = "Кузница стихий", price = 50000, needs = "lamps", income = 20, x = 15, z = -8, level = 3, pad = { 7.5, -4, 3 } },
	{ id = "globe", name = "Обсерватория", price = 55000, needs = "library", income = 20, x = -15, z = -8, level = 3, pad = { -7.5, -4, 3 } },
	{ id = "gen12", name = "Звёздный источник II", price = 60000, needs = "gen11", income = 35, x = 22.5, z = 20, level = 3, pad = { 14.5, 20, 3 } },
	{ id = "pets", name = "Питомник духов", price = 60000, needs = "trove", income = 20, x = 22.5, z = 7, level = 3, pad = { 15, 7, 3 } },
	{ id = "sky", name = "КРЫША", price = 70000, needs = "gen12", help = "Крыша открыта! Поднимись по третьей лестнице", x = 0, z = 0, level = 3, pad = { 0, -8, 3 } },
	-- the roof
	{ id = "portal", name = "Портал между этажами", price = 24000, needs = "sky", help = "Встань в кольцо, и окажешься этажом выше", x = -23.5, z = 36, pad = { -23.5, 36 } },
	{ id = "launch", name = "Прыжок на арену", price = 30000, needs = "sky", help = "Встань на круг, и полетишь прямо на арену!", x = 0, z = -9, level = 4, pad = { 0, -9, 4 } },
	{ id = "pagoda", name = "Пагода", price = 55000, needs = "sky", income = 20, x = 0, z = 8, level = 4, pad = { 0, 26, 4 } },
	{ id = "gen9", name = "Небесный источник", price = 75000, needs = "pagoda", income = 50, x = -23, z = 8, level = 4, pad = { -23, 0, 4 } },
	{ id = "gen10", name = "Небесный источник II", price = 100000, needs = "gen9", income = 60, x = 22.5, z = -7, level = 4, pad = { 15.5, -7, 4 } },
	{ id = "beam", name = "Небесный луч", price = 110000, needs = "pagoda", income = 20, help = "Твой луч видит вся карта!", x = 0, z = 8, level = 4, pad = { 0, 26, 4 } },
	{ id = "flags", name = "Флаги базы", price = 85000, needs = "sky", income = 15, x = 0, z = 0, level = 4, pad = { -10, 26, 4 } },
	{ id = "terrace", name = "Сад на крыше", price = 90000, needs = "flags", income = 20, x = 0, z = 0, level = 4, pad = { -10, 26, 4 } },
	{ id = "halo", name = "Кольцо силы", price = 130000, needs = "beam", income = 30, x = 0, z = 8, level = 4, pad = { 0, 26, 4 } },
	{ id = "core", name = "Небесное ядро: доход x2", price = 250000, needs = "gen10", times = 2, help = "База достроена до конца! Доход вырос ещё в 2 раза!", x = 0, z = 8, level = 4, pad = { 10, 26, 4 } },
} :: { Item }

Data.plan = { SIZE = Data.SIZE, BACK = Data.BACK, LEVEL = Data.LEVEL, FRONT = Data.FRONT, STAIRS = Data.STAIRS, BELT = Data.BELT }
local function grown(list: { number }): { number } return { list[1] * Data.GROW, list[2] * Data.GROW, list[3] } end -- the third number is a storey
for _, name in { "SIZE", "BACK", "LEVEL", "FRONT", "BELT" } do Data[name] *= Data.GROW end
for _, name in { "PORTAL", "COLLECT", "VAULT" } do Data[name] = grown(Data[name]) end
local stairs = {}
for i, s in Data.STAIRS do stairs[i] = { foot = grown(s.foot), top = grown(s.top), wide = s.wide * Data.GROW } end
Data.STAIRS = stairs
for _, item in Data.ITEMS do item.x, item.z, item.pad = item.x * Data.GROW, item.z * Data.GROW, grown(item.pad) end

Data.byId = {} :: { [string]: Item }
for _, item in Data.ITEMS do Data.byId[item.id] = item end

-- Each element has its own buildings, so some things are called differently there.
Data.NAMES = {
	dragon = { towers = "Рогатые башни", garden = "Горящий сад", bowls = "Чаши лавы", pagoda = "Вулкан", suit = "Костюм: Воин дракона" },
	ice = { towers = "Ледяные шпили", garden = "Снежные ели", bowls = "Кристаллы льда", pagoda = "Ледяной дворец", suit = "Костюм: Повелитель мороза" },
	atom = { towers = "Башни реактора", garden = "Сад атомов", bowls = "Чистая плазма", pagoda = "Реактор", suit = "Костюм: Хранитель ядра" },
	wind = { towers = "Башни ветров", garden = "Сад ветров", bowls = "Вихри", pagoda = "Небесный храм", suit = "Костюм: Странник бурь" },
	water = { towers = "Морские башни", garden = "Коралловый сад", bowls = "Фонтаны", pagoda = "Морской дворец", suit = "Костюм: Владыка морей" },
	poison = { towers = "Башни-грибы", garden = "Грибной лес", bowls = "Котлы с ядом", pagoda = "Колба с ядом", suit = "Костюм: Ночной цветок" },
	earth = { towers = "Каменные стражи", garden = "Сад кактусов", bowls = "Кристаллы земли", pagoda = "Пирамида", suit = "Костюм: Страж гор" },
	bolt = { towers = "Мачты молний", garden = "Сад молний", bowls = "Катушки молний", pagoda = "Громовая башня", suit = "Костюм: Громовержец" },
	light = { towers = "Золотые шпили", garden = "Золотой сад", bowls = "Священные огни", pagoda = "Собор света", suit = "Костюм: Хранитель рассвета" },
	demon = { towers = "Башни когтей", garden = "Мёртвый сад", bowls = "Руки бездны", pagoda = "Замок демона", suit = "Костюм: Владыка бездны" },
	void = { towers = "Синие шпили", garden = "Лазурный сад", bowls = "Краденые огни", pagoda = "Собор стихий", suit = "Костюмы стихий" },
} :: { [string]: { [string]: string } }
function Data.name(item: Item, kind: string?): string -- kind: the element of the owner
	local own = Data.NAMES[kind or ""]
	return own and own[item.id] or item.name
end

function Data.income(owned: { [string]: boolean }): number -- coins per second
	local sum, times = 0, 1
	for _, item in Data.ITEMS do
		if not owned[item.id] then continue end
		sum += item.income or 0
		times *= item.times or 1
	end
	return math.floor(sum * times)
end

Data.DUMMY = 0.4 -- a training dummy pays less than a player
function Data.reward(income: number, dummy: boolean?): number -- for beating an enemy: grows with the base, so fighting is always worth it
	return math.floor((15 + income * 3) * (if dummy then Data.DUMMY else 1))
end

function Data.open(item: Item, owned: { [string]: boolean }): boolean -- may be bought now
	return not owned[item.id] and (item.needs == nil or owned[item.needs] == true)
end

function Data.whole(owned: { [string]: boolean }): { [string]: boolean } -- an older save may hold a thing without what it stands on today (a second floor): that is a present
	for id in table.clone(owned) do
		local item = Data.byId[id]
		while item and item.needs do
			owned[item.needs] = true
			item = Data.byId[item.needs]
		end
	end
	return owned
end

function Data.high(level: number?): number return ((level or 1) - 1) * Data.LEVEL end -- floor of a storey

local function beyond(s: any, high: number): Vector3 -- just behind the upper end of the stairs: from there one walks down straight, not round the railing
	local foot, top = Vector3.new(s.foot[1], high, s.foot[2]), Vector3.new(s.top[1], high, s.top[2])
	return top + (top - foot).Unit * 2
end
-- The next place to walk to on the way to another storey, nil if it is the one he is on. `at`: the middle of the body inside the base.
function Data.way(at: Vector3, level: number): Vector3?
	local feet = at.Y - 3
	local mine = math.clamp(math.floor((feet + 1.5) / Data.LEVEL) + 1, 1, #Data.STAIRS + 1)
	for i, s in Data.STAIRS do -- on the steps, or right in front of their end: on to the other one
		local low = Data.high(i)
		local foot, top = Vector3.new(s.foot[1], low, s.foot[2]), Vector3.new(s.top[1], low + Data.LEVEL, s.top[2])
		local along = (top - foot) * Vector3.new(1, 0, 1)
		local from = (at - foot) * Vector3.new(1, 0, 1)
		local t = from:Dot(along.Unit) / along.Magnitude
		if (from - along * t).Magnitude > (if t < 0.05 and level > i then s.wide * 0.3 else s.wide / 2 + (if t > 1 then -1 else 1)) or t < -0.15 or t > 1.15 or math.abs(feet - low - math.clamp(t, 0, 1) * Data.LEVEL) > 1.5 then continue end
		if level > i then
			if t < 1 then return top + along.Unit * 2 end
		elseif t > 0 then
			return foot - along.Unit * 2
		end
	end
	if mine == level then return nil end
	local s, high = Data.STAIRS[if level > mine then mine else mine - 1], Data.high(mine)
	local goal = if level > mine then Vector3.new(s.foot[1] - math.sign(s.top[1] - s.foot[1]) * 3.5, high, s.foot[2]) else beyond(s, high) -- first right before the lowest step, or he would run into the side of the stairs
	local side = math.sign(goal.X)
	local x, z = at.X * side / Data.GROW, at.Z / Data.GROW -- on the small plan, the end of the stairs is always at the right
	local function spot(px: number, pz: number): Vector3 return Vector3.new(px * side, 0, pz) * Data.GROW + Vector3.new(0, high, 0) end
	local lane = if mine < 3 then 7.2 else Data.LANDING -- between the machines, past the house on the roof
	if z < 13.5 then return spot(lane, 14) end
	if z < 25.5 then return spot(lane, 26.5) end
	if x < 11 then return if z > 28.5 then spot(-Data.LANDING, 26.5) else spot(Data.LANDING, 27) end
	return goal
end

function Data.text(value: number): string -- 12500 -> "12 500"
	local s = tostring(math.floor(value))
	local out = ""
	while #s > 3 do
		out = " " .. string.sub(s, -3) .. out
		s = string.sub(s, 1, -4)
	end
	return s .. out
end

function Data.origin(index: number): CFrame -- centre of a base, looking at the arena
	local angle = (index - 0.5) / Data.BASES * 2 * math.pi
	local at = Vector3.new(math.sin(angle) * Data.RING, 0.5, -math.cos(angle) * Data.RING)
	return CFrame.lookAlong(at, (at * Vector3.new(-1, 0, -1)).Unit)
end

return Data
