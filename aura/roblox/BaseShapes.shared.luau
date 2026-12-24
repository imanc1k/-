-- What stands on a base: every thing of TycoonData.ITEMS as a function that puts it together out of parts. Only TycoonServer builds with it.
-- `o` is the place of the thing: its x/z on the base, the floor of its storey. Parts with the attribute Tone take the colours of the hero (1 glow, 2 bright glow, 3 roofs).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any

local STONE, DARK, LIGHT, ROOF = Color3.fromRGB(122, 126, 146), Color3.fromRGB(54, 58, 76), Color3.fromRGB(205, 205, 214), Color3.fromRGB(30, 98, 104)
local THEMES: { [string]: { Color3 } } = { -- by the chosen hero: glow, bright glow, roofs
	normal = { Color3.fromRGB(225, 145, 35), Color3.fromRGB(245, 180, 70), ROOF },
	dragon = { Color3.fromRGB(225, 70, 15), Color3.fromRGB(245, 125, 35), Color3.fromRGB(140, 32, 28) },
	ice = { Color3.fromRGB(35, 125, 225), Color3.fromRGB(85, 185, 250), Color3.fromRGB(32, 74, 150) },
	atom = { Color3.fromRGB(135, 40, 220), Color3.fromRGB(190, 90, 250), Color3.fromRGB(78, 34, 128) },
	demon = { Color3.fromRGB(200, 20, 60), Color3.fromRGB(255, 80, 120), Color3.fromRGB(70, 8, 26) },
	bolt = { Color3.fromRGB(225, 170, 20), Color3.fromRGB(255, 225, 90), Color3.fromRGB(60, 44, 140) },
	water = { Color3.fromRGB(15, 130, 215), Color3.fromRGB(70, 205, 255), Color3.fromRGB(10, 66, 140) },
	earth = { Color3.fromRGB(190, 115, 40), Color3.fromRGB(240, 180, 95), Color3.fromRGB(98, 58, 28) },
	wind = { Color3.fromRGB(60, 200, 155), Color3.fromRGB(150, 250, 210), Color3.fromRGB(24, 108, 98) },
	light = { Color3.fromRGB(235, 170, 55), Color3.fromRGB(255, 230, 150), Color3.fromRGB(178, 126, 48) },
	poison = { Color3.fromRGB(95, 185, 20), Color3.fromRGB(170, 245, 70), Color3.fromRGB(80, 30, 116) },
}

-- Building ----------------------------------------------------------------------------------
local function block(parent: Instance, origin: CFrame, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = origin * at
	p.Color = color
	p.Material = material or Enum.Material.Slate
	p.CanTouch = false -- the pads are watched by TycoonServer: no work for the engine
	p.CastShadow = size.X * size.Y * size.Z > 12 -- eight bases with small shadows are too much for a phone
	p.Parent = parent
	return p
end
local function drum(parent: Instance, origin: CFrame, height: number, width: number, at: Vector3, color: Color3, material: Enum.Material?): Part -- standing cylinder
	local p = block(parent, origin, Vector3.new(height, width, width), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function glow(p: Part, tone: number): Part -- takes the hero's colour
	p.Material = Enum.Material.Neon
	p.Color = THEMES.normal[tone]
	p.CastShadow = false
	p:SetAttribute("Tone", tone)
	return p
end
local function roof(m: Instance, o: CFrame, size: Vector3, at: CFrame): Part
	local p = block(m, o, size, at, ROOF)
	p:SetAttribute("Tone", 3)
	return p
end
local function float(p: Part, spin: number, bob: number): Part -- turned by the clients
	p.CanCollide = false
	p:SetAttribute("Spin", spin)
	p:SetAttribute("Bob", bob)
	return p
end
local function light(p: BasePart, range: number, strong: number?) -- many weak ones add up
	local l = Instance.new("PointLight")
	l.Range, l.Brightness = range, strong or 0.6
	l.Color = p.Color
	l.Parent = p
end
local V, C = Vector3.new, CFrame.new
local DIAMOND = CFrame.Angles(math.rad(45), 0, math.rad(35.3)) -- a cube standing on its corner

local function generator(m: Instance, o: CFrame, tier: number)
	local size = 1.8 + tier * 0.35
	drum(m, o, 1, 9, V(0, 0.5, 0), DARK)
	drum(m, o, 0.8, 7.4, V(0, 1.4, 0), STONE)
	glow(drum(m, o, 0.2, 7.8, V(0, 1.05, 0), DARK), 1)
	for i = -1, 1, 2 do -- claws holding the crystal
		for j = -1, 1, 2 do
			local claw = CFrame.new(i * 2.6, 0, j * 2.2)
			block(m, o, V(0.9, 4, 0.9), claw * C(0, 3.4, 0) * CFrame.Angles(j * -0.14, 0, i * 0.14), LIGHT, Enum.Material.Marble)
			glow(block(m, o, V(0.7, 0.9, 0.7), claw * C(-i * 0.32, 5.7, -j * 0.32), DARK), 2)
		end
	end
	local crystal = float(glow(block(m, o, Vector3.one * size, C(0, 4.6, 0) * DIAMOND, DARK), 2), 1.2, 0.35)
	light(crystal, 12, 0.4)
	float(glow(block(m, o, Vector3.one * size * 0.4, C(0, 7 + tier * 0.25, 0) * DIAMOND, DARK), 1), -2, 0.5)
	block(m, o, V(2.6, 0.5, 4.2), C(0, 1.9, -5) * CFrame.Angles(math.rad(-12), 0, 0), DARK, Enum.Material.Metal) -- chute to the belt
end

local EMBLEM: { [string]: (Instance, CFrame) -> () } = {
	wave = function(m, o) -- three rising crescents
		for i = 1, 3 do
			for k = -3, 3 do
				local a, r = k * 0.27, 1.6 + i * 0.75
				float(glow(block(m, o, V(0.85, 0.5 + i * 0.16, 0.45), C(0, 3.4 + i * 0.75, 0) * CFrame.Angles(0, a, 0) * C(0, 0, 1.6 - r) * CFrame.Angles(0.4, 0, 0), DARK), if i == 2 then 1 else 2), 0, 0.3)
			end
		end
	end,
	rain = function(m, o) -- spears falling from above
		for i, at in { { 0, 6.2, 0 }, { -1.6, 5, 0.8 }, { 1.5, 4.7, -0.7 }, { 0.6, 4, 1.6 }, { -0.8, 3.8, -1.5 } } do
			local spear = C(at[1], at[2], at[3]) * CFrame.Angles(0, 0, 0.3)
			float(glow(block(m, o, V(0.32, 3, 0.32), spear, DARK), 1 + i % 2), 0, 0.4)
			float(glow(block(m, o, V(0.62, 0.62, 0.62), spear * C(0, -1.6, 0) * DIAMOND, DARK), 2), 0, 0.4)
		end
	end,
	skill = function(m, o) -- whirl
		for i = 1, 16 do
			local ball = glow(block(m, o, Vector3.one * (0.4 + i * 0.045), C(0, 2.3 + i * 0.3, 0) * CFrame.Angles(0, i * 0.75, 0) * C(0.5 + i * 0.13, 0, 0), DARK), 1 + i % 2)
			ball.Shape = Enum.PartType.Ball
			float(ball, 2.4, 0)
			ball:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
	ult = function(m, o) -- sun with satellites
		local sun = glow(block(m, o, Vector3.one * 3.2, C(0, 5.2, 0), DARK), 1)
		sun.Shape = Enum.PartType.Ball
		light(float(sun, 0, 0.3), 20)
		for i = 1, 12 do
			local ball = glow(block(m, o, Vector3.one * (if i % 3 == 0 then 1 else 0.5), C(0, 5.2, 0) * CFrame.Angles(0, i * math.pi / 6, 0) * C(3.1, 0, 0), DARK), 2)
			ball.Shape = Enum.PartType.Ball
			float(ball, 1.5, 0.3)
			ball:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
	four = function(m, o) -- two crossed rings
		for ring = -1, 1, 2 do
			for i = 1, 14 do
				local link = float(glow(block(m, o, V(0.4, 0.4, 1.25), C(0, 5.2, 0) * CFrame.Angles(0, 0, ring * 0.6) * CFrame.Angles(0, i * math.pi / 7, 0) * C(2.6 + ring * 0.25, 0, 0), DARK), if ring > 0 then 1 else 2), ring * 1.5, 0)
				link:SetAttribute("Around", o * V(0, 0, 0))
			end
		end
		light(float(glow(block(m, o, Vector3.one * 1.3, C(0, 5.2, 0) * DIAMOND, DARK), 2), 2, 0.25), 14)
	end,
	five = function(m, o) -- a crown of flames round a great crystal
		light(float(glow(block(m, o, V(1.5, 3.6, 1.5), C(0, 5.4, 0) * CFrame.Angles(0, 0.4, 0), DARK), 2), 1.2, 0.35), 16)
		for i = 1, 7 do
			local tooth = C(0, 0, 0) * CFrame.Angles(0, i * 2 * math.pi / 7, 0) * C(2.7, 0, 0)
			for k = 0, 2 do
				local piece = float(glow(block(m, o, V(0.9 - k * 0.25, 1.3, 0.7 - k * 0.18), tooth * C(k * 0.32, 2.5 + k * 1.15, 0) * CFrame.Angles(0, 0, -0.28), DARK), 1 + k % 2), -0.7, 0)
				piece:SetAttribute("Around", o * V(0, 0, 0))
			end
		end
	end,
}
local function shrine(m: Instance, o: CFrame, kind: string)
	drum(m, o, 0.8, 12, V(0, 0.4, 0), DARK)
	glow(drum(m, o, 0.2, 11.2, V(0, 0.85, 0), DARK), 1)
	drum(m, o, 0.6, 10.4, V(0, 1.05, 0), STONE)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local x, z = math.cos(a) * 4.7, math.sin(a) * 4.7
		drum(m, o, 7, 1.1, V(x, 4.6, z), LIGHT, Enum.Material.Marble)
		block(m, o, V(1.7, 0.6, 1.7), C(x, 8.3, z), DARK)
		glow(block(m, o, V(0.8, 0.8, 0.8), C(x, 9.2, z) * DIAMOND, DARK), 2)
	end
	for i = 0, 3 do -- ring on the columns
		roof(m, o, V(6.7, 0.6, 0.9), CFrame.Angles(0, i * math.pi / 2, 0) * C(0, 8.3, 3.32))
	end
	EMBLEM[kind](m, o)
end

local H, BACK, FRONT, LEVEL = Data.SIZE / 2, Data.BACK, Data.FRONT, Data.LEVEL
local TALL = LEVEL * 2 + 1 -- the towers at the back
local WOOD = Color3.fromRGB(96, 68, 54)

-- A floor of the house, its top at the height of `o`, with one hole for the stairs {x0, x1, z0, z1}.
local function slab(m: Instance, o: CFrame, hole: { number }, color: Color3, material: Enum.Material)
	local w, z0, z1 = H - 1.2, FRONT, BACK - 1.2
	local function plate(x0: number, x1: number, a: number, b: number)
		block(m, o, V(x1 - x0, 0.4, b - a), C((x0 + x1) / 2, -0.2, (a + b) / 2), color, material)
		block(m, o, V(x1 - x0, 0.6, b - a), C((x0 + x1) / 2, -0.7, (a + b) / 2), DARK)
	end
	plate(-w, w, z0, hole[3])
	plate(-w, w, hole[4], z1)
	plate(-w, hole[1], hole[3], hole[4])
	plate(hole[2], w, hole[3], hole[4])
	roof(m, o, V(w * 2 + 3, 0.7, 2.2), C(0, -0.35, z0 - 0.9) * CFrame.Angles(-0.2, 0, 0)) -- eaves towards the arena
	glow(block(m, o, V(w * 2 + 0.4, 0.3, 0.3), C(0, -0.8, z0 - 0.1), DARK), 1)
	for i = -1, 1, 2 do -- lamps under the ceiling
		for _, z in { 0, 30 } do glow(block(m, o, V(9, 0.25, 1), C(i * 13, -1.1, z), DARK), 2).CanCollide = false end
		light(block(m, o, V(3, 0.3, 3), C(i * 13, -1.1, 10), DARK), 34, 0.45)
	end
end
local function rail(m: Instance, o: CFrame, a: Vector3, b: Vector3) -- low fence between two points of a floor
	local long = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b)
	block(m, o, V(0.5, 0.4, long), cf * C(0, 3, 0), LIGHT, Enum.Material.Marble)
	glow(block(m, o, V(0.2, 0.2, long), cf * C(0, 1.6, 0), DARK), 1)
	for i = 0, math.ceil(long / 9) do block(m, o, V(0.7, 3.2, 0.7), cf * C(0, 1.6, -long / 2 + long * i / math.ceil(long / 9)), DARK) end
end
local function stairs(m: Instance, o: CFrame, s: any) -- a smooth ramp to walk on, the steps are only seen. `o`: the floor below
	local foot, top = V(s.foot[1], 0, s.foot[2]), V(s.top[1], LEVEL, s.top[2])
	local cf = CFrame.lookAt((foot + top) / 2, top)
	local long = (top - foot).Magnitude
	block(m, o, V(s.wide, 1, long + 0.6), cf * C(0, -0.5, 0), DARK)
	for i = 1, 13 do
		local step = block(m, o, V(s.wide - 0.2, 0.5, 1.4), CFrame.lookAt(foot:Lerp(top, (i - 0.5) / 13), V(top.X, foot:Lerp(top, (i - 0.5) / 13).Y, top.Z)), LIGHT, Enum.Material.Marble)
		step.CanCollide = false
		step.CastShadow = false
	end
	for i = -1, 1, 2 do
		glow(block(m, o, V(0.4, 0.5, long), cf * C(i * (s.wide / 2 + 0.1), 0.3, 0), DARK), 1)
		roof(m, o, V(0.6, 0.5, long), cf * C(i * (s.wide / 2 + 0.1), 3, 0))
		for k = -2, 2 do block(m, o, V(0.4, 3, 0.4), cf * C(i * (s.wide / 2 + 0.1), 1.4, k * long / 5), LIGHT, Enum.Material.Marble) end
	end
end
local function curved(m: Instance, o: CFrame, w: number, d: number, y: number) -- roof of a pagoda with raised corners
	roof(m, o, V(w * 0.72, 0.9, d * 0.72), C(0, y + 1.5, 0))
	for q = 0, 3 do
		local side = CFrame.Angles(0, q * math.pi / 2, 0)
		local long, deep = if q % 2 == 0 then w else d, if q % 2 == 0 then d else w
		roof(m, o, V(long * 0.86, 0.7, deep * 0.2), side * C(0, y + 0.9, deep * 0.4) * CFrame.Angles(0.32, 0, 0))
		glow(block(m, o, V(long * 0.86, 0.25, 0.3), side * C(0, y + 0.25, deep * 0.495), DARK), 1)
	end
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			local at = V(i * w * 0.47, y + 1, j * d * 0.47)
			roof(m, o, V(1.6, 0.7, math.min(w, d) * 0.26), CFrame.lookAt(at, V(0, y - 0.6, 0)) * CFrame.Angles(0.12, 0, 0))
			glow(block(m, o, Vector3.one * 0.8, C(i * w * 0.53, y + 1.9, j * d * 0.53) * DIAMOND, DARK), 2)
		end
	end
end
local function ring(m: Instance, o: CFrame, at: CFrame, radius: number, count: number, thick: number, tone: number, spin: number)
	for i = 1, count do
		local link = float(glow(block(m, o, V(thick, thick, radius * 2 * math.pi / count * 0.82), at * CFrame.Angles(0, i * 2 * math.pi / count, 0) * C(radius, 0, 0), DARK), tone), spin, 0)
		link:SetAttribute("Around", o * V(0, 0, 0))
	end
end
local SHAPES: { [string]: (Instance, CFrame) -> () } = {
	walls = function(m, o)
		local function wall(cf: CFrame, length: number)
			block(m, o, V(length, 5, 1.2), cf * C(0, 2.5, 0), LIGHT, Enum.Material.Marble)
			block(m, o, V(length, 1.1, 1.7), cf * C(0, 0.55, 0), DARK)
			roof(m, o, V(length, 0.5, 1.8), cf * C(0, 5.2, 0))
			glow(block(m, o, V(length, 0.25, 1.35), cf * C(0, 3.7, 0), DARK), 1)
		end
		wall(C(0, 0, BACK - 0.6), Data.SIZE)
		for i = -1, 1, 2 do
			wall(C(i * (H - 0.6), 0, (BACK - H) / 2) * CFrame.Angles(0, math.pi / 2, 0), H + BACK)
			wall(C(i * 19.5, 0, 0.6 - H), 21)
			for _, z in { -10, 10, 30 } do -- lamps
				block(m, o, V(2, 6.4, 2), C(i * (H - 0.6), 3.2, z), DARK)
				glow(block(m, o, Vector3.one * 1.1, C(i * (H - 0.6), 7.2, z) * DIAMOND, DARK), 2)
			end
		end
	end,
	gate = function(m, o)
		for i = -1, 1, 2 do
			drum(m, o, 14, 1.8, V(i * 8.2, 7, 0), LIGHT, Enum.Material.Marble)
			drum(m, o, 1.4, 2.8, V(i * 8.2, 0.7, 0), DARK)
			glow(drum(m, o, 0.4, 2.1, V(i * 8.2, 9.4, 0), DARK), 1)
			roof(m, o, V(5, 1.1, 2.6), C(i * 10.6, 14.9, 0) * CFrame.Angles(0, 0, i * 0.16)) -- raised tips
		end
		roof(m, o, V(17, 1.1, 2.6), C(0, 14.5, 0))
		glow(block(m, o, V(17, 0.3, 2), C(0, 13.8, 0), DARK), 1)
		block(m, o, V(18.5, 0.9, 1.2), C(0, 11, 0), STONE)
		light(float(glow(block(m, o, Vector3.one * 1.5, C(0, 12.4, 0) * DIAMOND, DARK), 2), 1.5, 0), 16)
	end,
	towers = function(m, o) -- low ones at the entrance, high ones at the back: they hold the storeys that come later
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local t = C(i * (H - 2.5), 0, if j < 0 then 2.5 - H else BACK - 2.5)
				local top = if j < 0 then 11 else TALL
				block(m, o, V(6, top, 6), t * C(0, top / 2, 0), LIGHT, Enum.Material.Marble)
				block(m, o, V(6.8, 1.6, 6.8), t * C(0, 0.8, 0), DARK)
				for y = 8.6, top, 10 do glow(block(m, o, V(6.2, 0.35, 6.2), t * C(0, y, 0), DARK), 1) end
				for k = 0, 1 do -- pagoda roofs
					roof(m, o, V(9 - k * 2.4, 0.7, 9 - k * 2.4), t * C(0, top + 0.3 + k * 3.1, 0))
					block(m, o, V(6.4 - k * 2, 0.8, 6.4 - k * 2), t * C(0, top + 1 + k * 3.1, 0), DARK)
					local w = 4.2 - k * 1.6
					glow(block(m, o, V(w, 1.7, w), t * C(0, top + 2.2 + k * 2.9, 0), DARK), 1)
					for q = 0, 3 do block(m, o, V(0.45, 1.75, 0.45), t * CFrame.Angles(0, q * math.pi / 2, 0) * C(w / 2, top + 2.2 + k * 2.9, w / 2), DARK) end
				end
				drum(m, o, 2.6, 0.4, t * V(0, top + 7, 0), LIGHT, Enum.Material.Marble)
			end
		end
	end,
	boost = function(m, o) -- arches that hurry the energy along the belt
		for _, x in { -17.5, -6.5, 6.5, 17.5 } do
			for j = -1, 1, 2 do
				block(m, o, V(1, 4.6, 1), C(x, 2.3, j * 2.5), LIGHT, Enum.Material.Marble)
				glow(block(m, o, V(1.2, 0.35, 1.2), C(x, 3.5, j * 2.5), DARK), 1)
				glow(block(m, o, V(2, 0.12, 0.4), C(x - math.sign(x) * 0.5, 0.78, j * 0.62) * CFrame.Angles(0, j * math.sign(x) * 0.7, 0), DARK), 2) -- arrows on the belt
			end
			roof(m, o, V(1.8, 0.6, 6.8), C(x, 4.9, 0))
			float(glow(block(m, o, Vector3.one * 0.95, C(x, 6.2, 0) * DIAMOND, DARK), 2), 2.6, 0.2)
		end
	end,
	heart = function(m, o)
		drum(m, o, 0.7, 9, V(0, 0.35, 0), DARK)
		glow(drum(m, o, 0.2, 8.2, V(0, 0.75, 0), DARK), 1)
		drum(m, o, 0.8, 6, V(0, 1, 0), STONE)
		light(float(glow(block(m, o, Vector3.one * 4, C(0, 9, 0) * DIAMOND, DARK), 2), 0.8, 0.6), 34)
		for i = 1, 8 do
			local shard = float(glow(block(m, o, V(0.7, 1.9, 0.7), C(0, 9, 0) * CFrame.Angles(0, i * math.pi / 4, 0) * C(5, 0, 0), DARK), 1), -1, 0.6)
			shard:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
	path = function(m, o) -- lanterns along the road to the arena
		for k = 0, 3 do
			for i = -1, 1, 2 do
				local at = C(i * 7, -0.5, -39 - k * 13)
				block(m, o, V(2.2, 0.8, 2.2), at * C(0, 0.4, 0), DARK)
				block(m, o, V(0.8, 5, 0.8), at * C(0, 3, 0), LIGHT, Enum.Material.Marble)
				local lamp = glow(block(m, o, V(1.7, 1.7, 1.7), at * C(0, 6, 0), DARK), 2)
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
				drum(m, o, 1, 8 * k, t * V(0, 0.4, 0), DARK)
				block(m, o, V(1.5, 7, 1.5) * k, t * C(0.4, 3.6 * k, 0) * CFrame.Angles(0, 0, -0.14), WOOD, Enum.Material.Wood)
				block(m, o, V(0.9, 5, 0.9) * k, t * C(-0.6 * k, 8 * k, 0) * CFrame.Angles(0, 0, 0.6), WOOD, Enum.Material.Wood)
				block(m, o, V(0.9, 5, 0.9) * k, t * C(2.2 * k, 8.4 * k, 0.6) * CFrame.Angles(0.2, 0, -0.5), WOOD, Enum.Material.Wood)
				for n, b in { { 0.6, 12.2, 0, 7.4 }, { -3.4, 10.4, 0.8, 5.8 }, { 4.2, 10.8, 0.4, 6 }, { 0.8, 10.6, -3.2, 5.2 }, { 0.2, 10.4, 3.4, 5.4 } } do
					local leaf = block(m, o, Vector3.one * b[4] * k, t * C(b[1] * k, b[2] * k, b[3] * k), DARK, Enum.Material.Grass)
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
			block(m, o, V(4.6, 1.2, 4.6), at * C(0, 0.6, 0), DARK)
			drum(m, o, 4, 2, at * V(0, 3, 0), LIGHT, Enum.Material.Marble)
			drum(m, o, 1.4, 5.6, at * V(0, 5.6, 0), DARK, Enum.Material.Metal)
			glow(drum(m, o, 0.3, 5, at * V(0, 6.35, 0), DARK), 1)
			for k = 0, 5 do
				local flame = float(glow(block(m, o, V(1.3, 3.4 - k % 2, 1.3), at * CFrame.Angles(0, k * math.pi / 3, 0) * C(1.1, 7.4 + k % 3 * 0.6, 0) * CFrame.Angles(0.3, 0, 0.5), DARK), 1 + k % 2), 1.6, 0.5)
				flame:SetAttribute("Around", o * (at * V(0, 0, 0)))
				if k == 0 then light(flame, 22) end
			end
		end
	end,
	heal = function(m, o) -- a pool: whoever stands in it is healed (TycoonServer)
		drum(m, o, 0.5, 12, V(0, 0.25, 0), DARK)
		local water = glow(drum(m, o, 0.2, 10, V(0, 0.5, 0), DARK), 1)
		water.Transparency = 0.25
		for q = 0, 5 do
			local a = q * math.pi / 3
			block(m, o, V(1.6, 1.4, 1.6), C(math.cos(a) * 5.6, 0.7, math.sin(a) * 5.6) * CFrame.Angles(0, -a, 0), STONE)
			float(glow(block(m, o, Vector3.one * 0.7, C(math.cos(a) * 5.6, 2.4, math.sin(a) * 5.6) * DIAMOND, DARK), 2), 1.4, 0.3)
		end
		light(float(glow(block(m, o, V(3.4, 1.1, 1.1), C(0, 9, 0), DARK), 2), 1, 0.4), 18) -- a cross above it
		float(glow(block(m, o, V(1.1, 3.4, 1.1), C(0, 9, 0), DARK), 2), 1, 0.4)
	end,
	floor2 = function(m, o)
		local up = o * C(0, LEVEL, 0)
		slab(m, up, { -4.9, 4.9, 31.5, 41.5 }, WOOD, Enum.Material.WoodPlanks)
		stairs(m, o, Data.STAIRS[1])
		rail(m, up, V(-4.9, 0, 31.5), V(4.9, 0, 31.5))
		for i = -1, 1, 2 do
			rail(m, up, V(i * 5.2, 0, 31.5), V(i * 5.2, 0, 41))
			for _, spot in { { 7, -13 }, { 27.6, -13 }, { 6.4, 12.4 }, { 27.6, 14.5 }, { 7.6, 31.5 }, { 27.6, 31.5 } } do -- columns that carry it
				drum(m, o, LEVEL - 1, 1.7, V(i * spot[1], LEVEL / 2 - 0.5, spot[2]), LIGHT, Enum.Material.Marble)
				block(m, o, V(2.6, 0.9, 2.6), C(i * spot[1], 0.45, spot[2]), DARK)
				glow(block(m, o, V(2.3, 0.4, 2.3), C(i * spot[1], LEVEL - 1.6, spot[2]), DARK), 1)
			end
		end
		block(m, up, V(48, 0.7, 3.4), C(0, 0.35, Data.BELT), DARK, Enum.Material.Metal) -- a second belt, its light falls down into the vault
		for i = -1, 1, 2 do glow(block(m, up, V(48, 0.25, 0.3), C(0, 0.8, Data.BELT + i * 1.7), DARK), 1) end
		local fall = glow(drum(m, o, LEVEL - 5, 1.6, V(0, LEVEL / 2 + 2.4, Data.BELT), DARK), 2)
		fall.Transparency, fall.CanCollide = 0.35, false
	end,
	rooms = function(m, o) -- open walls: columns, a balcony, beams
		local z1 = BACK - 1.8
		for i = -1, 1, 2 do
			local x = i * (H - 1.8)
			rail(m, o, V(x, 0, FRONT + 0.6), V(x, 0, z1 - 4))
			for _, z in { FRONT + 0.8, 1, 15, 29 } do
				drum(m, o, LEVEL - 1, 1.5, V(x, LEVEL / 2 - 0.5, z), LIGHT, Enum.Material.Marble)
				glow(block(m, o, V(2.1, 0.4, 2.1), C(x, LEVEL - 2.4, z), DARK), 1)
			end
			block(m, o, V(1.2, 1.2, z1 - FRONT), C(x, LEVEL - 1.6, (z1 + FRONT) / 2), DARK)
			drum(m, o, LEVEL - 1, 1.5, V(i * 10, LEVEL / 2 - 0.5, FRONT + 0.8), LIGHT, Enum.Material.Marble)
			glow(block(m, o, V(2.1, 0.4, 2.1), C(i * 10, LEVEL - 2.4, FRONT + 0.8), DARK), 1)
		end
		rail(m, o, V(1.8 - H, 0, FRONT + 0.6), V(H - 1.8, 0, FRONT + 0.6))
		rail(m, o, V(5 - H, 0, z1), V(H - 5, 0, z1))
		block(m, o, V(H * 2 - 3, 1.2, 1.2), C(0, LEVEL - 1.6, FRONT + 0.8), DARK)
		block(m, o, V(H * 2 - 3, 1.2, 1.2), C(0, LEVEL - 1.6, z1), DARK)
		block(m, o, V(9, 0.12, 24), C(0, 0.06, -1), DARK, Enum.Material.Fabric) -- carpet
		for i = -1, 1, 2 do glow(block(m, o, V(0.3, 0.14, 24), C(i * 4.7, 0.07, -1), DARK), 1) end
	end,
	hall = function(m, o) -- ten stones, one for each element: TycoonServer lights those the owner has
		for n, kind in Heroes.order do
			local i = if n % 2 == 1 then -1 else 1
			local at = C(i * 22, 0, -10 + (n - 1) // 2 * 4.4)
			block(m, o, V(3.2, 1, 3.2), at * C(0, 0.5, 0), DARK)
			block(m, o, V(2, 4.2, 2), at * C(0, 3, 0), STONE)
			for _, piece in { { V(2.3, 0.35, 2.3), C(0, 2, 0) }, { V(2.3, 0.35, 2.3), C(0, 4.2, 0) } } do
				block(m, o, piece[1], at * piece[2], DARK):SetAttribute("Element", kind)
			end
			local stone = float(block(m, o, Vector3.one * 1.5, at * C(0, 6.8, 0) * DIAMOND, DARK), 1.2, 0.3)
			stone.Name = "Stone"
			stone:SetAttribute("Element", kind)
		end
	end,
	banners = function(m, o) -- hang from the balcony into the yard
		for _, x in { -22, -13.5, 13.5, 22 } do
			local at = C(x, 0, FRONT - 1.4)
			block(m, o, V(5, 0.5, 0.5), at * C(0, 3.4, 0), LIGHT, Enum.Material.Metal)
			roof(m, o, V(4.2, 9, 0.2), at * C(0, -1.2, 0)).Material = Enum.Material.Fabric
			for i = -1, 1, 2 do
				roof(m, o, V(1.5, 1.5, 0.2), at * C(i * 1.05, -5.7, 0) * CFrame.Angles(0, 0, math.pi / 4)).Material = Enum.Material.Fabric
				glow(block(m, o, V(0.2, 9, 0.26), at * C(i * 1.8, -1.2, 0), DARK), 1)
			end
			glow(block(m, o, V(1.7, 1.7, 0.3), at * C(0, -0.4, 0) * CFrame.Angles(0, 0, math.pi / 4), DARK), 2)
			block(m, o, V(1, 1, 0.36), at * C(0, -0.4, 0) * CFrame.Angles(0, 0, math.pi / 4), DARK)
		end
	end,
	throne = function(m, o) -- looks at the hall
		for k = 0, 2 do block(m, o, V(10 - k * 2, 0.5, 7.5 - k * 1.5), C(0, 0.25 + k * 0.5, -k * 0.4), if k % 2 == 0 then DARK else STONE) end
		block(m, o, V(4, 1.2, 3), C(0, 2.1, -1), DARK)
		roof(m, o, V(3.4, 0.4, 2.6), C(0, 2.8, -0.9))
		block(m, o, V(4, 7, 0.9), C(0, 5, -2.4) * CFrame.Angles(-0.08, 0, 0), DARK)
		roof(m, o, V(3, 5.4, 0.3), C(0, 5, -1.9) * CFrame.Angles(-0.08, 0, 0))
		for i = -1, 1, 2 do
			block(m, o, V(0.9, 2.2, 3), C(i * 2.3, 2.9, -1), LIGHT, Enum.Material.Marble)
			glow(block(m, o, Vector3.one * 0.8, C(i * 2.3, 4.5, 0.2) * DIAMOND, DARK), 2)
			for k = 0, 3 do glow(block(m, o, V(0.6, 4.6 - k * 0.7, 0.4), C(i * (0.7 + k * 0.95), 9 - k * 0.8, -2.8) * CFrame.Angles(0, 0, i * (-0.12 - k * 0.24)), DARK), 1 + k % 2) end -- rays behind it
		end
		light(float(glow(block(m, o, Vector3.one * 1.3, C(0, 9.2, -2.2) * DIAMOND, DARK), 2), 1, 0.2), 16)
	end,
	roof = function(m, o)
		local up = o * C(0, LEVEL, 0)
		slab(m, up, { 15.6, 24.5, 32.4, 39.6 }, STONE, Enum.Material.Marble)
		stairs(m, o, Data.STAIRS[2])
		rail(m, up, V(15.4, 0, 32.2), V(15.4, 0, 39.8))
		rail(m, up, V(15.4, 0, 32.2), V(24.1, 0, 32.2))
		rail(m, up, V(15.4, 0, 39.8), V(24.1, 0, 39.8))
		local x, z1 = H - 1.8, BACK - 1.8
		for i = -1, 1, 2 do
			rail(m, up, V(i * x, 0, FRONT + 0.6), V(i * x, 0, z1 - 4))
			rail(m, up, V(i * x, 0, FRONT + 0.6), V(i * 5, 0, FRONT + 0.6)) -- open in the middle: from there one jumps
			for _, z in { FRONT + 0.6, 14 } do glow(block(m, up, Vector3.one * 1.3, C(i * x, 4.6, z) * DIAMOND, DARK), 2) end
		end
		rail(m, up, V(5 - H, 0, z1), V(H - 5, 0, z1))
	end,
	portal = function(m, o) -- a ring on every storey (TycoonServer moves whoever stands in it)
		for k = 0, #Data.STAIRS do
			local at = o * C(0, k * LEVEL, 0)
			drum(m, at, 0.4, 9, V(0, 0.2, 0), DARK)
			glow(drum(m, at, 0.2, 7.4, V(0, 0.38, 0), DARK), 1)
			for i = 0, 15 do
				local a = i * math.pi / 8
				glow(block(m, at, V(0.7, 1.75, 0.7), C(math.cos(a) * 4, 5 + math.sin(a) * 4, 3) * CFrame.Angles(0, 0, a), DARK), 1 + i % 2).CanCollide = false
			end
			local veil = glow(drum(m, at, 0.1, 7.4, V(0, 0, 0), DARK), 2)
			veil.CFrame = at * C(0, 5, 3) * CFrame.Angles(0, math.pi / 2, 0)
			veil.Transparency, veil.CanCollide = 0.6, false
		end
	end,
	launch = function(m, o) -- a pad that throws him to the arena (TycoonClient)
		drum(m, o, 0.5, 8, V(0, 0.25, 0), DARK)
		glow(drum(m, o, 0.2, 7, V(0, 0.47, 0), DARK), 1)
		drum(m, o, 0.2, 5.4, V(0, 0.52, 0), DARK)
		for k = 0, 2 do
			for i = -1, 1, 2 do glow(block(m, o, V(2.4, 0.2, 0.7), C(i * 0.8, 0.6, 1.5 - k * 1.5) * CFrame.Angles(0, i * -0.75, 0), DARK), 2) end -- arrows forward
		end
		for i = -1, 1, 2 do
			block(m, o, V(1, 3.6, 1), C(i * 4.4, 1.8, -1.5), LIGHT, Enum.Material.Marble)
			float(glow(block(m, o, Vector3.one, C(i * 4.4, 4.6, -1.5) * DIAMOND, DARK), 2), 2.4, 0.3)
		end
	end,
	pagoda = function(m, o)
		block(m, o, V(26, 0.5, 21), C(0, 0.25, 0), DARK)
		block(m, o, V(24.5, 0.3, 19.5), C(0, 0.6, 0), WOOD, Enum.Material.WoodPlanks)
		for i = -1, 1, 2 do
			for _, z in { -8.6, 0, 8.6 } do
				drum(m, o, 9, 1.4, V(i * 11, 5, z), LIGHT, Enum.Material.Marble)
				glow(block(m, o, V(2, 0.35, 2), C(i * 11, 8.6, z), DARK), 1)
			end
		end
		block(m, o, V(25, 0.8, 20), C(0, 9.7, 0), DARK)
		curved(m, o, 34, 28, 9.8)
		for q = 0, 3 do -- lit windows of the upper part
			glow(block(m, o, V(if q % 2 == 0 then 12 else 9.6, 3.4, 0.4), CFrame.Angles(0, q * math.pi / 2, 0) * C(0, 13.6, if q % 2 == 0 then 4.8 else 6), DARK), 1)
			for k = -2, 2 do block(m, o, V(0.5, 3.6, 0.6), CFrame.Angles(0, q * math.pi / 2, 0) * C(k * (if q % 2 == 0 then 3 else 2.4), 13.6, if q % 2 == 0 then 4.9 else 6.1), DARK) end
		end
		block(m, o, V(11.8, 4, 9.4), C(0, 13.6, 0), DARK)
		curved(m, o, 21, 17, 15.6)
		block(m, o, V(6, 3, 5), C(0, 19, 0), DARK)
		curved(m, o, 12, 10, 20.4)
		drum(m, o, 6, 0.7, V(0, 25, 0), LIGHT, Enum.Material.Marble)
		light(glow(block(m, o, V(4, 0.4, 4), C(0, 9.1, 0), DARK), 2), 26)
	end,
	beam = function(m, o)
		for k, wide in { 1.4, 3.6 } do
			local ray = glow(drum(m, o, 170, wide, V(0, 28 + 85, 0), DARK), 3 - k)
			ray.Transparency, ray.CanCollide = if k == 1 then 0.25 else 0.75, false
		end
		ring(m, o, C(0, 27.5, 0), 3.4, 8, 0.5, 2, 1.8)
	end,
	core = function(m, o) -- hangs over the pagoda, the whole map sees it
		light(float(glow(block(m, o, Vector3.one * 5.5, C(0, 37, 0) * DIAMOND, DARK), 2), 0.7, 0.5), 50)
		ring(m, o, C(0, 37, 0) * CFrame.Angles(0.4, 0, 0.2), 8, 14, 0.9, 1, 0.9)
		ring(m, o, C(0, 37, 0) * CFrame.Angles(-0.5, 0, 0.4), 11, 18, 0.7, 2, -0.6)
		for i = 1, 6 do
			local shard = float(glow(block(m, o, V(1.1, 3.4, 1.1), C(0, 37, 0) * CFrame.Angles(0, i * math.pi / 3, 0) * C(14.5, 0, 0), DARK), 1), 0.4, 1)
			shard:SetAttribute("Around", o * V(0, 0, 0))
		end
	end,
}
for i = 1, 10 do SHAPES["gen" .. i] = function(m, o) generator(m, o, math.min(i, 5)) end end
for kind in EMBLEM do SHAPES[kind] = function(m, o) shrine(m, o, kind) end end


return { themes = THEMES, stone = STONE, dark = DARK, diamond = DIAMOND, block = block, drum = drum, glow = glow, float = float, light = light, list = SHAPES }
