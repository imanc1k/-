-- The menu of the owner of the game: a crown beside the gear opens a window with money, "open everything", help in the fight and the bosses.
-- It only asks: AdminServer decides, and it listens to nobody else. All other players never get further than the line with "Admin".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
while not player:GetAttribute("Admin") do player:GetAttributeChangedSignal("Admin"):Wait() end

local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local remote = ReplicatedStorage:WaitForChild("Admin") :: RemoteEvent
local promo = ReplicatedStorage:WaitForChild("Promo") :: RemoteEvent
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke = Parts.make, Parts.text, Parts.round, Parts.stroke

local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, GREEN, RED, GREY = Color3.new(1, 1, 1), rgb(226, 214, 255), rgb(255, 205, 70), Parts.kit.GREEN, rgb(255, 150, 140), Parts.kit.DULL
local BLACK = Enum.Font.GothamBlack
local MONEY, GEMS, OPEN, FIGHT, PLACE, BOSS = rgb(246, 168, 34), rgb(170, 92, 255), rgb(50, 186, 84), rgb(66, 142, 250), rgb(138, 92, 226), rgb(236, 62, 90)

-- One line per kind of help. Buttons: words, what the server is asked for, and: value, wide (part of the line), who ("me" or "other": only for them), switch (attribute
-- that tells if it is on), closes (when it is done, the window goes: there is something to see), sure (has to be pressed twice).
type Item = { words: string, act: string, value: any, color: Color3?, wide: number?, who: string?, switch: string?, closes: boolean?, sure: boolean? }
type Line = { caption: string, color: Color3, field: boolean?, page: string, items: { Item } }
local LINES: { Line } = {
	{ caption = "МОНЕТЫ", page = "money", color = MONEY, items = {
		{ words = "+10 000", act = "coins", value = 1e4 }, { words = "+100 000", act = "coins", value = 1e5 }, { words = "+1 МЛН", act = "coins", value = 1e6 }, { words = "+10 МЛН", act = "coins", value = 1e7 },
	} },
	{ caption = "ОСКОЛКИ", page = "money", color = GEMS, items = { { words = "+50", act = "shards", value = 50 }, { words = "+300", act = "shards", value = 300 }, { words = "+1 000", act = "shards", value = 1000 }, { words = "+10 000", act = "shards", value = 1e4 } } },
	{ caption = "СУММА", page = "money", color = MONEY, field = true, items = { { words = "МОНЕТ", act = "coins" }, { words = "ОСКОЛКОВ", act = "shards", color = GEMS } } }, -- with a field to write in
	{ caption = "МАГАЗИН", page = "give", color = FIGHT, items = { -- what others pay Robux for
		{ words = "МОНЕТЫ X2", act = "pass", value = "Double", switch = "Pass_Double" }, { words = "АВТОСБОР", act = "pass", value = "Auto", switch = "Pass_Auto" }, { words = "УРОН X2\n15 МИН", act = "boost", value = "Power" }, { words = "ЖИЗНИ X2\n15 МИН", act = "boost", value = "Life" },
	} },
	{ caption = "ПИТОМЦЫ", page = "give", color = PLACE, items = { { words = "ЯЙЦО СТИХИЙ", act = "egg", value = "coin", closes = true }, { words = "ЯЙЦО ЗАТМЕНИЯ", act = "egg", value = "shard", closes = true }, { words = "ВСЕ СРАЗУ", act = "pets" } } },
	{ caption = "ОТКРЫТЬ", page = "give", color = OPEN, items = { { words = "ВСЁ СРАЗУ", act = "all" }, { words = "ВСЕХ ГЕРОЕВ", act = "heroes" }, { words = "ВСЮ БАЗУ", act = "base" } } },
	{ caption = "БОЙ", page = "rule", color = FIGHT, items = {
		{ words = "ВЫЛЕЧИТЬ", act = "heal", wide = 1.05 }, { words = "УЛЬТА\nГОТОВА", act = "ult", wide = 0.85 }, { words = "БЕССМЕРТИЕ", act = "god", switch = "God", wide = 1.15 }, { words = "БЕЗ ОЖИДАНИЯ", act = "rush", switch = "Rush", wide = 1.35 },
	} },
	{ caption = "МЕСТО", page = "rule", color = PLACE, items = {
		{ words = "К ИГРОКУ", act = "go", who = "other", closes = true }, { words = "ИГРОКА\nКО МНЕ", act = "bring", who = "other", closes = true }, { words = "НА АРЕНУ", act = "arena", closes = true }, { words = "НА БАЗУ", act = "home", closes = true },
		{ words = "СМЕНИТЬ\nСТИХИЮ", act = "choose", who = "me" }, { words = "НАЧАТЬ ЗАНОВО", act = "restart", who = "me", sure = true }, -- the hero menu comes instead of this window
	} },
	{ caption = "ВЫЗВАТЬ", page = "rule", color = BOSS, items = { -- the bosses, then the events for everybody
		{ words = "ЗАТМЕНИЕ", act = "eclipse", wide = 1.35, closes = true }, { words = "ДРАКОН", act = "dragon", closes = true },
		{ words = "ДОЖДЬ", act = "rain", wide = 0.9, closes = true }, { words = "МОНЕТЫ\nX2", act = "double", closes = true }, { words = "БИТВА", act = "teams", wide = 0.9, closes = true }, { words = "УБРАТЬ", act = "dismiss", wide = 1.05 },
	} },
}

-- The button beside the gear -------------------------------------------------------------------------------------------
local top = make("ScreenGui", home, { Name = "AdminButton", ResetOnSpawn = false })
local crown = Parts.sign(top, "P", "crown")
crown.button.Name = "AdminButton"
crown.button.Position, crown.button.Size = Parts.spot(5)
local function hint() crown.key.Visible = UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch end
UserInputService.LastInputTypeChanged:Connect(hint)
hint()

-- The window -----------------------------------------------------------------------------------------------------------
local sheet = Parts.sheet(home, "AdminMenu", 21, "АДМИНКА", Vector2.new(940, 540), "crown", 62)
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local note = text(window, "", 13, SOFT, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0.42, 0, 0, 38), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Font = BLACK })
Parts.kit.ink(note)
local chosen = player
local refresh: () -> ()
local sure: Item? = nil -- pressed once, waits for the second time

local people = make("ScrollingFrame", window, { Position = UDim2.fromOffset(12, 86), Size = UDim2.new(0.24, -10, 1, -98), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
make("UIListLayout", people, { SortOrder = Enum.SortOrder.LayoutOrder })
local cards: { [Player]: { row: Frame, card: TextButton, edge: UIStroke, name: TextLabel, coins: TextLabel } } = {}
local large = false -- there is room for larger letters
local function add(who: Player)
	if cards[who] then return end
	local row = make("Frame", people, { Size = UDim2.new(1, -4, 0, 48), BackgroundTransparency = 1, LayoutOrder = if who == player then 0 else 1 }) -- larger than the card: the list would cut off its golden edge
	local card = make("TextButton", row, { Name = if who == player then "Me" else "Player", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = Parts.kit.CARD, Text = "", AutoButtonColor = false })
	round(card, 10)
	local face = make("ImageLabel", card, { Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = rgb(70, 78, 110), Image = `rbxthumb://type=AvatarHeadShot&id={math.max(who.UserId, 1)}&w=48&h=48` })
	round(face)
	local name = text(card, if who == player then "Я" else who.DisplayName, if large then 15 else 13, WHITE, { Position = UDim2.fromOffset(43, 4), Size = UDim2.new(1, -46, 0, 18), Font = BLACK, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left })
	local coins = text(card, "", if large then 13 else 11, GOLD, { Position = UDim2.fromOffset(43, 21), Size = UDim2.new(1, -46, 0, 16), TextXAlignment = Enum.TextXAlignment.Left })
	cards[who] = { row = row, card = card, edge = stroke(card, Parts.kit.INK, 2.5), name = name, coins = coins }
	local function count() coins.Text = Data.text(who:GetAttribute("Coins") or 0) end
	who:GetAttributeChangedSignal("Coins"):Connect(count)
	count()
	for _, name in { "God", "Rush", "Pass_Double", "Pass_Auto" } do
		who:GetAttributeChangedSignal(name):Connect(function() if who == chosen then refresh() end end)
	end
	card.Activated:Connect(function()
		chosen = who
		refresh()
	end)
end

local pages: { [string]: Frame }, count = {}, { money = 0, give = 0, rule = 0 }
for _, line in LINES do count[line.page] += 1 end
for name in count do pages[name] = make("Frame", window, { Name = "Page_" .. name, Position = UDim2.new(0.24, 12, 0, 100), Size = UDim2.new(0.76, -26, 1, -108), BackgroundTransparency = 1 }) end
pages.codes = make("Frame", window, { Name = "Page_codes", Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -32, 1, -108), BackgroundTransparency = 1 }) -- concerns everybody: takes the place of the people too
local current = "money"
local mark = Parts.tabs(window, { { "money", "ВАЛЮТА" }, { "give", "ПОКУПКИ" }, { "rule", "УПРАВЛЯТЬ" }, { "codes", "КОДЫ" } }, function(name)
	current = name
	if name == "codes" then
		note.Text = "" -- nobody has to be chosen here
		promo:FireServer("list")
	end
	refresh()
end)
local CAPTION, GAP = 74, 6
type Row = { line: Line, place: Frame, caption: TextLabel, buttons: { { item: Item, button: TextButton, color: Color3 } } }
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
	if (item.act == "coins" or item.act == "shards") and not value then
		value = tonumber(box.Text) or 0
		box.Text = "" -- Enter and the button after it would give twice
	end
	asked = item
	note.Text, note.TextColor3 = "…", SOFT
	remote:FireServer(item.act, chosen, value)
	refresh()
end
local placed = { money = 0, give = 0, rule = 0 }
for _, line in LINES do
	local high = math.min(1 / count[line.page], 0.3)
	local row = make("Frame", pages[line.page], { Position = UDim2.fromScale(0, placed[line.page] * high), Size = UDim2.new(1, 0, high, -GAP), BackgroundTransparency = 1 })
	placed[line.page] += 1
	local caption = text(row, line.caption, 11, SOFT, { Size = UDim2.new(0, CAPTION, 1, 0), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Left })
	local place = make("Frame", row, { Position = UDim2.fromOffset(CAPTION, 0), Size = UDim2.new(1, GAP - CAPTION, 1, 0), BackgroundTransparency = 1 })
	local buttons = {}
	for _, item in line.items do
		local b = make("TextButton", place, { Name = item.act, BackgroundColor3 = item.color or line.color, Text = item.words, Font = BLACK, TextSize = 12, TextColor3 = WHITE, TextWrapped = true })
		Parts.button(b, "tile")
		b.Activated:Connect(function() press(item) end)
		table.insert(buttons, { item = item, button = b, color = item.color or line.color })
	end
	table.insert(rows, { line = line, place = place, caption = caption, buttons = buttons })
end
local written: Row = nil :: any
for _, row in rows do if row.line.field then written = row end end
box = make("TextBox", written.place, { Name = "Sum", Size = UDim2.new(0.5, -GAP, 1, -4), BackgroundColor3 = Parts.kit.INK, Text = "", PlaceholderText = "любая сумма", PlaceholderColor3 = rgb(120, 128, 152), ClearTextOnFocus = false, Font = BLACK, TextSize = 15, TextColor3 = GOLD })
round(box, 10)
stroke(box, rgb(150, 112, 226), 2)
box:GetPropertyChangedSignal("Text"):Connect(function() -- digits only
	local digits = string.sub(string.gsub(box.Text, "%D", ""), 1, 9)
	if digits ~= box.Text then box.Text = digits end
end)
box.FocusLost:Connect(function(enter) if enter and box.Text ~= "" then press(written.line.items[1]) end end)

-- The promo codes (PromoServer): a line to make one, below it all there are
do
	local page = pages.codes
	local function field(name: string, words: string, from: number, wide: number, keep: string, most: number): TextBox -- keep: the signs that may not stand in it
		local b = make("TextBox", page, { Name = name, Position = UDim2.fromScale(from, 0), Size = UDim2.new(wide, -GAP, 0, 42), BackgroundColor3 = Parts.kit.INK, Text = "", PlaceholderText = words, PlaceholderColor3 = rgb(120, 128, 152), ClearTextOnFocus = false, Font = BLACK, TextSize = 14, TextColor3 = GOLD })
		round(b, 10)
		stroke(b, rgb(150, 112, 226), 2)
		b:GetPropertyChangedSignal("Text"):Connect(function()
			local good = string.sub(string.gsub(string.upper(b.Text), keep, ""), 1, most)
			if good ~= b.Text then b.Text = good end
		end)
		return b
	end
	local code = field("CodeName", "КОД (A-Z, 0-9)", 0, 0.36, "[^A-Z0-9]", 16)
	local sum = field("CodeSum", "ОСКОЛКОВ", 0.36, 0.19, "%D", 4)
	local days = field("CodeDays", "ДНЕЙ", 0.55, 0.17, "%D", 3)
	local make_ = make("TextButton", page, { Name = "make", Position = UDim2.fromScale(0.72, 0), Size = UDim2.new(0.28, 0, 0, 42), BackgroundColor3 = OPEN, Font = BLACK, TextSize = 15, TextColor3 = WHITE, Text = "СОЗДАТЬ" })
	Parts.button(make_, "tile")
	text(page, "Осколки за код. Дней пусто: без срока. Каждый игрок введёт код один раз", 11, SOFT, { Position = UDim2.fromOffset(0, 47), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left })
	local list = make("ScrollingFrame", page, { Name = "Codes", Position = UDim2.fromOffset(0, 68), Size = UDim2.new(1, 0, 1, -68), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y })
	make_.Activated:Connect(function()
		if code.Text == "" then return end
		note.Text, note.TextColor3 = "…", SOFT
		promo:FireServer("make", code.Text, tonumber(sum.Text) or 0, tonumber(days.Text) or 0)
	end)
	promo.OnClientEvent:Connect(function(what: string, x: any, good: boolean?)
		if what == "note" then
			note.Text, note.TextColor3 = x, if good then rgb(150, 255, 170) else RED
			if good then code.Text = "" end
		elseif what == "list" then
			list:ClearAllChildren()
			list.CanvasSize = UDim2.fromOffset(0, #x * 44)
			for i, line in x do
				local row = make("Frame", list, { Name = "Code" .. i, Position = UDim2.fromOffset(2, (i - 1) * 44 + 2), Size = UDim2.new(1, -10, 0, 38), BackgroundColor3 = Parts.kit.CARD })
				round(row, 10)
				local left = line.ends - os.time()
				text(row, line.code, 14, WHITE, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.4, -12, 1, 0), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Left })
				text(row, `+{line.shards}`, 14, rgb(225, 185, 255), { Position = UDim2.fromScale(0.4, 0), Size = UDim2.new(0.14, 0, 1, 0), Font = BLACK })
				text(row, if line.ends == 0 then "без срока" elseif left <= 0 then "закончился" else `дней: {math.ceil(left / 86400)}`, 12, if line.ends ~= 0 and left <= 0 then RED else SOFT, { Position = UDim2.fromScale(0.54, 0), Size = UDim2.new(0.22, 0, 1, 0) })
				local drop = make("TextButton", row, { Name = "drop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.new(0.22, 0, 0, 33), BackgroundColor3 = GREY, Font = BLACK, TextSize = 11, TextColor3 = WHITE, Text = "УДАЛИТЬ" })
				Parts.button(drop, "tile")
				local twice = false
				drop.Activated:Connect(function()
					if twice then return promo:FireServer("drop", line.code) end
					twice = true
					drop.Text, drop.BackgroundColor3 = "ТОЧНО?", BOSS
					task.delay(3, function()
						twice = false
						if drop.Parent then drop.Text, drop.BackgroundColor3 = "УДАЛИТЬ", GREY end
					end)
				end)
			end
			if #x == 0 then text(list, "Кодов пока нет", 13, SOFT, { Size = UDim2.new(1, -5, 0, 40) }) end
		end
	end)
end

function refresh()
	for who, c in cards do
		c.edge.Color = if who == chosen then GOLD else Parts.kit.INK
		c.card.BackgroundColor3 = if who == chosen then rgb(120, 72, 190) else Parts.kit.CARD
	end
	mark(current)
	for name, page in pages do page.Visible = name == current end
	people.Visible = current ~= "codes"
	for _, row in rows do
		local all = if row.line.field then 2 else 0 -- the field for the sum takes one half
		local from = all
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
		for _, b in row.buttons do b.button.TextSize = if large then 16 elseif #row.buttons > 5 then 10 else 11 end
	end
	note.TextSize = if large then 14 else 12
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
