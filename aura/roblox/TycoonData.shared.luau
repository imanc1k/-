-- The tycoon: what can be built, what it costs, what it gives. x/z are studs inside the base: -z is the entrance, +z the back wall.
local Data = {}

export type Item = { id: string, name: string, price: number, needs: string?, income: number?, unlock: string?, times: number?, x: number, z: number, pad: { number } }

Data.BASES = 8
Data.RING = 135 -- distance of the bases from the arena
Data.SIZE = 60
Data.COLLECT = { 0, 8 } -- pad in front of the vault
Data.VAULT = { 0, 16 }
Data.BELT = 16 -- z of the conveyor

-- Prices follow the simulation in tests/balance.luau: the first power after a minute, all six after about an hour and a half, everything after an evening or two.
-- The ids are in the saves: never rename them.
Data.ITEMS = {
	{ id = "gen1", name = "Источник силы", price = 0, income = 2, x = -11, z = 24, pad = { -11, 9 } },
	{ id = "gen2", name = "Источник силы II", price = 60, needs = "gen1", income = 3, x = 11, z = 24, pad = { 11, 9 } },
	{ id = "wave", name = "1-я способность", price = 180, needs = "gen2", unlock = "wave", x = -21, z = 2, pad = { -11, 0 } },
	{ id = "walls", name = "Стены", price = 400, needs = "gen2", income = 1, x = 0, z = 0, pad = { -8, -20 } },
	{ id = "gen3", name = "Источник силы III", price = 600, needs = "wave", income = 6, x = -22, z = 24, pad = { -22, 11 } },
	{ id = "gate", name = "Врата", price = 1500, needs = "walls", income = 3, x = 0, z = -29, pad = { 8, -20 } },
	{ id = "rain", name = "2-я способность", price = 2000, needs = "gen3", unlock = "rain", x = 21, z = 2, pad = { 11, 0 } },
	{ id = "gen4", name = "Источник силы IV", price = 4000, needs = "rain", income = 14, x = 22, z = 24, pad = { 22, 11 } },
	{ id = "towers", name = "Башни", price = 7500, needs = "gate", income = 8, x = 0, z = 0, pad = { -8, -20 } },
	{ id = "skill", name = "3-я способность", price = 10000, needs = "gen4", unlock = "skill", x = -21, z = -10.5, pad = { -11, -8 } },
	{ id = "boost", name = "Ускоритель: доход x1,5", price = 18000, needs = "skill", times = 1.5, x = 0, z = 16, pad = { 0, 0 } },
	{ id = "four", name = "4-я способность", price = 30000, needs = "boost", unlock = "four", x = 21, z = -10.5, pad = { 11, -8 } },
	{ id = "gen5", name = "Великий источник", price = 48000, needs = "four", income = 40, x = 0, z = 24, pad = { 0, 0 } },
	{ id = "five", name = "5-я способность", price = 80000, needs = "gen5", unlock = "five", x = -17.5, z = -22.5, pad = { -9.5, -14 } },
	{ id = "ult", name = "УЛЬТА", price = 110000, needs = "five", unlock = "ult", x = 17.5, z = -22.5, pad = { 9.5, -14 } },
	{ id = "heart", name = "Сердце базы: доход x2", price = 280000, needs = "ult", times = 2, x = 0, z = -8, pad = { 0, -18 } },
} :: { Item }

Data.byId = {} :: { [string]: Item }
for _, item in Data.ITEMS do Data.byId[item.id] = item end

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
