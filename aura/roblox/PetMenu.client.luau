-- The window of the pets: a round button with a paw (key K). Left the two eggs, right all ten pets; a touch takes one along. It only asks, TycoonServer decides what comes out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Pets = require(ReplicatedStorage:WaitForChild("PetData")) :: any
local Tycoon = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local remote = ReplicatedStorage:WaitForChild("Tycoon") :: RemoteEvent
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local shapes = ReplicatedStorage:WaitForChild("Shapes", 20)
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke, shade = Parts.make, Parts.text, Parts.round, Parts.stroke, Parts.shade
local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, VIOLET, GREEN, GREY = Color3.new(1, 1, 1), rgb(205, 212, 232), rgb(255, 205, 70), rgb(215, 165, 255), rgb(52, 178, 84), rgb(58, 65, 94)
local BLACK = Enum.Font.GothamBlack

-- The button with the paw -----------------------------------------------------------------------------------------------
local top = make("ScreenGui", home, { Name = "PetButton", ResetOnSpawn = false, DisplayOrder = 1 })
local paw = Parts.disk(top, "K")
paw.button.Name = "PetButton"
paw.button.Position, paw.button.Size = Parts.spot(2)
paw.fill.Color = ColorSequence.new(rgb(74, 150, 96), rgb(20, 52, 40))
paw.edge.Color = rgb(150, 255, 180)
for _, toe in { { 0.5, 0.64, 0.42, 0.34 }, { 0.22, 0.44, 0.17, 0.22 }, { 0.4, 0.27, 0.17, 0.23 }, { 0.6, 0.27, 0.17, 0.23 }, { 0.78, 0.44, 0.17, 0.22 } } do
	round(make("Frame", paw.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(toe[1], toe[2]), Size = UDim2.fromScale(toe[3], toe[4]), BackgroundColor3 = rgb(255, 240, 214) }))
end
local function hint() paw.key.Visible = UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch end
UserInputService.LastInputTypeChanged:Connect(hint)
hint()

-- A body in a little room of its own
type Room = { frame: ViewportFrame, body: any, show: (CFrame, number, number?) -> () }
local function room(parent: Instance, kind: string, tall: number, props: { [string]: any }, middle: number?): Room -- middle: the height that is in the middle of the picture
	local frame = make("ViewportFrame", parent, props) :: ViewportFrame
	frame.BackgroundTransparency = 1
	frame.Ambient, frame.LightColor, frame.LightDirection = rgb(190, 192, 206), rgb(255, 250, 238), Vector3.new(0.6, -1, 1)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	local eye = middle or tall * 0.47
	camera.CFrame = CFrame.lookAt(Vector3.new(0, eye + tall * 0.15, -tall * 3.1), Vector3.new(0, eye, 0))
	camera.Parent = frame
	frame.CurrentCamera = camera
	local body = Pets.build(shapes, kind)
	if body then body.model.Parent = frame end
	local function show(at: CFrame, t: number, press: number?)
		if not body then return end
		for piece, cf in Pets.pose(body, at, t, 0, nil, press) do body.parts[piece].CFrame = cf end
	end
	return { frame = frame, body = body, show = show }
end
local function floorOf(kind: string): number return if Pets.list[kind].way == "fly" then -1.35 else 0 end -- in the window nobody flies

local function seat(kind: string): CFrame return CFrame.new(0, floorOf(kind), 0) * CFrame.Angles(0, if kind == "earth" then 0.75 else 0.35, 0) end

-- The window -------------------------------------------------------------------------------------------------------------
local sheet = Parts.sheet(home, "PetMenu", 21, "ПИТОМЦЫ", Vector2.new(900, 460))
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local note = text(window, "", 13, SOFT, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 0), Size = UDim2.new(0.5, -40, 0, 44), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right })
local field = make("Frame", window, { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 1, -58), BackgroundTransparency = 1 })
local EGGS = 0.31 -- of the width
local eggs: { [string]: any }, cards: { [string]: any } = {}, {}
local have: { [string]: number } = {}
local waiting = 0 -- until when an egg is on its way

local function furnish() -- when it is opened for the first time
	for i, egg in { "coin", "shard" } do
		local e = Pets.EGGS[egg]
		local card = make("Frame", field, { Name = "Egg_" .. egg, Position = UDim2.new((i - 1) * EGGS / 2, 0, 0, 0), Size = UDim2.new(EGGS / 2, -8, 1, 0), BackgroundColor3 = WHITE })
		round(card, 14)
		shade(card, if egg == "coin" then rgb(150, 98, 26) else rgb(92, 50, 150), rgb(26, 24, 44))
		stroke(card, e.color, 2)
		local shell = room(card, e.shape, 2.4, { Position = UDim2.new(0, 2, 0, 4), Size = UDim2.new(1, -4, 0.5, -4) })
		shell.show(CFrame.Angles(0, 0.4, 0), 0)
		text(card, e.name, 13, WHITE, { Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.new(1, -6, 0, 32), Font = BLACK, TextWrapped = true })
		local about = text(card, "", 11, SOFT, { Position = UDim2.new(0, 4, 0.5, 34), Size = UDim2.new(1, -8, 0.5, -82), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		local buy = make("TextButton", card, { Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -10, 0, 40), BackgroundColor3 = GREEN, Text = "", Font = BLACK, TextSize = 14, TextColor3 = WHITE })
		round(buy, 10)
		local sign = make("Frame", buy, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 13, 0.5, 0), Size = UDim2.fromOffset(11, 11), Rotation = if egg == "shard" then 45 else 0, BackgroundColor3 = e.color }) -- a crystal or a coin
		round(sign, if egg == "shard" then 2 else 6)
		stroke(sign, rgb(30, 22, 44), 1.5)
		eggs[egg] = { buy = buy, about = about, sign = sign, room = shell }
		buy.Activated:Connect(function()
			if os.clock() < waiting or not eggs[egg].can then return end
			waiting = os.clock() + 1.5
			remote:FireServer("egg", egg)
		end)
	end
	for i, kind in Pets.ORDER do
		local pet = Pets.list[kind]
		local column, row = (i - 1) % 5, (i - 1) // 5
		local card = make("TextButton", field, { Name = "Pet_" .. kind, Position = UDim2.new(EGGS + column * (1 - EGGS) / 5, 0, row / 2, if row == 0 then 0 else 4), Size = UDim2.new((1 - EGGS) / 5, -6, 0.5, -4), BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false })
		round(card, 12)
		local fill = make("UIGradient", card, { Rotation = 90 })
		local edge = stroke(card, GREY, 2)
		local r = room(card, kind, pet.tall, { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -38) })
		r.show(seat(kind), 2)
		local name = text(card, pet.name, 12, WHITE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -18), Size = UDim2.new(1, -4, 0, 16), Font = BLACK })
		local line = text(card, "", 11, GOLD, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -3), Size = UDim2.new(1, -4, 0, 15), Font = BLACK })
		cards[kind] = { fill = fill, edge = edge, view = r.frame, name = name, line = line, room = r }
		card.Activated:Connect(function() if have[kind] then remote:FireServer("pet", kind) end end)
	end
end

local function refresh()
	have = Pets.read(player:GetAttribute("Pets"))
	if not next(cards) then return end
	local with = player:GetAttribute("Pet")
	for kind, card in cards do
		local level, pet = have[kind], Pets.list[kind]
		card.fill.Color = if level then ColorSequence.new(pet.color:Lerp(rgb(30, 34, 54), 0.45), rgb(24, 26, 42)) else ColorSequence.new(rgb(36, 40, 60), rgb(20, 22, 36))
		card.view.ImageColor3 = if level then WHITE else rgb(12, 13, 22) -- only its outline
		card.name.TextColor3 = if level then WHITE else rgb(140, 148, 176)
		card.line.Text = if level then `УР. {level}  +{Pets.bonus(kind, level)}%` else `+{Pets.bonus(kind, 1)}%`
		card.line.TextColor3 = if level then GOLD else rgb(140, 148, 176)
		card.edge.Color, card.edge.Thickness = if with == kind then rgb(120, 255, 150) else GREY, if with == kind then 3 else 1.5
	end
	for egg, card in eggs do
		local left = #Pets.inside(egg, have)
		local price = Pets.price(egg, have)
		local mine = player:GetAttribute(if egg == "shard" then "Shards" else "Coins") or 0
		card.can = left > 0 and mine >= price
		card.buy.Text = if left == 0 then "СОБРАНО" else Tycoon.text(price)
		card.sign.Visible = left > 0
		card.buy.TextColor3 = if egg == "shard" then VIOLET elseif left == 0 then SOFT else rgb(255, 224, 120)
		card.buy.BackgroundColor3 = if card.can then GREEN else GREY
		card.about.Text = if left == 0 then "Все питомцы высшего уровня" elseif egg == "shard" then "Редкий питомец. Осколки дают боссы" else "Повтор даёт уровень"
	end
	note.Text = if with and have[with] then `С тобой {Pets.list[with].name}: +{Pets.bonus(with, have[with])}% монет` elseif next(have) then "Нажми на питомца, чтобы взять с собой" else "Открой яйцо: питомец приносит больше монет"
end
for _, name in { "Pets", "Pet", "Coins", "Shards" } do
	player:GetAttributeChangedSignal(name):Connect(function() if menu.Enabled or name == "Pets" then refresh() end end)
end

-- While the window is open: the pet that goes along moves on its card, and now and then an egg wants out
local alive = 0
RunService.RenderStepped:Connect(function(dt: number)
	if not menu.Enabled or not window.Visible then return end
	alive += dt
	local with = player:GetAttribute("Pet")
	if with and cards[with] then cards[with].room.show(seat(with), alive) end
	for i, egg in { "coin", "shard" } do
		local card = eggs[egg]
		local t = (alive + i * 1.7) % 3.4
		if card and card.can and t < 0.75 then
			local k = math.sin(t / 0.75 * math.pi)
			card.room.show(CFrame.Angles(0, 0.4, math.sin(t * 30) * 0.13 * k), 0, 1 + 0.05 * k)
		end
	end
end)

-- An egg opens: it falls onto the stage, trembles three times with light coming out of the crack, bursts, and the pet jumps out ------------------------------
local PICTURE = { glow = "rbxassetid://__GLOWWHITE__", rays = "rbxassetid://__BURST__", ring = "rbxassetid://__RINGWHITE__", star = "rbxassetid://__STAR__", hit = "rbxassetid://__IMPACTWHITE__" }
local stage = make("TextButton", menu, { Name = "Hatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20 })
local sky = make("UIGradient", stage, { Rotation = 90 })
local scene = make("Frame", stage, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -400, 1, -400), BackgroundTransparency = 1, ZIndex = 20 }) -- the screen itself
local HEART = UDim2.fromScale(0.5, 0.43)
local function picture(name: string, image: string, z: number): ImageLabel
	return make("ImageLabel", scene, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = HEART, SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = image, ImageTransparency = 1, ZIndex = z })
end
local glow, rays, rays2 = picture("Glow", PICTURE.glow, 21), picture("Rays", PICTURE.rays, 21), picture("Rays2", PICTURE.rays, 21)
local hit, ring = picture("Hit", PICTURE.hit, 23), picture("Ring", PICTURE.ring, 23)
local leak = picture("Leak", PICTURE.glow, 23) -- the light in the crack, in front of the shell
local bits: { any } = {}
for i = 1, 22 do bits[i] = { label = picture("Bit", if i % 2 == 0 then PICTURE.star else PICTURE.glow, 24), angle = i * 2.4, far = 0.32 + (i * 0.618 % 1) * 0.5, size = 0.05 + (i * 0.382 % 1) * 0.07 } end
local flash = make("Frame", stage, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 26 })
local badge = make("Frame", scene, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -106), Size = UDim2.fromOffset(196, 26), BackgroundColor3 = GOLD, Visible = false, ZIndex = 25 })
round(badge, 13)
local mark = text(badge, "", 14, rgb(34, 24, 44), { Font = BLACK, ZIndex = 25 })
local who = text(scene, "", 40, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -56), Size = UDim2.new(1, -40, 0, 46), Font = BLACK, ZIndex = 25 })
make("UIStroke", who, { Color = rgb(20, 16, 34), Thickness = 3 })
local gain = text(scene, "", 18, GOLD, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.new(1, -40, 0, 26), Font = BLACK, ZIndex = 25 })
make("UIStroke", gain, { Color = rgb(20, 16, 34), Thickness = 2 })
local whoGrow, badgeGrow = make("UIScale", who, {}), make("UIScale", badge, {})

local LAND, BREAK = 0.38, 2.35 -- seconds: when it has landed, when it bursts
local SHAKES = { { 0.62, 0.42 }, { 1.18, 0.46 }, { 1.74, 0.61 } } -- begin and length; the last one goes on until it bursts
local film, done = 0, false
local function finish()
	film += 1
	stage.Visible, window.Visible = false, true
	for _, old in scene:GetChildren() do if old:IsA("ViewportFrame") then old:Destroy() end end
	refresh()
end
local function noise(name: string, volume: number, speed: number)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then FX.sound(root, name, volume, speed) end
end
local function spring(t: number, stiff: number, wave: number): number return if t < 0 then 0 else 1 - math.exp(-t * stiff) * math.cos(t * wave) end -- goes to 1, a little too far at first
local function square(label: GuiObject, side: number) label.Size = UDim2.fromScale(side, side) end

local function hatched(egg: string, kind: string, level: number)
	film += 1
	local mine = film
	local pet, e = Pets.list[kind], Pets.EGGS[egg]
	for _, old in scene:GetChildren() do if old:IsA("ViewportFrame") then old:Destroy() end end
	local size = { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 200, 1.7, 0), ZIndex = 22 } -- higher than the screen: nothing that flies is cut off
	size.Position = UDim2.fromScale(0.5, 0.42)
	local shell = room(scene, e.shape, 5.6, size, 1.08)
	size.Position = UDim2.fromScale(0.5, 0.39)
	local guest = room(scene, kind, pet.tall * 2.32, size, pet.tall / 2)
	guest.frame.Visible = false
	local chips = {} -- small pieces of the shell
	if shell.body then
		for i = 1, 14 do
			local a = i * 2.4
			local chip = make("WedgePart", shell.frame, { Anchored = true, Size = Vector3.new(0.07, 0.16 + i % 3 * 0.07, 0.16 + i % 4 * 0.05), Color = if egg == "shard" then rgb(140, 78, 240) elseif i % 3 == 0 then rgb(255, 200, 80) else rgb(255, 246, 224), Material = Enum.Material.SmoothPlastic, Transparency = 1 })
			chips[i] = { part = chip, way = Vector3.new(math.cos(a) * (2 + i % 3), 2.4 + i % 5 * 0.8, math.sin(a) * 1.6), from = Vector3.new(math.cos(a) * 0.7, 1.1 + math.sin(i) * 0.3, math.sin(a) * 0.7), spin = i }
		end
	end
	who.Text, gain.Text, badge.Visible = "", "", false
	flash.BackgroundTransparency, flash.BackgroundColor3 = 1, WHITE
	for _, label in { glow, rays, rays2, hit, ring, leak } do label.ImageTransparency, label.ImageColor3 = 1, e.color end
	leak.ImageColor3 = e.color:Lerp(WHITE, 0.6)
	for _, bit in bits do bit.label.ImageTransparency = 1 end
	sky.Color = ColorSequence.new(rgb(34, 28, 82), rgb(10, 9, 26))
	stage.Visible, window.Visible, done = true, false, false
	local began, broken, landed, shaken = os.clock(), false, false, 0
	local link: RBXScriptConnection
	link = RunService.RenderStepped:Connect(function()
		if mine ~= film or not stage.Visible then link:Disconnect() return end
		local t = os.clock() - began
		if t < BREAK then
			local drop = math.min(t / LAND, 1)
			local since = t - LAND
			local press = if since < 0 then 1.12 else 1 - 0.3 * math.exp(-since * 8) * math.cos(since * 20)
			if since >= 0 and not landed then
				landed = true
				noise("StoneTap", 0.5, 0.9)
			end
			local lean, open3, hot = 0, 0, 0
			for i, shake in SHAKES do
				local k = (t - shake[1]) / shake[2]
				if k > 0 and shaken < i then
					shaken = i
					noise(if egg == "shard" then "DawnCrack" else "IceCrack", 0.35 + i * 0.12, 0.9 + i * 0.12)
				end
				if k > 0 then open3 = i * 0.045 * spring(t - shake[1], 14, 26) end
				if k > 0 and k < 1 then
					local force = math.sin(k * math.pi) * (0.4 + i * 0.3)
					lean = math.sin((t - shake[1]) * (26 + i * 8)) * 0.17 * force
					hot = force
					press *= 1 + 0.05 * force
				end
			end
			local at = CFrame.new(0, (1 - drop * drop) * 3.4 + hot * 0.06, 0) * CFrame.Angles(0, 0.4 + (1 - drop) * 2.2, lean)
			shell.show(at, 0, press)
			if shell.body and open3 > 0 then -- the crack opens
				shell.body.parts.Top.CFrame = at * CFrame.new(0, open3, 0) * CFrame.Angles(open3 * 0.5, 0, open3 * 0.35) * CFrame.new((Pets.PIECES[e.shape].Top[1] + Pets.PIECES[e.shape].Top[2]) * Vector3.new(1, press, 1))
			end
			local charge = math.clamp((t - SHAKES[1][1]) / (BREAK - SHAKES[1][1]), 0, 1)
			square(glow, 0.7 + charge * 1.1 + hot * 0.12)
			glow.ImageTransparency = 1 - math.clamp(since * 2, 0, 1) * (0.25 + 0.6 * charge)
			square(leak, 0.35 + charge * 0.75 + hot * 0.2)
			leak.ImageTransparency = 1 - charge * charge * 0.85
			for i, ray in { rays, rays2 } do
				square(ray, 0.8 + charge * 0.9)
				ray.Rotation = t * (if i == 1 then 40 else -28)
				ray.ImageTransparency = 1 - charge * 0.55
			end
			for i, bit in bits do -- sparks are drawn into it
				local k = (t * 1.1 + i * 0.137) % 1
				local a, far = bit.angle + t * 0.6, (1 - k) * (0.3 + bit.far * 0.5)
				bit.label.Position = HEART + UDim2.fromOffset(math.cos(a) * far * scene.AbsoluteSize.Y, math.sin(a) * far * scene.AbsoluteSize.Y)
				bit.label.ImageColor3 = e.color:Lerp(WHITE, k * 0.7)
				bit.label.ImageTransparency = 1 - math.sin(k * math.pi) * charge
				square(bit.label, bit.size * (1.1 - k * 0.6))
			end
			return
		end
		local after = t - BREAK
		if not broken then
			broken = true
			guest.frame.Visible = true
			leak.ImageTransparency = 1
			flash.BackgroundTransparency = if FX.flashes then 0 else 0.7 -- the switch in the menu
			Parts.tween(flash, 0.5, { BackgroundTransparency = 1 })
			sky.Color = ColorSequence.new(rgb(58, 46, 138), rgb(17, 14, 44))
			for _, label in { glow, rays, hit, ring } do label.ImageColor3 = pet.color end
			rays2.ImageColor3, hit.ImageColor3 = pet.color:Lerp(WHITE, 0.6), pet.color:Lerp(WHITE, 0.7)
			for _, chip in chips do chip.part.Transparency = 0 end
			who.Text = pet.name
			mark.Text = if level > 1 then `УРОВЕНЬ {level}` elseif egg == "shard" then "РЕДКИЙ ПИТОМЕЦ" else "НОВЫЙ ПИТОМЕЦ"
			badge.BackgroundColor3 = if level > 1 then rgb(120, 235, 140) elseif egg == "shard" then VIOLET else GOLD
			badge.Visible = true
			gain.Text = `+{Pets.bonus(kind, level)}% монет`
			noise(if egg == "shard" then "DawnShatter" else "IceBoom", 0.6, 1.15)
			noise("DawnGlint", 0.7, 1)
		end
		if after < 0.9 and shell.body then -- the halves fly apart, the chips with them
			for piece, spot in Pets.PIECES[e.shape] do
				local up = if piece == "Top" then 1 else -1
				shell.body.parts[piece].CFrame = CFrame.new(up * after * 6.5, after * (if up > 0 then 7 else 1.5) - after * after * 9, -after * 1.5) * CFrame.Angles(up * after * 3, 0.4, -up * after * 7) * CFrame.new(spot[1] + spot[2])
			end
			for _, chip in chips do chip.part.CFrame = CFrame.new(chip.from + chip.way * after * 1.5 - Vector3.new(0, after * after * 9, 0)) * CFrame.Angles(chip.spin + after * 9, chip.spin * 2 + after * 7, 0) end
		elseif shell.frame.Visible then
			shell.frame.Visible = false
		end
		local far = math.clamp(after / 0.45, 0, 1)
		far = 1 - (1 - far) ^ 3
		square(ring, 0.3 + far * 2)
		ring.ImageTransparency = math.clamp(after / 0.45, 0, 1)
		square(hit, 0.6 + far * 0.9)
		hit.ImageTransparency = math.clamp(after / 0.3, 0, 1)
		square(glow, 1.7 + math.sin(after * 2.4) * 0.08)
		glow.ImageTransparency = 0.15
		for i, ray in { rays, rays2 } do
			square(ray, 1.3 + far * (0.55 + i * 0.12) + math.sin(after * 1.7 + i) * 0.05)
			ray.Rotation = after * (if i == 1 then 14 else -10) + 60 * far
			ray.ImageTransparency = 0.3 + i * 0.12
		end
		for i, bit in bits do -- they burst out, then float slowly upwards
			local k = 1 - math.exp(-after * 4)
			local drift = (after * 0.05 + i * 0.09) % 0.3
			local gone = bit.far * k
			bit.label.Position = HEART + UDim2.fromOffset(math.cos(bit.angle) * gone * scene.AbsoluteSize.Y * 1.25, (math.sin(bit.angle) * gone * 0.85 - drift * k) * scene.AbsoluteSize.Y)
			bit.label.ImageColor3 = pet.color:Lerp(WHITE, i % 3 * 0.4)
			bit.label.ImageTransparency = 0.25 + 0.55 * math.abs(math.sin(after * 1.8 + i * 1.3)) * math.min(after, 1)
			square(bit.label, bit.size * (1 + math.max(0.6 - after, 0) * 1.5))
		end
		-- he shoots up out of the shell, turns once round, lands flat, and is glad
		local AIR = 0.62
		local fly = math.min(after / AIR, 1)
		local up = math.sin(fly * math.pi) * 0.75
		local down = after - AIR
		local press = if down < 0 then 1 + 0.16 * math.cos(fly * math.pi * 2) else 1 - 0.32 * math.exp(-down * 7) * math.cos(down * 19)
		if down > 0 and not done then
			done = true
			noise("DawnGlass", 0.4, 1.2)
		end
		local grown = 0.25 + 0.75 * math.min(after / 0.22, 1)
		local spin = (1 - fly) * (1 - fly) * math.pi * 2
		local base = if kind == "earth" then 0.6 else 0.25
		guest.show(CFrame.new(0, floorOf(kind) + up, (1 - grown) * pet.tall * 9) * CFrame.Angles(0, base + spin + math.sin(math.max(down, 0) * 1.1) * 0.4, 0), math.max(down, 0) + 0.45, press)
		whoGrow.Scale = math.max(spring(after - 0.3, 9, 16), 0.01)
		badgeGrow.Scale = math.max(spring(after - 0.5, 9, 16), 0.01)
		gain.TextTransparency = 1 - math.clamp((after - 0.6) / 0.25, 0, 1)
	end)
end
stage.Activated:Connect(function() if done then finish() end end)

local function open(on: boolean)
	if on == menu.Enabled then return end
	if on and (not player:GetAttribute("Hero") or player:GetAttribute("Menu") or player:GetAttribute("Trial") or Scene.running() or workspace:GetAttribute("Cutscene")) then return end
	if on then
		if not next(cards) then furnish() end
		refresh()
		growth.Scale = 0.86
		Parts.tween(growth, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		player:SetAttribute("Menu", menu.Name) -- the fight waits
	else
		if stage.Visible then finish() end
		if player:GetAttribute("Menu") == menu.Name then player:SetAttribute("Menu", nil) end
	end
	menu.Enabled = on
end
player:GetAttributeChangedSignal("Menu"):Connect(function() -- another window has come instead
	if player:GetAttribute("Menu") ~= menu.Name then
		if stage.Visible then finish() end
		menu.Enabled = false
	end
end)
paw.button.Activated:Connect(function() open(not menu.Enabled) end)
sheet.close.Activated:Connect(function() open(false) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.K then open(not menu.Enabled) end
end)
remote.OnClientEvent:Connect(function(what: string, value: any)
	if what ~= "hatched" then return end
	waiting = 0
	for _ = 1, 60 do -- an egg that was a present: it waits until the other window is closed
		if menu.Enabled then break end
		open(true)
		if not menu.Enabled then task.wait(0.5) end
	end
	if menu.Enabled then hatched(value.egg, value.kind, value.level) end
end)
