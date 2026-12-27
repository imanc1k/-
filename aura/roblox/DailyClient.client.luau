-- The window of the rewards (gift button beside the gear, key N): seven days, the tasks of the day, the best. It only shows and asks: DailyServer counts and pays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local SocialService = game:GetService("SocialService")
local Data = require(ReplicatedStorage:WaitForChild("DailyData")) :: any
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Text = (require(ReplicatedStorage:WaitForChild("TycoonData")) :: any).text
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local remote = ReplicatedStorage:WaitForChild("Daily") :: RemoteEvent
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke, shade, tween = Parts.make, Parts.text, Parts.round, Parts.stroke, Parts.shade, Parts.tween
local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, GREEN, GREY, CARD = Color3.new(1, 1, 1), rgb(205, 212, 232), rgb(255, 205, 70), rgb(52, 178, 84), rgb(58, 65, 94), rgb(34, 39, 62)
local PALE, PINK = rgb(150, 255, 170), rgb(255, 150, 190)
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
local top = make("ScreenGui", home, { Name = "GiftButtons", ResetOnSpawn = false })
local gift = Parts.disk(top, "N")
gift.button.Name = "GiftButton"
gift.button.Position, gift.button.Size = UDim2.fromOffset(366, 32), UDim2.fromOffset(44, 44)
gift.fill.Color = ColorSequence.new(rgb(120, 74, 190), rgb(44, 26, 84))
gift.edge.Color = rgb(200, 170, 255)
gift.icon.Size = UDim2.fromScale(0.74, 0.74)
Icons.other(gift.icon, "gift")
local dot = make("Frame", gift.button, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.88, 0.14), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = rgb(255, 70, 80), ZIndex = 7, Visible = false }) -- something is waiting
round(dot)
stroke(dot, WHITE, 1.5)
local function hint() gift.key.Visible = UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch end
UserInputService.LastInputTypeChanged:Connect(hint)
hint()
gift.key.Position = UDim2.fromScale(0.5, 1) -- the dot is at the top

-- The window and its three pages -----------------------------------------------------------------------------------------
local sheet = Parts.sheet(home, "GiftMenu", 22, "НАГРАДЫ", Vector2.new(860, 470))
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local pages: { [string]: Frame }, tabs: { [string]: TextButton } = {}, {}
local current = "days"
for i, tab in { { "days", "7 ДНЕЙ" }, { "quests", "ЗАДАНИЯ" }, { "best", "ЛУЧШИЕ" } } do
	local b = make("TextButton", window, { Name = tab[1], Position = UDim2.new((i - 1) / 3, 12 - (i - 1) * 4, 0, 46), Size = UDim2.new(1 / 3, -16, 0, 34), Font = BLACK, TextSize = 14, TextColor3 = WHITE, Text = tab[2], BackgroundColor3 = GREY })
	round(b, 10)
	tabs[tab[1]] = b
	pages[tab[1]] = make("Frame", window, { Name = "Page_" .. tab[1], Position = UDim2.fromOffset(12, 88), Size = UDim2.new(1, -24, 1, -98), BackgroundTransparency = 1 })
end

-- Seven days
type Day = { card: Frame, edge: UIStroke, sum: TextLabel, more: TextLabel, state: TextLabel }
local days: { Day } = {}
local week = make("Frame", pages.days, { Size = UDim2.new(1, 0, 1, -96), BackgroundTransparency = 1 })
local BOOST = { Power = "УРОН x2", Life = "ЖИЗНИ x2" }
for i, prize in Data.DAYS do
	local last = i == #Data.DAYS
	local card = make("Frame", week, { Name = "Day" .. i, Position = UDim2.new((i - 1) / 7, 2, 0, 2), Size = UDim2.new(1 / 7, -5, 1, -4), BackgroundColor3 = WHITE })
	round(card, 12)
	shade(card, if last then rgb(170, 60, 130) else rgb(66, 74, 124), if last then rgb(60, 22, 70) else rgb(28, 32, 54))
	local edge = stroke(card, GREY, 2)
	text(card, `ДЕНЬ {i}`, 12, WHITE, { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 16), Font = BLACK })
	local spot = make("Frame", card, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.new(0.8, 0, 1, -88), BackgroundTransparency = 1 })
	if last then
		local icon = make("Frame", spot, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		make("UIAspectRatioConstraint", icon, { AspectRatio = 1 })
		Icons.other(icon, "gift")
	else
		local coin = make("Frame", spot, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), BackgroundColor3 = GOLD })
		make("UIAspectRatioConstraint", coin, { AspectRatio = 1 })
		round(coin)
		stroke(coin, rgb(170, 105, 10), 2)
		round(make("Frame", coin, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), BackgroundColor3 = rgb(255, 228, 130) }))
	end
	local sum = text(card, "", 13, GOLD, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -46), Size = UDim2.new(1, 0, 0, 16), Font = BLACK })
	local names = {}
	for _, key in { "Power", "Life" } do if prize.boosts and prize.boosts[key] then table.insert(names, BOOST[key]) end end
	local more = text(card, table.concat(names, "\n"), 9, PINK, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 22), Font = BLACK })
	local state = text(card, "", 11, PALE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 14), Font = BLACK })
	days[i] = { card = card, edge = edge, sum = sum, more = more, state = state }
end
local claim = make("TextButton", pages.days, { Name = "Claim", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.new(0.6, 0, 0, 42), BackgroundColor3 = GREEN, Font = BLACK, TextSize = 17, TextColor3 = WHITE, Text = "" })
round(claim, 12)
local wait = text(pages.days, "", 13, SOFT, { Name = "Wait", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.new(1, 0, 0, 42) })
local mates = text(pages.days, "", 13, PALE, { Name = "Mates", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, 0), Size = UDim2.new(0.62, -8, 0, 38), TextXAlignment = LEFT, TextWrapped = true })
local invite = make("TextButton", pages.days, { Name = "Invite", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(0.36, 0, 0, 38), BackgroundColor3 = rgb(60, 120, 215), Font = BLACK, TextSize = 13, TextColor3 = WHITE, Text = "ПОЗВАТЬ ДРУГА", Visible = false })
round(invite, 10)

-- The tasks of the day
type Row = { edge: UIStroke, name: TextLabel, bar: Frame, count: TextLabel, prize: TextLabel }
local rows: { Row } = {}
for i = 1, 3 do
	local row = make("Frame", pages.quests, { Name = "Quest" .. i, Position = UDim2.new(0, 2, (i - 1) / 3, 2 - (i - 1) * 15), Size = UDim2.new(1, -4, 1 / 3, -22), BackgroundColor3 = CARD })
	round(row, 12)
	local edge = stroke(row, GREY, 2)
	local name = text(row, "", 15, WHITE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 0.5, 2), Size = UDim2.new(0.68, -14, 0, 20), Font = BLACK, TextXAlignment = LEFT })
	local track = make("Frame", row, { Position = UDim2.new(0, 14, 0.5, 7), Size = UDim2.new(0.52, -14, 0, 10), BackgroundColor3 = rgb(16, 18, 30) })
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
	stroke(card, GREY, 2)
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
			local row = make("Frame", column.list, { Name = "Line" .. i, Position = UDim2.fromOffset(0, (i - 1) * 22), Size = UDim2.new(1, -5, 0, 21), BackgroundColor3 = if own then rgb(44, 110, 70) else rgb(48, 54, 84), BackgroundTransparency = if own then 0 elseif i % 2 == 1 then 0.4 else 1 })
			round(row, 5)
			text(row, tostring(i), 12, MEDALS[i] or SOFT, { Size = UDim2.fromOffset(20, 21), Font = BLACK })
			local wide = if key == "hill" then 84 else 52
			text(row, line.name, 12, WHITE, { Position = UDim2.fromOffset(23, 0), Size = UDim2.new(1, -25 - wide, 1, 0), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
			text(row, value(key, line.value), 11, MEDALS[i] or SOFT, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, wide - 4, 1, 0), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Right })
		end
		if #lines == 0 then text(column.list, "Пока никого. Будь первым!", 12, SOFT, { Size = UDim2.new(1, -5, 0, 40), TextWrapped = true }) end
	end
end

-- What is true right now -------------------------------------------------------------------------------------------------
local function refresh()
	local income, ready, shown = player:GetAttribute("Income") or 0, player:GetAttribute("DayReady") == true, player:GetAttribute("DayRow") or 1
	dot.Visible = ready
	if not menu.Enabled then return end
	for name, b in tabs do
		b.BackgroundColor3 = if name == current then rgb(118, 84, 214) else GREY
		pages[name].Visible = name == current
	end
	local rest = Data.left(os.time())
	if current == "days" then
		for i, day in days do
			local taken = i < shown or i == shown and not ready
			day.sum.Text = short(Data.coins(Data.DAYS[i], income))
			day.state.Text = if taken then "ВЗЯТО" elseif i == shown then "СЕГОДНЯ" elseif i == shown + 1 and not ready then "ЗАВТРА" else ""
			day.state.TextColor3 = if taken then PALE else WHITE
			day.edge.Color = if i == shown and ready then GOLD elseif taken then GREEN else GREY
			day.edge.Thickness = if i == shown and ready then 3.5 else 2
			day.card.BackgroundTransparency = if taken then 0.45 else 0
		end
		claim.Visible, wait.Visible = ready, not ready
		claim.Text = "ЗАБРАТЬ НАГРАДУ"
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
	else
		for key, column in columns do column.mine.Text = `У тебя: {value(key, player:GetAttribute("Best_" .. key) or 0)}` end
	end
end
for _, name in { "Income", "DayReady", "DayRow", "Friends", "Quest1", "Quest2", "Quest3", "QuestDate" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
for name, b in tabs do
	b.Activated:Connect(function()
		current = name
		if name == "best" then remote:FireServer("tops") end
		refresh()
	end)
end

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
		local card = days[x.row].card
		local bounce = card:FindFirstChildOfClass("UIScale") or make("UIScale", card, {})
		bounce.Scale = 1.15
		tween(bounce, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		say(`Награда дня: +{Text(x.coins)}`, GOLD, 2.5)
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
