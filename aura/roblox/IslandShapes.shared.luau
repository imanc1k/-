-- The island all bases stand on: the sea round it, mountains and woods in between, and round every base the land of its element. IslandServer builds with it.
-- Lands are drawn from the middle of a base (TycoonData): -z is the arena, the base itself takes x +-42 and z -42 to 64.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local Styles = require(ReplicatedStorage:WaitForChild("BaseStyles")) :: any
local block, V, C, A = Kit.block, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end

local Island = {}
Island.HALF = 400 -- of the square of firm ground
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
-- A mountain with four sides out of four corners; its top part may be snow, moss or fire.
local function peak(m: Instance, o: CFrame, at: CFrame, wide: number, high: number, color: Color3, cap: Color3?, part: number?, hot: boolean?)
	local function pyramid(w: number, h: number, y: number, tint: Color3): { Part }
		local out = {}
		for q = 0, 3 do
			local p = Instance.new("CornerWedgePart") :: any
			p.Anchored, p.CanTouch = true, false
			p.Size = V(w / 2, h, w / 2)
			p.CFrame = o * at * A(0, q * math.pi / 2, 0) * C(-w / 4, y + h / 2, w / 4)
			p.Color, p.Material = tint, M.Slate
			p.Parent = m
			table.insert(out, p)
		end
		return out
	end
	pyramid(wide, high, 0, color)
	if not cap then return end
	local k = part or 0.34
	local w, h = wide * k + 1.6, high * k * 1.04
	for _, p in pyramid(w, h, high * (1 - k), cap) do if hot then shine(p) end end
end
local function range(m: Instance, o: CFrame, x: number, z: number, size: number, turn: number, color: Color3, cap: Color3?, part: number?, hot: boolean?) -- one high mountain and two lower ones
	local way = o * C(x, 0, z) * A(0, turn, 0)
	peak(m, way, CFrame.identity, size, size * 0.95, color, cap, part, hot)
	peak(m, way, C(size * 0.52, 0, size * 0.1) * A(0, 0.5, 0), size * 0.66, size * 0.55, color:Lerp(Color3.new(0, 0, 0), 0.12), cap, part, hot)
	peak(m, way, C(-size * 0.5, 0, size * 0.16) * A(0, 0.9, 0), size * 0.58, size * 0.42, color:Lerp(Color3.new(1, 1, 1), 0.06), if hot then nil else cap, part)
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
	atom = { ground = rgb(62, 56, 84), patch = rgb(48, 42, 68), rock = rgb(82, 70, 112), cap = rgb(178, 104, 255), part = 0.16, hot = true, floor = M.Slate },
	wind = { ground = rgb(150, 196, 142), patch = rgb(124, 176, 128), rock = rgb(170, 186, 188), cap = rgb(236, 246, 240) },
	water = { ground = rgb(226, 206, 154), patch = rgb(72, 170, 206), rock = rgb(66, 118, 148), cap = rgb(126, 214, 226), floor = M.Sand },
	poison = { ground = rgb(68, 82, 52), patch = rgb(98, 66, 118), rock = rgb(76, 64, 88), cap = rgb(146, 214, 62), part = 0.16, hot = true },
	earth = { ground = rgb(204, 158, 102), patch = rgb(180, 128, 80), rock = rgb(168, 98, 62), cap = rgb(214, 160, 104), part = 0.5, floor = M.Sand },
	bolt = { ground = rgb(72, 70, 104), patch = rgb(56, 54, 86), rock = rgb(74, 70, 116), cap = rgb(255, 226, 84), part = 0.14, hot = true, floor = M.Slate },
	light = { ground = rgb(236, 222, 170), patch = rgb(214, 196, 134), rock = rgb(226, 220, 206), cap = rgb(255, 214, 96) },
	demon = { ground = rgb(58, 30, 38), patch = rgb(40, 20, 28), rock = rgb(52, 34, 44), cap = rgb(214, 22, 46), part = 0.16, hot = true, floor = M.Basalt },
}
local PATCHES = { { -44, -30, 44 }, { 48, 58, 52 }, { -40, 74, 46 }, { 26, 88, 40 } }
local TREES = { { -62, -2, 1.1 }, { 63, 8, 1 }, { -66, 58, 1.3 }, { 70, 62, 1.25 }, { 54, -36, 0.9 }, { 14, 82, 1.1 } }
local STONES = { { -52, 34, 4 }, { 52, -8, 3.4 }, { -46, 80, 5 }, { 50, 76, 4.4 }, { -50, -36, 3 } }

function Island.land(kind: string?, m: Instance, origin: CFrame) -- round one base; without an owner it is a plain meadow
	local o = origin * C(0, -0.5, 0) -- the plot lies half a stud above the ground
	local land = LANDS[kind or ""]
	if not land then
		disc(m, o, 0, 12, 148, 0.045, Island.GRASS:Lerp(Color3.new(1, 1, 1), 0.08))
		range(m, o, 0, 130, 60, 0.4, ROCK, SNOW)
		return
	end
	disc(m, o, 0, 12, 148, 0.045, land.ground, land.floor)
	disc(m, o, 0, 78, 124, 0.03, land.ground, land.floor)
	for i = -1, 1, 2 do disc(m, o, i * 52, 92, 84, 0.035 + i * 0.003, land.ground, land.floor) end
	disc(m, o, 0, -62, 66, 0.025, land.ground, land.floor)
	for i, p in PATCHES do disc(m, o, p[1], p[2], p[3], 0.06 + i * 0.012, land.patch, land.floor) end
	range(m, o, 0, 142, 124, 0.35, land.rock, land.cap, land.part, land.hot)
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
		for i, at in { -300, -210, 205, 310 } do boulder(m, o * side, at, -half - 14 - i * 3, 5 + i, ROCK) end
	end
	for q = 0, 3 do -- a massif in every corner, exactly between two bases
		local way = A(0, q * math.pi / 2 + math.pi / 4, 0)
		range(m, o * way, 0, -418, 150, 0.3, ROCK, SNOW)
		range(m, o * way, 88, -376, 84, 1, ROCK, SNOW)
		range(m, o * way, -90, -380, 92, 0.1, ROCK, SNOW)
	end
	for q = 1, 3 do range(m, o * A(0, q * math.pi / 2, 0), 0, -352, 84, 0.6, ROCK, SNOW) end -- the fourth side belongs to the dragon
	for i = 0, 7 do -- small woods between the bases
		local way = A(0, i * math.pi / 4, 0)
		for n, t in { { -9, -206, 1.2 }, { 11, -222, 1.5 }, { -14, -246, 1.6 }, { 19, -262, 1.4 }, { 2, -284, 1.8 } } do
			local x = if i == 0 then (t[1] :: number) + (if t[1] > 0 then 9 else -9) else t[1] -- the road to the dragon stays free
			tree(m, o * way, x, t[2], t[3], if (i + n) % 3 == 0 then rgb(236, 142, 178) elseif n % 2 == 0 then rgb(88, 156, 82) else rgb(66, 134, 78))
		end
	end
end
Island.lands = LANDS
return Island
