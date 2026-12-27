-- The rebirth on the screen: the window of the altar on the roof, the golden light when somebody begins anew, stars and a golden ring for whoever has done it.
-- It only shows and asks: TycoonServer does it (RebirthData).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthData")) :: any
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local GiftFX = require(ReplicatedStorage:WaitForChild("GiftFX")) :: any
local Parts = (require(ReplicatedStorage:WaitForChild("CombatHud")) :: any).parts
local remote = ReplicatedStorage:WaitForChild("Tycoon") :: RemoteEvent
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local make, text, round, stroke, shade, tween = Parts.make, Parts.text, Parts.round, Parts.stroke, Parts.shade, Parts.tween
local rgb = Color3.fromRGB
local WHITE, SOFT, GOLD, INK = Color3.new(1, 1, 1), rgb(205, 212, 232), rgb(255, 205, 70), rgb(10, 12, 20)
local BLACK = Enum.Font.GothamBlack
local LEFT = Enum.TextXAlignment.Left
local function count(): number return player:GetAttribute("Rebirths") or 0 end

-- The window: left what he gets, right what goes and what stays ------------------------------------------------------------
local sheet = Parts.sheet(home, "RebirthMenu", 23, "ПЕРЕРОЖДЕНИЕ", Vector2.new(720, 400))
local menu, window, growth = sheet.gui, sheet.window, sheet.growth
local function card(name: string, x: number, wide: number, color: Color3): Frame
	local c = make("Frame", window, { Name = name, Position = UDim2.new(x, if x == 0 then 12 else 4, 0, 46), Size = UDim2.new(wide, -16, 1, -112), BackgroundColor3 = rgb(34, 39, 62) })
	round(c, 14)
	stroke(c, color, 2)
	return c
end
local gets = card("Gets", 0, 0.5, GOLD)
local loses = card("Loses", 0.5, 0.5, rgb(95, 108, 150))
text(gets, "ТЫ ПОЛУЧИШЬ НАВСЕГДА", 14, GOLD, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18), Font = BLACK, TextXAlignment = LEFT })
local more = text(gets, "", 26, WHITE, { Position = UDim2.new(0, 14, 0.12, 6), Size = UDim2.new(1, -28, 0.24, 0), Font = BLACK, TextXAlignment = LEFT })
local plate = make("Frame", gets, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.56, 0), Size = UDim2.fromOffset(58, 58), BackgroundColor3 = WHITE })
round(plate)
shade(plate, rgb(122, 78, 16), rgb(40, 24, 8))
stroke(plate, GOLD, 2.5)
local icon = make("Frame", plate, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.96, 0.96) })
local giftName = text(gets, "", 16, WHITE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 84, 0.56, -8), Size = UDim2.new(1, -96, 0, 20), Font = BLACK, TextXAlignment = LEFT })
local giftAbout = text(gets, "", 13, SOFT, { Position = UDim2.new(0, 84, 0.56, -6), Size = UDim2.new(1, -96, 0, 34), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
text(gets, "Звезда над именем и золотое кольцо", 13, SOFT, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -6), Size = UDim2.new(1, -28, 0, 34), TextWrapped = true, TextXAlignment = LEFT })
text(loses, "НАЧНЁТСЯ ЗАНОВО", 14, rgb(255, 140, 130), { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18), Font = BLACK, TextXAlignment = LEFT })
local gone = text(loses, "", 13, WHITE, { Position = UDim2.new(0, 14, 0, 28), Size = UDim2.new(1, -28, 0.5, -34), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
text(loses, "ОСТАНЕТСЯ С ТОБОЙ", 14, rgb(150, 255, 170), { Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.new(1, -28, 0, 18), Font = BLACK, TextXAlignment = LEFT })
text(loses, "Герои, все способности и ульта, костюм, питомцы, осколки, покупки", 13, WHITE, { Position = UDim2.new(0, 14, 0.5, 20), Size = UDim2.new(1, -28, 0.5, -24), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
local no = make("TextButton", window, { Name = "Later", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(0.34, -16, 0, 44), BackgroundColor3 = rgb(58, 65, 94), Font = BLACK, TextSize = 16, TextColor3 = WHITE, Text = "ПОЗЖЕ" })
local go = make("TextButton", window, { Name = "Go", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.new(0.66, -12, 0, 44), BackgroundColor3 = rgb(214, 138, 20), Font = BLACK, TextSize = 16, TextColor3 = WHITE, Text = "" })
for _, b in { no, go } do
	round(b, 12)
	make("UIStroke", b, { Color = INK, Thickness = 1.5, Transparency = 0.3 })
end

local sure = 0 -- the first press only asks again, for a few seconds
local function ask(on: boolean)
	sure = if on then os.clock() + 5 else 0
	go.Text = if on then "ТОЧНО? НАЖМИ ЕЩЁ РАЗ" else "ПЕРЕРОДИТЬСЯ"
	go.BackgroundColor3 = if on then rgb(206, 62, 50) else rgb(214, 138, 20)
end
local function refresh()
	local n = count()
	more.Text = `Доход x{Rebirth.times(n)} → x{Rebirth.times(n + 1)}`
	local new = Rebirth.GIFTS[n + 1]
	local shown = new or Rebirth.GIFTS[Rebirth.gift(n, player:GetAttribute("Set_gift")) or 1]
	for _, old in icon:GetChildren() do old:Destroy() end
	Icons.other(icon, shown.id)
	giftName.Text = if new then `НОВЫЙ ДАР: {shown.name}` else `ТВОЙ ДАР: {shown.name}`
	giftAbout.Text = shown.about
	local coins = (player:GetAttribute("Coins") or 0) + (player:GetAttribute("Bank") or 0)
	gone.Text = `Все постройки базы и монеты.\nСейчас у тебя {Data.text(coins)}: сначала можно потратить их на яйца питомцев`
end
local function open(on: boolean)
	if on == menu.Enabled then return end
	if on and (player:GetAttribute("Menu") or Scene.running()) then return end
	menu.Enabled = on
	player:SetAttribute("Menu", if on then "RebirthMenu" else nil)
	if not on then return end
	ask(false)
	refresh()
	growth.Scale = 0.9
	tween(growth, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
end
for _, name in { "Coins", "Set_gift" } do player:GetAttributeChangedSignal(name):Connect(function() if menu.Enabled then refresh() end end) end
sheet.close.Activated:Connect(function() open(false) end)
no.Activated:Connect(function() open(false) end)
go.Activated:Connect(function()
	if os.clock() > sure then
		ask(true)
		local mark = sure
		task.delay(5, function() if sure == mark then ask(false) end end)
		return
	end
	open(false)
	remote:FireServer("rebirth")
end)

-- He has done it: words over the picture for a moment, high above the hero --------------------------------------------------
local gui = make("ScreenGui", home, { Name = "RebirthTitle", ResetOnSpawn = false, DisplayOrder = 12, Enabled = false })
local title = text(gui, "", 44, GOLD, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 90), Size = UDim2.new(1, -40, 0, 50), Font = BLACK, TextTransparency = 1 })
local under = text(gui, "", 18, WHITE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 144), Size = UDim2.new(1, -40, 0, 26), Font = BLACK, TextTransparency = 1 })
local lines = { make("UIStroke", title, { Color = rgb(90, 44, 6), Thickness = 3, Transparency = 1 }), make("UIStroke", under, { Color = INK, Thickness = 2, Transparency = 1 }) }
local function celebrate(n: number)
	local new = Rebirth.GIFTS[n]
	local words = if new then `Доход x{Rebirth.times(n)} навсегда. Новый дар: {new.name}` else `Доход x{Rebirth.times(n)} навсегда`
	if math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500 then -- on a phone there is no room for it: said where everything is said
		local line = home:FindFirstChild("TycoonGui")
		local bell = line and line:FindFirstChild("Say") :: BindableEvent?
		if bell then bell:Fire(words, GOLD, 5) end
		return
	end
	title.TextSize = if gui.AbsoluteSize.X <= 1000 then 32 else 44 -- in a small window the goal stands beside it
	title.Text, under.Text = `ПЕРЕРОЖДЕНИЕ {n}`, words
	gui.Enabled = true
	for _, l in { title, under } do tween(l, 0.35, { TextTransparency = 0 }) end
	for _, l in lines do tween(l, 0.35, { Transparency = 0 }) end
	task.wait(4.2)
	for _, l in { title, under } do tween(l, 0.6, { TextTransparency = 1 }) end
	for _, l in lines do tween(l, 0.6, { Transparency = 1 }) end
	task.wait(0.7)
	gui.Enabled = false
end
remote.OnClientEvent:Connect(function(what: string, value: any)
	if what == "altar" then
		open(true)
	elseif what == "rebirth" and value.who then
		local mine = value.who == player
		local base = Data.origin(value.who:GetAttribute("Base") or 1)
		local near = (workspace.CurrentCamera.CFrame.Position - base.Position).Magnitude < 260
		if near or mine then GiftFX.dawn(base, true) end
		if mine then celebrate(value.count) end
	end
end)

-- Stars over the names of the others, a golden ring at the feet of everybody -------------------------------------------------
type Mark = { root: BasePart, count: number, halo: (boolean) -> (), stars: BillboardGui? }
local marks: { [Player]: Mark } = {}
local function mark(other: Player, root: BasePart, n: number): Mark
	local stars: BillboardGui? = nil
	if other ~= player then -- over his own head everybody aims: his stars are beside his coins (TycoonClient)
		stars = make("BillboardGui", root, { Name = "RebirthStars", Size = UDim2.fromScale(5, 0.9), StudsOffsetWorldSpace = Vector3.new(0, 4.3, 0), MaxDistance = 90, LightInfluence = 0 })
		local l = text(stars :: any, Rebirth.stars(n), 20, GOLD, { TextScaled = true, Font = BLACK })
		make("UIStroke", l, { Color = rgb(90, 44, 6), Thickness = 1.5 })
	end
	return { root = root, count = n, halo = GiftFX.halo(root, n), stars = stars }
end
local function drop(other: Player)
	local m = marks[other]
	marks[other] = nil
	if not m then return end
	if m.stars then m.stars:Destroy() end
	for _, child in m.root:GetChildren() do if child.Name == "RebirthFoot" then child:Destroy() end end
end
Players.PlayerRemoving:Connect(drop)
while true do
	local film = Scene.running() or workspace:GetAttribute("Cutscene") ~= nil
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, other in Players:GetPlayers() do
		local n = other:GetAttribute("Rebirths") or 0
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local m: Mark? = marks[other]
		if m and (m.root ~= root or m.count ~= n) then
			drop(other)
			m = nil
		end
		if not character or not root or n < 1 then continue end
		if not m then
			m = mark(other, root, n)
			marks[other] = m :: Mark
		end
		local head = character:FindFirstChild("Head") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local on = not film and head ~= nil and head.Transparency < 0.9 and humanoid ~= nil and humanoid.Health > 0 and not other:GetAttribute("Entering") and not character:GetAttribute("Burrowed") and not character:GetAttribute("Riding")
		;(m :: Mark).halo(on and (root.Position - eye).Magnitude < 140)
		local stars = (m :: Mark).stars
		if stars then stars.Enabled = on end
	end
	task.wait(0.2)
end
