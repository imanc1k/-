-- The island all bases stand on: the sea round it, mountains and woods in between, and round every base the land of its element. IslandServer builds with it.
-- Lands are drawn from the middle of a base (TycoonData): -z is the arena, the base itself takes x +-42 and z -42 to 64.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local Styles = require(ReplicatedStorage:WaitForChild("BaseStyles")) :: any
local Map = require(ReplicatedStorage:WaitForChild("MapShapes")) :: any
local Pillar = require(ReplicatedStorage:WaitForChild("PillarFX")) :: any
local block, V, C, A = Kit.block, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end

local Island = {}
Island.HALF = 460 -- of the square of firm ground
Island.SEA = -2.4 -- the water is so low that everybody can jump back
Island.GRASS = rgb(98, 164, 72)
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
local function chance(a: number, b: number): number -- the same for everybody
	local n = math.sin(a * 127.1 + b * 311.7) * 43758.5453
	return n - math.floor(n)
end
-- The mountains round the island: every base owns a tenth of them in the colours of its land. The seams fit, map_meshes.py cuts them out of one piece.
local function ridge(m: Instance, index: number, rock: Color3, cap: Color3, slope: Color3, hot: boolean?)
	Map.put(m, "MapCliff" .. index, CFrame.identity, 1, rock, M.Rock)
	Map.put(m, "MapSlope" .. index, CFrame.identity, 1, slope, if hot then M.Basalt else M.Grass)
	Map.put(m, "MapCap" .. index, CFrame.identity, 1, cap, if hot then M.CrackedLava else M.Snow)
end
local function boulder(m: Instance, o: CFrame, x: number, z: number, size: number, color: Color3)
	block(m, o, V(size * 1.3, size, size), C(x, size * 0.3, z) * A(0.3, x + z, 0.25), color, M.Slate)
	block(m, o, V(size * 0.7, size * 0.6, size * 0.7), C(x + size * 0.8, size * 0.2, z + size * 0.4) * A(0.2, z, -0.3), color, M.Slate)
end
local function tree(m: Instance, o: CFrame, x: number, z: number, k: number, leaf: Color3) -- of the woods that belong to nobody
	local at = o * C(x, 0, z) * A(0, x + z, 0)
	local name = if leaf.R > leaf.G then (if z % 4 < 2 then "MapBlossomA" else "MapBlossomB") elseif (x + z) % 3 < 1.6 then "MapFir" else "MapOak"
	Map.put(m, name, at, k * 1.05)
	local stem = block(m, at, V(2.2, 9, 2.2) * k, C(0, 4.5 * k, 0), rgb(108, 72, 60), M.Wood)
	stem.Transparency, stem.CastShadow = 1, false -- one bumps into the trunk, not into the leaves
end
local function glint(m: Instance, o: CFrame, size: Vector3, at: CFrame, color: Color3): Part return block(m, o, size, at, color, M.SmoothPlastic) end
local function pool(m: Instance, o: CFrame, x: number, z: number, wide: number, rim: Color3, water: Color3, material: Enum.Material?, glows: boolean?) -- flat on the ground, nobody falls in
	disc(m, o, x, z, wide + 3.5, 0.13, rim, M.Slate)
	local p = disc(m, o, x, z, wide, 0.17, water, material or M.Glass)
	if glows then p.Material, p.Reflectance = M.SmoothPlastic, 0.1 end
end
local SPOTS = { { 55, -20 }, { -56, -16 }, { -59, 24 }, { 61, 26 }, { -32, 80 }, { 34, 80 } } -- free places round a base

-- The lands: ground, darker patches, rock, what lies on the peaks (hot: it glows), and what only this element has.
type Land = { ground: Color3, patch: Color3, rock: Color3, cap: Color3, hot: boolean?, floor: Enum.Material?, own: ((Instance, CFrame) -> ())? }
local LANDS: { [string]: Land } = {
	dragon = { ground = rgb(66, 48, 48), patch = rgb(44, 34, 38), rock = rgb(62, 46, 50), cap = rgb(255, 112, 28), hot = true, floor = M.Basalt, own = function(m, o)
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
	ice = { ground = rgb(222, 234, 248), patch = rgb(188, 212, 240), rock = rgb(112, 146, 194), cap = SNOW, floor = M.Snow, own = function(m, o)
		for _, b in { { 60, 26, 28 }, { 58, 46, 22 } } do disc(m, o, b[1], b[2], b[3], 0.15, rgb(120, 194, 240), M.Ice) end -- a frozen lake
		for _, s in { { -56, -18, 13 }, { -60, 20, 19 }, { 55, -20, 11 }, { -30, 78, 17 }, { 32, 80, 21 } } do
			for i = -1, 1 do
				local h = s[3] - math.abs(i) * s[3] * 0.4
				local p = block(m, o, V(3.6, h, 3.6), C(s[1] + i * 3.4, h / 2 - 0.6, s[2] + i * 1.2) * A(i * 0.1, i + 0.6, i * -0.24), if i == 0 then rgb(150, 218, 255) else rgb(98, 176, 240), M.Ice)
				p.Transparency = 0.12
			end
		end
	end },
	atom = { ground = rgb(62, 56, 84), patch = rgb(48, 42, 68), rock = rgb(82, 70, 112), cap = rgb(178, 104, 255), hot = true, floor = M.Slate, own = function(m, o)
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
	poison = { ground = rgb(68, 82, 52), patch = rgb(98, 66, 118), rock = rgb(76, 64, 88), cap = rgb(146, 214, 62), hot = true, own = function(m, o)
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
	earth = { ground = rgb(204, 158, 102), patch = rgb(180, 128, 80), rock = rgb(168, 98, 62), cap = rgb(214, 160, 104), floor = M.Sand, own = function(m, o)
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
	bolt = { ground = rgb(72, 70, 104), patch = rgb(56, 54, 86), rock = rgb(74, 70, 116), cap = rgb(255, 226, 84), hot = true, floor = M.Slate, own = function(m, o)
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
	demon = { ground = rgb(58, 30, 38), patch = rgb(40, 20, 28), rock = rgb(52, 34, 44), cap = rgb(214, 22, 46), hot = true, floor = M.Basalt, own = function(m, o)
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
LANDS.void = { ground = rgb(150, 190, 236), patch = rgb(116, 162, 224), rock = rgb(58, 78, 142), cap = rgb(140, 214, 255), own = function(m, o) -- blades of blue light in the ground, as if they had fallen from the sky
	for i, s in SPOTS do
		local at = C(s[1], 0, s[2]) * A(0, i * 0.9, 0)
		for k = -1, 1 do
			local h, lean = 17 - math.abs(k) * 5, at * C(k * 4.6, 0, k * k * 2) * A(0.1, k * 0.5, k * -0.2)
			block(m, o, V(2.6, h * 0.24, 1.2), lean * C(0, h * 0.86, 0), rgb(28, 40, 88), M.Marble)
			block(m, o, V(5, 0.9, 1.5), lean * C(0, h * 0.72, 0), rgb(128, 156, 208), M.Marble)
			block(m, o, V(2, h * 0.72, 0.7), lean * C(0, h * 0.34, 0), rgb(84, 108, 170), M.Marble)
			glint(m, o, V(0.7, h * 0.68, 0.95), lean * C(0, h * 0.34, 0), rgb(96, 186, 255))
		end
	end
end }
local PATCHES = { { -44, -30, 44 }, { 48, 58, 52 }, { -40, 74, 46 }, { 26, 88, 40 } }
local TREES = { { -62, -2, 1.1 }, { 63, 8, 1 }, { -66, 58, 1.3 }, { 70, 62, 1.25 }, { 54, -36, 0.9 }, { 14, 82, 1.1 } }
local STONES = { { -52, 34, 4 }, { 52, -8, 3.4 }, { -46, 80, 5 }, { 50, 76, 4.4 }, { -50, -36, 3 } }

function Island.land(kind: string?, m: Instance, origin: CFrame, index: number) -- round one base; without an owner it is a plain meadow
	local o = origin * C(0, -0.5, 0) -- the plot lies half a stud above the ground
	local land = LANDS[kind or ""]
	if not land then
		disc(m, o, 0, 12, 148, 0.045, Island.GRASS:Lerp(Color3.new(1, 1, 1), 0.08))
		ridge(m, index, ROCK, SNOW, Island.GRASS:Lerp(ROCK, 0.3))
		return
	end
	disc(m, o, 0, 12, 148, 0.045, land.ground, land.floor)
	disc(m, o, 0, 78, 124, 0.03, land.ground, land.floor)
	for i = -1, 1, 2 do disc(m, o, i * 52, 92, 84, 0.035 + i * 0.003, land.ground, land.floor) end
	disc(m, o, 0, -62, 66, 0.025, land.ground, land.floor)
	for i, p in PATCHES do disc(m, o, p[1], p[2], p[3], 0.06 + i * 0.012, land.patch, land.floor) end
	ridge(m, index, land.rock, land.cap, land.ground:Lerp(land.rock, 0.3), land.hot)
	for _, s in STONES do boulder(m, o, s[1], s[2], s[3], land.rock) end
	Kit.use(Styles[kind])
	for i, t in TREES do Kit.P.tree(m, o * C(t[1], 0, t[2]) * A(0, t[2], 0), t[3], if i % 2 == 0 then 1 else -1) end
	Kit.use(nil)
	if land.own then land.own(m, o) end
end

-- The islands in the sky, the square and the roads ------------------------------------------------------------------------------
local PINK, ROSE, LEAF = rgb(255, 168, 204), rgb(255, 196, 220), rgb(126, 194, 92)
local function soft(p: Part): Part -- nobody bumps into it, no ray finds it
	p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
	return p
end
local function round(m: Instance, at: Vector3, wide: number, color: Color3, material: Enum.Material?): Part
	local p = soft(block(m, CFrame.identity, Vector3.one * wide, C(at), color, material or M.Grass))
	p.Shape = Enum.PartType.Ball
	return p
end
local function drum(m: Instance, at: CFrame, high: number, wide: number, color: Color3, material: Enum.Material?): Part
	local p = block(m, at, V(high, wide, wide), A(0, 0, math.pi / 2), color, material or M.Slate)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function blossom(m: Instance, at: CFrame, k: number) -- a cherry tree
	Map.put(m, if k > 1 then "MapBlossomA" else "MapBlossomB", at, k * 1.15)
	local stem = block(m, at, V(2.4, 10, 2.4) * k, C(0, 5 * k, 0), rgb(108, 72, 60), M.Wood)
	stem.Transparency, stem.CastShadow = 1, false
end
local FLOW = "rbxassetid://__STREAM__"
local function waterfall(m: Instance, at: CFrame, high: number) -- from an island down into a pond, `at`: the middle of the pond
	local sheet = soft(block(m, at, V(8, high, 0.8), C(0, high / 2, 2), rgb(120, 206, 250), M.Glass))
	sheet.Transparency = 0.35
	local top, low = Instance.new("Attachment"), Instance.new("Attachment")
	top.CFrame, low.CFrame = C(0, high / 2, -0.7), C(0, -high / 2, -0.7)
	top.Parent, low.Parent = sheet, sheet
	local beam = Instance.new("Beam") -- the water runs
	beam.Name = "Water"
	beam.Attachment0, beam.Attachment1 = top, low
	beam.Width0, beam.Width1, beam.Segments, beam.FaceCamera = 7.4, 9, 1, true
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = FLOW, Enum.TextureMode.Wrap, 26, 0.9
	beam.Color, beam.Transparency = ColorSequence.new(rgb(236, 250, 255)), NumberSequence.new(0.25)
	beam.LightInfluence, beam.Parent = 0.6, sheet
	for i = -1, 1, 2 do -- two thinner streams before it at another speed, otherwise it is a flat sheet
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame, b.CFrame = C(i * 1.7, high / 2, -1.5), C(i * 3, -high / 2, -2.2)
		a.Parent, b.Parent = sheet, sheet
		local stream = beam:Clone()
		stream.Attachment0, stream.Attachment1 = a, b
		stream.Width0, stream.Width1, stream.TextureLength, stream.TextureSpeed = 2.2, 4.4, 15, 1.5 + i * 0.25
		stream.Transparency, stream.Parent = NumberSequence.new(0.35), sheet
	end
	local foam = Instance.new("ParticleEmitter") -- spray where it strikes the pond
	foam.Texture, foam.Color = "rbxassetid://__DUST__", ColorSequence.new(rgb(240, 250, 255))
	foam.Size, foam.Transparency = NumberSequence.new(2.4, 6), NumberSequence.new(0.55, 1)
	foam.Lifetime, foam.Rate, foam.Speed, foam.SpreadAngle = NumberRange.new(1.2, 2), 5, NumberRange.new(3, 6), Vector2.new(60, 60)
	foam.Rotation, foam.LightInfluence, foam.EmissionDirection = NumberRange.new(0, 360), 0.8, Enum.NormalId.Top
	local spray = soft(block(m, at, V(7, 0.2, 3), C(0, 1, 1), rgb(240, 250, 255)))
	spray.Transparency, foam.Parent = 1, spray
	Map.put(m, "SquarePond", at, 1)
end
local function islet(m: Instance, at: CFrame, wide: number, high: number?) -- high: how far it is to the ground, the cliffs must not reach it
	local top = soft(drum(m, at, 3, wide, rgb(116, 188, 84), M.Grass))
	top.Name, top.Transparency = "IsletTop", 1 -- what one stands on
	Map.put(m, "MapIslet", at * C(0, 1.5 - 0.022 * wide, 0) * A(0, wide, 0), V(wide, math.min(wide, ((high or 99) - 12) / 0.82), wide))
	for k = 1, 3 do
		local a = k * 2.094 + chance(k, wide + 3)
		Map.put(m, if k == 3 then "MapFir" elseif k == 2 then "MapBlossomB" else "MapBlossomA", at * C(math.sin(a) * wide * 0.33, 1.4, math.cos(a) * wide * 0.33) * A(0, k * 2, 0), 0.62 + chance(k, wide) * 0.2)
		Map.put(m, "MapBush", at * C(math.sin(a + 0.8) * wide * 0.38, 1.4, math.cos(a + 0.8) * wide * 0.38) * A(0, k, 0), 0.9)
	end
end
-- What belongs to everybody (src/world_meshes.py): the square, its roads and ruins, the lair of the dragon. The shapes only show, what one can bump into are unseen blocks.
local STONE, SLATE = rgb(226, 214, 194), rgb(34, 33, 58)
local function hard(m: Instance, at: CFrame, size: Vector3): Part -- `at`: the middle of its foot
	local p = block(m, at, size, C(0, size.Y / 2, 0), STONE, M.Slate)
	p.Transparency, p.CastShadow = 1, false
	return p
end
local function pavement(m: Instance) -- flat, or the fights would stumble. Under the stones lies a plain disc: the canyon takes the stones away and cuts the disc in strips
	disc(m, CFrame.identity, 0, 0, 78, 0.05, STONE, M.Marble)
	Map.put(m, "SquareFloor", C(0, 0.02, 0), 1)
	for i = 0, 9 do
		local way = A(0, (i + 0.5) * math.pi / 5, 0)
		Map.put(m, "SquareRoad", way * C(0, 0.02, -109.5), 1)
		for k, far in { 84, 118, 152 } do -- lamps, now on this side, now on that; the arm reaches over the road
			local side = if k % 2 == 0 then 1 else -1
			local at = way * C(side * 8.8, 0, -far)
			Map.put(m, "SquareLamp", at * A(0, if side > 0 then math.pi else 0, 0), 1)
			hard(m, at, V(1.4, 9, 1.4))
		end
		for k = 1, 6 do -- flowers beside the road
			local x, far = (11 + chance(i, k) * 9) * (if k % 2 == 0 then 1 else -1), 62 + k * 15 + chance(k, i + 20) * 8
			Map.put(m, "Flowers" .. ({ "A", "B", "C" })[(i + k) % 3 + 1], way * C(x, 0, -far) * A(0, k * 2 + i, 0), 0.9 + chance(k, i) * 0.4)
		end
		for k = 1, 5 do Map.put(m, "MapTuft", way * C((chance(i, k + 50) - 0.5) * 60, 0, -70 - chance(k, i + 60) * 100) * A(0, k, 0), 1 + chance(k, i + 70) * 0.7) end
	end
end
-- Two stones at the end of the road to a base; what hangs over them has the colour of its element, so everybody sees from the square who lives there.
function Island.piers(m: Instance, origin: CFrame, color: Color3)
	local from = origin.Position * V(1, 0, 1)
	local way = CFrame.lookAlong(Vector3.zero, from.Unit)
	for x = -1, 1, 2 do
		local at = way * C(x * 9.4, 0, -60)
		Map.put(m, "SquarePier", at, 1)
		hard(m, at, V(3.8, 8, 3.8))
		local gem = Map.put(m, "MapShard", at * C(0, 11.4, 0), 0.42, color) :: any
		if gem then
			gem.TextureID, gem.Reflectance = "", 0.1
			Kit.float(gem, 0.5 * x, 0.3)
		end
	end
end

-- The lair of the thunder dragon --------------------------------------------------------------------------------------------------
-- `at`: the middle of its floor, looking out of the entrance (BossData.CAVE); radius: how far one can walk in there (BossServer has the walls).
function Island.lair(m: Instance, at: CFrame, radius: number)
	local function put(name: string, x: number, z: number, turn: number, scale: number?): Part? return Map.put(m, name, at * C(x, 0, z) * A(0, turn, 0), scale or 1) end
	local function round(far: number, angle: number): (number, number) return math.sin(angle) * far, -math.cos(angle) * far end -- angle 0 is the entrance
	disc(m, C(at.Position), 0, 0, 2 * radius + 6, 0.05, SLATE, M.Slate)
	put("LairRock", 0, 0, 0)
	put("LairGate", 0, 0, 0)
	Map.put(m, "LairFloor", at * C(0, 0.03, 0), 1)
	put("LairWell", 0, 0, 0)
	local swirl = Map.put(m, "LairSwirl", at * C(0, 0.1, 0), 1) -- it climbs out of this
	if swirl then Kit.float(swirl, -0.6, 0) end
	for i = 1, 6 do -- storm stones, each lights its part of the hall
		local x, z = round(41, i / 6 * 2 * math.pi - math.pi / 6)
		put("LairPillar", x, z, 0)
		hard(m, at * C(x, 0, z), V(5, 22, 5))
		local lamp = hard(m, at * C(x * 0.86, 15, z * 0.86), Vector3.one)
		lamp.CanCollide = false
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Parent = 40, 0.9, lamp
		light.Color = if i % 2 == 0 then rgb(90, 160, 255) else rgb(150, 100, 255)
	end
	for _, t in { { "LairHoard", 0.52, 1 }, { "LairHoard", 0.62, 0.72 }, { "LairNest", 0.4, 1.05 }, { "LairHoard", 0.31, 0.6 } } :: { { any } } do -- opposite the entrance: what it guards
		local x, z = round(41, t[2] * 2 * math.pi)
		put(t[1], x, z, math.atan2(x, z), t[3])
		hard(m, at * C(x, 0, z), V(9, 3, 9) * t[3])
	end
	for i, angle in { 0.36, 0.95, 1.2, 1.95, 2.3, 4.0, 4.35, 5.05, 5.33, 5.9 } do
		local x, z = round(46.5, angle)
		put(if i % 2 == 0 then "LairCrystalsA" else "LairCrystalsB", x, z, i * 1.7, 0.7 + chance(i, 5) * 0.5)
	end
	for i = 1, 24 do -- the slopes outside
		local a = i / 24 * 2 * math.pi
		local near = math.min(a, 2 * math.pi - a)
		if near < 0.36 then continue end
		local x, z = round(if near < 0.8 then 60 elseif near < 1.4 then 68 else 77, a)
		hard(m, at * C(x, -1, z) * A(0, -a, 0), V(22, 36, 6))
	end
	for x = -1, 1, 2 do -- the jaws
		hard(m, at * C(x * 16.6, 0, -64) * A(0, x * -0.09, 0), V(4, 8, 36))
		hard(m, at * C(x * 20, 0, -54), V(10, 26, 12))
	end
	for k = 1, 5 do -- a storm always stands over it
		local a = k / 5 * 2 * math.pi + 0.6
		local cloud = Map.put(m, "MapCloud" .. ({ "A", "B", "C" })[k % 3 + 1], at * C(math.sin(a) * 58, 84 + k % 2 * 9, -math.cos(a) * 58) * A(0, -a, 0), 1.25, rgb(82, 78, 124)) :: any
		if cloud then cloud.TextureID = "" end
	end
end
-- The road there: broken slabs, lanterns with a piece of the storm in them, and what is left of an older beast.
local function gloom(m: Instance)
	for i, t in { { -395, 200 }, { -318, 96 }, { -276, 62 }, { -238, 44 } } do disc(m, CFrame.identity, 0, t[1], t[2], 0.03 - i * 0.002, rgb(62, 66, 84), M.Ground) end -- nothing grows round the lair
	for k = 0, 5 do Map.put(m, if k % 2 == 0 then "LairRoadA" else "LairRoadB", C(0, 0.02, -67.5 - k * 51) * A(0, if k > 2 then math.pi else 0, 0), V(1, 1, 1.02)) end
	for _, z in { -72, -108, -178, -246, -284 } do
		for x = -1, 1, 2 do
			Map.put(m, "LairPost", C(x * 12, 0, z) * A(0, if x > 0 then math.pi else 0, 0), 1)
			hard(m, C(x * 12, 0, z), V(2.6, 11, 2.6))
		end
	end
	for i, z in { -143, -212 } do
		local at = C(0, 0, z) * A(0, (i - 1) * math.pi, 0)
		Map.put(m, "LairRibs", at, 1)
		for x = -1, 1, 2 do hard(m, at * C(x * 13, 0, 0), V(1.6, 10, 27)) end
	end
	for i, z in { -92, -128, -164, -196, -231, -264, -300 } do Map.put(m, if i % 2 == 0 then "LairCrystalsA" else "LairCrystalsB", C((if i % 2 == 0 then 14.5 else -14.5), 0, z) * A(0, i * 2, 0), 0.34 + i * 0.05) end -- more and more of them
end
local ISLETS = 9 -- between the bases; the road to the dragon (0) stays open
local function lie(i: number): (CFrame, number, number, number) -- where an island hangs: the way there, its height, how far away its pond is, how wide it is
	return A(0, i * math.pi / 5, 0), 48 + (i * 37) % 34, 136 + i % 3 * 12, 38 + i % 3 * 9
end
-- The columns of wind that carry a hero up: where he steps in, where he comes down, and the middle of that island (the place for a crate).
function Island.pads(): { { at: Vector3, goal: Vector3, middle: Vector3 } }
	local list = {}
	for i = 1, ISLETS do
		local way, high, far, wide = lie(i)
		table.insert(list, { at = way * V(0, 0, -far + 24), goal = way * V(0, high + 1.5, -far - 20 + wide / 2 - 8), middle = way * V(0, high + 1.5, -far - 20) })
	end
	return list
end
local function windpad(m: Instance, at: Vector3)
	disc(m, C(at), 0, 0, 11, 0.1, STONE, M.Marble)
	Map.put(m, "SquareWind", C(at + V(0, 0.08, 0)), 0.88)
	Pillar.wind(m, at + V(0, 0.4, 0), rgb(70, 214, 236))
end
-- Old ruins on the meadow: something to hide behind and to run round. Out of the arena, beside the roads.
local function ruins(m: Instance)
	for i = 1, 9 do
		local o = A(0, i * math.pi / 5 + (chance(i, 71) - 0.5) * 0.1, 0) * C(0, 0, -84) * A(0, chance(i, 72) * 6.28, 0)
		if i % 3 == 0 then
			Map.put(m, "RuinArch", o, 1)
			for x = -1, 1, 2 do hard(m, o * C(x * 5.4, 0, 0), V(3, 11.5, 3)) end
			hard(m, o * C(0, 14.6, 0), V(13, 2.6, 2.7))
		elseif i % 3 == 1 then -- a corner of a wall
			Map.put(m, "RuinWall", o, 1)
			hard(m, o * C(0, 0, -5), V(15, 4.3, 2.2))
			hard(m, o * C(-2.4, 4.3, -5), V(10, 3, 2.2))
			hard(m, o * C(-6.2, 0, 1.2), V(2.4, 3, 10))
			hard(m, o * C(6, 0, 3), V(3, 7, 3))
		else -- columns, one of them has fallen
			Map.put(m, "RuinColumns", o, 1)
			for _, p in { { -6, -3, 10.7 }, { 5, -4, 5.4 }, { -1, -8, 7.6 } } do hard(m, o * C(p[1], 0, p[2]), V(3, p[3], 3)) end
			hard(m, o * C(-2.6, 0, 5), V(10.5, 2.3, 2.5))
		end
		for k = 1, 5 do -- bushes and flowers grow round it
			local a, far = k * 1.256 + chance(i, k), 8 + chance(k, i) * 3
			Map.put(m, if k == 5 then "MapTuft" else "MapBush", o * C(math.sin(a) * far, 0, math.cos(a) * far) * A(0, k, 0), 0.7 + chance(i, k + 40) * 0.5)
		end
	end
end
local function heavens(m: Instance)
	for i = 1, ISLETS do
		local way, high, far, wide = lie(i)
		islet(m, way * C(0, high, -far - 20), wide, high)
		waterfall(m, way * C(0, 0, -far), high)
		for x = -1, 1, 2 do blossom(m, way * C(x * 25, 0, -156) * A(0, i + x, 0), 0.9 + i % 2 * 0.15) end
	end
	for i = 0, 19 do -- a ring of great clouds behind the mountains, smaller ones higher up
		local near = i % 2 == 1
		local a, far = i * 0.314 + 0.2, (if near then 430 else 640) + i % 3 * 50
		Map.put(m, "MapCloud" .. ({ "A", "B", "C" })[i % 3 + 1], C(math.sin(a) * far, (if near then 250 else 130) + (i * 53) % 90, -math.cos(a) * far) * A(0, -a + (if i % 4 < 2 then math.pi else 0), 0), if near then 1.5 + i % 3 * 0.3 else 4 + i % 3 * 0.9)
	end
end
function Island.crystal(m: Instance, colors: { Color3 }) -- hangs over the arena, higher than any fight; its parts are turned by TycoonClient
	local middle = V(0, 96, 0)
	local stone = Map.put(m, "MapCrystal", C(middle), 0.95)
	if stone then
		stone.Reflectance = 0.06
		Kit.float(stone, 0.22, 1.2)
	end
	for ring, name in { "MapHoopA", "MapHoopB" } do
		local hoop = Map.put(m, name, C(middle) * A(0.3 * (ring * 2 - 3), 0, 0.22), 1)
		if hoop then
			hoop.Reflectance = 0.12
			Kit.float(hoop, 0.35 * (3 - ring * 2), 0)
		end
	end
	local heart = Pillar.heart(m, middle, rgb(96, 206, 255))
	for k, color in colors do -- one stone for each element, its power runs into the crystal
		local p = Map.put(m, "MapShard", C(middle) * A(0, k / #colors * 2 * math.pi, 0) * C(0, (k % 2 * 2 - 1) * 3, -50), 1.15, color) :: any
		if not p then continue end
		p.TextureID, p.Reflectance = "", 0.1
		Kit.around(p, middle, 0.15)
		Pillar.thread(p, heart, color)
	end
end

function Island.world(m: Instance, ground: BasePart?) -- what is the same for everybody. ground: the floor of the place, it becomes the meadow
	local half, o = Island.HALF, CFrame.identity
	if ground then
		ground.Size, ground.CFrame = V(half * 2, 16, half * 2), C(0, -8, 0)
		ground.Color, ground.Material = Island.GRASS, M.Grass
		for _, d in ground:GetChildren() do if d:IsA("Texture") then d:Destroy() end end
	end
	pavement(m)
	gloom(m)
	ruins(m)
	heavens(m)
	for _, p in m:GetChildren() do if p.Name == "IsletTop" then (p :: Part).CanCollide, (p :: Part).CanQuery = true, true end end -- somebody may stand up there
	for _, pad in Island.pads() do windpad(m, pad.at) end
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
		if math.min(angle, 2 * math.pi - angle) > math.rad(18) then wall(A(0, angle, 0) * C(0, 0, -338), 48) end
	end
	for i = -1, 1, 2 do wall(C(i * 104, 0, -402) * A(0, math.pi / 2, 0), 168) end -- the bay with the cave
	wall(C(0, 0, -482), 214)
	for i = 0, 9 do -- small woods between the bases
		local way = A(0, i * math.pi / 5, 0)
		for n, t in { { -9, -246, 1.2 }, { 11, -262, 1.5 }, { -14, -286, 1.6 }, { 19, -302, 1.4 }, { 2, -322, 1.8 } } do
			if i == 0 then continue end -- the road to the dragon stays free
			local x = t[1]
			tree(m, o * way, x, t[2], t[3], if (i + n) % 3 == 0 then rgb(236, 142, 178) elseif n % 2 == 0 then rgb(88, 156, 82) else rgb(66, 134, 78))
		end
	end
end
Island.lands = LANDS
Island.islet, Island.round = islet, round -- also for the island of the trial (TrialServer)
return Island
