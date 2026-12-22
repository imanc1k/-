--!strict
-- Combo data shared by server and client. Plain numbers only, so tools outside Roblox can load it too.
-- Joint values are degrees {pitch, yaw, roll}; P is a body offset in studs.
-- Shoulder/hip pitch + is forward, elbow + and knee - bend the joint, body yaw + turns left, body pitch - leans forward.
type V = { number }
type Pose = { [string]: V }
type Key = { t: number, ease: string, pose: Pose }
type Move = { duration: number, impact: number, lock: number, damage: number, heavy: boolean?, push: number, lift: number, dash: number, limb: string, keys: { Key }, hits: { number }?, reach: { number }?, around: boolean? }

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
Moves.WAVE = 5
Moves.RAIN = 6
Moves.RAIN_FINAL = 7
Moves.rain = { cooldown = 12, count = 18, interval = 0.1, distance = 24, radius = 13, finalScale = 2.3 }
-- Seconds a projectile of the rain is in the air: { ordinary, last one }. The damage lands with it.
Moves.rainFall = { normal = { 0.15, 0.15 }, dragon = { 0.4, 0.75 }, atom = { 0.35, 0.8 }, ice = { 0.28, 0.45 }, storm = { 0.3, 0.55 } }
Moves.wave = { cooldown = 7, length = 80, steps = 16, stepTime = 0.032, startWidth = 6, endWidth = 24 }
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

-- Lightning: strikes faster than the eye. Spear hands, a double kick, then a dive that brings the thunder down.
local stormOut = J({
	Root = { -20, 38, 0 }, P = { 0, -0.75, -1.1 }, W = { -8, 30, 0 }, N = { 16, -60, 0 }, RS = { 108, -62, 0 }, RE = 0, LS = { -62, 0, -22 }, LE = 6,
	RH = { -44, -10, 8 }, RK = -10, LH = { 78, 0, -4 }, LK = -78,
})
local stormSpear: { Key } = {
	{ t = 0.12, ease = "out", pose = J({
		Root = { -10, -26, 0 }, P = { 0, -0.6, 0.2 }, W = { -6, -20, 0 }, N = { 8, 42, 0 }, RS = { -34, 0, 20 }, RE = 118, LS = { 78, 24, 0 }, LE = 20,
		RH = { -14, -10, 10 }, RK = -52, LH = { 58, 0, -6 }, LK = -70,
	}) },
	{ t = 0.34, ease = "back", pose = stormOut },
	{ t = 0.64, ease = "linear", pose = stormOut },
}
local stormKickRight = J({
	Root = { 26, 30, -8 }, P = { 0, 0.7, -0.7 }, W = { -2, 10, 0 }, N = { -16, -36, 0 }, RS = { -30, 0, 50 }, RE = 40, LS = { 40, 0, -52 }, LE = 70,
	RH = { 108, -8, 4 }, RK = 0, LH = { -14, 0, -6 }, LK = -18,
})
local stormKickLeft = mirror({ { t = 0, ease = "out", pose = stormKickRight } })[1].pose
local stormKicks: { Key } = {
	{ t = 0.18, ease = "out", pose = stormKickRight },
	{ t = 0.28, ease = "linear", pose = stormKickRight },
	{ t = 0.46, ease = "back", pose = stormKickLeft },
	{ t = 0.72, ease = "linear", pose = stormKickLeft },
}
local stormDive: { Key } = {
	{ t = 0.24, ease = "out", pose = J({ -- up in the air, one hand calls the lightning
		Root = { 10, -14, 0 }, P = { 0, 4.4, 0 }, W = { 12, -10, 0 }, N = { 20, 10, 0 }, RS = { 174, 0, 8 }, RE = 0, LS = { -30, 0, -42 }, LE = 30,
		RH = { 72, 0, 4 }, RK = -112, LH = { -10, 0, -6 }, LK = -36,
	}) },
	{ t = 0.4, ease = "linear", pose = J({
		Root = { 14, -18, 0 }, P = { 0, 4.8, 0 }, W = { 14, -12, 0 }, N = { 18, 12, 0 }, RS = { 176, 0, 10 }, RE = 14, LS = { -34, 0, -46 }, LE = 30,
		RH = { 78, 0, 4 }, RK = -116, LH = { -12, 0, -6 }, LK = -42,
	}) },
	{ t = 0.52, ease = "back", pose = J({ -- fist in the floor, down on one knee
		Root = { -34, 18, 0 }, P = { 0, -1.2, -0.5 }, W = { -24, 14, 0 }, N = { 34, -14, 0 }, RS = { 74, -8, 0 }, RE = 4, LS = { -52, 0, -44 }, LE = 20,
		RH = { 30, 0, 10 }, RK = -112, LH = { 122, 0, -10 }, LK = -112,
	}) },
	{ t = 0.82, ease = "linear", pose = J({
		Root = { -32, 18, 0 }, P = { 0, -1.15, -0.5 }, W = { -22, 14, 0 }, N = { 30, -14, 0 }, RS = { 72, -8, 0 }, RE = 8, LS = { -48, 0, -42 }, LE = 24,
		RH = { 30, 0, 10 }, RK = -110, LH = { 118, 0, -10 }, LK = -110,
	}) },
}

Moves.kits = {
	storm = {
		{ duration = 0.36, impact = 0.1, lock = 0.25, damage = 4, push = 8, lift = 0, dash = 30, limb = "R", reach = { 7, 7.5, 10 }, keys = stormSpear },
		{ duration = 0.36, impact = 0.1, lock = 0.25, damage = 4, push = 8, lift = 0, dash = 30, limb = "L", reach = { 7, 7.5, 10 }, keys = mirror(stormSpear) },
		{ duration = 0.6, impact = 0.11, hits = { 0.11, 0.27 }, lock = 0.45, damage = 3, push = 6, lift = 8, dash = 18, limb = "F", reach = { 8, 8, 10 }, keys = stormKicks },
		{ duration = 1, impact = 0.5, lock = 1.15, damage = 11, heavy = true, push = 60, lift = 44, dash = 0, limb = "R", reach = { 19, 12, 19 }, around = true, keys = stormDive },
	},
	dragon = {
		{ duration = 0.32, impact = 0.09, lock = 0.21, damage = 3, push = 10, lift = 0, dash = 18, limb = "R", keys = fireJab },
		{ duration = 0.32, impact = 0.09, lock = 0.21, damage = 3, push = 10, lift = 0, dash = 18, limb = "L", keys = mirror(fireJab) },
		{ duration = 0.62, impact = 0.1, hits = { 0.1, 0.2, 0.31 }, lock = 0.45, damage = 2, push = 6, lift = 0, dash = 16, limb = "R", keys = fireFlurry },
		{ duration = 0.9, impact = 0.28, lock = 1, damage = 12, heavy = true, push = 40, lift = 62, dash = 30, limb = "R", keys = fireRise },
	},
	ice = {
		{ duration = 0.52, impact = 0.21, lock = 0.42, damage = 6, push = 6, lift = 0, dash = 8, limb = "R", reach = { 7, 8, 14 }, keys = iceSweep },
		{ duration = 0.54, impact = 0.21, lock = 0.43, damage = 6, push = 6, lift = 0, dash = 10, limb = "F", reach = { 7, 8, 14 }, keys = iceCrescent },
		{ duration = 0.68, impact = 0.31, lock = 0.55, damage = 8, push = 8, lift = 16, dash = 14, limb = "F", reach = { 7, 9, 17 }, keys = iceAxe },
		{ duration = 0.98, impact = 0.5, lock = 1.15, damage = 10, heavy = true, push = 60, lift = 30, dash = 0, limb = "R", reach = { 18, 9, 19 }, keys = iceSlam },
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
Moves.dash = { cooldown = 1.6, speed = 62, time = 0.18 } -- a short hop of about 11 studs, the same for everyone
Moves.skill = { cooldown = 14 }
Moves.ult = { cooldown = 1, need = 100, gain = 0.5, range = 60 } -- filled by landing hits: `gain` per point of damage
-- time: how long it lasts, radius: of the damage, ahead: distance from the caster
Moves.powers = {
	dragon = { skill = { time = 2.4, ticks = 8, radius = 7, ahead = 6, length = 34 }, ult = { time = 3.2, ticks = 8, radius = 22 } },
	ice = { skill = { time = 3, radius = 13 }, ult = { time = 1.7, radius = 26 } },
	atom = { skill = { time = 2.2, ticks = 6, radius = 20, ahead = 17 }, ult = { time = 1, radius = 28 } },
	storm = { skill = { time = 0.4, length = 34, width = 9 }, ult = { time = 3, ticks = 9, radius = 25 } },
} :: { [string]: { [string]: any } }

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
Moves.list[Moves.DASH] = { duration = 0.34, impact = 0, lock = 0, damage = 0, push = 0, lift = 0, dash = 0, limb = "R", keys = dashKeys }
local function power(kind: string, index: number, move: Move) Moves.kits[kind][index] = move end
power("dragon", Moves.SKILL, { duration = 0.9, impact = 0.37, lock = 0.75, damage = 3, push = 16, lift = 24, dash = 0, limb = "R", keys = palmBlast })
power("dragon", Moves.SKILL_END, { duration = 1, impact = 0, lock = 0, damage = 10, heavy = true, push = 45, lift = 62, dash = 0, limb = "R", keys = palmBlast })
power("dragon", Moves.ULT, { duration = 1.7, impact = 0.55, lock = 1.5, damage = 4, push = 3, lift = 8, dash = 0, limb = "R", keys = skyCall })
power("dragon", Moves.ULT_END, { duration = 1, impact = 0, lock = 0, damage = 30, heavy = true, push = 85, lift = 55, dash = 0, limb = "R", keys = skyCall })
power("ice", Moves.SKILL, { duration = 0.85, impact = 0.3, lock = 0.55, damage = 0, push = 0, lift = 0, dash = 0, limb = "R", keys = wardKeys })
power("ice", Moves.SKILL_END, { duration = 1, impact = 0, lock = 0, damage = 24, heavy = true, push = 60, lift = 34, dash = 0, limb = "R", keys = wardKeys })
power("ice", Moves.ULT, { duration = 1.2, impact = 0.61, lock = 1.5, damage = 8, heavy = true, push = 30, lift = 20, dash = 0, limb = "R", keys = iceSlam })
power("ice", Moves.ULT_END, { duration = 1, impact = 0, lock = 0, damage = 34, heavy = true, push = 70, lift = 50, dash = 0, limb = "R", keys = iceSlam })
power("atom", Moves.SKILL, { duration = 0.9, impact = 0.37, lock = 0.75, damage = 2, push = 30, lift = 6, dash = 0, limb = "R", keys = palmBlast })
power("atom", Moves.SKILL_END, { duration = 1, impact = 0, lock = 0, damage = 8, heavy = true, push = 55, lift = 45, dash = 0, limb = "R", keys = palmBlast })
power("atom", Moves.ULT, { duration = 2.1, impact = 1.2, lock = 2.1, damage = 0, push = 0, lift = 0, dash = 0, limb = "R", keys = nukeKeys })
power("atom", Moves.ULT_END, { duration = 1, impact = 0, lock = 0, damage = 55, heavy = true, push = 110, lift = 60, dash = 0, limb = "R", keys = nukeKeys })

power("storm", Moves.SKILL, { duration = 0.62, impact = 0.16, lock = 0.4, damage = 14, push = 6, lift = 16, dash = 0, limb = "R", keys = stormSpear })
power("storm", Moves.SKILL_END, { duration = 1, impact = 0, lock = 0, damage = 16, heavy = true, push = 34, lift = 48, dash = 0, limb = "R", keys = stormSpear })
power("storm", Moves.ULT, { duration = 1.5, impact = 0.5, lock = 1.4, damage = 4, push = 3, lift = 6, dash = 0, limb = "R", keys = skyCall })
power("storm", Moves.ULT_END, { duration = 1, impact = 0, lock = 0, damage = 30, heavy = true, push = 85, lift = 58, dash = 0, limb = "R", keys = skyCall })

-- What the cave boss does to a player: a bolt, the head slam, the breath, the ring on the floor.
Moves.kits.boss = {
	{ duration = 1, impact = 0, lock = 0, damage = 14, push = 16, lift = 14, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 26, heavy = true, push = 70, lift = 40, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 12, push = 12, lift = 6, dash = 0, limb = "R", keys = cross },
	{ duration = 1, impact = 0, lock = 0, damage = 16, push = 26, lift = 26, dash = 0, limb = "R", keys = cross },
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
Moves.cold = { slow = 2.5, speed = 8, freeze = 1.8, shatter = 14, immune = 3.5 } -- a heavy ice hit freezes, the next hit breaks the ice
Moves.charge = { max = 5, time = 6, damage = 6 } -- one charge per hit, a heavy atom hit sets them all off

Moves.shock = { every = 5, damage = 8, range = 15, jumps = 3 } -- every fifth lightning hit calls a bolt that jumps to enemies nearby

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

function Moves.sample(index: number, t: number, previous: Pose?, kind: string?): Pose
	return sampleKeys(Moves.get(kind, index).keys, t, previous)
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

-- Lightning stance: low and sideways, two fingers point at the enemy, the other hand waits behind the head.
local stormA: Pose = {
	Root = { 0, -38, 0 }, P = { 0, -0.42, 0 }, W = { -4, -8, 0 }, N = { 2, 44, 0 },
	LS = { 86, 46, 0 }, LE = { 8, 0, 0 }, RS = { 128, 0, 42 }, RE = { 92, 0, 0 },
	LH = { 53, 14, -9 }, LK = { -54, 0, 0 }, RH = { -23, -16, 18 }, RK = { -43, 0, 0 },
}
local stormB: Pose = {
	Root = { 0, -41, 0 }, P = { 0, -0.52, 0.03 }, W = { -6, -8, 0 }, N = { 4, 47, 0 },
	LS = { 80, 48, 0 }, LE = { 16, 0, 0 }, RS = { 134, 0, 46 }, RE = { 98, 0, 0 },
	LH = { 59, 14, -9 }, LK = { -60, 0, 0 }, RH = { -22, -16, 18 }, RK = { -50, 0, 0 },
}
local stormRun: Pose = { -- leans in, both arms trail behind
	W = { -16, 0, 0 }, N = { 14, 0, 0 },
	LS = { -58, 0, -14 }, LE = { 10, 0, 0 }, RS = { -58, 0, 14 }, RE = { 10, 0, 0 },
}
local stormEnter: { Key } = {
	{ t = 0.3, ease = "out", pose = { -- down on one knee, fist on the floor
		Root = { -30, 14, 0 }, P = { 0, -1.15, -0.2 }, W = { -22, 12, 0 }, N = { -6, 0, 0 },
		RS = { 70, -8, 0 }, RE = { 6, 0, 0 }, LS = { -40, 0, -36 }, LE = { 24, 0, 0 },
		RH = { 28, 0, 10 }, RK = { -112, 0, 0 }, LH = { 118, 0, -10 }, LK = { -110, 0, 0 },
	} },
	{ t = 0.44, ease = "linear", pose = {
		Root = { -32, 14, 0 }, P = { 0, -1.2, -0.2 }, W = { -24, 12, 0 }, N = { -8, 0, 0 },
		RS = { 72, -8, 0 }, RE = { 4, 0, 0 }, LS = { -42, 0, -38 }, LE = { 24, 0, 0 },
		RH = { 30, 0, 10 }, RK = { -114, 0, 0 }, LH = { 120, 0, -10 }, LK = { -112, 0, 0 },
	} },
	{ t = 0.64, ease = "out", pose = { -- the bolt hits: thrown upright
		Root = { 10, 0, 0 }, P = { 0, 0.6, 0 }, W = { 14, 0, 0 }, N = { 18, 0, 0 },
		RS = { 20, 0, 84 }, RE = { 20, 0, 0 }, LS = { 20, 0, -84 }, LE = { 20, 0, 0 },
		RH = { 6, 0, 10 }, RK = { -26, 0, 0 }, LH = { -4, 0, -10 }, LK = { -20, 0, 0 },
	} },
	{ t = 1, ease = "back", pose = stormA },
}
Moves.STORM_STRIKE = 0.5 -- seconds into the lightning entrance

type StanceData = { enter: { Key }, time: number, a: Pose, b: Pose, run: Pose }
Moves.stances = {
	dragon = { enter = stanceEnter, time = 0.95, a = stanceA, b = stanceB, run = stanceRun },
	atom = { enter = atomEnter, time = 1.2, a = atomA, b = atomB, run = atomRun },
	storm = { enter = stormEnter, time = 1.1, a = stormA, b = stormB, run = stormRun },
	ice = { enter = iceEnter, time = 1.4, a = iceA, b = iceB, run = iceRun },
} :: { [string]: StanceData }
Moves.ICE_FLARE, Moves.ICE_LAND = 0.31, 0.95 -- seconds into the ice entrance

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
