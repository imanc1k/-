-- Bases, coins, buying and saving. The client only shows things: every coin is counted here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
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
local MOST = 1e12 -- more coins nobody can have
local AUTOSAVE, LOCK = 60, 100 -- seconds; a save younger than LOCK that belongs to another server is still in use

local remote = Instance.new("RemoteEvent")
remote.Name = "Tycoon"
remote.Parent = ReplicatedStorage
local world = Instance.new("Folder")
world.Name = "Tycoon"
world.Parent = workspace

type Base = { index: number, origin: CFrame, model: Model, builds: Folder, pads: Folder, owner: Player? }
type Profile = { player: Player, coins: number, bank: number, owned: { [string]: boolean }, heroes: { [string]: boolean }, settings: { [string]: any }, income: number, base: Base?, on: string?, collected: number, canSave: boolean, ready: boolean }
local bases: { Base } = {}
local profiles: { [Player]: Profile } = {}

-- Building ----------------------------------------------------------------------------------
local function block(parent: Instance, origin: CFrame, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = origin * at
	p.Color = color
	p.Material = material or Enum.Material.Slate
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
local function light(p: BasePart, range: number)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness = range, 1.2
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
	light(crystal, 14)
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

local H = Data.SIZE / 2
local SHAPES: { [string]: (Instance, CFrame) -> () } = {
	walls = function(m, o)
		local function wall(cf: CFrame, length: number)
			block(m, o, V(length, 5, 1.2), cf * C(0, 2.5, 0), LIGHT, Enum.Material.Marble)
			block(m, o, V(length, 1.1, 1.7), cf * C(0, 0.55, 0), DARK)
			roof(m, o, V(length, 0.5, 1.8), cf * C(0, 5.2, 0))
			glow(block(m, o, V(length, 0.25, 1.35), cf * C(0, 3.7, 0), DARK), 1)
		end
		wall(C(0, 0, H - 0.6), Data.SIZE)
		for i = -1, 1, 2 do
			wall(C(i * (H - 0.6), 0, 0) * CFrame.Angles(0, math.pi / 2, 0), Data.SIZE)
			wall(C(i * 19.5, 0, 0.6 - H), 21)
			for _, z in { -10, 10 } do -- lamps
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
	towers = function(m, o)
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				local t = C(i * (H - 2.5), 0, j * (H - 2.5))
				block(m, o, V(6, 11, 6), t * C(0, 5.5, 0), LIGHT, Enum.Material.Marble)
				block(m, o, V(6.8, 1.6, 6.8), t * C(0, 0.8, 0), DARK)
				glow(block(m, o, V(6.2, 0.35, 6.2), t * C(0, 8.6, 0), DARK), 1)
				for k = 0, 1 do -- pagoda roofs
					roof(m, o, V(9 - k * 2.4, 0.7, 9 - k * 2.4), t * C(0, 11.3 + k * 3.1, 0))
					block(m, o, V(6.4 - k * 2, 0.8, 6.4 - k * 2), t * C(0, 12 + k * 3.1, 0), DARK)
					local w = 4.2 - k * 1.6
					glow(block(m, o, V(w, 1.7, w), t * C(0, 13.2 + k * 2.9, 0), DARK), 1)
					for q = 0, 3 do block(m, o, V(0.45, 1.75, 0.45), t * CFrame.Angles(0, q * math.pi / 2, 0) * C(w / 2, 13.2 + k * 2.9, w / 2), DARK) end
				end
				drum(m, o, 2.6, 0.4, t * V(0, 18, 0), LIGHT, Enum.Material.Marble)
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
}
for i = 1, 5 do SHAPES["gen" .. i] = function(m, o) generator(m, o, i) end end
for kind in EMBLEM do SHAPES[kind] = function(m, o) shrine(m, o, kind) end end

local function paint(base: Base)
	local theme = THEMES[(base.owner and base.owner:GetAttribute("Hero")) or "normal"] or THEMES.normal
	for _, p in base.model:GetDescendants() do
		local tone = p:IsA("BasePart") and p:GetAttribute("Tone")
		if not tone then continue end
		p.Color = theme[tone]
		local l = p:FindFirstChildOfClass("PointLight")
		if l then l.Color = theme[tone] end
	end
end

local function build(base: Base, item: any, fresh: boolean)
	local m = Instance.new("Model")
	m.Name = item.id
	m:SetAttribute("Fresh", fresh)
	SHAPES[item.id](m, base.origin * C(item.x, 0, item.z))
	m.Parent = base.builds
end

-- A sign that always faces the player. It hangs on an upright attachment: offsets of the gui itself follow the part, and the pads lie on their side.
local function board(parent: BasePart, text: string, sub: string, width: number, height: number, coin: boolean)
	local spot = Instance.new("Attachment")
	spot.Name = "BoardSpot"
	spot.Parent = parent
	spot.WorldPosition = parent.Position + V(0, height, 0)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Board"
	gui.Adornee = spot
	gui.Size = UDim2.fromScale(width, width * 0.48)
	gui.MaxDistance = 110
	gui.LightInfluence = 0
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
	card.BackgroundTransparency = 0.12
	card.BorderSizePixel = 0
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.16, 0)
	corner.Parent = card
	local edge = Instance.new("UIStroke")
	edge.Name = "Edge"
	edge.Thickness = 3
	edge.Color = Color3.fromRGB(255, 205, 80)
	edge.Parent = card
	local function label(name: string, line: string, x: number, y: number, w: number, h: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position, l.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled, l.TextWrapped = true, true -- long names take two lines instead of getting tiny
		l.Text = line
		l.TextColor3 = color
		l.Parent = card
		return l
	end
	label("Title", text, 0.05, 0.06, 0.9, 0.42, Color3.new(1, 1, 1))
	label("Price", sub, if coin then 0.25 else 0.05, 0.5, if coin then 0.7 else 0.9, 0.44, Color3.fromRGB(255, 215, 90))
	if coin then
		local disc = Instance.new("Frame")
		disc.Name = "Coin"
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position, disc.Size = UDim2.fromScale(0.15, 0.72), UDim2.fromScale(0.16, 0.333)
		disc.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
		disc.BorderSizePixel = 0
		disc.Parent = card
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = disc
		local rim = Instance.new("UIStroke")
		rim.Thickness = 2
		rim.Color = Color3.fromRGB(170, 105, 10)
		rim.Parent = disc
	end
	gui.Parent = parent
end

local function pads(base: Base, owned: { [string]: boolean })
	for _, item in Data.ITEMS do
		local old = base.pads:FindFirstChild(item.id)
		local open = Data.open(item, owned)
		if old and not open then old:Destroy() end
		if old or not open then continue end
		local pad = drum(base.pads, base.origin, 0.3, 6, V(item.pad[1], 0.15, item.pad[2]), Color3.fromRGB(200, 60, 60), Enum.Material.Neon)
		pad.CastShadow = false
		pad.Name = item.id
		pad:SetAttribute("Price", item.price)
		board(pad, item.name, if item.price == 0 then "БЕСПЛАТНО" else Data.text(item.price), 9, 4.6, item.price > 0)
	end
end

local function ground(index: number): Base -- an empty plot
	local origin = Data.origin(index)
	local model = Instance.new("Model")
	model.Name = "Base" .. index
	block(model, origin, V(Data.SIZE, 1, Data.SIZE), C(0, -0.5, 0), DARK)
	block(model, origin, V(Data.SIZE - 5, 0.1, Data.SIZE - 5), C(0, 0.01, 0), STONE).Material = Enum.Material.Marble
	block(model, origin, V(9, 0.1, 34), C(0, 0.06, -13), DARK) -- carpet from the entrance
	for i = -1, 1, 2 do
		glow(block(model, origin, V(0.3, 0.12, 34), C(i * 4.7, 0.06, -13), DARK), 1)
		glow(block(model, origin, V(0.4, 0.14, Data.SIZE - 5), C(i * (H - 2.5), 0.05, 0), DARK), 1)
		glow(block(model, origin, V(Data.SIZE - 5, 0.14, 0.4), C(0, 0.05, i * (H - 2.5)), DARK), 1)
	end
	local builds, spots = Instance.new("Folder"), Instance.new("Folder")
	builds.Name, spots.Name = "Builds", "Pads"
	builds.Parent, spots.Parent = model, model
	model.Parent = world
	return { index = index, origin = origin, model = model, builds = builds, pads = spots, owner = nil }
end

local function furnish(base: Base, player: Player) -- belt, vault and name of a taken plot
	local m = Instance.new("Model")
	m.Name = "Core"
	local o = base.origin
	block(m, o, V(48, 0.7, 3.4), C(0, 0.35, Data.BELT), DARK, Enum.Material.Metal)
	for i = -1, 1, 2 do glow(block(m, o, V(48, 0.25, 0.3), C(0, 0.8, Data.BELT + i * 1.7), DARK), 1) end
	local v = o * C(Data.VAULT[1], 0, Data.VAULT[2])
	block(m, v, V(5, 1, 5), C(0, 0.5, 0), DARK)
	block(m, v, V(4.4, 3, 4.4), C(0, 2.4, 0), Color3.fromRGB(196, 138, 38), Enum.Material.Metal)
	block(m, v, V(4.8, 0.7, 4.8), C(0, 4.1, 0), DARK)
	light(float(glow(block(m, v, Vector3.one * 1.5, C(0, 6.2, 0) * DIAMOND, DARK), 2), 1.6, 0.3), 14)
	local pad = drum(m, o, 0.3, 7, V(Data.COLLECT[1], 0.15, Data.COLLECT[2]), Color3.fromRGB(235, 180, 40), Enum.Material.Neon)
	pad.Name = "Collect"
	pad.CastShadow = false
	board(pad, "ЗАБРАТЬ", "0", 9, 4.6, true)
	local sign = block(m, o, V(1, 1, 1), C(0, 30, -H), DARK) -- so high that it never stands in front of the base itself
	sign.Name = "Sign"
	sign.Transparency, sign.CanCollide = 1, false
	board(sign, "БАЗА", player.DisplayName, 9.5, 3, false)
	m.Parent = base.model
end

-- Economy --------------------------------------------------------------------------------------
local function show(p: Profile)
	local player = p.player
	player:SetAttribute("Coins", p.coins)
	player:SetAttribute("Bank", math.floor(p.bank))
	player:SetAttribute("Income", p.income)
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Монеты")
	if coins then (coins :: IntValue).Value = p.coins end
end

local function unlock(p: Profile)
	p.income = Data.income(p.owned)
	for _, item in Data.ITEMS do
		if item.unlock then p.player:SetAttribute("Has_" .. item.unlock, p.owned[item.id] == true) end
	end
end

local function buy(p: Profile, base: Base, item: any)
	p.coins -= item.price
	p.owned[item.id] = true
	unlock(p)
	build(base, item, true)
	pads(base, p.owned)
	paint(base)
	show(p)
	remote:FireClient(p.player, "bought", item.id)
end

local function own(p: Profile, kind: string)
	p.heroes[kind] = true
	p.player:SetAttribute("Own_" .. kind, true)
end

local function under(at: Vector3, spot: { number }): boolean
	return math.abs(at.X - spot[1]) < 3.3 and math.abs(at.Z - spot[2]) < 3.3
end

local function walk(p: Profile, base: Base) -- which pad is the player standing on
	local character = p.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then p.on = nil return end
	local at = base.origin:Inverse() * root.Position
	if at.Y < 0 or at.Y > 7 then p.on = nil return end
	if under(at, Data.COLLECT) then
		if p.bank >= 1 and (p.on ~= "collect" or os.clock() - p.collected > 1) then
			local sum = math.floor(p.bank)
			p.bank -= sum
			p.coins += sum
			p.collected = os.clock()
			show(p)
			remote:FireClient(p.player, "collect", sum)
		end
		p.on = "collect"
		return
	end
	for _, item in Data.ITEMS do
		if not Data.open(item, p.owned) or not under(at, item.pad) then continue end
		if p.coins >= item.price then
			buy(p, base, item)
			p.on = item.id
		elseif p.on ~= item.id then
			p.on = item.id
			remote:FireClient(p.player, "poor", item.price - p.coins)
		end
		return
	end
	p.on = nil
end

-- Saving: one server owns a save at a time, so a quick rejoin cannot double or lose coins. ------------------------
local store: any = nil
pcall(function() store = DataStoreService:GetDataStore("Tycoon1") end)

local function load(player: Player): (any, boolean) -- data, may be saved later
	if not store then return nil, false end
	for try = 1, 9 do
		local busy = false
		local ok, data = pcall(function()
			return store:UpdateAsync("p" .. player.UserId, function(old: any)
				local d = if type(old) == "table" then old else {}
				busy = d.session ~= nil and d.session ~= game.JobId and os.time() - (d.time or 0) < LOCK and try < 9
				if busy then return nil end
				d.session, d.time = game.JobId, os.time()
				return d
			end)
		end)
		if ok and not busy then return data, true end
		if not ok then warn("Tycoon load: " .. tostring(data)) end
		if not player.Parent then return nil, false end
		if try == 1 then remote:FireClient(player, "loading") end
		if try < 9 then task.wait(4) end
	end
	return nil, false
end

local function save(p: Profile, leaving: boolean)
	if not p.canSave then return end
	local list, heroes = {}, {}
	for id in p.owned do table.insert(list, id) end
	for kind in p.heroes do table.insert(heroes, kind) end
	local coins = p.coins + math.floor(p.bank)
	for _ = 1, if leaving then 3 else 1 do
		local ok, why = pcall(function()
			store:UpdateAsync("p" .. p.player.UserId, function(old: any)
				if type(old) ~= "table" or old.session ~= game.JobId then return nil end -- another server has taken over
				old.coins, old.items, old.heroes, old.settings, old.time = coins, list, heroes, p.settings, os.time()
				old.session = if leaving then nil else game.JobId
				return old
			end)
		end)
		if ok then return end
		warn("Tycoon save: " .. tostring(why))
		if leaving then task.wait(1) end
	end
end

-- Players -----------------------------------------------------------------------------------------
local function home(p: Profile, character: Model)
	local base = p.base
	if not base then return end
	character:PivotTo(base.origin * C(0, 3.5, -22) * CFrame.Angles(0, math.pi, 0))
	remote:FireClient(p.player, "home", base.index)
end

local function settle(p: Profile) -- give the player a free plot
	if p.base or not p.ready then return end
	for _, base in bases do
		if base.owner then continue end
		base.owner = p.player
		p.base = base
		furnish(base, p.player)
		for _, item in Data.ITEMS do
			if p.owned[item.id] then build(base, item, false) end
		end
		pads(base, p.owned)
		paint(base)
		base.model:SetAttribute("Owner", p.player.UserId)
		p.player:SetAttribute("Base", base.index)
		if p.player.Character then home(p, p.player.Character) end
		return
	end
	remote:FireClient(p.player, "full")
end

local QUALITY = { AUTO = true, LOW = true, MEDIUM = true, HIGH = true, ULTRA = true }
local function configure(p: Profile, wanted: any) -- how rich the effects are, what may shake and flash
	if type(wanted) ~= "table" then return end
	if type(wanted.quality) == "string" and QUALITY[wanted.quality] then p.settings.quality = wanted.quality end
	for _, name in { "shake", "flash" } do
		if type(wanted[name]) == "boolean" then p.settings[name] = wanted[name] end
	end
	for name, value in p.settings do p.player:SetAttribute("Set_" .. name, value) end
end

local function sell(p: Profile, kind: any) -- a hero
	local hero = type(kind) == "string" and Heroes.list[kind]
	if not hero or hero.price <= 0 or p.heroes[kind] then return end
	if p.coins < hero.price then remote:FireClient(p.player, "poor", hero.price - p.coins) return end
	p.coins -= hero.price
	own(p, kind)
	show(p)
	remote:FireClient(p.player, "hero", kind)
	task.spawn(save, p, false) -- a big one: do not wait for the next round
end

remote.OnServerEvent:Connect(function(player: Player, what: any, value: any)
	local p = profiles[player]
	if not p or not p.ready then return end
	if what == "hero" then sell(p, value) elseif what == "settings" then configure(p, value) end
end)

-- What the owner of the game can do for somebody (AdminServer asks). -------------------------------------------------
local function complete(p: Profile) -- everything that can be built
	local new = {}
	for _, item in Data.ITEMS do
		if p.owned[item.id] then continue end
		p.owned[item.id] = true
		table.insert(new, item)
	end
	unlock(p)
	show(p)
	local base = p.base
	if not base then return end -- still waits for a plot: settle builds it
	pads(base, p.owned)
	task.spawn(function() -- one thing jumps out of the ground after the other
		for _, item in new do
			if p.base ~= base or not p.owned[item.id] then return end
			build(base, item, true)
			paint(base)
			task.wait(0.15)
		end
	end)
end
local function restart(p: Profile) -- everything from the beginning, as for somebody who has never been here
	p.coins, p.bank = 0, 0
	table.clear(p.owned)
	for kind in p.heroes do p.player:SetAttribute("Own_" .. kind, nil) end
	table.clear(p.heroes)
	unlock(p)
	show(p)
	p.player:SetAttribute("Hero", nil) -- CombatServer takes the powers away
	local base = p.base
	if not base then return end
	base.builds:ClearAllChildren()
	base.pads:ClearAllChildren()
	pads(base, p.owned)
	paint(base)
	if p.player.Character then home(p, p.player.Character) end
end
local GRANTS: { [string]: (Profile, any) -> () } = {
	coins = function(p, sum)
		p.coins = math.min(p.coins + sum, MOST)
		show(p)
	end,
	base = complete,
	heroes = function(p) for _, kind in Heroes.order do if Heroes.list[kind].price > 0 then own(p, kind) end end end,
	all = function(p)
		complete(p)
		for _, kind in Heroes.order do if Heroes.list[kind].price > 0 then own(p, kind) end end
	end,
	restart = restart,
	home = function(p) if p.player.Character then home(p, p.player.Character) end end,
}
local desk = Instance.new("BindableFunction")
desk.Name = "TycoonAdmin"
desk.OnInvoke = function(player: Player, what: string, value: any, from: Player): string? -- gives back what went wrong
	local p = profiles[player]
	if not p or not p.ready then return "сохранение ещё загружается" end
	GRANTS[what](p, value)
	if what == "home" then return nil end
	if from ~= player then remote:FireClient(player, "gift", { what = what, sum = value, from = from.DisplayName }) end
	if what ~= "coins" then task.spawn(save, p, false) end -- coins may come ten times in a row, they wait for the next round
	return nil
end
desk.Parent = ServerStorage

local function join(player: Player)
	if profiles[player] then return end
	local p: Profile = { player = player, coins = 0, bank = 0, owned = {}, heroes = {}, settings = {}, income = 0, base = nil, on = nil, collected = 0, canSave = false, ready = false }
	profiles[player] = p
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Монеты"
	coins.Parent = stats
	stats.Parent = player
	player.CharacterAdded:Connect(function(character)
		task.wait(0.2) -- after the engine has put it on the common spawn
		if player.Character == character then home(p, character) end
	end)
	local entered = false
	player:GetAttributeChangedSignal("Hero"):Connect(function()
		if p.base then paint(p.base) end
		if entered or not player:GetAttribute("Hero") then return end
		entered = true -- the first hero is picked at the entrance: from there everybody comes to the own base
		if p.base and player.Character then home(p, player.Character) end
	end)
	for name, dummy in { Kills = false, Trained = true } do -- counted by the fight: players and training dummies
		local before = 0
		player:GetAttributeChangedSignal(name):Connect(function()
			local now = player:GetAttribute(name) or 0
			local sum = math.max(now - before, 0) * Data.reward(p.income, dummy)
			before = now
			if sum == 0 or not p.ready then return end
			p.coins += sum
			show(p)
			remote:FireClient(player, "reward", sum)
		end)
	end

	local data, canSave = load(player)
	p.canSave = canSave
	if type(data) == "table" then
		if type(data.coins) == "number" and data.coins >= 0 then p.coins = math.floor(data.coins) end
		for _, id in if type(data.items) == "table" then data.items else {} do
			if Data.byId[id] then p.owned[id] = true end
		end
		for _, kind in if type(data.heroes) == "table" then data.heroes else {} do
			if Heroes.list[kind] then own(p, kind) end
		end
		configure(p, data.settings)
	end
	p.ready = true
	if profiles[player] ~= p then save(p, true) return end -- left while loading: free the save again
	unlock(p)
	show(p)
	settle(p)
	if not canSave then remote:FireClient(player, "nosave") end
end

local function leave(player: Player)
	local p = profiles[player]
	profiles[player] = nil
	if not p then return end
	local base = p.base
	if base then
		p.base = nil
		base.owner = nil
		base.model:SetAttribute("Owner", nil)
		base.builds:ClearAllChildren()
		base.pads:ClearAllChildren()
		local core = base.model:FindFirstChild("Core")
		if core then core:Destroy() end
		paint(base)
		for _, other in profiles do -- someone may be waiting for a plot
			if not other.base and other.ready then settle(other) break end
		end
	end
	if p.ready then save(p, true) end
end

for i = 1, Data.BASES do
	table.insert(bases, ground(i))
	local o = Data.origin(i)
	block(world, o, V(10, 0.12, Data.RING - H - 40), C(0, -0.5, -H - (Data.RING - H - 40) / 2), DARK) -- road to the arena
end
drum(world, C(0, 0, 0), 0.1, 84, V(0, 0.02, 0), STONE)
glow(drum(world, C(0, 0, 0), 0.08, 86, V(0, 0.01, 0), DARK), 1)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do task.spawn(join, player) end

task.spawn(function()
	local last, shown = os.clock(), 0
	while true do
		task.wait(0.15)
		local now = os.clock()
		local dt = now - last
		last = now
		local refresh = now - shown > 0.5
		if refresh then shown = now end
		for _, p in profiles do
			local base = p.base
			if not base then continue end
			p.bank += p.income * dt
			walk(p, base)
			if refresh then p.player:SetAttribute("Bank", math.floor(p.bank)) end
		end
	end
end)
task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, p in profiles do
			if p.ready then task.spawn(save, p, false) end
		end
	end
end)
game:BindToClose(function()
	local left = 0
	for player, p in profiles do
		profiles[player] = nil
		if not p.ready then continue end
		left += 1
		task.spawn(function()
			save(p, true)
			left -= 1
		end)
	end
	while left > 0 do task.wait(0.1) end
end)
