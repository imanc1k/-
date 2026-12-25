-- The island all bases stand on: the sea round it, mountains and woods in between, and round every base the land of its element. IslandServer builds with it.
-- Lands are drawn from the middle of a base (TycoonData): -z is the arena, the base itself takes x +-42 and z -42 to 64.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local Styles = require(ReplicatedStorage:WaitForChild("BaseStyles")) :: any
local block, V, C, A = Kit.block, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end

local Island = {}
Island.HALF = 460 -- of the square of firm ground
Island.SEA = -2.4 -- the water is so low that everybody can jump back
Island.GRASS = rgb(74, 128, 72)
local SAND, ROCK, SNOW = rgb(214, 192, 142), rgb(98, 104, 126), rgb(226, 234, 246)

local function disc(m: Instance, o: CFrame, x: number, z: number, wide: number, top: number, color: Color3, material: Enum.Material?): Part -- lies flat on the ground; `top` keeps two of them from flickering
	local p = block(m, o, V(0.1, wide, wide), C(x, top - 0.05, z) * A(0, 0, math.pi / 2), color, material or M.Grass)
	p.Shape, p.CastShadow, p.CanCollide, p.CanQuery = Enum.PartType.Cylinder, false, false, false -- rays for the floor find the ground below
	return p
end
local function shine(p: Part): Part
	p.Material, p.CastShadow = M.Neon, false
	return p
end
-- The ridge round the island: one surface of triangles, every base owns a tenth of it in the colours of its land.
local STEPS, CAVE = 6, V(0, 0, -395) -- corners along a base, middle of the dragon's cave (BossData)
local FEET = { { 330, -2 }, { 356, 15 }, { 386, 58 }, { 420, 0 }, { 454, 60 }, { 502, -9 } } -- distance from the arena and height, the crest is worked out
local function chance(a: number, b: number): number -- the same for everybody: neighbours share their corners
	local n = math.sin(a * 127.1 + b * 311.7) * 43758.5453
	return n - math.floor(n)
end
local function corner(k: number, j: number): Vector3
	k %= STEPS * 10
	local angle = (k + (chance(k, j) - 0.5) * 0.5) / (STEPS * 10) * 2 * math.pi
	local far = FEET[j][1] + (chance(j + 9, k) - 0.5) * 18
	local high = FEET[j][2] * (0.65 + 0.7 * chance(k + 5, j))
	if j == 4 then high = (if k % 2 == 0 then 112 else 66) + 52 * chance(k, 77) end
	local at = V(math.sin(angle) * far, high, -math.cos(angle) * far)
	if (V(at.X, 0, at.Z) - CAVE).Magnitude < 105 then at = V(at.X, -4, at.Z) end -- the way to the dragon stays open
	return at
end
local function triangle(m: Instance, a: Vector3, b: Vector3, c: Vector3, color: Color3, hot: boolean) -- out of two wedges
	local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	if ab > ac and ab > bc then a, c = c, a elseif ac > bc and ac > ab then a, b = b, a end
	local side = (c - a):Cross(b - a).Unit
	local back = (c - b).Unit
	local up = back:Cross(side).Unit
	local high = math.abs((b - a):Dot(up))
	for n, p in { b, c } do
		local w = Instance.new("WedgePart") :: any
		local s = if n == 1 then 1 else -1
		w.Anchored, w.CanTouch, w.CastShadow = true, false, false
		w.Size = V(1.6, high, math.abs((p - a):Dot(back)))
		w.CFrame = CFrame.fromMatrix((a + p) / 2, side * s, up, back * s)
		w.Color, w.Material = color, if hot then M.Neon else M.Slate
		w.Parent = m
	end
end
local function ridge(m: Instance, index: number, rock: Color3, cap: Color3, part: number, hot: boolean?)
	local limit = 122 * (1 - part)
	for k = (index - 1) * STEPS, index * STEPS - 1 do
		local own = 1 - math.abs((k % STEPS + 0.5) / STEPS - 0.5) * 1.3 -- towards the neighbour it turns into plain rock
		for j = 1, #FEET - 1 do
			local a, b, c, d = corner(k, j), corner(k + 1, j), corner(k, j + 1), corner(k + 1, j + 1)
			for n, t in if (k + j) % 2 == 0 then { { a, b, c }, { b, d, c } } else { { a, b, d }, { a, d, c } } do
				if math.max(t[1].Y, t[2].Y, t[3].Y) < 0 then continue end
				local top = (t[1].Y + t[2].Y + t[3].Y) / 3 > limit
				local tint = if top then cap else ROCK:Lerp(rock, own)
				if not (top and hot) then tint = tint:Lerp(if n == 1 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), 0.1 * chance(k * 3 + n, j)) end
				triangle(m, t[1], t[2], t[3], tint, top and hot == true)
			end
		end
	end
end
local function boulder(m: Instance, o: CFrame, x: number, z: number, size: number, color: Color3)
	block(m, o, V(size * 1.3, size, size), C(x, size * 0.3, z) * A(0.3, x + z, 0.25), color, M.Slate)
	block(m, o, V(size * 0.7, size * 0.6, size * 0.7), C(x + size * 0.8, size * 0.2, z + size * 0.4) * A(0.2, z, -0.3), color, M.Slate)
end
local function tree(m: Instance, o: CFrame, x: number, z: number, k: number, leaf: Color3) -- of the woods that belong to nobody
	block(m, o, V(1.6, 8, 1.6) * k, C(x, 4 * k, z), rgb(92, 64, 48), M.Wood)
	for i, b in { { 0, 11, 0, 9 }, { 3, 8.6, 1.4, 6.4 } } do
		local p = block(m, o, Vector3.one * b[4] * k, C(x + b[1] * k, b[2] * k, z + b[3] * k), if i == 1 then leaf else leaf:Lerp(Color3.new(0, 0, 0), 0.14), M.Grass)
		p.Shape, p.CanCollide = Enum.PartType.Ball, false
	end
end

local function glint(m: Instance, o: CFrame, size: Vector3, at: CFrame, color: Color3): Part return shine(block(m, o, size, at, color)) end
local function pool(m: Instance, o: CFrame, x: number, z: number, wide: number, rim: Color3, water: Color3, material: Enum.Material?, glows: boolean?) -- flat on the ground, nobody falls in
	disc(m, o, x, z, wide + 3.5, 0.13, rim, M.Slate)
	local p = disc(m, o, x, z, wide, 0.17, water, material or M.Glass)
	if glows then shine(p) end
end
local SPOTS = { { 55, -20 }, { -56, -16 }, { -59, 24 }, { 61, 26 }, { -32, 80 }, { 34, 80 } } -- free places round a base

-- The lands: ground, darker patches, rock, what lies on the peaks (hot: it glows), and what only this element has.
type Land = { ground: Color3, patch: Color3, rock: Color3, cap: Color3, part: number?, hot: boolean?, floor: Enum.Material?, own: ((Instance, CFrame) -> ())? }
local LANDS: { [string]: Land } = {
	dragon = { ground = rgb(66, 48, 48), patch = rgb(44, 34, 38), rock = rgb(62, 46, 50), cap = rgb(255, 112, 28), part = 0.2, hot = true, floor = M.Basalt, own = function(m, o)
		local HOT, BRIGHT = rgb(240, 84, 16), rgb(255, 158, 46)
		for _, s in { { -3, 55 }, { 13, 32 } } do shine(block(m, o, V(4, 1, s[2] * 1.9), C(0, 0, 142) * A(0, 0.35, 0) * C(s[1], s[2], (s[2] / 118 - 1) * 62) * A(-1.09, 0, 0), HOT)) end -- lava on the slope
		local bed = { { -6, 82, 22 }, { -28, 78, 17 }, { -46, 70, 15 }, { -57, 52, 13 }, { -60, 34, 15 }, { -58, 14, 12 }, { 60, 40, 17 }, { 57, 4, 11 } } -- a stream round the base and two pools
		for _, b in bed do
			disc(m, o, b[1], b[2], b[3] + 3.5, 0.13, rgb(30, 22, 26), M.Basalt)
			shine(disc(m, o, b[1], b[2], b[3], 0.17, HOT))
			shine(disc(m, o, b[1] + 1.4, b[2] - 1, b[3] * 0.5, 0.21, BRIGHT))
		end
		for _, s in { { 54, -22, 12 }, { -55, -16, 14 }, { 64, 22, 17 }, { 34, 80, 15 } } do -- teeth of basalt with fire inside
			for i = -1, 1 do block(m, o, V(3.4, s[3] - math.abs(i) * 4, 3.4), C(s[1] + i * 3.2, (s[3] - math.abs(i) * 4) / 2 - 0.5, s[2] + i) * A(0, i, i * -0.16), rgb(40, 32, 38), M.Basalt) end
			shine(block(m, o, V(5, 0.6, 0.6), C(s[1], 3, s[2] - 1.7) * A(0, 0, 0.5), HOT))
		end
	end },
	ice = { ground = rgb(222, 234, 248), patch = rgb(188, 212, 240), rock = rgb(112, 146, 194), cap = SNOW, part = 0.46, floor = M.Snow, own = function(m, o)
		for _, b in { { 60, 26, 28 }, { 58, 46, 22 } } do disc(m, o, b[1], b[2], b[3], 0.15, rgb(120, 194, 240), M.Ice) end -- a frozen lake
		for _, s in { { -56, -18, 13 }, { -60, 20, 19 }, { 55, -20, 11 }, { -30, 78, 17 }, { 32, 80, 21 } } do
			for i = -1, 1 do
				local h = s[3] - math.abs(i) * s[3] * 0.4
				local p = block(m, o, V(3.6, h, 3.6), C(s[1] + i * 3.4, h / 2 - 0.6, s[2] + i * 1.2) * A(i * 0.1, i + 0.6, i * -0.24), if i == 0 then rgb(150, 218, 255) else rgb(98, 176, 240), M.Ice)
				p.Transparency = 0.12
			end
		end
	end },
	atom = { ground = rgb(62, 56, 84), patch = rgb(48, 42, 68), rock = rgb(82, 70, 112), cap = rgb(178, 104, 255), part = 0.16, hot = true, floor = M.Slate, own = function(m, o)
		local GLOW, PALE = rgb(168, 84, 255), rgb(214, 170, 255)
		for i, s in SPOTS do -- atoms on pillars, pools of plasma between them
			if i % 3 == 0 then pool(m, o, s[1], s[2], 15, rgb(34, 28, 52), GLOW, nil, true) continue end
			local at = C(s[1], 0, s[2])
			block(m, o, V(4.4, 7, 4.4), at * C(0, 3.4, 0), rgb(52, 46, 74), M.Metal)
			glint(m, o, V(4.7, 0.5, 4.7), at * C(0, 5.4, 0), GLOW)
			glint(m, o, Vector3.one * 3.4, at * C(0, 12, 0), PALE).Shape = Enum.PartType.Ball
			for r = -1, 1 do for k = 0, 9 do glint(m, o, V(0.4, 0.4, 3.2), at * C(0, 12, 0) * A(r * 1.05, 0, r * 0.5) * A(0, k * 0.628, 0) * C(5, 0, 0), GLOW) end end
		end
	end },
	wind = { ground = rgb(150, 196, 142), patch = rgb(124, 176, 128), rock = rgb(170, 186, 188), cap = rgb(236, 246, 240), own = function(m, o)
		for i, s in SPOTS do
			if i % 2 == 0 then -- islets that float
				local high = 13 + i * 2
				for k = 0, 2 do block(m, o, V(13 - k * 4, 3, 11 - k * 3.4), C(s[1], high - k * 2.6, s[2]) * A(0, k * 0.5 + i, 0), if k == 0 then rgb(124, 184, 120) else rgb(150, 160, 164), M.Slate) end
				tree(m, o * C(0, high + 1, 0), s[1], s[2], 0.6, rgb(150, 214, 160))
				continue
			end
			block(m, o, V(2, 17, 2), C(s[1], 8, s[2]), rgb(236, 240, 236), M.Marble) -- windmills
			local hub = C(s[1], 17, s[2] - 1.8)
			block(m, o, V(2, 2, 2.4), hub, rgb(84, 150, 140))
			for k = 0, 3 do block(m, o, V(2.6, 9, 0.3), hub * A(0, 0, k * math.pi / 2 + 0.4) * C(0, 5.4, -0.8) * A(0, 0.3, 0), rgb(222, 244, 234), M.Fabric) end
		end
	end },
	water = { ground = rgb(226, 206, 154), patch = rgb(72, 170, 206), rock = rgb(66, 118, 148), cap = rgb(126, 214, 226), floor = M.Sand, own = function(m, o)
		for i, s in SPOTS do
			if i % 2 == 1 then
				pool(m, o, s[1], s[2], 22, rgb(196, 172, 122), rgb(58, 168, 220))
				continue
			end
			for k = -1, 1 do -- palms
				local at = C(s[1] + k * 5, 0, s[2] + k * k * 4) * A(0, k * 2 + i, 0)
				for n = 0, 3 do block(m, o, V(1.3 - n * 0.12, 4, 1.3 - n * 0.12), at * C(n * n * 0.4, 1.8 + n * 3.6, 0) * A(0, 0, -0.08 - n * 0.09), rgb(148, 108, 70), M.Wood) end
				for n = 0, 5 do block(m, o, V(6.4, 0.3, 1.7), at * C(3.8, 15, 0) * A(0, n * 1.047, 0) * A(0, 0, -0.42) * C(3.2, 0, 0), if n % 2 == 0 then rgb(66, 164, 92) else rgb(50, 140, 84), M.Grass).CanCollide = false end
			end
		end
	end },
	poison = { ground = rgb(68, 82, 52), patch = rgb(98, 66, 118), rock = rgb(76, 64, 88), cap = rgb(146, 214, 62), part = 0.16, hot = true, own = function(m, o)
		for i, s in SPOTS do
			if i % 2 == 0 then
				pool(m, o, s[1], s[2], 18, rgb(50, 44, 36), rgb(140, 206, 48), nil, true)
				for k = 0, 2 do glint(m, o, Vector3.one * (2.6 - k * 0.6), C(s[1] + k * 3 - 3, 0.5, s[2] + k * 2 - 2), rgb(188, 236, 92)).Shape = Enum.PartType.Ball end
				continue
			end
			for k = 0, 2 do -- mushrooms as high as houses
				local size = ({ 1.5, 0.95, 0.7 })[k + 1]
				local x, z = s[1] + ({ 0, 6, -5 })[k + 1], s[2] + ({ 0, 3, 4 })[k + 1]
				block(m, o, V(2.2, 11, 2.2) * size, C(x, 5.4 * size, z), rgb(206, 198, 170), M.SmoothPlastic)
				local cap = block(m, o, V(3.4, 11, 11) * size, C(x, 11.6 * size, z) * A(0, 0, math.pi / 2), rgb(142, 72, 176), M.SmoothPlastic)
				cap.Shape = Enum.PartType.Cylinder
				local top = block(m, o, V(2.4, 7.4, 7.4) * size, C(x, 14 * size, z) * A(0, 0, math.pi / 2), rgb(164, 92, 198), M.SmoothPlastic)
				top.Shape = Enum.PartType.Cylinder
				for n = 0, 4 do glint(m, o, Vector3.one * 1.5 * size, C(x, 13.2 * size, z) * A(0, n * 1.257, 0) * C(4.7 * size, 0, 0), rgb(196, 240, 110)).Shape = Enum.PartType.Ball end
			end
		end
	end },
	earth = { ground = rgb(204, 158, 102), patch = rgb(180, 128, 80), rock = rgb(168, 98, 62), cap = rgb(214, 160, 104), part = 0.5, floor = M.Sand, own = function(m, o)
		local RED, PALE = rgb(176, 100, 62), rgb(216, 156, 100)
		for i, s in SPOTS do -- table mountains and gates of rock
			if i % 2 == 0 then
				for k = 0, 3 do block(m, o, V(11 - k * 1.4, 5, 10 - k * 1.2), C(s[1], 2 + k * 4.8, s[2]) * A(0, k * 0.25 + i, 0), if k % 2 == 0 then RED else PALE, M.Sandstone) end
				block(m, o, V(10, 2, 9.4), C(s[1], 20.4, s[2]) * A(0, i, 0), RED, M.Sandstone)
				continue
			end
			local at = C(s[1], 0, s[2]) * A(0, i * 0.7, 0)
			for k = -1, 1, 2 do block(m, o, V(4, 13, 5), at * C(k * 6, 6, 0) * A(0, 0, k * 0.12), RED, M.Sandstone) end
			block(m, o, V(15.4, 4, 5.6), at * C(0, 14, 0) * A(0, 0, 0.06), PALE, M.Sandstone)
		end
	end },
	bolt = { ground = rgb(72, 70, 104), patch = rgb(56, 54, 86), rock = rgb(74, 70, 116), cap = rgb(255, 226, 84), part = 0.14, hot = true, floor = M.Slate, own = function(m, o)
		local BOLT = rgb(255, 224, 70)
		for i, s in SPOTS do
			local at = C(s[1], 0, s[2])
			if i % 2 == 0 then -- a coil with a ball on it
				for k = 0, 4 do block(m, o, V(6 - k, 2.6, 6 - k), at * C(0, 1.2 + k * 2.6, 0) * A(0, k * 0.4, 0), if k % 2 == 0 then rgb(62, 58, 98) else rgb(96, 88, 150), M.Metal) end
				glint(m, o, Vector3.one * 4.4, at * C(0, 16, 0), BOLT).Shape = Enum.PartType.Ball
				continue
			end
			local x, y = 0, 0 -- a bolt that has turned to stone
			for k = 0, 4 do
				local lean = if k % 2 == 0 then 0.6 else -0.55
				glint(m, o, V(1.9 - k * 0.2, 6.4, 1.9 - k * 0.2), at * C(x - math.sin(lean) * 3, y + math.cos(lean) * 3, 0) * A(0, 0, lean), BOLT)
				x, y = x - math.sin(lean) * 5.6, y + math.cos(lean) * 5.6
			end
			boulder(m, o, s[1], s[2], 4.4, rgb(74, 70, 116))
		end
	end },
	light = { ground = rgb(236, 222, 170), patch = rgb(214, 196, 134), rock = rgb(226, 220, 206), cap = rgb(255, 214, 96), own = function(m, o)
		local WHITE, GOLD = rgb(246, 242, 232), rgb(246, 196, 74)
		for i, s in SPOTS do
			local at = C(s[1], 0, s[2])
			if i % 2 == 0 then -- a round temple
				for k = 0, 1 do disc(m, o, s[1], s[2], 17 - k * 3, 0.2 + k * 0.05, if k == 0 then GOLD else WHITE, M.Marble) end
				for k = 0, 5 do block(m, o, V(1.4, 11, 1.4), at * A(0, k * 1.047, 0) * C(6.2, 5.5, 0), WHITE, M.Marble) end
				for k = 0, 2 do
					local p = block(m, o, V(1.6, 15 - k * 5, 15 - k * 5), at * C(0, 11.6 + k * 1.5, 0) * A(0, 0, math.pi / 2), if k == 1 then GOLD else WHITE, M.Marble)
					p.Shape = Enum.PartType.Cylinder
				end
				glint(m, o, Vector3.one * 2.6, at * C(0, 5, 0), rgb(255, 232, 150)).Shape = Enum.PartType.Ball
				continue
			end
			block(m, o, V(4, 1.6, 4), at * C(0, 0.8, 0), GOLD, M.Metal) -- obelisks
			block(m, o, V(2.6, 15, 2.6), at * C(0, 8.6, 0), WHITE, M.Marble)
			glint(m, o, V(1.9, 1.9, 1.9), at * C(0, 17.4, 0) * Kit.DIAMOND, rgb(255, 222, 120))
			for k = -1, 1, 2 do block(m, o, V(0.4, 3, 6.5), at * C(k * 1.4, 12, 3) * A(-0.5, k * 0.4, 0), WHITE, M.Marble) end
		end
	end },
	demon = { ground = rgb(58, 30, 38), patch = rgb(40, 20, 28), rock = rgb(52, 34, 44), cap = rgb(214, 22, 46), part = 0.16, hot = true, floor = M.Basalt, own = function(m, o)
		local BLOOD, BONE = rgb(206, 22, 44), rgb(196, 184, 168)
		for i, s in SPOTS do
			if i % 3 == 0 then pool(m, o, s[1], s[2], 17, rgb(24, 12, 16), BLOOD, nil, true) continue end
			local at = C(s[1], 0, s[2]) * A(0, i * 0.8, 0)
			if i % 3 == 1 then -- ribs out of the ground
				for k = -1, 1 do
					for side = -1, 1, 2 do
						for n = 0, 3 do block(m, o, V(1.5 - n * 0.25, 4.4, 1.5 - n * 0.25), at * C(side * (6 - n * n * 0.55), 2 + n * 3.7, k * 5) * A(0, 0, side * (0.1 + n * 0.24)), BONE, M.Limestone) end
					end
				end
				continue
			end
			for k = -1, 1 do -- black claws with a glowing edge
				local h = 17 - math.abs(k) * 5
				block(m, o, V(3.2, h, 3.2), at * C(k * 4.4, h / 2 - 1, k * k * 2) * A(k * 0.12, k, k * -0.26), rgb(34, 18, 26), M.Basalt)
				glint(m, o, V(0.5, h * 0.7, 3.4), at * C(k * 4.4, h / 2 - 1, k * k * 2) * A(k * 0.12, k, k * -0.26), BLOOD)
			end
		end
	end },
}
local PATCHES = { { -44, -30, 44 }, { 48, 58, 52 }, { -40, 74, 46 }, { 26, 88, 40 } }
local TREES = { { -62, -2, 1.1 }, { 63, 8, 1 }, { -66, 58, 1.3 }, { 70, 62, 1.25 }, { 54, -36, 0.9 }, { 14, 82, 1.1 } }
local STONES = { { -52, 34, 4 }, { 52, -8, 3.4 }, { -46, 80, 5 }, { 50, 76, 4.4 }, { -50, -36, 3 } }

function Island.land(kind: string?, m: Instance, origin: CFrame, index: number) -- round one base; without an owner it is a plain meadow
	local o = origin * C(0, -0.5, 0) -- the plot lies half a stud above the ground
	local land = LANDS[kind or ""]
	if not land then
		disc(m, o, 0, 12, 148, 0.045, Island.GRASS:Lerp(Color3.new(1, 1, 1), 0.08))
		ridge(m, index, ROCK, SNOW, 0.34)
		return
	end
	disc(m, o, 0, 12, 148, 0.045, land.ground, land.floor)
	disc(m, o, 0, 78, 124, 0.03, land.ground, land.floor)
	for i = -1, 1, 2 do disc(m, o, i * 52, 92, 84, 0.035 + i * 0.003, land.ground, land.floor) end
	disc(m, o, 0, -62, 66, 0.025, land.ground, land.floor)
	for i, p in PATCHES do disc(m, o, p[1], p[2], p[3], 0.06 + i * 0.012, land.patch, land.floor) end
	ridge(m, index, land.rock, land.cap, land.part or 0.34, land.hot)
	for _, s in STONES do boulder(m, o, s[1], s[2], s[3], land.rock) end
	Kit.use(Styles[kind])
	for i, t in TREES do Kit.P.tree(m, o * C(t[1], 0, t[2]) * A(0, t[2], 0), t[3], if i % 2 == 0 then 1 else -1) end
	Kit.use(nil)
	if land.own then land.own(m, o) end
end

function Island.world(m: Instance, ground: BasePart?) -- what is the same for everybody. ground: the floor of the place, it becomes the meadow
	local half, o = Island.HALF, CFrame.identity
	if ground then
		ground.Size, ground.CFrame = V(half * 2, 16, half * 2), C(0, -8, 0)
		ground.Color, ground.Material = Island.GRASS, M.Grass
		for _, d in ground:GetChildren() do if d:IsA("Texture") then d:Destroy() end end
	end
	local sea = block(m, o, V(2048, 1, 2048), C(0, Island.SEA - 0.5, 0), rgb(38, 128, 190), M.SmoothPlastic)
	sea.Name, sea.CastShadow, sea.Reflectance = "Sea", false, 0.12
	for q = 0, 3 do -- the beach slopes into it
		local side = A(0, q * math.pi / 2, 0)
		block(m, o, V(half * 2 + 70, 2, 46), side * C(0, -2.2, -half - 21) * A(-0.075, 0, 0), SAND, M.Sand)
		for i, at in { -345, -240, 235, 355 } do boulder(m, o * side, at, -half - 14 - i * 3, 5 + i, ROCK) end
	end
	local function wall(at: CFrame, wide: number) -- nobody leaves the island: unseen, and rays go through it
		local p = block(m, at, V(wide, 420, 6), C(0, 190, 0), ROCK, M.SmoothPlastic)
		p.Name, p.Transparency, p.CastShadow, p.CanQuery, p.CanTouch = "Edge", 1, false, false, false
	end
	for i = 0, 47 do
		local angle = (i + 0.5) / 48 * 2 * math.pi
		if math.min(angle, 2 * math.pi - angle) > math.rad(14) then wall(A(0, angle, 0) * C(0, 0, -424), 58) end
	end
	for i = -1, 1, 2 do wall(C(i * 104, 0, -436) * A(0, math.pi / 2, 0), 100) end -- the bay with the cave
	wall(C(0, 0, -482), 214)
	for i = 0, 9 do -- small woods between the bases
		local way = A(0, i * math.pi / 5, 0)
		for n, t in { { -9, -246, 1.2 }, { 11, -262, 1.5 }, { -14, -286, 1.6 }, { 19, -302, 1.4 }, { 2, -322, 1.8 } } do
			local x = if i == 0 then (t[1] :: number) + (if t[1] > 0 then 9 else -9) else t[1] -- the road to the dragon stays free
			tree(m, o * way, x, t[2], t[3], if (i + n) % 3 == 0 then rgb(236, 142, 178) elseif n % 2 == 0 then rgb(88, 156, 82) else rgb(66, 134, 78))
		end
	end
end
Island.lands = LANDS
return Island
