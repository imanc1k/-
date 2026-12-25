-- What there is to win outside the own base: the hill in the middle of the arena and the crates that fall from the sky. And the shield that keeps the others off a base.
-- Read by the server (HillServer, TycoonServer), by the client (HillClient) and by the tests.
local Data = {}

-- The hill: whoever stands alone in the ring takes it, then every second there brings coins. Who earns more at home earns more here too.
Data.RADIUS, Data.HIGH = 11, 16 -- of the ring, and how high above it somebody still counts
Data.TAKE = 3 -- seconds alone in the ring until it is his
Data.KEEP = 8 -- the king may leave it for so long
Data.LEAST = 10 -- coins in a second for a beginner
Data.SHARE, Data.ALONE = 0.5, 0.2 -- part of the income of his base that comes on top; without anybody else on the server it would be too easy
Data.CROWN = 2 -- so many rewards more for beating the king
function Data.hill(income: number, alone: boolean): number return math.floor(Data.LEAST + income * (if alone then Data.ALONE else Data.SHARE)) end

-- The crates
Data.FIRST, Data.EVERY = 25, { 30, 50 } -- seconds until the first one, and between two
Data.MOST = 5 -- lie about at the same time
Data.NEAR, Data.FAR = 48, 125 -- between the arena and the bases
Data.FALL, Data.LIFE = 1.8, 120 -- seconds on the way down, and until it vanishes
Data.REACH = 5.5
Data.GOLD, Data.RICH = 6, 4 -- every so many is a golden one, worth so many plain ones
Data.WORTH = { 60, 22 } -- coins for everybody, and seconds of the own income
function Data.crate(income: number, gold: boolean): number return math.floor((Data.WORTH[1] + income * Data.WORTH[2]) * (if gold then Data.RICH else 1)) end

-- The shield of a base: x, z and height inside the base (TycoonData). The owner walks through it, nobody else does.
Data.WALL = { x = 43.4, front = -44, back = 66.5, top = 135 }
Data.GUARD = { -8.4, -38 } -- the pad that opens and closes it, beside the way out; smaller than the others, or he would step on it whenever he leaves
Data.CALM = 5 -- seconds after the last blow, given or taken, until it covers its owner: nobody runs home in the middle of a fight
Data.OUT = Vector3.new(0, 3.5, -58) -- where a stranger finds himself again
function Data.inside(at: Vector3): boolean
	local w = Data.WALL
	return math.abs(at.X) < w.x and at.Z > w.front and at.Z < w.back and at.Y > -4 and at.Y < w.top
end

return Data
