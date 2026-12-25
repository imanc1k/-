-- The thunder dragon: where its cave is, how strong it is, how it moves. Read by the server, by the client and by the tests.
-- Positions are written as in the Blender sources: x to its left, y forward, z up. `v` turns them into Roblox axes (forward = -Z).
local Data = {}

Data.CAVE = CFrame.new(0, 0, -395) * CFrame.Angles(0, math.pi, 0) -- the dragon looks at the arena
Data.RADIUS = 46 -- of the cave floor
Data.BODY = 11 -- nobody can walk closer than this
Data.HEALTH, Data.MORE = 900, 500 -- alone, and for every further player in the cave
Data.FIRST, Data.AGAIN, Data.STAY = 150, 420, 360 -- seconds until the first visit, between visits, and how long it waits to be beaten
Data.WARNING = 8 -- seconds between the message and the scene
Data.RAGE = 0.4 -- below this part of its health it attacks faster
Data.ENTER, Data.LEAVE = 9, 3.4 -- lengths of the scenes

Data.ATTACKS = { -- `wind` is the time to get out of the way
	bolts = { time = 3.4, wind = 0.95, rounds = 4, every = 0.6, radius = 5.5, hit = 1 },
	slam = { time = 2.6, wind = 1.15, ahead = 20, radius = 9.5, hit = 2 },
	breath = { time = 4.2, wind = 1.1, sweep = 2.5, half = 52, width = 9, range = 42, hit = 3 },
	ring = { time = 3.2, wind = 1.0, speed = 24, from = 11, to = 45, thick = 2.2, high = 3.4, hit = 4 },
}
function Data.breathAngle(t: number, side: number): number -- where the breath points, in degrees; t from 0 to 1
	return side * Data.ATTACKS.breath.half * (2 * t - 1)
end

local function v(x: number, y: number, z: number): Vector3 return Vector3.new(x, z, -y) end
Data.v = v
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

-- Clips: every channel is a track. root = height, chest/neck/head = pitch, jaw = how wide, yaw = turn, fold = wings closed, flap = wings raised.
type Clip = { [string]: { Key } }
local REST = { root = 0, chest = 0, neck = 0, head = 0, jaw = 9, yaw = 0, fold = 0, flap = 0, tuck = 0, shake = 0 }
Data.CLIPS = {
	enter = {
		root = { { 1.15, -36 }, { 1.9, -15, "o" }, { 2.5, -15.8 }, { 3.05, -17.2 }, { 3.75, 1.8, "o" }, { 4.5, 0 }, { 5, -0.9 }, { 5.5, 0.7, "o" }, { 7.2, 0.2 }, { 8.2, 0 } },
		chest = { { 1.2, -14 }, { 2.9, -22 }, { 3.6, 10, "o" }, { 4.5, 2 }, { 5, 11 }, { 5.45, -9, "o" }, { 7, -7 }, { 8, 0 } },
		neck = { { 1.2, -34 }, { 3, -40 }, { 3.7, 9, "o" }, { 4.4, 0 }, { 5, 15 }, { 5.45, -10, "o" }, { 7, -7 }, { 8, 0 } },
		head = { { 1.2, -20 }, { 3, -28 }, { 3.7, 34, "o" }, { 4.4, 2 }, { 5, 8 }, { 5.45, 27, "o" }, { 7, 24 }, { 8, 0 } },
		jaw = { { 3.1, 0 }, { 3.6, 18 }, { 4.3, 4 }, { 5, 7 }, { 5.4, 44, "o" }, { 6.8, 40 }, { 7.5, 5 }, { 8.4, 9 } },
		yaw = { { 4, 0 }, { 5, -5 }, { 5.5, 0 }, { 6.1, 5 }, { 6.7, -5 }, { 7.4, 0 } },
		fold = { { 3.7, 1 }, { 4.35, 0.82, "i" }, { 4.75, -0.06, "o" }, { 5.05, 0.05 }, { 5.5, -0.07, "o" }, { 7, 0 } },
		flap = { { 3.7, 0 }, { 4.4, 26 }, { 4.8, -8, "o" }, { 5.1, 10 }, { 5.6, 16, "o" }, { 7.4, 0 } },
		tuck = { { 3, 1 }, { 3.75, 0 } },
		shake = { { 5.3, 0 }, { 5.5, 1 }, { 6.8, 0.8 }, { 7.2, 0 } },
	},
	bolts = { -- head up, the wings call the lightning
		chest = { { 0, 0 }, { 0.6, 10, "o" }, { 2.8, 8 }, { 3.4, 0 } },
		neck = { { 0, 0 }, { 0.6, 9, "o" }, { 2.8, 8 }, { 3.4, 0 } },
		head = { { 0, 0 }, { 0.6, 20, "o" }, { 2.8, 18 }, { 3.4, 0 } },
		jaw = { { 0, 9 }, { 0.6, 36, "o" }, { 2.8, 32 }, { 3.4, 9 } },
		flap = { { 0, 0 }, { 0.6, 30, "o" }, { 0.95, -6, "i" }, { 1.5, 24 }, { 2.1, -4 }, { 2.7, 18 }, { 3.4, 0 } },
		shake = { { 0.6, 0 }, { 0.8, 0.8 }, { 2.7, 0.6 }, { 3, 0 } },
	},
	slam = { -- rears up, then the head comes down like a hammer
		root = { { 0, 0 }, { 0.8, 1.5, "o" }, { 1.15, -3, "i" }, { 1.6, -2.6 }, { 2.5, 0 } },
		chest = { { 0, 0 }, { 0.8, 16, "o" }, { 1.15, -30, "i" }, { 1.6, -28 }, { 2.5, 0 } },
		neck = { { 0, 0 }, { 0.8, 17, "o" }, { 1.15, -19, "i" }, { 1.6, -18 }, { 2.5, 0 } },
		head = { { 0, 0 }, { 0.8, 14, "o" }, { 1.15, 34, "i" }, { 1.6, 30 }, { 2.5, 0 } },
		jaw = { { 0, 9 }, { 0.8, 38, "o" }, { 1.2, 0, "i" }, { 1.7, 4 }, { 2.5, 9 } },
		flap = { { 0, 0 }, { 0.8, 28, "o" }, { 1.15, -14, "i" }, { 2.5, 0 } },
	},
	breath = { -- draws breath, then sweeps; the turn itself comes from breathAngle
		chest = { { 0, 0 }, { 0.8, 12, "o" }, { 1.1, -10, "i" }, { 3.5, -9 }, { 4.2, 0 } },
		neck = { { 0, 0 }, { 0.8, 14, "o" }, { 1.1, -14, "i" }, { 3.5, -14 }, { 4.2, 0 } },
		head = { { 0, 0 }, { 0.8, 6, "o" }, { 1.1, 26, "i" }, { 3.5, 26 }, { 4.2, 0 } },
		jaw = { { 0, 9 }, { 0.8, 4 }, { 1.1, 42, "o" }, { 3.5, 40 }, { 3.9, 6 }, { 4.2, 9 } },
		flap = { { 0, 0 }, { 0.8, 14 }, { 1.2, 4 }, { 4.2, 0 } },
		shake = { { 1, 0 }, { 1.2, 0.7 }, { 3.4, 0.7 }, { 3.7, 0 } },
	},
	ring = { -- lifts itself and drops back: the floor sends out a ring
		root = { { 0, 0 }, { 0.7, 4.5, "o" }, { 1, -1.8, "i" }, { 1.6, 0.4 }, { 2.4, 0 } },
		chest = { { 0, 0 }, { 0.7, 9, "o" }, { 1, -12, "i" }, { 2.2, 0 } },
		neck = { { 0, 0 }, { 0.7, 5, "o" }, { 1, -8, "i" }, { 1.5, 4 }, { 2.4, 0 } },
		head = { { 0, 0 }, { 1, 14 }, { 2.4, 0 } },
		jaw = { { 0, 9 }, { 1, 30, "i" }, { 2, 26 }, { 2.6, 9 } },
		flap = { { 0, 0 }, { 0.7, 38, "o" }, { 1, -20, "i" }, { 1.8, 6 }, { 2.6, 0 } },
	},
	leave = { -- beaten or tired of waiting: a last cry, then it sinks back
		root = { { 0, 0 }, { 0.9, 1.4, "o" }, { 1.8, -3 }, { 3.4, -38, "i" } },
		chest = { { 0, 0 }, { 0.9, 14, "o" }, { 2, -16 }, { 3.4, -20 } },
		neck = { { 0, 0 }, { 0.9, 16, "o" }, { 2, -18 }, { 3.4, -34 } },
		head = { { 0, 0 }, { 0.9, 26, "o" }, { 2, -10 }, { 3.4, -24 } },
		jaw = { { 0, 9 }, { 0.7, 44, "o" }, { 1.7, 34 }, { 2.6, 4 } },
		fold = { { 1.2, 0 }, { 2.4, 1 } },
		tuck = { { 2, 0 }, { 3, 1 } },
		flap = { { 0, 0 }, { 0.9, 26, "o" }, { 1.8, -10 } },
		shake = { { 0.4, 0 }, { 0.7, 1 }, { 1.6, 0.6 }, { 2, 0 } },
	},
} :: { [string]: Clip }

-- Camera of the entrance, relative to the cave: place, what it looks at, field of view. -----------------------
Data.CAMERA = { { 0, v(-7, 34, 5.5) }, { 1.3, v(-5, 30, 4.2) }, { 2.9, v(4, 27, 4) }, { 3.7, v(6, 35, 5), "o" }, { 4.6, v(3, 45, 6.5) }, { 5.3, v(-2, 40, 9) }, { 6.8, v(-6, 35, 11) }, { 9, v(-15, 47, 8) } }
Data.LOOK = { { 0, v(0, 2, 0) }, { 1.3, v(-2, 3, 0.5) }, { 2.1, v(1, 3, 0.8) }, { 3, v(0, 2, 2) }, { 3.75, v(0, 0, 13), "o" }, { 4.7, v(0, 0, 15.5) }, { 5.4, v(0, 3, 17) }, { 6.8, v(0, 3, 17) }, { 9, v(0, 0, 14) } }
Data.FOV = { { 0, 43 }, { 2.9, 42 }, { 3.7, 49 }, { 4.7, 49 }, { 5.5, 41, "o" }, { 6.8, 40 }, { 9, 43 } }

-- Skeleton ------------------------------------------------------------------------------------------------
local SHOULDER, ELBOW, WRIST = v(3.3, 1.2, 7.4), v(7.6, -1.6, 7), v(8.6, 4.2, 2)
local W0, W1, W2 = v(2.6, -2.8, 10.2), v(8.8, -6, 16.4), v(14.6, -4.6, 23.4)
local TIPS = { v(27.5, -7.8, 25.4), v(27, -8.6, 15.8), v(21.6, -8.8, 8.6), v(14.8, -8.6, 5.6) }
local GRAB = { L = 1.55, R = 2.15 } -- when the claws hit the edge
Data.PARENT = { Spine = "Root", Chest = "Spine", Neck1 = "Chest", Neck2 = "Neck1", Neck3 = "Neck2", Neck4 = "Neck3", Head = "Neck4", Jaw = "Head" } :: { [string]: string }
for _, n in { "R", "L" } do
	Data.PARENT["ArmUpper" .. n], Data.PARENT["ArmLower" .. n], Data.PARENT["Hand" .. n] = "Chest", "ArmUpper" .. n, "ArmLower" .. n
	Data.PARENT["Wing" .. n], Data.PARENT["Fore" .. n] = "Chest", "Wing" .. n
	for i = 1, 4 do Data.PARENT[`Finger{i}{n}`] = "Fore" .. n end
end

local function pitch(a: number): CFrame return CFrame.Angles(math.rad(a), 0, 0) end
local function turn(a: number): CFrame return CFrame.Angles(0, math.rad(a), 0) end
local function roll(a: number): CFrame return CFrame.Angles(0, 0, -math.rad(a)) end
local function swing(a: Vector3, b: Vector3): CFrame -- the shortest turn from one direction to another
	a, b = a.Unit, b.Unit
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-5 then return if a:Dot(b) > 0 then CFrame.identity else CFrame.Angles(math.pi, 0, 0) end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, a:Dot(b)))
end
local function mirrored(p: Vector3, side: number): Vector3 return Vector3.new(p.X * side, p.Y, p.Z) end

-- Rotation of every bone relative to its parent, in the axes of the model, and how far the whole body is moved.
-- `at` are the rest places of the Root, Spine and Chest bones; `aim` turns the neck (degrees).
function Data.pose(name: string?, time: number, life: number, aim: number, at: { [string]: Vector3 }): (Vector3, { [string]: CFrame })
	local clip: Clip = (name and Data.CLIPS[name]) or {}
	local c: { [string]: number } = {}
	for key, rest in REST do c[key] = if clip[key] then track(clip[key], time) else rest end
	local out: { [string]: CFrame } = {}
	local whole: { [string]: CFrame } = {}
	local function put(n: string, q: CFrame)
		local parent = Data.PARENT[n]
		out[n] = q
		whole[n] = if parent then whole[parent] * q else q
	end
	local s = math.sin
	local tremble, yaw = c.shake * s(life * 46), c.yaw * 2.5 + aim
	put("Root", CFrame.identity)
	put("Spine", pitch(c.chest * 0.4))
	put("Chest", pitch(c.chest * 0.6 + 0.8 * s(life * 2.1)) * turn(yaw * 0.3))
	for i, w in { 0.8, 1.1, 1.15, 0.95 } do
		put("Neck" .. i, turn(yaw * 0.12 + 1.2 * s(life * 1.3 - (i - 1) * 0.5)) * pitch(c.neck * w + 1.2 * s(life * 2.1 - (i - 1) * 0.6) + 0.25 * tremble))
	end
	put("Head", turn(yaw * 0.22) * pitch(c.head + 1.5 * s(life * 2.1 - 2) + 0.6 * tremble) * roll(1.5 * s(life * 1.1)))
	put("Jaw", pitch(25 - c.jaw + 1.2 * tremble))

	local offset = Vector3.new(0, c.root, 0)
	local spine = at.Root + offset + (at.Spine - at.Root)
	local chest = spine + whole.Spine * (at.Chest - at.Spine)
	local fold, tuck, flap = math.max(c.fold, 0), c.tuck, c.flap + 2.5 * s(life * 2.1 + 0.6)
	local over = math.min(c.fold, 0)
	local upper, lower = (ELBOW - SHOULDER).Magnitude, (WRIST - ELBOW).Magnitude
	for n, side in { R = 1, L = -1 } do
		-- arms: the claws stay on the edge while the body moves
		local shoulder = chest + whole.Chest * (mirrored(SHOULDER, side) - at.Chest)
		local rest, grab, grip = mirrored(WRIST, side), GRAB[n], 0
		local target = rest
		if name == "enter" then
			target = track({ { grab - 0.42, v(4.6 * side, 3.6, -20) }, { grab - 0.12, v(7 * side, 4.6, 7.5), "o" }, { grab, rest, "i" } }, time)
			grip = track({ { grab - 0.2, 1 }, { grab, 0, "i" } }, time)
		elseif name == "leave" then -- lets go
			target = track({ { 1.9, rest }, { 3.2, v(5 * side, 3, -32), "i" } }, time)
			grip = track({ { 1.9, 0 }, { 2.4, 1 } }, time)
		end
		local way = target - shoulder
		local long = math.clamp(way.Magnitude, math.abs(upper - lower) + 0.2, (upper + lower) * 0.995)
		local d = way.Unit
		local cosine = math.clamp((upper * upper + long * long - lower * lower) / (2 * upper * long), -1, 1)
		local outside = v(side * 0.8, -0.75, 0.15)
		outside = (outside - d * outside:Dot(d)).Unit
		local a = d * cosine + outside * math.sqrt(1 - cosine * cosine)
		local qa, ql = swing(mirrored(ELBOW - SHOULDER, side), a), swing(mirrored(WRIST - ELBOW, side), d * long - a * upper)
		out["ArmUpper" .. n], out["ArmLower" .. n] = whole.Chest:Inverse() * qa, qa:Inverse() * ql
		out["Hand" .. n] = ql:Inverse() * CFrame.identity:Lerp(ql * pitch(30), grip)
		-- wings: open like a fan or folded along the back
		local w = turn(side * over * 60) * whole.Chest * roll(-side * flap) * turn(side * flap * 0.25)
		local f = w * roll(-side * flap * 0.45 * s(life * 6 - 1))
		local upWing, upFore = mirrored(W1 - W0, side), mirrored(W2 - W1, side)
		local wq = w:Lerp(swing(upWing, v(0.3 * side, -0.5, 0.8)):Lerp(swing(upWing, v(0.25 * side, -0.45, -0.85)), tuck), fold)
		local fq = f:Lerp(swing(upFore, v(0.05 * side, 0.1, 1)):Lerp(swing(upFore, v(0.02 * side, 0.15, -1)), tuck), fold)
		out["Wing" .. n], out["Fore" .. n] = whole.Chest:Inverse() * wq, wq:Inverse() * fq
		for i, tip in TIPS do
			local q = fq:Lerp(swing(mirrored(tip - W2, side), v((0.19 - 0.03 * i) * side, -0.25 - 0.05 * i, -0.95)), fold)
			out[`Finger{i}{n}`] = fq:Inverse() * q * roll(-side * 3 * s(life * 2.1 - 1 - (i - 1) * 0.4))
		end
	end
	return offset, out
end

return Data
