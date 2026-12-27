-- Ten elements, ten bases: colours, materials and the buildings that give each its own look. Places, floors, stairs and pads are the same for all (BaseShapes).
-- Of each style: [1]..[7] colours as in BaseKit, gem, rough / fine materials, square columns, and
--   tower(m, t, top, side)  a corner tower, `t` its middle on the ground, the walls carry the storeys up to the height `top`
--   bay(m, o, w, i)         what hangs from the edge of a floor over an opening `w` wide, -z is outside
--   gate(m, o)              frees 7 studs to both sides and 9 upwards
--   tree(m, t, k, side), lantern(m, t): the lamp of it, fire(m, t): what shines, top(m, o): the building on the roof, at most 26 x 21 at the ground and 27 high; gives back what shines
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local put, rod, ball, horn, cone, gem, float, around, each = Kit.put, Kit.rod, Kit.ball, Kit.horn, Kit.cone, Kit.gem, Kit.float, Kit.around, Kit.each
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
local PI = math.pi
local Styles: { [string]: { [any]: any } } = {}

local function shaft(m: Instance, t: CFrame, top: number, wide: number, round: boolean?) -- the plain lower part of a tower
	if round then
		rod(m, t, top, wide, V(0, top / 2, 0), 6)
		rod(m, t, 1.6, wide + 1.2, V(0, 0.8, 0), 4)
	else
		put(m, t, V(wide, top, wide), C(0, top / 2, 0), 6)
		put(m, t, V(wide + 0.9, 1.6, wide + 0.9), C(0, 0.8, 0), 4)
	end
end
local function floor(m: Instance, o: CFrame) -- what the building on the roof stands on
	put(m, o, V(26, 0.5, 21), C(0, 0.25, 0), 4)
	put(m, o, V(24.5, 0.3, 19.5), C(0, 0.6, 0), 5)
end

-- FIRE: a black fortress with horns, on its roof a volcano ------------------------------------------------------------
Styles.dragon = {
	rgb(206, 104, 44), rgb(255, 150, 46), rgb(176, 48, 38), rgb(66, 52, 54), rgb(140, 118, 108), rgb(200, 176, 156), rgb(146, 94, 62),
	rough = M.Basalt, fine = M.Slate, square = true,
	bay = function(m, o, w) -- fangs of stone, horns above them
		put(m, o, V(w, 0.5, 0.5), C(0, -0.4, 0), 1)
		for k = -2, 2 do cone(m, o, V(k * w / 5, -0.6, 0) - V(0, 2.6 + math.abs(k) * 0.4, 0), 2.6 + math.abs(k) * 0.4, 0.3, 1.5, 2, 4) end
		horn(m, o, V(0, 0.4, 0), V(0, 0.8, -4), V(0, 5, -4.6), 3, 1.7, 0.5, 4)
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 6)
		for y = 6, top - 2, 8 do -- cracks full of lava
			for q = 0, 3 do
				put(m, t, V(0.35, 3.4, 0.2), A(0, q * PI / 2, 0) * C(-0.8, y, 3.05) * A(0, 0, 0.4), 1)
				put(m, t, V(0.35, 2.6, 0.2), A(0, q * PI / 2, 0) * C(0.4, y + 2, 3.05) * A(0, 0, -0.6), 2)
			end
		end
		put(m, t, V(8, 1.4, 8), C(0, top + 0.5, 0), 3)
		put(m, t, V(6.4, 0.5, 6.4), C(0, top + 1.3, 0), 1)
		each(4, function(way) horn(m, t * way * A(0, PI / 4, 0), V(4.2, top + 0.6, 0), V(7, top + 3.5, 0), V(4.4, top + 8, 0), 4, 1.7, 0.5, 4) end)
		cone(m, t, V(0, top + 1.2, 0), 5, 3.6, 0.8, 3, 2, false, 0.5)
	end,
	gate = function(m, o)
		for i = -1, 1, 2 do
			put(m, o, V(4.4, 3, 4.4), C(i * 9.6, 1.5, 0), 4)
			horn(m, o, V(i * 9.6, 2, 0), V(i * 15, 13, 0), V(i * 2, 17.5, 0), 8, 3.4, 0.9, 5)
			horn(m, o, V(i * 9.3, 2, -1.5), V(i * 14.4, 12.6, -1.5), V(i * 3, 17, -0.6), 7, 0.6, 0.3, 1)
			for k = 0, 2 do horn(m, o, V(i * (12 - k), 6 + k * 3.4, 0), V(i * (15 - k), 7 + k * 3.6, 0), V(i * (15.6 - k), 9.4 + k * 3.6, 0), 2, 1.1, 0.4, 3) end
		end
		Kit.light(float(gem(m, o, 2.2, C(0, 15, 0), 2), 1.5, 0.3), 16)
	end,
	tree = function(m, t, k, side) -- a maple in autumn
		rod(m, t, 0.8, 7 * k, V(0, 0.4, 0), 4)
		horn(m, t, V(0, 0, 0), V(side, 5, 0) * k, V(0, 8, 0) * k, 3, 1.6, 0.9, 7)
		each(5, function(way, i)
			horn(m, t * way, V(0, 6 + i % 2, 0) * k, V(2.6, 7.4, 0) * k, V(3.6, 10.6 + i % 3, 0) * k, 3, 0.7, 0.3, 7)
			ball(m, t * way, (5.4 + i % 2) * k, V(3.4, 11.4 + i % 3 * 0.8, 0) * k, if i % 2 == 0 then 1 else 3, M.Grass).CanCollide = false
		end)
	end,
	lantern = function(m, t)
		put(m, t, V(2.2, 1, 2.2), C(0, 0.5, 0), 4)
		horn(m, t, V(0, 0.5, 0), V(1.6, 3.5, 0), V(0, 6, 0), 3, 1, 0.5, 5)
		return ball(m, t, 1.9, V(0, 6.8, 0), 2)
	end,
	fire = function(m, t)
		cone(m, t, V(0, 0, 0), 3.4, 5, 2.6, 2, 4)
		rod(m, t, 1.6, 6, V(0, 4.2, 0), 5)
		each(6, function(way, i)
			horn(m, t * way, V(2.8, 4, 0), V(4.2, 5.6, 0), V(3.4, 7.6, 0), 2, 0.9, 0.4, if i % 2 == 0 then 3 else 4)
		end)
		local bed = put(m, t, V(4, 0.4, 4), C(0, 5, 0), 1)
		Kit.flames(bed, 7, 10)
		return bed
	end,
	top = function(m, o)
		floor(m, o)
		for i = 1, 6 do -- the mountain; the entrance is a cave
			local w = 23 - i * 2.7
			local y, h = 0.6 + (i - 1) * 3, 3.1
			if i <= 2 then
				for side = -1, 1, 2 do put(m, o, V(w / 2 - 3.4, h, w * 0.84), C(side * (w / 4 + 1.7), y + h / 2, 0) * A(0, side * 0.04 * i, 0), if i % 2 == 0 then 4 else 5) end
				put(m, o, V(8, h, 3), C(0, y + h / 2, -w * 0.4), 4)
			else
				put(m, o, V(w, h, w * 0.84), C(0, y + h / 2, 0) * A(0, i * 0.35, 0), if i % 2 == 0 then 4 else 5)
			end
		end
		each(7, function(way, i) -- lava running down
			horn(m, o * way, V(2.6, 19, 0), V(5, 15, 0), V(7.6, 7 - i % 2, 1), 4, 1.3, 0.8, 1 + i % 2)
			horn(m, o * way * A(0, 0.4, 0), V(3, 17.4, 0), V(5, 20, 0), V(3.4, 23.5, 0), 3, 1.6, 0.5, 4)
		end)
			put(m, o, V(7, 0.4, 7), C(0, 6.6, 1), 1)
		local crater = rod(m, o, 0.6, 5.4, V(0, 19, 0), 2)
		Kit.flames(crater, 9, 8)
		return crater
	end,
}

-- ICE: a palace of splinters ---------------------------------------------------------------------------------------------
local function splinters(m: Instance, o: CFrame, at: Vector3, high: number, count: number, spread: number)
	put(m, o, V(high * 0.2, high, high * 0.2), C(at + V(0, high / 2, 0)) * A(0, 0.5, 0), 6)
	for i = 1, count do
		local h = high * (0.45 + (i * 0.37) % 0.35)
		put(m, o, V(h * 0.2, h, h * 0.2), C(at) * A(0, i * 2 * PI / count, 0) * A(0, 0, -0.35 - (i % 2) * 0.2) * C(spread, h * 0.42, 0) * A(0, i, 0), if i % 3 == 0 then 2 elseif i % 3 == 1 then 6 else 3).Transparency = 0.12
	end
end
Styles.ice = {
	rgb(45, 145, 235), rgb(120, 210, 255), rgb(84, 156, 222), rgb(66, 104, 158), rgb(132, 174, 212), rgb(194, 218, 238), rgb(126, 172, 216),
	rough = M.Ice, fine = M.Glacier, gem = "splinter",
	dim = 0.5,
	bay = function(m, o, w) -- icicles
		put(m, o, V(w, 0.7, 1), C(0, -0.2, 0), 6)
		for k = -3, 3 do
			local long = 1.6 + (k * k * 5 + 3) % 4 * 0.7
			put(m, o, V(0.75, long, 0.75), C(k * w / 7, -0.5 - long / 2, 0) * A(0, PI / 4, 0), if k % 2 == 0 then 6 else 2)
		end
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5.4)
		put(m, t, V(4.6, top - 1, 4.6), C(0, top / 2, 0) * A(0, PI / 4, 0) * C(0, 0, 0), 3)
		for y = 8, top, 8 do put(m, t, V(5.7, 0.4, 5.7), C(0, y, 0), 1) end
		put(m, t, V(7.4, 1, 7.4), C(0, top + 0.4, 0), 5)
		cone(m, t, V(0, top + 0.8, 0), 12, 5, 0.6, 5, 3, false, PI / 4)
		each(4, function(way) cone(m, t * way * A(0, PI / 4, 0), V(4, top + 0.6, 0), 5.4, 1.5, 0.4, 3, 6, false, PI / 4) end)
		for q = 0, 3 do cone(m, t, A(0, q * PI / 2, 0) * V(3.2, top - 3.2, 0), 3, 0.3, 0.9, 2, 2) end -- icicles
	end,
	gate = function(m, o)
		for i = -1, 1, 2 do
			splinters(m, o, V(i * 11.4, 0, 0), 14, 6, 1.2)
			put(m, o, V(1.8, 13.5, 1.8), C(i * 5.2, 14, 0) * A(0, 0, i * 0.95), 6) -- a pointed arch
			put(m, o, V(0.6, 13.5, 2.2), C(i * 5, 13.4, 0) * A(0, 0, i * 0.95), 1)
			for k = 1, 3 do cone(m, o, V(i * (k * 2.2), 15.4 - k * 1.65 - 2, 0), 2.4 - k * 0.3, 0.2, 0.7, 2, 2) end
		end
		Kit.light(float(gem(m, o, 2, C(0, 19.6, 0), 2), 1.2, 0.2), 16)
	end,
	tree = function(m, t, k) -- a fir under ice
		rod(m, t, 0.8, 7 * k, V(0, 0.4, 0), 6)
		rod(m, t, 3 * k, 1.2 * k, V(0, 1.6 * k, 0), 4)
		for i = 0, 3 do
			local w = (7.6 - i * 1.8) * k
			put(m, t, V(w, 1.5 * k, w), C(0, (3.6 + i * 2.7) * k, 0) * A(0, i * 0.6, 0), 3)
			put(m, t, V(w * 0.72, 1.4 * k, w * 0.72), C(0, (4.9 + i * 2.7) * k, 0) * A(0, i * 0.6 + 0.4, 0), 6)
		end
		gem(m, t, 1.1 * k, C(0, 15 * k, 0), 2)
	end,
	lantern = function(m, t)
		splinters(m, t, V(0, 0, 0), 4.6, 4, 0.5)
		return float(gem(m, t, 1.5, C(0, 6.6, 0), 2), 1, 0.2)
	end,
	fire = function(m, t)
		rod(m, t, 1, 7, V(0, 0.5, 0), 4)
		splinters(m, t, V(0, 0.8, 0), 8.5, 8, 1.4)
		each(5, function(way) around(gem(m, t * way, 0.8, C(3.8, 5, 0), 2), t.Position, 0.8) end)
		return rod(m, t, 0.3, 6, V(0, 1.1, 0), 1)
	end,
	top = function(m, o)
		floor(m, o)
		for i = -1, 1, 2 do
			for _, z in { -8.4, 8.4 } do
				put(m, o, V(3, 11, 3), C(i * 10.6, 6, z) * A(0, PI / 4, 0), 6)
				cone(m, o, V(i * 10.6, 11.4, z), 9, 3.4, 0.4, 4, 3, false, PI / 4)
			end
			put(m, o, V(0.8, 7.5, 13.5), C(i * 11, 4.4, 0), 6).Transparency = 0.35 -- walls one can look through
			put(m, o, V(1, 0.4, 13.5), C(i * 11, 8.3, 0), 1)
		end
		put(m, o, V(17.5, 7.5, 0.8), C(0, 4.4, -9), 6).Transparency = 0.35
		put(m, o, V(24, 1, 19.5), C(0, 9, 0), 5)
		for i = 0, 3 do put(m, o, V(17 - i * 3.6, 2.4, 14 - i * 2.8), C(0, 10.6 + i * 2.3, 0) * A(0, 0, 0), if i % 2 == 0 then 3 else 6) end
		cone(m, o, V(0, 19, 0), 8, 4, 0.5, 4, 6, false, PI / 4)
		each(6, function(way) cone(m, o * way, V(7, 10, 0), 9, 2, 0.4, 3, 6, false, PI / 4) end)
		return put(m, o, V(8, 0.3, 8), C(0, 8.4, 0), 2)
	end,
}

-- ATOM: a laboratory with a reactor ----------------------------------------------------------------------------------------
local function orbit(m: Instance, o: CFrame, at: CFrame, radius: number, count: number, thick: number, tone: number)
	each(count, function(way) put(m, o, V(thick, thick, radius * 2 * PI / count * 1.06), at * way * C(radius, 0, 0), tone).CanCollide = false end)
end
Styles.atom = {
	rgb(138, 78, 208), rgb(196, 122, 255), rgb(98, 66, 158), rgb(58, 58, 82), rgb(128, 130, 158), rgb(214, 216, 232), rgb(104, 102, 134),
	rough = M.Metal, fine = M.Metal, gem = "ball",
	dim = 0.7,
	bay = function(m, o, w, i) -- pipes and a turning ring
		put(m, o, V(w, 0.9, 0.9), C(0, -0.4, 0), 5)
		put(m, o, V(w, 0.35, 0.35), C(0, -1.3, -0.2), 1)
		for k = -1, 1, 2 do put(m, o, V(0.6, 3, 0.6), C(k * w * 0.4, -1.8, 0) * A(0, 0, k * 0.8), 4) end
		if i == 0 then orbit(m, o, C(0, -1, -0.8) * A(PI / 2, 0, 0), 2, 8, 0.4, 2) end
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5.6, true)
		for y = 5, top - 1, 5 do
			rod(m, t, 0.7, 6.8, V(0, y, 0), 4)
			rod(m, t, 0.3, 7, V(0, y, 0), 1)
		end
		rod(m, t, 1.2, 8, V(0, top + 0.5, 0), 4)
		each(4, function(way) horn(m, t * way, V(3.4, top + 1, 0), V(4.6, top + 5, 0), V(2, top + 8, 0), 3, 0.8, 0.5, 5) end)
		local core = ball(m, t, 4.4, V(0, top + 4.6, 0), 2)
		core.CanCollide = false
		orbit(m, t, C(0, top + 4.6, 0) * A(0.5, 0, 0.3), 5, 12, 0.3, 1)
	end,
	gate = function(m, o) -- a ring to walk through
		for i = -1, 1, 2 do put(m, o, V(4, 4.4, 4), C(i * 9.4, 2.2, 0), 4) end
		each(24, function(way, i)
			local at = C(0, 8, 0) * A(0, 0, i * PI / 12)
			if (at * V(10, 0, 0)).Y < 1.5 then return end
			put(m, o, V(1.6, 2.8, 2.4), at * C(10, 0, 0), if i % 3 == 0 then 4 else 6)
			put(m, o, V(0.4, 2.6, 1.2), at * C(9.1, 0, 0), 1 + i % 2)
		end)
		Kit.light(float(gem(m, o, 2, C(0, 20.6, 0), 2), 1, 0.2), 16)
	end,
	tree = function(m, t, k) -- a model of an atom
		rod(m, t, 1, 5 * k, V(0, 0.5, 0), 4)
		rod(m, t, 7 * k, 0.8 * k, V(0, 4 * k, 0), 5)
		ball(m, t, 2.4 * k, V(0, 9.6 * k, 0), 2)
		for i = 0, 2 do
			local at = C(0, 9.6 * k, 0) * A(0, i * 2 * PI / 3, 0) * A(0, 0, 1)
			orbit(m, t, at, 4 * k, 12, 0.25 * k, 1)
			ball(m, t, 1.1 * k, at * V(4 * k, 0, 0), 6)
		end
	end,
	lantern = function(m, t)
		rod(m, t, 0.8, 2.4, V(0, 0.4, 0), 4)
		rod(m, t, 5, 0.7, V(0, 3, 0), 5)
		orbit(m, t, C(0, 6.6, 0) * A(0.5, 0, 0.4), 1.6, 8, 0.2, 1)
		return ball(m, t, 1.6, V(0, 6.6, 0), 2)
	end,
	fire = function(m, t) -- plasma between two discs
		rod(m, t, 1.4, 6, V(0, 0.7, 0), 4)
		rod(m, t, 1, 5, V(0, 7.8, 0), 4)
		each(3, function(way) rod(m, t * way, 7, 0.6, V(2.6, 4.4, 0), 5) end)
		each(8, function(way, i) around(put(m, t * way, V(0.35, 2.4, 0.35), C(1.4, 2.6 + i % 3 * 1.6, 0) * A(0.7, 0, 0.3), 2), t.Position, 3) end)
		local p = rod(m, t, 5.6, 1.6, V(0, 4.4, 0), 1)
		p.Transparency = 0.2
		return p
	end,
	top = function(m, o)
		floor(m, o)
		each(6, function(way)
			local w = o * way * A(0, PI / 6, 0)
			horn(m, w, V(10, 0.5, 0), V(12.5, 12, 0), V(3, 19.6, 0), 6, 1.7, 1, 6)
			horn(m, w, V(9.1, 1, 0), V(11.4, 11.6, 0), V(3, 18.6, 0), 5, 0.4, 0.3, 1)
		end)
		rod(m, o, 1.6, 9, V(0, 20, 0), 4)
		rod(m, o, 0.5, 9.4, V(0, 20, 0), 2)
		rod(m, o, 4, 2, V(0, 22.6, 0), 5)
		cone(m, o, V(0, 0.7, 0), 3, 8, 4, 3, 4, true)
		local sun = ball(m, o, 8, V(0, 10.4, 0), 2)
		sun.CanCollide = false
		for i = 0, 2 do
			local at = C(0, 10.4, 0) * A(0, i * 2 * PI / 3, 0) * A(0, 0, 0.9)
			orbit(m, o, at, 7, 18, 0.35, 1)
			ball(m, o, 1.7, at * V(7, 0, 0), 6).CanCollide = false
		end
		return sun
	end,
}

-- WIND: a pagoda in the clouds (the shapes of BaseShapes), wind wheels and clouds round it -----------------------------------
local function cloud(m: Instance, o: CFrame, at: Vector3, k: number)
	for _, b in { { 0, 0, 0, 3.4 }, { 2.1, -0.3, 0.3, 2.6 }, { -2.2, -0.3, -0.2, 2.8 }, { 0.6, 0.9, 0.2, 2.4 }, { -3.8, -0.6, 0, 1.8 }, { 3.8, -0.6, 0, 1.7 } } do
		ball(m, o, b[4] * k, at + V(b[1], b[2], b[3]) * k, 6, M.SmoothPlastic).CanCollide = false
	end
end
local function wheel(m: Instance, o: CFrame, y: number, radius: number, count: number, high: number, spin: number)
	each(count, function(way, i) around(put(m, o * way, V(0.25, high, radius * 0.62), C(radius, y, 0) * A(0, 0.6, 0), if i % 2 == 0 then 2 else 6, M.SmoothPlastic), o.Position, spin) end)
end
Styles.wind = {
	rgb(60, 200, 155), rgb(150, 250, 210), rgb(28, 128, 116), rgb(56, 92, 98), rgb(140, 172, 168), rgb(216, 226, 218), rgb(188, 152, 104),
	dim = 0.5,
	bay = function(m, o, w) -- long cloths in the wind
		put(m, o, V(w, 0.5, 0.7), C(0, -0.2, 0), 6)
		for k = -2, 2 do put(m, o, V(w / 6.5, 3.6 - math.abs(k) * 0.6, 0.15), C(k * w / 5, -2 + math.abs(k) * 0.3, -0.6 - k % 2 * 0.3) * A(-0.35, 0, 0), if k % 2 == 0 then 3 else 6, M.Fabric).CanCollide = false end
	end,
	crown = function(m, t, top) wheel(m, t, top + 9, 2.4, 6, 3, 2.2) end,
	gate = function(m, o) -- two wings
		for i = -1, 1, 2 do
			rod(m, o, 13, 1.8, V(i * 8.4, 6.5, 0), 6)
			rod(m, o, 1.4, 3, V(i * 8.4, 0.7, 0), 4)
			for k = 0, 5 do
				local long = 9.5 - k * 1.1
				put(m, o, V(long, 1.1, 0.5), C(i * 8.2, 13.6 - k * 1.5, 0) * A(0, 0, i * (0.75 - k * 0.17)) * C(i * long / 2, 0, k * 0.12), if k % 3 == 2 then 2 else 6, M.SmoothPlastic)
			end
			horn(m, o, V(i * 8.4, 13, 0), V(i * 6, 17.5, 0), V(0, 16, 0), 4, 1.3, 0.8, 3)
		end
		Kit.light(float(gem(m, o, 1.8, C(0, 13.4, 0), 2), 1.6, 0.3), 16)
	end,
	tree = function(m, t, k, side) -- bent by the wind, all to the same side
		rod(m, t, 0.8, 7 * k, V(0, 0.4, 0), 4)
		horn(m, t, V(0, 0, 0), V(0, 7, 0) * k, V(side * 4, 11, 0) * k, 5, 1.3, 0.6, 7)
		for i = 0, 4 do
			local at = V(side * (1.4 + i * 1.6), 12.4 - i * 0.7, (i % 2 - 0.5) * 2) * k
			put(m, t, V(5.4, 1.1, 3.6) * k, C(at) * A(0, i * 0.3, side * -0.25), if i % 2 == 0 then 1 else 2, M.Grass).CanCollide = false
		end
	end,
	lantern = function(m, t)
		rod(m, t, 0.8, 2.2, V(0, 0.4, 0), 4)
		rod(m, t, 5, 0.6, V(0, 3, 0), 6)
		wheel(m, t, 7, 1.3, 4, 1.8, 3)
		return gem(m, t, 1.2, C(0, 7, 0), 2)
	end,
	fire = function(m, t) -- a whirl
		rod(m, t, 1, 6, V(0, 0.5, 0), 4)
		for i = 1, 14 do around(put(m, t, V(0.3, 0.7, 1 + i * 0.16), A(0, i * 0.8, 0) * C(0.5 + i * 0.2, 0.8 + i * 0.55, 0), if i % 3 == 0 then 6 else 1 + i % 2), t.Position, 3) end
		return rod(m, t, 0.3, 5, V(0, 1.1, 0), 1)
	end,
	extra = function(m, o) -- to the pagoda
		for i = -1, 1, 2 do
			cloud(m, o, V(i * 13, 14, -8), 1.1)
			cloud(m, o, V(i * 9, 20.5, 6), 0.9)
		end
		wheel(m, o, 24.5, 3.4, 8, 3.4, 1.8)
	end,
}

-- WATER: a palace of domes, corals and a pearl --------------------------------------------------------------------------------
local function dome(m: Instance, o: CFrame, wide: number, at: Vector3, c: number) -- a ball that sits in a ring
	ball(m, o, wide, at + V(0, wide * 0.1, 0), c, M.SmoothPlastic)
	rod(m, o, 0.8, wide + 0.9, at, 6)
end
Styles.water = {
	rgb(20, 140, 225), rgb(95, 220, 255), rgb(18, 92, 168), rgb(24, 60, 104), rgb(104, 152, 182), rgb(202, 222, 228), rgb(74, 128, 152),
	gem = "ball",
	dim = 0.5,
	bay = function(m, o, w) -- a round arch, waves run along the edge
		for k = -1, 1, 2 do horn(m, o, V(k * w / 2, -4.6, 0), V(k * w * 0.46, -0.6, 0), V(0, -0.5, 0), 4, 0.9, 0.9, 6) end
		for k = -2, 2 do ball(m, o, 2.2, V(k * w / 5, 0.2, -1), if k % 2 == 0 then 3 else 1, M.SmoothPlastic).CanCollide = false end
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5.8, true)
		for i = 1, math.floor(top / 1.6) do put(m, t, V(0.5, 1.5, 2), A(0, i * 0.62, 0) * C(2.95, 1 + i * 1.5, 0) * A(-0.5, 0, 0), 1 + i % 2) end -- water runs round it
		rod(m, t, 1, 7.6, V(0, top + 0.4, 0), 4)
		dome(m, t, 6.8, V(0, top + 1.4, 0), 3)
		cone(m, t, V(0, top + 5, 0), 2.6, 1.6, 0.5, 3, 6, true)
		ball(m, t, 1.5, V(0, top + 8.2, 0), 2)
	end,
	gate = function(m, o) -- two waves that meet
		for i = -1, 1, 2 do
			rod(m, o, 1.6, 5.4, V(i * 10, 0.8, 0), 4)
			for k = 0, 2 do horn(m, o, V(i * (10.4 - k * 0.5), 0.5, k * 0.8 - 0.8), V(i * (14 - k), 13 + k, k * 0.8 - 0.8), V(i * (1.6 + k), 15.4 - k * 0.9, k * 0.8 - 0.8), 8, 2.4 - k * 0.4, 1, if k == 1 then 1 else 3) end
			horn(m, o, V(i * 3, 16.4, 0), V(i * 0.4, 16.8, 0), V(i * 1.6, 13.4, 0), 4, 1.1, 0.5, 6)
			for k = 0, 3 do ball(m, o, 1.4 - k * 0.2, V(i * (12.6 - k * 2.4), 13.4 + k * 1.3, 0), 6).CanCollide = false end
		end
		Kit.light(float(gem(m, o, 2, C(0, 12, 0), 2), 1, 0.3), 16)
	end,
	tree = function(m, t, k) -- coral
		rod(m, t, 0.8, 7 * k, V(0, 0.4, 0), 6)
		each(6, function(way, i)
			local h = 7 + i * 7 % 5
			horn(m, t * way, V(0.4, 0, 0) * k, V(3.6, 3, 0) * k, V(2.4 + i % 2, h, 0) * k, 4, 1.3 * k, 0.6 * k, if i % 3 == 0 then 6 else 1 + i % 2)
			ball(m, t * way, 1.3 * k, V(2.4 + i % 2, h + 0.4, 0) * k, 2)
		end)
	end,
	lantern = function(m, t) -- a shell with a pearl
		rod(m, t, 0.8, 2.4, V(0, 0.4, 0), 4)
		rod(m, t, 4.6, 0.8, V(0, 2.8, 0), 6)
		for k = -2, 2 do put(m, t, V(0.6, 2.4, 0.4), C(0, 5.6, 0.7) * A(0, 0, k * 0.42) * C(0, 1, 0) * A(0.25, 0, 0), if k % 2 == 0 then 3 else 6) end
		return ball(m, t, 1.5, V(0, 6.1, -0.1), 2)
	end,
	fire = function(m, t) -- a fountain
		rod(m, t, 1.4, 7, V(0, 0.7, 0), 6)
		rod(m, t, 0.3, 6, V(0, 1.4, 0), 1)
		rod(m, t, 4, 1.2, V(0, 3, 0), 6)
		rod(m, t, 0.8, 3.8, V(0, 5, 0), 6)
		each(6, function(way) horn(m, t * way, V(0.2, 6, 0), V(2, 10.4, 0), V(3, 1.6, 0), 5, 0.5, 0.35, 2) end)
		return ball(m, t, 1.4, V(0, 7.4, 0), 2)
	end,
	top = function(m, o)
		floor(m, o)
		each(8, function(way)
			rod(m, o * way * A(0, PI / 8, 0), 8.6, 1.5, V(9.4, 4.9, 0), 6)
			local fall = put(m, o * way, V(0.4, 7.8, 2.4), C(9.6, 4.6, 0), 1) -- water between the columns, two doors stay open
			fall.Transparency, fall.CanCollide = 0.45, false
		end)
		rod(m, o, 1, 22, V(0, 9.6, 0), 4)
		rod(m, o, 0.4, 22.4, V(0, 9.7, 0), 2)
		ball(m, o, 17, V(0, 10, 0), 3, M.SmoothPlastic).CanCollide = false
		each(8, function(way) horn(m, o * way, V(8.7, 10, 0), V(8.4, 18, 0), V(1, 18.7, 0), 5, 0.7, 0.5, 6) end)
		each(4, function(way) dome(m, o * way * A(0, PI / 4, 0), 4.6, V(10.4, 10.6, 0), 3) end)
		rod(m, o, 1.4, 4, V(0, 19, 0), 6)
		each(7, function(way) put(m, o * way, V(0.5, 4.4, 2), C(2.4, 21.4, 0) * A(0, 0, -0.5), 6) end) -- an open shell
		return ball(m, o, 3.8, V(0, 22, 0), 2)
	end,
}

-- POISON: a swamp of mushrooms with an alchemist's still ---------------------------------------------------------------------------
local function mushroom(m: Instance, o: CFrame, at: Vector3, high: number, wide: number, c: number, lean: number?)
	local top = at + V(lean or 0, high, 0)
	horn(m, o, at, at + V(0, high * 0.6, 0), top, 3, wide * 0.26, wide * 0.17, 6)
	rod(m, o, wide * 0.13, wide, top, c, M.SmoothPlastic)
	rod(m, o, wide * 0.13, wide * 0.82, top + V(0, wide * 0.12, 0), c, M.SmoothPlastic)
	rod(m, o, wide * 0.13, wide * 0.5, top + V(0, wide * 0.24, 0), c, M.SmoothPlastic)
	rod(m, o, 0.2, wide * 0.84, top - V(0, wide * 0.07, 0), 1)
	for i = 1, 5 do ball(m, o, wide * (0.1 + i % 2 * 0.05), top + A(0, i * 1.3, 0) * V(wide * 0.38, wide * 0.15, 0), 2) end
end
Styles.poison = {
	rgb(122, 172, 58), rgb(176, 232, 84), rgb(130, 74, 168), rgb(72, 60, 84), rgb(130, 126, 116), rgb(208, 200, 172), rgb(124, 94, 66),
	rough = M.Cobblestone, fine = M.Slate, gem = "ball",
	dim = 0.7,
	bay = function(m, o, w, i) -- creepers with glowing drops
		for k = -2, 2 do
			local long = 1.6 + (k + i + 7) % 3 * 1.1
			put(m, o, V(0.35, long, 0.35), C(k * w / 5, -long / 2, 0), 7, M.Wood)
			ball(m, o, 0.9, V(k * w / 5, -long - 0.2, 0), 1 + k % 2).CanCollide = false
		end
		rod(m, o, 0.8, 5, V(i * 2, 0.5, -0.8), 3, M.SmoothPlastic)
		rod(m, o, 0.8, 3.4, V(i * 2, 1.2, -0.8), 3, M.SmoothPlastic)
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5, true)
		for i = 1, math.floor(top / 2.4) do put(m, t, V(0.6, 2.8, 0.6), A(0, i * 0.8, 0) * C(2.7, i * 2.3, 0) * A(-0.6, 0, 0), 7, M.Wood) end -- a creeper
		for y = 7, top, 8 do mushroom(m, t * A(0, y, 0), V(2.4, y, 0), 1.4, 2.6, 3, 0.8) end
		mushroom(m, t, V(0, top - 1, 0), 3.4, 11, 3)
		mushroom(m, t, V(0, top + 4, 0), 3, 4.4, 3, 0.6)
	end,
	gate = function(m, o) -- thorns
		for i = -1, 1, 2 do
			rod(m, o, 1.4, 5, V(i * 9.6, 0.7, 0), 4)
			horn(m, o, V(i * 9, 0, 0.8), V(i * 14, 12, 0.8), V(i * -2, 15.6, 0.4), 8, 2, 0.8, 7, M.Wood)
			horn(m, o, V(i * 10.6, 0, -0.8), V(i * 9, 11, -0.8), V(i * 1, 16.8, -0.4), 8, 1.4, 0.6, 3, M.Wood)
			for k = 1, 4 do horn(m, o, V(i * (11.4 - k * 0.9), 2 + k * 2.6, 0), V(i * (12.8 - k * 0.8), 2.6 + k * 2.7, 0), V(i * (13.4 - k * 0.7), 4 + k * 2.8, 0), 2, 0.7, 0.25, 1) end
			mushroom(m, o, V(i * 12.4, 0, -1), 4.4, 4.4, 3, i * 0.6)
		end
		Kit.light(float(gem(m, o, 2, C(0, 13, 0), 2), 1, 0.4), 16)
	end,
	tree = function(m, t, k, side)
		mushroom(m, t, V(0, 0, 0), 9.6 * k, 9 * k, 3, side * 1.2)
		mushroom(m, t, V(side * 2.4, 0, 1.6), 4.6 * k, 4.4 * k, 3, side * 0.8)
		mushroom(m, t, V(side * -2, 0, -1.8), 3 * k, 3 * k, 5, 0)
	end,
	lantern = function(m, t)
		mushroom(m, t, V(0, 0, 0), 5.4, 3.6, 3)
		return ball(m, t, 1.3, V(0, 4.2, 0), 2)
	end,
	fire = function(m, t) -- a kettle
		each(3, function(way) horn(m, t * way, V(2.6, 0, 0), V(3.4, 1.4, 0), V(2, 2.6, 0), 2, 0.8, 0.7, 4) end)
		ball(m, t, 6.4, V(0, 4, 0), 4, M.Metal)
		rod(m, t, 0.9, 6, V(0, 6.4, 0), 5)
		each(6, function(way, i) float(ball(m, t * way, 0.7 + i % 3 * 0.4, V(1 + i % 2, 7.4 + i * 0.5, 0), 1 + i % 2), 0, 0.6) end)
		return rod(m, t, 0.4, 5.2, V(0, 6.8, 0), 1)
	end,
	top = function(m, o)
		floor(m, o)
		each(6, function(way) horn(m, o * way * A(0, PI / 6, 0), V(9.6, 0.5, 0), V(11, 6, 0), V(6.4, 8.6, 0), 4, 1.5, 1.1, 7, M.Wood) end)
		rod(m, o, 1, 15, V(0, 8.8, 0), 4)
		local flask = ball(m, o, 13, V(0, 14.6, 0), 6, M.SmoothPlastic) -- a great bottle, half full
		flask.Transparency = 0.62
		local juice = ball(m, o, 11.6, V(0, 14.2, 0), 1)
		juice.Transparency = 0.1
		local neck = rod(m, o, 5, 3.6, V(0, 22.6, 0), 6, M.SmoothPlastic)
		neck.Transparency = 0.4
		rod(m, o, 0.9, 4.8, V(0, 25.2, 0), 3)
		for i = 1, 5 do float(ball(m, o, 0.6 + i % 3 * 0.4, V(math.cos(i * 2) * 0.8, 20 + i * 1.1, math.sin(i * 2) * 0.8), 2), 0, 0.5) end
		for i = -1, 1, 2 do -- pipes into two smaller ones
			horn(m, o, V(i * 1.6, 23.6, 0), V(i * 13, 26, 0), V(i * 11, 13, 0), 7, 0.8, 0.8, 5, M.Metal)
			ball(m, o, 5, V(i * 11, 10.6, 0), 2).Transparency = 0.15
			mushroom(m, o, V(i * 9.6, 0.6, 8), 5.6, 6, 3, i)
			mushroom(m, o, V(i * 9.6, 0.6, -8), 6.8, 7, 3, i)
		end
		return juice
	end,
}

-- EARTH: sandstone, stacked rocks and a stepped pyramid -----------------------------------------------------------------------------
local function rocks(m: Instance, o: CFrame, at: Vector3, count: number, from: number, to: number): number -- one on the other, how high they reach
	local y = at.Y
	for i = 1, count do
		local w = from + (to - from) * (i - 1) / math.max(count - 1, 1)
		local h = w * 0.62
		put(m, o, V(w, h, w * 0.92), C(at.X, y + h / 2, at.Z) * A(0, i * 1.1, (i % 2 - 0.5) * 0.1), if i % 2 == 0 then 5 else 6)
		y += h * 0.94
	end
	return y
end
Styles.earth = {
	rgb(205, 125, 40), rgb(255, 195, 100), rgb(112, 66, 32), rgb(94, 60, 38), rgb(176, 126, 78), rgb(218, 172, 112), rgb(124, 82, 48),
	rough = M.Sandstone, fine = M.Sandstone, square = true, gem = "cube",
	dim = 0.7,
	bay = function(m, o, w) -- stepped lintels
		put(m, o, V(w, 1.4, 1.6), C(0, -0.4, 0), 5)
		for k = -1, 1, 2 do
			put(m, o, V(w * 0.26, 1.3, 1.4), C(k * w * 0.37, -1.7, 0), 6)
			put(m, o, V(w * 0.13, 1.3, 1.2), C(k * w * 0.435, -2.9, 0), 5)
			put(m, o, V(w * 0.2, 1.8, 1.4), C(k * w * 0.3, 1.2, -0.6), 6)
		end
		put(m, o, V(2, 2, 0.6), C(0, -0.4, -0.7) * A(0, 0, PI / 4), 2)
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5.6)
		for y = 2.4, top - 2, 4.2 do put(m, t, V(6.5, 2, 6.5), C(0, y + 1, 0) * A(0, (y * 7 % 3 - 1) * 0.06, 0), if y * 5 % 2 < 1 then 5 else 6) end
		for q = 0, 3 do -- a face of stone on each side
			local s = A(0, q * PI / 2, 0)
			put(m, t, V(4, 3.6, 0.9), s * C(0, top - 3, 3.2), 4)
			for i = -1, 1, 2 do put(m, t, V(0.9, 0.7, 0.3), s * C(i * 1, top - 2.4, 3.7), 2) end
			put(m, t, V(2, 0.5, 0.3), s * C(0, top - 4, 3.7), 1)
		end
		for k = 0, 2 do put(m, t, V(8.4 - k * 2.2, 1.6, 8.4 - k * 2.2), C(0, top + 0.6 + k * 1.6, 0), if k == 1 then 3 else 5) end
		gem(m, t, 2, C(0, top + 6.6, 0), 2)
	end,
	gate = function(m, o) -- three great stones
		for i = -1, 1, 2 do
			put(m, o, V(4, 7.4, 4), C(i * 9.6, 3.7, 0) * A(0, 0.08 * i, 0), 5)
			put(m, o, V(3.6, 7, 3.6), C(i * 9.4, 10.6, 0) * A(0, -0.12 * i, 0.02), 6)
			put(m, o, V(4.2, 0.4, 4.2), C(i * 9.5, 7.2, 0), 1)
			rocks(m, o, V(i * 13.6, 0, 0.6), 3, 4, 1.8)
		end
		put(m, o, V(25, 3.4, 4.6), C(0, 15.6, 0) * A(0, 0, 0.02), 5)
		put(m, o, V(18, 1.8, 4), C(0, 18, 0), 3)
		put(m, o, V(12, 0.5, 4.8), C(0, 15.6, 0), 1)
		Kit.light(float(gem(m, o, 2.2, C(0, 20.6, 0), 2), 1, 0.2), 16)
	end,
	tree = function(m, t, k, side) -- cactus between rocks
		local green = rgb(74, 138, 66)
		put(m, t, V(7, 0.9, 6) * k, C(0, 0.45, 0), 4)
		local function arm(at: Vector3, high: number, wide: number)
			rod(m, t, high * k, wide * k, (at + V(0, high / 2, 0)) * k, 5, M.Grass).Color = green
			ball(m, t, wide * k, (at + V(0, high, 0)) * k, 5, M.Grass).Color = green
		end
		arm(V(0, 0, 0), 10, 2.4)
		for i = -1, 1, 2 do
			arm(V(i * 2.9, 4 + i, 0), 3.8, 1.5)
			put(m, t, V(2.6, 1.3, 1.3) * k, C(V(i * 1.8, 4.4 + i, 0) * k), 5, M.Grass).Color = green
		end
		ball(m, t, 1.4 * k, V(0, 11.6, 0) * k, 2)
		rocks(m, t, V(side * 4, 0, 2) * k, 2, 2.8, 1.6)
	end,
	lantern = function(m, t)
		local y = rocks(m, t, V(0, 0, 0), 4, 2.5, 1.4)
		return gem(m, t, 1.6, C(0, y + 1.1, 0), 2)
	end,
	fire = function(m, t)
		each(7, function(way, i) put(m, t * way, V(2, 2 + i % 3 * 0.7, 1.6), C(3.2, 1, 0) * A(0, i, 0.2), if i % 2 == 0 then 5 else 6) end)
		each(6, function(way, i) put(m, t * way, V(1.2, 5 + i % 3 * 1.6, 1.2), A(0, 0, -0.28) * C(0.9, 3, 0) * A(0, PI / 4, 0), 1 + i % 2) end) -- crystals out of the ground
		return put(m, t, V(1.6, 8.6, 1.6), C(0, 4.3, 0) * A(0, PI / 4, 0), 2)
	end,
	top = function(m, o)
		floor(m, o)
		for i = 0, 6 do -- the steps; a way leads through the lowest ones
			local w, d, y = 24 - i * 3, 19.6 - i * 2.4, 0.6 + i * 2.6
			local c = if i % 2 == 0 then 6 else 5
			if i < 3 then
				for side = -1, 1, 2 do put(m, o, V((w - 7) / 2, 2.6, d), C(side * (w + 7) / 4, y + 1.3, 0), c) end
			else
				put(m, o, V(w, 2.6, d), C(0, y + 1.3, 0), c)
			end
			for side = -1, 1, 2 do put(m, o, V(0.3, 0.4, d + 0.2), C(side * w / 2, y + 2.3, 0), 1) end
		end
		for z = -1, 1, 2 do -- a stair up the front and the back
			for i = 3, 6 do put(m, o, V(3.4, 2.2, 1.6), C(0, 0.6 + i * 2.6 + 1.1, z * (10.4 - i * 1.2)), 3) end
			put(m, o, V(8.4, 1.2, 1.4), C(0, 8.6, z * 7.4), 3)
			put(m, o, V(2, 2, 0.6), C(0, 10.8, z * 7) * A(0, 0, PI / 4), 2)
		end
		for i = -1, 1, 2 do
			rocks(m, o, V(i * 10.6, 0.6, 8.4), 4, 3.6, 1.8)
			put(m, o, V(1, 5, 1), C(i * 2, 21.2, 0), 6)
		end
		put(m, o, V(5.6, 1, 4), C(0, 24, 0), 3)
		return float(gem(m, o, 2.6, C(0, 21.4, 0), 2), 1, 0.2)
	end,
}

-- LIGHTNING: a storm station of coils ----------------------------------------------------------------------------------------------
local function bolt(m: Instance, o: CFrame, a: Vector3, b: Vector3, width: number, count: number, tone: number, swing: number) -- zigzag
	local last = a
	for i = 1, count do
		local next = a:Lerp(b, i / count)
		if i < count then next += (if math.abs(b.X - a.X) > math.abs(b.Y - a.Y) then Vector3.yAxis else Vector3.xAxis) * (if i % 2 == 0 then swing else -swing) end
		put(m, o, V(width, width, (next - last).Magnitude + width * 0.4), CFrame.lookAt((next + last) / 2, next, Vector3.zAxis), tone).CanCollide = false
		last = next
	end
end
local function coil(m: Instance, o: CFrame, at: Vector3, high: number, wide: number, rings: number) -- a column of rings with a ball on it
	rod(m, o, high, wide * 0.5, at + V(0, high / 2, 0), 6)
	for i = 1, rings do
		local w = wide * (1 - 0.4 * i / rings)
		rod(m, o, high / rings * 0.42, w, at + V(0, high * (i - 0.5) / rings, 0), if i % 2 == 0 then 4 else 3)
	end
end
Styles.bolt = {
	rgb(120, 94, 214), rgb(250, 208, 66), rgb(82, 64, 176), rgb(52, 50, 86), rgb(108, 106, 156), rgb(174, 172, 214), rgb(96, 88, 140), -- the violet of a thundercloud, only the bolts are yellow: the cathedral of the light has the gold
	rough = M.Metal, fine = M.Metal, square = true,
	dim = 0.5,
	bay = function(m, o, w) -- a current runs from holder to holder
		put(m, o, V(w, 0.8, 0.8), C(0, -0.3, 0), 3)
		bolt(m, o, V(-w * 0.45, -1.8, -0.3), V(w * 0.45, -1.8, -0.3), 0.3, 7, 2, 0.6)
		for k = -1, 1, 2 do
			rod(m, o, 2.2, 1, V(k * w * 0.45, -1.4, 0), 6)
			ball(m, o, 1.2, V(k * w * 0.45, -2.6, 0), 1).CanCollide = false
		end
	end,
	tower = function(m, t, top)
		for _, x in { -2.4, 2.4 } do for _, z in { -2.4, 2.4 } do put(m, t, V(1.1, top, 1.1), C(x, top / 2, z), 6) end end -- an open mast
		put(m, t, V(3, top, 3), C(0, top / 2, 0), 4)
		put(m, t, V(6.9, 1.6, 6.9), C(0, 0.8, 0), 4)
		for y = 5, top, 5 do put(m, t, V(6.2, 0.7, 6.2), C(0, y, 0), 3) end
		for q = 0, 3 do bolt(m, t * A(0, q * PI / 2, 0), V(0.4, 2, 2), V(-0.4, top - 0.6, 2), 0.4, math.floor(top / 3), 1 + q % 2, 1) end
		put(m, t, V(7.6, 1, 7.6), C(0, top + 0.4, 0), 4)
		coil(m, t, V(0, top + 0.8, 0), 6, 5.4, 5)
		ball(m, t, 3, V(0, top + 7.8, 0), 2)
		for i = -1, 1, 2 do bolt(m, t, V(i * 1.2, top + 8, 0), V(i * 4.4, top + 12, 0), 0.35, 3, 1, 0.7) end
	end,
	gate = function(m, o) -- two bolts strike the ground
		for i = -1, 1, 2 do
			put(m, o, V(4.6, 2, 4.6), C(i * 9.8, 1, 0), 4)
			local at = { V(i * 9.6, 1.6, 0), V(i * 12.2, 8.4, 0), V(i * 8.6, 8, 0), V(i * 11.4, 15.4, 0), V(i * 7.6, 14.6, 0), V(0, 18.6, 0) }
			for k = 1, #at - 1 do
				local a, b = at[k], at[k + 1]
				put(m, o, V(1.9, 1.9, (b - a).Magnitude + 1), CFrame.lookAt((a + b) / 2, b, Vector3.zAxis), if k % 2 == 0 then 4 else 3)
				put(m, o, V(0.9, 2.2, (b - a).Magnitude + 0.4), CFrame.lookAt((a + b) / 2, b, Vector3.zAxis), 1 + k % 2)
			end
		end
		Kit.light(float(ball(m, o, 3, V(0, 19, 0), 2), 1, 0.2), 16)
	end,
	tree = function(m, t, k)
		put(m, t, V(5, 1, 5) * k, C(0, 0.5, 0), 4)
		put(m, t, V(1, 8, 1) * k, C(0, 4 * k, 0), 6)
		each(5, function(way, i) bolt(m, t * way, V(0.3, 5 + i * 0.8, 0) * k, V(4.6, 9 + i % 3 * 1.6, 0) * k, 0.5 * k, 4, 1 + i % 2, 0.5 * k) end)
		bolt(m, t, V(0, 8, 0) * k, V(0, 14, 0) * k, 0.7 * k, 4, 2, 0.8 * k)
	end,
	lantern = function(m, t)
		put(m, t, V(2.2, 0.8, 2.2), C(0, 0.4, 0), 4)
		coil(m, t, V(0, 0.8, 0), 4.6, 1.8, 4)
		return ball(m, t, 1.6, V(0, 6.4, 0), 2)
	end,
	fire = function(m, t)
		rod(m, t, 1.2, 6.4, V(0, 0.6, 0), 4)
		coil(m, t, V(0, 1, 0), 5, 4, 5)
		each(4, function(way, i) bolt(m, t * way, V(1, 7, 0), V(4.4, 1.6 + i % 2 * 3, 0), 0.3, 5, 1, 0.5) end)
		return ball(m, t, 2.8, V(0, 7.2, 0), 2)
	end,
	top = function(m, o)
		floor(m, o)
		for i = -1, 1, 2 do
			for _, z in { -8, 8 } do
				horn(m, o, V(i * 11, 0.5, z), V(i * 10, 9, z), V(i * 4, 11, z * 0.4), 4, 1.7, 1.3, 6)
				coil(m, o, V(i * 11.4, 0.6, z), 7, 3, 4)
				ball(m, o, 1.8, V(i * 11.4, 8.6, z), 2)
				bolt(m, o * C(0, 0, 0), V(i * 11, 9, z), V(i * 3.4, 21, z * 0.2), 0.35, 6, 1, 0.8)
			end
		end
		rod(m, o, 1.4, 14, V(0, 11.2, 0), 4)
		rod(m, o, 0.4, 14.4, V(0, 11.2, 0), 1)
		coil(m, o, V(0, 11.8, 0), 9, 9, 7)
		rod(m, o, 1.6, 11, V(0, 21.4, 0), 5) -- the great ring on top
		rod(m, o, 0.6, 11.6, V(0, 21.4, 0), 2)
		each(6, function(way, i) bolt(m, o * way, V(5.4, 21.6, 0), V(10.5, 17 + i % 3 * 3.4, 0), 0.4, 4, 1 + i % 2, 0.9) end)
		return ball(m, o, 5, V(0, 24, 0), 2)
	end,
}

-- LIGHT: a cathedral of porcelain and gold --------------------------------------------------------------------------------------------
local function halo(m: Instance, o: CFrame, at: CFrame, radius: number, count: number, thick: number) -- upright ring with rays
	for i = 1, count do
		put(m, o, V(thick, radius * 2 * PI / count * 1.06, thick), at * A(0, 0, i * 2 * PI / count) * C(radius, 0, 0), 1).CanCollide = false
		if i % 2 == 0 then put(m, o, V(radius * 0.45, thick * 0.7, thick * 0.7), at * A(0, 0, i * 2 * PI / count) * C(radius * 1.35, 0, 0), 2).CanCollide = false end
	end
end
Styles.light = {
	rgb(232, 146, 34), rgb(255, 196, 72), rgb(196, 146, 62), rgb(164, 124, 66), rgb(190, 178, 158), rgb(230, 221, 203), rgb(214, 186, 138),
	rough = M.Marble, gem = "splinter",
	dim = 0.35,
	bay = function(m, o, w) -- a pointed arch
		for k = -1, 1, 2 do
			horn(m, o, V(k * w / 2, -5.4, 0), V(k * w * 0.44, -1.6, 0), V(0, -0.4, 0), 4, 0.9, 0.9, 6)
			horn(m, o, V(k * w * 0.46, -5.4, -0.4), V(k * w * 0.41, -2.2, -0.4), V(0, -1, -0.4), 4, 0.3, 0.3, 1)
		end
		cone(m, o, V(0, 0.4, -0.6), 4.4, 1.6, 0.3, 3, 3)
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5.4)
		for q = 0, 3 do
			local s = A(0, q * PI / 2, 0)
			put(m, t, V(1.1, top - 1, 1.1), s * C(2.8, top / 2, 2.8), 5) -- buttresses
			cone(m, t, s * V(2.8, top - 0.6, 2.8), 4, 1.2, 0.3, 3, 3)
			for y = 6, top - 2, 9 do -- long windows
				put(m, t, V(1.5, 4.6, 0.3), s * C(0, y, 2.7), 2)
				put(m, t, V(1.1, 1.1, 0.3), s * C(0, y + 2.3, 2.7) * A(0, 0, PI / 4), 2)
			end
		end
		put(m, t, V(6.6, 0.8, 6.6), C(0, top + 0.2, 0), 3)
		cone(m, t, V(0, top + 0.6, 0), 10.5, 5, 0.5, 6, 3)
		halo(m, t, C(0, top + 12.6, 0), 1.5, 8, 0.3)
	end,
	gate = function(m, o)
		for i = -1, 1, 2 do
			put(m, o, V(3, 13, 3), C(i * 9.4, 6.5, 0), 6)
			put(m, o, V(3.8, 1.4, 3.8), C(i * 9.4, 0.7, 0), 3)
			cone(m, o, V(i * 9.4, 13, 0), 6.5, 3, 0.4, 4, 3)
			horn(m, o, V(i * 8, 9, 0), V(i * 7, 14.6, 0), V(0, 16.4, 0), 6, 1.5, 1.5, 6)
			horn(m, o, V(i * 7.2, 9, -0.6), V(i * 6.2, 13.8, -0.6), V(0, 15.4, -0.6), 5, 0.4, 0.4, 1)
			put(m, o, V(0.5, 6, 0.4), C(i * 9.4, 7.5, -1.5), 2)
		end
		halo(m, o, C(0, 19.4, 0), 2.6, 14, 0.4)
		Kit.light(float(gem(m, o, 1.7, C(0, 19.4, 0), 2), 1, 0), 16)
	end,
	tree = function(m, t, k) -- clipped trees in white pots
		rod(m, t, 2 * k, 4 * k, V(0, 1 * k, 0), 6)
		rod(m, t, 0.5, 4.5 * k, V(0, 2 * k, 0), 3)
		rod(m, t, 10 * k, 0.8 * k, V(0, 6 * k, 0), 7)
		for i, w in { 5.6, 4.2, 2.8 } do
			ball(m, t, w * k, V(0, (4.6 + i * 2.9) * k, 0), 1, M.Grass).CanCollide = false
			rod(m, t, 0.3, (w + 0.3) * k, V(0, (4.6 + i * 2.9) * k, 0), 2)
		end
	end,
	lantern = function(m, t)
		put(m, t, V(2, 0.8, 2), C(0, 0.4, 0), 3)
		put(m, t, V(0.9, 5, 0.9), C(0, 3, 0), 6)
		halo(m, t, C(0, 7, 0), 1.2, 8, 0.25)
		return gem(m, t, 1, C(0, 7, 0), 2)
	end,
	fire = function(m, t) -- candles
		for k = 0, 2 do rod(m, t, 1, 6.6 - k * 1.8, V(0, 0.5 + k, 0), if k % 2 == 0 then 6 else 3) end
		each(6, function(way, i)
			local h = 2.4 + i % 3
			rod(m, t * way, h, 0.9, V(1.9, 2 + h / 2, 0), 6)
			float(put(m, t * way, V(0.5, 1.2, 0.5), C(1.9, 2.9 + h, 0), 2), 1, 0.1)
		end)
		rod(m, t, 5.4, 1.3, V(0, 5.6, 0), 6)
		return float(put(m, t, V(0.9, 2.2, 0.9), C(0, 9.6, 0), 2), 1, 0.15)
	end,
	top = function(m, o)
		floor(m, o)
		for i = -1, 1, 2 do
			put(m, o, V(1.2, 9, 16), C(i * 8.6, 5, 0), 6)
			for _, z in { -5, 0, 5 } do -- coloured windows and buttresses
				put(m, o, V(1.4, 5.4, 2.2), C(i * 8.6, 5.2, z), if z == 0 then 1 else 2)
				put(m, o, V(3, 1, 0.9), C(i * 10.2, 6.6, z + 2.5) * A(0, 0, i * -0.7), 5)
			end
			put(m, o, V(4.6, 15, 4.6), C(i * 9.6, 8, 8), 6) -- two bell towers
			put(m, o, V(1.4, 5, 0.3), C(i * 9.6, 11, 10.4), 2)
			put(m, o, V(5.4, 0.8, 5.4), C(i * 9.6, 15.6, 8), 3)
			cone(m, o, V(i * 9.6, 16, 8), 9, 4.4, 0.4, 5, 3)
			put(m, o, V(11.4, 0.9, 17.5), C(i * 4.4, 13, -0.6) * A(0, 0, i * -0.82), 3) -- steep roof
			put(m, o, V(3.4, 8, 1.2), C(i * 5.4, 4.6, 8.4), 6)
		end
		put(m, o, V(17, 9, 1.2), C(0, 5, -8.2), 6)
		put(m, o, V(17, 0.8, 17), C(0, 9.4, 0), 5)
		put(m, o, V(10, 6.4, 1.2), C(0, 12.4, 8), 6)
		halo(m, o, C(0, 12.6, 8.8), 2.4, 14, 0.4) -- the round window over the door
		for i = 0, 5 do put(m, o, V(0.35, 4.4, 0.3), C(0, 12.6, 8.7) * A(0, 0, i * PI / 6), 2) end
		cone(m, o, V(0, 16.4, -3), 9, 3.6, 0.4, 5, 3)
		halo(m, o, C(0, 26, -3), 1.8, 10, 0.3)
		return gem(m, o, 2, C(0, 7, -5.6), 2)
	end,
}

-- DEMON: a black castle with claws, teeth and an eye --------------------------------------------------------------------------------------
local function eye(m: Instance, o: CFrame, at: CFrame, k: number): Part
	for i = -1, 1, 2 do
		put(m, o, V(4 * k, 0.7 * k, 1.2 * k), at * C(-0.9 * k, i * 1.1 * k, 0) * A(0, 0, i * 0.45), 4)
		put(m, o, V(4 * k, 0.7 * k, 1.2 * k), at * C(0.9 * k, i * 1.1 * k, 0) * A(0, 0, i * -0.45), 4)
	end
	put(m, o, V(3.4, 1.5, 0.6) * k, at, 1)
	put(m, o, V(0.6, 1.9, 0.9) * k, at, 4)
	return put(m, o, V(2, 1.8, 0.7) * k, at * C(0, 0, 0), 2)
end
Styles.demon = {
	rgb(176, 36, 58), rgb(244, 70, 92), rgb(120, 24, 42), rgb(52, 42, 54), rgb(98, 80, 94), rgb(156, 134, 148), rgb(104, 60, 62),
	rough = M.Basalt, fine = M.Slate, square = true, gem = "splinter",
	bay = function(m, o, w, i) -- teeth, a claw over them
		put(m, o, V(w, 0.9, 1.2), C(0, -0.4, 0), 4)
		for k = -2, 2 do cone(m, o, V(k * w / 5, -3 - k % 2 * 0.7, 0), 2.4 + k % 2 * 0.7, 0.2, 1.1, 2, 6) end
		horn(m, o, V(i * 3, 0, 0), V(i * 3, 0.6, -4.4), V(i * 3, 5.4, -3.6), 3, 1.5, 0.35, 4)
	end,
	tower = function(m, t, top)
		shaft(m, t, top, 5.6)
		for q = 0, 3 do
			local s = t * A(0, q * PI / 2, 0)
			horn(m, s, V(3, 0, 3), V(3.6, top * 0.5, 3.6), V(2.9, top, 2.9), 4, 1.3, 1, 4) -- veins up the corners
			put(m, s, V(0.4, top * 0.5, 0.3), C(0, top * 0.45, 2.85), 1)
			horn(m, s * A(0, PI / 4, 0), V(4, top - 1, 0), V(8, top + 2, 0), V(4.8, top + 8.5, 0), 5, 1.8, 0.4, 4) -- claws
			eye(m, t, A(0, q * PI / 2, 0) * C(0, top - 3, 3), 0.7)
		end
		put(m, t, V(7.4, 1.2, 7.4), C(0, top + 0.4, 0), 3)
		cone(m, t, V(0, top + 1, 0), 8, 4, 0.5, 5, 5, false, 0.3)
	end,
	gate = function(m, o) -- jaws
		for i = -1, 1, 2 do
			put(m, o, V(4.6, 10, 4.6), C(i * 10, 5, 0), 5)
			horn(m, o, V(i * 10, 9, 0), V(i * 9, 16, 0), V(0, 16.4, 0), 6, 3.4, 3, 4)
			horn(m, o, V(i * 8, 16, 0), V(i * 15, 18, 0), V(i * 12, 25, 0), 6, 2.2, 0.4, 5)
			for k = 0, 3 do cone(m, o, V(i * (1.1 + k * 1.9), 11.2 - k * 0.35, 0), 3 + k % 2 * 0.8, 0.25, 1.2, 3, 6) end -- teeth
			for k = 0, 1 do cone(m, o, V(i * (7.8 + k * 1.4), 9.8, -2), 2.4, 1, 0.2, 2, 6) end
			eye(m, o, C(i * 4.6, 17.4, -1.6) * A(0, 0, i * 0.3), 0.75)
		end
		Kit.light(put(m, o, V(13, 0.4, 1.4), C(0, 14.4, 0), 1), 16)
	end,
	tree = function(m, t, k, side) -- dead and twisted
		rod(m, t, 0.8, 7 * k, V(0, 0.4, 0), 4)
		rod(m, t, 0.3, 5.6 * k, V(0, 0.8, 0), 1)
		horn(m, t, V(0, 0, 0), V(side * 3, 5, 1) * k, V(0, 9, 0) * k, 5, 1.8 * k, 0.9 * k, 4)
		each(6, function(way, i)
			horn(m, t * way, V(0, 5.6 + i * 0.6, 0) * k, V(3.4, 6.6 + i * 0.5, 0) * k, V(4 - i % 2, 11 + i % 3, 0) * k, 4, 0.7 * k, 0.25 * k, 4)
			if i % 2 == 0 then float(gem(m, t * way, 0.9 * k, C(V(3, 8.6 - i * 0.3, 0) * k), 2), 0.6, 0.3) end
		end)
	end,
	lantern = function(m, t) -- a claw that holds a light
		put(m, t, V(2.2, 0.8, 2.2), C(0, 0.4, 0), 4)
		put(m, t, V(0.9, 4.4, 0.9), C(0, 2.8, 0), 5)
		each(3, function(way) horn(m, t * way, V(0.3, 4.8, 0), V(2.2, 5.8, 0), V(0.8, 8.2, 0), 3, 0.6, 0.25, 4) end)
		return float(gem(m, t, 1.2, C(0, 6.6, 0), 2), 1, 0.1)
	end,
	fire = function(m, t) -- a hand out of the ground
		rod(m, t, 0.4, 7, V(0, 0.2, 0), 1)
		horn(m, t, V(0, 0, 0), V(0.4, 2, 0), V(0, 4, 0), 2, 2.4, 2.8, 4)
		each(5, function(way, i) horn(m, t * way, V(1, 4, 0), V(4.6, 5.6 + i % 2, 0), V(2.2, 9.4 + i % 2, 0), 4, 1.1, 0.4, 4) end)
		each(4, function(way, i) around(put(m, t * way, V(1.1, 2.8, 1.1), C(0.8, 6.8 + i % 2, 0) * A(0.3, 0, 0.4), 1 + i % 2), t.Position, 1.4) end)
		return ball(m, t, 2.2, V(0, 6.4, 0), 2)
	end,
	top = function(m, o)
		floor(m, o)
		for i = -1, 1, 2 do
			for _, z in { -8, 8 } do
				put(m, o, V(3.6, 12, 3.6), C(i * 10.4, 6.5, z), 5)
				cone(m, o, V(i * 10.4, 12.4, z), 8, 3.4, 0.4, 4, 4, false, 0.4)
				horn(m, o, V(i * 10.4, 9, z), V(i * 16, 12, z), V(i * 14.4, 19, z), 4, 1.5, 0.4, 4)
			end
			put(m, o, V(1.4, 8.4, 13), C(i * 10.4, 4.8, 0), 4)
			put(m, o, V(1.6, 5, 0.6), C(i * 10.4, 5, -2.4), 1)
			put(m, o, V(1.6, 5, 0.6), C(i * 10.4, 5, 2.4), 1)
		end
		put(m, o, V(18, 8.4, 1.4), C(0, 4.8, -8.4), 4)
		put(m, o, V(23, 1.4, 18), C(0, 9.6, 0), 3)
		for i = 0, 3 do put(m, o, V(14 - i * 2.4, 3, 11 - i * 1.8), C(0, 11.8 + i * 2.8, 0) * A(0, i * 0.12, 0), if i % 2 == 0 then 5 else 4) end
		for i = -1, 1, 2 do
			horn(m, o, V(i * 3, 20, 0), V(i * 13, 22, 0), V(i * 7, 31, 0), 8, 2.6, 0.5, 4) -- great horns
			horn(m, o, V(i * 2.6, 19.6, 1), V(i * 7, 21, 2), V(i * 4, 26.4, 1.4), 5, 1.6, 0.4, 3)
			eye(m, o, C(0, 15.4, i * 5.6), 1.7)
		end
		each(5, function(way) put(m, o * way, V(0.4, 9, 0.4), C(4.4, 15.4, 0) * A(0, 0, 0.14), 1) end)
		return ball(m, o, 3, V(0, 22.6, 0), 2)
	end,
}

-- THE THIEF: the cathedral of light in dark blue stone, its windows and halos burn with his blue energy --------------------
Styles.void = table.clone(Styles.light)
for i, color in { rgb(56, 146, 255), rgb(150, 220, 255), rgb(34, 60, 150), rgb(28, 40, 88), rgb(70, 92, 146), rgb(128, 156, 208), rgb(84, 108, 170) } do Styles.void[i] = color end

return Styles
