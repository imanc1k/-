-- The lord of the eclipse: when he comes, how strong he is, how he moves and strikes. Read by the server, by the client and by the tests.
-- Distances inside a pose are parts of his size: the ground is y = 0, he looks along -Z.
local Data = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

Data.NAME = "Владыка Затмения"
Data.HOME = V(0, 0, 0) -- floor in the middle of the arena
Data.FACE = V(0, 0, 1) -- where he looks when he climbs out; behind him hangs the eclipse
Data.SIZE = 8.6 -- the horns are about 36 studs high
Data.ROAM = 20 -- he never leaves the middle further than this
Data.FIELD = 64 -- whoever is this near to the middle fights
Data.BODY = 7 -- radius of the legs
Data.HEALTH, Data.MORE = 2600, 1300 -- alone, and for every further player in the arena
Data.FIRST, Data.AGAIN, Data.STAY = 540, 900, 270 -- seconds until the first eclipse, between two, and how long it lasts
Data.LONELY = 60 -- goes away earlier when nobody was in the arena for so long
Data.WARNING = 9
Data.RAGE = 0.42 -- below this part of his health he is faster and the sky opens wider
Data.SPEED, Data.FAST = 7, 11 -- walking, studs per second
Data.ENTER, Data.FALL, Data.SINK, Data.ROAR = 11.6, 5.4, 4.6, 2.3
Data.GONE = 4.1 -- seconds after his defeat when the eclipse has swallowed him and bursts
Data.DARK = 0.75 -- the moment of the entrance when the map changes
Data.SKY = V(0, math.sin(math.rad(27)), -math.cos(math.rad(27))) -- where the eclipse hangs

Data.ATTACKS = { -- `wind` is the time to get out of the way, `hit` the entry in CombatMoves.kits.boss
	smash = { time = 3, wind = 1.25, ahead = 14, radius = 12.5, hit = 5 },
	stomp = { time = 2.7, wind = 1, speed = 27, from = 7, to = 56, thick = 2.4, high = 3.4, hit = 6 },
	laser = { time = 4.9, wind = 1.3, sweep = 2.7, half = 50, width = 5.5, near = 13, range = 56, hit = 7 },
	meteors = { time = 4.9, wind = 1.2, rounds = 5, every = 0.6, radius = 6.5, hit = 8 },
	hole = { time = 5.6, wind = 1.7, pull = 2.9, ahead = 22, reach = 44, force = 9.5, radius = 14, hit = 9 },
	thorns = { time = 3, wind = 0.95, speed = 52, length = 54, width = 4.2, most = 3, hit = 10 },
}
function Data.laserAngle(t: number, side: number): number -- where the ray points, in degrees; t from 0 to 1
	return side * Data.ATTACKS.laser.half * (2 * t - 1)
end
function Data.laserSpot(body: CFrame, t: number, side: number, far: number): Vector3 -- where it meets the floor: an arc through the place of the target
	return body * A(0, math.rad(-Data.laserAngle(t, side)), 0) * V(0, 0, -far)
end

type Key = { any } -- time, value, ease: s smooth, i speeds up, o slows down
local function track(keys: { Key }, t: number): any
	if t <= keys[1][1] then return keys[1][2] end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t < b[1] then
			local x = (t - a[1]) / (b[1] - a[1])
			local e = b[3] or "s"
			x = if e == "i" then x ^ 2.2 elseif e == "o" then 1 - (1 - x) ^ 2.6 else x * x * (3 - 2 * x)
			return a[2] + (b[2] - a[2]) * x
		end
	end
	return keys[#keys][2]
end
Data.track = track

-- Poses. y, z: how far the hips are moved; lean, twist, tilt: of the hips; nod, look: of the head; R, L: where the wrists are; RF, LF: the feet;
-- bend: how far the hands are bent; glow: light in the cracks; shake: trembling; size: he shrinks when the eclipse swallows him.
local HAND, FOOT = V(1.62, 1.3, -0.4), V(0.46, 0, 0)
local function m(p: Vector3): Vector3 return V(-p.X, p.Y, p.Z) end
local REST = { y = 0, z = 0, lean = 7, twist = 0, tilt = 0, nod = 4, look = 0, R = HAND, L = m(HAND), RF = FOOT, LF = m(FOOT), bend = 12, glow = 1, shake = 0, size = 1 }
Data.REST = REST
local WIDE, HIGH, EDGE = V(2.15, 2.35, -0.55), V(1.3, 4.3, -0.35), V(1.5, 0.16, -0.85)
Data.CLIPS = {
	enter = { -- two hands on the edge of the rift, then he pulls himself out and stands up
		y = { { 3.3, -4.7 }, { 4.7, -4.1 }, { 5.9, -2.7, "o" }, { 6.3, -2.85 }, { 7.3, -1.35, "o" }, { 7.7, -1.4 }, { 8.6, 0.1, "o" }, { 9, 0 } },
		z = { { 3.3, 0 }, { 5.9, 0.1 }, { 7.7, -0.25 }, { 8.8, 0 } },
		lean = { { 3.3, 20 }, { 5.9, 28 }, { 7.3, 40 }, { 8.6, 8, "o" }, { 9.2, 14 }, { 9.55, -20, "o" }, { 10.9, -16 }, { 11.5, 7 } },
		twist = { { 5, 0 }, { 5.9, -12 }, { 6.8, 10 }, { 8, 0 } },
		nod = { { 4.6, 25 }, { 5.8, -28 }, { 7.3, -38 }, { 8.6, 0 }, { 9.2, 22 }, { 9.55, -34, "o" }, { 10.9, -30 }, { 11.5, 4 } },
		R = { { 3.5, V(0.9, -2.4, -0.6) }, { 3.75, V(1.2, 1.7, -0.9), "o" }, { 4.05, EDGE, "i" }, { 7.5, EDGE }, { 8.4, HAND }, { 9.2, V(1.2, 1.5, -0.9) }, { 9.55, WIDE, "o" }, { 10.9, WIDE }, { 11.5, HAND } },
		L = { { 4.25, V(-0.9, -2.4, -0.6) }, { 4.5, V(-1.2, 1.7, -0.9), "o" }, { 4.8, m(EDGE), "i" }, { 7.6, m(EDGE) }, { 8.5, m(HAND) }, { 9.2, V(-1.2, 1.5, -0.9) }, { 9.55, m(WIDE), "o" }, { 10.9, m(WIDE) }, { 11.5, m(HAND) } },
		RF = { { 6.6, V(0.4, -3, 0.1) }, { 7.2, V(0.7, 0.5, -0.7), "o" }, { 7.5, V(0.6, 0, -0.5), "i" }, { 8.7, FOOT } },
		LF = { { 7.6, V(-0.4, -2.4, 0.2) }, { 8.1, V(-0.55, 0.3, -0.1), "o" }, { 8.4, m(FOOT), "i" } },
		glow = { { 5, 0.7 }, { 9.2, 1 }, { 9.55, 3, "o" }, { 10.9, 2.2 }, { 11.5, 1 } },
		shake = { { 9.4, 0 }, { 9.6, 1 }, { 10.8, 0.8 }, { 11.2, 0 } },
	},
	smash = { -- both fists over the head, then down like a hammer
		y = { { 0, 0 }, { 0.8, 0.12, "o" }, { 1.25, -0.72, "i" }, { 1.9, -0.68 }, { 2.8, 0 } },
		lean = { { 0, 7 }, { 0.8, -20, "o" }, { 1.25, 48, "i" }, { 1.9, 46 }, { 2.8, 7 } },
		nod = { { 0, 4 }, { 0.8, -8, "o" }, { 1.25, -26, "i" }, { 1.9, -24 }, { 2.8, 4 } },
		R = { { 0, HAND }, { 0.75, V(0.5, 4.35, 0.45), "o" }, { 0.95, V(0.5, 4.35, 0.4) }, { 1.25, V(0.46, 0.45, -1.5), "i" }, { 1.9, V(0.46, 0.45, -1.5) }, { 2.8, HAND } },
		L = { { 0, m(HAND) }, { 0.75, V(-0.5, 4.35, 0.45), "o" }, { 0.95, V(-0.5, 4.35, 0.4) }, { 1.25, V(-0.46, 0.45, -1.5), "i" }, { 1.9, V(-0.46, 0.45, -1.5) }, { 2.8, m(HAND) } },
		RF = { { 0.9, FOOT }, { 1.25, V(0.62, 0, -0.25), "i" }, { 2.1, V(0.62, 0, -0.25) }, { 2.7, FOOT } },
		glow = { { 0, 1 }, { 0.8, 2.4 }, { 1.3, 3, "i" }, { 2.4, 1 } },
	},
	stomp = { -- one foot up, the floor sends out a ring
		y = { { 0, 0 }, { 0.65, 0.06, "o" }, { 1, -0.3, "i" }, { 1.6, -0.22 }, { 2.4, 0 } },
		lean = { { 0, 7 }, { 0.65, -8, "o" }, { 1, 20, "i" }, { 1.6, 17 }, { 2.4, 7 } },
		tilt = { { 0, 0 }, { 0.65, 11, "o" }, { 1, -5, "i" }, { 2.4, 0 } },
		nod = { { 0, 4 }, { 1, 12 }, { 2.4, 4 } },
		R = { { 0, HAND }, { 0.65, V(1.95, 2.7, 0.1), "o" }, { 1, V(1.75, 1.15, -0.7), "i" }, { 2.4, HAND } },
		L = { { 0, m(HAND) }, { 0.65, V(-1.9, 2.5, 0.2), "o" }, { 1, V(-1.8, 1.2, -0.5), "i" }, { 2.4, m(HAND) } },
		RF = { { 0, FOOT }, { 0.65, V(0.55, 1.15, -0.45), "o" }, { 1, V(0.55, 0, -0.4), "i" }, { 1.7, V(0.55, 0, -0.4) }, { 2.3, FOOT } },
		glow = { { 0, 1 }, { 1, 2.4, "i" }, { 2.2, 1 } },
	},
	laser = { -- draws breath, then a ray out of the mouth; the turn itself comes from laserAngle
		y = { { 0, 0 }, { 1, 0.05 }, { 1.3, -0.24, "i" }, { 4, -0.2 }, { 4.7, 0 } },
		lean = { { 0, 7 }, { 0.95, -18, "o" }, { 1.3, 24, "i" }, { 4, 22 }, { 4.7, 7 } },
		nod = { { 0, 4 }, { 0.95, -26, "o" }, { 1.3, 10, "i" }, { 4, 10 }, { 4.7, 4 } },
		R = { { 0, HAND }, { 0.95, V(1.95, 2.3, 0.5), "o" }, { 1.3, V(1.85, 1.25, 0.1), "i" }, { 4, V(1.85, 1.3, 0.1) }, { 4.7, HAND } },
		L = { { 0, m(HAND) }, { 0.95, V(-1.95, 2.3, 0.5), "o" }, { 1.3, V(-1.85, 1.25, 0.1), "i" }, { 4, V(-1.85, 1.3, 0.1) }, { 4.7, m(HAND) } },
		RF = { { 0.9, FOOT }, { 1.3, V(0.66, 0, -0.3) }, { 4, V(0.66, 0, -0.3) }, { 4.6, FOOT } },
		LF = { { 0.9, m(FOOT) }, { 1.3, V(-0.62, 0, 0.35) }, { 4, V(-0.62, 0, 0.35) }, { 4.6, m(FOOT) } },
		glow = { { 0, 1 }, { 1.25, 3, "i" }, { 4, 2.6 }, { 4.6, 1 } },
		shake = { { 1.1, 0 }, { 1.4, 0.8 }, { 3.9, 0.8 }, { 4.2, 0 } },
	},
	meteors = { -- both hands to the eclipse, it answers
		y = { { 0, 0 }, { 0.8, 0.06, "o" }, { 4, 0.03 }, { 4.8, 0 } },
		lean = { { 0, 7 }, { 0.8, -14, "o" }, { 4, -12 }, { 4.8, 7 } },
		nod = { { 0, 4 }, { 0.8, -34, "o" }, { 4, -30 }, { 4.8, 4 } },
		R = { { 0, HAND }, { 0.35, V(1.5, 1.1, -0.7) }, { 0.85, HIGH, "o" }, { 4, V(1.45, 4.2, -0.3) }, { 4.8, HAND } },
		L = { { 0, m(HAND) }, { 0.35, V(-1.5, 1.1, -0.7) }, { 0.85, m(HIGH), "o" }, { 4, V(-1.45, 4.2, -0.3) }, { 4.8, m(HAND) } },
		glow = { { 0, 1 }, { 0.9, 2.6 }, { 4, 2.2 }, { 4.7, 1 } },
		shake = { { 0.6, 0 }, { 1, 0.6 }, { 3.9, 0.6 }, { 4.3, 0 } },
	},
	hole = { -- a black hole between the palms, he throws it, pulls everybody in and claps it shut
		y = { { 0, 0 }, { 1, 0.03 }, { 1.7, -0.2, "i" }, { 4.3, -0.16 }, { 4.62, -0.3, "i" }, { 5.5, 0 } },
		lean = { { 0, 7 }, { 1, -10, "o" }, { 1.7, 22, "i" }, { 2.2, 6 }, { 4.3, -4 }, { 4.62, 26, "i" }, { 5.5, 7 } },
		nod = { { 0, 4 }, { 1, 14 }, { 1.7, 6 }, { 4.3, 6 }, { 5.5, 4 } },
		R = { { 0, HAND }, { 0.8, V(0.62, 2.7, -1.15), "o" }, { 1.35, V(0.8, 2.85, -0.95) }, { 1.7, V(0.7, 2, -1.75), "i" }, { 2.3, V(1.95, 2.3, -0.9), "o" }, { 4.3, V(2.05, 2.5, -0.7) }, { 4.62, V(0.22, 2.1, -1.55), "i" }, { 5, V(0.3, 2, -1.45) }, { 5.55, HAND } },
		L = { { 0, m(HAND) }, { 0.8, V(-0.62, 2.7, -1.15), "o" }, { 1.35, V(-0.8, 2.85, -0.95) }, { 1.7, V(-0.7, 2, -1.75), "i" }, { 2.3, V(-1.95, 2.3, -0.9), "o" }, { 4.3, V(-2.05, 2.5, -0.7) }, { 4.62, V(-0.22, 2.1, -1.55), "i" }, { 5, V(-0.3, 2, -1.45) }, { 5.55, m(HAND) } },
		glow = { { 0, 1 }, { 1.3, 2.4 }, { 4.3, 2 }, { 4.65, 3.4, "i" }, { 5.4, 1 } },
		shake = { { 1.9, 0 }, { 2.3, 0.5 }, { 4.3, 0.9 }, { 4.7, 0 } },
	},
	thorns = { -- digs one hand into the floor and tears it up
		y = { { 0, 0 }, { 0.55, -0.62, "i" }, { 0.75, -0.6 }, { 1.05, 0.08, "o" }, { 2.6, 0 } },
		lean = { { 0, 7 }, { 0.55, 40, "i" }, { 0.75, 40 }, { 1.05, -12, "o" }, { 1.8, -8 }, { 2.6, 7 } },
		twist = { { 0, 0 }, { 0.55, 18 }, { 1.05, -24, "o" }, { 2.6, 0 } },
		nod = { { 0, 4 }, { 0.55, -20 }, { 1.05, 0 }, { 2.6, 4 } },
		R = { { 0, HAND }, { 0.3, V(1.7, 2.4, -0.2), "o" }, { 0.55, V(1.05, 0.42, -1.2), "i" }, { 0.75, V(1.05, 0.42, -1.2) }, { 1.05, V(1.15, 4.1, -0.9), "o" }, { 1.7, V(1.3, 4, -0.5) }, { 2.6, HAND } },
		L = { { 0, m(HAND) }, { 0.55, V(-1.7, 1.5, 0.5) }, { 1.05, V(-1.8, 1.5, 0.1) }, { 2.6, m(HAND) } },
		RF = { { 0.2, FOOT }, { 0.55, V(0.6, 0, -0.35) }, { 1.8, V(0.6, 0, -0.35) }, { 2.4, FOOT } },
		glow = { { 0, 1 }, { 0.7, 2 }, { 1.05, 3, "o" }, { 2.4, 1 } },
	},
	roar = { -- he has had enough
		lean = { { 0, 7 }, { 0.35, 22 }, { 0.7, -20, "o" }, { 1.8, -16 }, { 2.3, 7 } },
		nod = { { 0, 4 }, { 0.35, 24 }, { 0.7, -34, "o" }, { 1.8, -30 }, { 2.3, 4 } },
		R = { { 0, HAND }, { 0.35, V(1.1, 1.4, -0.9) }, { 0.7, WIDE, "o" }, { 1.8, WIDE }, { 2.3, HAND } },
		L = { { 0, m(HAND) }, { 0.35, V(-1.1, 1.4, -0.9) }, { 0.7, m(WIDE), "o" }, { 1.8, m(WIDE) }, { 2.3, m(HAND) } },
		glow = { { 0, 1 }, { 0.4, 0.4 }, { 0.75, 3.4, "o" }, { 1.8, 2.4 }, { 2.3, 1 } },
		shake = { { 0.5, 0 }, { 0.75, 1 }, { 1.7, 0.8 }, { 2.1, 0 } },
	},
	fall = { -- beaten: down on one knee, light breaks out of the cracks, the eclipse swallows him
		y = { { 0, 0 }, { 0.3, 0.03 }, { 1, -0.86, "i" }, { 1.3, -0.8 }, { 2.7, -0.82 }, { 3.4, -0.3 }, { 4, 0.9, "i" } },
		lean = { { 0, 7 }, { 0.3, -12, "o" }, { 1, 34, "i" }, { 2.5, 28 }, { 3.2, -18 }, { 4, -24 } },
		tilt = { { 0.3, 0 }, { 1, 7 }, { 2.6, 4 }, { 3.4, 0 } },
		nod = { { 0, 4 }, { 0.3, -14 }, { 1, 30, "i" }, { 2.4, 24 }, { 3.2, -36 }, { 4, -40 } },
		R = { { 0, HAND }, { 0.35, V(1.7, 2.6, -0.4), "o" }, { 1, V(1.15, 0.3, -1.05), "i" }, { 2.6, V(1.15, 0.3, -1.05) }, { 3.3, V(1.9, 2.6, 0.1) } },
		L = { { 0, m(HAND) }, { 0.35, V(-1.8, 2.2, -0.2), "o" }, { 1, V(-1, 1.05, -0.7), "i" }, { 2.6, V(-1, 1.05, -0.7) }, { 3.3, V(-1.9, 2.6, 0.1) } },
		RF = { { 0.4, FOOT }, { 0.95, V(0.5, 0.04, 0.8), "i" }, { 2.8, V(0.5, 0.04, 0.8) }, { 3.6, V(0.4, 0.1, 0.2) }, { 4, V(0.35, 0.9, 0.2), "i" } },
		LF = { { 0.4, m(FOOT) }, { 0.95, V(-0.5, 0, -0.35), "i" }, { 2.8, V(-0.5, 0, -0.35) }, { 3.6, V(-0.4, 0.1, 0.1) }, { 4, V(-0.35, 0.9, 0.2), "i" } },
		glow = { { 0, 2 }, { 1, 0.4 }, { 1.6, 0.6 }, { 3.9, 5, "i" } },
		shake = { { 1.4, 0 }, { 3.2, 1.2 }, { 4, 1.6 } },
		size = { { 3.5, 1 }, { 4.05, 0.02, "i" } },
	},
	sink = { -- nobody beat him in time: he spreads his arms and goes back down
		y = { { 0, 0 }, { 0.9, 0.05 }, { 1.5, -0.2 }, { 4.2, -4.8, "i" } },
		lean = { { 0, 7 }, { 0.8, -16, "o" }, { 4, -6 } },
		nod = { { 0, 4 }, { 0.8, -20, "o" }, { 2.4, -8 }, { 4, 20 } },
		R = { { 0, HAND }, { 0.8, WIDE, "o" }, { 2.4, V(1.7, 3, -0.4) }, { 4.2, V(1.2, -1.2, -0.3), "i" } },
		L = { { 0, m(HAND) }, { 0.8, m(WIDE), "o" }, { 2.4, V(-1.7, 3, -0.4) }, { 4.2, V(-1.2, -1.2, -0.3), "i" } },
		RF = { { 1.4, FOOT }, { 4.2, V(0.4, -4.8, 0), "i" } },
		LF = { { 1.4, m(FOOT) }, { 4.2, V(-0.4, -4.8, 0), "i" } },
		glow = { { 0, 1 }, { 0.8, 2.6, "o" }, { 3.6, 1 } },
		shake = { { 0.4, 0 }, { 0.8, 0.8 }, { 2.2, 0.4 }, { 3, 0 } },
	},
} :: { [string]: { [string]: { Key } } }
Data.LENGTH = { enter = Data.ENTER, roar = Data.ROAR, fall = Data.FALL, sink = Data.SINK } :: { [string]: number }
for name, a in Data.ATTACKS do Data.LENGTH[name] = a.time end

-- The film of the entrance, in studs from the middle of the arena: the sky, the rift, the giant against the eclipse. --------------------------------
Data.CAMERA = {
	{ 0, V(0, 10, 70) }, { 3.1, V(0, 7, 62) }, { 3.101, V(-19, 3.6, 31) }, { 6.1, V(-13, 4.4, 33) }, { 6.101, V(20, 3, 39) }, { 8.7, V(11, 3, 50) }, { 8.701, V(3, 3.4, 58) }, { 9.5, V(3, 3.4, 58) }, { 11.6, V(0, 4, 51) },
}
Data.LOOK = {
	{ 0, V(0, 52, -60) }, { 1.9, V(0, 48, -60) }, { 3.1, V(0, 12, -10) }, { 3.101, V(0, 4, 3) }, { 4.8, V(0, 5, 2) }, { 6.1, V(0, 10, 0) }, { 6.101, V(0, 11, 0) }, { 8.7, V(0, 21, 0) }, { 8.701, V(0, 23, 0) }, { 11.6, V(0, 24, 0) },
}
Data.FOV = { { 0, 66 }, { 0.75, 62 }, { 0.95, 74, "o" }, { 3.1, 60 }, { 3.101, 54 }, { 6.1, 56 }, { 6.101, 62 }, { 8.7, 62 }, { 8.701, 56 }, { 9.4, 54 }, { 9.7, 64, "o" }, { 11.6, 56 } }

-- Skeleton ------------------------------------------------------------------------------------------------------
local UPPER, LOWER, THIGH, SHIN = 0.84, 0.9, 0.8, 0.93
local HIPS = 1.72 -- height of the hips above the ground
local NECK, SHOULDER, HIP = V(0, 1.5, -0.3), V(0.92, 1.14, -0.02), V(0.27, -0.12, 0)
Data.BONES = { "Torso", "Head", "ArmR", "ArmL", "ForearmR", "ForearmL", "HandR", "HandL", "ThighR", "ThighL", "ShinR", "ShinL" }

local function hanging(at: Vector3, down: Vector3, front: Vector3): CFrame -- a limb that points along `down` and looks along `front`
	local top = -down
	local look = front - top * front:Dot(top)
	look = if look.Magnitude > 1e-3 then look.Unit else (Vector3.xAxis:Cross(top)).Unit
	return CFrame.fromMatrix(at, look:Cross(top), top, -look)
end
-- Two bones that reach for `goal`; the joint between them goes towards `bend`. `front` 1: it bends like a knee, -1: like an elbow.
local function reach(joint: Vector3, upper: number, lower: number, goal: Vector3, bend: Vector3, front: number): (CFrame, CFrame, Vector3)
	local way = goal - joint
	local far = math.clamp(way.Magnitude, math.abs(upper - lower) + 0.08, (upper + lower) * 0.998)
	local dir = if way.Magnitude > 1e-3 then way.Unit else -Vector3.yAxis
	local side = bend - dir * bend:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local cosine = math.clamp((upper * upper + far * far - lower * lower) / (2 * upper * far), -1, 1)
	local first = dir * cosine + side * math.sqrt(1 - cosine * cosine)
	local middle = joint + first * upper
	local second = (joint + dir * far - middle).Unit
	return hanging(joint, first, side * front), hanging(middle, second, side * front), middle + second * lower
end

-- Where every bone is, relative to the ground under him, in parts of his size. walk: 0..1, step: phase of the stride (1 = two steps), aim: turn of the ray in degrees.
function Data.pose(name: string?, time: number, life: number, walk: number, step: number, aim: number): ({ [string]: CFrame }, { [string]: any })
	local clip = (name and Data.CLIPS[name]) or {}
	local c: { [string]: any } = {}
	for key, rest in REST do c[key] = if clip[key] then track(clip[key], time) else rest end
	local s = math.sin
	local breath = s(life * 1.7)
	local tremble = c.shake * s(life * 47)
	local calm = if name then 0.35 else 1
	-- the stride: a foot stands and slides back under him, then swings forward
	local function foot(goal: Vector3, phase: number): Vector3
		if walk <= 0.01 then return goal end
		local q, long = (step + phase) % 1, 0.5 * walk
		if q < 0.6 then return goal + V(0, 0, long * (2 * q / 0.6 - 1)) end
		local k = (q - 0.6) / 0.4
		return goal + V(0, 0.42 * walk * s(k * math.pi), long * (1 - 2 * k * k * (3 - 2 * k)))
	end
	local beat = step * 4 * math.pi
	local y = c.y + 0.025 * breath * calm - 0.07 * walk * (0.5 + 0.5 * math.cos(beat))
	local hips = C(0, HIPS + y, -c.z) * A(math.rad(-(c.lean + 1.2 * breath * calm + 3 * walk + 1.2 * tremble)), math.rad(-(c.twist + aim * 0.4)) + 0.12 * walk * s(step * 2 * math.pi), math.rad(c.tilt) + 0.05 * walk * s(step * 2 * math.pi))
	local out: { [string]: CFrame } = { Torso = hips }
	out.Head = hips * C(NECK) * A(0, math.rad(-(c.look + aim * 0.55)) + 0.05 * s(life * 0.7) * calm, 0) * A(math.rad(-(c.nod - 0.6 * (c.lean - 7) * (if name then 0 else 1) + 2 * tremble)) + 0.02 * s(life * 1.7 - 1), 0, 0)
	for n, side in { R = 1, L = -1 } do
		local wrist = c[n] + V(0, 0.03 * s(life * 1.7 - 0.6 + side * 0.4) * calm, 0) + V(0, 0.05 * walk, 0.5 * walk * s(step * 2 * math.pi) * side) + V(0.02, 0.03, 0.02) * tremble
		local shoulder = hips * V(SHOULDER.X * side, SHOULDER.Y, SHOULDER.Z)
		local arm, fore, hand = reach(shoulder, UPPER, LOWER, wrist, V(0.75 * side, -0.35, 0.8), -1)
		out["Arm" .. n], out["Forearm" .. n] = arm, fore
		out["Hand" .. n] = C(hand) * fore.Rotation * A(math.rad(c.bend), 0, 0)
		local goal = foot(c[n .. "F"], if side > 0 then 0 else 0.5)
		local thigh, shin = reach(hips * V(HIP.X * side, HIP.Y, HIP.Z), THIGH, SHIN, goal, V(0.28 * side, 0.1, -1), 1)
		out["Thigh" .. n], out["Shin" .. n] = thigh, shin
	end
	return out, c
end
-- The mouth in the frame of the head.
Data.MOUTH = V(0, 0.02, -0.62)

return Data
