-- The shards of the eclipse: the currency of the bosses. Everybody who has struck a boss gets some when it falls; they are never sold for Robux.
-- How many somebody has: attribute `Shards` of the player, `shards` in the save (TycoonServer).
-- To give or take them from another server script: ServerStorage.TycoonShards:Invoke(player, change) -> true, or false when he has too few or his save has not come yet.
local Shards = {}

Shards.MOST = 1e6 -- more nobody can have
-- pay: for everybody who has struck it, best: on top for the one who has done the most damage. A boss says with its attribute `Worth` which line is his.
Shards.BOSS = {
	dragon = { pay = 5, best = 2 },
	eclipse = { pay = 15, best = 5 },
} :: { [string]: { pay: number, best: number } }

-- damage: how much each of them has done. Gives back how much each of them gets.
function Shards.share(worth: string, damage: { [any]: number }): { [any]: number }
	local line = Shards.BOSS[worth]
	local out: { [any]: number } = {}
	if not line then return out end
	local first: any, most, several = nil, 0, false
	for who, sum in damage do
		if sum <= 0 then continue end
		several = first ~= nil
		out[who] = line.pay
		if sum > most then first, most = who, sum end
	end
	if first and several then out[first] += line.best end -- alone there is nobody to be better than
	return out
end

return Shards
