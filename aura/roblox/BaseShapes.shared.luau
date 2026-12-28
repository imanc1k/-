-- What stands on a base: every thing of TycoonData.ITEMS as a function that puts it together out of parts. Only TycoonServer builds with it.
-- `o` is the place of the thing: its x/z on the base, the floor of its storey. Colours (P[1] to P[7]) and whole buildings (P.gate, P.tower, P.top ...) come from BaseStyles.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any

local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local Styles = require(ReplicatedStorage:WaitForChild("BaseStyles")) :: any
local P, block, drum, glow, shine, jewel, float, light, gem = Kit.P, Kit.block, Kit.drum, Kit.glow, Kit.shine, Kit.jewel, Kit.float, Kit.light, Kit.gem
local LAMP = Color3.fromRGB(255, 238, 208) -- the lamps under the ceilings are the same warm white everywhere
local V, C = Vector3.new, CFrame.new
local Plan = Data.plan -- everything here is drawn on the small plan, `Shapes.build` makes it as large as it stands
local function roof(m: Instance, o: CFrame, size: Vector3, at: CFrame): Part return block(m, o, size, at, P[3]) end

local function generator(m: Instance, o: CFrame, number: number)
	if P.machine then P.machine(m, o, number) return end
	local tier = math.min(number, 5)
	local size = 1.8 + tier * 0.35
	drum(m, o, 1, 9, V(0, 0.5, 0), P[4])
	drum(m, o, 0.8, 7.4, V(0, 1.4, 0), P[5])
	glow(drum(m, o, 0.2, 7.8, V(0, 1.05, 0), P[4]), 1)
	for i = -1, 1, 2 do -- claws holding the crystal
		for j = -1, 1, 2 do
			local claw = CFrame.new(i * 2.6, 0, j * 2.2)
			block(m, o, V(0.9, 4, 0.9), claw * C(0, 3.4, 0) * CFrame.Angles(j * -0.14, 0, i * 0.14), P[6], P.fine)
			glow(block(m, o, V(0.7, 0.9, 0.7), claw * C(-i * 0.32, 5.7, -j * 0.32), P[4]), 2)
		end
	end
	local crystal = float(jewel(gem(m, o, size, C(0, 4.6, 0), 2)), 1.2, 0.35)
	light(crystal, 12, 0.4)
	block(m, o, V(2.6, 0.5, 4.2), C(0, 1.9, -5) * CFrame.Angles(math.rad(-12), 0, 0), P[4], Enum.Material.Metal) -- chute to the belt
end

local EMBLEM: { [string]: (Instance, CFrame) -> () } = {
	wave = function(m, o) -- three rising crescents
		for i = 1, 3 do
			for k = -3, 3 do
				local a, r = k * 0.27, 1.6 + i * 0.75
				float(glow(block(m, o, V(0.85, 0.5 + i * 0.16, 0.45), C(0, 3.4 + i * 0.75, 0) * CFrame.Angles(0, a, 0) * C(0, 0, 1.6 - r) * CFrame.Angles(0.4, 0, 0), P[4]), if i == 2 then 1 else 2), 0, 0.3)
			end
		end
	end,
	rain = function(m, o) -- spears falling from above
		for i, at in { { 0, 6.2, 0 }, { -1.6, 5, 0.8 }, { 1.5, 4.7, -0.7 }, { 0.6, 4, 1.6 }, { -0.8, 3.8, -1.5 } } do
			local spear = C(at[1], at[2], at[3]) * CFrame.Angles(0, 0, 0.3)
			float(glow(block(m, o, V(0.32, 3, 0.32), spear, P[4]), 1 + i % 2), 0, 0.4)
			float(gem(m, o, 0.62, spear * C(0, -1.6, 0), 2), 0, 0.4)
		end
	end,
	skill = function(m, o) -- whirl
		for i = 1, 16 do
			local ball = glow(block(m, o, Vector3.one * (0.4 + i * 0.045), C(0, 2.3 + i * 0.3, 0) * CFrame.Angles(0, i * 0.75, 0) * C(0.5 + i * 0.13, 0, 0), P[4]), 1 + i % 2)
			ball.Shape = Enum.PartType.Ball
			float(ball, 2.4, 0)
			ball:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
	ult = function(m, o) -- sun with satellites
		local sun = glow(block(m, o, Vector3.one * 3.2, C(0, 5.2, 0), P[4]), 1)
		sun.Shape = Enum.PartType.Ball
		light(float(sun, 0, 0.3), 20)
		for i = 1, 12 do
			local ball = glow(block(m, o, Vector3.one * (if i % 3 == 0 then 1 else 0.5), C(0, 5.2, 0) * CFrame.Angles(0, i * math.pi / 6, 0) * C(3.1, 0, 0), P[4]), 2)
			ball.Shape = Enum.PartType.Ball
			float(ball, 1.5, 0.3)
			ball:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
	four = function(m, o) -- two crossed rings
		for ring = -1, 1, 2 do
			for i = 1, 14 do
				local link = float(glow(block(m, o, V(0.4, 0.4, 1.25), C(0, 5.2, 0) * CFrame.Angles(0, 0, ring * 0.6) * CFrame.Angles(0, i * math.pi / 7, 0) * C(2.6 + ring * 0.25, 0, 0), P[4]), if ring > 0 then 1 else 2), ring * 1.5, 0)
				link:SetAttribute("Around", o * V(0, 0, 0))
			end
		end
		light(float(gem(m, o, 1.3, C(0, 5.2, 0), 2), 2, 0.25), 14)
	end,
	five = function(m, o) -- a crown of flames round a great crystal
		light(float(glow(block(m, o, V(1.5, 3.6, 1.5), C(0, 5.4, 0) * CFrame.Angles(0, 0.4, 0), P[4]), 2), 1.2, 0.35), 16)
		for i = 1, 7 do
			local tooth = C(0, 0, 0) * CFrame.Angles(0, i * 2 * math.pi / 7, 0) * C(2.7, 0, 0)
			for k = 0, 2 do
				local piece = float(glow(block(m, o, V(0.9 - k * 0.25, 1.3, 0.7 - k * 0.18), tooth * C(k * 0.32, 2.5 + k * 1.15, 0) * CFrame.Angles(0, 0, -0.28), P[4]), 1 + k % 2), -0.7, 0)
				piece:SetAttribute("Around", o * V(0, 0, 0))
			end
		end
	end,
}
local function shrine(m: Instance, o: CFrame, kind: string)
	if P.altar then
		P.altar(m, o, kind)
		return
	end
	drum(m, o, 0.8, 12, V(0, 0.4, 0), P[4])
	glow(drum(m, o, 0.2, 11.2, V(0, 0.85, 0), P[4]), 1)
	drum(m, o, 0.6, 10.4, V(0, 1.05, 0), P[5])
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local x, z = math.cos(a) * 4.7, math.sin(a) * 4.7
		drum(m, o, 7, 1.1, V(x, 4.6, z), P[6], P.fine)
		block(m, o, V(1.7, 0.6, 1.7), C(x, 8.3, z), P[4])
		gem(m, o, 0.8, C(x, 9.2, z), 2)
	end
	for i = 0, 3 do -- ring on the columns
		roof(m, o, V(6.7, 0.6, 0.9), CFrame.Angles(0, i * math.pi / 2, 0) * C(0, 8.3, 3.32))
	end
	EMBLEM[kind](m, o)
end

local H, BACK, FRONT, LEVEL = Plan.SIZE / 2, Plan.BACK, Plan.FRONT, Plan.LEVEL
local TALL = LEVEL * 3 + 1 -- the towers at the back

-- A floor of the house, its top at the height of `o`, with one hole for the stairs {x0, x1, z0, z1}.
local function slab(m: Instance, o: CFrame, hole: { number }, color: Color3, material: Enum.Material)
	local w, z0, z1 = H - 1.2, FRONT, BACK - 1.2
	local function plate(x0: number, x1: number, a: number, b: number)
		block(m, o, V(x1 - x0, 0.4, b - a), C((x0 + x1) / 2, -0.2, (a + b) / 2), color, material)
		block(m, o, V(x1 - x0, 0.6, b - a), C((x0 + x1) / 2, -0.7, (a + b) / 2), P[5]:Lerp(P[6], if P.row then 0.2 else 0.7), P.fine) -- a bright ceiling
	end
	plate(-w, w, z0, hole[3])
	plate(-w, w, hole[4], z1)
	plate(-w, hole[1], hole[3], hole[4])
	plate(hole[2], w, hole[3], hole[4])
	if P.row then
		P.row(m, o, "Eave", V(w + 1, 0, z0 - 0.6), V(-w - 1, 0, z0 - 0.6), 9.4)
	else
		roof(m, o, V(w * 2 + 3, 0.7, 2.2), C(0, -0.35, z0 - 0.9) * CFrame.Angles(-0.2, 0, 0)) -- eaves towards the arena
		glow(block(m, o, V(w * 2 + 0.4, 0.3, 0.3), C(0, -0.8, z0 - 0.1), P[4]), 1)
	end
	if P.bay then -- what hangs from the edge of the floor, only at the front
		for i = -1, 1 do P.bay(m, o * C(i * 18.6, -1, z0 - 0.3), if i == 0 then 14 else 18, i) end
	end
	if P.chandelier then -- beams and iron chandeliers instead of white lamps
		for _, z in { -7, 6.5, 21, 35 } do block(m, o, V(w * 2, 1, 1.1), C(0, -1.4, z), P[4]) end
		for i = -1, 1, 2 do
			for _, z in { 0, 25 } do light(P.chandelier(m, o * C(i * 13, -5, z)), 40, 0.45) end
		end
		return
	end
	for i = -1, 1, 2 do -- lamps under the ceiling
		for _, z in { 0, 25 } do
			block(m, o, V(4.6, 0.3, 1.9), C(i * 13, -1.1, z), P[4]).CanCollide = false
			local lamp = shine(block(m, o, V(4, 0.2, 1.3), C(i * 13, -1.25, z), P[4]), 2)
			lamp.Color, lamp.CanCollide = LAMP, false
		end
		local mid = block(m, o, V(3, 0.3, 3), C(i * 13, -1.1, 10), LAMP, P.fine)
		light(mid, 40, 0.4)
	end
end
local function fence(m: Instance, size: Vector3, at: CFrame, seen: { Part }) -- one unseen wall holds the hero; what is seen lets him through, or the camera would jump in front of every rail
	for _, p in seen do p.CanCollide = false end
	local wall = block(m, at, size, CFrame.identity, P[4])
	wall.Name, wall.Transparency, wall.CastShadow, wall.CanQuery = "Fence", 1, false, false
end
local function rail(m: Instance, o: CFrame, a: Vector3, b: Vector3) -- low fence between two points of a floor
	local long = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b)
	if P.row then
		P.row(m, o, "Rail", a, b, 9)
		fence(m, V(0.5, 3.2, long), o * cf * C(0, 1.6, 0), {})
		return
	end
	local seen = { block(m, o, V(0.5, 0.4, long), cf * C(0, 3, 0), P[6], P.fine), glow(block(m, o, V(0.2, 0.2, long), cf * C(0, 1.6, 0), P[4]), 1) }
	for i = 0, math.ceil(long / 9) do table.insert(seen, block(m, o, V(0.7, 3.2, 0.7), cf * C(0, 1.6, -long / 2 + long * i / math.ceil(long / 9)), P[4])) end
	fence(m, V(0.5, 3.2, long), o * cf * C(0, 1.6, 0), seen)
end
local function stairs(m: Instance, o: CFrame, s: any) -- a smooth ramp to walk on, the steps are only seen. `o`: the floor below
	local foot, top = V(s.foot[1], 0, s.foot[2]), V(s.top[1], LEVEL, s.top[2])
	local cf = CFrame.lookAt((foot + top) / 2, top)
	local long = (top - foot).Magnitude
	block(m, o, V(s.wide, 1, long + 0.6), cf * C(0, -0.5, 0), P[4])
	for i = 1, 13 do
		local step = block(m, o, V(s.wide - 0.2, 0.5, 1.4), CFrame.lookAt(foot:Lerp(top, (i - 0.5) / 13), V(top.X, foot:Lerp(top, (i - 0.5) / 13).Y, top.Z)), P[6], P.fine)
		step.CanCollide = false
		step.CastShadow = false
	end
	for i = -1, 1, 2 do
		local side = cf * C(i * (s.wide / 2 + 0.1), 0, 0)
		local seen = { glow(block(m, o, V(0.4, 0.5, long), side * C(0, 0.3, 0), P[4]), 1), block(m, o, V(0.6, 0.5, long), side * C(0, 3, 0), P[if P.row then 4 else 3]) }
		for k = -2, 2 do table.insert(seen, block(m, o, V(0.4, 3, 0.4), side * C(0, 1.4, k * long / 5), P[6], P.fine)) end
		fence(m, V(0.4, 3.2, long), o * side * C(0, 1.6, 0), seen)
	end
end
local function curved(m: Instance, o: CFrame, w: number, d: number, y: number) -- roof of a pagoda with raised corners
	roof(m, o, V(w * 0.72, 0.9, d * 0.72), C(0, y + 1.5, 0))
	for q = 0, 3 do
		local side = CFrame.Angles(0, q * math.pi / 2, 0)
		local long, deep = if q % 2 == 0 then w else d, if q % 2 == 0 then d else w
		roof(m, o, V(long * 0.86, 0.7, deep * 0.2), side * C(0, y + 0.9, deep * 0.4) * CFrame.Angles(0.32, 0, 0))
		glow(block(m, o, V(long * 0.86, 0.25, 0.3), side * C(0, y + 0.25, deep * 0.495), P[4]), 1)
	end
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			local at = V(i * w * 0.47, y + 1, j * d * 0.47)
			roof(m, o, V(1.6, 0.7, math.min(w, d) * 0.26), CFrame.lookAt(at, V(0, y - 0.6, 0)) * CFrame.Angles(0.12, 0, 0))
			gem(m, o, 0.8, C(i * w * 0.53, y + 1.9, j * d * 0.53), 2)
		end
	end
end
local function ring(m: Instance, o: CFrame, at: CFrame, radius: number, count: number, thick: number, tone: number, spin: number)
	if P.ring then P.ring(m, o, at, radius, spin) return end
	for i = 1, count do
		local link = float(glow(block(m, o, V(thick, thick, radius * 2 * math.pi / count * 1.06), at * CFrame.Angles(0, i * 2 * math.pi / count, 0) * C(radius, 0, 0), P[4]), tone), spin, 0)
		link:SetAttribute("Around", o * V(0, 0, 0))
	end
end
local function open(m: Instance, o: CFrame) -- open walls of a storey: columns, a balcony, beams
	local z1 = BACK - 1.8
	if P.row then
		local x, spots = H - 1.8, { FRONT + 0.8, 1, 15, 29, z1 }
		for i = -1, 1, 2 do
			for k = 1, 4 do
				P.pillar(m, o, V(i * x, 0, spots[k]), LEVEL - 1, 1.5)
				P.row(m, o, "Arcade", V(i * x, 0, spots[if i > 0 then k else k + 1]), V(i * x, 0, spots[if i > 0 then k + 1 else k]), 14)
				block(m, o, V(1, 3.2, spots[k + 1] - spots[k]), C(i * x, 1.6, (spots[k] + spots[k + 1]) / 2), P[4]).Transparency = 1
			end
			P.pillar(m, o, V(i * 13.5, 0, FRONT + 0.8), LEVEL - 1, 1.5)
		end
		rail(m, o, V(1.8 - H, 0, FRONT + 0.6), V(H - 1.8, 0, FRONT + 0.6))
		rail(m, o, V(5 - H, 0, z1), V(H - 5, 0, z1))
		for _, z in { FRONT + 0.8, z1 } do block(m, o, V(H * 2 - 3, 1.2, 1.2), C(0, LEVEL - 1.6, z), P[4]) end
		return
	end
	for i = -1, 1, 2 do
		local x = i * (H - 1.8)
		block(m, o, V(1, 3.2, z1 - 4 - FRONT), C(x, 1.6, (z1 - 4 + FRONT) / 2), P[6], P.fine) -- walls with wide windows, so that it is a house and no scaffold
		roof(m, o, V(1.6, 0.4, z1 - 4 - FRONT), C(x, 3.3, (z1 - 4 + FRONT) / 2))
		block(m, o, V(1, 2.6, z1 - FRONT), C(x, LEVEL - 3.2, (z1 + FRONT) / 2), P[6], P.fine)
		for _, z in { FRONT + 0.8, 1, 15, 29 } do
			drum(m, o, LEVEL - 1, 1.5, V(x, LEVEL / 2 - 0.5, z), P[6], P.fine)
			glow(block(m, o, V(2.1, 0.4, 2.1), C(x, LEVEL - 2.4, z), P[4]), 1)
		end
		block(m, o, V(1.2, 1.2, z1 - FRONT), C(x, LEVEL - 1.6, (z1 + FRONT) / 2), P[4])
		drum(m, o, LEVEL - 1, 1.5, V(i * 13.5, LEVEL / 2 - 0.5, FRONT + 0.8), P[6], P.fine)
		glow(block(m, o, V(2.1, 0.4, 2.1), C(i * 13.5, LEVEL - 2.4, FRONT + 0.8), P[4]), 1)
	end
	rail(m, o, V(1.8 - H, 0, FRONT + 0.6), V(H - 1.8, 0, FRONT + 0.6))
	rail(m, o, V(5 - H, 0, z1), V(H - 5, 0, z1))
	block(m, o, V(H * 2 - 3, 1.2, 1.2), C(0, LEVEL - 1.6, FRONT + 0.8), P[4])
	block(m, o, V(H * 2 - 3, 1.2, 1.2), C(0, LEVEL - 1.6, z1), P[4])
end
local SHAPES: { [string]: (Instance, CFrame) -> () } = {
	camp = function(m, o) -- what stands on a plot from the first second until the second storey comes: a building site of this element, not an empty box
		local hearth = o * C(0, 0, 33) -- the great fire behind the vault, everybody who comes in sees it
		glow(drum(m, hearth, 0.12, 19, V(0, 0.08, 0), P[4]), 1)
		drum(m, hearth, 0.14, 18, V(0, 0.09, 0), P[4])
		glow(drum(m, hearth, 0.16, 13.4, V(0, 0.1, 0), P[4]), 2)
		drum(m, hearth, 0.18, 12.8, V(0, 0.11, 0), P[5], P.fine)
		drum(m, hearth, 1, 9, V(0, 0.5, 0), P[4])
		drum(m, hearth, 0.8, 7.4, V(0, 1.4, 0), P[6], P.fine)
		for k = 0, 2 do drum(m, hearth, 0.75, 4 + k * 1.3, V(0, 2.1 + k * 0.7, 0), if k == 2 then P[6] else P[4]) end
		local coals = glow(drum(m, hearth, 0.3, 5.6, V(0, 4, 0), P[4]), 1)
		coals.CanCollide = false
		Kit.flames(coals, 6, 12)
		light(coals, 26)
		Kit.each(4, function(way)
			local post = hearth * way * CFrame.Angles(0, math.pi / 4, 0)
			Kit.horn(m, post, V(6.6, 0, 0), V(7.8, 5, 0), V(4.4, 8.6, 0), 5, 1.2, 0.4, 6, P.fine)
		end)
		for _, at in { { 14.5, 19 }, { 23.5, 19 }, { 21, 2 }, { 21, -10.5 }, { 17.5, -22.5 } } do -- a stone lies ready for everything that will be built
			for i = -1, 1, 2 do
				glow(drum(m, o, 0.12, 7.4, V(i * at[1], 0.08, at[2]), P[4]), 1)
				drum(m, o, 0.16, 6.8, V(i * at[1], 0.09, at[2]), P[4])
				drum(m, o, 0.18, 4.4, V(i * at[1], 0.1, at[2]), P[5], P.fine)
			end
		end
		for i = -1, 1, 2 do
			for k, z in { FRONT + 0.8, 1, 15, 29 } do -- the columns of the house, just begun
				local high = ({ 6.6, 4.2, 5.6, 7.4 })[if i > 0 then k else 5 - k]
				if P.pillar then P.pillar(m, o, V(i * (H - 1.8), 0, z), high + 3, 1.5) continue end
				drum(m, o, high, 1.5, V(i * (H - 1.8), high / 2, z), P[6], P.fine)
				block(m, o, V(2.3, 0.7, 2.3), C(i * (H - 1.8), 0.35, z), P[4])
			end
			for _, z in { -5, 9 } do -- flags of the element
				local at = C(i * (H - 4), 0, z)
				drum(m, o, 12.5, 0.5, at * V(0, 6.25, 0), P[4])
				block(m, o, V(4.6, 0.4, 0.4), at * C(-i * 1.9, 11.8, 0), P[6], Enum.Material.Metal)
				if P.banner then
					P.banner(m, at * C(-i * 2.4, 11.6, 0) * CFrame.new())
					continue
				end
				roof(m, o, V(3.4, 6.4, 0.16), at * C(-i * 2.2, 8.3, 0)).Material = Enum.Material.Fabric
				for q = -1, 1, 2 do glow(block(m, o, V(0.2, 6.4, 0.22), at * C(-i * 2.2 + q * 1.4, 8.3, 0), P[4]), 1) end
				glow(block(m, o, V(1.4, 1.4, 0.26), at * C(-i * 2.2, 8.6, 0) * CFrame.Angles(0, 0, math.pi / 4), P[4]), 2)
				gem(m, o, 0.9, at * C(0, 13.2, 0), 2)
			end
			local pile = o * C(i * 17, 0, 39.5) * CFrame.Angles(0, i * 0.2, 0) -- cut stone and beams
			for y = 0, 2 do
				for x = 0, 2 - y do block(m, pile, V(2.9, 1.5, 2.2), C(x * 3.1 - (2 - y) * 1.55, 0.75 + y * 1.5, 0), P[if (x + y) % 2 == 0 then 6 else 5], P.fine) end
			end
			for k = 0, 3 do block(m, pile, V(0.7, 0.7, 9), C(6.4 + k % 2 * 0.9, 0.35 + math.floor(k / 2) * 0.75, 0), P[7], Enum.Material.Wood) end
		end
	end,
	walls = function(m, o)
		local function wall(cf: CFrame, length: number)
			if P.wall then P.wall(m, o, cf, length) return end
			block(m, o, V(length, 5, 1.2), cf * C(0, 2.5, 0), P[6], P.fine)
			block(m, o, V(length, 1.1, 1.7), cf * C(0, 0.55, 0), P[4])
			roof(m, o, V(length, 0.5, 1.8), cf * C(0, 5.2, 0))
			glow(block(m, o, V(length, 0.25, 1.35), cf * C(0, 3.7, 0), P[4]), 1)
		end
		wall(C(0, 0, BACK - 0.6), Plan.SIZE)
		for i = -1, 1, 2 do
			wall(C(i * (H - 0.6), 0, (BACK - H) / 2) * CFrame.Angles(0, math.pi / 2, 0), H + BACK)
			wall(C(i * 19.5, 0, 0.6 - H), 21)
			for _, z in if P.wall then {} else { -10, 10, 30 } do -- lamps
				block(m, o, V(2, 6.4, 2), C(i * (H - 0.6), 3.2, z), P[4])
				gem(m, o, 1.1, C(i * (H - 0.6), 7.2, z), 2)
			end
		end
	end,
	gate = function(m, o)
		if P.gate then P.gate(m, o) return end
		for i = -1, 1, 2 do
			drum(m, o, 14, 1.8, V(i * 8.2, 7, 0), P[6], P.fine)
			drum(m, o, 1.4, 2.8, V(i * 8.2, 0.7, 0), P[4])
			glow(drum(m, o, 0.4, 2.1, V(i * 8.2, 9.4, 0), P[4]), 1)
			roof(m, o, V(5, 1.1, 2.6), C(i * 10.6, 14.9, 0) * CFrame.Angles(0, 0, i * 0.16)) -- raised tips
		end
		roof(m, o, V(17, 1.1, 2.6), C(0, 14.5, 0))
		glow(block(m, o, V(17, 0.3, 2), C(0, 13.8, 0), P[4]), 1)
		block(m, o, V(18.5, 0.9, 1.2), C(0, 11, 0), P[5])
		light(float(gem(m, o, 1.5, C(0, 12.4, 0), 2), 1.5, 0), 16)
	end,
	towers = function(m, o) -- low ones at the entrance, high ones at the back: they hold the storeys that come later
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local t = C(i * (H - 2.5), 0, if j < 0 then 2.5 - H else BACK - 2.5)
				local top = if j < 0 then 11 else TALL
				if P.tower then P.tower(m, o * t, top, i) continue end
				block(m, o, V(6, top, 6), t * C(0, top / 2, 0), P[6], P.fine)
				block(m, o, V(6.8, 1.6, 6.8), t * C(0, 0.8, 0), P[4])
				for y = 8.6, top, 10 do glow(block(m, o, V(6.2, 0.35, 6.2), t * C(0, y, 0), P[4]), 1) end
				for k = 0, 1 do -- pagoda roofs
					roof(m, o, V(9 - k * 2.4, 0.7, 9 - k * 2.4), t * C(0, top + 0.3 + k * 3.1, 0))
					block(m, o, V(6.4 - k * 2, 0.8, 6.4 - k * 2), t * C(0, top + 1 + k * 3.1, 0), P[4])
					local w = 4.2 - k * 1.6
					glow(block(m, o, V(w, 1.7, w), t * C(0, top + 2.2 + k * 2.9, 0), P[4]), 1)
					for q = 0, 3 do block(m, o, V(0.45, 1.75, 0.45), t * CFrame.Angles(0, q * math.pi / 2, 0) * C(w / 2, top + 2.2 + k * 2.9, w / 2), P[4]) end
				end
				drum(m, o, 2.6, 0.4, t * V(0, top + 7, 0), P[6], P.fine)
				if P.crown then P.crown(m, o * t, top) end
			end
		end
	end,
	boost = function(m, o) -- arches that hurry the energy along the belt
		for _, x in { -19, 19 } do
			if P.booster then P.booster(m, o * C(x, 0, 0)) continue end
			for j = -1, 1, 2 do
				block(m, o, V(1, 4.6, 1), C(x, 2.3, j * 2.5), P[6], P.fine)
				glow(block(m, o, V(1.2, 0.35, 1.2), C(x, 3.5, j * 2.5), P[4]), 1)
				glow(block(m, o, V(2, 0.12, 0.4), C(x - math.sign(x) * 0.5, 0.28, j * 0.62) * CFrame.Angles(0, j * math.sign(x) * 0.7, 0), P[4]), 2) -- arrows on the belt
			end
			roof(m, o, V(1.8, 0.6, 6.8), C(x, 4.9, 0))
			float(gem(m, o, 0.95, C(x, 6.2, 0), 2), 2.6, 0.2)
		end
	end,
	heart = function(m, o)
		drum(m, o, 0.7, 9, V(0, 0.35, 0), P[4])
		glow(drum(m, o, 0.2, 8.2, V(0, 0.75, 0), P[4]), 1)
		drum(m, o, 0.8, 6, V(0, 1, 0), P[5])
		light(float(if P.jewel then P.jewel(m, o, C(0, 8, 0), 4.4) else jewel(gem(m, o, 3.4, C(0, 8, 0), 2)), 0.8, 0.4), 34)
		for i = 1, 8 do
			local spot = C(0, 8, 0) * CFrame.Angles(0, i * math.pi / 4, 0) * C(4.2, 0, 0)
			local shard = float(if P.jewel then P.jewel(m, o, spot, 1.3) else glow(block(m, o, V(0.7, 1.9, 0.7), spot, P[4]), 1), -1, 0.6)
			shard:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
	path = function(m, o) -- lanterns along the road to the arena
		for k = 0, 3 do
			for i = -1, 1, 2 do
				local at = C(i * 7, -0.5, -39 - k * 13)
				if P.lantern then
					local lamp = shine(P.lantern(m, o * at), 2)
					lamp.Size *= 0.7
					if k % 2 == 0 and i > 0 then light(lamp, 18) end
					continue
				end
				block(m, o, V(2.2, 0.8, 2.2), at * C(0, 0.4, 0), P[4])
				block(m, o, V(0.8, 5, 0.8), at * C(0, 3, 0), P[6], P.fine)
				local lamp = glow(block(m, o, V(1.7, 1.7, 1.7), at * C(0, 6, 0), P[4]), 2)
				roof(m, o, V(3, 0.5, 3), at * C(0, 7.1, 0))
				roof(m, o, V(1.5, 0.6, 1.5), at * C(0, 7.6, 0))
				if k % 2 == 0 and i > 0 then light(lamp, 18) end
			end
		end
	end,
	garden = function(m, o) -- trees that flower in the colour of the hero
		for i = -1, 1, 2 do
			for _, spot in { { 22, -38, 1 }, { 36, -16, 0.9 }, { 37, 10, 1.1 } } do
				local t, k = C(i * spot[1], -0.5, spot[2]) * CFrame.Angles(0, spot[2], 0), spot[3]
				if P.tree then P.tree(m, o * t, k, i) continue end
				drum(m, o, 1, 8 * k, t * V(0, 0.4, 0), P[4])
				block(m, o, V(1.5, 7, 1.5) * k, t * C(0.4, 3.6 * k, 0) * CFrame.Angles(0, 0, -0.14), P[7], Enum.Material.Wood)
				block(m, o, V(0.9, 5, 0.9) * k, t * C(-0.6 * k, 8 * k, 0) * CFrame.Angles(0, 0, 0.6), P[7], Enum.Material.Wood)
				block(m, o, V(0.9, 5, 0.9) * k, t * C(2.2 * k, 8.4 * k, 0.6) * CFrame.Angles(0.2, 0, -0.5), P[7], Enum.Material.Wood)
				for n, b in { { 0.6, 12.2, 0, 7.4 }, { -3.4, 10.4, 0.8, 5.8 }, { 4.2, 10.8, 0.4, 6 }, { 0.8, 10.6, -3.2, 5.2 }, { 0.2, 10.4, 3.4, 5.4 } } do
					local leaf = block(m, o, Vector3.one * b[4] * k, t * C(b[1] * k, b[2] * k, b[3] * k), P[4], Enum.Material.Grass)
					leaf.Shape = Enum.PartType.Ball
					leaf.CanCollide = false
					leaf:SetAttribute("Tone", 1 + n % 2)
				end
			end
		end
	end,
	bowls = function(m, o) -- two great fires in front of the gate
		for i = -1, 1, 2 do
			local at = C(i * 14, -0.5, 0)
			if P.fire then
				Kit.live = true
				light(P.fire(m, o * at), 22)
				Kit.live = false
				continue
			end
			block(m, o, V(4.6, 1.2, 4.6), at * C(0, 0.6, 0), P[4])
			drum(m, o, 4, 2, at * V(0, 3, 0), P[6], P.fine)
			drum(m, o, 1.4, 5.6, at * V(0, 5.6, 0), P[4], Enum.Material.Metal)
			glow(drum(m, o, 0.3, 5, at * V(0, 6.35, 0), P[4]), 1)
			for k = 0, 5 do
				local flame = float(shine(block(m, o, V(1.3, 3.4 - k % 2, 1.3), at * CFrame.Angles(0, k * math.pi / 3, 0) * C(1.1, 7.4 + k % 3 * 0.6, 0) * CFrame.Angles(0.3, 0, 0.5), P[4]), 1 + k % 2), 1.6, 0.5)
				flame:SetAttribute("Around", o * (at * V(0, 0, 0)))
				if k == 0 then light(flame, 22) end
			end
		end
	end,
	heal = function(m, o) -- a pool: whoever stands in it is healed (TycoonServer)
		drum(m, o, 0.5, 12, V(0, 0.25, 0), P[4])
		local water = shine(drum(m, o, 0.2, 10, V(0, 0.5, 0), P[4]), 1)
		water.Transparency = 0.35
		for q = 0, 5 do
			local a = q * math.pi / 3
			block(m, o, V(1.6, 1.4, 1.6), C(math.cos(a) * 5.6, 0.7, math.sin(a) * 5.6) * CFrame.Angles(0, -a, 0), P[5])
			float(gem(m, o, 0.7, C(math.cos(a) * 5.6, 2.4, math.sin(a) * 5.6), 2), 1.4, 0.3)
		end
		light(float(glow(block(m, o, V(3.4, 1.1, 1.1), C(0, 9, 0), P[4]), 2), 1, 0.4), 18) -- a cross above it
		float(glow(block(m, o, V(1.1, 3.4, 1.1), C(0, 9, 0), P[4]), 2), 1, 0.4)
	end,
	floor2 = function(m, o)
		local up = o * C(0, LEVEL, 0)
		slab(m, up, { -12, 12, 37, 44.2 }, P[7], Enum.Material.WoodPlanks)
		stairs(m, o, Plan.STAIRS[1])
		rail(m, up, V(-12.2, 0, 36.8), V(11.8, 0, 36.8))
		rail(m, up, V(-12.2, 0, 36.8), V(-12.2, 0, 44))
		rail(m, up, V(-12.2, 0, 44.3), V(11.8, 0, 44.3))
		for i = -1, 1, 2 do
			for _, spot in { { 13.5, -13 }, { 27.6, -13 }, { 27.6, 8.6 }, { 27.6, 28.6 } } do -- columns that carry it: only along the edge, the hall stays free
				if P.pillar then P.pillar(m, o, V(i * spot[1], 0, spot[2]), LEVEL - 1, 1.7) continue end
				drum(m, o, LEVEL - 1, 1.7, V(i * spot[1], LEVEL / 2 - 0.5, spot[2]), P[6], P.fine)
				block(m, o, V(2.6, 0.9, 2.6), C(i * spot[1], 0.45, spot[2]), P[4])
				glow(block(m, o, V(2.3, 0.4, 2.3), C(i * spot[1], LEVEL - 1.6, spot[2]), P[4]), 1)
			end
		end
		block(m, up, V(48, 0.2, 3.4), C(0, 0.1, Plan.BELT), P[4], Enum.Material.Metal) -- a second belt, its light falls down into the vault
		for i = -1, 1, 2 do glow(block(m, up, V(48, 0.16, 0.3), C(0, 0.16, Plan.BELT + i * 1.7), P[4]), 1) end
		local fall = glow(drum(m, o, LEVEL - 5, 1, V(0, LEVEL / 2 + 2.4, Plan.BELT), P[4]), 2)
		fall.Transparency, fall.CanCollide = 0.6, false
	end,
	rooms = function(m, o)
		open(m, o)
		block(m, o, V(9, 0.12, 24), C(0, 0.06, -1), P[4], Enum.Material.Fabric) -- carpet
		for i = -1, 1, 2 do glow(block(m, o, V(0.3, 0.14, 24), C(i * 4.7, 0.07, -1), P[4]), 1) end
	end,
	rooms3 = function(m, o) -- the same with coloured glass between the columns
		open(m, o)
		for i = -1, 1, 2 do
			for n, z in { -5.6, 8, 22 } do
				for k = 0, 2 do
					local pane = glow(block(m, o, V(0.2, 8 - k * 2.2, 3.4 - k * 0.8), C(i * (H - 1.9), 8.6 + k * 0.5, z + (k - 1) * 3.7), P[4]), 1 + (n + k) % 2)
					pane.Transparency, pane.CanCollide = 0.5, false
				end
				block(m, o, V(0.4, 0.4, 11.4), C(i * (H - 1.9), 4.2, z), P[6], P.fine)
			end
		end
	end,
	hall = function(m, o) -- ten stones, one for each element: TycoonServer lights those the owner has
		for n = 1, Heroes.ELEMENTS do
			local kind = Heroes.order[n]
			local i = if n % 2 == 1 then -1 else 1
			local at = C(i * 22, 0, -10 + (n - 1) // 2 * 4.4)
			if P.plinth then
				P.plinth(m, o * at)
			else
				block(m, o, V(3.2, 1, 3.2), at * C(0, 0.5, 0), P[4])
				block(m, o, V(2, 4.2, 2), at * C(0, 3, 0), P[5])
			end
			for _, piece in if P.plinth then { { V(2.2, 0.2, 2.2), C(0, 4.72, 0) } } else { { V(2.3, 0.35, 2.3), C(0, 2, 0) }, { V(2.3, 0.35, 2.3), C(0, 4.2, 0) } } do
				block(m, o, piece[1], at * piece[2], P[4]):SetAttribute("Element", kind)
			end
			local stone = float(block(m, o, Vector3.one * 1.5, at * C(0, 6.8, 0) * Kit.DIAMOND, P[4]), 1.2, 0.3)
			stone.Name = "Stone"
			stone:SetAttribute("Element", kind)
		end
	end,
	banners = function(m, o) -- hang from the balcony into the yard
		for _, x in { -22, -13.5, 13.5, 22 } do
			local at = C(x, 0, FRONT - 1.4)
			if P.banner then P.banner(m, o * at * C(0, 1.6, -0.6)) continue end
			block(m, o, V(5, 0.5, 0.5), at * C(0, 3.4, 0), P[6], Enum.Material.Metal)
			roof(m, o, V(4.2, 9, 0.2), at * C(0, -1.2, 0)).Material = Enum.Material.Fabric
			for i = -1, 1, 2 do
				roof(m, o, V(1.5, 1.5, 0.2), at * C(i * 1.05, -5.7, 0) * CFrame.Angles(0, 0, math.pi / 4)).Material = Enum.Material.Fabric
				glow(block(m, o, V(0.2, 9, 0.26), at * C(i * 1.8, -1.2, 0), P[4]), 1)
			end
			glow(block(m, o, V(1.7, 1.7, 0.3), at * C(0, -0.4, 0) * CFrame.Angles(0, 0, math.pi / 4), P[4]), 2)
			block(m, o, V(1, 1, 0.36), at * C(0, -0.4, 0) * CFrame.Angles(0, 0, math.pi / 4), P[4])
		end
	end,
	throne = function(m, o) -- looks at the hall
		if P.throne then
			P.throne(m, o)
			light(float(P.jewel(m, o, C(0, 12.4, 1.8), 1.5), 1, 0.2), 16)
			return
		end
		for k = 0, 2 do block(m, o, V(10 - k * 2, 0.5, 7.5 - k * 1.5), C(0, 0.25 + k * 0.5, -k * 0.4), if k % 2 == 0 then P[4] else P[5]) end
		block(m, o, V(4, 1.2, 3), C(0, 2.1, -1), P[4])
		roof(m, o, V(3.4, 0.4, 2.6), C(0, 2.8, -0.9))
		block(m, o, V(4, 7, 0.9), C(0, 5, -2.4) * CFrame.Angles(-0.08, 0, 0), P[4])
		roof(m, o, V(3, 5.4, 0.3), C(0, 5, -1.9) * CFrame.Angles(-0.08, 0, 0))
		for i = -1, 1, 2 do
			block(m, o, V(0.9, 2.2, 3), C(i * 2.3, 2.9, -1), P[6], P.fine)
			gem(m, o, 0.8, C(i * 2.3, 4.5, 0.2), 2)
			for k = 0, 3 do glow(block(m, o, V(0.35, 3.4 - k * 0.5, 0.3), C(i * (0.6 + k * 0.8), 9 - k * 0.8, -2.8) * CFrame.Angles(0, 0, i * (-0.12 - k * 0.24)), P[4]), 1) end -- rays behind it
		end
		light(float(gem(m, o, 1.3, C(0, 9.2, -2.2), 2), 1, 0.2), 16)
	end,
	suit = function(m, o) -- an arch with a mirror: whoever steps in front of it puts his costume on or takes it off (TycoonServer)
		drum(m, o, 0.4, 6.4, V(0, 0.2, 0), P[4])
		glow(drum(m, o, 0.2, 5.4, V(0, 0.38, 0), P[4]), 1)
		drum(m, o, 0.2, 4.6, V(0, 0.42, 0), P[5])
		for i = -1, 1, 2 do
			block(m, o, V(0.8, 7.6, 0.8), C(i * 2.5, 4, -2.6), P[6], P.fine)
			gem(m, o, 0.7, C(i * 2.5, 8.3, -2.6), 2)
			roof(m, o, V(3, 0.5, 1.1), C(i * 1.25, 8.2, -2.6) * CFrame.Angles(0, 0, i * -0.35))
		end
		local mirror = glow(block(m, o, V(4.2, 7, 0.2), C(0, 4, -2.7), P[4]), 2)
		mirror.Transparency = 0.45
		block(m, o, V(4.6, 0.4, 0.6), C(0, 7.5, -2.6), P[4])
		light(float(gem(m, o, 1.1, C(0, 9.9, -2.6), 2), 1, 0.2), 12)
	end,
	roof = function(m, o) -- the third floor: it was the roof before the house grew, the saves know it by this name
		local up = o * C(0, LEVEL, 0)
		slab(m, up, { -12, 12, 29.2, 36.4 }, P[7], Enum.Material.WoodPlanks)
		stairs(m, o, Plan.STAIRS[2])
		for _, z in { 29, 36.6 } do rail(m, up, V(-11.8, 0, z), V(12.2, 0, z)) end
		rail(m, up, V(12.2, 0, 29), V(12.2, 0, 36.6))
	end,
	sky = function(m, o)
		local up = o * C(0, LEVEL, 0)
		slab(m, up, { -12, 12, 37, 44.2 }, P[5], P.fine)
		stairs(m, o, Plan.STAIRS[3])
		rail(m, up, V(-12.2, 0, 36.8), V(11.8, 0, 36.8))
		rail(m, up, V(-12.2, 0, 36.8), V(-12.2, 0, 44))
		local x, z1 = H - 1.8, BACK - 1.8
		for i = -1, 1, 2 do
			rail(m, up, V(i * x, 0, FRONT + 0.6), V(i * x, 0, z1 - 4))
			rail(m, up, V(i * x, 0, FRONT + 0.6), V(i * 5, 0, FRONT + 0.6)) -- open in the middle: from there one jumps
			if P.lantern then
				P.lantern(m, up * C(i * x, 0, FRONT + 0.6))
				P.lantern(m, up * C(i * x, 0, 14))
				continue
			end
			for _, z in { FRONT + 0.6, 14 } do gem(m, up, 1.3, C(i * x, 4.6, z), 2) end
		end
		rail(m, up, V(5 - H, 0, z1), V(H - 5, 0, z1))
	end,
	portal = function(m, o) -- a ring on every storey (TycoonServer moves whoever stands in it)
		for k = 0, #Plan.STAIRS do
			local at = o * C(0, k * LEVEL, 0)
			drum(m, at, 0.4, 9, V(0, 0.2, 0), P[4])
			glow(drum(m, at, 0.2, 7.4, V(0, 0.38, 0), P[4]), 1)
			for i = 0, 15 do
				local a = i * math.pi / 8
				glow(block(m, at, V(0.7, 1.75, 0.7), C(math.cos(a) * 4, 5 + math.sin(a) * 4, 3) * CFrame.Angles(0, 0, a), P[4]), 1 + i % 2).CanCollide = false
			end
			local veil = glow(drum(m, at, 0.1, 7.4, V(0, 0, 0), P[4]), 2)
			veil.CFrame = at * C(0, 5, 3) * CFrame.Angles(0, math.pi / 2, 0)
			veil.Transparency, veil.CanCollide = 0.6, false
		end
	end,
	launch = function(m, o) -- a pad that throws him to the arena (TycoonClient)
		drum(m, o, 0.5, 8, V(0, 0.25, 0), P[4])
		glow(drum(m, o, 0.2, 7, V(0, 0.47, 0), P[4]), 1)
		drum(m, o, 0.2, 5.4, V(0, 0.52, 0), P[4])
		for k = 0, 2 do
			for i = -1, 1, 2 do glow(block(m, o, V(2.4, 0.2, 0.7), C(i * 0.8, 0.6, 1.5 - k * 1.5) * CFrame.Angles(0, i * -0.75, 0), P[4]), 2) end -- arrows forward
		end
		for i = -1, 1, 2 do
			block(m, o, V(1, 3.6, 1), C(i * 4.4, 1.8, -1.5), P[6], P.fine)
			float(gem(m, o, 1, C(i * 4.4, 4.6, -1.5), 2), 2.4, 0.3)
		end
	end,
	pagoda = function(m, o)
		if P.top then light(shine(P.top(m, o * CFrame.Angles(0, math.pi, 0)), 2), 30) return end -- its front looks at the arena
		block(m, o, V(26, 0.5, 21), C(0, 0.25, 0), P[4])
		block(m, o, V(24.5, 0.3, 19.5), C(0, 0.6, 0), P[7], Enum.Material.WoodPlanks)
		for i = -1, 1, 2 do
			for _, z in { -8.6, 0, 8.6 } do
				drum(m, o, 9, 1.4, V(i * 11, 5, z), P[6], P.fine)
				glow(block(m, o, V(2, 0.35, 2), C(i * 11, 8.6, z), P[4]), 1)
			end
		end
		block(m, o, V(25, 0.8, 20), C(0, 9.7, 0), P[4])
		curved(m, o, 34, 28, 9.8)
		for q = 0, 3 do -- lit windows of the upper part
			glow(block(m, o, V(if q % 2 == 0 then 12 else 9.6, 3.4, 0.4), CFrame.Angles(0, q * math.pi / 2, 0) * C(0, 13.6, if q % 2 == 0 then 4.8 else 6), P[4]), 1)
			for k = -2, 2 do block(m, o, V(0.5, 3.6, 0.6), CFrame.Angles(0, q * math.pi / 2, 0) * C(k * (if q % 2 == 0 then 3 else 2.4), 13.6, if q % 2 == 0 then 4.9 else 6.1), P[4]) end
		end
		block(m, o, V(11.8, 4, 9.4), C(0, 13.6, 0), P[4])
		curved(m, o, 21, 17, 15.6)
		block(m, o, V(6, 3, 5), C(0, 19, 0), P[4])
		curved(m, o, 12, 10, 20.4)
		drum(m, o, 6, 0.7, V(0, 25, 0), P[6], P.fine)
		light(glow(block(m, o, V(4, 0.4, 4), C(0, 9.1, 0), P[4]), 2), 26)
		if P.extra then P.extra(m, o) end
	end,
	statues = function(m, o) -- two stone warriors with the crystal of the element
		for i = -1, 1, 2 do
			local at = o * C(i * 17, -0.5, 0) * CFrame.Angles(0, i * 0.35, 0)
			if P.statue then P.statue(m, at * C(0, 2.4, 0)) continue end
			block(m, at, V(7, 1.4, 7), C(0, 0.7, 0), P[4])
			glow(block(m, at, V(6.2, 0.3, 6.2), C(0, 1.5, 0), P[4]), 1)
			block(m, at, V(5.6, 1.2, 5.6), C(0, 2.1, 0), P[5])
			for k = -1, 1, 2 do
				block(m, at, V(1.7, 5, 1.9), C(k * 1.1, 5.1, 0), P[6], P.fine)
				block(m, at, V(1.4, 4.6, 1.5), C(k * 2.9, 9.8, -0.5) * CFrame.Angles(-0.35, 0, k * 0.12), P[6], P.fine)
				roof(m, at, V(2.4, 1.2, 2.6), C(k * 2.8, 12.6, 0) * CFrame.Angles(0, 0, k * -0.25))
			end
			block(m, at, V(4, 5, 2.3), C(0, 10, 0), P[6], P.fine)
			roof(m, at, V(4.6, 6.5, 0.4), C(0, 8.8, 1.5) * CFrame.Angles(-0.12, 0, 0))
			block(m, at, V(2.1, 2.2, 2.1), C(0, 13.8, 0), P[6], P.fine)
			glow(block(m, at, V(1.5, 0.35, 0.2), C(0, 13.9, -1.05), P[4]), 2)
			block(m, at, V(0.9, 9, 0.9), C(0, 6.4, -2.6), P[4]) -- the sword he leans on
			block(m, at, V(3.4, 0.6, 0.9), C(0, 8.6, -2.6), P[4])
			light(float(gem(m, at, 1.5, C(0, 11.8, -2.6), 2), 1.2, 0.2), 14)
		end
	end,
	arches = function(m, o) -- over the road, between the lanterns
		for k = 0, 2 do
			local at = o * C(0, -0.5, -45.5 - k * 13)
			if P.arch then P.arch(m, at) continue end
			for i = -1, 1, 2 do
				block(m, at, V(2.2, 13, 2.2), C(i * 9.6, 6.5, 0), P[6], P.fine)
				block(m, at, V(3, 1.2, 3), C(i * 9.6, 0.6, 0), P[4])
				glow(block(m, at, V(2.4, 0.35, 2.4), C(i * 9.6, 10.4, 0), P[4]), 1)
				roof(m, at, V(7, 0.9, 2.8), C(i * 7.6, 14.6, 0) * CFrame.Angles(0, 0, i * -0.42))
			end
			roof(m, at, V(9.4, 0.9, 2.8), C(0, 16, 0))
			glow(block(m, at, V(17.6, 0.35, 0.6), C(0, 12.4, 0), P[4]), 1).CanCollide = false
			float(gem(m, at, 1.3, C(0, 14, 0), 2), 1.4, 0.2)
		end
	end,
	dojo = function(m, o) -- a floor to train on; CombatServer puts a dummy into its middle
		block(m, o, V(15, 0.5, 15), C(0, -0.25, 0), P[4])
		block(m, o, V(13.6, 0.1, 13.6), C(0, 0.05, 0), P[7], Enum.Material.WoodPlanks)
		glow(drum(m, o, 0.06, 9, V(0, 0.12, 0), P[4]), 1)
		drum(m, o, 0.08, 8.3, V(0, 0.13, 0), P[7], Enum.Material.WoodPlanks)
		for i = -1, 1, 2 do
			block(m, o, V(1.1, 9, 1.1), C(i * 6.6, 4.3, -6.6), P[6], P.fine)
			gem(m, o, 0.9, C(i * 6.6, 9.6, -6.6), 2)
			roof(m, o, V(3, 6, 0.2), C(i * 4.4, 5.2, -6.7)).Material = Enum.Material.Fabric
		end
		block(m, o, V(14.4, 0.8, 1), C(0, 8.4, -6.6), P[4])
		for k = -1, 1 do -- blades on a rack
			block(m, o, V(0.4, 4.6, 0.2), C(k * 1.1, 3, -6.5) * CFrame.Angles(0, 0, k * 0.16), P[6], Enum.Material.Metal)
			glow(block(m, o, V(1.1, 0.3, 0.4), C(k * 1.1, 1.6, -6.5), P[4]), 2)
		end
	end,
	pond = function(m, o)
		drum(m, o, 0.9, 15, V(0, 0, 0), P[4])
		local water = glow(drum(m, o, 0.2, 13, V(0, 0.45, 0), P[4]), 1)
		water.Transparency = 0.35
		for k = 0, 8 do
			local a = k * 2 * math.pi / 9
			block(m, o, V(2.4, 1.6 + k % 3 * 0.5, 2), C(math.cos(a) * 7.2, 0.4, math.sin(a) * 7.2) * CFrame.Angles(0.1, -a, 0.12), P[5])
		end
		for k = 0, 2 do drum(m, o, 1.6, 4.6 - k * 1.3, V(0, 1.2 + k * 1.6, 0), if k == 1 then P[4] else P[6], P.fine) end
		light(float(gem(m, o, 2.4, C(0, 7.8, 0), 2), 1, 0.4), 22)
		for i = 1, 5 do float(gem(m, o, 0.8, C(0, 5.4, 0) * CFrame.Angles(0, i * 1.2566, 0) * C(4.2, 0, 0), 1), -1.2, 0.4):SetAttribute("Around", o * V(0, 0, 0)) end
	end,
	beacons = function(m, o) -- great fires over the four towers
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local at = C(i * (H - 2.5), (if j < 0 then 11 else TALL) + (if P.beacon then P.beacon[if j < 0 then 1 else 2] else 13), if j < 0 then 2.5 - H else BACK - 2.5)
				local fire = float(if P.jewel then P.jewel(m, o, at, if j < 0 then 2.4 else 3.4) else jewel(gem(m, o, if j < 0 then 1.8 else 2.8, at, 2)), 0.9, 0.5)
				if j > 0 then light(fire, 30) end
			end
		end
	end,
	lamps = function(m, o) -- they hang from the ceiling
		for _, at in { { 0, 4 }, { -14, 10 }, { 14, 10 } } do
			local c = C(at[1], LEVEL - 4.2, at[2])
			if P.chandelier then light(P.chandelier(m, o * c), 24, 0.5) continue end
			block(m, o, V(0.3, 3.4, 0.3), c * C(0, 1.6, 0), P[4], Enum.Material.Metal).CanCollide = false
			for k = 0, 7 do
				local a = k * math.pi / 4
				block(m, o, V(0.4, 0.4, 2.3), c * CFrame.Angles(0, a, 0) * C(2.7, 0, 0), P[6], P.fine).CanCollide = false
				if k % 2 == 0 then
					local bulb = shine(block(m, o, Vector3.one * 0.7, c * CFrame.Angles(0, a, 0) * C(2.8, 0.6, 0), LAMP), 2)
					bulb.Color, bulb.Shape, bulb.CanCollide = LAMP, Enum.PartType.Ball, false
				end
			end
			light(float(gem(m, o, 1.5, c * C(0, -0.6, 0), 2), 1, 0), 24, 0.5)
		end
	end,
	library = function(m, o) -- shelves along the wall
		for k = -1, 1 do
			local at = C(0, 0, k * 6.4)
			block(m, o, V(2, 9, 6), at * C(-0.6, 4.5, 0), P[7], Enum.Material.Wood)
			block(m, o, V(2.8, 0.6, 6.5), at * C(-0.4, 9.2, 0), P[4])
			for row = 0, 2 do
				block(m, o, V(2.4, 0.3, 5.6), at * C(-0.3, 1.4 + row * 2.6, 0), P[4])
				for n = -2, 2 do
					local book = block(m, o, V(0.9, 1.5 + (n + row + k) % 3 * 0.3, 0.85), at * C(0.5, 2.4 + row * 2.6, n * 1.05), P[if (n + row) % 2 == 0 then 3 else 6])
					if (n * 2 + row + k) % 5 == 0 then glow(book, 2) end
				end
			end
		end
		local page = float(glow(block(m, o, V(1.6, 0.2, 2.2), C(3, 5, 0), P[4]), 2), 0.8, 0.4) -- an open book in the air
		light(page, 12)
	end,
	trove = function(m, o) -- heaps of gold between two chests
		local GOLD = Color3.fromRGB(240, 180, 50)
		block(m, o, V(11, 0.5, 8), C(0, 0.25, 0), P[4])
		for i, b in { { 0, 1.4, 6.4 }, { 2.6, 0.7, 4.4 }, { -2.8, 0.8, 4.6 }, { 0.6, 0.4, 5.4 } } do
			local heap = block(m, o, V(b[3], b[3] * 0.62, b[3]), C(b[1], b[2] * 0.5 + 0.4, if i == 4 then -2 else 0.8), GOLD, Enum.Material.Metal)
			heap.Shape = Enum.PartType.Ball
			heap.Size = Vector3.one * b[3] * 0.72
		end
		for i = -1, 1, 2 do
			local at = C(i * 4, 0.5, -2.2) * CFrame.Angles(0, i * -0.3, 0)
			block(m, o, V(3, 1.6, 2), at * C(0, 0.8, 0), P[7], Enum.Material.Wood)
			block(m, o, V(3.1, 0.7, 2.1), at * C(0, 2.3, 1) * CFrame.Angles(0.9, 0, 0), P[7], Enum.Material.Wood)
			glow(block(m, o, V(2.6, 0.3, 1.6), at * C(0, 1.65, 0), P[4]), 2)
			block(m, o, V(0.6, 0.8, 0.2), at * C(0, 1.2, -1.05), GOLD, Enum.Material.Metal)
		end
		light(float(gem(m, o, 1.6, C(0, 6.4, 0.6), 2), 1.4, 0.3), 16)
	end,
	forge = function(m, o)
		drum(m, o, 0.6, 10, V(0, 0.3, 0), P[4])
		block(m, o, V(4.6, 3.6, 3.4), C(0, 2.4, 2.8), P[5])
		glow(block(m, o, V(2.8, 1.8, 0.4), C(0, 2.2, 1.05), P[4]), 2)
		block(m, o, V(3, 6, 2.4), C(0, 7, 3), P[4])
		light(glow(block(m, o, V(2.2, 0.3, 1.6), C(0, 10.1, 3), P[4]), 1), 16)
		block(m, o, V(1.4, 1.4, 1.2), C(0, 1.3, -1.6), P[4], Enum.Material.Metal) -- anvil
		block(m, o, V(3, 0.8, 1.5), C(0, 2.3, -1.6), P[6], Enum.Material.Metal)
		glow(block(m, o, V(2.4, 0.14, 0.4), C(0, 2.78, -1.6) * CFrame.Angles(0, 0.3, 0), P[4]), 2)
		for k = 1, 3 do float(glow(block(m, o, V(0.35, 2.6, 0.35), C(0, 5, -1.6) * CFrame.Angles(0, k * 2.09, 0) * C(1.5, 0, 0), P[4]), 1), 1.8, 0.3):SetAttribute("Around", o * V(0, 0, -1.6)) end
	end,
	globe = function(m, o) -- a world with its rings
		drum(m, o, 0.6, 9, V(0, 0.3, 0), P[4])
		drum(m, o, 2.4, 2, V(0, 1.6, 0), P[6], P.fine)
		local world = float(block(m, o, Vector3.one * 4.6, C(0, 6.6, 0), P[3]), 0.4, 0)
		world.Shape = Enum.PartType.Ball
		ring(m, o, C(0, 6.6, 0) * CFrame.Angles(0.4, 0, 0.3), 3.5, 12, 0.35, 2, 0.8)
		ring(m, o, C(0, 6.6, 0) * CFrame.Angles(-0.7, 0, -0.3), 4.4, 14, 0.3, 1, -0.6)
		light(float(gem(m, o, 0.9, C(0, 11.4, 0), 2), 1, 0.2), 14)
	end,
	pets = function(m, o) -- little spirits circle over their nest
		drum(m, o, 0.6, 9, V(0, 0.3, 0), P[4])
		drum(m, o, 1.2, 5, V(0, 1.1, 0), P[7], Enum.Material.Wood)
		glow(drum(m, o, 0.3, 3.8, V(0, 1.75, 0), P[4]), 1)
		for i = 0, 2 do
			local way = CFrame.Angles(0, i * 2.094, 0)
			local at = way * C(2.9, 4.2 + i * 1.1, 0)
			local function piece(size: Vector3, cf: CFrame, tone: number, round: boolean?)
				local p = float(glow(block(m, o, size, at * cf, P[4]), tone), 1.1, 0.35)
				p:SetAttribute("Around", o * V(0, 0, 0))
				if round then p.Shape = Enum.PartType.Ball end
			end
			piece(Vector3.one * 1.7, CFrame.identity, 1, true)
			for k = -1, 1, 2 do
				piece(V(0.4, 0.9, 0.4), C(k * 0.5, 1, 0) * CFrame.Angles(0, 0, k * -0.3), 2)
				piece(V(1.3, 0.15, 0.8), C(k * 1.2, 0.1, 0.2) * CFrame.Angles(0, 0, k * 0.4), 2)
			end
			piece(V(0.5, 0.5, 1.6), C(0, -0.2, 1.3) * CFrame.Angles(-0.4, 0, 0), 2)
		end
		light(glow(block(m, o, V(1.4, 1.4, 1.4), C(0, 2.4, 0) * Kit.DIAMOND, P[4]), 2), 14)
	end,
	flags = function(m, o) -- great flags on both sides of the roof
		for i = -1, 1, 2 do
			for _, z in { FRONT + 4, 30 } do
				local at = C(i * (H - 1), 0, z)
				block(m, o, V(0.8, 22, 0.8), at * C(0, 11, 0), P[6], Enum.Material.Metal)
				if P.banner then
					P.banner(m, o * at * C(0, 20.6, 3.2) * CFrame.Angles(0, math.pi / 2, 0))
					continue
				end
				for k = 0, 3 do
					local cloth = roof(m, o, V(0.2, 6.4 - k * 0.7, 3.1), at * C(k % 2 * 0.5 * i, 18 - k * 0.35, 1.9 + k * 2.9) * CFrame.Angles(0, (k % 2 * 2 - 1) * 0.24, 0))
					cloth.Material, cloth.CanCollide = Enum.Material.Fabric, false
				end
				glow(block(m, o, V(0.3, 2.2, 2.2), at * C(0.25 * i, 17.8, 3.4) * CFrame.Angles(math.pi / 4, 0, 0), P[4]), 2).CanCollide = false
				gem(m, o, 1.4, at * C(0, 23, 0), 2)
			end
		end
	end,
	terrace = function(m, o) -- trees on the roof
		for i, spot in { { 24, 38, 0.7 }, { 24, 24, 0.75 }, { -24, 24, 0.7 }, { -24, -9, 0.6 } } do
			local at = o * C(spot[1], 0, spot[2])
			drum(m, at, 1, 5, V(0, 0.5, 0), P[4])
			if P.tree then P.tree(m, at * C(0, 0.9, 0) * CFrame.Angles(0, i, 0), spot[3] * 0.7, if i % 2 == 0 then 1 else -1) end
		end
	end,
	halo = function(m, o) -- two great rings turn round the building on the roof
		ring(m, o, C(0, 17, 0) * CFrame.Angles(0.14, 0, 0.1), 21, 28, 1.1, 1, 0.35)
		ring(m, o, C(0, 21, 0) * CFrame.Angles(-0.12, 0, -0.1), 17.5, 24, 0.7, 2, -0.5)
	end,
	beam = function(m, o)
		for k, wide in { 1.4, 3.6 } do
			local ray = shine(drum(m, o, 170, wide, V(0, 28 + 85, 0), P[4]), 3 - k)
			ray.Transparency, ray.CanCollide = if k == 1 then 0.25 else 0.75, false
		end
		ring(m, o, C(0, 27.5, 0), 3.4, 8, 0.5, 2, 1.8)
	end,
	vault = function(m, o) P.vault(m, o) end, -- only of modelled bases; the others keep the one of TycoonServer
	core = function(m, o) -- hangs over the pagoda, the whole map sees it
		light(float(if P.jewel then P.jewel(m, o, C(0, 37, 0), 7.5) else jewel(gem(m, o, 5.5, C(0, 37, 0), 2)), 0.7, 0.5), 50)
		ring(m, o, C(0, 37, 0) * CFrame.Angles(0.4, 0, 0.2), 8, 14, 0.9, 1, 0.9)
		ring(m, o, C(0, 37, 0) * CFrame.Angles(-0.5, 0, 0.4), 11, 18, 0.7, 2, -0.6)
		for i = 1, 6 do
			local spot = C(0, 37, 0) * CFrame.Angles(0, i * math.pi / 3, 0) * C(14.5, 0, 0)
			local shard = float(if P.jewel then P.jewel(m, o, spot, 2.4) else glow(block(m, o, V(1.1, 3.4, 1.1), spot, P[4]), 1), 0.4, 1)
			shard:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
}
for i = 1, 12 do SHAPES["gen" .. i] = function(m, o) generator(m, o, i) end end
for kind in EMBLEM do SHAPES[kind] = function(m, o) shrine(m, o, kind) end end

local Shapes = { styles = Styles, list = SHAPES }
local THINGS = { heal = true, heart = true, suit = true, launch = true, throne = true, library = true, trove = true, forge = true, globe = true, pets = true, vault = true } -- they stand in a room; the rest is the house itself
local LOUD = { heart = true, heal = true, pond = true, portal = true, beam = true, halo = true, core = true, launch = true, suit = true } -- here the bright colour is what one looks for; everywhere else it would only be trimmings (Kit.glow, `trim`)
function Shapes.build(kind: string?, id: string, m: Instance, o: CFrame) -- one thing in the style of an element
	Kit.use(Styles[kind])
	Kit.loud = LOUD[id] or EMBLEM[id] ~= nil
	SHAPES[id](m, CFrame.identity)
	Kit.loud = false
	Kit.use(nil)
	m:SetAttribute("Middle", o.Position)
	local grow = if THINGS[id] or EMBLEM[id] or string.match(id, "^gen%d") then Data.THING else Data.GROW
	for _, p in m:GetDescendants() do
		if p:IsA("PointLight") then p.Range = math.min(p.Range * grow, 60) end
		if p:IsA("ParticleEmitter") then p.Speed = NumberRange.new(p.Speed.Min * grow, p.Speed.Max * grow) end
		if not p:IsA("BasePart") then continue end
		local cf, around = p.CFrame, p:GetAttribute("Around")
		p.Size *= grow
		p.CFrame = o * (cf.Rotation + cf.Position * grow)
		if around then p:SetAttribute("Around", o * (around * grow)) end
	end
end
return Shapes
