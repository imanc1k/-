-- Pictures for the buttons and the menu, put together from pictures and shapes that are already in the game: nothing has to be uploaded for them.
-- A picture is a list of layers, one over the other. Places are counted from the middle, y goes up, the whole picture is one wide and one high.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Icons = {}

local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb, rad = Color3.fromRGB, math.rad
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local function id(name: string): string return "rbxassetid://" .. name end

-- name = { picture, how many frames in a row, width of the picture in pixels (only for those with frames or cut ones) }
Icons.PICTURES = {
	Glow = { id("__GLOWWHITE__") }, Ring = { id("__RINGWHITE__") }, Dust = { id("__DUST__") }, Stream = { id("__STREAM__") }, Bolt = { id("__BOLT__") }, BoltB = { id("__BOLTB__") }, Flake = { id("__ICEFLAKE__") },
	Chain = { id("__CHAIN__") }, Vine = { id("__VINE__") }, Swirl = { id("__SWIRL__") }, Slash = { id("__SLASHWHITE__") }, Pool = { id("__POOL__") }, Crack = { id("__CRACKWHITE__") }, Puddle = { id("__PUDDLE__") },
	Claw = { id("__CLAW__") }, Bubble = { id("__BUBBLE__") }, Feather = { id("__FEATHER__") }, Star = { id("__STAR__") }, Halo = { id("__HALO__") }, Hole = { id("__HOLE__") }, Impact = { id("__IMPACTWHITE__") }, Rift = { id("__RIFT__") },
	Aim = { id("__AIM__") }, Galaxy = { id("__GALAXY__") }, Cube = { id("__CUBEGLASS__") }, Disc = { id("__RAYDISC__") }, Kite = { id("__RAYSTAR__") }, Orb = { id("__ICEORB__") }, Floor = { id("__ICEFLOOR__") }, Frost = { id("__ICEFROST__") },
	Smoke = { id("__SMOKE__"), 4, 1024 }, Splash = { id("__SPLASH__"), 4, 1024 }, Arc = { id("__ARC__"), 4, 1024 }, Flame = { id("__FLAME__"), 4, 1024 }, Wisp = { id("__WISP__"), 4, 1024 }, Twister = { id("__TWISTER__"), 4, 1024 },
	Fire = { id("__DRAGONFIRE__"), 4, 1024 }, BoomFire = { id("__BOOMFIRE__"), 4, 1024 }, BoomAtom = { id("__BOOMATOM__"), 4, 1024 }, Wasp = { id("__WASP__"), 2, 512 },
	IconFire = { id("__ICONFIRE__"), 1, 256 }, IconIce = { id("__ICONICE__"), 1, 256 }, IconAtom = { id("__ICONATOM__"), 1, 256 }, SigilFire = { id("__SIGILFIRE__") }, SigilAtom = { id("__SIGILATOM__") },
	FiendTail = { id("__FIENDTAIL__") }, FiendArm = { id("__FIENDARM__") }, FiendPrint = { id("__FIENDPRINT__") }, FiendThread = { id("__FIENDTHREAD__") }, FiendRift = { id("__FIENDRIFT__") }, FiendWater = { id("__FIENDWATER__") }, -- src/fiend_textures.py
	DawnRay = { id("__DAWNSHINE__") }, DawnSun = { id("__DAWNSUN__") }, DawnCrack = { id("__DAWNSPLIT__") }, DawnShadeA = { id("__DAWNSHADEA__") }, DawnShadeB = { id("__DAWNSHADEB__") }, -- src/dawn_textures.py
	dragon = { id("__CIRCLEFIRE__"), 1, 1024 }, ice = { id("__CIRCLEICE__"), 1, 1024 }, atom = { id("__CIRCLEATOM__"), 1, 1024 }, demon = { id("__SEALDEMON__"), 1, 1024 }, bolt = { id("__SEALBOLT__"), 1, 1024 }, water = { id("__SEALWATER__"), 1, 1024 },
	earth = { id("__SEALEARTH__"), 1, 1024 }, wind = { id("__SEALWIND__"), 1, 1024 }, light = { id("__SEALLIGHT__"), 1, 1024 }, poison = { id("__SEALPOISON__"), 1, 1024 }, void = { id("__SEALLIGHT__"), 1, 1024 },
} :: { [string]: { any } }

type Layer = { [string]: any }
-- A flat picture. more: x, y, turn (degrees, clockwise), clear, wide (width against height), frame (from 1), flip, cut ({ x, y, size } of the picture, 0..1)
local function P(name: string, size: number, color: any, more: Layer?): Layer
	local out: Layer = { picture = name, size = size, color = color or "W" }
	for key, value in more or {} do out[key] = value end
	return out
end
-- A plain plate with round corners.
local function B(x: number, y: number, wide: number, high: number, color: any, more: Layer?): Layer
	local out: Layer = { box = Vector2.new(wide, high), x = x, y = y, color = color }
	for key, value in more or {} do out[key] = value end
	return out
end
-- Shapes in the round: { name, where, scale, colour? }. A colour takes the picture of the shape away.
local function S(list: { { any } }, bright: number?): Layer return { shapes = list, bright = bright or 1 } end
local function at(x: number, y: number, z: number?, turnX: number?, turnY: number?, turnZ: number?): CFrame -- degrees
	return C(x, y, z or 0) * A(0, 0, rad(turnZ or 0)) * A(rad(turnX or 0), 0, 0) * A(0, rad(turnY or 0), 0)
end
local function meteor(x: number, y: number, size: number, ball: any, tail: any, book: string): { Layer } -- falls to the lower left
	return {
		P(book, size * 1.9, tail, { x = x + size * 0.52, y = y + size * 0.52, turn = 45, frame = 6, wide = 0.8 }),
		P("BoomFire", size * 1.25, ball, { x = x, y = y, frame = 7 }),
	}
end
local function chain(turn: number): { Layer } -- from edge to edge
	local out = {}
	for i = -1, 1 do table.insert(out, P("Chain", 0.4, "W", { wide = 0.5, turn = turn, x = math.sin(rad(turn)) * i * 0.39, y = math.cos(rad(turn)) * i * 0.39 })) end
	return out
end
local function join(...: { Layer }): { Layer }
	local out = {}
	for _, list in { ... } do for _, layer in list do table.insert(out, layer) end end
	return out
end

-- The golem of the earth hero, whole: `base` is its middle, `size` as in StoneFX.
local function golem(base: CFrame, size: number): { { any } }
	local out = { { "GolemTorso", base, size }, { "GolemHead", base * C(0, 0.42 * size, -0.24 * size), size }, { "GolemEyes", base * C(0, 0.42 * size, -0.24 * size), size, rgb(255, 190, 90) } }
	for side = -1, 1, 2 do
		local upper = base * C(side * 0.98 * size, 0, 0) * A(0.25, 0, side * 0.3)
		local fore = upper * C(0, -size, 0) * A(1.1, 0, side * -0.35)
		table.insert(out, { "GolemArm", upper, size })
		table.insert(out, { "GolemFore", fore, size })
		table.insert(out, { "RockFist", fore * C(0, -1.05 * size, 0), size * 0.8 })
	end
	return out
end

local EMBER, GOLD = rgb(255, 170, 70), rgb(255, 226, 140)
local FROST = rgb(206, 236, 255) -- shapes with long thin needles get colours of their own: their picture, the common colour table, runs together when it is drawn small
-- The heroes themselves, for the cards of the menu: a block figure with what makes the hero. One unit is the width of the card.
-- lift: the arm forwards and up, spread: the arm sideways, in degrees.
local function man(base: CFrame, head: any, body: any, legs: any, eyes: any, left: { number }, right: { number }): { { any } }
	local out = {
		{ "Head", base * C(0, 0.335, 0), V(0.25, 0.25, 0.25), head }, { "Box", base * C(0, 0, 0), V(0.4, 0.4, 0.2), body },
		{ "Box", base * C(-0.102, -0.4, 0) * A(rad(6), 0, rad(-3)), V(0.19, 0.4, 0.19), legs }, { "Box", base * C(0.102, -0.4, 0) * A(rad(-6), 0, rad(3)), V(0.19, 0.4, 0.19), legs },
		{ "Box", base * C(-0.05, 0.35, 0.122), V(0.045, 0.026, 0.01), eyes }, { "Box", base * C(0.05, 0.35, 0.122), V(0.045, 0.026, 0.01), eyes },
	}
	for i, arm in { left, right } do
		local side = i * 2 - 3
		table.insert(out, { "Box", base * C(side * 0.3, 0.13, 0) * A(rad(-arm[1]), 0, rad(side * arm[2])) * C(0, -0.13, 0), V(0.18, 0.4, 0.18), head })
	end
	return out
end
Icons.list = {
	dragon = {
		wave = { P("Glow", 2, "M", { clear = 0.35 }), P("IconFire", 1.04) },
		rain = join({ P("Glow", 2, "M", { clear = 0.4 }) }, meteor(0.16, 0.12, 0.3, nil, nil, "Fire"), meteor(-0.2, 0.02, 0.24, nil, nil, "Fire"), meteor(-0.02, -0.26, 0.36, nil, nil, "Fire")),
		skill = { P("Glow", 2, "M", { clear = 0.4 }), P("Glow", 0.62, "M", { y = 0.2, wide = 0.5 }), P("Fire", 1.25, nil, { y = 0.14, turn = 180, frame = 2, wide = 0.62 }), P("Fire", 1.1, nil, { y = 0.2, turn = 180, frame = 9, wide = 0.4 }), P("Fire", 0.52, nil, { x = -0.24, y = -0.26, frame = 3, turn = 38 }), P("Fire", 0.52, nil, { x = 0.24, y = -0.26, frame = 9, turn = -38, flip = true }), P("Star", 0.9, GOLD, { y = -0.26 }) },
		four = { P("Glow", 2, "M", { clear = 0.4 }), P("Fire", 0.8, nil, { x = -0.26, y = 0.02, frame = 3 }), P("Fire", 0.8, nil, { x = 0.26, y = 0.02, frame = 9, flip = true }), P("IconFire", 0.7, nil, { y = -0.04 }), P("Star", 0.4, GOLD, { x = -0.26, y = -0.2 }), P("Star", 0.4, GOLD, { x = 0.26, y = -0.2 }) },
		five = { P("Glow", 2, "M", { clear = 0.35 }), P("dragon", 1.06, "W"), P("Fire", 0.6, nil, { x = -0.24, y = -0.24, frame = 9, turn = -24, flip = true }), P("Fire", 0.6, nil, { x = 0.24, y = -0.24, frame = 2, turn = 24 }), P("Star", 0.36, GOLD, { x = 0.12, y = 0.14 }) },
		ult = { P("dragon", 1.02, "W"), P("Glow", 1.7, "M", { clear = 0.15 }), P("Fire", 0.8, nil, { x = 0.1, y = -0.16, frame = 2, wide = 1.1 }), P("Fire", 0.7, nil, { x = 0.27, y = 0.04, frame = 9, turn = 24 }), P("Fire", 0.66, nil, { x = -0.2, y = -0.2, frame = 12, turn = -20, flip = true }), S({ { "LeviTop", at(-0.01, 0.07, 0, 12, 128, -14), 0.92, rgb(255, 112, 22) }, { "LeviJaw", at(-0.01, 0.01, 0, -20, 128, -14), 0.92, rgb(196, 46, 6) } }, 1.3), P("Star", 0.42, GOLD, { x = -0.03, y = 0.16 }) },
	},
	ice = {
		wave = { P("Glow", 2, "M", { clear = 0.45 }), P("Frost", 0.9, "P", { y = -0.32, wide = 1.2 }), S({ { "IceWave", at(0, -0.36, 0, 6, 128, 0), 0.5 } }, 1.15), P("Flake", 0.3, "W", { x = -0.32, y = 0.3 }) },
		rain = { P("Glow", 2, "M", { clear = 0.45 }), S({ { "IceSpear", at(-0.3, -0.05, 0, 90, 50, 0), 0.66 }, { "IceSpear", at(-0.17, 0.06, 0, 90, 25, 0), 0.76 }, { "IceSpear", at(0.17, 0.06, 0, 90, -25, 0), 0.76 }, { "IceSpear", at(0.3, -0.05, 0, 90, -50, 0), 0.66 }, { "IceSpear", at(0, 0.08, 0.1, 90, 0, 0), 0.94 } }, 1.1), P("Star", 0.4, "W", { y = 0.38 }) },
		skill = { P("Glow", 2, "M", { clear = 0.4 }), S({ { "IceMirrorGlass", at(0, -0.42, 0, 0, 200, 0), 0.82, "M" }, { "IceMirror", at(0, -0.42, 0, 0, 200, 0), 0.82 } }, 1.1), P("Star", 0.6, "W", { x = 0.1, y = 0.2 }) },
		four = { P("Glow", 2, "M", { clear = 0.45 }), P("Frost", 0.8, "P", { y = -0.34, wide = 1.3 }), S({ { "IceBall", at(0, 0.02, 0, 20, 30, 0), 0.8 } }, 1.1), P("Star", 0.5, "W", { x = -0.16, y = 0.2 }) },
		five = { P("Glow", 2, "M", { clear = 0.45 }), S({ { "IceBlade", at(-0.32, -0.34, 0, 0, 20, -42), 0.98 }, { "IceBladeCore", at(-0.32, -0.34, 0, 0, 20, -42), 0.98, "W" } }, 1.15), P("Star", 0.55, "W", { x = 0.3, y = 0.32 }) },
		ult = { P("ice", 1.02, "W"), P("Glow", 1.6, "M", { clear = 0.3 }), S({ { "IceBurst", at(0, -0.36, 0, 12, 20, 0), 0.86 } }, 1.1), P("Star", 0.8, "W", { y = 0.1 }) },
	},
	atom = {
		wave = { P("Glow", 2, "M", { clear = 0.4 }), P("Stream", 0.62, "M", { x = 0.08, y = 0.14, turn = -55, wide = 0.3 }), P("Stream", 0.62, "M", { x = 0.08, y = -0.14, turn = -125, wide = 0.3 }), P("IconAtom", 0.5, nil, { x = -0.24 }), P("IconAtom", 0.38, nil, { x = 0.29, y = 0.29 }), P("IconAtom", 0.38, nil, { x = 0.29, y = -0.29 }) },
		rain = { P("Glow", 2, "M", { clear = 0.35 }), P("Impact", 1.1, "D"), P("Ring", 0.98, "P"), P("Ring", 0.76, "M"), P("IconAtom", 0.56), P("Star", 0.6, "W", { x = 0.26, y = 0.26 }) },
		skill = { P("Glow", 2.2, "M", { clear = 0.3 }), P("Galaxy", 1.06), P("Disc", 0.44, BLACK), P("Ring", 0.52, rgb(255, 214, 150)), P("Ring", 0.6, rgb(255, 140, 70)) },
		four = { P("Glow", 2, "M", { clear = 0.4 }), P("Stream", 1.1, "M", { turn = 45, wide = 0.5 }), P("Stream", 1.1, "W", { turn = 45, wide = 0.2 }), P("Ring", 0.86, "P", { x = -0.14, y = -0.14 }), P("Ring", 0.68, "M", { x = -0.14, y = -0.14 }), P("Impact", 0.5, "W", { x = 0.3, y = 0.3 }) },
		five = { P("Glow", 2, "M", { clear = 0.45 }), P("Slash", 0.7, "M", { turn = 18 }), P("Slash", 0.7, "P", { turn = 90 }), P("Slash", 0.7, "M", { turn = 162 }), P("Slash", 0.7, "P", { turn = 234 }), P("Slash", 0.7, "M", { turn = 306 }), P("Star", 0.8, "W") },
		ult = { P("atom", 1.02, "W"), P("Glow", 1.7, "M", { clear = 0.25 }), P("Cube", 0.6, "W", { turn = 12 }), P("IconAtom", 0.42) },
	},
	demon = {
		wave = { P("Glow", 2, "M", { clear = 0.45 }), P("FiendArm", 0.8, "W", { x = -0.24, y = -0.26, turn = 45, wide = 0.3 }), S({ { "FiendHand", at(-0.06, -0.06, 0, 0, 180, -42), 0.62 } }, 1.7) },
		rain = { P("Glow", 2, "M", { clear = 0.3 }), S({ { "FiendHeart", at(0, 0.12, 0, 0, 196, 0), 0.62 }, { "FiendHand", at(0.02, -0.46, 0.2, -30, 180, 0), 0.6 } }, 1.7) },
		skill = { P("Glow", 2, "M", { clear = 0.45 }), P("FiendRift", 0.92, "W", { wide = 0.62, y = 0 }), S({ { "FiendGate", at(0, -0.46, 0, 0, 180, 0), 0.38 } }, 1.4) },
		four = { P("Glow", 2, "M", { clear = 0.5 }), P("FiendThread", 1.35, "W", { turn = 45, wide = 0.42 }), P("FiendThread", 1.35, "W", { turn = 45, wide = 0.42 }), P("FiendPrint", 0.66, "W", { x = 0.16, y = 0.16, turn = 12 }), P("FiendPrint", 0.44, rgb(255, 214, 190), { x = -0.27, y = -0.27, turn = -20 }) },
		five = { P("Glow", 2, "M", { clear = 0.35 }), S({ { "FiendTorso", at(0, -0.3, 0, 0, 188, 0), 0.34 }, { "FiendHead", at(0, -0.16, -0.12, 0, 188, 0), 0.4 } }, 1.7) },
		ult = { P("Glow", 2, "D", { clear = 0.2 }), P("FiendWater", 0.9, "W", { y = -0.3, wide = 1.15 }), P("FiendArm", 0.6, "W", { y = -0.3, wide = 0.42 }), S({ { "FiendHand", at(-0.33, -0.3, 0.1, 0, 180, 18), 0.32 }, { "FiendHand", at(0.33, -0.3, 0.1, 0, 180, -18), 0.32 }, { "FiendHand", at(0, -0.12, 0, 0, 180, 0), 0.56 } }, 1.7) },
	},
	bolt = {
		wave = { P("Glow", 2, "M", { clear = 0.5 }), P("Bolt", 0.62, "M", { x = 0.2, y = 0.27, turn = 18, wide = 0.55 }), P("Crack", 0.8, "D", { y = -0.36, wide = 1.3 }), S({ { "StormRod", at(-0.05, -0.06, 0, 0, 20, 158), V(1.6, 0.86, 1.6) } }, 1.6), P("Star", 0.5, "W", { x = 0.12, y = 0.34 }) },
		rain = { P("Glow", 2, "M", { clear = 0.45 }), S({ { "StormDrum", at(-0.25, -0.17, 0, 0, 26, 0), 0.5 }, { "StormDrum", at(0.25, -0.17, 0, 0, -26, 0), 0.5 }, { "StormDrum", at(0, 0.23, -0.1, -12, 0, 0), 0.5 } }, 1.4), P("Bolt", 0.9, "M", { x = 0.02, y = -0.06, turn = 8, wide = 0.6 }), P("Star", 0.5, "W", { x = 0, y = -0.05 }) },
		skill = { P("Glow", 2, "M", { clear = 0.4 }), P("Bolt", 0.66, "M", { x = -0.24, y = -0.27, turn = 66, wide = 0.95 }), P("BoltB", 0.66, "M", { x = -0.02, y = -0.02, turn = -34, wide = 0.95 }), P("Bolt", 0.66, "M", { x = 0.2, y = 0.22, turn = 66, wide = 0.95 }), P("Bolt", 0.6, "W", { x = -0.24, y = -0.27, turn = 66, wide = 0.45 }), P("BoltB", 0.6, "W", { x = -0.02, y = -0.02, turn = -34, wide = 0.45 }), P("Bolt", 0.6, "W", { x = 0.2, y = 0.22, turn = 66, wide = 0.45 }), P("Star", 1, "W", { x = 0.32, y = 0.32 }) },
		four = { P("Glow", 2, "M", { clear = 0.5 }), P("BoltB", 0.66, "M", { turn = 90, wide = 0.6 }), P("Disc", 0.4, "D", { x = -0.27 }), P("Disc", 0.4, rgb(120, 170, 255), { x = 0.27 }), B(-0.27, 0, 0.24, 0.07, "W"), B(-0.27, 0, 0.07, 0.24, "W"), B(0.27, 0, 0.24, 0.07, "W"), P("Star", 0.5, "W") },
		five = { P("Glow", 2, "M", { clear = 0.5 }), P("Bolt", 0.8, "M", { y = 0.16, turn = 90, wide = 0.42 }), P("BoltB", 0.8, "M", { y = -0.12, turn = 90, wide = 0.42 }), S({ { "StormRod", at(-0.34, 0, 0, 0, 20, 180), V(1.3, 0.84, 1.3) }, { "StormRod", at(0, -0.04, 0.1, 0, 50, 180), V(1.3, 0.9, 1.3) }, { "StormRod", at(0.34, 0, 0, 0, 80, 180), V(1.3, 0.84, 1.3) } }, 1.6) },
		ult = { P("Glow", 2.2, "M", { clear = 0.25 }), P("Dust", 0.7, rgb(40, 38, 54), { y = 0.38, wide = 1.7 }), P("Bolt", 1.0, "M", { x = 0, y = 0.02, turn = 0, wide = 1.20 }), P("BoltB", 0.6, "M", { x = -0.2, y = 0.12, turn = -48, wide = 0.84 }), P("Bolt", 0.6, "M", { x = 0.2, y = 0.16, turn = 48, wide = 0.84 }), P("BoltB", 0.44, "M", { x = 0.16, y = -0.12, turn = 62, wide = 0.84 }), P("Bolt", 0.4, "M", { x = -0.15, y = -0.14, turn = -64, wide = 0.84 }), P("Bolt", 1.0, "W", { x = 0, y = 0.02, turn = 0, wide = 0.60 }), P("BoltB", 0.6, "W", { x = -0.2, y = 0.12, turn = -48, wide = 0.42 }), P("Bolt", 0.6, "W", { x = 0.2, y = 0.16, turn = 48, wide = 0.42 }), P("BoltB", 0.44, "W", { x = 0.16, y = -0.12, turn = 62, wide = 0.42 }), P("Bolt", 0.4, "W", { x = -0.15, y = -0.14, turn = -64, wide = 0.42 }), P("Crack", 0.4, "W", { y = -0.42, wide = 2.2 }), P("Star", 0.7, "W", { y = -0.4 }) },
	},
	water = {
		wave = { P("Glow", 2, "M", { clear = 0.5 }), P("Stream", 0.5, "M", { x = -0.24, y = 0.06, wide = 0.5 }), P("Stream", 0.72, "P", { y = 0.1, wide = 0.5 }), P("Stream", 0.5, "M", { x = 0.24, y = 0.06, wide = 0.5 }), P("Dust", 0.5, "W", { y = -0.2, wide = 1.9 }), B(0, -0.32, 0.92, 0.05, "W", { round = 0.5 }), B(0, -0.32, 0.8, 0.02, "K", { round = 0.5 }) },
		rain = { P("Glow", 2, "M", { clear = 0.5 }), S({ { "SeaDrop", at(-0.3, 0.12, 0, 0, 0, 30), 0.3 }, { "SeaDrop", at(0.02, 0.2, 0, 0, 0, 0), 0.36 }, { "SeaDrop", at(0.32, 0.1, 0, 0, 0, -30), 0.3 }, { "SeaDrop", at(-0.17, -0.12, 0, 0, 0, 20), 0.22 }, { "SeaDrop", at(0.18, -0.12, 0, 0, 0, -20), 0.22 } }, 1.2), P("Star", 0.44, "W", { y = -0.32 }) },
		skill = { P("Glow", 2, "M", { clear = 0.5 }), P("Slash", 1, "D", { turn = 60 }), P("Slash", 0.94, "M", { turn = 40, x = -0.1 }), P("Slash", 0.94, "M", { turn = 220, x = 0.1 }), P("Slash", 0.72, "P", { turn = 30, x = -0.1 }), P("Slash", 0.72, "P", { turn = 210, x = 0.1 }), P("Impact", 0.4, "W") },
		four = { P("Glow", 2, "M", { clear = 0.4 }), S({ { "SeaSharkTail", at(0, 0, 0, 14, 128, 6) * C(0, 0.012, 0.198) * A(0, 0.3, 0), 0.3 }, { "SeaShark", at(0, 0, 0, 14, 128, 6), 0.3 }, { "SeaSharkJaw", at(0, 0, 0, 14, 128, 6) * C(0, -0.06, -0.24) * A(-0.6, 0, 0), 0.3 } }, 1.35), P("Dust", 0.5, "P", { y = -0.36, wide = 1.8 }) },
		five = { P("Glow", 2, "M", { clear = 0.4 }), P("Bubble", 0.94, "W"), P("Bubble", 0.94, "M", { clear = 0.4 }), P("Swirl", 0.74, "P", { clear = 0.35 }), P("Bubble", 0.26, "W", { x = 0.3, y = -0.32 }), P("Bubble", 0.18, "W", { x = -0.34, y = -0.3 }) },
		ult = { P("Glow", 2, "D", { clear = 0.1 }), P("Glow", 1.1, "P", { y = 0.4, wide = 1.8, clear = 0.2 }), S({ { "WhaleTail", at(0.04, 0, 0, 8, 146, 4) * C(0, 0.0252, 0.35) * A(0.25, 0, 0), 0.28 }, { "WhaleBody", at(0.04, 0, 0, 8, 146, 4), 0.28 }, { "WhaleJaw", at(0.04, 0, 0, 8, 146, 4) * C(0, -0.0168, -0.1173) * A(-0.6, 0, 0), 0.28 }, { "WhaleFin", at(0.04, 0, 0, 8, 146, 4) * C(0.126, -0.056, -0.07), 0.28 }, { "WhaleFinL", at(0.04, 0, 0, 8, 146, 4) * C(-0.126, -0.056, -0.07), 0.28 } }, 1.7), P("Bubble", 0.14, "W", { x = -0.34, y = 0.12 }), P("Bubble", 0.1, "W", { x = -0.26, y = 0.26 }) },
	},
	earth = {
		wave = { P("Glow", 2, "M", { clear = 0.45 }), P("Dust", 0.7, "P", { x = -0.2, y = -0.3, wide = 1.7, clear = 0.2 }), S({ { "RockSlab", at(0.1, 0.02, 0, 6, 214, 8), 0.72 }, { "RockLump", at(-0.33, 0.24, 0.1, 20, 30), 0.17 }, { "RockLump", at(-0.36, -0.08, 0.1, 70, 10), 0.12 }, { "RockLump", at(-0.27, -0.34, 0.1, 10, 80), 0.2 } }, 1.25) },
		rain = { P("Glow", 2, "M", { clear = 0.45 }), P("Kite", 0.6, rgb(255, 176, 84), { y = -0.18, wide = 0.8 }), S({ { "RockSlab", at(-0.24, 0.02, 0, 0, 240, 20), 0.74 }, { "RockSlab", at(0.24, 0.02, 0, 0, 120, -20), 0.74 }, { "RockLump", at(0, -0.36, 0.2, 20, 40), 0.26 } }, 1.2) },
		skill = { P("Glow", 2, "M", { clear = 0.4 }), P("Dust", 0.7, "P", { y = -0.3, wide = 1.9, clear = 0.2 }), S({ { "RockFist", at(0, 0.08, 0, 0, 200, 180), 0.44 }, { "RockLump", at(-0.27, -0.33, 0.1, 20, 30), 0.34 }, { "RockLump", at(0.28, -0.34, 0.1, 60, 80), 0.32 }, { "RockLump", at(0.01, -0.38, 0.25, 100, 10), 0.3 }, { "RockLump", at(-0.36, 0.2, 0, 30, 10), 0.13 }, { "RockLump", at(0.36, 0.1, 0, 70, 10), 0.11 } }, 1.2) },
		four = { P("Glow", 2, "M", { clear = 0.35 }), S(golem(at(0, 0.02, 0, 6, 200, 0), 0.31), 1.3) },
		five = { P("Glow", 2, "M", { clear = 0.45 }), P("Crack", 0.96, rgb(255, 176, 84), { y = -0.3, wide = 2 }), P("Dust", 0.5, "P", { y = -0.32, wide = 2.2, clear = 0.4 }), S({ { "RockFist", at(0, 0.06, 0, 0, 200, 0), 0.5 } }, 1.2) },
		ult = { P("Glow", 2, "M", { clear = 0.3 }), P("Kite", 1.3, rgb(255, 176, 84), { y = -0.1, wide = 0.42 }), P("Dust", 0.6, "P", { y = 0.32, wide = 1.7, clear = 0.4 }), S({ { "CanyonA", at(-0.36, 0.34, 0, 12, 226), V(0.8, 0.95, 0.5) }, { "CanyonB", at(0.36, 0.34, 0, 12, 134), V(0.8, 0.95, 0.5) }, { "RockLump", at(-0.05, 0.16, 0.2, 10, 40), 0.13 }, { "RockLump", at(0.07, -0.12, 0.2, 70, 40), 0.1 } }, 1.2) },
	},
	wind = {
		wave = { P("Glow", 2, "M", { clear = 0.5 }), P("Slash", 1.05, "D", { turn = 30, y = -0.1 }), S({ { "HawkBody", at(0, -0.15, 0, 58, 0, 0), 0.4 }, { "HawkWing", at(0.06, -0.06, 0, 58, 0, 16), 0.46 }, { "HawkWingL", at(-0.06, -0.06, 0, 58, 0, -16), 0.46 } }, 1.3) },
		rain = { P("Glow", 1.7, "K", { clear = 0.1 }), P("Ring", 1.02, "P"), P("Ring", 0.66, "M", { clear = 0.3 }), S({ { "Boulder", at(-0.24, 0.16, 0, 20, 30), 0.2 }, { "Boulder", at(0.22, 0.2, 0, 60, 90), 0.16 }, { "Boulder", at(0.26, -0.2, 0, 100, 10), 0.22 }, { "Boulder", at(-0.2, -0.24, 0, 30, 60), 0.15 } }, 1.2), P("Star", 0.42, "W") },
		skill = { P("Glow", 2, "M", { clear = 0.5 }), P("Slash", 0.9, "M", { turn = 35 }), P("Slash", 0.9, "P", { turn = 155 }), P("Slash", 0.9, "W", { turn = 275 }), P("Impact", 0.5, "W") },
		four = { P("Glow", 2, "M", { clear = 0.5 }), S({ { "HawkWing", at(0.05, -0.1, 0, 78, 0, 26), 0.62 }, { "HawkWingL", at(-0.05, -0.1, 0, 78, 0, -26), 0.62 } }, 1.35), P("Glow", 0.4, "W", { clear = 0.2 }) },
		five = { P("Glow", 2, "M", { clear = 0.5 }), P("Ring", 0.96, "D", { x = 0.2, wide = 0.4 }), P("Ring", 0.7, "M", { x = 0.02, wide = 0.4 }), P("Ring", 0.42, "P", { x = -0.14, wide = 0.4 }), P("Star", 0.6, "W", { x = -0.28 }) },
		ult = { P("Glow", 2, rgb(255, 206, 130), { clear = 0.2, y = -0.2 }), P("Glow", 0.62, "W", { y = -0.2 }), P("Dust", 0.62, "W", { x = -0.3, y = -0.3, wide = 1.3 }), P("Dust", 0.62, "W", { x = 0.3, y = -0.3, wide = 1.3 }), P("Dust", 0.5, "P", { x = -0.36, y = -0.14 }), P("Dust", 0.46, "P", { x = 0.36, y = -0.16 }), P("Stream", 0.5, "W", { y = 0.3, wide = 0.12 }) },
	},
	light = {
		wave = { P("Glow", 2, "M", { clear = 0.5 }), P("DawnRay", 1, rgb(255, 84, 84), { x = 0.36, y = 0.34, turn = 117, wide = 0.16 }), P("DawnRay", 1, rgb(255, 150, 58), { x = 0.36, y = 0.24, turn = 108, wide = 0.16 }), P("DawnRay", 1, rgb(255, 212, 78), { x = 0.36, y = 0.14, turn = 99, wide = 0.16 }), P("DawnRay", 1, rgb(84, 214, 128), { x = 0.36, y = 0.03, turn = 90, wide = 0.16 }), P("DawnRay", 1, rgb(66, 190, 232), { x = 0.36, y = -0.07, turn = 81, wide = 0.16 }), P("DawnRay", 1, rgb(92, 116, 255), { x = 0.36, y = -0.18, turn = 72, wide = 0.16 }), P("DawnRay", 1, rgb(186, 96, 246), { x = 0.36, y = -0.29, turn = 63, wide = 0.16 }), P("DawnRay", 0.9, "W", { x = -0.5, turn = 90, wide = 0.16 }), S({ { "DawnPrism", at(-0.08, 0, 0, 8, 28, 0), 0.92 } }, 1.35) },
		rain = { P("Glow", 2, "M", { clear = 0.5 }), S({ { "DawnFeatherA", at(0, -0.46, 0, 0, 0, 58), V(1.5, 0.86, 1) }, { "DawnFeatherB", at(0, -0.46, 0.02, 0, 0, 29), V(1.5, 0.96, 1) }, { "DawnFeatherA", at(0, -0.46, 0.04, 0, 0, 0), V(1.5, 1, 1) }, { "DawnFeatherB", at(0, -0.46, 0.02, 0, 0, -29), V(1.5, 0.96, 1) }, { "DawnFeatherA", at(0, -0.46, 0, 0, 0, -58), V(1.5, 0.86, 1) } }, 1.4) },
		skill = { P("Glow", 2, "M", { clear = 0.5 }), P("Glow", 0.9, GOLD, { y = -0.08, clear = 0.3 }), P("DawnRay", 1.15, "M", { x = -0.21, y = 0.02, turn = 30, wide = 0.3 }), P("DawnRay", 1.15, "M", { x = 0.21, y = 0.02, turn = -30, wide = 0.3 }), P("DawnRay", 1.15, "M", { y = -0.35, turn = 90, wide = 0.3 }), P("DawnRay", 1.1, "W", { x = -0.21, y = 0.02, turn = 30, wide = 0.1 }), P("DawnRay", 1.1, "W", { x = 0.21, y = 0.02, turn = -30, wide = 0.1 }), P("DawnRay", 1.1, "W", { y = -0.35, turn = 90, wide = 0.1 }) },
		four = { P("Glow", 2, "M", { clear = 0.5 }), S({ { "DawnPost", at(0, 0.3, 0), V(1, 0.8, 1) }, { "DawnBeam", at(0, 0.3, 0.06, 0, 0, 12), V(0.86, 1, 1) }, { "DawnPan", at(-0.41, 0.21, 0.06), V(0.44, 0.48, 0.44) }, { "DawnPan", at(0.41, 0.39, 0.06), V(0.44, 0.48, 0.44) } }, 1.3) },
		five = { P("Glow", 2, "M", { clear = 0.5 }), S({ { "DawnGlass", at(0, -0.45, 0), V(0.66, 0.54, 0.6) }, { "DawnFrame", at(0, -0.45, 0), V(0.66, 0.54, 0.6) } }, 1.45), P("DawnCrack", 0.5, "W", { x = 0.1, y = -0.04, clear = 0.2 }) },
		ult = { P("DawnSun", 1.5, "W", { y = 0.16 }), P("DawnShadeA", 0.62, rgb(12, 10, 18), { y = -0.06, wide = 0.42 }), P("DawnShadeB", 0.24, rgb(12, 10, 18), { x = 0.06, y = -0.44, wide = 1, turn = 12 }), P("DawnRay", 1.5, "W", { y = -0.32, turn = 90, wide = 0.12 }), P("DawnRay", 1.5, "M", { y = -0.32, turn = 90, wide = 0.24, clear = 0.4 }) },
	},
	poison = {
		wave = { P("Glow", 2, "M", { clear = 0.4 }), P("Puddle", 0.6, BLACK, { y = -0.34, wide = 1.7 }), S({ { "ViperTop", at(0.17, 0.04, 0, -8, 128), 0.8 }, { "ViperJaw", at(0.17, 0.01, 0, 20, 128), 0.8 } }, 1.5), P("Star", 0.4, "W", { x = -0.24, y = 0.02 }) },
		rain = { P("Glow", 2, "M", { clear = 0.45 }), P("Puddle", 0.7, BLACK, { y = -0.34, wide = 1.7 }), S({ { "ViperTop", at(-0.08, 0.16, -0.3, -8, 136), 0.62 }, { "ViperJaw", at(-0.08, 0.14, -0.3, 20, 136), 0.62 }, { "ViperTop", at(0.1, -0.1, 0, -8, 222), 0.6 }, { "ViperJaw", at(0.1, -0.12, 0, 20, 222), 0.6 } }, 1.5) },
		skill = { P("Glow", 2, "M", { clear = 0.4 }), S(man(C(0.3, 0.1, -1.5) * A(0, rad(-14), 0), rgb(196, 176, 214), rgb(178, 160, 196), rgb(150, 132, 170), rgb(60, 40, 80), { 18, 18 }, { 18, 18 }), 0.72), S(man(C(-0.24, 0.02, -0.75) * A(0, rad(-24), rad(10)), rgb(116, 74, 160), rgb(44, 26, 64), rgb(24, 14, 38), "W", { 40, 50 }, { 60, 30 }), 0.78), P("Slash", 0.8, "P", { turn = 200, y = -0.06, clear = 0.3 }) },
		four = { P("Glow", 2, "M", { clear = 0.4 }), S({ { "StingTip", at(0.36, 0.18, -0.1, 34, 112), 0.44 } }, 1.6), P("Star", 0.5, "W", { x = -0.22, y = -0.24 }) },
		five = { P("Glow", 2, "M", { clear = 0.4 }), P("Ring", 0.92, "M"), P("Splash", 0.8, "D", { frame = 6 }), P("Puddle", 0.5, BLACK), P("Bubble", 0.26, "P", { x = -0.3, y = 0.22 }), P("Bubble", 0.2, "P", { x = 0.32, y = 0.12 }), P("Bubble", 0.22, "P", { x = 0.08, y = -0.36 }), P("Star", 0.4, rgb(170, 235, 90)) },
		ult = { P("Glow", 2, "D", { clear = 0.1 }), P("Disc", 0.66, rgb(226, 208, 246), { y = 0.2 }), P("Glow", 1.3, "M", { y = 0.2, clear = 0.3 }), S({ { "NightBloom", at(0, -0.66, -0.5, 50, 20), 0.95 } }, 1.5), P("Star", 0.36, "W", { y = -0.08 }) },
	},
	void = { -- the pictures of the thief: his feathers, wings and blade (src/prism_meshes.py), the ten elements as sparks
		wave = { P("Glow", 2, "M", { clear = 0.4 }), P("Ring", 0.94, "M"), P("Slash", 0.8, "P", { turn = 40 }), P("Slash", 0.8, "P", { turn = 220 }), P("Star", 0.7, "W", { x = -0.06, y = 0.02 }), P("Star", 0.4, rgb(255, 120, 50), { x = 0.26, y = 0.24 }), P("Star", 0.36, rgb(120, 230, 90), { x = 0.3, y = -0.18 }), P("Star", 0.36, rgb(190, 100, 255), { x = -0.3, y = 0.26 }), P("Star", 0.34, rgb(255, 220, 80), { x = -0.28, y = -0.26 }) },
		rain = { P("Glow", 2, "M", { clear = 0.45 }), S({ { "PrismShardA", at(-0.06, -0.4, 0, 0, 0, 56), V(1.2, 0.68, 1) }, { "PrismShardB", at(-0.03, -0.4, 0.02, 0, 0, 28), V(1.3, 0.8, 1) }, { "PrismShardA", at(0, -0.4, 0.04), V(1.2, 0.86, 1) }, { "PrismShardB", at(0.03, -0.4, 0.02, 0, 0, -28), V(1.3, 0.8, 1) }, { "PrismShardA", at(0.06, -0.4, 0, 0, 0, -56), V(1.2, 0.68, 1) } }, 1.5), P("Star", 0.4, "W", { y = 0.36 }) },
		skill = { P("Glow", 2, "M", { clear = 0.45 }), P("Slash", 1.06, "M", { turn = 45, x = 0.06, y = 0.06 }), S({ { "PrismBrand", at(-0.26, -0.26, 0, 0, 0, -45), V(1.3, 0.86, 1) } }, 1.5), P("Star", 0.6, "W", { x = 0.32, y = 0.32 }) },
		four = { P("Glow", 2, "M", { clear = 0.45 }), S({ { "PrismBone", at(-0.02, -0.14, 0, 0, 0, -8), 0.34 }, { "PrismBoneL", at(0.02, -0.14, 0, 0, 0, 8), 0.34 } }, 1.5), S({ { "PrismBrand", at(0, 0.2, 0, 0, 0, 180), V(0.9, 0.56, 0.8) } }, 1.6), P("Star", 0.44, "W", { y = -0.36 }) },
		five = { P("Glow", 2, "M", { clear = 0.45 }), S({ { "VoidPane", at(0.08, 0, 0, 0, 24, 0), V(0.42, 0.42, 0.42) } }, 1.5), P("Stream", 0.42, rgb(255, 130, 60), { x = -0.26, y = 0.2, turn = 125, wide = 0.26 }), P("Stream", 0.42, "W", { x = -0.26, y = -0.2, turn = 55, wide = 0.26 }), P("Star", 0.5, "W", { x = -0.06 }) },
		ult = { P("Glow", 2.2, "M", { clear = 0.25 }), P("Stream", 0.52, rgb(255, 110, 40), { turn = 0, y = 0.3, wide = 0.2 }), P("Stream", 0.52, rgb(170, 230, 255), { turn = 36, x = 0.18, y = 0.24, wide = 0.2 }), P("Stream", 0.52, rgb(180, 90, 255), { turn = 72, x = 0.29, y = 0.09, wide = 0.2 }), P("Stream", 0.52, rgb(120, 240, 190), { turn = 108, x = 0.29, y = -0.09, wide = 0.2 }), P("Stream", 0.52, rgb(50, 150, 255), { turn = 144, x = 0.18, y = -0.24, wide = 0.2 }),
			P("Stream", 0.52, rgb(140, 230, 70), { turn = 180, y = -0.3, wide = 0.2 }), P("Stream", 0.52, rgb(200, 140, 80), { turn = 216, x = -0.18, y = -0.24, wide = 0.2 }), P("Stream", 0.52, rgb(255, 225, 70), { turn = 252, x = -0.29, y = -0.09, wide = 0.2 }), P("Stream", 0.52, rgb(255, 246, 200), { turn = 288, x = -0.29, y = 0.09, wide = 0.2 }), P("Stream", 0.52, rgb(230, 30, 60), { turn = 324, x = -0.18, y = 0.24, wide = 0.2 }), S({ { "PrismBrand", at(0, -0.3, 0), V(1.2, 0.72, 1) } }, 1.6), P("Star", 0.5, "W", { y = 0.02 }) },
	},
	other = {
		punch = { P("Impact", 1.1, GOLD), S({ { "StoneFist", at(0, 0.04, 0, 62, 180, 0), 0.7, rgb(240, 196, 158) } }, 1.2) },
		dash = { P("Glow", 1.8, "M", { clear = 0.4 }), P("Stream", 0.46, "P", { turn = 90, x = -0.17, y = 0.14, wide = 0.18 }), P("Stream", 0.46, "P", { turn = 90, x = -0.19, y = -0.14, wide = 0.18 }), P("Slash", 0.86, "D", { turn = 90, x = -0.2 }), P("Slash", 0.86, "M", { turn = 90, x = -0.04 }), P("Slash", 0.86, "W", { turn = 90, x = 0.12 }) },
		gear = { B(0, 0, 0.2, 0.84, "W", { round = 0.2 }), B(0, 0, 0.2, 0.84, "W", { round = 0.2, turn = 45 }), B(0, 0, 0.2, 0.84, "W", { round = 0.2, turn = 90 }), B(0, 0, 0.2, 0.84, "W", { round = 0.2, turn = 135 }), B(0, 0, 0.62, 0.62, "W", { round = 0.5 }), B(0, 0, 0.26, 0.26, rgb(40, 46, 66), { round = 0.5 }) },
		gift = { -- the rewards
			B(0, -0.14, 0.7, 0.52, rgb(214, 40, 66), { round = 0.12 }), B(0, 0.16, 0.84, 0.2, rgb(244, 70, 92), { round = 0.25 }), B(0, -0.05, 0.16, 0.7, GOLD),
			B(-0.15, 0.34, 0.3, 0.2, GOLD, { turn = 28, round = 0.5 }), B(0.15, 0.34, 0.3, 0.2, GOLD, { turn = -28, round = 0.5 }), B(0, 0.28, 0.15, 0.15, "W", { round = 0.5 }),
		},
		-- the gifts of the rebirth (RebirthData)
		shield = { P("Glow", 1.7, GOLD, { clear = 0.35 }), B(0, -0.1, 0.5, 0.5, rgb(214, 130, 20), { turn = 45, round = 0.16 }), B(0, 0.13, 0.72, 0.42, rgb(214, 130, 20), { round = 0.22 }), B(0, -0.09, 0.4, 0.4, GOLD, { turn = 45, round = 0.16 }), B(0, 0.13, 0.58, 0.3, GOLD, { round = 0.22 }), P("Star", 0.5, "W", { y = 0.04 }) },
		blink = { P("Glow", 1.7, GOLD, { clear = 0.35 }), P("Ring", 0.44, rgb(214, 130, 20), { x = -0.32 }), P("Ring", 0.36, "W", { x = -0.32 }), P("Stream", 0.8, rgb(214, 130, 20), { turn = 90, x = -0.06, wide = 0.46 }), P("Stream", 0.8, "W", { turn = 90, x = -0.04, wide = 0.2 }), P("Impact", 0.84, rgb(214, 130, 20), { x = 0.2 }), P("Impact", 0.66, "W", { x = 0.2 }) },
		heal = { P("Glow", 1.7, rgb(90, 255, 140), { clear = 0.3 }), B(0, 0, 0.3, 0.8, rgb(26, 150, 74), { round = 0.2 }), B(0, 0, 0.8, 0.3, rgb(26, 150, 74), { round = 0.2 }), B(0, 0, 0.2, 0.7, "W", { round = 0.2 }), B(0, 0, 0.7, 0.2, "W", { round = 0.2 }) },
		crown = { -- of the owner of the game
			B(-0.31, 0.02, 0.27, 0.27, GOLD, { turn = 45, round = 0.12 }), B(0.31, 0.02, 0.27, 0.27, GOLD, { turn = 45, round = 0.12 }), B(0, 0.08, 0.36, 0.36, GOLD, { turn = 45, round = 0.12 }), B(0, -0.13, 0.84, 0.28, GOLD, { round = 0.12 }),
			B(0, -0.29, 0.84, 0.15, rgb(236, 158, 34), { round = 0.4 }), B(-0.4, 0.2, 0.15, 0.15, "W", { round = 0.5 }), B(0.4, 0.2, 0.15, 0.15, "W", { round = 0.5 }), B(0, 0.37, 0.18, 0.18, "W", { round = 0.5 }),
			B(0, -0.08, 0.15, 0.15, rgb(235, 60, 80), { turn = 45, round = 0.1 }), B(-0.26, -0.11, 0.1, 0.1, rgb(80, 170, 255), { round = 0.5 }), B(0.26, -0.11, 0.1, 0.1, rgb(80, 170, 255), { round = 0.5 }),
		},
	},
} :: { [string]: { [string]: { Layer } } }

local function with(list: { { any } }, more: { { any } }): { { any } }
	for _, item in more do table.insert(list, item) end
	return list
end
local TURNED = C(0, 0, 0) * A(0, rad(-16), 0)
Icons.faces = {
	void = {
		P("Glow", 2.6, "M", { clear = 0.35 }), P("Ring", 1.1, "M", { y = 0.16, clear = 0.35 }),
		S({ { "PrismShardA", at(-0.1, 0.20, -0.30, 0, 180, 18), V(1, 0.86, 0.6), rgb(255, 214, 46) }, { "PrismCoreA", at(-0.1, 0.20, -0.30, 0, 180, 18), V(1, 0.86, 0.7), "W" }, { "PrismShardB", at(-0.1, 0.18, -0.32, 0, 180, 46), V(1, 0.76, 0.6), rgb(255, 126, 30) }, { "PrismCoreB", at(-0.1, 0.18, -0.32, 0, 180, 46), V(1, 0.76, 0.7), "W" }, { "PrismShardA", at(-0.1, 0.16, -0.34, 0, 180, 74), V(1, 0.66, 0.6), rgb(255, 66, 200) }, { "PrismCoreA", at(-0.1, 0.16, -0.34, 0, 180, 74), V(1, 0.66, 0.7), "W" }, { "PrismShardB", at(-0.1, 0.14, -0.36, 0, 180, 102), V(1, 0.52, 0.6), rgb(168, 74, 255) }, { "PrismCoreB", at(-0.1, 0.14, -0.36, 0, 180, 102), V(1, 0.52, 0.7), "W" }, { "PrismShardA", at(-0.1, 0.12, -0.38, 0, 180, 130), V(1, 0.42, 0.6), rgb(44, 190, 255) }, { "PrismCoreA", at(-0.1, 0.12, -0.38, 0, 180, 130), V(1, 0.42, 0.7), "W" }, { "PrismShardA", at(0.1, 0.20, -0.30, 0, 0, -18), V(1, 0.86, 0.6), rgb(255, 214, 46) }, { "PrismCoreA", at(0.1, 0.20, -0.30, 0, 0, -18), V(1, 0.86, 0.7), "W" }, { "PrismShardB", at(0.1, 0.18, -0.32, 0, 0, -46), V(1, 0.76, 0.6), rgb(255, 126, 30) }, { "PrismCoreB", at(0.1, 0.18, -0.32, 0, 0, -46), V(1, 0.76, 0.7), "W" }, { "PrismShardA", at(0.1, 0.16, -0.34, 0, 0, -74), V(1, 0.66, 0.6), rgb(255, 66, 200) }, { "PrismCoreA", at(0.1, 0.16, -0.34, 0, 0, -74), V(1, 0.66, 0.7), "W" }, { "PrismShardB", at(0.1, 0.14, -0.36, 0, 0, -102), V(1, 0.52, 0.6), rgb(168, 74, 255) }, { "PrismCoreB", at(0.1, 0.14, -0.36, 0, 0, -102), V(1, 0.52, 0.7), "W" }, { "PrismShardA", at(0.1, 0.12, -0.38, 0, 0, -130), V(1, 0.42, 0.6), rgb(44, 190, 255) }, { "PrismCoreA", at(0.1, 0.12, -0.38, 0, 0, -130), V(1, 0.42, 0.7), "W" } }, 1.7),
		S(with(man(TURNED, rgb(30, 34, 72), rgb(18, 20, 48), rgb(10, 12, 34), rgb(150, 230, 255), { 20, 20 }, { 46, 14 }), {
			{ "PrismPlate", TURNED * at(0, 0, 0, 0, 180), 0.2 }, { "PrismPlateLit", TURNED * at(0, 0, 0, 0, 180), 0.2, rgb(60, 230, 255) }, { "PrismCrown", TURNED * at(0, 0.335, 0, 0, 180), 0.2 }, { "PrismCrownLit", TURNED * at(0, 0.335, 0, 0, 180), 0.2, rgb(60, 230, 255) },
			{ "PrismBrand", at(0.33, -0.36, 0.3, 0, 20, 14), V(1.2, 1.05, 1) }, { "PrismBrandLit", at(0.33, -0.36, 0.3, 0, 20, 14), V(1.2, 1.05, 1), rgb(60, 230, 255) },
		}), 1.3),
	},
	dragon = {
		P("dragon", 1.5, "M", { clear = 0.45 }), P("Glow", 2.6, "M", { clear = 0.2 }), P("Crack", 0.44, "M", { y = -0.58, wide = 2.6 }), P("Fire", 1, nil, { x = -0.27, y = 0.02, frame = 2 }), P("Fire", 1, nil, { x = 0.29, y = 0, frame = 9, flip = true }), P("Fire", 0.6, nil, { y = 0.56, frame = 6 }),
		S(man(TURNED, rgb(150, 52, 22), rgb(78, 24, 16), rgb(44, 14, 12), GOLD, { 30, 24 }, { 30, 24 }), 1.35),
		P("Fire", 0.5, nil, { x = -0.4, y = -0.06, frame = 3 }), P("Fire", 0.5, nil, { x = 0.38, y = -0.06, frame = 12, flip = true }), P("Glow", 0.7, "P", { y = 0.35, clear = 0.55 }),
	},
	ice = {
		P("ice", 1.5, "M", { clear = 0.4 }), P("Glow", 2.6, "M", { clear = 0.35 }), P("Flake", 1, "P", { y = 0.16, clear = 0.45 }), P("Frost", 0.5, "P", { y = -0.58, wide = 2.4 }),
		S(with(man(TURNED, rgb(150, 215, 255), rgb(46, 104, 200), rgb(26, 58, 140), WHITE, { 62, 14 }, { 62, 14 }), {
			{ "FrostBall", at(-0.36, 0.02, 0.36, 20, 30), 0.3, FROST }, { "FrostBall", at(-0.36, 0.02, 0.36, 70, 10), 0.28, "M" }, { "FrostBall", at(0.3, 0.02, 0.36, 50, 80), 0.3, FROST }, { "FrostBall", at(0.3, 0.02, 0.36, 10, 40), 0.28, "M" }, { "IcePauldron", at(-0.17, 0.12, 0), 0.2 }, { "IcePauldron", at(0.17, 0.12, 0, 0, 180, 0), 0.2 }, { "IceCrown", at(0, 0.4, 0), 0.17 },
		}), 1.15), P("Star", 0.7, "W", { x = -0.4, y = 0.02 }), P("Star", 0.7, "W", { x = 0.36, y = 0.02 }),
	},
	atom = {
		P("Galaxy", 1.7, "W", { clear = 0.35, y = 0.1 }), P("Glow", 2, "M", { clear = 0.45, y = 0.1 }), P("SigilAtom", 1.3, "W", { y = 0 }), P("Ring", 0.4, "M", { y = -0.58, wide = 2.6 }),
		S(man(TURNED, rgb(172, 104, 244), rgb(72, 30, 146), rgb(42, 16, 96), rgb(255, 220, 255), { 150, 30 }, { 150, 30 }), 1.25),
		P("Cube", 0.36, "W", { y = 0.66, turn = 18 }), P("Star", 0.9, "P", { y = 0.66 }), P("Glow", 0.7, "M", { y = 0, clear = 0.2 }),
	},
	wind = {
		P("wind", 1.5, "M", { clear = 0.35 }), P("Glow", 2.4, "M", { clear = 0.45 }), S({ { "HawkWing", at(0.06, 0.1, 0.2, 78, 0, 22), 0.7 }, { "HawkWingL", at(-0.06, 0.1, 0.2, 78, 0, -22), 0.7 } }, 1.5), P("Dust", 0.5, "W", { y = -0.6, wide = 2.2, clear = 0.1 }),
		S(man(C(0, 0.06, 0) * A(0, rad(-16), rad(-4)), rgb(200, 250, 226), rgb(52, 150, 122), rgb(26, 92, 80), "K", { 20, 58 }, { 20, 58 }), 1.05),
		P("Slash", 0.9, "W", { turn = 200, y = -0.1 }), P("Slash", 1, "P", { turn = 20, y = 0.1 }), P("Dust", 0.4, "W", { y = -0.66, wide = 2.6, clear = 0.4 }),
	},
	water = {
		P("water", 1.5, "M", { clear = 0.35 }), P("Glow", 2.4, "M", { clear = 0.4 }), S({ { "WhaleBody", at(0.1, 0.62, -0.5, 6, 146, 4), 0.3 }, { "WhaleJaw", at(0.1, 0.62, -0.5, 6, 146, 4) * C(0, -0.018, -0.126) * A(-0.55, 0, 0), 0.3 }, { "WhaleFin", at(0.1, 0.62, -0.5, 6, 146, 4) * C(0.135, -0.06, -0.075), 0.3 }, { "WhaleFinL", at(0.1, 0.62, -0.5, 6, 146, 4) * C(-0.135, -0.06, -0.075), 0.3 } }, 1.2), P("Dust", 0.7, "M", { x = 0.1, y = 0.42, wide = 1.4, clear = 0.2 }), P("Swirl", 0.44, "P", { y = -0.58, wide = 2.4 }),
		S(man(TURNED, rgb(126, 214, 255), rgb(12, 96, 190), rgb(6, 54, 124), WHITE, { 96, 10 }, { 20, 26 }), 1.15),
		P("Bubble", 0.4, "W", { x = -0.32, y = 0.08 }), P("Bubble", 0.18, "W", { x = 0.38, y = 0.2 }),
	},
	poison = {
		P("poison", 1.5, "M", { clear = 0.4 }), P("Glow", 2.4, "M", { clear = 0.4 }), P("Disc", 0.5, rgb(226, 208, 246), { x = -0.24, y = 0.42, clear = 0.15 }), S({ { "ViperTop", at(0.14, 0.62, -0.4, -8, 206), 0.62 }, { "ViperJaw", at(0.14, 0.59, -0.4, 20, 206), 0.62 } }, 1.5), P("Puddle", 0.44, BLACK, { y = -0.58, wide = 2.5 }),
		S(man(TURNED, rgb(140, 100, 176), rgb(52, 32, 76), rgb(28, 18, 42), rgb(190, 240, 120), { 26, 30 }, { 100, 10 }), 1.15),
		S({ { "NightBloom", at(-0.36, -0.5, 0.2, 40, 10), 0.4 }, { "NightBloom", at(0.4, -0.52, 0.2, 40, 60), 0.34 } }, 1.5),
	},
	earth = {
		P("Glow", 2.6, "M", { clear = 0.4 }), P("Dust", 1.1, "P", { y = 0.1, wide = 1.7, clear = 0.55 }), P("Crack", 0.5, rgb(255, 176, 84), { y = -0.58, wide = 2.6 }),
		S(golem(at(0, 0.42, -0.9, 2, 180, 0), 0.6), 1.2),
		S(with(man(TURNED, rgb(188, 150, 110), rgb(82, 66, 52), rgb(50, 40, 34), rgb(255, 206, 120), { 24, 30 }, { 60, 34 }), {
			{ "RockFist", at(-0.42, -0.12, 0.5, 40, 170, 0), 0.3 }, { "RockPlateA", at(-0.36, 0.16, 0.2, 20, 90, 20), 0.2 }, { "RockLump", at(-0.42, -0.62, 0.1, 20, 40), 0.24 }, { "RockLump", at(0.44, -0.64, 0.1, 70, 10), 0.2 },
		}), 1.15), P("Dust", 0.4, "P", { y = -0.66, wide = 2.4, clear = 0.4 }),
	},
	bolt = {
		P("Glow", 2.6, "M", { clear = 0.45 }), P("Dust", 1, rgb(40, 38, 54), { y = 0.62, wide = 1.9 }), P("Bolt", 1.1, "M", { x = -0.36, y = 0.16, wide = 0.5 }), P("BoltB", 1.1, "M", { x = 0.38, y = 0.12, wide = 0.5 }), P("Crack", 0.46, "M", { y = -0.58, wide = 2.6 }),
		S(with(man(TURNED, rgb(236, 206, 170), rgb(46, 44, 58), rgb(28, 27, 38), rgb(255, 226, 120), { 20, 40 }, { 168, 12 }), {
			{ "StormRod", at(-0.2, 0.3, -0.35, 0, 20, 206), V(1.2, 0.72, 1.2) }, { "StormRod", at(0.2, 0.3, -0.35, 0, 20, 154), V(1.2, 0.72, 1.2) }, { "StormDrum", at(-0.42, -0.42, 0.2, -6, 20, 0), 0.3 }, { "StormDrum", at(0.44, -0.44, 0.2, -6, -20, 0), 0.3 },
		}), 1.3),
		P("Bolt", 0.5, "W", { x = -0.02, y = 0.7, turn = 90, wide = 0.5 }), P("Star", 0.5, "W", { x = 0.24, y = 0.62 }),
	},
	light = {
		P("DawnSun", 1.9, "W", { y = 0.3, clear = 0.25 }), P("Glow", 2.6, "M", { clear = 0.6 }),
		S({ { "DawnFeatherA", at(-0.05, 0.08, -0.2, 0, 0, 30), V(1.1, 0.86, 1) }, { "DawnFeatherB", at(-0.05, 0.08, -0.2, 0, 0, 54), V(1.1, 0.76, 1) }, { "DawnFeatherA", at(-0.05, 0.08, -0.2, 0, 0, 78), V(1.1, 0.66, 1) }, { "DawnFeatherB", at(-0.05, 0.08, -0.2, 0, 0, 102), V(1.1, 0.56, 1) }, { "DawnFeatherB", at(0.05, 0.08, -0.2, 0, 0, -30), V(1.1, 0.86, 1) }, { "DawnFeatherA", at(0.05, 0.08, -0.2, 0, 0, -54), V(1.1, 0.76, 1) }, { "DawnFeatherB", at(0.05, 0.08, -0.2, 0, 0, -78), V(1.1, 0.66, 1) }, { "DawnFeatherA", at(0.05, 0.08, -0.2, 0, 0, -102), V(1.1, 0.56, 1) } }, 1.15),
		S(with(man(TURNED, rgb(238, 200, 160), rgb(246, 240, 228), rgb(196, 178, 146), rgb(150, 92, 20), { 20, 22 }, { 40, 12 }), { { "DawnPlate", at(0, 0.0, 0, 0, 0), V(0.21, 0.24, 0.24) }, { "DawnSword", at(0.36, -0.5, 0.3, 0, 20, -8), V(0.8, 0.9, 0.8) } }), 1.1),
		P("DawnRay", 0.34, GOLD, { x = -0.24, y = 0.62, turn = 40, wide = 0.2 }), P("DawnRay", 0.42, GOLD, { x = -0.02, y = 0.74, wide = 0.18 }), P("DawnRay", 0.34, GOLD, { x = 0.22, y = 0.64, turn = -38, wide = 0.2 }),
	},
	demon = {
		P("Glow", 2.6, "M", { clear = 0.3 }),
		P("FiendTail", 1, "W", { x = -0.26, y = 0.52, turn = -206, wide = 0.27 }), P("FiendTail", 1, "W", { x = 0.26, y = 0.52, turn = 206, wide = 0.27 }),
		P("FiendTail", 0.7, "W", { x = -0.32, y = 0.12, turn = -250, wide = 0.27 }), P("FiendTail", 0.7, "W", { x = 0.32, y = 0.12, turn = 250, wide = 0.27 }),
		P("FiendTail", 0.86, "W", { x = -0.27, y = -0.5, turn = -334, wide = 0.25 }), P("FiendTail", 0.86, "W", { x = 0.27, y = -0.5, turn = 334, wide = 0.25 }),
		S(with(man(TURNED, rgb(238, 196, 160), rgb(52, 14, 24), rgb(34, 10, 18), rgb(150, 20, 26), { 24, 26 }, { 24, 26 }), {
			{ "FiendHorns", TURNED * at(0, 0.42, 0, 0, 180), 0.24 }, { "FiendCage", TURNED * at(0, 0.0, 0, 0, 180), V(0.21, 0.24, 0.24) }, { "FiendHeart", TURNED * at(0, 0.03, 0.13, 0, 180), V(0.13, 0.13, 0.1) },
		}), 1.35),
	},
} :: { [string]: { Layer } }
Icons.badges = { dragon = { P("IconFire", 1.04) }, ice = { P("IconIce", 1.04) }, atom = { P("IconAtom", 1.04) } } -- the hero as a round button; the others use the picture of their ultimate

-- Drawing ----------------------------------------------------------------------------------------------------------------
local BIG, FAR = 10, 0.5 / math.tan(rad(10)) -- a shape one unit wide is ten studs wide for the little camera
local palettes: { [string]: { [string]: Color3 } } = { other = { W = WHITE, P = rgb(225, 232, 255), M = rgb(120, 150, 230), D = rgb(60, 80, 160), K = rgb(16, 20, 40) } }
for kind, hero in Heroes.list do palettes[kind] = { W = WHITE, P = hero.pale, M = hero.main, D = hero.deep, K = hero.dark } end
local function paint(color: any, colors: { [string]: Color3 }): Color3 return if typeof(color) == "Color3" then color else colors[color or "W"] end

local shapes: Instance? = nil
local Kit: any = nil
local function solid(item: { any }, colors: { [string]: Color3 }): BasePart
	local name, where, scale, color = item[1], item[2] :: CFrame, item[3], item[4]
	where = where.Rotation + where.Position * BIG
	if name == "Box" or name == "Head" then
		local box = Instance.new("Part")
		box.Anchored, box.Material, box.Color = true, Enum.Material.SmoothPlastic, paint(color, colors)
		box.Size, box.CFrame = scale * BIG, where
		if name == "Head" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Head
			mesh.Parent = box
		end
		return box
	end
	shapes = shapes or ReplicatedStorage:WaitForChild("Shapes")
	Kit = Kit or require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
	local part = Kit.shape(name):Clone()
	part.Anchored, part.Material, part.Color = true, Enum.Material.SmoothPlastic, paint(color or "M", colors) -- a shape with a picture shows this colour until its picture has come
	if color then part.TextureID = "" end
	part.CFrame, part.Size = Kit.place(name, where, scale * BIG)
	return part
end
local function draw(frame: GuiObject, layers: { Layer }, colors: { [string]: Color3 }, high: number) -- `high`: how many units of height the shapes may use
	for _, old in frame:GetChildren() do if old.Name == "Layer" then old:Destroy() end end
	for _, layer in layers do
		local item: any
		if layer.shapes then
			local view = Instance.new("ViewportFrame")
			local camera = Instance.new("Camera")
			camera.FieldOfView, camera.CFrame = math.deg(2 * math.atan(high / 2 / FAR)), C(0, 0, FAR * BIG)
			camera.Parent = view
			view.CurrentCamera = camera
			view.Ambient, view.LightColor, view.LightDirection = Color3.new(0.52 * layer.bright, 0.53 * layer.bright, 0.6 * layer.bright), Color3.new(math.min(0.75 * layer.bright, 1), math.min(0.73 * layer.bright, 1), math.min(0.68 * layer.bright, 1)), V(-0.5, -0.75, -0.8)
			for _, shape in layer.shapes do solid(shape, colors).Parent = view end
			view.Size = UDim2.fromScale(1, high)
			item = view
		elseif layer.box then
			item = Instance.new("Frame")
			item.BackgroundColor3 = paint(layer.color, colors)
			item.Size = UDim2.fromScale(layer.box.X, layer.box.Y)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(layer.round or 0, 0)
			corner.Parent = item
		else
			local info = Icons.PICTURES[layer.picture]
			item = Instance.new("ImageLabel")
			item.Image, item.ImageColor3 = info[1], paint(layer.color, colors)
			item.Size = UDim2.fromScale(layer.size * (layer.wide or 1), layer.size)
			local all = info[3]
			if all then
				local corner, size = Vector2.zero, Vector2.one * all
				if layer.cut then
					corner, size = Vector2.new(layer.cut[1], layer.cut[2]) * all, Vector2.one * layer.cut[3] * all
				elseif layer.frame then
					size = Vector2.one * all / info[2]
					corner = Vector2.new((layer.frame - 1) % info[2], (layer.frame - 1) // info[2]) * size
				end
				if layer.flip then corner, size = corner + Vector2.new(size.X, 0), Vector2.new(-size.X, size.Y) end
				item.ImageRectOffset, item.ImageRectSize = corner, size
			end
		end
		item.Name = "Layer"
		item.AnchorPoint, item.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5 + (layer.x or 0), 0.5 - (layer.y or 0))
		item.Rotation = layer.turn or 0
		if not layer.box then item.BackgroundTransparency = 1 end
		item.BorderSizePixel = 0
		item:SetAttribute("Clear", layer.clear or 0)
		if layer.box then item.BackgroundTransparency = layer.clear or 0 else item.ImageTransparency = layer.clear or 0 end
		item.Parent = frame
	end
end
local function once(frame: GuiObject, key: string): boolean -- the same picture is not built twice
	if frame:GetAttribute("Icon") == key then return false end
	frame:SetAttribute("Icon", key)
	return true
end

function Icons.fade(frame: GuiObject, clear: number)
	if frame:GetAttribute("Fade") == clear then return end
	frame:SetAttribute("Fade", clear)
	for _, item in frame:GetChildren() do
		if item.Name ~= "Layer" then continue end
		local value = 1 - (1 - (item:GetAttribute("Clear") :: number)) * (1 - clear)
		if item:IsA("Frame") then item.BackgroundTransparency = value else (item :: any).ImageTransparency = value end
	end
end
-- Painted pictures of the powers (made with ForgeGUI), two sheets of 1024 pixels: a row for each element, six powers in a row.
-- Without them (id 0) the pictures put together from layers are shown.
local PAINTED = { "__ICONSA__", "__ICONSB__", "__PRISMSHEET__" }
local ROWS = { -- sheet, top of the row, height
	dragon = { 1, 2, 166 }, ice = { 1, 173, 166 }, atom = { 1, 514, 166 }, wind = { 1, 685, 166 }, water = { 1, 856, 166 },
	poison = { 2, 24, 164 }, earth = { 2, 228, 164 }, bolt = { 2, 430, 164 }, light = { 2, 634, 164 }, demon = { 2, 824, 168 },
	void = { 3, 2, 166 }, -- src/prism_icons.py
} :: { [string]: { number } }
local LEFT = { { 3, 174, 345, 515, 686, 857 }, { 9, 178, 347, 516, 686, 855 }, { 3, 174, 345, 515, 686, 857 } }
local SIGNS = { dragon = "wave", ice = "four", atom = "wave", wind = "four", water = "five", poison = "five", earth = "four", bolt = "ult", light = "five", demon = "five", void = "wave" } :: { [string]: string } -- the power whose picture stands for the element
function Icons.picture(kind: string, slot: string): (string?, Vector2?, Vector2?) -- the painted picture: its sheet, where it begins there and how large it is
	local row, column = ROWS[kind], table.find(Heroes.SLOTS, slot)
	local number = row and tonumber(PAINTED[row[1]])
	if not column or not number or number == 0 then return nil end
	return id(tostring(number)), Vector2.new(LEFT[row[1]][column], row[2]), Vector2.new(if row[1] == 2 then 160 else 164, row[3])
end
local function painted(frame: GuiObject, kind: string, slot: string): boolean
	local image, start, size = Icons.picture(kind, slot)
	if not image then return false end
	for _, old in frame:GetChildren() do if old.Name == "Layer" then old:Destroy() end end
	local item = Instance.new("ImageLabel")
	item.Name = "Layer"
	item.BackgroundTransparency = 1
	item.AnchorPoint, item.Position, item.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.92)
	item.ScaleType = Enum.ScaleType.Fit
	item.Image, item.ImageRectOffset, item.ImageRectSize = image, start, size
	item:SetAttribute("Clear", 0)
	item.Parent = frame
	local corner = Instance.new("UICorner") -- a few pictures fill their square: the buttons are round
	corner.CornerRadius = UDim.new(0.34, 0)
	corner.Parent = item
	return true
end

function Icons.icon(frame: GuiObject, kind: string, slot: string)
	if not once(frame, kind .. slot) then return end
	if painted(frame, kind, slot) then
		frame:SetAttribute("Fade", nil)
		return
	end
	draw(frame, Icons.list[kind][slot], palettes[kind], 1)
	frame:SetAttribute("Fade", nil)
end
function Icons.other(frame: GuiObject, name: string, kind: string?) -- the buttons that every hero has, in the colours of the hero
	if once(frame, name .. (kind or "")) then draw(frame, Icons.list.other[name], palettes[kind or "other"], 1) end
end
function Icons.badge(frame: GuiObject, kind: string)
	if once(frame, "badge" .. kind) and not painted(frame, kind, SIGNS[kind]) then draw(frame, Icons.badges[kind] or Icons.list[kind].ult, palettes[kind], 1) end
end
function Icons.face(frame: GuiObject, kind: string) -- `frame`: as wide as the card and as high as wide
	if once(frame, "face" .. kind) then draw(frame, Icons.faces[kind], palettes[kind], 2.2) end
end

return Icons
