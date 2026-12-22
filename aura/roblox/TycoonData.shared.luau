-- The tycoon: what can be built, what it costs, what it gives. x/z are studs inside the base: -z is the entrance, +z the back wall.
local Data = {}

export type Item = { id: string, name: string, price: number, needs: string?, income: number?, unlock: string?, double: boolean?, x: number, z: number, pad: { number } }

Data.BASES = 8
Data.RING = 135 -- distance of the bases from the arena
Data.SIZE = 60
Data.COLLECT = { 0, 8 } -- pad in front of the vault
Data.VAULT = { 0, 16 }
Data.BELT = 16 -- z of the conveyor

Data.ITEMS = {
	{ id = "gen1", name = "Источник силы", price = 0, income = 2, x = -11, z = 24, pad = { -11, 9 } },
	{ id = "gen2", name = "Источник силы II", price = 40, needs = "gen1", income = 3, x = 11, z = 24, pad = { 11, 9 } },
	{ id = "wave", name = "Способность ВОЛНА", price = 100, needs = "gen2", unlock = "wave", x = -21, z = 2, pad = { -11, 0 } },
	{ id = "walls", name = "Стены", price = 150, needs = "gen2", x = 0, z = 0, pad = { -9, -20 } },
	{ id = "gen3", name = "Источник силы III", price = 220, needs = "wave", income = 7, x = -22, z = 24, pad = { -22, 11 } },
	{ id = "gate", name = "Врата", price = 500, needs = "walls", x = 0, z = -29, pad = { 9, -20 } },
	{ id = "rain", name = "Способность ДОЖДЬ", price = 600, needs = "gen3", unlock = "rain", x = 21, z = 2, pad = { 11, 0 } },
	{ id = "gen4", name = "Источник силы IV", price = 1200, needs = "rain", income = 16, x = 22, z = 24, pad = { 22, 11 } },
	{ id = "towers", name = "Башни", price = 2500, needs = "gate", x = 0, z = 0, pad = { -9, -20 } },
	{ id = "skill", name = "НАВЫК героя", price = 3000, needs = "gen4", unlock = "skill", x = -21, z = -14, pad = { -11, -12 } },
	{ id = "gen5", name = "Великий источник", price = 6000, needs = "skill", income = 40, x = 0, z = 24, pad = { 0, 0 } },
	{ id = "ult", name = "УЛЬТА героя", price = 12000, needs = "gen5", unlock = "ult", x = 21, z = -14, pad = { 11, -12 } },
	{ id = "heart", name = "Сердце базы: доход x2", price = 25000, needs = "ult", double = true, x = 0, z = -8, pad = { 0, -18 } },
} :: { Item }

Data.byId = {} :: { [string]: Item }
for _, item in Data.ITEMS do Data.byId[item.id] = item end

function Data.income(owned: { [string]: boolean }): number -- coins per second
	local sum, times = 0, 1
	for _, item in Data.ITEMS do
		if owned[item.id] then
			sum += item.income or 0
			if item.double then times = 2 end
		end
	end
	return sum * times
end

function Data.reward(income: number): number -- for beating an enemy: grows with the base, so fighting is always worth it
	return 20 + income * 5
end

Data.SHARDS = 3 -- shards of the boss that open the lightning character
function Data.bossReward(income: number, again: boolean): number -- `again`: the character is already open, so more coins instead of a shard
	return math.floor((300 + income * 25) * (if again then 1.5 else 1))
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
