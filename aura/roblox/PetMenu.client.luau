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
local shapes = ReplicatedStorage:WaitForChild("Shapes", 20)
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke, shade = Parts.make, Parts.text, Parts.round, Parts.stroke, Parts.shade
local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, VIOLET, GREEN, GREY = Color3.new(1, 1, 1), rgb(205, 212, 232), rgb(255, 205, 70), rgb(215, 165, 255), rgb(52, 178, 84), rgb(58, 65, 94)
local BLACK = Enum.Font.GothamBlack

-- The button with the paw -----------------------------------------------------------------------------------------------
local top = make("ScreenGui", home, { Name = "PetButton", ResetOnSpawn = false })
local paw = Parts.disk(top, "K")
paw.button.Name = "PetButton"
paw.button.Size = UDim2.fromOffset(44, 44)
local function place() -- in the row at the top; on phones and tablets the middle belongs to the messages, there it sits under the gear
	local small = UserInputService.TouchEnabled or math.min(top.AbsoluteSize.X, top.AbsoluteSize.Y) <= 500
	paw.button.Position = if small then UDim2.fromOffset(312, 78) else UDim2.fromOffset(474, 32)
end
top:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
paw.fill.Color = ColorSequence.new(rgb(74, 150, 96), rgb(20, 52, 40))
paw.edge.Color = rgb(150, 255, 180)
for _, toe in { { 0.5, 0.64, 0.42, 0.34 }, { 0.22, 0.44, 0.17, 0.22 }, { 0.4, 0.27, 0.17, 0.23 }, { 0.6, 0.27, 0.17, 0.23 }, { 0.78, 0.44, 0.17, 0.22 } } do
	round(make("Frame", paw.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(toe[1], toe[2]), Size = UDim2.fromScale(toe[3], toe[4]), BackgroundColor3 = rgb(255, 240, 214) }))
end
local function hint() paw.key.Visible = UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch end
UserInputService.LastInputTypeChanged:Connect(hint)
hint()

-- A body in a little room of its own
type Room = { frame: ViewportFrame, body: any, show: (CFrame, number) -> () }
local function room(parent: Instance, kind: string, tall: number, props: { [string]: any }): Room
	local frame = make("ViewportFrame", parent, props) :: ViewportFrame
	frame.BackgroundTransparency = 1
	frame.Ambient, frame.LightColor, frame.LightDirection = rgb(178, 180, 196), rgb(255, 250, 238), Vector3.new(0.6, -1, 1)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	camera.CFrame = CFrame.lookAt(Vector3.new(0, tall * 0.62, -tall * 3.1), Vector3.new(0, tall * 0.47, 0))
	camera.Parent = frame
	frame.CurrentCamera = camera
	local body = Pets.build(shapes, kind)
	if body then body.model.Parent = frame end
	local function show(at: CFrame, t: number)
		if not body then return end
		for piece, cf in Pets.pose(body, at, t, 0) do body.parts[piece].CFrame = cf end
	end
	return { frame = frame, body = body, show = show }
end
local function floorOf(kind: string): number return if Pets.list[kind].way == "fly" then -1.5 else 0 end -- in the window nobody flies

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
		room(card, e.shape, 2.4, { Position = UDim2.new(0, 2, 0, 4), Size = UDim2.new(1, -4, 0.5, -4) }).show(CFrame.Angles(0, 0.4, 0), 0)
		text(card, e.name, 13, WHITE, { Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.new(1, -6, 0, 32), Font = BLACK, TextWrapped = true })
		local about = text(card, "", 11, SOFT, { Position = UDim2.new(0, 4, 0.5, 34), Size = UDim2.new(1, -8, 0.5, -82), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		local buy = make("TextButton", card, { Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -10, 0, 40), BackgroundColor3 = GREEN, Text = "", Font = BLACK, TextSize = 14, TextColor3 = WHITE })
		round(buy, 10)
		local sign = make("Frame", buy, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 13, 0.5, 0), Size = UDim2.fromOffset(11, 11), Rotation = if egg == "shard" then 45 else 0, BackgroundColor3 = e.color }) -- a crystal or a coin
		round(sign, if egg == "shard" then 2 else 6)
		stroke(sign, rgb(30, 22, 44), 1.5)
		eggs[egg] = { buy = buy, about = about, sign = sign }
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
		r.show(CFrame.new(0, floorOf(kind), 0) * CFrame.Angles(0, if kind == "earth" then 0.75 else 0.35, 0), 0.6)
		local name = text(card, pet.name, 12, WHITE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -18), Size = UDim2.new(1, -4, 0, 16), Font = BLACK })
		local line = text(card, "", 11, GOLD, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -3), Size = UDim2.new(1, -4, 0, 15), Font = BLACK })
		cards[kind] = { fill = fill, edge = edge, view = r.frame, name = name, line = line }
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

-- An egg opens: it trembles, breaks in two, and there he is ------------------------------------------------------------------
local stage = make("TextButton", menu, { Name = "Hatch", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 9, 18), BackgroundTransparency = 0.12, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20 })
local rays = make("Frame", stage, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.8, 0.8), BackgroundTransparency = 1, ZIndex = 20 })
make("UIAspectRatioConstraint", rays, { AspectRatio = 1 })
for i = 1, 8 do
	local ray = make("Frame", rays, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.2, 0.09), Rotation = i * 22.5, BackgroundColor3 = WHITE, ZIndex = 20 })
	make("UIGradient", ray, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }) })
end
local flash = make("Frame", stage, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 24 })
local who = text(stage, "", 30, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -54), Size = UDim2.new(1, -40, 0, 36), Font = BLACK, ZIndex = 23 })
local gain = text(stage, "", 16, GOLD, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), Size = UDim2.new(1, -40, 0, 24), Font = BLACK, ZIndex = 23 })
local BREAK, RISE = 1.5, 0.35 -- seconds until it breaks, and until he has his full size
local film = 0
local function finish()
	film += 1
	stage.Visible = false
	refresh()
end
local function hatched(egg: string, kind: string, level: number)
	film += 1
	local mine = film
	local pet, e = Pets.list[kind], Pets.EGGS[egg]
	for _, old in stage:GetChildren() do if old:IsA("ViewportFrame") then old:Destroy() end end
	local size = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(1, 0, 0.74, 0), ZIndex = 22 }
	local shell, guest = room(stage, e.shape, 2.6, size), room(stage, kind, pet.tall, size)
	guest.frame.Visible, rays.Visible = false, false
	who.Text, gain.Text = "", ""
	flash.BackgroundTransparency = 1
	stage.Visible = true
	for _, ray in rays:GetChildren() do if ray:IsA("Frame") then ray.BackgroundColor3 = pet.color end end
	local began, broken = os.clock(), false
	local link: RBXScriptConnection
	link = RunService.RenderStepped:Connect(function()
		if mine ~= film or not stage.Visible then link:Disconnect() return end
		local t = os.clock() - began
		if t < BREAK then -- three times, each time harder
			local pulse = math.max(math.sin(t / BREAK * math.pi * 6), 0) * (0.4 + t / BREAK)
			shell.show(CFrame.Angles(0, 0.4, math.sin(t * 42) * 0.16 * pulse) * CFrame.new(0, pulse * 0.12, 0), 0)
			return
		end
		local after = t - BREAK
		if not broken then
			broken = true
			guest.frame.Visible, rays.Visible = true, true
			flash.BackgroundTransparency = 0.25
			Parts.tween(flash, 0.45, { BackgroundTransparency = 1 })
			who.Text = pet.name
			gain.Text = if level > 1 then `Уровень {level}: +{Pets.bonus(kind, level)}% монет` else `Новый питомец: +{Pets.bonus(kind, level)}% монет`
		end
		if after < 0.5 and shell.body then -- the halves fly apart
			for piece, spot in Pets.PIECES[e.shape] do
				local up = if piece == "Top" then 1 else -1
				shell.body.parts[piece].CFrame = CFrame.new(up * after * 5, up * after * 4 - after * after * 5, 0) * CFrame.Angles(0, 0.4, -up * after * 5) * CFrame.new(spot[1] + spot[2])
			end
		elseif shell.frame.Visible then
			shell.frame.Visible = false
		end
		rays.Rotation = after * 24
		local grown = math.min(after / RISE, 1)
		local big = 1 + (1 - grown) * 1.6 -- comes nearer
		guest.show(CFrame.new(0, floorOf(kind) + math.abs(math.sin(after * 5)) * 0.35 * math.max(1 - after / 1.6, 0), (big - 1) * pet.tall * 2.4) * CFrame.Angles(0, 0.3 + math.sin(after * 1.1) * 0.55, 0), after + 0.6)
	end)
end
stage.Activated:Connect(function() if rays.Visible then finish() end end)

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
