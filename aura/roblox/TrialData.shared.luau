-- The first minutes of somebody who has never been here. First the trial: an island of his own, shadows to beat, every power and the ultimate of his element, once.
-- Then the powers go out, he wakes up on his empty base, and a row of small tasks leads him to everything there is to do.
-- TrialServer runs the trial, TycoonServer counts the tasks, TrialClient and TycoonClient show them.
local Data = {}

-- The trial
Data.FAR = 2400 -- the islands lie so far outside that nobody else sees or hears a fight there (CombatFX.unseen)
Data.SLOTS = 10
Data.HALF = 90 -- of the square of firm ground: the canyon of the earth hero needs one great part (CanyonFX)
Data.FENCE = 62 -- nobody walks further from the middle
Data.START = Vector3.new(0, 3.5, 30) -- here he stands and looks at -z
Data.FIRST = { Vector3.new(-9, 3.5, -4), Vector3.new(0, 3.5, -10), Vector3.new(9, 3.5, -4) }
Data.CROWD = { Vector3.new(-6, 3.5, -12), Vector3.new(0, 3.5, -9), Vector3.new(6, 3.5, -12), Vector3.new(-4, 3.5, -19), Vector3.new(4, 3.5, -19), Vector3.new(0, 3.5, -15) }
Data.POWERS, Data.ULT = 14, 25 -- seconds at most until the ultimate is ready, and until it is all over although he has not used it
Data.AFTER = 20 -- so long an ultimate and its film may take
Data.HEALTH, Data.SHADOW = 70, Color3.fromRGB(74, 50, 122) -- of a shadow
function Data.origin(slot: number): CFrame
	local angle = slot / Data.SLOTS * 2 * math.pi
	return CFrame.new(math.sin(angle) * Data.FAR, 0, -math.cos(angle) * Data.FAR)
end

-- The tasks. what: buy (item), collect, beat (how many), crate, hill. The place in the list is in the saves: new ones only at the end.
Data.TASKS = {
	{ what = "buy", item = "gen1", text = "Построй источник силы", coins = 30 },
	{ what = "collect", text = "Забери монеты из кассы", coins = 40 },
	{ what = "buy", item = "gen2", text = "Построй второй источник", coins = 60 },
	{ what = "buy", item = "wave", text = "Верни первую способность", coins = 40 },
	{ what = "beat", count = 2, text = "Победи теней у своих ворот", coins = 120 },
	{ what = "buy", item = "gen3", text = "Построй третий источник", coins = 80 },
	{ what = "crate", text = "Открой ящик с монетами", coins = 80 },
	{ what = "hill", text = "Захвати гору в центре", coins = 150 },
	{ what = "buy", item = "rain", text = "Верни вторую способность", coins = 150 },
}
Data.GATE = { Vector3.new(-5, 3.5, -64), Vector3.new(5, 3.5, -64) } -- the shadows in front of the own base (TycoonData.origin), outside the shield

return Data
