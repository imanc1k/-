-- Rebirth: whoever has built his whole base may begin it anew at the altar on the roof. He keeps his heroes, powers, costume, pets and shards, earns more for ever and gets a gift.
-- How often somebody has done it: attribute `Rebirths` of the player, `rebirths` in the save (TycoonServer). The gift he carries: `Set_gift`, a number of Rebirth.GIFTS.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Rebirth = {}

Rebirth.MOST = 10
Rebirth.MORE = 0.5 -- of the income, each time
Rebirth.ALTAR = { 0, 26 * Data.GROW, 4 } -- x, z, storey: where the pads of the pagoda were
Rebirth.KEY = "V"

-- One button for all heroes, one gift at a time; the settings change it. CombatServer (Gifts) does what they say, GiftFX draws them.
export type Gift = { id: string, name: string, about: string, cooldown: number, time: number?, hold: number?, range: number?, part: number? }
Rebirth.GIFTS = {
	{ id = "shield", name = "ЩИТ", about = "3 секунды принимает удары на себя", cooldown = 22, time = 3, hold = 40 }, -- hold: so much damage
	{ id = "blink", name = "МИГ", about = "Мгновенный прыжок туда, куда ты идёшь", cooldown = 14, range = 26 },
	{ id = "heal", name = "ЛЕЧЕНИЕ", about = "Сразу возвращает треть здоровья", cooldown = 30, part = 0.33 },
} :: { Gift }

function Rebirth.times(count: number?): number return 1 + Rebirth.MORE * math.clamp(count or 0, 0, Rebirth.MOST) end -- the income
function Rebirth.gift(count: number?, wanted: any): number? -- the number of the gift he carries, nil: he has none yet
	local most = math.min(count or 0, #Rebirth.GIFTS)
	if most < 1 then return nil end
	return if type(wanted) == "number" and wanted % 1 == 0 and wanted >= 1 and wanted <= most then wanted else most
end
function Rebirth.whole(owned: { [string]: boolean }): boolean -- nothing is left to build
	for _, item in Data.ITEMS do if not owned[item.id] then return false end end
	return true
end
function Rebirth.price(item: any, count: number?): number -- what he already knows he does not pay for again: his powers and the costume
	return if (count or 0) > 0 and (item.unlock or item.id == "suit") then 0 else item.price
end
function Rebirth.stars(count: number?): string -- in front of others
	local n = count or 0
	return if n <= 5 then string.rep("★", n) else `★ {n}`
end

return Rebirth
