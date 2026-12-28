-- The shop for Robux: a green "+" beside the coins (key M) opens it. It only asks: TycoonServer opens Roblox's own window and gives what was paid for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local Shop = require(ReplicatedStorage:WaitForChild("ShopData")) :: any
if not Shop.open() then return end
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local remote = ReplicatedStorage:WaitForChild("Tycoon") :: RemoteEvent
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke, shade = Parts.make, Parts.text, Parts.round, Parts.stroke, Parts.shade
local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, GREEN, GREY = Color3.new(1, 1, 1), rgb(232, 222, 255), rgb(255, 205, 70), Parts.kit.GREEN, Parts.kit.DULL
local BLACK = Enum.Font.GothamBlack

local purse = home:WaitForChild("TycoonGui"):WaitForChild("Purse")
local plus = make("TextButton", purse, { Name = "ShopButton", Position = UDim2.fromOffset(156, 1), Size = UDim2.fromOffset(42, 39), BackgroundColor3 = GREEN, Text = "", Font = BLACK, ZIndex = 2 })
Parts.button(plus)
Parts.kit.picture(plus, "plus", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(25, 25), ZIndex = 2 })

local sheet = Parts.sheet(home, "ShopMenu", 21, "МАГАЗИН", Vector2.new(860, 430), "coin")
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local field = make("Frame", window, { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 1, -60), BackgroundTransparency = 1 })

local shown: { any } = {}
for _, good in Shop.GOODS do if good.id > 0 then table.insert(shown, good) end end
local cards: { [string]: any } = {}
local GAP = 8
for i, good in shown do
	local card = make("Frame", field, { Name = good.key, Position = UDim2.new((i - 1) / #shown, GAP / 2, 0, 0), Size = UDim2.new(1 / #shown, -GAP, 1, 0), BackgroundColor3 = WHITE })
	round(card, 14)
	shade(card, if good.pass then rgb(150, 98, 246) else rgb(255, 188, 62), if good.pass then rgb(62, 34, 140) else rgb(176, 66, 40))
	stroke(card, Parts.kit.INK, 3)
	local picture = make("Frame", card, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(1, -16, 0.36, -8), BackgroundTransparency = 1 })
	if good.picture then
		local icon = make("Frame", picture, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		make("UIAspectRatioConstraint", icon, { AspectRatio = 1 })
		Icons.icon(icon, good.picture[1], good.picture[2])
	else
		for n = 1, 2 do Parts.kit.picture(picture, "coin", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if n == 1 then 0.6 else 0.42, if n == 1 then 0.42 else 0.54), Size = UDim2.fromScale(0.94, 0.94) }) end -- one behind the other
		Parts.kit.ink(text(picture, good.sign or "", 26, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1.04), Size = UDim2.new(1, 0, 0, 28), Font = BLACK, ZIndex = 2 }), 3)
	end
	Parts.kit.ink(text(card, good.name, 14, WHITE, { Position = UDim2.new(0, 6, 0.36, 4), Size = UDim2.new(1, -12, 0, 32), Font = BLACK, TextWrapped = true }))
	local about = text(card, good.about, 12, SOFT, { Position = UDim2.new(0, 6, 0.36, 38), Size = UDim2.new(1, -12, 0.64, -88), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local buy = make("TextButton", card, { Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 38), BackgroundColor3 = GREEN, Text = "КУПИТЬ", Font = BLACK, TextSize = 15, TextColor3 = WHITE })
	Parts.button(buy)
	cards[good.key] = { buy = buy, about = about, price = nil }
	buy.Activated:Connect(function()
		if good.pass and (player:GetAttribute("Pass_" .. good.key) or good.hero and player:GetAttribute("Own_" .. good.hero)) then return end
		remote:FireServer("shop", good.key)
	end)
end

local function refresh()
	for _, good in shown do
		local card = cards[good.key]
		local mine = good.pass and (player:GetAttribute("Pass_" .. good.key) or good.hero and player:GetAttribute("Own_" .. good.hero)) == true
		card.buy.Text = if mine then "ТВОЁ" elseif card.price then `{card.price} R$` else "КУПИТЬ"
		card.buy.BackgroundColor3 = if mine then GREY else GREEN
		local left = math.floor((player:GetAttribute("Boost_" .. good.key) or 0) - workspace:GetServerTimeNow())
		card.about.Text = if left > 0 then `{good.about}\nОсталось {left // 60}:{string.format("%02d", left % 60)}` else good.about
	end
end
for _, good in shown do
	if good.pass then player:GetAttributeChangedSignal("Pass_" .. good.key):Connect(refresh) end
	if good.hero then player:GetAttributeChangedSignal("Own_" .. good.hero):Connect(refresh) end
	task.spawn(function() -- the price of this player: Roblox may show different ones
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(good.id, if good.pass then Enum.InfoType.GamePass else Enum.InfoType.Product) end)
		if ok and type(info) == "table" and info.PriceInRobux then cards[good.key].price = info.PriceInRobux end
		refresh()
	end)
end
refresh()

local function open(on: boolean)
	if on == menu.Enabled then return end
	if on and (not player:GetAttribute("Hero") or player:GetAttribute("Menu") or Scene.running() or workspace:GetAttribute("Cutscene")) then return end
	if on then
		refresh()
		growth.Scale = 0.86
		Parts.tween(growth, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		player:SetAttribute("Menu", menu.Name) -- the fight waits
	elseif player:GetAttribute("Menu") == menu.Name then
		player:SetAttribute("Menu", nil)
	end
	menu.Enabled = on
end
player:GetAttributeChangedSignal("Menu"):Connect(function() -- another window has come instead
	if player:GetAttribute("Menu") ~= menu.Name then menu.Enabled = false end
end)
task.spawn(function() -- the time that is left
	while true do
		task.wait(1)
		if menu.Enabled then refresh() end
	end
end)
plus.Activated:Connect(function() open(not menu.Enabled) end)
sheet.close.Activated:Connect(function() open(false) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.M then open(not menu.Enabled) end
end)
remote.OnClientEvent:Connect(function(what: string)
	if what == "paid" then open(false) end -- there is something to see
end)
