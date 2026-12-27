-- The pets: one for each element. They come out of eggs, walk or fly beside their owner and bring some coins more; in a fight they do nothing.
-- Read by the server (TycoonServer: eggs, bonus, save), by the clients (PetClient shows them, PetMenu is the window) and by the tests.
-- Attributes of the player: `Pet` = the one that is with him, `Pets` = all he has, as "dragon:2,ice:1" (kind:level).
-- To give somebody an egg from another server script: ServerStorage.TycoonEgg:Invoke(player, "coin" | "shard") -> the kind, or nil when he has everything from it or his save has not come yet.
local Pets = {}

Pets.TOP = 5 -- the highest level. The same pet once more brings a level
Pets.ORDER = { "ice", "wind", "water", "poison", "earth", "bolt", "dragon", "atom", "light", "demon" }
-- bonus: per cent more coins at level 1, every level brings one more. way: how it comes along. tall: up to its highest point
Pets.list = {
	ice = { name = "Пингвин", egg = "coin", bonus = 5, way = "waddle", tall = 2.84, color = Color3.fromRGB(125, 215, 255) },
	wind = { name = "Сова", egg = "coin", bonus = 5, way = "fly", tall = 2.7, color = Color3.fromRGB(150, 255, 220) },
	water = { name = "Аксолотль", egg = "coin", bonus = 5, way = "walk", tall = 2.15, color = Color3.fromRGB(110, 190, 255) },
	poison = { name = "Лягушка", egg = "coin", bonus = 5, way = "hop", tall = 2.3, color = Color3.fromRGB(170, 255, 80) },
	earth = { name = "Черепаха", egg = "coin", bonus = 5, way = "walk", tall = 2.45, color = Color3.fromRGB(255, 185, 95) },
	bolt = { name = "Лиса", egg = "coin", bonus = 5, way = "walk", tall = 2.65, color = Color3.fromRGB(255, 225, 90) },
	dragon = { name = "Дракончик", egg = "shard", bonus = 11, way = "fly", tall = 2.78, color = Color3.fromRGB(255, 135, 50) },
	atom = { name = "Робокот", egg = "shard", bonus = 11, way = "walk", tall = 2.5, color = Color3.fromRGB(90, 255, 215) },
	light = { name = "Единорог", egg = "shard", bonus = 11, way = "fly", tall = 2.76, color = Color3.fromRGB(255, 225, 130) },
	demon = { name = "Вампирчик", egg = "shard", bonus = 11, way = "fly", tall = 2.7, color = Color3.fromRGB(205, 110, 255) },
} :: { [string]: any }
-- The eggs. One for coins costs more each time; everybody in it who is not at the highest level yet has the same chance.
Pets.EGGS = {
	coin = { name = "ЯЙЦО СТИХИЙ", shape = "EggCoin", price = 5000, grow = 1.18, color = Color3.fromRGB(255, 200, 70) },
	shard = { name = "ЯЙЦО ЗАТМЕНИЯ", shape = "EggShard", price = 50, grow = 1, color = Color3.fromRGB(196, 107, 255) },
} :: { [string]: any }

type Have = { [string]: number }
function Pets.inside(egg: string, have: Have): { string } -- who can still come out of it
	local out = {}
	for _, kind in Pets.ORDER do
		if Pets.list[kind].egg == egg and (have[kind] or 0) < Pets.TOP then table.insert(out, kind) end
	end
	return out
end
function Pets.price(egg: string, have: Have): number
	local e, opened = Pets.EGGS[egg], 0
	for kind, level in have do if Pets.list[kind].egg == egg then opened += level end end
	local price = e.price * e.grow ^ opened
	local round = 10 ^ math.max(math.floor(math.log10(price)) - 1, 0)
	return math.floor(price / round + 0.5) * round -- two digits that count
end
function Pets.bonus(kind: string?, level: number?): number -- per cent
	return if kind and Pets.list[kind] and level and level > 0 then Pets.list[kind].bonus + math.min(level, Pets.TOP) - 1 else 0
end
function Pets.write(have: Have): string
	local out = {}
	for _, kind in Pets.ORDER do if have[kind] then table.insert(out, `{kind}:{have[kind]}`) end end
	return table.concat(out, ",")
end
function Pets.read(text: any): Have
	local out: Have = {}
	if type(text) ~= "string" then return out end
	for kind, level in string.gmatch(text, "(%w+):(%d+)") do
		if Pets.list[kind] then out[kind] = math.clamp(tonumber(level) :: number, 1, Pets.TOP) end
	end
	return out
end

-- The bodies (src/pet_meshes.py): for each piece the joint it turns round, and from there to the middle of its shape. They look along -Z and stand on Y = 0.
Pets.PIECES = {
	dragon = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.000, 0.680, 0.046) }, Head = { Vector3.new(0.000, 1.120, 0.000), Vector3.new(0.001, 0.807, -0.140) }, Lids = { Vector3.new(0.000, 1.120, 0.000), Vector3.new(-0.001, 0.663, -0.587) }, WingL = { Vector3.new(-0.360, 1.020, 0.420), Vector3.new(-0.449, 0.242, 0.105) }, WingR = { Vector3.new(0.360, 1.020, 0.420), Vector3.new(0.447, 0.245, 0.107) }, Tail = { Vector3.new(0.000, 0.420, 0.460), Vector3.new(0.000, 0.347, 0.435) }, LegFL = { Vector3.new(-0.290, 0.340, -0.060), Vector3.new(-0.016, -0.096, -0.079) }, LegFR = { Vector3.new(0.290, 0.340, -0.060), Vector3.new(0.014, -0.093, -0.072) } },
	ice = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.001, 0.660, -0.011) }, Head = { Vector3.new(0.000, 1.100, 0.000), Vector3.new(-0.000, 0.842, -0.126) }, Lids = { Vector3.new(0.000, 1.100, 0.000), Vector3.new(0.000, 0.620, -0.675) }, WingL = { Vector3.new(-0.470, 1.000, 0.000), Vector3.new(-0.152, -0.260, -0.018) }, WingR = { Vector3.new(0.470, 1.000, 0.000), Vector3.new(0.153, -0.262, -0.021) }, LegFL = { Vector3.new(-0.240, 0.220, -0.100), Vector3.new(-0.012, -0.070, -0.050) }, LegFR = { Vector3.new(0.240, 0.220, -0.100), Vector3.new(0.012, -0.070, -0.050) } },
	atom = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.000, 0.685, 0.060) }, Head = { Vector3.new(0.000, 1.000, -0.140), Vector3.new(0.000, 0.711, -0.120) }, Tail = { Vector3.new(0.000, 0.660, 0.660), Vector3.new(-0.021, 0.386, 0.225) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(0.003, -0.210, 0.103) }, LegFL = { Vector3.new(-0.260, 0.500, -0.180), Vector3.new(-0.013, -0.190, -0.049) }, LegFR = { Vector3.new(0.260, 0.500, -0.180), Vector3.new(0.014, -0.188, -0.048) }, LegBL = { Vector3.new(-0.260, 0.500, 0.460), Vector3.new(-0.013, -0.190, -0.049) }, LegBR = { Vector3.new(0.260, 0.500, 0.460), Vector3.new(0.014, -0.188, -0.048) } },
	wind = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.000, 0.680, 0.178) }, Head = { Vector3.new(0.000, 1.120, 0.000), Vector3.new(0.000, 0.756, -0.112) }, Lids = { Vector3.new(0.000, 1.120, 0.000), Vector3.new(0.001, 0.609, -0.649) }, WingL = { Vector3.new(-0.500, 1.020, 0.020), Vector3.new(-0.294, -0.131, 0.072) }, WingR = { Vector3.new(0.500, 1.020, 0.020), Vector3.new(0.294, -0.131, 0.072) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(0.001, -0.275, 0.001) }, LegFL = { Vector3.new(-0.240, 0.200, -0.120), Vector3.new(-0.012, -0.064, -0.051) }, LegFR = { Vector3.new(0.240, 0.200, -0.120), Vector3.new(0.012, -0.065, -0.049) } },
	water = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.560, 0.200) }, Head = { Vector3.new(0.000, 0.840, -0.160), Vector3.new(-0.000, 0.587, -0.141) }, Lids = { Vector3.new(0.000, 0.840, -0.160), Vector3.new(0.000, 0.459, -0.590) }, Tail = { Vector3.new(0.000, 0.560, 0.700), Vector3.new(0.001, 0.128, 0.298) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.005, 0.409, -0.147) }, LegFL = { Vector3.new(-0.320, 0.400, -0.160), Vector3.new(-0.016, -0.139, -0.047) }, LegFR = { Vector3.new(0.320, 0.400, -0.160), Vector3.new(0.015, -0.139, -0.048) }, LegBL = { Vector3.new(-0.320, 0.400, 0.500), Vector3.new(-0.016, -0.139, -0.047) }, LegBR = { Vector3.new(0.320, 0.400, 0.500), Vector3.new(0.015, -0.139, -0.048) } },
	poison = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.001, 0.550, 0.099) }, Head = { Vector3.new(0.000, 0.820, -0.020), Vector3.new(0.000, 0.695, -0.099) }, Lids = { Vector3.new(0.000, 0.820, -0.020), Vector3.new(-0.000, 0.912, -0.519) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.004, 0.495, -0.026) }, LegFL = { Vector3.new(-0.360, 0.420, -0.260), Vector3.new(-0.018, -0.149, -0.075) }, LegFR = { Vector3.new(0.360, 0.420, -0.260), Vector3.new(0.016, -0.150, -0.073) }, LegBL = { Vector3.new(-0.360, 0.420, 0.300), Vector3.new(-0.092, -0.129, -0.082) }, LegBR = { Vector3.new(0.360, 0.420, 0.300), Vector3.new(0.093, -0.125, -0.081) } },
	earth = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 1.239, 0.358) }, Head = { Vector3.new(0.000, 0.740, -0.360), Vector3.new(0.000, 0.310, -0.289) }, Lids = { Vector3.new(0.000, 0.740, -0.360), Vector3.new(-0.000, 0.432, -0.798) }, Tail = { Vector3.new(0.000, 0.500, 1.000), Vector3.new(-0.000, 0.001, 0.100) }, LegFL = { Vector3.new(-0.440, 0.500, -0.180), Vector3.new(-0.018, -0.167, -0.071) }, LegFR = { Vector3.new(0.440, 0.500, -0.180), Vector3.new(0.017, -0.171, -0.073) }, LegBL = { Vector3.new(-0.440, 0.500, 0.820), Vector3.new(-0.018, -0.167, -0.071) }, LegBR = { Vector3.new(0.440, 0.500, 0.820), Vector3.new(0.017, -0.171, -0.073) } },
	bolt = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.619, 0.081) }, Head = { Vector3.new(0.000, 0.980, -0.160), Vector3.new(0.000, 0.782, -0.181) }, Lids = { Vector3.new(0.000, 0.980, -0.160), Vector3.new(-0.000, 0.512, -0.615) }, Tail = { Vector3.new(0.000, 0.620, 0.620), Vector3.new(-0.119, 0.452, 0.399) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.038, 0.473, 0.100) }, LegFL = { Vector3.new(-0.250, 0.500, -0.180), Vector3.new(-0.010, -0.185, -0.046) }, LegFR = { Vector3.new(0.250, 0.500, -0.180), Vector3.new(0.011, -0.184, -0.045) }, LegBL = { Vector3.new(-0.250, 0.500, 0.460), Vector3.new(-0.010, -0.185, -0.046) }, LegBR = { Vector3.new(0.250, 0.500, 0.460), Vector3.new(0.011, -0.184, -0.045) } },
	light = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.000, 0.680, 0.160) }, Head = { Vector3.new(0.000, 1.040, -0.140), Vector3.new(-0.000, 0.815, 0.024) }, Lids = { Vector3.new(0.000, 1.040, -0.140), Vector3.new(0.001, 0.559, -0.556) }, WingL = { Vector3.new(-0.360, 0.920, 0.240), Vector3.new(-0.406, 0.297, 0.118) }, WingR = { Vector3.new(0.360, 0.920, 0.240), Vector3.new(0.405, 0.298, 0.118) }, Tail = { Vector3.new(0.000, 0.780, 0.660), Vector3.new(-0.002, -0.085, 0.326) }, LegFL = { Vector3.new(-0.250, 0.540, -0.180), Vector3.new(-0.013, -0.207, -0.045) }, LegFR = { Vector3.new(0.250, 0.540, -0.180), Vector3.new(0.013, -0.206, -0.046) }, LegBL = { Vector3.new(-0.250, 0.540, 0.480), Vector3.new(-0.013, -0.208, -0.043) }, LegBR = { Vector3.new(0.250, 0.540, 0.480), Vector3.new(0.013, -0.206, -0.046) } },
	demon = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.001, 0.614, -0.007) }, Head = { Vector3.new(0.000, 1.000, 0.000), Vector3.new(0.000, 0.802, -0.087) }, Lids = { Vector3.new(0.000, 1.000, 0.000), Vector3.new(-0.000, 0.563, -0.596) }, WingL = { Vector3.new(-0.380, 0.840, 0.200), Vector3.new(-0.565, 0.316, 0.076) }, WingR = { Vector3.new(0.380, 0.840, 0.200), Vector3.new(0.569, 0.319, 0.076) }, Tail = { Vector3.new(0.000, 0.420, 0.380), Vector3.new(-0.040, 0.281, 0.298) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.063, 0.334, -0.053) }, LegFL = { Vector3.new(-0.200, 0.240, -0.080), Vector3.new(-0.010, -0.075, -0.048) }, LegFR = { Vector3.new(0.200, 0.240, -0.080), Vector3.new(0.010, -0.074, -0.050) } },
	EggCoin = { Low = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.001, 0.629, -0.000) }, Top = { Vector3.new(0.000, 1.000, 0.000), Vector3.new(0.010, 0.569, 0.000) } },
	EggShard = { Low = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(-0.001, 0.629, -0.000) }, Top = { Vector3.new(0.000, 1.000, 0.000), Vector3.new(0.010, 0.741, -0.001) } },
} :: { [string]: { [string]: { Vector3 } } }
export type Body = { model: Model, parts: { [string]: BasePart }, kind: string, sizes: { [string]: Vector3 }, stretch: number, shut: boolean? }
function Pets.build(shapes: Instance?, kind: string): Body? -- nothing as long as the shapes are not in the place
	local model, parts, sizes = Instance.new("Model"), {}, {}
	model.Name = "Pet"
	for piece in Pets.PIECES[kind] do
		local shape = shapes and shapes:FindFirstChild(`Pet{string.upper(string.sub(kind, 1, 1))}{string.sub(kind, 2)}{piece}`)
		if not shape then
			if piece == "Lids" then continue end -- without them it just does not blink
			return nil
		end
		local p = shape:Clone() :: any
		p.Material, p.Color, p.CastShadow = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), piece == "Body"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = model
		if piece == "Lids" then p.Transparency = 1 end
		parts[piece], sizes[piece] = p, p.Size
	end
	model.PrimaryPart = parts.Body or parts.Low
	return { model = model, parts = parts, kind = kind, sizes = sizes, stretch = 1 }
end
local C, A, sin, cos = CFrame.new, CFrame.Angles, math.sin, math.cos
local V = Vector3.new
-- Where its pieces are: `at` = the floor under it, t = its own time, go = how fast it goes (0..1), look = where the head turns, press = squeezed (< 1) or stretched (> 1) from outside.
-- It also closes the eyes and makes the shapes longer or flatter, so the caller only has to put the pieces there.
function Pets.pose(body: Body, at: CFrame, t: number, go: number, look: number?, press: number?): { [string]: CFrame }
	local pet, out = Pets.list[body.kind], {}
	local way = if pet then pet.way else "egg"
	local rest = 1 - go
	local high, roll, pitch, tall = 0, 0, 0, press or 1
	local step = t * 12 -- of the feet
	local joy = if pet then t % 7.3 else 9 -- now and then, when it stands, it hops twice for joy
	local glad = if joy < 1.1 then math.abs(sin(joy / 1.1 * math.pi * 2)) * rest else 0
	local air = 0 -- 0 on the floor .. 1 at the top of a hop
	if way == "walk" then
		high, roll, pitch = math.abs(sin(step)) * 0.12 * go, sin(step) * 0.05 * go, -0.07 * go
		tall *= 1 + 0.03 * cos(step * 2) * go
	elseif way == "waddle" then
		high, roll, pitch = math.abs(sin(step)) * 0.16 * go, sin(step) * 0.2 * go, -0.1 * go
	elseif way == "hop" then
		air = math.abs(sin(t * 6.5))
		high, pitch = air * 1.1 * go, -0.28 * cos(t * 6.5) * (if sin(t * 6.5) > 0 then 1 else -1) * go
		tall *= 1 + (if air < 0.35 then (air / 0.35 - 1) * 0.2 else (1 - air) * 0.16) * go -- flat when it lands, long when it flies off
	elseif way == "fly" then
		high, roll, pitch = 1.35 + sin(t * 1.9) * 0.16 - sin(t * 9) * 0.05, sin(t * 1.3) * 0.05, -0.24 * go
	end
	if way ~= "fly" and way ~= "egg" then
		high += glad * 0.55
		tall *= 1 + (if glad > 0 then (glad - 0.35) * 0.13 else 0) + sin(t * 2.6) * 0.012 * rest -- it breathes
	end
	local wide = 1 / math.sqrt(tall)
	local base = at * C(0, high, 0) * A(pitch, 0, roll)
	local scale = V(wide, tall, wide)
	local beat = sin(t * (if way == "fly" then 9 + 5 * go else 13))
	for piece, spot in Pets.PIECES[body.kind] do
		local turn = CFrame.identity
		if piece == "Head" or piece == "Lids" then
			turn = A(sin(t * 1.6) * 0.04 - pitch * 0.6 + glad * 0.12, (look or 0) + sin(t * 0.7) * 0.16 * rest, sin(t * 0.9) * 0.07 * rest - roll * 0.7)
		elseif piece == "WingR" or piece == "WingL" then
			local swing = if way == "fly" then beat * 0.55 + 0.12 else 0.12 * rest + (beat * 0.35 + 0.75) * go + glad * 0.9
			turn = A(0, if piece == "WingR" then beat * 0.12 else -beat * 0.12, if piece == "WingR" then swing else -swing)
		elseif piece == "Tail" then
			turn = A(sin(t * 1.7) * 0.07 + pitch * 0.5, sin(t * (2.4 + 6 * go) + glad * 3) * (0.26 + glad * 0.3), 0)
		elseif piece == "Float" then
			turn = if body.kind == "atom" or body.kind == "wind" then A(0, t * 1.6, 0) else C(0, sin(t * 1.7) * 0.12, 0) * A(0, sin(t * 0.8) * 0.25, 0)
		elseif string.sub(piece, 1, 3) == "Leg" then
			local front, left = string.sub(piece, 4, 4) == "F", string.sub(piece, 5, 5) == "L"
			if way == "fly" then turn = A(-0.35 - 0.45 * go + sin(t * 2.3 + (if left then 0.8 else 0)) * 0.16, 0, 0)
			elseif way == "hop" then turn = A((if front then 0.7 else -0.9) * air * go, 0, 0)
			else
				local phase = step + (if front == left then 0 else math.pi) -- crosswise, like a real one
				turn = C(0, math.max(cos(phase), 0) * 0.1 * go, 0) * A(sin(phase) * 0.62 * go, 0, 0)
			end
		end
		local joint, middle = spot[1] * scale, spot[2] * scale
		out[piece] = base * C(joint) * turn * C(middle)
	end
	if math.abs(tall - body.stretch) > 0.012 then
		body.stretch = tall
		for piece, part in body.parts do part.Size = body.sizes[piece] * scale end
	end
	local lids = body.parts.Lids
	if lids then
		local wink = t % 3.7
		local shut = wink < 0.13 or (wink > 0.26 and wink < 0.36 and t % 11 < 3.7) or glad > 0.55
		if shut ~= body.shut then
			body.shut = shut
			lids.Transparency = if shut then 0 else 1
		end
	else
		out.Lids = nil
	end
	return out
end

return Pets
