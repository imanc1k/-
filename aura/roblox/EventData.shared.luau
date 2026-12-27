-- What happens for everybody on the server between the visits of the bosses: golden crates rain, coins count double, two teams fight.
-- Read by the server (EventServer, HillServer, TycoonServer), by the client (EventClient) and by the tests.
-- On workspace while one is on: Event (its kind; the bosses wait for it and it waits for them), EventLive (it has begun), EventEnds (time of the server when this part is over),
-- EventOver (only the result is shown any more), ScoreRed and ScoreBlue; on a player: EventSide ("Red" or "Blue").
local Data = {}
local rgb = Color3.fromRGB

Data.FIRST, Data.EVERY = 300, 720 -- seconds until the first one, and from one beginning to the next
Data.WARNING, Data.AFTER = 8, 6 -- seconds between the message and the beginning, and for the result
Data.CALM = 6 -- seconds after a boss has gone
Data.ORDER = { "rain", "double", "teams" } -- one after the other; whatever is not possible right now is left out
Data.list = {
	rain = { name = "ЗОЛОТОЙ ДОЖДЬ", hint = "С неба падают золотые ящики. Успей первым!", time = 80, main = rgb(255, 190, 50), deep = rgb(214, 104, 20), pale = rgb(255, 236, 160) },
	double = { name = "ДВОЙНЫЕ МОНЕТЫ", hint = "База, гора, ящики и победы дают вдвое больше", time = 120, main = rgb(72, 220, 130), deep = rgb(18, 140, 104), pale = rgb(214, 255, 190) },
	teams = { name = "БИТВА КОМАНД", hint = "Победа: 5 очков. Гора: очко в секунду", time = 120, main = rgb(196, 120, 255), deep = rgb(104, 52, 208), pale = rgb(240, 220, 255) },
}

-- The golden rain
Data.OVER = 50 -- seconds in which all of them come down
function Data.crates(players: number): number return math.min(4 + 2 * players, 14) end

-- Double coins
Data.FOLD = 2
function Data.fold(): number return if workspace:GetAttribute("Event") == "double" and workspace:GetAttribute("EventLive") then Data.FOLD else 1 end

-- The two teams. Nobody hurts his own team (CombatServer), and together they hold the hill (HillServer).
Data.LEAST = 2 -- players
Data.BEAT, Data.HOLD = 5, 1 -- points for a beaten enemy, and for every second with the king of the hill
Data.SIDES = {
	Red = { win = "КРАСНЫЕ ПОБЕДИЛИ!", yours = "Ты за красных", main = rgb(255, 74, 66), pale = rgb(255, 190, 176) },
	Blue = { win = "СИНИЕ ПОБЕДИЛИ!", yours = "Ты за синих", main = rgb(60, 140, 255), pale = rgb(180, 216, 255) },
}
Data.PRIZE = { 150, 90 } -- coins for everybody, and seconds of the own income
Data.PART = { win = 1, draw = 0.6, loss = 0.4 } -- only for those who fought or stood on the hill
function Data.prize(income: number, how: string): number return math.floor((Data.PRIZE[1] + income * Data.PRIZE[2]) * Data.PART[how]) end

function Data.plays(player: Player): boolean -- not the ones who still choose their element or are in their first fight on the island of the trial
	return player:GetAttribute("Hero") ~= nil and not player:GetAttribute("Trial") and not player:GetAttribute("Entering")
end

return Data
