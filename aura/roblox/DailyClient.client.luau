-- The window of the rewards (gift button beside the gear, key N): seven days, the tasks of the day, the best, promo codes. It only shows and asks: DailyServer counts and pays, PromoServer knows the codes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local SocialService = game:GetService("SocialService")
local Data = require(ReplicatedStorage:WaitForChild("DailyData")) :: any
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Text = (require(ReplicatedStorage:WaitForChild("TycoonData")) :: any).text
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local Promo = require(ReplicatedStorage:WaitForChild("PromoData")) :: any
local remote = ReplicatedStorage:WaitForChild("Daily") :: RemoteEvent
local desk = ReplicatedStorage:WaitForChild("Promo") :: RemoteEvent
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke, shade, tween = Parts.make, Parts.text, Parts.round, Parts.stroke, Parts.shade, Parts.tween
local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, GREEN, GREY, CARD = Color3.new(1, 1, 1), rgb(232, 222, 255), rgb(255, 205, 70), Parts.kit.GREEN, Parts.kit.INK, Parts.kit.CARD
local PALE, PINK, LILAC = rgb(150, 255, 170), rgb(255, 150, 190), rgb(225, 185, 255)
local BLACK = Enum.Font.GothamBlack
local LEFT = Enum.TextXAlignment.Left

local function short(sum: number): string -- 1234567 -> 1.2M: the cards are narrow
	if sum < 1e5 then return Text(sum) end
	local unit, by = "K", 1e3
	if sum >= 1e9 then unit, by = "B", 1e9 elseif sum >= 1e6 then unit, by = "M", 1e6 end
	local value = math.floor(sum / by * 10) / 10
	return (if value >= 100 then tostring(math.floor(value)) else tostring(value)) .. unit
end
local function clock(seconds: number): string return `{seconds // 60}:{string.format("%02d", seconds % 60)}` end
local function long(seconds: number): string return if seconds >= 3600 then `{seconds // 3600} ч {seconds % 3600 // 60} мин` elseif seconds >= 60 then `{seconds // 60} мин` else `{seconds} с` end
local function say(words: string, color: Color3, time: number)
	local line = home:FindFirstChild("TycoonGui")
	local bell = line and line:FindFirstChild("Say") :: BindableEvent?
	if bell then bell:Fire(words, color, time) end
end

-- The button -----------------------------------------------------------------------------------------------------------
local top = make("ScreenGui", home, { Name = "GiftButtons", ResetOnSpawn = false, DisplayOrder = 1 })
local gift = Parts.sign(top, "N", "gift")
gift.button.Name = "GiftButton"
gift.button.Position, gift.button.Size = Parts.spot(3)
local dot = make("Frame", gift.button, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.88, 0.14), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = rgb(255, 70, 80), ZIndex = 7, Visible = false }) -- something is waiting
round(dot)
stroke(dot, WHITE, 1.5)
local function hint() gift.key.Visible = UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch end
UserInputService.LastInputTypeChanged:Connect(hint)
hint()

-- The window and its three pages -----------------------------------------------------------------------------------------
local sheet = Parts.sheet(home, "GiftMenu", 22, "НАГРАДЫ", Vector2.new(860, 470), "gift", 62)
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local pages: { [string]: Frame } = {}
local current = "days"
local TABS = { { "days", "7 ДНЕЙ" }, { "quests", "ЗАДАНИЯ" }, { "best", "ЛУЧШИЕ" }, { "code", "КОД" } }
for _, tab in TABS do pages[tab[1]] = make("Frame", window, { Name = "Page_" .. tab[1], Position = UDim2.fromOffset(16, 90), Size = UDim2.new(1, -32, 1, -102), BackgroundTransparency = 1 }) end
local refresh: () -> ()
local mark = Parts.tabs(window, TABS, function(name)
	current = name
	if name == "best" then remote:FireServer("tops") end
	refresh()
end)

-- Seven days
type Day = { card: Frame, fill: UIGradient, state: TextLabel, tick: ImageLabel, gems: Frame, scale: UIScale }
local days: { Day } = {}
local week = make("Frame", pages.days, { Size = UDim2.new(1, 0, 1, -58), BackgroundTransparency = 1 })
local BOOST = { Power = "УРОН x2", Life = "ЖИЗНИ x2" }
for i, prize in Data.DAYS do
	local last = i == #Data.DAYS
	local wide = 1 / 7.5 -- the seventh one is half as wide again
	local card = make("Frame", week, { Name = "Day" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((i - 1 + (if last then 0.75 else 0.5)) * wide, 0.5), Size = UDim2.new(wide * (if last then 1.5 else 1), -8, 1, -10), BackgroundColor3 = WHITE })
	round(card, 12)
	local fill = make("UIGradient", card, { Rotation = 90 })
	stroke(card, Parts.kit.INK, 3)
	local scale = make("UIScale", card, {})
	Parts.kit.ink(text(card, `ДЕНЬ {i}`, 12, WHITE, { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 16), Font = BLACK }))
	local space = make("Frame", card, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.new(0.96, 0, 1, -88), BackgroundTransparency = 1 })
	local square = make("Frame", space, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	make("UIAspectRatioConstraint", square, { AspectRatio = 1 })
	local middle = Vector2.new(0.5, 0.5)
	if last then
		Parts.kit.picture(square, "chest", { AnchorPoint = middle, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1) })
	else
		for _, at in ({ { { 0.5, 0.5, 0.74 } }, { { 0.28, 0.6, 0.54 }, { 0.68, 0.46, 0.7 } }, { { 0.2, 0.64, 0.5 }, { 0.8, 0.64, 0.5 }, { 0.5, 0.42, 0.72 } } })[math.clamp(prize.shards // 5, 1, 3)] do
			Parts.kit.picture(square, "gem", { AnchorPoint = middle, Position = UDim2.fromScale(at[1], at[2]), Size = UDim2.fromScale(at[3], at[3]) })
		end
	end
	local tick = Parts.kit.picture(square, "check", { AnchorPoint = middle, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.95), ZIndex = 2, Visible = false })
	Parts.kit.ink(text(card, `+{prize.shards}`, 18, if last then WHITE else rgb(240, 222, 255), { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -45), Size = UDim2.new(1, 0, 0, 18), Font = BLACK }))
	local names = {}
	for _, key in { "Power", "Life" } do if prize.boosts and prize.boosts[key] then table.insert(names, BOOST[key]) end end
	Parts.kit.ink(text(card, table.concat(names, "\n"), 9, rgb(255, 230, 140), { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 22), Font = BLACK }), 1.5)
	local state = text(card, "", 10, PALE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 14), Font = BLACK })
	Parts.kit.ink(state, 1.5)
	days[i] = { card = card, fill = fill, state = state, tick = tick, gems = square, scale = scale }
end
local claim = make("TextButton", pages.days, { Name = "Claim", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(0.38, 0, 0, 48), BackgroundColor3 = GREEN, Font = BLACK, TextSize = 20, TextColor3 = WHITE, Text = "" })
Parts.button(claim)
local wait = text(pages.days, "", 13, WHITE, { Name = "Wait", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(0.38, 0, 0, 44), Font = BLACK, TextWrapped = true })
Parts.kit.ink(wait)
local mates = text(pages.days, "", 11, PALE, { Name = "Mates", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, 0), Size = UDim2.new(0.3, -12, 0, 46), Font = BLACK, TextXAlignment = LEFT, TextWrapped = true })
Parts.kit.ink(mates, 1.5)
local invite = make("TextButton", pages.days, { Name = "Invite", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -3), Size = UDim2.new(0.28, 0, 0, 40), BackgroundColor3 = Parts.kit.BLUE, Font = BLACK, TextSize = 12, TextColor3 = WHITE, Text = "ПОЗВАТЬ ДРУГА", Visible = false })
Parts.button(invite)

-- The tasks of the day
type Row = { edge: UIStroke, name: TextLabel, bar: Frame, count: TextLabel, prize: TextLabel }
local rows: { Row } = {}
for i = 1, 3 do
	local row = make("Frame", pages.quests, { Name = "Quest" .. i, Position = UDim2.new(0, 2, (i - 1) / 3, 2 - (i - 1) * 15), Size = UDim2.new(1, -4, 1 / 3, -22), BackgroundColor3 = CARD })
	round(row, 12)
	local edge = stroke(row, GREY, 3)
	local name = text(row, "", 15, WHITE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 0.5, 2), Size = UDim2.new(0.68, -14, 0, 20), Font = BLACK, TextXAlignment = LEFT })
	local track = make("Frame", row, { Position = UDim2.new(0, 14, 0.5, 7), Size = UDim2.new(0.52, -14, 0, 10), BackgroundColor3 = Parts.kit.INK })
	round(track)
	local bar = make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD })
	round(bar)
	local count = text(row, "", 12, SOFT, { Position = UDim2.new(0.52, 8, 0.5, 3), Size = UDim2.new(0.18, -8, 0, 18), TextXAlignment = LEFT })
	local prize = text(row, "", 17, GOLD, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.new(0.28, -14, 0, 24), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Right })
	rows[i] = { edge = edge, name = name, bar = bar, count = count, prize = prize }
end
local all = text(pages.quests, "", 14, GOLD, { Name = "All", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, 0), Size = UDim2.new(0.5, -8, 0, 38), Font = BLACK, TextXAlignment = LEFT, TextWrapped = true })
local fresh = text(pages.quests, "", 13, SOFT, { Name = "Fresh", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, 0), Size = UDim2.new(0.5, -8, 0, 38), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = true })

-- The best
type Column = { list: ScrollingFrame, mine: TextLabel }
local columns: { [string]: Column } = {}
for i, t in Data.TABLES do
	local card = make("Frame", pages.best, { Name = t.key, Position = UDim2.new((i - 1) / 3, 2, 0, 2), Size = UDim2.new(1 / 3, -6, 1, -4), BackgroundColor3 = CARD })
	round(card, 12)
	stroke(card, GREY, 3)
	text(card, t.name, 13, GOLD, { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 18), Font = BLACK })
	local list = make("ScrollingFrame", card, { Name = "List", Position = UDim2.fromOffset(6, 27), Size = UDim2.new(1, -9, 1, -55), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y })
	local mine = text(card, "", 12, PALE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Size = UDim2.new(1, -16, 0, 20), Font = BLACK })
	columns[t.key] = { list = list, mine = mine }
end
local function value(key: string, sum: number): string return if key == "hill" then long(sum) else short(sum) end
local MEDALS = { GOLD, rgb(214, 224, 240), rgb(226, 150, 90) }
local function fill(tables: any)
	for key, column in columns do
		column.list:ClearAllChildren()
		local lines = tables[key] or {}
		column.list.CanvasSize = UDim2.fromOffset(0, #lines * 22)
		for i, line in lines do
			local own = line.id == player.UserId
			local row = make("Frame", column.list, { Name = "Line" .. i, Position = UDim2.fromOffset(0, (i - 1) * 22), Size = UDim2.new(1, -5, 0, 21), BackgroundColor3 = if own then rgb(44, 110, 70) else rgb(110, 76, 190), BackgroundTransparency = if own then 0 elseif i % 2 == 1 then 0.4 else 1 })
			round(row, 5)
			text(row, tostring(i), 12, MEDALS[i] or SOFT, { Size = UDim2.fromOffset(20, 21), Font = BLACK })
			local wide = if key == "hill" then 84 else 52
			text(row, line.name, 12, WHITE, { Position = UDim2.fromOffset(23, 0), Size = UDim2.new(1, -25 - wide, 1, 0), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
			text(row, value(key, line.value), 11, MEDALS[i] or SOFT, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, wide - 4, 1, 0), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Right })
		end
		if #lines == 0 then text(column.list, "Пока никого. Будь первым!", 12, SOFT, { Size = UDim2.new(1, -5, 0, 40), TextWrapped = true }) end
	end
end

-- A promo code. Everything stands in the upper half: on a phone the keyboard covers the lower one
do
	local page = pages.code
	local middle = Vector2.new(0.5, 0)
	Parts.kit.ink(text(page, "Введи промокод и получи осколки", 17, WHITE, { AnchorPoint = middle, Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(1, 0, 0, 24), Font = BLACK }))
	local box = make("TextBox", page, { Name = "Code", Position = UDim2.new(0.12, 0, 0, 40), Size = UDim2.new(0.48, -8, 0, 50), BackgroundColor3 = Parts.kit.INK, Text = "", PlaceholderText = "ПРОМОКОД", PlaceholderColor3 = rgb(140, 120, 180), ClearTextOnFocus = false, Font = BLACK, TextSize = 21, TextColor3 = GOLD })
	round(box, 12)
	local edge = stroke(box, rgb(150, 112, 226), 2.5)
	local send = make("TextButton", page, { Name = "Send", Position = UDim2.new(0.6, 0, 0, 40), Size = UDim2.new(0.28, 0, 0, 50), BackgroundColor3 = GREEN, Font = BLACK, TextSize = 18, TextColor3 = WHITE, Text = "ВВЕСТИ" })
	Parts.button(send)
	local BAD = rgb(255, 150, 140)
	local note = text(page, "", 15, SOFT, { Name = "Note", AnchorPoint = middle, Position = UDim2.new(0.5, 0, 0, 98), Size = UDim2.new(0.9, 0, 0, 38), Font = BLACK, TextWrapped = true })
	Parts.kit.ink(note, 1.5)
	local gem = Parts.kit.picture(page, "gem", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 68), Size = UDim2.new(0.3, 0, 0.5, -76) })
	make("UIAspectRatioConstraint", gem, { AspectRatio = 1 })
	text(page, "Новые коды ищи в наших видео. Каждый работает один раз", 12, SOFT, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 18) })
	local function tell(words: string, color: Color3) note.Text, note.TextColor3, edge.Color = words, color, color end
	local ANSWERS = {
		letters = "Код пишется английскими буквами и цифрами",
		unknown = "Такого кода нет. Проверь буквы",
		used = "Этот код ты уже вводил",
		over = "Этот код уже закончился",
		often = "Слишком много попыток. Подожди минуту",
		wait = "Подожди пару секунд и попробуй ещё раз",
		cloud = "Не получилось проверить код. Попробуй чуть позже",
		nosave = "Прогресс сейчас не сохраняется. Зайди в игру заново",
	}
	local asked = -math.huge
	local function ask()
		if box.Text == "" or os.clock() - asked < 8 then return end -- an answer that never comes does not lock it for good
		if not Promo.clean(box.Text) then return tell(ANSWERS.letters, BAD) end
		asked = os.clock()
		tell("Проверяю…", SOFT)
		desk:FireServer("enter", box.Text)
	end
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local words = string.gsub(string.upper(box.Text), "%s", "")
		if #words > 40 then words = "" end -- something long was pasted
		if words ~= box.Text then box.Text = words end
	end)
	box.FocusLost:Connect(function(enter) if enter then ask() end end)
	send.Activated:Connect(ask)
	desk.OnClientEvent:Connect(function(what: string, answer: string, sum: number?)
		if what ~= "answer" then return end
		asked = -math.huge
		if answer ~= "ok" then return tell(ANSWERS[answer] or ANSWERS.cloud, BAD) end
		box.Text = ""
		tell(`Осколки затмения: +{sum}`, PALE)
		say(`Осколки затмения: +{sum}`, LILAC, 2.5)
	end)
end

-- What is true right now -------------------------------------------------------------------------------------------------
function refresh()
	local income, ready, shown = player:GetAttribute("Income") or 0, player:GetAttribute("DayReady") == true, player:GetAttribute("DayRow") or 1
	dot.Visible = ready
	if not menu.Enabled then return end
	mark(current)
	for name, page in pages do page.Visible = name == current end
	local rest = Data.left(os.time())
	if current == "days" then
		for i, day in days do
			local taken = i < shown or i == shown and not ready
			day.state.Text = if taken then "ВЗЯТО" elseif i == shown then "СЕГОДНЯ" elseif i == shown + 1 and not ready then "ЗАВТРА" else ""
			local now, last = i == shown and ready, i == #days
			day.state.TextColor3 = if taken then PALE else WHITE
			day.fill.Color = if taken then ColorSequence.new(rgb(66, 134, 92), rgb(30, 66, 62)) elseif now then ColorSequence.new(rgb(255, 224, 116), rgb(255, 144, 32)) elseif last then ColorSequence.new(rgb(255, 122, 192), rgb(138, 31, 208)) else ColorSequence.new(rgb(112, 80, 220), rgb(52, 32, 128))
			day.tick.Visible = taken
			for _, gem in day.gems:GetChildren() do if gem:IsA("ImageLabel") and gem ~= day.tick then gem.ImageTransparency = if taken then 0.5 else 0 end end
			day.card.ZIndex = 1
			if day.scale.Scale <= 1.06 then day.scale.Scale = if now then 1.06 else 1 end
		end
		claim.Visible, wait.Visible = ready, not ready
		claim.Text = `ЗАБРАТЬ +{Data.DAYS[shown] and Data.DAYS[shown].shards or 0}`
		wait.Text = `Следующая награда через {long(rest)}`
		local friends = player:GetAttribute("Friends") or 0
		mates.Text = if friends > 0 then `Друзей рядом: {friends}. Монет больше на {math.floor(Data.FRIEND * math.min(friends, Data.FRIENDS) * 100 + 0.5)}%` else "Играй с другом: вам обоим +10% монет"
	elseif current == "quests" then
		local done = 0
		for i, quest in Data.quests(player:GetAttribute("QuestDate") or 0) do
			local row, now = rows[i], player:GetAttribute("Quest" .. i) or 0
			local over = now >= quest.count
			if over then done += 1 end
			row.name.Text = quest.text
			row.bar.Size = UDim2.fromScale(math.clamp(now / quest.count, 0, 1), 1)
			row.bar.BackgroundColor3 = if over then GREEN else GOLD
			row.bar.Visible = now > 0
			row.count.Text = if quest.count >= 60 then `{clock(now)}/{clock(quest.count)}` else `{now}/{quest.count}`
			row.prize.Text = if over then "ГОТОВО" else "+" .. short(Data.coins(Data.QUEST, income))
			row.prize.TextColor3 = if over then PALE else GOLD
			row.edge.Color = if over then GREEN else GREY
		end
		all.Text = if done == 3 then "Все задания дня готовы!" else `За все три ещё +{short(Data.coins(Data.ALL, income))}`
		fresh.Text = `Новые через {long(rest)}`
	elseif current == "best" then
		for key, column in columns do column.mine.Text = `У тебя: {value(key, player:GetAttribute("Best_" .. key) or 0)}` end
	end
end
for _, name in { "Income", "DayReady", "DayRow", "Friends", "Quest1", "Quest2", "Quest3", "QuestDate" } do player:GetAttributeChangedSignal(name):Connect(refresh) end

-- Opening and closing -------------------------------------------------------------------------------------------------------
local function busy(): boolean return not player:GetAttribute("Hero") or player:GetAttribute("Menu") ~= nil or player:GetAttribute("Trial") ~= nil or Scene.running() or workspace:GetAttribute("Cutscene") == true end
local function open(on: boolean)
	if on == menu.Enabled or on and busy() then return end
	menu.Enabled = on
	if on then
		player:SetAttribute("Menu", menu.Name) -- the fight waits
		if current == "best" then remote:FireServer("tops") end
		refresh()
		growth.Scale = 0.86
		tween(growth, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	elseif player:GetAttribute("Menu") == menu.Name then
		player:SetAttribute("Menu", nil)
	end
end
player:GetAttributeChangedSignal("Menu"):Connect(function() -- another window has come instead
	if player:GetAttribute("Menu") ~= menu.Name then menu.Enabled = false end
end)
local function trial() top.Enabled = player:GetAttribute("Trial") == nil end
player:GetAttributeChangedSignal("Trial"):Connect(trial)
trial()
gift.button.Activated:Connect(function() open(not menu.Enabled) end)
sheet.close.Activated:Connect(function() open(false) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.N then open(not menu.Enabled) end
end)
claim.Activated:Connect(function() remote:FireServer("claim") end)
invite.Activated:Connect(function() pcall(function() SocialService:PromptGameInvite(player) end) end)
task.spawn(function()
	local ok, may = pcall(function() return SocialService:CanSendGameInviteAsync(player) end)
	invite.Visible = ok and may == true
end)
remote.OnClientEvent:Connect(function(what: string, x: any)
	if what == "tops" then
		fill(x)
	elseif what == "day" then
		local bounce = days[x.row].scale
		bounce.Scale = 1.15
		tween(bounce, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		say(`Осколки затмения: +{x.shards}`, LILAC, 2.5)
	elseif what == "quest" then
		say(if x.all then `Все задания дня готовы! +{Text(x.coins)}` else `Задание дня готово! +{Text(x.coins)}`, PALE, 3)
	elseif what == "friend" then
		say(`{x} рядом: вам обоим +10% монет`, PALE, 3)
	end
end)
task.spawn(function() -- the time that is left
	while true do
		task.wait(1)
		if menu.Enabled then refresh() end
	end
end)

-- Once in a visit it opens by itself, if there is something to take. Not in the first minutes: a newcomer has his tasks.
refresh()
task.spawn(function()
	local calm = 0
	while calm < 5 do
		task.wait(1)
		calm = if player:GetAttribute("DayReady") and not player:GetAttribute("Task") and not player:GetAttribute("Entering") and not busy() then calm + 1 else 0
	end
	current = "days"
	open(true)
end)
