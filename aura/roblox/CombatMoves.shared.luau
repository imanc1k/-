--!strict
-- Combo data shared by server and client. Plain numbers only, so tools outside Roblox can load it too.
-- Joint values are degrees {pitch, yaw, roll}; P is a body offset in studs.
-- Shoulder/hip pitch + is forward, elbow + and knee - bend the joint, body yaw + turns left, body pitch - leans forward.
type V = { number }
type Pose = { [string]: V }
type Key = { t: number, ease: string, pose: Pose }
type Move = { duration: number, impact: number, lock: number, damage: number, heavy: boolean?, push: number, lift: number, dash: number, limb: string, keys: { Key }, hits: { number }?, reach: { number }?, around: boolean?, steady: boolean? }

local SWAP = { RS = "LS", LS = "RS", RE = "LE", LE = "RE", RH = "LH", LH = "RH", RK = "LK", LK = "RK" }
local function mirror(keys: { Key }): { Key }
	local out = {}
	for _, key in keys do
		local pose: Pose = {}
		for joint, d in key.pose do
			pose[SWAP[joint] or joint] = if joint == "P" then { -d[1], d[2], d[3] } else { d[1], -d[2], -d[3] }
		end
		table.insert(out, { t = key.t, ease = key.ease, pose = pose })
	end
	return out
end

local cross: { Key } = {
	{ t = 0.14, ease = "out", pose = {
		Root = { -4, -32, 0 }, P = { 0, -0.2, 0.25 }, W = { 0, -28, 0 }, N = { 0, 50, 0 },
		RS = { -40, 0, 22 }, RE = { 125, 0, 0 }, LS = { 70, 20, 0 }, LE = { 85, 0, 0 },
		RH = { -12, 0, 8 }, RK = { -28, 0, 0 }, LH = { 32, 0, -6 }, LK = { -34, 0, 0 },
	} },
	{ t = 0.32, ease = "back", pose = {
		Root = { -14, 30, 0 }, P = { 0, -0.45, -0.7 }, W = { -6, 34, 0 }, N = { 12, -55, 0 },
		RS = { 104, -60, 0 }, RE = { 0, 0, 0 }, LS = { 20, 0, -20 }, LE = { 125, 0, 0 },
		RH = { -30, -10, 6 }, RK = { -18, 0, 0 }, LH = { 58, 0, -4 }, LK = { -52, 0, 0 },
	} },
	{ t = 0.62, ease = "linear", pose = {
		Root = { -15, 34, 0 }, P = { 0, -0.48, -0.78 }, W = { -7, 38, 0 }, N = { 12, -60, 0 },
		RS = { 102, -66, 0 }, RE = { 6, 0, 0 }, LS = { 16, 0, -22 }, LE = { 122, 0, 0 },
		RH = { -32, -10, 6 }, RK = { -18, 0, 0 }, LH = { 60, 0, -4 }, LK = { -54, 0, 0 },
	} },
}

local uppercut: { Key } = {
	{ t = 0.2, ease = "out", pose = {
		Root = { -22, -38, 0 }, P = { 0, -0.75, 0 }, W = { -14, -26, 0 }, N = { 22, 50, 0 },
		RS = { -25, 0, 18 }, RE = { 80, 0, 0 }, LS = { 65, 15, 0 }, LE = { 95, 0, 0 },
		RH = { 58, 0, 10 }, RK = { -88, 0, 0 }, LH = { 66, 0, -10 }, LK = { -84, 0, 0 },
	} },
	{ t = 0.4, ease = "back", pose = {
		Root = { 10, 28, 0 }, P = { 0, 0.9, -0.5 }, W = { 14, 26, 0 }, N = { 14, -40, 0 },
		RS = { 168, -30, 0 }, RE = { 18, 0, 0 }, LS = { -35, 0, -25 }, LE = { 60, 0, 0 },
		RH = { 72, 0, 0 }, RK = { -105, 0, 0 }, LH = { -14, 0, -4 }, LK = { -16, 0, 0 },
	} },
	{ t = 0.68, ease = "linear", pose = {
		Root = { 12, 34, 0 }, P = { 0, 0.75, -0.55 }, W = { 16, 30, 0 }, N = { 16, -46, 0 },
		RS = { 172, -34, 0 }, RE = { 14, 0, 0 }, LS = { -38, 0, -28 }, LE = { 55, 0, 0 },
		RH = { 62, 0, 0 }, RK = { -95, 0, 0 }, LH = { -16, 0, -4 }, LK = { -18, 0, 0 },
	} },
}

local spinKick: { Key } = { -- full turn, right leg lands forward
	{ t = 0.16, ease = "out", pose = {
		Root = { -10, -60, 0 }, P = { 0, -0.7, 0.2 }, W = { -8, -35, 0 }, N = { 5, 60, 0 },
		RS = { 20, 0, 45 }, RE = { 70, 0, 0 }, LS = { 60, 30, 0 }, LE = { 80, 0, 0 },
		RH = { 45, 0, 8 }, RK = { -75, 0, 0 }, LH = { 55, 0, -8 }, LK = { -75, 0, 0 },
	} },
	{ t = 0.31, ease = "linear", pose = {
		Root = { 0, 170, 0 }, P = { 0, 1.3, -0.4 }, W = { 0, 20, 0 }, N = { 0, 30, 0 },
		RS = { 30, 0, 70 }, RE = { 40, 0, 0 }, LS = { 30, 0, -70 }, LE = { 40, 0, 0 },
		RH = { 60, 0, 10 }, RK = { -100, 0, 0 }, LH = { 25, 0, -5 }, LK = { -55, 0, 0 },
	} },
	{ t = 0.42, ease = "back", pose = {
		Root = { 24, 368, -8 }, P = { 0, 1.1, -1 }, W = { 6, -18, 0 }, N = { -18, 6, 0 },
		RS = { -30, 0, 55 }, RE = { 20, 0, 0 }, LS = { 50, 0, -60 }, LE = { 45, 0, 0 },
		RH = { 102, 0, 4 }, RK = { 0, 0, 0 }, LH = { 0, 0, -6 }, LK = { -60, 0, 0 },
	} },
	{ t = 0.66, ease = "linear", pose = {
		Root = { 22, 378, -8 }, P = { 0, 0.8, -1.1 }, W = { 6, -14, 0 }, N = { -16, 0, 0 },
		RS = { -34, 0, 55 }, RE = { 20, 0, 0 }, LS = { 46, 0, -60 }, LE = { 45, 0, 0 },
		RH = { 96, 0, 4 }, RK = { -6, 0, 0 }, LH = { 4, 0, -6 }, LK = { -50, 0, 0 },
	} },
}

local palmBlast: { Key } = { -- gather energy at the hip, then thrust both palms forward
	{ t = 0.24, ease = "out", pose = {
		Root = { -6, -48, 0 }, P = { 0, -0.6, 0.35 }, W = { -8, -26, 0 }, N = { 8, 68, 0 },
		RS = { -22, 0, 14 }, RE = { 82, 0, 0 }, LS = { 42, -38, 0 }, LE = { 78, 0, 0 },
		RH = { 30, 0, 14 }, RK = { -62, 0, 0 }, LH = { 48, 0, -10 }, LK = { -58, 0, 0 },
	} },
	{ t = 0.36, ease = "linear", pose = {
		Root = { -8, -56, 0 }, P = { 0, -0.72, 0.45 }, W = { -10, -30, 0 }, N = { 8, 80, 0 },
		RS = { -30, 0, 14 }, RE = { 88, 0, 0 }, LS = { 38, -44, 0 }, LE = { 84, 0, 0 },
		RH = { 34, 0, 14 }, RK = { -70, 0, 0 }, LH = { 54, 0, -10 }, LK = { -66, 0, 0 },
	} },
	{ t = 0.43, ease = "back", pose = {
		Root = { -16, 0, 0 }, P = { 0, -0.55, -0.8 }, W = { -6, 0, 0 }, N = { 18, 0, 0 },
		RS = { 110, 14, 0 }, RE = { 4, 0, 0 }, LS = { 110, -14, 0 }, LE = { 4, 0, 0 },
		RH = { -32, 0, 6 }, RK = { -16, 0, 0 }, LH = { 66, 0, -4 }, LK = { -56, 0, 0 },
	} },
	{ t = 0.8, ease = "linear", pose = {
		Root = { -12, 0, 0 }, P = { 0, -0.5, -0.55 }, W = { -2, 0, 0 }, N = { 12, 0, 0 },
		RS = { 102, 14, 0 }, RE = { 10, 0, 0 }, LS = { 102, -14, 0 }, LE = { 10, 0, 0 },
		RH = { -30, 0, 6 }, RK = { -16, 0, 0 }, LH = { 60, 0, -4 }, LK = { -52, 0, 0 },
	} },
}

local dragonBirth: { Key } = { -- the forearms cross high before the face, so that the cross is also seen from behind; the fire gathers between them, then the hands open like jaws and let the dragon out
	{ t = 0.1, ease = "out", pose = {
		Root = { -4, 0, 0 }, P = { 0, -0.35, 0.1 }, W = { -6, 0, 0 }, N = { 6, 0, 0 },
		RS = { 96, 50, 0 }, RE = { 72, 0, 0 }, LS = { 88, -50, 0 }, LE = { 72, 0, 0 },
		RH = { 34, 0, 16 }, RK = { -52, 0, 0 }, LH = { 30, 0, -16 }, LK = { -50, 0, 0 },
	} },
	{ t = 0.36, ease = "linear", pose = {
		Root = { -8, 0, 0 }, P = { 0, -0.75, 0.3 }, W = { -14, 0, 0 }, N = { 12, 0, 0 },
		RS = { 104, 56, 0 }, RE = { 78, 0, 0 }, LS = { 96, -56, 0 }, LE = { 78, 0, 0 },
		RH = { 46, 0, 20 }, RK = { -74, 0, 0 }, LH = { 44, 0, -20 }, LK = { -74, 0, 0 },
	} },
	{ t = 0.44, ease = "linear", pose = { -- one more breath before it breaks out
		Root = { 2, 0, 0 }, P = { 0, -0.85, 0.55 }, W = { 6, 0, 0 }, N = { 4, 0, 0 },
		RS = { 88, 60, 0 }, RE = { 100, 0, 0 }, LS = { 80, -60, 0 }, LE = { 100, 0, 0 },
		RH = { 48, 0, 20 }, RK = { -80, 0, 0 }, LH = { 48, 0, -20 }, LK = { -80, 0, 0 },
	} },
	{ t = 0.5, ease = "back", pose = {
		Root = { -16, 0, 0 }, P = { 0, -0.6, -0.8 }, W = { -8, 0, 0 }, N = { 20, 0, 0 },
		RS = { 126, 6, 0 }, RE = { 6, 0, 0 }, LS = { 74, -6, 0 }, LE = { 6, 0, 0 },
		RH = { -34, 0, 10 }, RK = { -16, 0, 0 }, LH = { 68, 0, -8 }, LK = { -58, 0, 0 },
	} },
	{ t = 0.84, ease = "linear", pose = {
		Root = { -10, 0, 0 }, P = { 0, -0.55, -0.5 }, W = { -2, 0, 0 }, N = { 14, 0, 0 },
		RS = { 132, -8, 0 }, RE = { 12, 0, 0 }, LS = { 62, 8, 0 }, LE = { 12, 0, 0 },
		RH = { -32, 0, 10 }, RK = { -16, 0, 0 }, LH = { 66, 0, -8 }, LK = { -56, 0, 0 },
	} },
}

local skyStrike: { Key } = { -- one hand calls to the sky, then the whole body pulls the fire down with it
	{ t = 0.14, ease = "out", pose = {
		Root = { -10, -18, 0 }, P = { 0, -0.45, 0 }, W = { -10, -16, 0 }, N = { 8, 26, 0 },
		RS = { 25, 0, 24 }, RE = { 95, 0, 0 }, LS = { 24, 0, -25 }, LE = { 60, 0, 0 },
		RH = { 34, 0, 12 }, RK = { -56, 0, 0 }, LH = { 38, 0, -12 }, LK = { -56, 0, 0 },
	} },
	{ t = 0.34, ease = "back", pose = {
		Root = { 7, 16, 0 }, P = { 0, 0.08, 0 }, W = { 12, 14, 0 }, N = { 20, -12, 0 },
		RS = { 174, 0, 4 }, RE = { 0, 0, 0 }, LS = { -28, 0, -40 }, LE = { 35, 0, 0 },
		RH = { -8, 0, 12 }, RK = { -6, 0, 0 }, LH = { 8, 0, -14 }, LK = { -12, 0, 0 },
	} },
	{ t = 0.72, ease = "linear", pose = {
		Root = { 10, 20, 0 }, P = { 0, 0.1, 0 }, W = { 15, 17, 0 }, N = { 20, -15, 0 },
		RS = { 180, 0, 6 }, RE = { 14, 0, 0 }, LS = { -32, 0, -42 }, LE = { 40, 0, 0 },
		RH = { -8, 0, 12 }, RK = { -6, 0, 0 }, LH = { 8, 0, -14 }, LK = { -12, 0, 0 },
	} },
	{ t = 0.87, ease = "out", pose = {
		Root = { -20, -22, 0 }, P = { 0, -0.75, 0 }, W = { -26, -20, 0 }, N = { 24, 28, 0 },
		RS = { 48, 0, -8 }, RE = { 4, 0, 0 }, LS = { -48, 0, -34 }, LE = { 30, 0, 0 },
		RH = { 62, 0, 12 }, RK = { -84, 0, 0 }, LH = { 14, 0, -14 }, LK = { -62, 0, 0 },
	} },
	{ t = 1.1, ease = "linear", pose = {
		Root = { -18, -20, 0 }, P = { 0, -0.7, 0 }, W = { -24, -18, 0 }, N = { 22, 26, 0 },
		RS = { 46, 0, -6 }, RE = { 6, 0, 0 }, LS = { -46, 0, -34 }, LE = { 32, 0, 0 },
		RH = { 60, 0, 12 }, RK = { -82, 0, 0 }, LH = { 14, 0, -14 }, LK = { -60, 0, 0 },
	} },
}
local skyCall: { Key } = { -- crouch, then throw one hand at the sky
	{ t = 0.2, ease = "out", pose = {
		Root = { -16, -20, 0 }, P = { 0, -0.7, 0 }, W = { -14, -18, 0 }, N = { 12, 30, 0 },
		RS = { 20, 0, 20 }, RE = { 100, 0, 0 }, LS = { 30, 0, -25 }, LE = { 70, 0, 0 },
		RH = { 48, 0, 12 }, RK = { -80, 0, 0 }, LH = { 52, 0, -12 }, LK = { -78, 0, 0 },
	} },
	{ t = 0.36, ease = "back", pose = {
		Root = { 6, 14, 0 }, P = { 0, 0.05, 0 }, W = { 10, 12, 0 }, N = { 22, -10, 0 },
		RS = { 172, 0, 6 }, RE = { 0, 0, 0 }, LS = { -28, 0, -38 }, LE = { 35, 0, 0 },
		RH = { -8, 0, 12 }, RK = { -6, 0, 0 }, LH = { 8, 0, -14 }, LK = { -12, 0, 0 },
	} },
	{ t = 0.85, ease = "linear", pose = {
		Root = { 7, 16, 0 }, P = { 0, 0, 0 }, W = { 11, 14, 0 }, N = { 24, -12, 0 },
		RS = { 170, 0, 8 }, RE = { 6, 0, 0 }, LS = { -30, 0, -40 }, LE = { 38, 0, 0 },
		RH = { -8, 0, 12 }, RK = { -6, 0, 0 }, LH = { 8, 0, -14 }, LK = { -12, 0, 0 },
	} },
}

local Moves = {}
Moves.COMBO = 4 -- list entries after this one are special moves
Moves.POWERS = 20 -- from here on: the powers of HeroData, two entries each (the cast with its first hit, the last hit)
Moves.WAVE = 5
Moves.RAIN = 6
Moves.RAIN_FINAL = 7
-- open: seconds for the magic circle, sky: its height above the floor (low enough to be seen from behind the caster), circle: its width,
-- tilt: degrees its lower side is turned to the caster
Moves.rain = { open = 0.55, sky = 19, circle = 34, tilt = 14, cooldown = 12, count = 18, interval = 0.1, distance = 24, radius = 13, finalScale = 2.3 }
-- Seconds a projectile of the rain is in the air: { ordinary, last one }. The damage lands with it.
Moves.meteors = { open = 0.7, sky = 32, circle = 46, tilt = 0, cooldown = 12, count = 18, interval = 0.1, distance = 26, radius = 14, finalScale = 2.8 } -- fire: a level circle high up, big rocks fall out of it
function Moves.rainOf(kind: string?): { [string]: number } return if kind == "dragon" then Moves.meteors else Moves.rain end
Moves.rainFall = { normal = { 0.15, 0.15 }, dragon = { 0.7, 1.15 }, atom = { 0.35, 0.8 }, ice = { 0.28, 0.45 } }
Moves.wave = { cooldown = 7, length = 80, steps = 16, stepTime = 0.032, startWidth = 6, endWidth = 24 }
Moves.dragonWave = { cooldown = 7, length = 80, steps = 24, stepTime = 0.05, startWidth = 8, endWidth = 22 } -- the great fire dragon: slow enough to be looked at
function Moves.waveOf(kind: string?): { [string]: number } return if kind == "dragon" then Moves.dragonWave else Moves.wave end
Moves.COMBO_RESET = 1.3
Moves.list = {
	{ duration = 0.44, impact = 0.13, lock = 0.33, damage = 5, push = 14, lift = 0, dash = 20, limb = "R", keys = cross },
	{ duration = 0.44, impact = 0.13, lock = 0.33, damage = 5, push = 14, lift = 0, dash = 20, limb = "L", keys = mirror(cross) },
	{ duration = 0.52, impact = 0.19, lock = 0.42, damage = 8, push = 10, lift = 30, dash = 18, limb = "R", keys = uppercut },
	{ duration = 0.8, impact = 0.32, lock = 1.25, damage = 17, heavy = true, push = 90, lift = 38, dash = 38, limb = "F", keys = spinKick },
	{ duration = 1.15, impact = 0.47, lock = 1.1, damage = 30, heavy = true, push = 95, lift = 48, dash = 0, limb = "R", keys = palmBlast },
	{ duration = 1.3, impact = 0.42, lock = 1, damage = 3, push = 4, lift = 5, dash = 0, limb = "R", keys = skyCall },
	{ duration = 1.3, impact = 0.42, lock = 1, damage = 20, heavy = true, push = 55, lift = 60, dash = 0, limb = "R", keys = skyCall },
} :: { Move }

-- Every character fights in its own way ------------------------------------------
-- `hits` lists the moments of a flurry, `reach` is { width, height, depth } of the hit box, `around` puts the box around the attacker.
local function J(d: Pose): Pose -- short form: a plain number is a pitch
	local out: any = {}
	for joint, v in d :: any do out[joint] = if type(v) == "number" then { v, 0, 0 } else v end
	return out
end

-- Fire: a boxer. Very quick straight punches, a flurry, then a rising dragon punch.
local fireOut = J({
	Root = { -12, 34, 0 }, P = { 0, -0.4, -0.6 }, W = { -6, 32, 0 }, N = { 8, -58, 0 }, RS = { 98, -58, 0 }, RE = 0, LS = { 40, 14, -8 }, LE = 122,
	RH = { -30, -10, 8 }, RK = -16, LH = { 55, 0, -4 }, LK = -52,
})
local fireJab: { Key } = {
	{ t = 0.12, ease = "out", pose = J({
		Root = { -6, -18, 0 }, P = { 0, -0.35, 0.1 }, W = { -4, -16, 0 }, N = { 4, 30, 0 }, RS = { 10, 0, 20 }, RE = 120, LS = { 60, 20, 0 }, LE = 95,
		RH = { -20, -10, 10 }, RK = -30, LH = { 45, 0, -6 }, LK = -48,
	}) },
	{ t = 0.34, ease = "back", pose = fireOut },
	{ t = 0.62, ease = "linear", pose = fireOut },
}
local fireOutLeft = mirror({ { t = 0, ease = "out", pose = fireOut } })[1].pose
local fireFlurry: { Key } = {
	{ t = 0.17, ease = "out", pose = fireOut },
	{ t = 0.33, ease = "out", pose = fireOutLeft },
	{ t = 0.5, ease = "back", pose = fireOut },
	{ t = 0.72, ease = "linear", pose = fireOut },
}
local fireRise: { Key } = {
	{ t = 0.18, ease = "out", pose = J({
		Root = { -24, -45, 0 }, P = { 0, -0.95, 0 }, W = { -16, -25, 0 }, N = { 24, 50, 0 }, RS = { -20, 0, 18 }, RE = 95, LS = { 65, 15, 0 }, LE = 100,
		RH = { 66, 0, 10 }, RK = -104, LH = { 74, 0, -10 }, LK = -100,
	}) },
	{ t = 0.36, ease = "back", pose = J({
		Root = { 8, 60, 0 }, P = { 0, 2.4, -0.7 }, W = { 12, 24, 0 }, N = { 16, -50, 0 }, RS = { 170, -20, 0 }, RE = 8, LS = { -30, 0, -22 }, LE = 70,
		RH = { 80, 0, 0 }, RK = -115, LH = { -12, 0, -4 }, LK = -16,
	}) },
	{ t = 0.56, ease = "out", pose = J({
		Root = { 10, 385, 0 }, P = { 0, 3.6, -0.8 }, W = { 14, 20, 0 }, N = { 18, -30, 0 }, RS = { 174, -10, 0 }, RE = 4, LS = { -36, 0, -28 }, LE = 50,
		RH = { 60, 0, 0 }, RK = -95, LH = { -16, 0, -4 }, LK = -20,
	}) },
	{ t = 0.8, ease = "linear", pose = J({
		Root = { 2, 390, 0 }, P = { 0, 0.4, -0.6 }, W = { 6, 10, 0 }, N = { 6, -20, 0 }, RS = { 150, 0, 10 }, RE = 20, LS = { -20, 0, -30 }, LE = 50,
		RH = { 30, 0, 6 }, RK = -50, LH = { 20, 0, -6 }, LK = -45,
	}) },
}

-- Ice: a dancer. Never quite touches the floor: sweeping palm, crescent kick, axe kick, pirouette with a slam.
local iceSweep: { Key } = {
	{ t = 0.26, ease = "out", pose = J({
		Root = { 0, 30, 0 }, P = { 0, 0.6, 0.15 }, W = { 0, 28, 0 }, N = { 0, -40, 0 }, RS = { 88, 55, 0 }, RE = 55, LS = { -20, 0, -40 }, LE = 20,
		RH = { 12, 0, 4 }, RK = -42, LH = { -10, 0, -6 }, LK = -30,
	}) },
	{ t = 0.46, ease = "back", pose = J({
		Root = { -8, -34, 0 }, P = { 0, 0.5, -0.6 }, W = { -2, -30, 0 }, N = { 4, 55, 0 }, RS = { 88, 10, 38 }, RE = 0, LS = { 20, 0, -80 }, LE = 25,
		RH = { 40, 0, 4 }, RK = -55, LH = { -30, 0, -6 }, LK = -22,
	}) },
	{ t = 0.72, ease = "linear", pose = J({
		Root = { -8, -40, 0 }, P = { 0, 0.55, -0.65 }, W = { -2, -34, 0 }, N = { 4, 60, 0 }, RS = { 86, 4, 48 }, RE = 4, LS = { 16, 0, -84 }, LE = 25,
		RH = { 38, 0, 4 }, RK = -55, LH = { -32, 0, -6 }, LK = -24,
	}) },
}
local iceCrescent: { Key } = {
	{ t = 0.24, ease = "out", pose = J({
		Root = { 0, -38, 0 }, P = { 0, 0.4, 0.1 }, W = { -6, -18, 0 }, N = { 4, 45, 0 }, RS = { 20, 0, 40 }, RE = 60, LS = { 60, 20, -10 }, LE = 60,
		RH = { 60, 0, 12 }, RK = -110, LH = { 4, 0, -6 }, LK = -18,
	}) },
	{ t = 0.44, ease = "back", pose = J({
		Root = { 22, 34, -6 }, P = { 0, 0.9, -0.5 }, W = { -4, 14, 0 }, N = { -12, -40, 0 }, RS = { -30, 0, 66 }, RE = 12, LS = { 30, 0, -78 }, LE = 20,
		RH = { 112, -14, 6 }, RK = 0, LH = { -16, 0, -6 }, LK = -14,
	}) },
	{ t = 0.72, ease = "linear", pose = J({
		Root = { 22, 48, -6 }, P = { 0, 0.85, -0.55 }, W = { -4, 18, 0 }, N = { -12, -52, 0 }, RS = { -34, 0, 66 }, RE = 12, LS = { 26, 0, -78 }, LE = 20,
		RH = { 104, -14, 6 }, RK = -8, LH = { -16, 0, -6 }, LK = -18,
	}) },
}
local iceAxe: { Key } = {
	{ t = 0.28, ease = "out", pose = J({
		Root = { 26, 0, 0 }, P = { 0, 1.9, 0 }, W = { -14, 0, 0 }, N = { -10, 0, 0 }, RS = { -20, 0, 80 }, RE = 14, LS = { -20, 0, -80 }, LE = 14,
		RH = { 138, 0, 2 }, RK = -4, LH = { -20, 0, -4 }, LK = -30,
	}) },
	{ t = 0.48, ease = "back", pose = J({
		Root = { -20, 0, 0 }, P = { 0, 0, -0.9 }, W = { -10, 0, 0 }, N = { 22, 0, 0 }, RS = { -50, 0, 50 }, RE = 14, LS = { -50, 0, -50 }, LE = 14,
		RH = { 74, 0, 2 }, RK = -6, LH = { -14, 0, -4 }, LK = -46,
	}) },
	{ t = 0.74, ease = "linear", pose = J({
		Root = { -20, 0, 0 }, P = { 0, -0.05, -0.95 }, W = { -10, 0, 0 }, N = { 22, 0, 0 }, RS = { -54, 0, 46 }, RE = 16, LS = { -54, 0, -46 }, LE = 16,
		RH = { 72, 0, 2 }, RK = -10, LH = { -14, 0, -4 }, LK = -48,
	}) },
}
local iceSlam: { Key } = {
	{ t = 0.2, ease = "out", pose = J({
		Root = { 0, -60, 0 }, P = { 0, 0.7, 0 }, W = { -8, -20, 0 }, N = { -6, 20, 0 }, RS = { 60, 40, 0 }, RE = 95, LS = { 60, -40, 0 }, LE = 95,
		RH = { 30, 0, 4 }, RK = -80, LH = { 4, 0, -4 }, LK = -30,
	}) },
	{ t = 0.4, ease = "linear", pose = J({
		Root = { 0, 190, 0 }, P = { 0, 3, 0 }, W = { 8, 0, 0 }, N = { 8, 0, 0 }, RS = { 20, 0, 108 }, RE = 6, LS = { 20, 0, -108 }, LE = 6,
		RH = { 50, 0, 4 }, RK = -100, LH = { -10, 0, -4 }, LK = -16,
	}) },
	{ t = 0.54, ease = "back", pose = J({
		Root = { -32, 360, 0 }, P = { 0, -1.15, -0.5 }, W = { -22, 0, 0 }, N = { 40, 0, 0 }, RS = { 76, 0, 14 }, RE = 4, LS = { 76, 0, -14 }, LE = 4,
		RH = { 118, 0, 10 }, RK = -122, LH = { 30, 0, -10 }, LK = -98,
	}) },
	{ t = 0.82, ease = "linear", pose = J({
		Root = { -30, 360, 0 }, P = { 0, -1.1, -0.5 }, W = { -20, 0, 0 }, N = { 38, 0, 0 }, RS = { 74, 0, 14 }, RE = 8, LS = { 74, 0, -14 }, LE = 8,
		RH = { 114, 0, 10 }, RK = -120, LH = { 28, 0, -10 }, LK = -96,
	}) },
}

-- Atom: slow and heavy. Long wind-up, then a blow that explodes.
local atomPalm: { Key } = {
	{ t = 0.36, ease = "out", pose = J({
		Root = { 6, -38, 0 }, P = { 0, 0.55, 0.6 }, W = { 4, -26, 0 }, N = { -4, 58, 0 }, RS = { -24, 0, 34 }, RE = 112, LS = { 82, 14, 0 }, LE = 14,
		RH = { 10, 0, 8 }, RK = -50, LH = { 34, 0, -6 }, LK = -60,
	}) },
	{ t = 0.46, ease = "back", pose = J({
		Root = { -18, 26, 0 }, P = { 0, 0.25, -1.2 }, W = { -8, 26, 0 }, N = { 16, -46, 0 }, RS = { 100, -48, 0 }, RE = 0, LS = { -46, 0, -34 }, LE = 50,
		RH = { -36, 0, 6 }, RK = -30, LH = { 58, 0, -4 }, LK = -80,
	}) },
	{ t = 0.76, ease = "linear", pose = J({
		Root = { -16, 28, 0 }, P = { 0, 0.25, -1.1 }, W = { -8, 28, 0 }, N = { 14, -48, 0 }, RS = { 98, -50, 0 }, RE = 4, LS = { -46, 0, -36 }, LE = 50,
		RH = { -36, 0, 6 }, RK = -34, LH = { 56, 0, -4 }, LK = -80,
	}) },
}
local atomHammer: { Key } = {
	{ t = 0.4, ease = "out", pose = J({
		Root = { 18, 0, 0 }, P = { 0, 2.2, 0.2 }, W = { 14, 0, 0 }, N = { -6, 0, 0 }, RS = { 172, 14, 0 }, RE = 42, LS = { 172, -14, 0 }, LE = 42,
		RH = { 30, 0, 6 }, RK = -95, LH = { 16, 0, -6 }, LK = -80,
	}) },
	{ t = 0.5, ease = "back", pose = J({
		Root = { -30, 0, 0 }, P = { 0, -0.6, -0.8 }, W = { -24, 0, 0 }, N = { 34, 0, 0 }, RS = { 72, 16, 0 }, RE = 6, LS = { 72, -16, 0 }, LE = 6,
		RH = { 92, 0, 10 }, RK = -104, LH = { 52, 0, -10 }, LK = -94,
	}) },
	{ t = 0.8, ease = "linear", pose = J({
		Root = { -28, 0, 0 }, P = { 0, -0.55, -0.8 }, W = { -22, 0, 0 }, N = { 32, 0, 0 }, RS = { 70, 16, 0 }, RE = 10, LS = { 70, -16, 0 }, LE = 10,
		RH = { 90, 0, 10 }, RK = -102, LH = { 50, 0, -10 }, LK = -92,
	}) },
}
local atomCritical: { Key } = {
	{ t = 0.3, ease = "out", pose = J({
		Root = { -14, 0, 0 }, P = { 0, 0.9, 0 }, W = { -24, 0, 0 }, N = { -18, 0, 0 }, LS = { 66, -34, 0 }, LE = 88, RS = { 66, 34, 0 }, RE = 88,
		LH = { 86, 0, -8 }, LK = -112, RH = { 78, 0, 8 }, RK = -108,
	}) },
	{ t = 0.46, ease = "linear", pose = J({
		Root = { -18, 0, 0 }, P = { 0, 1.5, 0 }, W = { -28, 0, 0 }, N = { -22, 0, 0 }, LS = { 70, -38, 0 }, LE = 94, RS = { 70, 38, 0 }, RE = 94,
		LH = { 94, 0, -8 }, LK = -120, RH = { 86, 0, 8 }, RK = -116,
	}) },
	{ t = 0.55, ease = "back", pose = J({
		Root = { 14, 0, 0 }, P = { 0, 2.4, 0 }, W = { 18, 0, 0 }, N = { 20, 0, 0 }, LS = { 10, 0, -114 }, LE = 6, RS = { 10, 0, 114 }, RE = 6,
		LH = { -8, 0, -16 }, LK = -26, RH = { 14, 0, 16 }, RK = -44,
	}) },
	{ t = 0.82, ease = "linear", pose = J({
		Root = { 10, 0, 0 }, P = { 0, 1.8, 0 }, W = { 14, 0, 0 }, N = { 14, 0, 0 }, LS = { 10, 0, -106 }, LE = 10, RS = { 10, 0, 106 }, RE = 10,
		LH = { -6, 0, -14 }, LK = -30, RH = { 14, 0, 14 }, RK = -46,
	}) },
}

Moves.kits = {
	dragon = {
		{ duration = 0.32, impact = 0.09, lock = 0.21, damage = 4, push = 10, lift = 0, dash = 18, limb = "R", reach = { 8, 8, 10 }, keys = fireJab },
		{ duration = 0.32, impact = 0.09, lock = 0.21, damage = 4, push = 10, lift = 0, dash = 18, limb = "L", reach = { 8, 8, 10 }, keys = mirror(fireJab) },
		{ duration = 0.62, impact = 0.1, hits = { 0.1, 0.2, 0.31 }, lock = 0.45, damage = 3, push = 6, lift = 0, dash = 16, limb = "R", reach = { 8, 8, 10 }, keys = fireFlurry },
		{ duration = 0.9, impact = 0.28, lock = 1, damage = 12, heavy = true, push = 40, lift = 62, dash = 30, limb = "R", reach = { 9, 9, 11 }, keys = fireRise },
		[5] = { duration = 1.9, impact = 0.92, lock = 1.75, steady = true, damage = 30, heavy = true, push = 95, lift = 48, dash = 0, limb = "R", keys = dragonBirth },
	},
	ice = {
		{ duration = 0.52, impact = 0.21, lock = 0.42, damage = 5, push = 6, lift = 0, dash = 8, limb = "R", reach = { 7, 8, 12 }, keys = iceSweep },
		{ duration = 0.54, impact = 0.21, lock = 0.43, damage = 5, push = 6, lift = 0, dash = 10, limb = "F", reach = { 7, 8, 12 }, keys = iceCrescent },
		{ duration = 0.68, impact = 0.31, lock = 0.55, damage = 7, push = 8, lift = 16, dash = 14, limb = "F", reach = { 7, 9, 14 }, keys = iceAxe },
		{ duration = 0.98, impact = 0.5, lock = 1.15, damage = 10, heavy = true, push = 60, lift = 30, dash = 0, limb = "R", reach = { 16, 9, 16 }, keys = iceSlam },
	},
	atom = { -- the first two pull the victim in
		{ duration = 0.74, impact = 0.32, lock = 0.6, damage = 9, push = -7, lift = 0, dash = 26, limb = "R", reach = { 10, 9, 11 }, keys = atomPalm },
		{ duration = 0.74, impact = 0.32, lock = 0.6, damage = 9, push = -7, lift = 0, dash = 26, limb = "L", reach = { 10, 9, 11 }, keys = mirror(atomPalm) },
		{ duration = 0.86, impact = 0.41, lock = 0.75, damage = 12, push = 4, lift = 22, dash = 20, limb = "R", reach = { 13, 9, 12 }, keys = atomHammer },
		{ duration = 1.05, impact = 0.54, lock = 1.5, damage = 14, heavy = true, push = 105, lift = 45, dash = 0, limb = "R", reach = { 24, 14, 24 }, around = true, keys = atomCritical },
	},
} :: { [string]: { Move } }

-- Dash and the big powers ---------------------------------------------------------
Moves.DASH, Moves.SKILL, Moves.SKILL_END, Moves.ULT, Moves.ULT_END = 8, 9, 10, 11, 12
Moves.dash = { count = 2, cooldown = 2.4, gap = 0.28, fast = 120, slow = 36, time = 0.22 } -- about 15 studs, the same for everyone; two in a row, each comes back by itself
function Moves.dashSpeed(t: number): number return Moves.dash.slow + (Moves.dash.fast - Moves.dash.slow) * (1 - t) ^ 1.5 end -- a burst that dies down
Moves.FLIP = -1
Moves.skill = { cooldown = 14 }
Moves.ult = { cooldown = 1, need = 100, gain = 0.5, range = 60 } -- filled by landing hits: `gain` per point of damage
-- time: how long it lasts, radius: of the damage, ahead: distance from the caster
-- The atom ultimate is a glass cube. Seconds after the throw: `grip` everyone within `catch` studs is seized, they are up in the air at `lift`, the glass
-- has closed round them at `seal`, from `press` on the cube spins and shrinks together with them until it is only a `point`, it goes off at `time`.
-- Its cloud stands there for `vortex` seconds more. The time from `seal` to `press` is left out if nobody was caught.
Moves.powers = {
	dragon = { skill = { time = 1.4, fall = 0.55, ticks = 4, radius = 10.5, blast = 15, ahead = 24, reach = 48 }, -- burst: he comes out of the ground, apex and high: when and how high he turns over, time: he hits the ground, off: so long after it the hero leaps out of the fire, land: so long after it he stands
		ult = { burst = 1, apex = 3.95, high = 215, time = 4.85, radius = 22, most = 6, leap = 0.75, off = 0.3, land = 1.15 } },
	atom = { skill = { time = 2.2, ticks = 6, radius = 20, ahead = 17 }, ult = { time = 5.2, radius = 28, ticks = 4, catch = 13, most = 6, grip = 0.55, lift = 1.55, seal = 1.75, press = 3.4, point = 4.85, stay = 1.2, vortex = 6 } },
} :: { [string]: { [string]: any } }

Moves.ULT_WATCH = 3.6 -- seconds after the blast until the caster of the atom ultimate has the camera back, if there was somebody in the cube
-- The glass cube for `count` victims: how big it is, how high its middle hangs above the floor and where everyone is in it: { right, up, back } as the caster sees it.
function Moves.cube(count: number): (number, number, { V })
	local size = if count == 1 then 10 elseif count <= 2 then 12.5 elseif count <= 4 then 15 else 17
	local seats: { V } = {}
	for i = 1, count do
		local angle = (i - 1) / count * 2 * math.pi + (if count % 2 == 0 then 0 else math.pi / 2)
		local far = if count == 1 then 0 else size * 0.235
		table.insert(seats, { math.cos(angle) * far, 0.35, math.sin(angle) * far })
	end
	return size, size / 2 + 1.8, seats
end

local dashKeys: { Key } = {
	{ t = 0.25, ease = "out", pose = J({
		Root = { -34, 0, 0 }, P = { 0, -0.55, -0.4 }, W = { -10, 0, 0 }, N = { 34, 0, 0 }, RS = { -62, 0, 16 }, RE = 14, LS = { -62, 0, -16 }, LE = 14,
		RH = { 74, 0, 4 }, RK = -70, LH = { -22, 0, -4 }, LK = -34,
	}) },
	{ t = 0.6, ease = "linear", pose = J({
		Root = { -30, 0, 0 }, P = { 0, -0.5, -0.3 }, W = { -8, 0, 0 }, N = { 30, 0, 0 }, RS = { -56, 0, 18 }, RE = 18, LS = { -56, 0, -18 }, LE = 18,
		RH = { 66, 0, 4 }, RK = -66, LH = { -18, 0, -4 }, LK = -36,
	}) },
}
function Moves.dashKeys(x: number, z: number): { Key } -- the dash as seen from the hero: x to his right, z behind him
	if z < -0.7 then return dashKeys end
	local out = {}
	for i, key in dashKeys do
		local pose = table.clone(key.pose)
		local k = if i == 1 then 1 else 0.85
		if z > 0.7 then -- leaps back, the chest open
			pose.Root, pose.P, pose.W, pose.N = { 22 * k, 0, 0 }, { 0, -0.4, 0.3 }, { -14, 0, 0 }, { -8 * k, 0, 0 }
			pose.RS, pose.LS, pose.RH, pose.LH = { 48, 0, 34 }, { 48, 0, -34 }, { 48, 0, 8 }, { 18, 0, -8 }
		else -- slides to the side, low, the legs apart
			local s = if x > 0 then 1 else -1
			pose.Root, pose.P, pose.W, pose.N = { -8, 0, -26 * s * k }, { 0, -0.65, 0 }, { -10, 0, 10 * s }, { 8, 0, 14 * s }
			pose.RS, pose.LS, pose.RH, pose.LH = { 20, 0, 48 }, { 20, 0, -48 }, { 30, 0, if x > 0 then 34 else 12 }, { 30, 0, if x > 0 then -12 else -34 }
		end
		out[i] = { t = key.t, ease = key.ease, pose = pose }
	end
	return out
end
local flipKeys: { Key } = { -- the second jump: once round, forwards
	{ t = 0, ease = "linear", pose = J({ Root = { 0, 0, 0 }, P = { 0, 0, 0 }, W = { -8, 0, 0 }, N = { 0, 0, 0 }, RS = { 40, 0, 20 }, RE = 40, LS = { 40, 0, -20 }, LE = 40, RH = { 40, 0, 4 }, RK = -50, LH = { 20, 0, -4 }, LK = -40 }) },
	{ t = 0.4, ease = "linear", pose = J({ Root = { -170, 0, 0 }, P = { 0, 0.3, 0 }, W = { -24, 0, 0 }, N = { -20, 0, 0 }, RS = { 60, 0, 14 }, RE = 90, LS = { 60, 0, -14 }, LE = 90, RH = { 100, 0, 4 }, RK = -115, LH = { 96, 0, -4 }, LK = -112 }) },
	{ t = 0.75, ease = "out", pose = J({ Root = { -360, 0, 0 }, P = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 }, RS = { 30, 0, 40 }, RE = 20, LS = { 30, 0, -40 }, LE = 20, RH = { 24, 0, 4 }, RK = -40, LH = { -8, 0, -4 }, LK = -24 }) },
}
local wardKeys: { Key } = { -- arms crossed, then thrown open: the dome closes
	{ t = 0.2, ease = "out", pose = J({
		Root = { -10, 0, 0 }, P = { 0, 0.3, 0 }, W = { -14, 0, 0 }, N = { -10, 0, 0 }, RS = { 70, 40, 0 }, RE = 90, LS = { 70, -40, 0 }, LE = 90,
		RH = { 40, 0, 6 }, RK = -80, LH = { 30, 0, -6 }, LK = -70,
	}) },
	{ t = 0.42, ease = "back", pose = J({
		Root = { 6, 0, 0 }, P = { 0, 1, 0 }, W = { 8, 0, 0 }, N = { 8, 0, 0 }, RS = { 30, 0, 98 }, RE = 8, LS = { 30, 0, -98 }, LE = 8,
		RH = { 10, 0, 10 }, RK = -36, LH = { -6, 0, -10 }, LK = -26,
	}) },
	{ t = 0.75, ease = "linear", pose = J({
		Root = { 4, 0, 0 }, P = { 0, 0.9, 0 }, W = { 6, 0, 0 }, N = { 6, 0, 0 }, RS = { 28, 0, 90 }, RE = 12, LS = { 28, 0, -90 }, LE = 12,
		RH = { 10, 0, 10 }, RK = -36, LH = { -6, 0, -10 }, LK = -26,
	}) },
}
local ascend = J({ -- high in the air, both hands under the growing ball
	Root = { 6, 0, 0 }, P = { 0, 4.5, 0 }, W = { 10, 0, 0 }, N = { 26, 0, 0 }, RS = { 168, 0, 16 }, RE = 12, LS = { 168, 0, -16 }, LE = 12,
	RH = { 14, 0, 4 }, RK = -46, LH = { -8, 0, -4 }, LK = -24,
})
local nukeKeys: { Key } = {
	{ t = 0.1, ease = "out", pose = J({
		Root = { -18, 0, 0 }, P = { 0, -0.7, 0 }, W = { -16, 0, 0 }, N = { 10, 0, 0 }, RS = { -30, 0, 20 }, RE = 40, LS = { -30, 0, -20 }, LE = 40,
		RH = { 58, 0, 8 }, RK = -98, LH = { 54, 0, -8 }, LK = -96,
	}) },
	{ t = 0.32, ease = "out", pose = ascend },
	{ t = 0.5, ease = "linear", pose = ascend },
	{ t = 0.6, ease = "back", pose = J({
		Root = { -30, 0, 0 }, P = { 0, 4.3, -0.8 }, W = { -22, 0, 0 }, N = { 30, 0, 0 }, RS = { 70, 10, 0 }, RE = 4, LS = { 70, -10, 0 }, LE = 4,
		RH = { -14, 0, 6 }, RK = -50, LH = { 20, 0, -6 }, LK = -40,
	}) },
	{ t = 0.88, ease = "linear", pose = J({
		Root = { -6, 0, 0 }, P = { 0, 0.6, 0 }, W = { -4, 0, 0 }, N = { 8, 0, 0 }, RS = { 30, 0, 30 }, RE = 20, LS = { 30, 0, -30 }, LE = 20,
		RH = { 10, 0, 6 }, RK = -40, LH = { -4, 0, -6 }, LK = -26,
	}) },
}
local captiveKeys: { Key } = { -- `t` in seconds after the throw
	{ t = 0.95, ease = "out", pose = J({ -- torn off the floor, arms fly up
		Root = { 16, 0, 0 }, W = { 14, 0, 0 }, N = { 24, 0, 0 }, RS = { 48, 0, 104 }, RE = 34, LS = { 30, 0, -112 }, LE = 26, RH = { 26, 0, 10 }, RK = -58, LH = { -16, 0, -10 }, LK = -30,
	}) },
	{ t = 1.5, ease = "linear", pose = J({
		Root = { 8, 0, 0 }, W = { 6, 0, 0 }, N = { 6, 0, 0 }, RS = { 26, 0, 76 }, RE = 40, LS = { 36, 0, -80 }, LE = 34, RH = { -10, 0, 8 }, RK = -34, LH = { 22, 0, -8 }, LK = -52,
	}) },
	{ t = 1.85, ease = "out", pose = J({ -- hangs there, does not understand yet
		Root = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { -14, 0, 0 }, RS = { 22, 0, 34 }, RE = 46, LS = { 22, 0, -34 }, LE = 46, RH = { 12, 0, 5 }, RK = -30, LH = { -4, 0, -5 }, LK = -22,
	}) },
	{ t = 2.14, ease = "out", pose = J({ -- looks to the left, one hand on the glass
		Root = { 0, 8, 0 }, W = { 0, 16, 0 }, N = { 6, 42, 0 }, RS = { 26, 0, 26 }, RE = 62, LS = { 84, 26, -14 }, LE = 22, RH = { 14, 0, 5 }, RK = -36, LH = { -6, 0, -6 }, LK = -20,
	}) },
	{ t = 2.42, ease = "linear", pose = J({
		Root = { 0, 9, 0 }, W = { 0, 17, 0 }, N = { 0, 46, 0 }, RS = { 24, 0, 24 }, RE = 64, LS = { 88, 28, -14 }, LE = 16, RH = { 10, 0, 5 }, RK = -30, LH = { -2, 0, -6 }, LK = -26,
	}) },
	{ t = 2.74, ease = "out", pose = J({ -- and to the right
		Root = { 0, -8, 0 }, W = { 0, -16, 0 }, N = { 6, -42, 0 }, LS = { 26, 0, -26 }, LE = 62, RS = { 84, -26, 14 }, RE = 22, LH = { 14, 0, -5 }, LK = -36, RH = { -6, 0, 6 }, RK = -20,
	}) },
	{ t = 3.02, ease = "linear", pose = J({
		Root = { 0, -9, 0 }, W = { 0, -17, 0 }, N = { 0, -46, 0 }, LS = { 24, 0, -24 }, LE = 64, RS = { 88, -28, 14 }, RE = 16, LH = { 10, 0, -5 }, LK = -30, RH = { -2, 0, 6 }, RK = -26,
	}) },
	{ t = 3.3, ease = "out", pose = J({ -- both hands against the front pane
		Root = { -6, 0, 0 }, W = { -4, 0, 0 }, N = { 8, 0, 0 }, RS = { 96, -6, 12 }, RE = 18, LS = { 96, 6, -12 }, LE = 18, RH = { 16, 0, 6 }, RK = -44, LH = { -10, 0, -6 }, LK = -28,
	}) },
	{ t = 3.75, ease = "linear", pose = J({ -- the light comes
		Root = { -4, 0, 0 }, W = { -8, 0, 0 }, N = { -6, 0, 0 }, RS = { 118, -18, 10 }, RE = 62, LS = { 118, 18, -10 }, LE = 62, RH = { 30, 0, 6 }, RK = -60, LH = { 14, 0, -6 }, LK = -48,
	}) },
	{ t = 4.4, ease = "linear", pose = J({ -- rolled up into a ball
		Root = { -16, 0, 0 }, W = { -30, 0, 0 }, N = { -34, 0, 0 }, RS = { 62, 32, 0 }, RE = 112, LS = { 62, -32, 0 }, LE = 112, RH = { 108, 0, 4 }, RK = -124, LH = { 102, 0, -4 }, LK = -120,
	}) },
}
local captiveMirrored = mirror(captiveKeys)
Moves.list[Moves.FLIP] = { duration = 0.5, impact = 0, lock = 0, damage = 0, push = 0, lift = 0, dash = 0, limb = "R", keys = flipKeys }
Moves.list[Moves.DASH] = { duration = 0.34, impact = 0, lock = 0, damage = 0, push = 0, lift = 0, dash = 0, limb = "R", keys = dashKeys }
local function power(kind: string, index: number, move: Move) Moves.kits[kind][index] = move end
power("dragon", Moves.SKILL, { duration = 1.3, impact = 0.34, lock = 1.05, steady = true, damage = 4, push = 3, lift = 8, dash = 0, limb = "R", keys = skyStrike })
power("dragon", Moves.SKILL_END, { duration = 1, impact = 0, lock = 0, damage = 26, heavy = true, push = 60, lift = 62, dash = 0, limb = "R", keys = skyStrike })
power("dragon", Moves.ULT, { duration = 1.7, impact = 0.55, lock = 1.5, damage = 16, push = 0, lift = 0, dash = 0, limb = "R", keys = skyCall })
power("dragon", Moves.ULT_END, { duration = 1, impact = 0, lock = 0, damage = 44, heavy = true, push = 85, lift = 55, dash = 0, limb = "R", keys = skyCall })
power("atom", Moves.SKILL, { duration = 0.9, impact = 0.37, lock = 0.75, damage = 2, push = 30, lift = 6, dash = 0, limb = "R", keys = palmBlast })
power("atom", Moves.SKILL_END, { duration = 1, impact = 0, lock = 0, damage = 8, heavy = true, push = 55, lift = 45, dash = 0, limb = "R", keys = palmBlast })
power("atom", Moves.ULT, { duration = 2.1, impact = 1.2, lock = 2.1, damage = 2, push = 24, lift = 5, dash = 0, limb = "R", keys = nukeKeys })
power("atom", Moves.ULT_END, { duration = 1, impact = 0, lock = 0, damage = 100, heavy = true, push = 110, lift = 60, dash = 0, limb = "R", keys = nukeKeys })

-- Poses of the newer powers. Impact is close to the third quarter of each, `HeroData` says when exactly.
local throwKeys: { Key } = { -- overarm throw
	{ t = 0.24, ease = "out", pose = J({
		Root = { 6, -46, 0 }, P = { 0, -0.25, 0.3 }, W = { 10, -30, 0 }, N = { -2, 66, 0 }, RS = { 196, 0, 26 }, RE = 76, LS = { 92, 24, -8 }, LE = 12,
		RH = { -6, 0, 10 }, RK = -44, LH = { 42, 0, -6 }, LK = -30,
	}) },
	{ t = 0.42, ease = "back", pose = J({
		Root = { -20, 36, 0 }, P = { 0, -0.55, -0.6 }, W = { -18, 26, 0 }, N = { 22, -52, 0 }, RS = { 62, -34, 0 }, RE = 6, LS = { -34, 0, -26 }, LE = 44,
		RH = { -30, -8, 8 }, RK = -26, LH = { 66, 0, -4 }, LK = -56,
	}) },
	{ t = 0.78, ease = "linear", pose = J({
		Root = { -16, 34, 0 }, P = { 0, -0.5, -0.5 }, W = { -14, 24, 0 }, N = { 16, -48, 0 }, RS = { 48, -36, 0 }, RE = 14, LS = { -30, 0, -26 }, LE = 44,
		RH = { -28, -8, 8 }, RK = -26, LH = { 60, 0, -4 }, LK = -52,
	}) },
}
local pullKeys: { Key } = { -- grabs something far away and tears it to the chest
	{ t = 0.22, ease = "out", pose = J({
		Root = { -14, 0, 0 }, P = { 0, -0.45, -0.5 }, W = { -10, 0, 0 }, N = { 14, 0, 0 }, RS = { 104, 10, 0 }, RE = 4, LS = { 104, -10, 0 }, LE = 4,
		RH = { -26, 0, 8 }, RK = -20, LH = { 58, 0, -6 }, LK = -52,
	}) },
	{ t = 0.5, ease = "linear", pose = J({
		Root = { -16, 0, 0 }, P = { 0, -0.5, -0.55 }, W = { -12, 0, 0 }, N = { 16, 0, 0 }, RS = { 100, 12, 0 }, RE = 10, LS = { 100, -12, 0 }, LE = 10,
		RH = { -26, 0, 8 }, RK = -22, LH = { 60, 0, -6 }, LK = -54,
	}) },
	{ t = 0.62, ease = "back", pose = J({
		Root = { 14, 0, 0 }, P = { 0, -0.6, 0.55 }, W = { 14, 0, 0 }, N = { -6, 0, 0 }, RS = { 6, 0, 34 }, RE = 126, LS = { 6, 0, -34 }, LE = 126,
		RH = { 34, 0, 12 }, RK = -74, LH = { 24, 0, -12 }, LK = -50,
	}) },
	{ t = 0.85, ease = "linear", pose = J({
		Root = { 10, 0, 0 }, P = { 0, -0.5, 0.45 }, W = { 10, 0, 0 }, N = { -4, 0, 0 }, RS = { 8, 0, 30 }, RE = 118, LS = { 8, 0, -30 }, LE = 118,
		RH = { 32, 0, 12 }, RK = -68, LH = { 22, 0, -12 }, LK = -46,
	}) },
}
local stompKeys: { Key } = {
	{ t = 0.24, ease = "out", pose = J({
		Root = { 6, 0, 0 }, P = { 0, 0.1, 0 }, W = { 8, 0, 0 }, N = { -6, 0, 0 }, RS = { 70, 0, 66 }, RE = 66, LS = { 70, 0, -66 }, LE = 66,
		RH = { 104, 0, 8 }, RK = -102, LH = { -4, 0, -5 }, LK = -8,
	}) },
	{ t = 0.4, ease = "back", pose = J({
		Root = { -10, 0, 0 }, P = { 0, -0.6, 0.12 }, W = { -14, 0, 0 }, N = { 16, 0, 0 }, RS = { 22, 0, 44 }, RE = 34, LS = { 22, 0, -44 }, LE = 34,
		RH = { 52, 0, 22 }, RK = -66, LH = { 50, 0, -22 }, LK = -66,
	}) },
	{ t = 0.82, ease = "linear", pose = J({
		Root = { -6, 0, 0 }, P = { 0, -0.52, 0.1 }, W = { -10, 0, 0 }, N = { 12, 0, 0 }, RS = { 18, 0, 40 }, RE = 38, LS = { 18, 0, -40 }, LE = 38,
		RH = { 46, 0, 22 }, RK = -60, LH = { 44, 0, -22 }, LK = -60,
	}) },
}
local clapKeys: { Key } = { -- arms wide open, then the hands meet
	{ t = 0.34, ease = "out", pose = J({
		Root = { 8, 0, 0 }, P = { 0, -0.3, 0.2 }, W = { 14, 0, 0 }, N = { 4, 0, 0 }, RS = { 62, 0, 104 }, RE = 14, LS = { 62, 0, -104 }, LE = 14,
		RH = { 26, 0, 18 }, RK = -46, LH = { 24, 0, -18 }, LK = -46,
	}) },
	{ t = 0.66, ease = "linear", pose = J({
		Root = { 10, 0, 0 }, P = { 0, -0.3, 0.24 }, W = { 16, 0, 0 }, N = { 6, 0, 0 }, RS = { 66, 0, 110 }, RE = 10, LS = { 66, 0, -110 }, LE = 10,
		RH = { 26, 0, 18 }, RK = -46, LH = { 24, 0, -18 }, LK = -46,
	}) },
	{ t = 0.74, ease = "back", pose = J({
		Root = { -14, 0, 0 }, P = { 0, -0.5, -0.4 }, W = { -12, 0, 0 }, N = { 14, 0, 0 }, RS = { 92, 26, 0 }, RE = 10, LS = { 92, -26, 0 }, LE = 10,
		RH = { 34, 0, 18 }, RK = -56, LH = { 32, 0, -18 }, LK = -56,
	}) },
	{ t = 0.92, ease = "linear", pose = J({
		Root = { -12, 0, 0 }, P = { 0, -0.5, -0.36 }, W = { -10, 0, 0 }, N = { 12, 0, 0 }, RS = { 90, 26, 0 }, RE = 14, LS = { 90, -26, 0 }, LE = 14,
		RH = { 34, 0, 18 }, RK = -56, LH = { 32, 0, -18 }, LK = -56,
	}) },
}
local kneelKeys: { Key } = { -- one hand into the floor
	{ t = 0.2, ease = "out", pose = J({
		Root = { 6, -14, 0 }, P = { 0, 0, 0 }, W = { 10, -12, 0 }, N = { 14, 14, 0 }, RS = { 176, 0, 14 }, RE = 24, LS = { -20, 0, -34 }, LE = 40,
		RH = { 4, 0, 10 }, RK = -16, LH = { 6, 0, -10 }, LK = -16,
	}) },
	{ t = 0.4, ease = "back", pose = J({
		Root = { -16, 12, 0 }, P = { 0, -1.15, -0.1 }, W = { -36, 10, 0 }, N = { 30, -14, 0 }, RS = { 66, -8, 0 }, RE = 4, LS = { -36, 0, -34 }, LE = 34,
		RH = { 22, 0, 8 }, RK = -112, LH = { 106, 0, -8 }, LK = -98,
	}) },
	{ t = 0.86, ease = "linear", pose = J({
		Root = { -14, 12, 0 }, P = { 0, -1.12, -0.1 }, W = { -34, 10, 0 }, N = { 28, -14, 0 }, RS = { 66, -8, 0 }, RE = 6, LS = { -34, 0, -34 }, LE = 36,
		RH = { 22, 0, 8 }, RK = -110, LH = { 104, 0, -8 }, LK = -96,
	}) },
}
local splitKeys: { Key } = { -- he shrinks into himself and trembles, then tears his arms apart: the doubles step out of him
	{ t = 0.14, ease = "out", pose = J({
		Root = { -10, 0, 0 }, P = { 0, -0.5, 0 }, W = { -16, 0, 0 }, N = { 16, 0, 0 }, RS = { 62, 46, 0 }, RE = 100, LS = { 62, -46, 0 }, LE = 100,
		RH = { 42, 0, 14 }, RK = -66, LH = { 42, 0, -14 }, LK = -66,
	}) },
	{ t = 0.26, ease = "linear", pose = J({
		Root = { -13, 5, 0 }, P = { 0, -0.68, 0 }, W = { -21, 5, 0 }, N = { 20, -5, 0 }, RS = { 58, 52, 0 }, RE = 108, LS = { 66, -52, 0 }, LE = 104,
		RH = { 48, 0, 15 }, RK = -76, LH = { 48, 0, -15 }, LK = -76,
	}) },
	{ t = 0.38, ease = "linear", pose = J({
		Root = { -14, -5, 0 }, P = { 0, -0.76, 0 }, W = { -24, -5, 0 }, N = { 22, 5, 0 }, RS = { 66, 54, 0 }, RE = 110, LS = { 58, -54, 0 }, LE = 112,
		RH = { 51, 0, 15 }, RK = -82, LH = { 51, 0, -15 }, LK = -82,
	}) },
	{ t = 0.47, ease = "linear", pose = J({
		Root = { -17, 3, 0 }, P = { 0, -0.84, 0 }, W = { -27, 3, 0 }, N = { 24, -3, 0 }, RS = { 64, 58, 0 }, RE = 116, LS = { 64, -58, 0 }, LE = 116,
		RH = { 54, 0, 16 }, RK = -88, LH = { 54, 0, -16 }, LK = -88,
	}) },
	{ t = 0.56, ease = "back", pose = J({
		Root = { 9, 0, 0 }, P = { 0, 0.05, 0 }, W = { 15, 0, 0 }, N = { 14, 0, 0 }, RS = { 26, 0, 96 }, RE = 14, LS = { 26, 0, -96 }, LE = 14,
		RH = { 4, 0, 18 }, RK = -16, LH = { 4, 0, -18 }, LK = -16,
	}) },
	{ t = 0.84, ease = "linear", pose = J({
		Root = { 8, 0, 0 }, P = { 0, 0, 0 }, W = { 12, 0, 0 }, N = { 12, 0, 0 }, RS = { 24, 0, 86 }, RE = 20, LS = { 24, 0, -86 }, LE = 20,
		RH = { 6, 0, 17 }, RK = -20, LH = { 6, 0, -17 }, LK = -20,
	}) },
}
local commandKeys: { Key } = { -- calls something up out of the floor: both arms rise slowly
	{ t = 0.2, ease = "out", pose = J({
		Root = { -8, 0, 0 }, P = { 0, -0.55, 0.1 }, W = { -16, 0, 0 }, N = { 14, 0, 0 }, RS = { 24, 0, 18 }, RE = 20, LS = { 24, 0, -18 }, LE = 20,
		RH = { 46, 0, 14 }, RK = -66, LH = { 44, 0, -14 }, LK = -66,
	}) },
	{ t = 0.46, ease = "back", pose = J({
		Root = { 8, 0, 0 }, P = { 0, 0, 0 }, W = { 12, 0, 0 }, N = { 8, 0, 0 }, RS = { 128, 0, 44 }, RE = 42, LS = { 128, 0, -44 }, LE = 42,
		RH = { -4, 0, 12 }, RK = -8, LH = { 6, 0, -12 }, LK = -12,
	}) },
	{ t = 0.84, ease = "linear", pose = J({
		Root = { 9, 0, 0 }, P = { 0, 0, 0 }, W = { 14, 0, 0 }, N = { 10, 0, 0 }, RS = { 134, 0, 48 }, RE = 36, LS = { 134, 0, -48 }, LE = 36,
		RH = { -4, 0, 12 }, RK = -8, LH = { 6, 0, -12 }, LK = -12,
	}) },
}
local pointKeys: { Key } = { -- one arm straight at the enemy and held there
	{ t = 0.16, ease = "out", pose = J({
		Root = { -2, -36, 0 }, P = { 0, -0.35, 0.3 }, W = { 0, -24, 0 }, N = { 2, 52, 0 }, RS = { -24, 0, 18 }, RE = 112, LS = { 76, 16, 0 }, LE = 20,
		RH = { -2, 0, 10 }, RK = -46, LH = { 42, 0, -8 }, LK = -42,
	}) },
	{ t = 0.28, ease = "back", pose = J({
		Root = { -8, 38, 0 }, P = { 0, -0.45, -0.45 }, W = { -4, 30, 0 }, N = { 6, -62, 0 }, RS = { 96, -64, 0 }, RE = 0, LS = { -28, 0, -34 }, LE = 52,
		RH = { -28, -10, 8 }, RK = -20, LH = { 56, 0, -4 }, LK = -52,
	}) },
	{ t = 0.86, ease = "linear", pose = J({
		Root = { -9, 38, 0 }, P = { 0, -0.47, -0.42 }, W = { -5, 30, 0 }, N = { 7, -62, 0 }, RS = { 96, -64, 0 }, RE = 2, LS = { -30, 0, -36 }, LE = 50,
		RH = { -28, -10, 8 }, RK = -20, LH = { 56, 0, -4 }, LK = -52,
	}) },
}
local spinKeys: { Key } = { -- three turns with open arms
	{ t = 0.08, ease = "out", pose = J({
		Root = { -8, -70, 0 }, P = { 0, -0.5, 0 }, W = { -8, -30, 0 }, N = { 0, 30, 0 }, RS = { 60, 60, 0 }, RE = 30, LS = { 40, -40, 0 }, LE = 60,
		RH = { 40, 0, 10 }, RK = -62, LH = { 40, 0, -10 }, LK = -62,
	}) },
	{ t = 0.8, ease = "linear", pose = J({
		Root = { 0, 1080, 0 }, P = { 0, 0.5, 0 }, W = { 4, 10, 0 }, N = { 0, 0, 0 }, RS = { 70, 0, 100 }, RE = 4, LS = { 70, 0, -100 }, LE = 4,
		RH = { 46, 0, 8 }, RK = -84, LH = { -8, 0, -6 }, LK = -18,
	}) },
	{ t = 0.92, ease = "out", pose = J({
		Root = { -6, 1080, 0 }, P = { 0, -0.4, 0 }, W = { -6, 0, 0 }, N = { 6, 0, 0 }, RS = { 40, 0, 60 }, RE = 30, LS = { 40, 0, -60 }, LE = 30,
		RH = { 34, 0, 14 }, RK = -50, LH = { 32, 0, -14 }, LK = -50,
	}) },
}
local leapKeys: { Key } = { -- jumps off, turns over in the air and lands on one fist
	{ t = 0.12, ease = "out", pose = J({
		Root = { -16, 0, 0 }, P = { 0, -0.85, 0 }, W = { -20, 0, 0 }, N = { 18, 0, 0 }, RS = { -46, 0, 18 }, RE = 20, LS = { -46, 0, -18 }, LE = 20,
		RH = { 62, 0, 8 }, RK = -100, LH = { 60, 0, -8 }, LK = -100,
	}) },
	{ t = 0.3, ease = "out", pose = J({
		Root = { 10, 0, 0 }, P = { 0, 0, 0 }, W = { 12, 0, 0 }, N = { 14, 0, 0 }, RS = { 158, 0, 30 }, RE = 16, LS = { 150, 0, -34 }, LE = 16,
		RH = { 24, 0, 6 }, RK = -60, LH = { -14, 0, -6 }, LK = -30,
	}) },
	{ t = 0.66, ease = "linear", pose = J({
		Root = { -340, 0, 0 }, P = { 0, 0.4, 0 }, W = { -16, 0, 0 }, N = { 10, 0, 0 }, RS = { 150, 0, 12 }, RE = 50, LS = { 60, 0, -60 }, LE = 30,
		RH = { 84, 0, 6 }, RK = -110, LH = { 60, 0, -6 }, LK = -96,
	}) },
	{ t = 0.76, ease = "back", pose = J({
		Root = { -376, 10, 0 }, P = { 0, -1.1, 0 }, W = { -34, 8, 0 }, N = { 30, -12, 0 }, RS = { 60, -8, 0 }, RE = 4, LS = { -40, 0, -40 }, LE = 30,
		RH = { 22, 0, 8 }, RK = -110, LH = { 104, 0, -8 }, LK = -96,
	}) },
	{ t = 0.94, ease = "linear", pose = J({
		Root = { -370, 6, 0 }, P = { 0, -0.8, 0 }, W = { -22, 6, 0 }, N = { 20, -10, 0 }, RS = { 48, -6, 0 }, RE = 12, LS = { -30, 0, -34 }, LE = 34,
		RH = { 26, 0, 8 }, RK = -90, LH = { 84, 0, -8 }, LK = -84,
	}) },
}
local blinkKeys: { Key } = { -- gone for a moment, comes out of it with a blow
	{ t = 0.2, ease = "out", pose = J({
		Root = { -26, 0, 0 }, P = { 0, -0.6, -0.2 }, W = { -18, 0, 0 }, N = { 30, 0, 0 }, RS = { 40, 40, 0 }, RE = 104, LS = { 40, -40, 0 }, LE = 104,
		RH = { 66, 0, 6 }, RK = -84, LH = { 14, 0, -6 }, LK = -60,
	}) },
	{ t = 0.42, ease = "back", pose = J({
		Root = { -12, 44, 0 }, P = { 0, -0.5, -0.6 }, W = { -8, 34, 0 }, N = { 10, -66, 0 }, RS = { 74, 0, 74 }, RE = 6, LS = { 30, 0, -50 }, LE = 60,
		RH = { -30, -8, 8 }, RK = -24, LH = { 62, 0, -4 }, LK = -54,
	}) },
	{ t = 0.8, ease = "linear", pose = J({
		Root = { -10, 46, 0 }, P = { 0, -0.48, -0.5 }, W = { -6, 36, 0 }, N = { 8, -70, 0 }, RS = { 60, 0, 86 }, RE = 14, LS = { 26, 0, -50 }, LE = 60,
		RH = { -28, -8, 8 }, RK = -24, LH = { 58, 0, -4 }, LK = -50,
	}) },
}
-- The ice hero: how he rides his wave, how he leads the great sword.
local surfKeys: { Key } = { -- sideways like on a board, the view ahead; held as long as the wave rolls (CombatClient)
	{ t = 0.2, ease = "out", pose = J({
		Root = { -10, 0, 0 }, P = { 0, -0.9, 0 }, W = { -18, 0, 0 }, N = { 16, 0, 0 }, RS = { -50, 0, 30 }, RE = 20, LS = { -50, 0, -30 }, LE = 20,
		RH = { 60, 0, 10 }, RK = -96, LH = { 60, 0, -10 }, LK = -96,
	}) },
	{ t = 0.45, ease = "back", pose = J({
		Root = { 0, -62, 0 }, P = { 0, -0.55, 0 }, W = { -14, 8, 10 }, N = { 4, 56, 0 }, RS = { -14, 0, 84 }, RE = 34, LS = { 24, 0, -98 }, LE = 16,
		RH = { 34, 0, 34 }, RK = -62, LH = { 30, 0, -30 }, LK = -40,
	}) },
	{ t = 0.8, ease = "linear", pose = J({
		Root = { 0, -62, 0 }, P = { 0, -0.6, 0 }, W = { -16, 8, 10 }, N = { 4, 56, 0 }, RS = { -18, 0, 88 }, RE = 30, LS = { 28, 0, -102 }, LE = 12,
		RH = { 36, 0, 34 }, RK = -64, LH = { 32, 0, -30 }, LK = -42,
	}) },
}
local greatKeys: { Key } = { -- the sword grows over his head, a cut to the left, one with a whole turn, then out of a leap into the floor
	{ t = 0.1, ease = "out", pose = J({
		Root = { -6, -20, 0 }, P = { 0, -0.5, 0 }, W = { -8, -14, 0 }, N = { 12, 24, 0 }, RS = { 30, 0, 20 }, RE = 40, LS = { 40, 34, 0 }, LE = 70,
		RH = { 36, 0, 14 }, RK = -56, LH = { 40, 0, -14 }, LK = -56,
	}) },
	{ t = 0.2, ease = "back", pose = J({
		Root = { 6, -36, 0 }, P = { 0, 0, 0 }, W = { 8, -26, 0 }, N = { 4, 46, 0 }, RS = { 150, 0, 38 }, RE = 12, LS = { 118, 40, 0 }, LE = 40,
		RH = { -8, 0, 16 }, RK = -20, LH = { 26, 0, -12 }, LK = -28,
	}) },
	{ t = 0.24, ease = "linear", pose = J({
		Root = { -4, -58, 0 }, P = { 0, -0.4, 0.2 }, W = { -4, -40, 0 }, N = { 4, 70, 0 }, RS = { 92, 0, 78 }, RE = 6, LS = { 80, 60, 0 }, LE = 40,
		RH = { -14, 0, 18 }, RK = -36, LH = { 46, 0, -10 }, LK = -46,
	}) },
	{ t = 0.31, ease = "out", pose = J({
		Root = { -12, 56, 0 }, P = { 0, -0.6, -0.7 }, W = { -10, 42, 0 }, N = { 8, -60, 0 }, RS = { 84, -50, 0 }, RE = 4, LS = { 40, 0, -60 }, LE = 60,
		RH = { -30, 0, 16 }, RK = -26, LH = { 60, 0, -10 }, LK = -58,
	}) },
	{ t = 0.38, ease = "linear", pose = J({
		Root = { -10, 64, 0 }, P = { 0, -0.65, -0.6 }, W = { -10, 48, 0 }, N = { 8, -66, 0 }, RS = { 82, -58, 0 }, RE = 10, LS = { 36, 0, -64 }, LE = 60,
		RH = { -28, 0, 16 }, RK = -30, LH = { 58, 0, -10 }, LK = -58,
	}) },
	{ t = 0.49, ease = "out", pose = J({
		Root = { -8, -330, 0 }, P = { 0, -0.5, -0.3 }, W = { -6, -20, 0 }, N = { 4, 10, 0 }, RS = { 88, 0, 88 }, RE = 2, LS = { 60, 0, -84 }, LE = 20,
		RH = { 30, 0, 26 }, RK = -50, LH = { 26, 0, -26 }, LK = -46,
	}) },
	{ t = 0.54, ease = "out", pose = J({
		Root = { -10, -360, 0 }, P = { 0, -0.9, 0 }, W = { -14, 0, 0 }, N = { 14, 0, 0 }, RS = { 60, 0, 40 }, RE = 20, LS = { 60, 0, -30 }, LE = 40,
		RH = { 58, 0, 10 }, RK = -90, LH = { 56, 0, -10 }, LK = -90,
	}) },
	{ t = 0.63, ease = "out", pose = J({
		Root = { 16, -360, 0 }, P = { 0, 5.4, 0 }, W = { 18, 0, 0 }, N = { -6, 0, 0 }, RS = { 192, -14, 0 }, RE = 12, LS = { 188, 16, 0 }, LE = 16,
		RH = { 20, 0, 8 }, RK = -96, LH = { -16, 0, -8 }, LK = -70,
	}) },
	{ t = 0.71, ease = "linear", pose = J({
		Root = { -24, -360, 0 }, P = { 0, -1.1, -0.5 }, W = { -28, 0, 0 }, N = { 40, 0, 0 }, RS = { 62, -16, 0 }, RE = 4, LS = { 60, 18, 0 }, LE = 6,
		RH = { 106, 0, 12 }, RK = -112, LH = { 24, 0, -12 }, LK = -100,
	}) },
	{ t = 0.9, ease = "linear", pose = J({
		Root = { -22, -360, 0 }, P = { 0, -1.05, -0.5 }, W = { -26, 0, 0 }, N = { 34, 0, 0 }, RS = { 60, -16, 0 }, RE = 6, LS = { 58, 18, 0 }, LE = 8,
		RH = { 104, 0, 12 }, RK = -110, LH = { 24, 0, -12 }, LK = -98,
	}) },
}
local heaveKeys: { Key } = { -- both balls meet over his head, then he pushes the great one away
	{ t = 0.3, ease = "out", pose = J({
		Root = { 10, 0, 0 }, P = { 0, 0, 0.1 }, W = { 14, 0, 0 }, N = { 14, 0, 0 }, RS = { 168, -10, 0 }, RE = 24, LS = { 168, 10, 0 }, LE = 24,
		RH = { -8, 0, 14 }, RK = -20, LH = { 18, 0, -14 }, LK = -24,
	}) },
	{ t = 0.46, ease = "linear", pose = J({
		Root = { 14, 0, 0 }, P = { 0, -0.3, 0.3 }, W = { 20, 0, 0 }, N = { 10, 0, 0 }, RS = { 182, -10, 0 }, RE = 44, LS = { 182, 10, 0 }, LE = 44,
		RH = { 6, 0, 14 }, RK = -50, LH = { 34, 0, -14 }, LK = -50,
	}) },
	{ t = 0.58, ease = "back", pose = J({
		Root = { -18, 0, 0 }, P = { 0, -0.6, -0.8 }, W = { -20, 0, 0 }, N = { 24, 0, 0 }, RS = { 86, -8, 0 }, RE = 4, LS = { 86, 8, 0 }, LE = 4,
		RH = { -34, 0, 12 }, RK = -20, LH = { 70, 0, -12 }, LK = -62,
	}) },
	{ t = 0.86, ease = "linear", pose = J({
		Root = { -16, 0, 0 }, P = { 0, -0.55, -0.7 }, W = { -18, 0, 0 }, N = { 22, 0, 0 }, RS = { 82, -8, 0 }, RE = 8, LS = { 82, 8, 0 }, LE = 8,
		RH = { -32, 0, 12 }, RK = -22, LH = { 66, 0, -12 }, LK = -60,
	}) },
}

local accelKeys: { Key } = { -- gathers it at the hip while the ring spins up behind him, then both palms ahead
	{ t = 0.12, ease = "out", pose = J({
		Root = { 0, 34, 0 }, P = { 0, -0.7, 0.2 }, W = { -6, 26, 0 }, N = { 0, -56, 0 }, RS = { -14, 0, 20 }, RE = 96, LS = { 52, 56, 0 }, LE = 84,
		RH = { 30, 0, 14 }, RK = -62, LH = { 34, 0, -14 }, LK = -58,
	}) },
	{ t = 0.37, ease = "linear", pose = J({
		Root = { -4, 44, 0 }, P = { 0, -0.95, 0.35 }, W = { -10, 32, 0 }, N = { 4, -70, 0 }, RS = { -26, 0, 20 }, RE = 104, LS = { 50, 62, 0 }, LE = 92,
		RH = { 34, 0, 16 }, RK = -74, LH = { 40, 0, -16 }, LK = -68,
	}) },
	{ t = 0.43, ease = "back", pose = J({
		Root = { -8, 0, 0 }, P = { 0, -0.55, -0.5 }, W = { -6, 0, 0 }, N = { 8, 0, 0 }, RS = { 98, -14, 0 }, RE = 4, LS = { 98, 14, 0 }, LE = 4,
		RH = { -26, 0, 8 }, RK = -20, LH = { 54, 0, -6 }, LK = -56,
	}) },
	{ t = 0.86, ease = "linear", pose = J({
		Root = { -5, 0, 0 }, P = { 0, -0.6, 0.15 }, W = { -2, 0, 0 }, N = { 6, 0, 0 }, RS = { 96, -14, 0 }, RE = 10, LS = { 96, 14, 0 }, LE = 10,
		RH = { -30, 0, 8 }, RK = -16, LH = { 50, 0, -6 }, LK = -58,
	}) },
	{ t = 1, ease = "in", pose = J({ Root = { 0, 0, 0 }, P = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 }, RS = { 0, 0, 4 }, RE = 8, LS = { 0, 0, -4 }, LE = 8, RH = { 0, 0, 0 }, RK = 0, LH = { 0, 0, 0 }, LK = 0 }) },
}
-- The wind hero: throws his cloak off, clenches the air in his fist, opens the cloak into wings (held while he flies, CombatClient).
local looseKeys: { Key } = {
	{ t = 0.16, ease = "out", pose = J({
		Root = { -8, 40, 0 }, P = { 0, -0.6, 0.2 }, W = { -12, 30, 0 }, N = { 6, -60, 0 }, RS = { 40, 0, 60 }, RE = 96, LS = { 96, 44, 0 }, LE = 70,
		RH = { -8, 0, 12 }, RK = -44, LH = { 44, 0, -10 }, LK = -52,
	}) },
	{ t = 0.4, ease = "back", pose = J({
		Root = { -10, -34, 0 }, P = { 0, -0.6, -0.6 }, W = { -14, -30, 0 }, N = { 10, 52, 0 }, RS = { 104, -10, 0 }, RE = 4, LS = { -40, 0, -52 }, LE = 16,
		RH = { 58, 0, 6 }, RK = -58, LH = { -30, 0, -10 }, LK = -22,
	}) },
	{ t = 0.84, ease = "linear", pose = J({
		Root = { -8, -30, 0 }, P = { 0, -0.55, -0.5 }, W = { -10, -26, 0 }, N = { 8, 46, 0 }, RS = { 96, -6, 0 }, RE = 10, LS = { -34, 0, -48 }, LE = 20,
		RH = { 54, 0, 6 }, RK = -54, LH = { -28, 0, -10 }, LK = -22,
	}) },
}
local clenchKeys: { Key } = {
	{ t = 0.22, ease = "out", pose = J({
		Root = { 2, 24, 0 }, P = { 0, -0.2, 0 }, W = { 4, 14, 0 }, N = { -4, -38, 0 }, RS = { 98, -20, 0 }, RE = 6, LS = { -10, 0, -20 }, LE = 24,
		RH = { -10, 0, 8 }, RK = -16, LH = { 18, 0, -8 }, LK = -26,
	}) },
	{ t = 0.34, ease = "back", pose = J({
		Root = { -2, 10, 0 }, P = { 0, -0.35, 0 }, W = { -4, 6, 0 }, N = { 10, -16, 0 }, RS = { 82, -10, 0 }, RE = 84, LS = { -16, 0, -26 }, LE = 34,
		RH = { -12, 0, 10 }, RK = -24, LH = { 22, 0, -10 }, LK = -34,
	}) },
	{ t = 0.86, ease = "linear", pose = J({
		Root = { -3, 8, 0 }, P = { 0, -0.38, 0 }, W = { -6, 4, 0 }, N = { 12, -12, 0 }, RS = { 78, -8, 0 }, RE = 92, LS = { -18, 0, -28 }, LE = 36,
		RH = { -12, 0, 10 }, RK = -26, LH = { 22, 0, -10 }, LK = -36,
	}) },
}
local spreadKeys: { Key } = {
	{ t = 0.18, ease = "out", pose = J({
		Root = { -18, 0, 0 }, P = { 0, -1, 0 }, W = { -24, 0, 0 }, N = { 26, 0, 0 }, RS = { 40, 30, 0 }, RE = 96, LS = { 40, -30, 0 }, LE = 96,
		RH = { 62, 0, 10 }, RK = -98, LH = { 62, 0, -10 }, LK = -98,
	}) },
	{ t = 0.36, ease = "back", pose = J({
		Root = { 6, 0, 0 }, P = { 0, 0.4, 0 }, W = { 14, 0, 0 }, N = { 8, 0, 0 }, RS = { 30, 0, 104 }, RE = 4, LS = { 30, 0, -104 }, LE = 4,
		RH = { -14, 0, 8 }, RK = -16, LH = { 10, 0, -8 }, LK = -40,
	}) },
	{ t = 0.6, ease = "linear", pose = J({
		Root = { -70, 0, 0 }, P = { 0, 0, 0 }, W = { 6, 0, 0 }, N = { 52, 0, 0 }, RS = { -12, 0, 62 }, RE = 10, LS = { -12, 0, -62 }, LE = 10,
		RH = { -10, 0, 5 }, RK = -10, LH = { 4, 0, -5 }, LK = -28,
	}) },
	{ t = 0.8, ease = "linear", pose = J({
		Root = { -70, 0, 0 }, P = { 0, 0, 0 }, W = { 6, 0, 0 }, N = { 52, 0, 0 }, RS = { -12, 0, 62 }, RE = 10, LS = { -12, 0, -62 }, LE = 10,
		RH = { -10, 0, 5 }, RK = -10, LH = { 4, 0, -5 }, LK = -28,
	}) },
}

Moves.poses = {
	cross = cross, uppercut = uppercut, kick = spinKick, palm = palmBlast, sky = skyCall, ward = wardKeys, slam = iceSlam, sweep = iceSweep, crescent = iceCrescent, axe = iceAxe,
	rise = fireRise, hammer = atomHammer, critical = atomCritical, nuke = nukeKeys, throw = throwKeys, pull = pullKeys, stomp = stompKeys, clap = clapKeys, kneel = kneelKeys,
	command = commandKeys, point = pointKeys, spin = spinKeys, leap = leapKeys, blink = blinkKeys, dash = dashKeys, split = splitKeys, birth = dragonBirth,
	surf = surfKeys, great = greatKeys, heave = heaveKeys, accel = accelKeys, loose = looseKeys, clench = clenchKeys, spread = spreadKeys,
} :: { [string]: { Key } }

-- The four blows of the newer heroes.
type Blow = { any }
local function blows(list: { Blow }): { Move } -- { pose, left?, duration, impact, lock, damage, push, lift, dash, more? }
	local out: any = {}
	for i, b in list do
		local keys = Moves.poses[b[1]]
		local move = { duration = b[3], impact = b[4], lock = b[5], damage = b[6], push = b[7], lift = b[8], dash = b[9], limb = if b[2] then "L" else "R", keys = if b[2] then mirror(keys) else keys, heavy = if i == 4 then true else nil }
		for key, value in b[10] or {} do (move :: any)[key] = value end
		table.insert(out, move)
	end
	return out
end
Moves.kits.spear = blows({ { "throw", false, 0.42, 0.14, 0.24, 0, 0, 0, 0 } }) -- the hero sends off one of the spears behind his back
Moves.kits.storm = blows({ -- second presses of the lightning hero: calls the bolt into the rod, second and third beat of the drums
	{ "nuke", false, 0.62, 0.35, 0.34, 0, 0, 0, 0 }, { "uppercut", false, 0.5, 0.2, 0.42, 0, 0, 0, 0 }, { "hammer", false, 0.62, 0.28, 0.5, 0, 0, 0, 0 },
})
Moves.kits.dawn = blows({ -- second presses of the light hero: calls the feathers home, the next dash, the stained glass flies apart
	{ "pull", false, 0.6, 0.1, 0.35, 0, 0, 0, 0 }, { "dash", false, 0.4, 0.06, 0.28, 0, 0, 0, 0 }, { "palm", false, 0.6, 0.18, 0.4, 0, 0, 0, 0 },
})
Moves.kits.fiend = blows({ -- second presses of the demon: throws the one he holds, closes his hand round the heart, crushes it, goes back through the gates
	{ "heave", false, 0.6, 0.12, 0.42, 0, 0, 0, 0 }, { "clench", false, 0.5, 0.12, 0.4, 0, 0, 0, 0 }, { "clench", false, 0.7, 0.12, 0.5, 0, 0, 0, 0 }, { "dash", false, 0.4, 0.06, 0.5, 0, 0, 0, 0 },
})
Moves.kits.demon = blows({
	{ "sweep", false, 0.46, 0.17, 0.36, 5, 8, 0, 14, { reach = { 8, 8, 10 } } },
	{ "sweep", true, 0.46, 0.17, 0.36, 5, 8, 0, 14, { reach = { 8, 8, 10 } } },
	{ "axe", false, 0.62, 0.28, 0.5, 8, 10, 18, 16, { reach = { 8, 9, 11 }, limb = "F" } },
	{ "blink", false, 0.8, 0.3, 1.05, 14, 70, 34, 34, { reach = { 10, 9, 12 } } },
})
Moves.kits.bolt = blows({
	{ "cross", false, 0.36, 0.1, 0.24, 3, 10, 0, 20 },
	{ "cross", true, 0.36, 0.1, 0.24, 3, 10, 0, 20 },
	{ "uppercut", false, 0.46, 0.17, 0.36, 7, 10, 28, 18 },
	{ "kick", false, 0.72, 0.28, 0.95, 13, 85, 36, 40, { limb = "F" } },
})
Moves.kits.water = blows({
	{ "palm", false, 0.62, 0.26, 0.46, 6, 16, 0, 12, { reach = { 8, 8, 11 } } },
	{ "sweep", true, 0.5, 0.2, 0.4, 6, 12, 0, 12, { reach = { 9, 8, 11 } } },
	{ "crescent", false, 0.54, 0.21, 0.44, 7, 12, 14, 12, { reach = { 9, 8, 11 }, limb = "F" } },
	{ "uppercut", false, 0.84, 0.33, 1.1, 15, 60, 60, 26, { reach = { 10, 10, 11 } } },
})
Moves.kits.earth = blows({
	{ "cross", false, 0.6, 0.2, 0.5, 8, 14, 0, 18, { reach = { 8, 8, 11 } } },
	{ "cross", true, 0.6, 0.2, 0.5, 8, 14, 0, 18, { reach = { 8, 8, 11 } } },
	{ "hammer", false, 0.84, 0.4, 0.72, 12, 10, 26, 16, { reach = { 10, 9, 12 } } },
	{ "stomp", false, 0.95, 0.36, 1.35, 18, 80, 55, 0, { reach = { 20, 9, 20 }, around = true, limb = "F" } },
})
Moves.kits.wind = blows({
	{ "crescent", false, 0.42, 0.16, 0.3, 4, 14, 0, 14, { reach = { 8, 8, 12 }, limb = "F" } },
	{ "crescent", true, 0.42, 0.16, 0.3, 4, 14, 0, 14, { reach = { 8, 8, 12 }, limb = "F" } },
	{ "axe", false, 0.56, 0.25, 0.45, 6, 8, 34, 14, { reach = { 8, 10, 12 }, limb = "F" } },
	{ "kick", false, 0.74, 0.3, 1, 12, 110, 44, 30, { reach = { 10, 9, 12 }, limb = "F" } },
})
Moves.kits.light = blows({
	{ "sweep", false, 0.44, 0.17, 0.34, 5, 10, 0, 16, { reach = { 8, 8, 12 } } },
	{ "sweep", true, 0.44, 0.17, 0.34, 5, 10, 0, 16, { reach = { 8, 8, 12 } } },
	{ "rise", false, 0.72, 0.23, 0.55, 7, 8, 30, 16, { reach = { 8, 10, 11 } } },
	{ "slam", false, 0.9, 0.46, 1.1, 14, 70, 34, 0, { reach = { 12, 9, 16 } } },
})
Moves.kits.void = blows({ -- the long blade reaches further than a fist
	{ "sweep", false, 0.44, 0.17, 0.34, 6, 10, 0, 16, { reach = { 9, 8, 13 } } },
	{ "sweep", true, 0.44, 0.17, 0.34, 6, 10, 0, 16, { reach = { 9, 8, 13 } } },
	{ "rise", false, 0.66, 0.21, 0.5, 7, 8, 30, 16, { reach = { 8, 10, 12 } } },
	{ "axe", false, 0.76, 0.32, 0.98, 13, 80, 36, 18, { reach = { 10, 10, 16 } } },
})
Moves.kits.poison = blows({
	{ "point", false, 0.42, 0.12, 0.32, 4, 8, 0, 14, { reach = { 7, 8, 12 } } },
	{ "point", true, 0.42, 0.12, 0.32, 4, 8, 0, 14, { reach = { 7, 8, 12 } } },
	{ "sweep", false, 0.5, 0.19, 0.42, 5, 8, 10, 12, { reach = { 9, 8, 11 } } },
	{ "axe", false, 0.8, 0.36, 1.05, 10, 50, 36, 18, { reach = { 9, 9, 13 }, limb = "F" } },
})

-- What the bosses do to a player. The dragon of the cave: a bolt, the head slam, the breath, the ring on the floor.
Moves.kits.boss = {
	{ duration = 1, impact = 0, lock = 0, damage = 14, push = 16, lift = 14, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 26, heavy = true, push = 70, lift = 40, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 12, push = 12, lift = 6, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 16, push = 26, lift = 26, dash = 0, limb = "R", keys = cross },
	-- and the lord of the eclipse: the fists, the ring, the ray, a meteor, the black hole, the thorns
	{ duration = 1, impact = 0, lock = 0, damage = 32, heavy = true, push = 66, lift = 42, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 18, push = 28, lift = 40, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 17, push = 12, lift = 10, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 20, push = 30, lift = 28, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 38, heavy = true, push = 70, lift = 44, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 22, push = 18, lift = 58, dash = 0, limb = "R", keys = cross },
} :: { Move }

-- The fire doubles: two simple blows, much weaker than those of the hero. The third one is his: he sends them off.
Moves.kits.clone = {
	{ duration = 0.5, impact = 0.17, lock = 0.62, damage = 2, push = 5, lift = 0, dash = 0, limb = "R", keys = cross },
	{ duration = 0.56, impact = 0.2, lock = 0.85, damage = 3, push = 8, lift = 6, dash = 0, limb = "L", keys = mirror(uppercut) },
	{ duration = 0.75, impact = 0.2, lock = 0.45, damage = 0, push = 0, lift = 0, dash = 0, limb = "R", keys = clapKeys },
} :: { Move }

-- Training dummies fight back with the plain combo, but gently.
Moves.kits.dummy = {
	{ duration = 0.5, impact = 0.17, lock = 0.8, damage = 3, push = 6, lift = 0, dash = 0, limb = "R", keys = cross },
	{ duration = 0.5, impact = 0.17, lock = 0.8, damage = 3, push = 6, lift = 0, dash = 0, limb = "L", keys = mirror(cross) },
	{ duration = 0.58, impact = 0.22, lock = 0.95, damage = 4, push = 6, lift = 14, dash = 0, limb = "R", keys = uppercut },
	{ duration = 0.85, impact = 0.34, lock = 2.4, damage = 8, heavy = true, push = 34, lift = 24, dash = 0, limb = "F", keys = spinKick },
} :: { Move }
local function still(pitch: number): V return { pitch, 0, 0 } end
-- Whole-body pose of a dummy; `walk` goes from 0 to 1, `step` is the phase of the stride.
function Moves.dummy(time: number, walk: number, step: number, peaceful: boolean): Pose
	local breath, swing = math.sin(time * 2), math.sin(step) * walk
	local pose: Pose = {
		Root = still(-5 * walk), P = { 0, -0.04 - 0.03 * breath, 0 }, W = still(2 * breath), N = still(-breath),
		RH = still(38 * swing), RK = still(-8 - 34 * math.max(math.cos(step), 0) * walk), LH = still(-38 * swing), LK = still(-8 - 34 * math.max(-math.cos(step), 0) * walk),
	}
	if peaceful then
		pose.RS, pose.RE, pose.LS, pose.LE = { -30 * swing, 0, 5 }, still(10), { 30 * swing, 0, -5 }, still(10)
	else -- fists up
		pose.RS, pose.RE, pose.LS, pose.LE = { 38 + 3 * breath, 22, 8 }, still(98), { 46 + 3 * breath, -22, -8 }, still(86)
	end
	return pose
end

-- What a hit leaves on the victim.
Moves.burn = { damage = 2, ticks = 6, interval = 0.5 }
Moves.cold = { slow = 2.5, speed = 8, freeze = 1.3, shatter = 8, immune = 6 } -- a heavy power of the ice hero freezes, the next hit breaks the ice
Moves.poison = { damage = 2, ticks = 5, interval = 0.6 } -- every hit adds three ticks
Moves.traits = { -- what a hero can do without any power. speed: 16 is ordinary, guard: part of the damage, regain: health per second
	dragon = { guard = 0.76 }, demon = { speed = 17, guard = 0.9 }, bolt = { speed = 20 }, water = {}, earth = { speed = 15.5, guard = 0.7 }, wind = { speed = 19, jump = 12 }, light = { speed = 17, regain = 1.5 }, poison = { speed = 17 }, void = { speed = 18, guard = 0.92 },
} :: { [string]: { [string]: number } }
Moves.charge = { max = 5, time = 6, damage = 6 } -- one charge per hit, a heavy atom hit sets them all off

function Moves.get(kind: string?, index: number): Move
	local kit = if kind then Moves.kits[kind] else nil
	return kit and kit[index] or Moves.list[index]
end

Moves.flinch = { -- victim reaction
	Root = { 14, 12, 0 }, P = { 0, -0.1, 0.3 }, W = { 18, 14, 6 }, N = { 26, 18, 8 },
	RS = { 35, 0, 35 }, RE = { 45, 0, 0 }, LS = { 30, 0, -35 }, LE = { 50, 0, 0 },
} :: Pose

local function ease(kind: string, x: number): number
	if kind == "out" then return 1 - (1 - x) ^ 3 end
	if kind == "back" then local y = x - 1 return 1 + 2.4 * y * y * y + 1.4 * y * y end
	return x
end

-- Pose at time t (0..1). `previous` is the pose the last hit ended on, so chained hits flow together.
local function sampleKeys(keys: { Key }, t: number, previous: Pose?): Pose
	local fromTime, from = 0, previous or keys[1].pose
	for _, key in keys do
		if t < key.t then
			local alpha = ease(key.ease, (t - fromTime) / (key.t - fromTime))
			local out: Pose = {}
			for joint, b in key.pose do
				local a = from[joint] or { 0, 0, 0 }
				out[joint] = { a[1] + (b[1] - a[1]) * alpha, a[2] + (b[2] - a[2]) * alpha, a[3] + (b[3] - a[3]) * alpha }
			end
			return out
		end
		fromTime, from = key.t, key.pose
	end
	return from
end

function Moves.along(keys: { Key }, t: number): Pose return sampleKeys(keys, t) end
function Moves.sample(index: number, t: number, previous: Pose?, kind: string?): Pose
	return sampleKeys(Moves.get(kind, index).keys, t, previous)
end

-- Whole-body pose of somebody in the glass cube, `age` seconds after the throw; every second one looks the other way first.
function Moves.captive(age: number, number: number): Pose
	local pose = table.clone(sampleKeys(if number % 2 == 0 then captiveMirrored else captiveKeys, age, nil)) -- behind the last key it is the key itself
	local kick, tremble = math.sin(age * 5.2 + number), if age > 3.3 then 3.5 * math.sin(age * 47 + number) else 0
	for joint, amount in { RH = 9, LH = -9, RK = -8, LK = 8, RS = 4, LS = -4 } do -- nothing under the feet
		local v = pose[joint]
		pose[joint] = { v[1] + amount * kick + tremble, v[2], v[3] }
	end
	return pose
end

-- Dragon stance ----------------------------------------------------------------
-- Fighter guard: both fists in front of the chest, face open. Angles solved so that both feet rest on the floor.
local stanceA: Pose = {
	Root = { 0, -24, 0 },
	P = { 0, -0.42, 0 },
	W = { -6, -6, 0 },
	LS = { 52, 26, 0 },
	LE = { 56, 0, 0 },
	RS = { 0, 33, 24 },
	RE = { 111, 0, 0 },
	LH = { 53, 14, -9 },
	LK = { -54, 0, 0 },
	RH = { -23, -16, 18 },
	RK = { -43, 0, 0 },
	N = { 4, 27, 0 },
}
local stanceB: Pose = { -- other end of the slow sway
	Root = { 0, -27, 0 },
	P = { 0, -0.52, 0.03 },
	W = { -9, -8, 0 },
	LS = { 54, 32, 0 },
	LE = { 56, 0, 0 },
	RS = { 0, 38, 26 },
	RE = { 113, 0, 0 },
	LH = { 59, 14, -9 },
	LK = { -60, 0, 0 },
	RH = { -22, -16, 18 },
	RK = { -50, 0, 0 },
	N = { 6, 32, 0 },
}
local stanceRun: Pose = { -- arms only, the legs keep running
	W = { -8, -6, 0 },
	LS = { 54, 0, -5 },
	LE = { 56, 0, 0 },
	RS = { 0, 8, 22 },
	RE = { 114, 0, 0 },
	N = { 6, 6, 0 },
}
local stanceEnter: { Key } = {
	{ t = 0.28, ease = "out", pose = { -- coil up, arms crossed
		Root = { -10, 20, 0 }, P = { 0, -0.8, 0 }, W = { -18, 22, 0 }, N = { -10, -20, 0 },
		LS = { 62, -38, 0 }, LE = { 96, 0, 0 }, RS = { 62, 38, 0 }, RE = { 96, 0, 0 },
		LH = { 61, 0, -14 }, LK = { -121, 0, 0 }, RH = { 46, 0, 14 }, RK = { -117, 0, 0 },
	} },
	{ t = 0.6, ease = "out", pose = { -- both dragons sweep out wide
		Root = { 6, -18, 0 }, P = { 0, -0.2, 0 }, W = { 12, -14, 0 }, N = { 8, 26, 0 },
		LS = { 40, 0, -98 }, LE = { 12, 0, 0 }, RS = { 60, 0, 112 }, RE = { 12, 0, 0 },
		LH = { 32, 14, -14 }, LK = { -39, 0, 0 }, RH = { -17, -14, 20 }, RK = { -45, 0, 0 },
	} },
	{ t = 1, ease = "back", pose = stanceA },
}

-- Ice stance: a backflip, then hovering low over the clouds with an orb at each side.
local iceA: Pose = {
	Root = { 3, 0, 0 }, P = { 0, 0.75, 0 }, W = { 4, 0, 0 }, N = { -4, 0, 0 },
	LS = { 18, 0, -62 }, LE = { 24, 0, 0 }, RS = { 18, 0, 62 }, RE = { 24, 0, 0 },
	LH = { 30, 0, -5 }, LK = { -52, 0, 0 }, RH = { -4, 0, 6 }, RK = { -34, 0, 0 },
}
local iceB: Pose = {
	Root = { -2, 0, 0 }, P = { 0, 1.05, 0 }, W = { -2, 0, 0 }, N = { 4, 0, 0 },
	LS = { 26, 0, -74 }, LE = { 14, 0, 0 }, RS = { 26, 0, 74 }, RE = { 14, 0, 0 },
	LH = { 24, 0, -6 }, LK = { -42, 0, 0 }, RH = { -8, 0, 7 }, RK = { -44, 0, 0 },
}
local iceRun: Pose = {
	W = { -6, 0, 0 }, N = { 6, 0, 0 },
	LS = { -14, 0, -52 }, LE = { 18, 0, 0 }, RS = { -14, 0, 52 }, RE = { 18, 0, 0 },
}
local iceEnter: { Key } = {
	{ t = 0.22, ease = "out", pose = { -- crouch, arms wrapped
		Root = { -14, 0, 0 }, P = { 0, -0.8, 0 }, W = { -20, 0, 0 }, N = { -12, 0, 0 },
		LS = { 58, -40, 0 }, LE = { 92, 0, 0 }, RS = { 58, 40, 0 }, RE = { 92, 0, 0 },
		LH = { 61, 0, -10 }, LK = { -110, 0, 0 }, RH = { 57, 0, 10 }, RK = { -112, 0, 0 },
	} },
	{ t = 0.46, ease = "out", pose = { -- backflip, tucked
		Root = { 190, 0, 0 }, P = { 0, 5.2, 0 }, W = { -14, 0, 0 }, N = { -10, 0, 0 },
		LS = { 40, 0, -60 }, LE = { 30, 0, 0 }, RS = { 40, 0, 60 }, RE = { 30, 0, 0 },
		LH = { 82, 0, -6 }, LK = { -100, 0, 0 }, RH = { 70, 0, 6 }, RK = { -90, 0, 0 },
	} },
	{ t = 0.68, ease = "linear", pose = { -- lands low
		Root = { 350, 0, 0 }, P = { 0, -0.7, 0 }, W = { -14, 0, 0 }, N = { 12, 0, 0 },
		LS = { 10, 0, -84 }, LE = { 10, 0, 0 }, RS = { 10, 0, 84 }, RE = { 10, 0, 0 },
		LH = { 60, 0, -12 }, LK = { -100, 0, 0 }, RH = { 48, 0, 12 }, RK = { -100, 0, 0 },
	} },
	{ t = 1, ease = "out", pose = {
		Root = { 363, 0, 0 }, P = iceA.P, W = iceA.W, N = iceA.N, LS = iceA.LS, LE = iceA.LE, RS = iceA.RS, RE = iceA.RE,
		LH = iceA.LH, LK = iceA.LK, RH = iceA.RH, RK = iceA.RK,
	} },
}

-- Atom stance: floats upright, the right palm carries the nucleus, the left arm hangs open behind.
local atomA: Pose = {
	Root = { 4, 14, 0 }, P = { 0, 0.55, 0 }, W = { 2, 6, 0 }, N = { -6, -18, 0 },
	RS = { 34, 0, 16 }, RE = { 74, 0, 0 }, LS = { -26, 0, -30 }, LE = { 26, 0, 0 },
	RH = { 22, 0, 4 }, RK = { -44, 0, 0 }, LH = { -8, 0, -6 }, LK = { -22, 0, 0 },
}
local atomB: Pose = {
	Root = { 2, 12, 0 }, P = { 0, 0.85, 0 }, W = { 0, 8, 0 }, N = { -2, -18, 0 },
	RS = { 40, 0, 18 }, RE = { 68, 0, 0 }, LS = { -30, 0, -36 }, LE = { 20, 0, 0 },
	RH = { 18, 0, 5 }, RK = { -36, 0, 0 }, LH = { -11, 0, -7 }, LK = { -28, 0, 0 },
}
local atomRun: Pose = {
	W = { -4, 8, 0 }, N = { 4, -8, 0 },
	RS = { 30, 0, 18 }, RE = { 80, 0, 0 }, LS = { -36, 0, -30 }, LE = { 22, 0, 0 },
}
local atomEnter: { Key } = {
	{ t = 0.36, ease = "out", pose = { -- curls up around the reaction
		Root = { -12, 0, 0 }, P = { 0, -0.7, 0 }, W = { -22, 0, 0 }, N = { -18, 0, 0 },
		LS = { 66, -34, 0 }, LE = { 88, 0, 0 }, RS = { 66, 34, 0 }, RE = { 88, 0, 0 },
		LH = { 58, 0, -10 }, LK = { -106, 0, 0 }, RH = { 54, 0, 10 }, RK = { -104, 0, 0 },
	} },
	{ t = 0.6, ease = "out", pose = { -- thrown open
		Root = { 12, 0, 0 }, P = { 0, 2.2, 0 }, W = { 16, 0, 0 }, N = { 20, 0, 0 },
		LS = { 10, 0, -112 }, LE = { 8, 0, 0 }, RS = { 10, 0, 112 }, RE = { 8, 0, 0 },
		LH = { -6, 0, -14 }, LK = { -30, 0, 0 }, RH = { 14, 0, 14 }, RK = { -46, 0, 0 },
	} },
	{ t = 1, ease = "out", pose = atomA },
}
Moves.ATOM_BURST = 0.48 -- seconds into the atom entrance

type StanceData = { enter: { Key }, time: number, a: Pose, b: Pose, run: Pose }
Moves.stances = {
	dragon = { enter = stanceEnter, time = 0.95, a = stanceA, b = stanceB, run = stanceRun },
	atom = { enter = atomEnter, time = 1.2, a = atomA, b = atomB, run = atomRun },
	ice = { enter = iceEnter, time = 1.4, a = iceA, b = iceB, run = iceRun },
} :: { [string]: StanceData }
Moves.ICE_FLARE, Moves.ICE_LAND = 0.31, 0.95 -- seconds into the ice entrance

-- The newer heroes: how each of them stands. `lean` turns a pose into the other end of its slow sway.
local function lean(pose: Pose, change: any): Pose
	local out: Pose = {}
	for joint, v in pose do
		local d = change[joint]
		out[joint] = if d == nil then v elseif type(d) == "number" then { v[1] + d, v[2], v[3] } else { v[1] + d[1], v[2] + d[2], v[3] + d[3] }
	end
	return out
end
local LEFT_FORWARD = { LH = { 53, 14, -9 }, LK = { -54, 0, 0 }, RH = { -23, -16, 18 }, RK = { -43, 0, 0 } }
local RIGHT_FORWARD = { RH = { 53, -14, 9 }, RK = { -54, 0, 0 }, LH = { -23, 16, -18 }, LK = { -43, 0, 0 } }
local LOWER_LEFT, LOWER_RIGHT = { P = { 0, -0.1, 0.03 }, LH = 6, LK = -6, RH = 1, RK = -7 }, { P = { 0, -0.1, 0.03 }, RH = 6, RK = -6, LH = 1, LK = -7 }
local function with(a: any, b: any): any
	local out = table.clone(a)
	for key, value in b do out[key] = value end
	return out
end
local COIL = J({ -- low, arms round the chest
	Root = { -12, 0, 0 }, P = { 0, -0.8, 0 }, W = { -20, 0, 0 }, N = { -14, 0, 0 }, LS = { 62, -38, 0 }, LE = 92, RS = { 62, 38, 0 }, RE = 92,
	LH = { 60, 0, -12 }, LK = -112, RH = { 54, 0, 12 }, RK = -112,
})
local function burst(change: any): Pose -- thrown open
	return J(with({
		Root = { 10, 0, 0 }, P = { 0, 0.1, 0 }, W = { 16, 0, 0 }, N = { 18, 0, 0 }, LS = { 24, 0, -104 }, LE = 14, RS = { 24, 0, 104 }, RE = 14,
		LH = { 4, 0, -16 }, LK = -16, RH = { 0, 0, 16 }, RK = -12,
	}, change))
end
local function newStance(time: number, a: Pose, change: any, run: Pose, open: any)
	return { enter = { { t = 0.32, ease = "out", pose = COIL }, { t = 0.58, ease = "out", pose = burst(open) }, { t = 1, ease = "back", pose = a } }, time = time, a = a, b = lean(a, change), run = run }
end
Moves.stances.demon = newStance(1.15, J(with({ -- hunched, claws ready
	Root = { 0, -24, 0 }, P = { 0, -0.42, 0 }, W = { -22, -4, 0 }, N = { 22, 26, 0 }, RS = { 26, 0, 34 }, RE = 66, LS = { 50, 0, -30 }, LE = 60,
}, LEFT_FORWARD)), with({ W = -4, N = 4, RS = { 10, 0, 6 }, RE = 8, LS = { -8, 0, -6 }, LE = 10 }, LOWER_LEFT), J({ W = { -18, 0, 0 }, N = { 16, 0, 0 }, RS = { -30, 0, 34 }, RE = 50, LS = { -30, 0, -34 }, LE = 50 }), { W = { -10, 0, 0 }, N = { 34, 0, 0 } })
Moves.stances.bolt = newStance(0.8, J(with({ -- about to run
	Root = { 0, 24, 0 }, P = { 0, -0.42, 0 }, W = { -14, 8, 0 }, N = { 12, -30, 0 }, RS = { 54, -18, 0 }, RE = 92, LS = { -36, 0, -18 }, LE = 88,
}, RIGHT_FORWARD)), with({ W = -3, RS = { -14, 0, 0 }, LS = { 14, 0, 0 } }, LOWER_RIGHT), J({ W = { -20, 0, 0 }, N = { 18, 0, 0 }, RS = { -58, 0, 14 }, RE = 16, LS = { -58, 0, -14 }, LE = 16 }), {})
Moves.stances.water = newStance(1.1, J(with({ -- hands flow around each other
	Root = { 0, -22, 0 }, P = { 0, -0.42, 0 }, W = { -4, -6, 0 }, N = { 4, 26, 0 }, RS = { 118, -8, 22 }, RE = 48, LS = { 44, 12, -28 }, LE = 34,
}, LEFT_FORWARD)), with({ RS = { -36, -8, 8 }, RE = -10, LS = { 38, -8, -6 }, LE = -6 }, LOWER_LEFT), J({ W = { -6, 0, 0 }, N = { 6, 0, 0 }, RS = { -20, 0, 48 }, RE = 22, LS = { -20, 0, -48 }, LE = 22 }), { P = { 0, 0.5, 0 } })
Moves.stances.earth = newStance(1.25, J({ -- rooted to the floor, fists at the hips
	Root = { 0, 0, 0 }, P = { 0, -0.55, 0.17 }, W = { -4, 0, 0 }, N = { 2, 0, 0 }, RS = { -26, 0, 22 }, RE = 98, LS = { -26, 0, -22 }, LE = 98,
	RH = { 40, 0, 26 }, RK = -62, LH = { 40, 0, -26 }, LK = -62,
}), { P = { 0, -0.08, 0.02 }, W = 4, N = -3, RS = { 6, 0, 6 }, LS = { 6, 0, -6 }, RH = 5, RK = -6, LH = 5, LK = -6 }, J({ W = { -10, 0, 0 }, N = { 8, 0, 0 }, RS = { 20, 0, 26 }, RE = 92, LS = { 20, 0, -26 }, LE = 92 }), { RS = { 150, 0, 40 }, LS = { 150, 0, -40 } })
Moves.stances.wind = newStance(1.2, J({ -- hangs a little above the floor, one hand behind his back, the wind carries him
	Root = { 4, -10, 0 }, P = { 0, 0.62, 0 }, W = { 5, -4, 0 }, N = { -4, 12, 0 }, RS = { 14, 0, 26 }, RE = 20, LS = { -28, 0, -14 }, LE = 64,
	RH = { 16, 0, 3 }, RK = -42, LH = { -6, 0, -3 }, LK = -12,
}), { P = { 0, 0.34, 0 }, Root = -3, RS = { 6, 0, 8 }, LS = { 4, 0, -4 }, RH = -5, RK = 9, LH = -3, LK = -7 }, J({ W = { -20, 0, 0 }, N = { 20, 0, 0 }, RS = { -52, 0, 26 }, RE = 12, LS = { -52, 0, -26 }, LE = 12 }), { P = { 0, 2.2, 0 } })
Moves.stances.light = newStance(1.3, J({ -- hangs in the air with open palms
	Root = { 3, 0, 0 }, P = { 0, 0.85, 0 }, W = { 3, 0, 0 }, N = { -6, 0, 0 }, RS = { 16, 0, 40 }, RE = 22, LS = { 16, 0, -40 }, LE = 22,
	RH = { 12, 0, 3 }, RK = -34, LH = { -4, 0, -3 }, LK = -14,
}), { P = { 0, 0.4, 0 }, Root = -4, RS = { 6, 0, 12 }, LS = { 6, 0, -12 }, RH = -5, RK = 10, LH = -3, LK = -8 }, J({ W = { -8, 0, 0 }, N = { 8, 0, 0 }, RS = { -30, 0, 34 }, RE = 14, LS = { -30, 0, -34 }, LE = 14 }), { P = { 0, 2.4, 0 } })
Moves.stances.void = newStance(1.3, J({ -- hangs on his wings, the right arm out and low so that arm and blade are one line, the left hand open: it wants something
	Root = { 2, -16, 0 }, P = { 0, 0.55, 0 }, W = { 6, -8, 0 }, N = { -6, 20, 0 }, RS = { -8, 0, 52 }, RE = 6, LS = { 34, 0, -26 }, LE = 44,
	RH = { 20, 0, 4 }, RK = -48, LH = { -8, 0, -5 }, LK = -16,
}), { P = { 0, 0.32, 0 }, Root = -4, RS = { 3, 0, 5 }, LS = { 7, 0, -8 }, LE = -8, RH = -5, RK = 9, LH = -3, LK = -8 }, J({ W = { -22, 0, 0 }, N = { 22, 0, 0 }, RS = { -34, 0, 50 }, RE = 6, LS = { -34, 0, -24 }, LE = 18 }), { P = { 0, 2.4, 0 } })
Moves.stances.poison = newStance(1, J(with({ -- a snake about to strike
	Root = { 0, -30, 0 }, P = { 0, -0.42, 0 }, W = { -14, -10, 0 }, N = { 12, 38, 0 }, RS = { 104, -18, 8 }, RE = 78, LS = { 62, 12, -18 }, LE = 92,
}, LEFT_FORWARD)), with({ W = { 4, 8, 0 }, RS = { -12, 10, 4 }, RE = 16, LS = { 14, -8, 0 }, LE = -18 }, LOWER_LEFT), J({ W = { -16, 0, 0 }, N = { 14, 0, 0 }, RS = { 40, 0, 20 }, RE = 88, LS = { 26, 0, -20 }, LE = 88 }), {})

-- Somebody a power has got hold of: `t` in seconds since then.
local HELD = {
	dangle = J({ Root = { 10, 0, 0 }, W = { 8, 0, 0 }, N = { 14, 0, 0 }, RS = { 40, 0, 88 }, RE = 34, LS = { 30, 0, -92 }, LE = 28, RH = { 18, 0, 8 }, RK = -46, LH = { -10, 0, -8 }, LK = -34 }),
	sink = J({ Root = { 8, 0, 0 }, W = { 6, 0, 0 }, N = { 26, 0, 0 }, RS = { 164, 0, 16 }, RE = 22, LS = { 150, 0, -20 }, LE = 30, RH = { 10, 0, 4 }, RK = -20, LH = { -4, 0, -4 }, LK = -14 }),
	rider = J({ Root = { -14, 0, 0 }, P = { 0, -0.5, 0 }, W = { -18, 0, 0 }, N = { 24, 0, 0 }, RS = { 62, 0, 24 }, RE = 40, LS = { -34, 0, -56 }, LE = 24, RH = { 62, 0, 22 }, RK = -78, LH = { 8, 0, -24 }, LK = -58 }),
	curl = J({ Root = { -14, 0, 0 }, W = { -28, 0, 0 }, N = { -30, 0, 0 }, RS = { 62, 32, 0 }, RE = 110, LS = { 62, -32, 0 }, LE = 110, RH = { 106, 0, 4 }, RK = -122, LH = { 100, 0, -4 }, LK = -118 }),
	float = J({ Root = { 14, 0, 0 }, W = { 6, 0, 0 }, N = { -10, 0, 0 }, RS = { 30, 0, 56 }, RE = 26, LS = { 34, 0, -60 }, LE = 22, RH = { 24, 0, 6 }, RK = -40, LH = { 6, 0, -6 }, LK = -30 }),
}
-- Whoever stands in the ice of the finger snap: caught in the middle of a movement, nothing stirs any more.
local STATUES = {
	J({ Root = { 12, 10, 0 }, P = { 0, -0.3, 0 }, W = { 14, 10, 0 }, N = { 10, -20, 0 }, RS = { 118, -30, 0 }, RE = 74, LS = { 60, 0, -60 }, LE = 40, RH = { 30, 0, 14 }, RK = -40, LH = { -14, 0, -12 }, LK = -30 }),
	J({ Root = { -16, -20, 0 }, P = { 0, -0.2, 0 }, W = { -8, -16, 0 }, N = { 6, 40, 0 }, RS = { -54, 0, 20 }, RE = 84, LS = { 66, 0, -10 }, LE = 88, RH = { 66, 0, 4 }, RK = -76, LH = { -34, 0, -4 }, LK = -40 }),
	J({ Root = { 6, 0, 0 }, P = { 0, -0.5, 0 }, W = { 10, 0, 0 }, N = { 20, 0, 0 }, RS = { 96, 0, 40 }, RE = 96, LS = { 96, 0, -40 }, LE = 96, RH = { 40, 0, 16 }, RK = -66, LH = { 38, 0, -16 }, LK = -62 }),
}
local FLIT = J({ Root = { -78, 0, 0 }, P = { 0, 0.4, 0 }, W = { -4, 0, 0 }, N = { 60, 0, 0 }, RS = { 174, 0, 6 }, RE = 4, LS = { -20, 0, -24 }, LE = 10, RH = { -8, 0, 6 }, RK = -10, LH = { 24, 0, -6 }, LK = -60 }) -- out of one mirror into the next, fist first
-- The hero of the snap. Seconds since he set out: he glides between the statues, walks past them, lifts his hand, snaps.
Moves.SNAP = { glide = 0.75, walk = 2.95, lift = 3.45, snap = 3.75, rest = 4.75, step = 7.2 }
local GLIDE = J({ Root = { -20, -18, 0 }, P = { 0, -0.5, 0 }, W = { -14, 0, 0 }, N = { 26, 16, 0 }, RS = { -46, 0, 34 }, RE = 10, LS = { -46, 0, -34 }, LE = 10, RH = { -30, 0, 8 }, RK = -30, LH = { 44, 0, -4 }, LK = -56 })
local COOL = J({ Root = { 2, 0, 0 }, P = { 0, 0, 0 }, W = { 2, 0, 0 }, N = { -10, 0, 0 }, RS = { 4, 0, 10 }, RE = 14, LS = { 4, 0, -10 }, LE = 14, RH = { 0, 0, 5 }, RK = -4, LH = { 0, 0, -5 }, LK = -4 })
local LIFT = J({ Root = { 3, -14, 0 }, P = { 0, 0, 0 }, W = { 3, -8, 0 }, N = { -12, 10, 0 }, RS = { 74, 0, 52 }, RE = 108, LS = { 2, 0, -14 }, LE = 18, RH = { -4, 0, 8 }, RK = -6, LH = { 8, 0, -6 }, LK = -8 })
local SNAPPED = J({ Root = { 2, -20, 0 }, P = { 0, 0, 0 }, W = { 2, -14, 0 }, N = { -16, 16, 0 }, RS = { 84, 0, 66 }, RE = 78, LS = { 2, 0, -16 }, LE = 18, RH = { -4, 0, 8 }, RK = -6, LH = { 8, 0, -6 }, LK = -8 })
local function mixed(a: Pose, b: Pose, x: number): Pose
	local t = math.clamp(x, 0, 1)
	t = t * t * (3 - 2 * t)
	local out: Pose = {}
	for joint, v in a do
		local w = b[joint] or v
		out[joint] = { v[1] + (w[1] - v[1]) * t, v[2] + (w[2] - v[2]) * t, v[3] + (w[3] - v[3]) * t }
	end
	return out
end
local function snapwalk(t: number): Pose
	local s = Moves.SNAP
	if t >= s.snap then return mixed(mixed(LIFT, SNAPPED, (t - s.snap) / 0.06), COOL, (t - s.snap - 0.55) / 0.4) end
	if t >= s.walk then return mixed(COOL, LIFT, (t - s.walk) / (s.lift - s.walk)) end
	local stroll = table.clone(COOL)
	local swing = math.sin(t * s.step) * (1 - math.clamp((t - s.walk + 0.25) / 0.25, 0, 1))
	stroll.RH, stroll.LH = { swing * 28, 0, 4 }, { -swing * 28, 0, -4 }
	stroll.RK, stroll.LK = { -6 - 30 * math.max(-swing, 0), 0, 0 }, { -6 - 30 * math.max(swing, 0), 0, 0 }
	stroll.RS, stroll.LS = { -swing * 16, 0, 10 }, { swing * 16, 0, -10 }
	stroll.W, stroll.P = { 0, swing * 7, 0 }, { 0, -0.06 * math.abs(swing), 0 }
	return mixed(GLIDE, stroll, (t - s.glide + 0.15) / 0.3)
end
-- The atom hero and his cube, seconds since it has caught them: flies up, spreads his arms round the glass, presses it together, makes a fist, throws his arms open.
local SOAR = J({ Root = { -24, 0, 0 }, P = { 0, 0, 0 }, W = { -8, 0, 0 }, N = { 30, 0, 0 }, RS = { -30, 0, 26 }, RE = 12, LS = { -30, 0, -26 }, LE = 12, RH = { -10, 0, 6 }, RK = -40, LH = { 20, 0, -6 }, LK = -64 })
local WIDE = J({ Root = { 2, 0, 0 }, P = { 0, 0, 0 }, W = { 4, 0, 0 }, N = { 2, 0, 0 }, RS = { 92, 0, 62 }, RE = 14, LS = { 92, 0, -62 }, LE = 14, RH = { 12, 0, 8 }, RK = -44, LH = { -6, 0, -8 }, LK = -34 })
local CLOSE = J({ Root = { -6, 0, 0 }, P = { 0, 0, 0 }, W = { -10, 0, 0 }, N = { -8, 0, 0 }, RS = { 82, -10, 0 }, RE = 24, LS = { 82, 10, 0 }, LE = 24, RH = { 40, 0, 6 }, RK = -80, LH = { 26, 0, -6 }, LK = -70 })
local OPENED = J({ Root = { 14, 0, 0 }, P = { 0, 0, 0 }, W = { 14, 0, 0 }, N = { 14, 0, 0 }, RS = { 30, 0, 104 }, RE = 8, LS = { 30, 0, -104 }, LE = 8, RH = { -8, 0, 12 }, RK = -30, LH = { 10, 0, -12 }, LK = -46 })
local REACH = J({ Root = { -4, 34, 0 }, P = { 0, -0.3, 0 }, W = { -2, 24, 0 }, N = { 4, -54, 0 }, RS = { 98, -56, 0 }, RE = 6, LS = { -20, 0, -30 }, LE = 50, RH = { -22, 0, 8 }, RK = -16, LH = { 40, 0, -4 }, LK = -44 })
-- The wind hero. DANCE, his blows in the sky: until the first, from one to the next, how many, the pause before he drives the enemy down, the way down.
Moves.DANCE = { rise = 0.42, gap = 0.2, count = 5, wind = 0.24, drop = 0.2 }
-- FINGER: he is there, everything stands still, how long the enemy flies.
Moves.FINGER = { step = 0.14, still = 1.15, fly = 0.6 }
-- SKY, the ultimate, seconds since the release: the wind takes hold, through the clouds, calm, he draws the blade, cuts, the sea of clouds opens, all fall, they land, he lands. high: where the clouds are.
Moves.SKY = { gather = 0.45, pierce = 1.3, calm = 1.75, draw = 2.95, cut = 3.5, part = 4.1, fall = 5, land = 6.05, rest = 7.1, high = 150 }
-- The water hero. WHIP, seconds since the release: the whips have reached them, up, down on the right, up again, down on the left, back over his head, they let go, he may move again.
Moves.WHIP = { reach = 0.24, up = 0.56, one = 0.86, over = 1.2, two = 1.5, swing = 1.86, throw = 2.06, rest = 2.4 }
-- SHARKS: the bites, how long and how high the great one leaps.
Moves.STING = { one = 0.5, two = 0.95, three = 1.65, rest = 2.05 } -- the tail of the poison hero: when its three blows land
Moves.SHARKS = { first = 0.8, second = 1.2, third = 1.75, carry = 0.8, high = 15 }
-- OCEAN, the ultimate: the sea takes hold, falls over them, the shadow passes above, it comes out of the dark, the jaws close, the sea falls apart, they hit the floor, he may move again.
-- mouth: how high over the floor the jaws close, back and aside: how far from the place he stands.
Moves.OCEAN = { gather = 0.45, flood = 1.2, shade = 2.3, come = 3.55, bite = 4.75, drain = 5.95, land = 6.5, rest = 7.5, mouth = 13, back = 15, aside = 13 }
-- BLOOM, the ultimate of poison: it holds them, the drop leaves his finger, touches the floor, stems break out of it, the flowers open, everybody falls apart, he may move again.
-- back: how far from the middle he stands, high: how far the stems lift them, finger: how high over the floor the drop hangs.
Moves.BLOOM = { gather = 0.45, drop = 1.5, touch = 1.95, root = 2.75, open = 4.1, wither = 5.4, rest = 7.6, back = 13, high = 1.7 }
-- THUNDER, the ultimate of lightning, seconds since his hand is up: it holds them, he is off, the bolt stands still in the sky, he starts to run down it, touches the first and the last of them,
-- light, thunder (they fall to ash), he may move again. back: how far from the middle he stops.
Moves.THUNDER = { gather = 0.35, rise = 0.9, freeze = 1.3, run = 1.85, touch = 3, last = 4.15, flash = 5.15, boom = 5.85, rest = 8.4, back = 13 }
local TRUNK = { Vector3.new(13, 66, -30), Vector3.new(5, 56, -27), Vector3.new(13, 47, -23), Vector3.new(3, 38, -21), Vector3.new(9, 28, -16), Vector3.new(0, 19, -14), Vector3.new(5, 9, -9), Vector3.new(1, 0, -7) } -- seen from the hero: to his right, up, towards him
Moves.TRUNK = TRUNK
function Moves.trunk(k: number): Vector3 -- a place on the frozen bolt, 0 at the top, 1 at the floor
	local x = math.clamp(k, 0, 1) * (#TRUNK - 1)
	local i = math.min(math.floor(x), #TRUNK - 2)
	return TRUNK[i + 1]:Lerp(TRUNK[i + 2], x - i)
end
function Moves.touches(i: number, count: number): number return Moves.THUNDER.touch + (Moves.THUNDER.last - Moves.THUNDER.touch - 0.2) * i / math.max(count, 1) end -- when he touches the i-th of them
-- TEN, the ultimate of the thief, seconds since his wings are open: it holds them, he throws his sword, they and he are in the air, the sword breaks into its splinters, they have become the hole, it has swallowed everything, the first hit on giants, he pulls it into his hand,
-- he closes his fist (they are gone), he may move again. back: how far from the middle he hangs, high: how high they are at first, top: how high he is, hover: how high afterwards.
Moves.TEN = { gather = 0.4, toss = 0.9, lift = 1, tear = 1.35, call = 1.65, full = 3.4, last = 3.35, squeeze = 3.5, cut = 4.2, rest = 6.5, back = 26, high = 9, top = 20, hover = 10 }
-- DUSK, the ultimate of light, seconds since his hand is up: it holds them, all light is gone, the sun comes up behind them, their shadows are at his feet, the sword is out, he cuts, they fall apart,
-- he may move again. back: how far from the middle he stands, line: how far before him he cuts.
Moves.DUSK = { gather = 0.4, dark = 0.95, rise = 1.4, long = 3, draw = 3.3, cut = 4, fall = 5.2, rest = 7.4, back = 24, line = 3 }
-- DROWN, the ultimate of the demon, seconds since his palm is on the floor: it holds them, all is dark and the floor is black water, one hand takes an ankle, hundreds come, they lift everybody,
-- the great palm rises, closes, is down, the water is still (they are gone), he may move again. back: how far from the middle he kneels, high: how high they are lifted.
Moves.DROWN = { gather = 0.4, dark = 0.95, touch = 1.7, swarm = 2.35, lift = 3.1, palm = 3.95, shut = 4.7, down = 5.6, still = 6.05, rest = 7.7, back = 20, high = 9 }
-- CANYON, the ultimate of earth, seconds since he has stamped: it holds them, the crack is through, the ground tears open, it is wide, the last one lets go of the edge, all are down there,
-- he closes his hands, the walls meet, he may move again. start: how far before him it begins, length, wide: half of the gap, deep.
Moves.CANYON = { gather = 0.3, crack = 0.75, open = 1.2, wide = 1.95, slip = 2.75, down = 3.6, clench = 3.75, shut = 4.35, rest = 6.4, start = 5, length = 50, gap = 8.5, deep = 52 }
function Moves.gape(k: number): number -- half of the width of the gap at a part `k` of its length: a lens with crooked edges
	return Moves.CANYON.gap * math.sin(math.pi * math.clamp(0.1 + 0.84 * k, 0, 1)) ^ 0.6 * (1 + 0.1 * math.sin(k * 23) + 0.06 * math.sin(k * 41 + 2))
end
local BLOWS = {
	J({ Root = { 4, 60, 0 }, P = { 0, 0, 0 }, W = { 10, 20, 0 }, N = { 0, -50, 0 }, RS = { 40, 0, 50 }, RE = 60, LS = { 30, 0, -70 }, LE = 40, RH = { 96, 0, 10 }, RK = -4, LH = { -10, 0, -6 }, LK = -70 }), -- a kick
	J({ Root = { -10, 40, 0 }, P = { 0, 0, 0 }, W = { -6, 34, 0 }, N = { 6, -60, 0 }, RS = { 96, -40, 0 }, RE = 2, LS = { -30, 0, -40 }, LE = 80, RH = { -20, 0, 8 }, RK = -50, LH = { 60, 0, -4 }, LK = -90 }), -- a fist
	J({ Root = { 26, -50, 0 }, P = { 0, 0, 0 }, W = { 16, -20, 0 }, N = { -10, 40, 0 }, RS = { 20, 0, 80 }, RE = 20, LS = { 40, 0, -60 }, LE = 60, RH = { 6, 0, 6 }, RK = -80, LH = { 120, 0, -8 }, LK = -2 }), -- the other leg, upwards
	J({ Root = { -20, -40, 0 }, P = { 0, 0, 0 }, W = { -10, -34, 0 }, N = { 10, 60, 0 }, RS = { -30, 0, 40 }, RE = 80, LS = { 98, 40, 0 }, LE = 2, RH = { 70, 0, 4 }, RK = -96, LH = { -26, 0, -8 }, LK = -40 }), -- the other fist
}
local RAISED = J({ Root = { 16, 0, 0 }, P = { 0, 0, 0 }, W = { 20, 0, 0 }, N = { 4, 0, 0 }, RS = { 176, -10, 0 }, RE = 20, LS = { 176, 10, 0 }, LE = 20, RH = { 90, 0, 6 }, RK = -110, LH = { -14, 0, -6 }, LK = -40 })
local HEEL = J({ Root = { -26, 0, 0 }, P = { 0, 0, 0 }, W = { -26, 0, 0 }, N = { 30, 0, 0 }, RS = { 60, -14, 0 }, RE = 4, LS = { 60, 14, 0 }, LE = 4, RH = { 60, 0, 6 }, RK = -80, LH = { 20, 0, -6 }, LK = -70 })
local CROUCH = J({ Root = { -20, 10, 0 }, P = { 0, -1.05, 0 }, W = { -30, 8, 0 }, N = { 30, -12, 0 }, RS = { 60, -8, 0 }, RE = 4, LS = { -40, 0, -46 }, LE = 26, RH = { 24, 0, 8 }, RK = -108, LH = { 104, 0, -8 }, LK = -96 })
local PLUNGE = J({ Root = { -76, 0, 0 }, P = { 0, 0.2, 0 }, W = { -4, 0, 0 }, N = { 50, 0, 0 }, RS = { 172, 0, 6 }, RE = 4, LS = { -30, 0, -20 }, LE = 8, RH = { -8, 0, 5 }, RK = -8, LH = { 10, 0, -5 }, LK = -50 })
local HUNG = J({ Root = { 5, 0, 0 }, P = { 0, 0, 0 }, W = { 5, 0, 0 }, N = { -6, 0, 0 }, RS = { 10, 0, 30 }, RE = 12, LS = { 10, 0, -30 }, LE = 12, RH = { 10, 0, 4 }, RK = -30, LH = { -4, 0, -4 }, LK = -12 })
local DRAWN = J({ Root = { 6, 34, 0 }, P = { 0, 0, 0 }, W = { 10, 24, 0 }, N = { 0, -46, 0 }, RS = { 160, 0, 40 }, RE = 14, LS = { 30, 0, -50 }, LE = 20, RH = { -10, 0, 8 }, RK = -30, LH = { 34, 0, -8 }, LK = -58 })
local SWUNG = J({ Root = { -14, -44, 0 }, P = { 0, 0, 0 }, W = { -14, -36, 0 }, N = { 12, 66, 0 }, RS = { 34, -50, 0 }, RE = 2, LS = { -30, 0, -60 }, LE = 14, RH = { 40, 0, 6 }, RK = -60, LH = { -20, 0, -10 }, LK = -20 })
local STRUCK = J({ Root = { 8, 0, 0 }, P = { 0, -0.1, 0 }, W = { -14, 0, 0 }, N = { -12, 0, 0 }, RS = { 34, 0, 52 }, RE = 40, LS = { 40, 0, -46 }, LE = 34, RH = { 14, 0, 10 }, RK = -22, LH = { -8, 0, -10 }, LK = -16 })
local POINTED = J({ Root = { 0, 40, 0 }, P = { 0, -0.15, 0 }, W = { 2, 26, 0 }, N = { 0, -62, 0 }, RS = { 94, -62, 0 }, RE = 4, LS = { -24, 0, -14 }, LE = 60, RH = { -10, 0, 6 }, RK = -10, LH = { 16, 0, -5 }, LK = -20 })
local function skydance(t: number): Pose
	local d = Moves.DANCE
	if t < d.rise then return mixed(CROUCH, FLIT, (t - d.rise * 0.3) / 0.1) end
	local over = t - d.rise - d.count * d.gap
	if over < 0 then
		local i = math.floor((t - d.rise) / d.gap)
		local part = (t - d.rise) / d.gap - i
		return mixed(FLIT, BLOWS[i % #BLOWS + 1], (part - 0.2) / 0.3) -- shoots past, turns, strikes
	end
	if over < d.wind then return mixed(BLOWS[d.count % #BLOWS + 1], RAISED, over / 0.14) end
	if over < d.wind + d.drop then return mixed(RAISED, HEEL, (over - d.wind) / 0.07) end
	return mixed(HEEL, CROUCH, (over - d.wind - d.drop) / 0.08)
end
local function skylord(t: number): Pose
	local s = Moves.SKY
	local age = t + s.gather
	if age > s.land then return mixed(SOAR, HUNG, (age - s.land - 0.3) / 0.4) end
	if age > s.fall then return mixed(SWUNG, PLUNGE, (age - s.fall) / 0.25) end
	if age > s.cut - 0.08 then return mixed(DRAWN, SWUNG, (age - s.cut + 0.08) / 0.12) end
	if age > s.draw then return mixed(HUNG, DRAWN, (age - s.draw) / 0.3) end
	return mixed(SOAR, HUNG, (age - s.pierce) / 0.4)
end
local function crushing(t: number): Pose
	local u = Moves.powers.atom.ult
	local age = t + u.grip
	if age > u.time - 0.05 then return mixed(CLOSE, OPENED, (age - u.time + 0.05) / 0.16) end
	if age > u.press then return mixed(WIDE, CLOSE, (age - u.press) / (u.point - u.press - 0.12)) end
	return mixed(SOAR, WIDE, (age - u.press + 1.3) / 0.5) -- the great hands come out when he opens his arms
end
-- The water hero with his whips: throws them out, tears them up, beats right, up, beats left, back over his head, forward.
local LASH = J({ Root = { -10, 0, 0 }, P = { 0, -0.5, -0.4 }, W = { -14, 0, 0 }, N = { 12, 0, 0 }, RS = { 96, 0, 14 }, RE = 4, LS = { 96, 0, -14 }, LE = 4, RH = { 50, 0, 6 }, RK = -54, LH = { -28, 0, -8 }, LK = -22 })
local TORN = J({ Root = { 12, 0, 0 }, P = { 0, -0.1, 0.3 }, W = { 18, 0, 0 }, N = { 10, 0, 0 }, RS = { 170, 0, 16 }, RE = 18, LS = { 170, 0, -16 }, LE = 18, RH = { 14, 0, 10 }, RK = -18, LH = { -16, 0, -10 }, LK = -20 })
local BEATR = J({ Root = { -14, -40, -6 }, P = { 0, -0.9, 0 }, W = { -26, -34, 0 }, N = { 14, 40, 0 }, RS = { 60, 0, 60 }, RE = 6, LS = { 72, 50, 0 }, LE = 10, RH = { 66, 0, 16 }, RK = -84, LH = { -8, 0, -22 }, LK = -42 })
local BEATL = J({ Root = { -14, 40, 6 }, P = { 0, -0.9, 0 }, W = { -26, 34, 0 }, N = { 14, -40, 0 }, RS = { 72, -50, 0 }, RE = 10, LS = { 60, 0, -60 }, LE = 6, RH = { -8, 0, 22 }, RK = -42, LH = { 66, 0, -16 }, LK = -84 })
local HURL = J({ Root = { -24, 0, 0 }, P = { 0, -0.8, -0.8 }, W = { -26, 0, 0 }, N = { 30, 0, 0 }, RS = { 76, 0, 10 }, RE = 2, LS = { 76, 0, -10 }, LE = 2, RH = { 72, 0, 6 }, RK = -74, LH = { -36, 0, -8 }, LK = -24 })
local function whipping(t: number): Pose
	local w = Moves.WHIP
	if t > w.swing then return mixed(TORN, HURL, (t - w.swing) / (w.throw - w.swing)) end
	if t > w.two + 0.1 then return mixed(BEATL, TORN, (t - w.two - 0.1) / 0.22) end
	if t > w.over then return mixed(TORN, BEATL, (t - w.over) / (w.two - w.over)) end
	if t > w.one + 0.08 then return mixed(BEATR, TORN, (t - w.one - 0.08) / 0.2) end
	if t > w.up then return mixed(TORN, BEATR, (t - w.up) / (w.one - w.up)) end
	return mixed(LASH, TORN, (t - w.reach) / 0.24)
end
-- And on the ground of the sea: he has lifted it with both hands, stands there quite still, stretches out one hand, closes it.
local CALLED = J({ Root = { -2, -16, 0 }, P = { 0, -0.1, 0 }, W = { 0, -14, 0 }, N = { 2, 28, 0 }, RS = { 98, 6, 0 }, RE = 6, LS = { -8, 0, -12 }, LE = 16, RH = { -8, 0, 6 }, RK = -8, LH = { 14, 0, -5 }, LK = -18 })
local CLOSED = J({ Root = { 2, 10, 0 }, P = { 0, 0, 0 }, W = { 4, 8, 0 }, N = { -6, -10, 0 }, RS = { 74, -6, 0 }, RE = 96, LS = { -8, 0, -12 }, LE = 16, RH = { -4, 0, 6 }, RK = -6, LH = { 8, 0, -5 }, LK = -10 })
local function tidelord(t: number): Pose
	local s = Moves.OCEAN
	local age = t + s.gather
	if age > s.drain then return mixed(CLOSED, COOL, (age - s.drain) / 0.4) end
	if age > s.bite - 0.12 then return mixed(CALLED, CLOSED, (age - s.bite + 0.12) / 0.14) end
	if age > s.shade then return mixed(COOL, CALLED, (age - s.come + 0.5) / 0.5) end
	return mixed(TORN, COOL, (age - s.flood) / 0.6)
end
local OFFERED = J({ Root = { -2, 8, 0 }, P = { 0, 0, 0 }, W = { -4, 6, 0 }, N = { -14, -12, 0 }, RS = { 88, 4, 0 }, RE = 6, LS = { -6, 0, -10 }, LE = 12, RH = { -3, 0, 5 }, RK = -5, LH = { 6, 0, -5 }, LK = -8 }) -- one arm out, he looks at what hangs from the finger
local OPENED = J({ Root = { 6, 0, 0 }, P = { 0, 0, 0 }, W = { 8, 0, 0 }, N = { 14, 0, 0 }, RS = { 18, 0, 48 }, RE = 12, LS = { 18, 0, -48 }, LE = 12, RH = { 0, 0, 5 }, RK = -4, LH = { 0, 0, -5 }, LK = -4 })
local ARCHED = J({ Root = { 24, 0, 0 }, P = { 0, 0, 0 }, W = { 26, 0, 0 }, N = { 34, 0, 0 }, RS = { -34, 0, 74 }, RE = 26, LS = { -34, 0, -74 }, LE = 26, RH = { -22, 0, 6 }, RK = -34, LH = { -10, 0, -8 }, LK = -52 }) -- something grows out of his chest
local STALKED = J({ Root = { -20, 0, 0 }, P = { 0, -0.75, 0 }, W = { -16, 0, 0 }, N = { 30, 0, 0 }, RS = { 34, 0, 58 }, RE = 70, LS = { 34, 0, -58 }, LE = 70, RH = { 58, 0, 26 }, RK = -74, LH = { 26, 0, -26 }, LK = -72 }) -- low and wide like the animal whose tail he has
local LUNGED = J({ Root = { -30, 0, 0 }, P = { 0, -0.9, 0 }, W = { -24, 0, 0 }, N = { 40, 0, 0 }, RS = { -30, 0, 52 }, RE = 30, LS = { -30, 0, -52 }, LE = 30, RH = { 78, 0, 24 }, RK = -88, LH = { 10, 0, -26 }, LK = -60 })
local function dropping(t: number): Pose
	local s = Moves.BLOOM
	local age = t + s.gather
	if age > s.open then return mixed(COOL, OPENED, (age - s.open) / 0.5) end
	if age > s.touch then return mixed(OFFERED, COOL, (age - s.touch - 0.35) / 0.7) end
	return mixed(COOL, OFFERED, t / 0.45)
end
local function stinging(t: number): Pose
	local s = Moves.STING
	for _, moment in { s.one, s.two, s.three } do
		if t < moment + 0.2 then return mixed(STALKED, LUNGED, if t < moment then (t - moment + 0.12) / 0.12 else (moment + 0.2 - t) / 0.18) end
	end
	return mixed(STALKED, COOL, (t - s.three - 0.2) / 0.2)
end
-- The earth hero: has stamped, tears the ground apart with both arms, holds it open, claps it shut.
local STAMPED = J({ Root = { -8, 0, 0 }, P = { 0, -0.7, 0 }, W = { -22, 0, 0 }, N = { 26, 0, 0 }, RS = { -30, 0, 44 }, RE = 46, LS = { -30, 0, -44 }, LE = 46, RH = { 70, 0, 14 }, RK = -72, LH = { -14, 0, -16 }, LK = -50 })
local GRASP = J({ Root = { -12, 0, 0 }, P = { 0, -0.75, 0 }, W = { -20, 0, 0 }, N = { 22, 0, 0 }, RS = { 74, -26, 0 }, RE = 34, LS = { 74, 26, 0 }, LE = 34, RH = { 62, 0, 20 }, RK = -70, LH = { 4, 0, -20 }, LK = -56 })
local RENT = J({ Root = { 2, 0, 0 }, P = { 0, -0.6, 0 }, W = { 12, 0, 0 }, N = { -6, 0, 0 }, RS = { 70, 0, 78 }, RE = 38, LS = { 70, 0, -78 }, LE = 38, RH = { 44, 0, 26 }, RK = -58, LH = { 24, 0, -26 }, LK = -58 })
local CLAPPED = J({ Root = { -10, 0, 0 }, P = { 0, -0.7, 0 }, W = { -18, 0, 0 }, N = { 8, 0, 0 }, RS = { 82, -30, 0 }, RE = 16, LS = { 82, 30, 0 }, LE = 16, RH = { 60, 0, 20 }, RK = -70, LH = { 6, 0, -20 }, LK = -58 })
local function canyon(t: number): Pose
	local s = Moves.CANYON
	local age = t + s.gather
	if age > s.shut + 0.7 then return mixed(CLAPPED, COOL, (age - s.shut - 0.7) / 0.7) end
	if age > s.clench then return mixed(RENT, CLAPPED, ((age - s.clench) / (s.shut - s.clench)) ^ 1.6) end
	if age > s.open - 0.1 then return mixed(GRASP, RENT, (age - s.open + 0.1) / (s.wide - s.open + 0.1)) end
	return mixed(STAMPED, GRASP, (age - s.crack + 0.2) / 0.4)
end
local HANGING = J({ Root = { 6, 0, 0 }, P = { 0, 0, 0 }, W = { 4, 0, 0 }, N = { 34, 0, 0 }, RS = { 172, 0, 8 }, RE = 14, LS = { 160, 0, -30 }, LE = 30, RH = { 12, 0, 6 }, RK = -36, LH = { -8, 0, -6 }, LK = -20 })
local TOTTER = J({ Root = { 10, 0, 6 }, P = { 0, -0.35, 0 }, W = { 14, 0, 0 }, N = { -26, 0, 0 }, RS = { 30, 0, 86 }, RE = 24, LS = { 50, 0, -80 }, LE = 30, RH = { 34, 0, 18 }, RK = -46, LH = { 10, 0, -20 }, LK = -44 }) -- arms out, looks down at what opens there
local PRONE = J({ Root = { -84, 0, 0 }, P = { 0, 0, 0 }, W = { -3, 0, 0 }, N = { 40, 0, 0 }, RS = { 98, 0, 66 }, RE = 74, LS = { 98, 0, -66 }, LE = 74, RH = { -4, 0, 16 }, RK = -14, LH = { 20, 0, -20 }, LK = -44 })
local PINNED = J({ Root = { 6, 0, 0 }, P = { 0, 0, 0 }, W = { -26, 0, 0 }, N = { -24, 0, 0 }, RS = { 92, 0, 34 }, RE = 6, LS = { 92, 0, -34 }, LE = 6, RH = { 64, 0, 8 }, RK = -12, LH = { 74, 0, -8 }, LK = -10 }) -- folded over something that hit him in the belly
local LEAPT = J({ Root = { 12, 0, 0 }, P = { 0, 0, 0 }, W = { 16, 0, 0 }, N = { 20, 0, 0 }, RS = { 176, 0, 4 }, RE = 4, LS = { -26, 0, -30 }, LE = 60, RH = { 62, 0, 6 }, RK = -84, LH = { -12, 0, -6 }, LK = -26 })
local AWED = J({ Root = { 8, 0, 0 }, P = { 0, -0.2, 0 }, W = { 10, 0, 0 }, N = { 36, 0, 0 }, RS = { 40, 0, 40 }, RE = 50, LS = { 128, 0, -14 }, LE = 82, RH = { 24, 0, 10 }, RK = -30, LH = { -16, 0, -10 }, LK = -20 }) -- a hand over the eyes: what stands in the sky?
local JOLTED = J({ Root = { 16, 0, 0 }, P = { 0, 0.1, 0 }, W = { 20, 0, 0 }, N = { 24, 0, 0 }, RS = { 26, 0, 62 }, RE = 54, LS = { 34, 0, -66 }, LE = 48, RH = { 16, 0, 12 }, RK = -30, LH = { -12, 0, -12 }, LK = -26 })
local RAISED = J({ Root = { 6, 0, 0 }, P = { 0, 0, 0 }, W = { 8, 0, 0 }, N = { 26, 0, 0 }, RS = { 176, 0, 8 }, RE = 4, LS = { 8, 0, -26 }, LE = 26, RH = { -4, 0, 10 }, RK = -8, LH = { 6, 0, -10 }, LK = -10 })
local STRUT = J({ Root = { 2, 0, 0 }, P = { 0, 0, 0 }, W = { 2, 0, 0 }, N = { -22, 0, 0 }, RS = { -14, 0, 14 }, RE = 22, LS = { -10, 0, -14 }, LE = 26, RH = { 10, 0, 6 }, RK = -10, LH = { -10, 0, -6 }, LK = -10 })
-- The lightning hero: his hand is up, he hangs over the frozen bolt, runs down it, runs past everybody, stands.
local function sprint(t: number): Pose
	local a = math.sin(t * 19)
	return J({ Root = { -24, 0, 0 }, P = { 0, -0.2 + 0.16 * math.abs(a), 0 }, W = { -12, a * 10, 0 }, N = { 30, 0, 0 }, RS = { -52, 0, 26 }, RE = 12, LS = { -52, 0, -26 }, LE = 12, RH = { 26 + a * 58, 0, 4 }, RK = -56 + a * 34, LH = { 26 - a * 58, 0, -4 }, LK = -56 - a * 34 })
end
local function thunder(t: number): Pose
	local s = Moves.THUNDER
	local age = t + s.gather
	if age > s.last - 0.12 then return mixed(sprint(s.last), STRUT, (age - s.last + 0.12) / 0.4) end
	if age > s.touch then return mixed(sprint(t), REACH, 0.55 + 0.45 * math.sin(t * 24)) end
	if age > s.run - 0.1 then return mixed(SOAR, sprint(t), (age - s.run + 0.1) / 0.2) end
	return mixed(RAISED, SOAR, (age - s.rise) / 0.15)
end
-- The light hero: a hand on the hilt, one low cut, he stays on his knee until they are gone.
local HILT = J({ Root = { -4, -34, 0 }, P = { 0, -0.45, 0 }, W = { -14, -22, 0 }, N = { 8, 50, 0 }, RS = { 46, -58, 0 }, RE = 64, LS = { -14, 0, -12 }, LE = 56, RH = { 38, 0, 10 }, RK = -46, LH = { -22, 0, -12 }, LK = -26 })
local SEVERED = J({ Root = { -8, 38, 0 }, P = { 0, -1.1, 0 }, W = { -24, 26, 0 }, N = { 22, -34, 0 }, RS = { 34, 0, 88 }, RE = 2, LS = { -34, 0, -40 }, LE = 40, RH = { 20, 0, 10 }, RK = -106, LH = { 98, 0, -10 }, LK = -94 })
local function dusk(t: number): Pose
	local s = Moves.DUSK
	local age = t + s.gather
	if age > s.fall + 1.1 then return mixed(SEVERED, COOL, (age - s.fall - 1.1) / 0.8) end
	if age > s.cut - 0.06 then return mixed(HILT, SEVERED, (age - s.cut + 0.06) / 0.12) end
	return mixed(COOL, HILT, (age - s.long + 0.35) / 0.5)
end
-- The demon: a palm on the floor, he lifts the hand as if it were heavy, makes a fist, pulls it down.
local KNELT = J({ Root = { -30, 14, 0 }, P = { 0, -1.35, 0 }, W = { -26, 10, 0 }, N = { 34, -18, 0 }, RS = { 62, -8, 6 }, RE = 4, LS = { -30, 0, -34 }, LE = 50, RH = { 6, 0, 10 }, RK = -112, LH = { 104, 0, -10 }, LK = -98 })
local HOISTED = J({ Root = { 4, 10, 0 }, P = { 0, -0.2, 0 }, W = { 12, 8, 0 }, N = { 12, -14, 0 }, RS = { 116, 0, 26 }, RE = 34, LS = { -16, 0, -30 }, LE = 40, RH = { 20, 0, 12 }, RK = -26, LH = { -10, 0, -12 }, LK = -20 })
local DRAGGED = J({ Root = { -16, 16, 0 }, P = { 0, -0.7, 0 }, W = { -20, 14, 0 }, N = { 18, -24, 0 }, RS = { 24, 0, 24 }, RE = 74, LS = { -30, 0, -36 }, LE = 56, RH = { 52, 0, 12 }, RK = -72, LH = { -16, 0, -14 }, LK = -48 })
local function drown(t: number): Pose
	local s = Moves.DROWN
	local age = t + s.gather
	if age > s.still + 0.6 then return mixed(DRAGGED, COOL, (age - s.still - 0.6) / 0.7) end
	if age > s.shut then return mixed(HOISTED, DRAGGED, (age - s.shut) / 0.3) end
	return mixed(KNELT, HOISTED, (age - s.swarm - 0.3) / 0.9)
end
-- The thief: arms wide on open wings, the arm with the sword goes back and throws it up, the hand stays up to the hole, then he holds it before him, then his arms are wide again.
local SPREAD = J({ Root = { 8, 0, 0 }, P = { 0, 0, 0 }, W = { 14, 0, 0 }, N = { 10, 0, 0 }, RS = { 20, 0, 98 }, RE = 14, LS = { 20, 0, -98 }, LE = 14, RH = { 26, 0, 6 }, RK = -54, LH = { -6, 0, -6 }, LK = -22 })
local LIFTED = J({ Root = { 14, -20, 0 }, P = { 0, 0, 0 }, W = { 18, -14, 0 }, N = { 2, 26, 0 }, RS = { 172, 0, 20 }, RE = 40, LS = { 40, 0, -60 }, LE = 30, RH = { 40, 0, 8 }, RK = -70, LH = { -16, 0, -8 }, LK = -36 })
local WOUND = J({ Root = { -16, 26, 0 }, P = { 0, -0.3, 0 }, W = { -20, 30, 0 }, N = { 16, -34, 0 }, RS = { -38, 0, 40 }, RE = 12, LS = { 78, 0, -30 }, LE = 26, RH = { 34, 0, 8 }, RK = -84, LH = { 12, 0, -8 }, LK = -66 }) -- the arm goes back for the throw
local CLASPED = J({ Root = { 6, 16, 0 }, P = { 0, 0, 0 }, W = { -8, 10, 0 }, N = { 4, -18, 0 }, RS = { 118, 0, 34 }, RE = 30, LS = { -30, 0, -44 }, LE = 40, RH = { 34, 0, 8 }, RK = -66, LH = { -10, 0, -8 }, LK = -34 })
local function ten(t: number): Pose
	local s = Moves.TEN
	local age = t + s.gather
	if age > s.cut then return mixed(CLASPED, SPREAD, (age - s.cut) / 0.16) end
	if age > s.squeeze then return mixed(LIFTED, CLASPED, (age - s.squeeze) / 0.25) end
	if age > s.toss - 0.09 then return mixed(WOUND, LIFTED, (age - s.toss + 0.09) / 0.14) end
	if age > s.toss - 0.36 then return mixed(SPREAD, WOUND, (age - s.toss + 0.36) / 0.2) end
	return mixed(COOL, SPREAD, age / 0.5)
end
function Moves.held(kind: string, t: number, number: number): Pose
	if kind == "ten" then return ten(t) end
	if kind == "dusk" then return dusk(t) elseif kind == "drown" then return drown(t) end
	if kind == "seized" then
		local s = Moves.DROWN
		local age = t + s.gather
		if age < s.touch then return COOL end
		if age < s.lift then return mixed(COOL, TOTTER, 0.75 + 0.25 * math.sin(t * 13 + number)) end
		kind = if age > s.shut + 0.2 then "sink" else "dangle"
	end
	if kind == "dazzled" then
		local s = Moves.DUSK
		return mixed(mixed(COOL, AWED, (t + s.gather - s.rise - 0.25 - number % 3 * 0.12) / 0.5), JOLTED, (t + s.gather - s.cut) / 0.1)
	end
	if kind == "thunder" then return thunder(t) elseif kind == "streak" then return sprint(t) elseif kind == "tossed" then kind = "dangle" end
	if kind == "awed" then return mixed(mixed(COOL, AWED, t / 0.6), JOLTED, (t + Moves.THUNDER.gather - Moves.THUNDER.touch - 0.1) / 0.3) end
	if kind == "statue" then return STATUES[number % 3 + 1] elseif kind == "flit" then return FLIT elseif kind == "snap" then return snapwalk(t) elseif kind == "crush" then return crushing(t) elseif kind == "reach" then return REACH end
	if kind == "skydance" then return skydance(t) elseif kind == "skylord" then return skylord(t) elseif kind == "dive" then return mixed(PLUNGE, CROUCH, (t - 0.42) / 0.1) end
	if kind == "whip" then return whipping(t) elseif kind == "tidelord" then return tidelord(t) elseif kind == "drop" then return dropping(t) elseif kind == "sting" then return stinging(t) end
	if kind == "canyon" then return canyon(t) elseif kind == "pinned" then return PINNED elseif kind == "erupt" then return mixed(LEAPT, CROUCH, (t - 0.44) / 0.14) end
	if kind == "pressed" then return mixed(CROUCH, PRONE, (t - 0.08) / 0.24) elseif kind == "squeezed" then kind = "curl" end
	if kind == "cling" then
		local s = Moves.CANYON
		local age = t + s.gather
		local pose = mixed(TOTTER, HANGING, (age - s.open - 0.2) / 0.2)
		if age < s.slip and age > s.open + 0.4 then pose = mixed(HANGING, mixed(HANGING, TOTTER, 0.35), 0.5 + 0.5 * math.sin(t * 11)) end -- his legs look for a hold
		if age < s.slip then return pose end
		kind = "dangle"
	elseif kind == "abyss" then
		local s = Moves.CANYON
		if t + s.gather < s.open + 0.3 then return mixed(COOL, TOTTER, (t + s.gather - s.crack) / 0.3) end
		kind = "dangle"
	end
	if kind == "drown" then kind = "float" end
	if kind == "bloom" then
		local s = Moves.BLOOM
		return mixed(STATUES[number % 3 + 1], ARCHED, (t + s.gather - s.root - 0.2) / 1)
	end
	if kind == "finger" then return mixed(FLIT, POINTED, (t - 0.06) / 0.1) end
	if kind == "struck" then
		if t < Moves.FINGER.still then return STRUCK end
		kind = "dangle"
	elseif kind == "skyfall" then
		kind = if t + Moves.SKY.gather > Moves.SKY.fall or t < 0.8 then "dangle" else "float"
	end
	local pose = table.clone(HELD[kind] or HELD.dangle)
	local wild = if kind == "float" then 0.4 elseif kind == "curl" or kind == "rider" then 0.15 else 1
	local a, b = math.sin(t * 9 + number) * wild, math.sin(t * 7.3 + number * 2) * wild
	for joint, amount in { RS = 22, LS = -20, RH = 24, LH = -24, RK = -18, LK = 18, N = 8 } do
		local v = pose[joint]
		pose[joint] = { v[1] + amount * (if joint == "RS" or joint == "LS" then a else b), v[2], v[3] }
	end
	return pose
end

-- `run` goes from 0 (standing) to 1 (running); the caller leaves out the legs while running.
function Moves.stance(kind: string, time: number, run: number): Pose
	local data = Moves.stances[kind]
	local base: Pose
	if time < data.time then
		base = sampleKeys(data.enter, time / data.time, data.run)
	else
		local sway = time - data.time
		base = {}
		for joint, a in data.a do
			local b = data.b[joint]
			local late = if joint == "LS" or joint == "LE" then 0.7 elseif joint == "RS" or joint == "RE" then 1.6 else 0
			local k = 0.5 - 0.5 * math.cos(math.max(sway - late, 0) * 2.1) -- hands trail behind the body
			base[joint] = { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
		end
	end
	local out: Pose = {}
	for joint, a in base do
		local b = data.run[joint] or a
		out[joint] = { a[1] + (b[1] - a[1]) * run, a[2] + (b[2] - a[2]) * run, a[3] + (b[3] - a[3]) * run }
	end
	return out
end

return Moves
