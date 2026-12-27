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
local WHITE, SOFT, GOLD, GREEN, GREY = Color3.new(1, 1, 1), rgb(205, 212, 232), rgb(255, 205, 70), rgb(52, 178, 84), rgb(58, 65, 94)
local BLACK = Enum.Font.GothamBlack

local purse = home:WaitForChild("TycoonGui"):WaitForChild("Purse")
purse:SetAttribute("Room", 98) -- the number makes room for the button
local plus = make("TextButton", purse, { Name = "ShopButton", Position = UDim2.fromOffset(152, 4), Size = UDim2.fromOffset(40, 33), BackgroundColor3 = GREEN, Text = "+", Font = BLACK, TextSize = 26, TextColor3 = WHITE })
round(plus, 10)
stroke(plus, rgb(150, 255, 170), 1.5)

local sheet = Parts.sheet(home, "ShopMenu", 21, "МАГАЗИН", Vector2.new(860, 430))
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local field = make("Frame", window, { Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 1, -60), BackgroundTransparency = 1 })

local shown: { any } = {}
for _, good in Shop.GOODS do if good.id > 0 then table.insert(shown, good) end end
local cards: { [string]: any } = {}
local GAP = 8
for i, good in shown do
	local card = make("Frame", field, { Name = good.key, Position = UDim2.new((i - 1) / #shown, GAP / 2, 0, 0), Size = UDim2.new(1 / #shown, -GAP, 1, 0), BackgroundColor3 = WHITE })
	round(card, 14)
	shade(card, if good.pass then rgb(92, 62, 168) else rgb(150, 98, 26), rgb(26, 24, 44))
	stroke(card, if good.pass then rgb(170, 140, 255) else GOLD, 2)
	local picture = make("Frame", card, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(1, -16, 0.36, -8), BackgroundTransparency = 1 })
	if good.picture then
		local icon = make("Frame", picture, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		make("UIAspectRatioConstraint", icon, { AspectRatio = 1 })
		Icons.icon(icon, good.picture[1], good.picture[2])
	else
		for n = 1, 2 do -- two coins, one behind the other
			local coin = make("Frame", picture, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if n == 1 then 0.58 else 0.44, if n == 1 then 0.42 else 0.54), Size = UDim2.fromScale(0.84, 0.84), BackgroundColor3 = if n == 1 then rgb(225, 150, 35) else GOLD, ZIndex = n })
			make("UIAspectRatioConstraint", coin, { AspectRatio = 1 })
			round(coin)
			stroke(coin, rgb(120, 68, 8), 3)
			if n == 1 then continue end
			local inner = make("Frame", coin, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), BackgroundColor3 = rgb(255, 224, 120), ZIndex = n })
			round(inner)
			stroke(inner, rgb(214, 140, 30), 2)
			text(inner, good.sign or "", 26, rgb(120, 68, 8), { Font = BLACK, ZIndex = n })
		end
	end
	text(card, good.name, 14, WHITE, { Position = UDim2.new(0, 6, 0.36, 4), Size = UDim2.new(1, -12, 0, 32), Font = BLACK, TextWrapped = true })
	local about = text(card, good.about, 12, SOFT, { Position = UDim2.new(0, 6, 0.36, 38), Size = UDim2.new(1, -12, 0.64, -88), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local buy = make("TextButton", card, { Name = "Buy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 38), BackgroundColor3 = GREEN, Text = "КУПИТЬ", Font = BLACK, TextSize = 15, TextColor3 = WHITE })
	round(buy, 10)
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
