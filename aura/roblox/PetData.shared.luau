-- The pets: one for each element. They come out of eggs, walk or fly beside their owner and bring some coins more; in a fight they do nothing.
-- Read by the server (TycoonServer: eggs, bonus, save), by the clients (PetClient shows them, PetMenu is the window) and by the tests.
-- Attributes of the player: `Pet` = the one that is with him, `Pets` = all he has, as "dragon:2,ice:1" (kind:level).
-- To give somebody an egg from another server script: ServerStorage.TycoonEgg:Invoke(player, "coin" | "shard") -> the kind, or nil when he has everything from it or his save has not come yet.
local Pets = {}

Pets.TOP = 5 -- the highest level. The same pet once more brings a level
Pets.ORDER = { "ice", "wind", "water", "poison", "earth", "bolt", "dragon", "atom", "light", "demon" }
-- bonus: per cent more coins at level 1, every level brings one more. way: how it comes along. tall: up to the top of the head
Pets.list = {
	ice = { name = "Пингвин", egg = "coin", bonus = 5, way = "hop", tall = 2.5, color = Color3.fromRGB(125, 215, 255) },
	wind = { name = "Сова", egg = "coin", bonus = 5, way = "fly", tall = 2.6, color = Color3.fromRGB(150, 255, 220) },
	water = { name = "Аксолотль", egg = "coin", bonus = 5, way = "hop", tall = 2.1, color = Color3.fromRGB(110, 190, 255) },
	poison = { name = "Лягушка", egg = "coin", bonus = 5, way = "hop", tall = 2.4, color = Color3.fromRGB(170, 255, 80) },
	earth = { name = "Черепаха", egg = "coin", bonus = 5, way = "hop", tall = 2.3, color = Color3.fromRGB(255, 185, 95) },
	bolt = { name = "Лиса", egg = "coin", bonus = 5, way = "hop", tall = 2.8, color = Color3.fromRGB(255, 225, 90) },
	dragon = { name = "Дракончик", egg = "shard", bonus = 11, way = "fly", tall = 3, color = Color3.fromRGB(255, 135, 50) },
	atom = { name = "Робокот", egg = "shard", bonus = 11, way = "hop", tall = 2.6, color = Color3.fromRGB(90, 255, 215) },
	light = { name = "Единорог", egg = "shard", bonus = 11, way = "fly", tall = 3, color = Color3.fromRGB(255, 225, 130) },
	demon = { name = "Вампирчик", egg = "shard", bonus = 11, way = "fly", tall = 2.6, color = Color3.fromRGB(205, 110, 255) },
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
	dragon = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.613, 0.044) }, WingR = { Vector3.new(0.360, 1.020, 0.480), Vector3.new(0.532, 0.220, -0.242) }, WingL = { Vector3.new(-0.360, 1.020, 0.480), Vector3.new(-0.532, 0.220, -0.242) }, Tail = { Vector3.new(-0.120, 0.300, 0.420), Vector3.new(-0.567, 0.552, 0.152) }, Head = { Vector3.new(0.000, 1.240, -0.160), Vector3.new(0.087, 0.897, -0.184) } },
	ice = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.660, 0.074) }, WingR = { Vector3.new(0.550, 1.020, -0.020), Vector3.new(0.148, -0.241, -0.187) }, WingL = { Vector3.new(-0.550, 1.020, -0.020), Vector3.new(-0.199, -0.097, -0.249) }, Head = { Vector3.new(0.000, 1.260, -0.100), Vector3.new(-0.060, 0.765, -0.128) } },
	atom = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.610, 0.022) }, Head = { Vector3.new(0.000, 1.240, -0.100), Vector3.new(-0.056, 0.700, -0.062) }, Tail = { Vector3.new(-0.100, 0.250, 0.450), Vector3.new(-0.404, 0.537, 0.239) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(0.008, -0.323, 0.000) } },
	wind = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.602, 0.149) }, WingR = { Vector3.new(0.540, 1.020, 0.050), Vector3.new(0.223, -0.401, -0.041) }, WingL = { Vector3.new(-0.540, 1.020, 0.050), Vector3.new(-0.223, -0.401, -0.041) }, Head = { Vector3.new(0.000, 1.240, -0.100), Vector3.new(-0.106, 0.726, -0.103) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(0.000, -0.680, -0.015) } },
	water = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.471, 0.068) }, Tail = { Vector3.new(0.000, 0.500, 0.650), Vector3.new(-0.313, 0.187, 0.400) }, Head = { Vector3.new(0.000, 0.860, -0.220), Vector3.new(0.081, 0.596, -0.068) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.002, 0.347, -0.303) } },
	poison = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.491, -0.001) }, Head = { Vector3.new(0.000, 0.940, -0.120), Vector3.new(-0.032, 0.687, -0.035) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.008, 0.493, -0.324) } },
	earth = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 1.158, 0.344) }, Head = { Vector3.new(0.000, 0.440, -0.780), Vector3.new(0.033, 0.497, -0.067) } },
	bolt = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.644, -0.024) }, Head = { Vector3.new(0.000, 1.240, -0.100), Vector3.new(-0.024, 0.856, -0.154) }, Tail = { Vector3.new(-0.120, 0.280, 0.450), Vector3.new(-0.482, 0.678, 0.340) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(0.025, 0.473, -0.250) } },
	light = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.635, -0.024) }, WingR = { Vector3.new(0.400, 0.860, 0.360), Vector3.new(0.415, 0.268, -0.159) }, WingL = { Vector3.new(-0.400, 0.860, 0.360), Vector3.new(-0.415, 0.268, -0.159) }, Head = { Vector3.new(0.000, 1.240, -0.100), Vector3.new(-0.018, 0.902, -0.059) }, Tail = { Vector3.new(-0.100, 0.360, 0.450), Vector3.new(-0.453, 0.008, 0.303) } },
	demon = { Body = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.608, -0.007) }, WingR = { Vector3.new(0.420, 0.840, 0.300), Vector3.new(0.673, 0.227, -0.186) }, WingL = { Vector3.new(-0.420, 0.840, 0.300), Vector3.new(-0.673, 0.227, -0.186) }, Tail = { Vector3.new(-0.050, 0.300, 0.460), Vector3.new(-0.482, 0.367, 0.209) }, Head = { Vector3.new(0.000, 1.080, -0.100), Vector3.new(0.162, 0.739, -0.064) }, Float = { Vector3.new(0.000, 0.900, 0.000), Vector3.new(-0.021, 0.252, -0.342) } },
	EggCoin = { Low = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.620, 0.000) }, Top = { Vector3.new(0.000, 1.000, 0.000), Vector3.new(0.000, 0.725, 0.000) } },
	EggShard = { Low = { Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.024, 0.620, -0.004) }, Top = { Vector3.new(0.000, 1.000, 0.000), Vector3.new(0.000, 0.881, 0.000) } },
} :: { [string]: { [string]: { Vector3 } } }
export type Body = { model: Model, parts: { [string]: BasePart }, kind: string }
function Pets.build(shapes: Instance?, kind: string): Body? -- nothing as long as the shapes are not in the place
	local model, parts = Instance.new("Model"), {}
	model.Name = "Pet"
	for piece in Pets.PIECES[kind] do
		local shape = shapes and shapes:FindFirstChild(`Pet{string.upper(string.sub(kind, 1, 1))}{string.sub(kind, 2)}{piece}`)
		if not shape then return nil end
		local p = shape:Clone() :: any
		p.Material, p.Color, p.CastShadow = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), piece == "Body"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = model
		parts[piece] = p
	end
	model.PrimaryPart = parts.Body or parts.Low
	return { model = model, parts = parts, kind = kind }
end
local C, A, sin = CFrame.new, CFrame.Angles, math.sin
-- Where its pieces are: `at` = the floor under it, t = its own time, go = how fast it goes (0..1), look = where the head turns
function Pets.pose(body: Body, at: CFrame, t: number, go: number, look: number?): { [string]: CFrame }
	local pet, out = Pets.list[body.kind], {}
	local fly = pet ~= nil and pet.way == "fly"
	local beat = sin(t * (if fly then 8 + 5 * go else 9)) -- of the wings
	local hop = if fly then 0 else math.abs(sin(t * 7.5)) * go
	local base = if pet then at * C(0, if fly then 1.5 + sin(t * 1.9) * 0.2 else hop * 0.75, 0) * A(if fly then -0.22 * go else -0.16 * go * math.cos(t * 15), 0, if fly then sin(t * 1.3) * 0.05 else sin(t * 7.5) * 0.07 * go) else at
	for piece, spot in Pets.PIECES[body.kind] do
		local turn = CFrame.identity
		if piece == "Head" then turn = A(sin(t * 1.6) * 0.04 + hop * 0.1, (look or 0) + sin(t * 0.7) * 0.16, sin(t * 0.9) * 0.05)
		elseif piece == "WingR" or piece == "WingL" then
			local swing = if fly then beat * 0.5 + 0.1 else (beat * 0.5 + 0.45) * go
			turn = A(0, 0, if piece == "WingR" then swing else -swing)
		elseif piece == "Tail" then turn = A(sin(t * 1.7) * 0.06, sin(t * (2.2 + 3 * go)) * 0.24, 0)
		elseif piece == "Float" then turn = if body.kind == "atom" or body.kind == "wind" then A(0, t * 1.6, 0) else C(0, sin(t * 1.7) * 0.12, 0) end
		out[piece] = base * C(spot[1]) * turn * C(spot[2])
	end
	return out
end

return Pets
