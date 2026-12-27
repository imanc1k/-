-- The menu of the owner of the game: a crown beside the gear opens a window with money, "open everything", help in the fight and the bosses.
-- It only asks: AdminServer decides, and it listens to nobody else. All other players never get further than the line with "Admin".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
while not player:GetAttribute("Admin") do player:GetAttributeChangedSignal("Admin"):Wait() end

local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local remote = ReplicatedStorage:WaitForChild("Admin") :: RemoteEvent
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke = Parts.make, Parts.text, Parts.round, Parts.stroke

local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, GREEN, RED, GREY = Color3.new(1, 1, 1), rgb(190, 198, 220), rgb(255, 205, 70), rgb(52, 178, 84), rgb(255, 130, 120), rgb(58, 65, 94)
local BLACK = Enum.Font.GothamBlack
local MONEY, OPEN, FIGHT, PLACE, BOSS = rgb(182, 122, 22), rgb(38, 142, 78), rgb(46, 98, 186), rgb(108, 76, 178), rgb(168, 44, 62)

-- One line per kind of help. Buttons: words, what the server is asked for, and: value, wide (part of the line), who ("me" or "other": only for them), switch (attribute
-- that tells if it is on), closes (when it is done, the window goes: there is something to see), sure (has to be pressed twice).
type Item = { words: string, act: string, value: number?, wide: number?, who: string?, switch: string?, closes: boolean?, sure: boolean? }
local LINES: { { caption: string, color: Color3, items: { Item } } } = {
	{ caption = "ДЕНЬГИ", color = MONEY, items = {
		{ words = "+10 000", act = "coins", value = 1e4 }, { words = "+100 000", act = "coins", value = 1e5 }, { words = "+1 МЛН", act = "coins", value = 1e6 }, { words = "+10 МЛН", act = "coins", value = 1e7 },
	} },
	{ caption = "СУММА", color = MONEY, items = { { words = "ДАТЬ", act = "coins" } } }, -- with a field to write in
	{ caption = "ОТКРЫТЬ", color = OPEN, items = { { words = "ВСЁ СРАЗУ", act = "all" }, { words = "ВСЕХ ГЕРОЕВ", act = "heroes" }, { words = "ВСЮ БАЗУ", act = "base" }, { words = "СМЕНИТЬ\nСТИХИЮ", act = "choose", who = "me" } } },
	{ caption = "БОЙ", color = FIGHT, items = {
		{ words = "ВЫЛЕЧИТЬ", act = "heal", wide = 1.05 }, { words = "УЛЬТА\nГОТОВА", act = "ult", wide = 0.85 }, { words = "БЕССМЕРТИЕ", act = "god", switch = "God", wide = 1.15 }, { words = "БЕЗ ОЖИДАНИЯ", act = "rush", switch = "Rush", wide = 1.35 },
	} },
	{ caption = "МЕСТО", color = PLACE, items = {
		{ words = "К ИГРОКУ", act = "go", who = "other", closes = true }, { words = "ИГРОКА\nКО МНЕ", act = "bring", who = "other", closes = true }, { words = "НА АРЕНУ", act = "arena", closes = true }, { words = "НА БАЗУ", act = "home", closes = true },
		{ words = "НАЧАТЬ ЗАНОВО", act = "restart", who = "me", sure = true }, -- the hero menu comes instead of this window
	} },
	{ caption = "ВЫЗВАТЬ", color = BOSS, items = { -- the bosses, then the events for everybody
		{ words = "ЗАТМЕНИЕ", act = "eclipse", wide = 1.35, closes = true }, { words = "ДРАКОН", act = "dragon", closes = true },
		{ words = "ДОЖДЬ", act = "rain", wide = 0.9, closes = true }, { words = "МОНЕТЫ\nX2", act = "double", closes = true }, { words = "БИТВА", act = "teams", wide = 0.9, closes = true }, { words = "УБРАТЬ", act = "dismiss", wide = 1.05 },
	} },
}

-- The button beside the gear -------------------------------------------------------------------------------------------
local top = make("ScreenGui", home, { Name = "AdminButton", ResetOnSpawn = false })
local crown = Parts.disk(top, "P")
crown.button.Name = "AdminButton"
crown.button.Position, crown.button.Size = UDim2.fromOffset(236, 30), UDim2.fromOffset(42, 42) -- beside the panel of the coins
crown.fill.Color = ColorSequence.new(rgb(150, 92, 20), rgb(48, 28, 10))
crown.edge.Color = GOLD
crown.icon.Size = UDim2.fromScale(0.74, 0.74)
Icons.other(crown.icon, "crown")
local function hint() crown.key.Visible = UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch end
UserInputService.LastInputTypeChanged:Connect(hint)
hint()

-- The window -----------------------------------------------------------------------------------------------------------
local sheet = Parts.sheet(home, "AdminMenu", 21, "АДМИНКА", Vector2.new(940, 540))
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local note = text(window, "", 13, SOFT, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 0), Size = UDim2.new(0.5, -24, 0, 44), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right })
local chosen = player
local refresh: () -> ()
local sure: Item? = nil -- pressed once, waits for the second time

local people = make("ScrollingFrame", window, { Position = UDim2.fromOffset(10, 43), Size = UDim2.new(0.25, -10, 1, -55), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
make("UIListLayout", people, { SortOrder = Enum.SortOrder.LayoutOrder })
local cards: { [Player]: { row: Frame, card: TextButton, edge: UIStroke, name: TextLabel, coins: TextLabel } } = {}
local large = false -- there is room for larger letters
local function add(who: Player)
	if cards[who] then return end
	local row = make("Frame", people, { Size = UDim2.new(1, -4, 0, 48), BackgroundTransparency = 1, LayoutOrder = if who == player then 0 else 1 }) -- larger than the card: the list would cut off its golden edge
	local card = make("TextButton", row, { Name = if who == player then "Me" else "Player", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = rgb(30, 35, 54), Text = "" })
	round(card, 10)
	local face = make("ImageLabel", card, { Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = rgb(70, 78, 110), Image = `rbxthumb://type=AvatarHeadShot&id={math.max(who.UserId, 1)}&w=48&h=48` })
	round(face)
	local name = text(card, if who == player then "Я" else who.DisplayName, if large then 15 else 13, WHITE, { Position = UDim2.fromOffset(43, 4), Size = UDim2.new(1, -46, 0, 18), Font = BLACK, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left })
	local coins = text(card, "", if large then 13 else 11, GOLD, { Position = UDim2.fromOffset(43, 21), Size = UDim2.new(1, -46, 0, 16), TextXAlignment = Enum.TextXAlignment.Left })
	cards[who] = { row = row, card = card, edge = stroke(card, GOLD, 0), name = name, coins = coins }
	local function count() coins.Text = Data.text(who:GetAttribute("Coins") or 0) end
	who:GetAttributeChangedSignal("Coins"):Connect(count)
	count()
	for _, name in { "God", "Rush" } do
		who:GetAttributeChangedSignal(name):Connect(function() if who == chosen then refresh() end end)
	end
	card.Activated:Connect(function()
		chosen = who
		refresh()
	end)
end

local field = make("Frame", window, { Position = UDim2.new(0.25, 10, 0, 46), Size = UDim2.new(0.75, -22, 1, -52), BackgroundTransparency = 1 })
local CAPTION, GAP = 68, 6
type Row = { place: Frame, caption: TextLabel, buttons: { { item: Item, button: TextButton, color: Color3 } } }
local rows: { Row } = {}
local box: TextBox
local asked: Item? = nil -- the server has not answered yet
local function press(item: Item)
	if item.sure and sure ~= item then -- once more, please
		sure = item
		refresh()
		task.delay(3, function()
			if sure ~= item then return end
			sure = nil
			refresh()
		end)
		return
	end
	sure = nil
	local value = item.value
	if item.act == "coins" and not value then
		value = tonumber(box.Text) or 0
		box.Text = "" -- Enter and the button after it would give twice
	end
	asked = item
	note.Text, note.TextColor3 = "…", SOFT
	remote:FireServer(item.act, chosen, value)
	refresh()
end
for i, line in LINES do
	local row = make("Frame", field, { Position = UDim2.fromScale(0, (i - 1) / #LINES), Size = UDim2.new(1, 0, 1 / #LINES, -GAP), BackgroundTransparency = 1 })
	local caption = text(row, line.caption, 11, SOFT, { Size = UDim2.new(0, CAPTION, 1, 0), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Left })
	local place = make("Frame", row, { Position = UDim2.fromOffset(CAPTION, 0), Size = UDim2.new(1, GAP - CAPTION, 1, 0), BackgroundTransparency = 1 })
	local buttons = {}
	for _, item in line.items do
		local b = make("TextButton", place, { Name = item.act, BackgroundColor3 = line.color, Text = item.words, Font = BLACK, TextSize = 12, TextColor3 = WHITE, TextWrapped = true })
		round(b, 10)
		Parts.press(b, make("UIScale", b, {}))
		b.Activated:Connect(function() press(item) end)
		table.insert(buttons, { item = item, button = b, color = line.color })
	end
	table.insert(rows, { place = place, caption = caption, buttons = buttons })
end
box = make("TextBox", rows[2].place, { Name = "Sum", Size = UDim2.new(0.75, -GAP, 1, 0), BackgroundColor3 = rgb(9, 11, 18), Text = "", PlaceholderText = "любая сумма", PlaceholderColor3 = rgb(120, 128, 152), ClearTextOnFocus = false, Font = BLACK, TextSize = 15, TextColor3 = GOLD })
round(box, 10)
stroke(box, rgb(95, 108, 150), 1.5)
box:GetPropertyChangedSignal("Text"):Connect(function() -- digits only
	local digits = string.sub(string.gsub(box.Text, "%D", ""), 1, 9)
	if digits ~= box.Text then box.Text = digits end
end)
box.FocusLost:Connect(function(enter) if enter and box.Text ~= "" then press(LINES[2].items[1]) end end)

function refresh()
	for who, c in cards do
		c.edge.Thickness = if who == chosen then 2.5 else 0
		c.card.BackgroundColor3 = if who == chosen then rgb(62, 52, 26) else rgb(30, 35, 54)
	end
	for i, row in rows do
		local all, from = if i == 2 then 3 else 0, if i == 2 then 3 else 0 -- the field for the sum takes three parts of four
		for _, b in row.buttons do
			b.button.Visible = b.item.who == nil or (b.item.who == "me") == (chosen == player)
			if b.button.Visible then all += b.item.wide or 1 end
		end
		for _, b in row.buttons do
			if not b.button.Visible then continue end
			local wide = b.item.wide or 1
			b.button.Position, b.button.Size = UDim2.fromScale(from / all, 0), UDim2.new(wide / all, -GAP, 1, 0)
			from += wide
			local on = b.item.switch and chosen:GetAttribute(b.item.switch) == true
			b.button.Text = if b.item.switch then `{b.item.words}\n{if on then "ВКЛ" else "ВЫКЛ"}` elseif sure == b.item then "ТОЧНО?\nНАЖМИ ЕЩЁ" else b.item.words
			b.button.BackgroundColor3 = if b.item.switch then (if on then GREEN else GREY) elseif sure == b.item then BOSS else b.color
		end
	end
end
local function fit()
	large = window.AbsoluteSize.Y / growth.Scale > 400
	for _, c in cards do c.name.TextSize, c.coins.TextSize = if large then 15 else 13, if large then 13 else 11 end
	for _, row in rows do
		row.caption.TextSize = if large then 12 else 11
		for _, b in row.buttons do b.button.TextSize = if large then 16 elseif #row.buttons > 5 then 11 else 12 end
	end
	note.TextSize = if large then 16 else 13
end
window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function drop(who: Player)
	if cards[who] then cards[who].row:Destroy() end
	cards[who] = nil
	if chosen ~= who then return end
	chosen = player
	refresh()
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(drop)
for _, who in Players:GetPlayers() do add(who) end
refresh()

local function open(on: boolean)
	if on == menu.Enabled then return end
	if on and (player:GetAttribute("Menu") or Scene.running() or workspace:GetAttribute("Cutscene")) then return end -- the hero menu is open, or a film is on: it has put the windows aside
	asked, sure = nil, nil
	if on then
		note.Text, note.TextColor3 = "Выбери слева, кому, и нажми кнопку", SOFT
		refresh()
		growth.Scale = 0.86
		Parts.tween(growth, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		player:SetAttribute("Menu", menu.Name) -- the fight waits: no blows while choosing
	elseif player:GetAttribute("Menu") == menu.Name then
		player:SetAttribute("Menu", nil)
	end
	menu.Enabled = on
end
player:GetAttributeChangedSignal("Menu"):Connect(function() -- the hero menu has come instead
	if player:GetAttribute("Menu") ~= menu.Name then menu.Enabled = false end
end)
crown.button.Activated:Connect(function() open(not menu.Enabled) end)
sheet.close.Activated:Connect(function() open(false) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.P then open(not menu.Enabled) end
end)
remote.OnClientEvent:Connect(function(words: string, good: boolean)
	note.Text, note.TextColor3 = words, if good then rgb(150, 255, 170) else RED
	if good and asked and asked.closes then open(false) end
	asked = nil
end)
