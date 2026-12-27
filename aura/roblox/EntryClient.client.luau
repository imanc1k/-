-- The way into the game: the ten heroes step out one after another, the player looks at them, picks one (or buys one) and wakes up on the own base.
-- Tap or any key: skip the parade. Buttons, swipe, arrows, A/D, digits: look at another hero. Button, Enter, space: play him.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
if player:GetAttribute("Hero") then return end
player:SetAttribute("Menu", "EntryGui") -- the fight waits, and the other menus stay shut

local home = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui") -- dark at once: nobody has to see the world being put together
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ClipToDeviceSafeArea = "EntryGui", false, true, 40, false
gui.Parent = home
local curtain = Instance.new("Frame") -- wider than the screen: reaches under the camera of a phone
curtain.Name, curtain.AnchorPoint, curtain.Position, curtain.Size = "Curtain", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 400, 1, 400)
curtain.BackgroundColor3, curtain.BorderSizePixel, curtain.ZIndex = Color3.fromRGB(8, 9, 18), 0, 20
curtain.Parent = gui

local hidden: { ScreenGui } = {}
local function hide(other: Instance)
	if not other:IsA("ScreenGui") or other == gui or other.Name == "BossScene" or not other.Enabled then return end
	other.Enabled = false
	table.insert(hidden, other)
end
for _, other in home:GetChildren() do hide(other) end
local arriving = home.ChildAdded:Connect(function(other) task.defer(hide, other) end) -- the other scripts are still making theirs
local core: { Enum.CoreGuiType } = {}
for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat } do -- they would lie on the heroes and on the card
	pcall(function()
		if not StarterGui:GetCoreGuiEnabled(kind) then return end
		StarterGui:SetCoreGuiEnabled(kind, false)
		table.insert(core, kind)
	end)
end

local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Heroes, Data, FX, Scene, Icons, Stage = module("HeroData"), module("TycoonData"), module("CombatFX"), module("UltScene"), module("HeroIcons"), module("EntryStage")
local Parts = module("CombatHud").parts
local make, tween, round, stroke, text, shade, press = Parts.make, Parts.tween, Parts.round, Parts.stroke, Parts.text, Parts.shade, Parts.press
local combat, tycoon = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent, ReplicatedStorage:WaitForChild("Tycoon") :: RemoteEvent
local INK, WHITE, GOLD = Color3.fromRGB(10, 12, 20), Color3.new(1, 1, 1), Color3.fromRGB(255, 205, 70)
local BLACK, LEFT, TOP = Enum.Font.GothamBlack, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
local COUNT = #Heroes.order
local EACH = 0.68 -- seconds from one hero to the next
Scene.hold(true)

local loading = text(curtain, "СТИХИИ: БИТВА БАЗ", 34, WHITE, { Font = BLACK, ZIndex = 21 })
loading.TextWrapped = true

-- Screen ---------------------------------------------------------------------------------------------------------------
local world = make("TextButton", gui, { Name = "World", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 0 })
local big = text(gui, "", 60, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.new(1, 0, 0, 80), Font = BLACK, TextTransparency = 1 }) -- the name of whoever steps out
local bigEdge = make("UIStroke", big, { Color = INK, Thickness = 4, Transparency = 1 })
local skipHint = text(gui, "Нажми, чтобы пропустить", 14, WHITE, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(260, 20), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.25, TextStrokeTransparency = 0.6 })

local ui = make("Frame", gui, { Name = "Choice", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
local heading = text(ui, "ВЫБЕРИ СТИХИЮ", 20, WHITE, { Font = BLACK, TextStrokeTransparency = 0.4 })
local keys = text(ui, "Стрелки или A и D: смотреть.  Enter: играть", 14, Color3.fromRGB(205, 212, 232), { TextStrokeTransparency = 0.6 })
local card = make("Frame", ui, { Name = "Card", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.08 })
round(card, 16)
shade(card, Color3.fromRGB(26, 30, 48), Color3.fromRGB(11, 13, 23))
local cardEdge = stroke(card, WHITE, 2)
local title = text(card, "", 26, WHITE, { Font = BLACK, TextXAlignment = LEFT })
local purse = text(card, "", 14, GOLD, { Font = BLACK, TextXAlignment = Enum.TextXAlignment.Right })
local about = text(card, "", 13, Color3.fromRGB(205, 212, 232), { TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP })
local go = make("TextButton", card, { Name = "Go", AnchorPoint = Vector2.new(0.5, 1), Font = BLACK, TextSize = 18, TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.AtEnd, Text = "", AutoButtonColor = true })
round(go, 12)
make("UIStroke", go, { Color = INK, Thickness = 1.5, Transparency = 0.3 })
local goScale = make("UIScale", go, {})
press(go, goScale)
local Shop = module("ShopData")
local robux = make("TextButton", card, { Name = "Robux", AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = Color3.fromRGB(52, 178, 84), Font = BLACK, TextSize = 18, TextColor3 = WHITE, Text = "", Visible = false }) -- the second way to a hero who costs shards
round(robux, 12)
make("UIStroke", robux, { Color = INK, Thickness = 1.5, Transparency = 0.3 })
local refresh: () -> ()
local looking, busy, open = 1, false, false
local look: (number) -> ()
local chips = {}
for i, kind in Heroes.order do
	local hero = Heroes.list[kind]
	local b = make("ImageButton", ui, { Name = kind, AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = WHITE, AutoButtonColor = false, Image = "" })
	round(b, 14)
	shade(b, hero.deep:Lerp(hero.dark, 0.2), hero.dark)
	local icon = make("Frame", b, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94), ClipsDescendants = true })
	Icons.badge(icon, kind)
	local veil = make("Frame", b, { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	round(veil, 14)
	local taken = text(b, "ЗАНЯТО", 11, Color3.fromRGB(255, 130, 130), { Name = "Taken", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.96, 0.3), Font = BLACK, TextScaled = true, ZIndex = 3, Visible = false })
	stroke(taken, INK, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	local scale = make("UIScale", b, {})
	chips[i] = { button = b, veil = veil, taken = taken, edge = stroke(b, hero.main, 1.5), scale = scale }
	b.Activated:Connect(function() look(i) end)
end
local arrows = {}
for _, way in { -1, 1 } do
	local b = make("TextButton", ui, { Name = if way < 0 then "Back" else "Next", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Text = if way < 0 then "<" else ">", Font = BLACK, TextSize = 24, TextColor3 = WHITE, AutoButtonColor = false })
	round(b)
	stroke(b, Color3.fromRGB(150, 165, 200), 1.5)
	press(b, make("UIScale", b, {}))
	arrows[way] = b
	b.Activated:Connect(function() look((looking - 1 + way) % COUNT + 1) end)
end

local wideGo = UDim2.new(1, -20, 0, 44) -- the button when it is alone
local titleScale = 1
local free = 0.6 -- the part of the screen left of the card, there the hero stands
local roof, ground = 60, 80 -- points: from the upper edge of the gui to below the heading, from its lower edge to above the buttons
local function layout()
	local size = gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local small, upright = math.min(size.X, size.Y) <= 500, size.X < size.Y
	local gap = if small then 5 else 8
	local w = math.floor(math.clamp((size.X - 20) / COUNT - gap, 24, if small then 58 else 78))
	for i, c in chips do
		c.button.Size = UDim2.fromOffset(w, w)
		c.button.Position = UDim2.new(0.5, (i - (COUNT + 1) / 2) * (w + gap), 1, -8)
	end
	local below = w + 20
	local wide = if upright then size.X - 20 else math.floor(math.clamp(size.X * 0.4, 296, 460))
	local k = if small then 1 else 1.25
	local high = math.floor(130 * k)
	local top = size.Y - below - high
	card.Position, card.Size = UDim2.new(1, -10, 0, top), UDim2.fromOffset(wide, high)
	free = if upright then 1 else 1 - (wide + 10) / size.X
	roof = if small then 42 elseif UserInputService.KeyboardEnabled then 136 else 114
	ground = if upright then size.Y - top + 8 else below
	titleScale = k
	title.TextSize, title.Position, title.Size = 24 * k, UDim2.fromOffset(14, 6), UDim2.new(0.55, -14, 0, 28 * k)
	purse.TextSize, purse.Position, purse.Size = 13 * k, UDim2.new(0.5, 0, 0, 6), UDim2.new(0.5, -14, 0, 28 * k)
	about.TextSize, about.Position, about.Size = math.floor(12.5 * k), UDim2.fromOffset(14, 6 + 29 * k), UDim2.new(1, -28, 0, 38 * k)
	go.TextSize, wideGo = if wide < 330 then 16 else 18 * k, UDim2.new(1, -20, 0, 44 * k)
	robux.TextSize, robux.Position, robux.Size = go.TextSize, UDim2.new(1, -10, 1, -9), UDim2.new(0.36, -14, 0, 44 * k)
	if refresh then refresh() end
	local middle = size.X * free / 2
	local head = if small then 18 else 34
	heading.TextSize, heading.AnchorPoint, heading.TextXAlignment = head, Vector2.new(if small then 1 else 0.5, 0), if small then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
	heading.Position, heading.Size = if small then UDim2.fromOffset(size.X * free - 14, 14) else UDim2.fromOffset(middle, 72), UDim2.fromOffset(size.X * free - 20, head + 6)
	keys.Visible = UserInputService.KeyboardEnabled and not small
	keys.AnchorPoint, keys.Position, keys.Size = Vector2.new(0.5, 0), UDim2.fromOffset(middle, 114), UDim2.fromOffset(size.X * free - 20, 20)
	for way, b in arrows do b.Position = UDim2.fromOffset(if way < 0 then 36 else size.X * free - 36, (size.Y - below) * (if upright then 0.4 else 0.55)) end
	big.TextSize = if small then 40 else 72
	loading.TextSize = math.min(size.X * 0.05, 54)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

local function owned(kind: string): boolean return Heroes.owns(player, kind) end
function refresh()
	local kind = Heroes.order[looking]
	local hero, coins = Heroes.list[kind], player:GetAttribute("Coins")
	title.Text, title.TextColor3 = hero.name, hero.main:Lerp(WHITE, 0.25)
	title.TextSize = (if hero.shards then 17 else 24) * titleScale -- the longest name of all
	purse.Text = if coins and hero.shards then `{Data.text(player:GetAttribute("Shards") or 0)} осколков` elseif coins then `{Data.text(coins)} монет` else ""
	cardEdge.Color = hero.main
	about.Text = (if hero.trait then `{hero.trait}. ` else "") .. hero.about
	for i, c in chips do
		c.edge.Color, c.edge.Thickness = if i == looking then WHITE else Heroes.list[Heroes.order[i]].main, if i == looking then 3 else 1.5
		local taken = Heroes.holder(Heroes.order[i], player) ~= nil
		c.taken.Visible = taken
		c.veil.BackgroundTransparency = if taken then 0.3 elseif owned(Heroes.order[i]) then 1 else 0.5
	end
	local good = if coins and hero.shards and not owned(kind) then Shop.hero(kind) else nil
	robux.Visible = good ~= nil
	go.Size = if good then UDim2.new(0.64, -10, 0, wideGo.Y.Offset) else wideGo
	go.AnchorPoint, go.Position = if good then Vector2.new(0, 1) else Vector2.new(0.5, 1), if good then UDim2.new(0, 10, 1, -9) else UDim2.new(0.5, 0, 1, -9)
	if good then robux.Text = `{good.price} R$` end
	local holder = Heroes.holder(kind, player)
	if busy then
		go.Text, go.BackgroundColor3 = "СЕКУНДУ…", Color3.fromRGB(70, 78, 104)
	elseif holder then
		go.Text, go.BackgroundColor3 = `ЗАНЯТО: {holder.DisplayName}`, Color3.fromRGB(110, 60, 62) -- one element for one player on a server
	elseif not owned(kind) and Heroes.lent(player) == kind then
		go.Text, go.BackgroundColor3 = "ИГРАТЬ В ЭТОТ РАЗ", Color3.fromRGB(52, 178, 84) -- all of his own are taken
	elseif owned(kind) then
		go.Text, go.BackgroundColor3 = "ИГРАТЬ", Color3.fromRGB(52, 178, 84)
	elseif not coins then
		go.Text, go.BackgroundColor3 = "ЗАГРУЖАЮ…", Color3.fromRGB(70, 78, 104) -- the save has not come yet
	elseif hero.shards then
		go.Text, go.BackgroundColor3 = Heroes.offer(hero, player:GetAttribute("Shards") or 0)
	elseif coins >= hero.price then
		go.Text, go.BackgroundColor3 = `КУПИТЬ ЗА {Data.text(hero.price)}`, Color3.fromRGB(214, 150, 30)
	else
		go.Text, go.BackgroundColor3 = `НУЖНО ЕЩЁ {Data.text(hero.price - coins)}`, Color3.fromRGB(110, 60, 62)
	end
end
layout()

-- The stage ------------------------------------------------------------------------------------------------------------
local function body(): Model -- complete and with its clothes on; HasAppearanceLoaded alone says yes while the torso and the head are still on their way
	local character = player.Character or player.CharacterAdded:Wait()
	local from, still, count = os.clock(), os.clock(), -1
	while true do
		character = player.Character or character
		local now = os.clock()
		local parts = #character:GetDescendants()
		if parts ~= count then still, count = now, parts end
		local whole, dressed = Stage.whole(character)
		if whole and (now - from > 3 or dressed and player:HasAppearanceLoaded() and now - still >= 0.3) then break end
		if now - from > 20 and character:FindFirstChild("HumanoidRootPart") and character:FindFirstChildOfClass("Humanoid") then break end -- better a hero with something missing than none
		task.wait(0.1)
	end
	return character
end
local stage = Stage.build(body())
local camera = workspace.CurrentCamera
local WIDE, NEAR = 50, 40 -- fields of view of the parade and of the look at one hero
local gliding, near, since, resting = 1, 0, os.clock(), 0 -- which hero the camera is at, how far it has come from the parade to the close look
local entered, over = 0, false -- how many have stepped out; the parade is done

local function overview(): CFrame -- all of them
	local size = camera.ViewportSize
	local t = math.tan(math.rad(WIDE) / 2)
	local half = math.sin((COUNT - 1) / 2 * Stage.STEP) * Stage.RADIUS + 5
	local far = math.max(half / (t * size.X / math.max(size.Y, 1)), 12)
	local line = Stage.TOP * CFrame.new(0, 0, -math.cos((COUNT - 1) / 2 * Stage.STEP) * Stage.RADIUS)
	return CFrame.lookAt((line * CFrame.new(0, 7 + far * 0.08, far)).Position, (line * CFrame.new(0, 3.6, -8)).Position)
end
local function close(i: number): CFrame -- one hero, in the middle of what the card leaves free
	local size, spot = camera.ViewportSize, Stage.spot(i)
	local t = math.tan(math.rad(NEAR) / 2)
	local tall = stage.top(i) + 0.5 -- from the floor to the hair, floating and all
	local toes = tall * 0.07 -- a foot put forward looks lower than the floor under him
	-- Between these heights of the screen he has to stand. Asked every time: at the start the camera says for a moment that its picture is 1x1.
	local above = math.max(size.Y - gui.AbsoluteSize.Y, 0) -- the edge the device keeps for itself
	local over_ = math.clamp((above + roof) / math.max(size.Y, 1), 0, 0.4)
	local under = math.clamp(1 - ground / math.max(size.Y, 1), over_ + 0.2, 1)
	local far = math.max((if math.min(size.X, size.Y) <= 500 then 14.5 else 12.5) * Scene.fit(1.1), (tall + toes) / (2 * t * (under - over_)) + 0.8) -- hair and hands are a little nearer than he
	local aside = (1 - free) * far * t * size.X / math.max(size.Y, 1)
	local high = math.max((tall - toes) / 2 - (1 - over_ - under) * t * far, 0.4) -- of the eye: his middle comes to the middle of that room, but never under the floor
	local sway = math.sin(os.clock() * 0.5) * 0.25
	return spot * CFrame.new(-aside + sway, high, -far) * CFrame.Angles(0, math.pi, 0)
end
local function parade(i: number): CFrame -- goes along with whoever is stepping out
	local eye = Stage.spot(i - 0.5) * CFrame.new(0, 2.4, -14 * Scene.fit(1.2))
	return CFrame.lookAt(eye.Position, (Stage.spot(i + 0.15) * CFrame.new(0, 3.3, 0)).Position)
end

local finished = false
local function begin() -- the parade is over: choose
	if over then return end
	over = true
	for i = 1, COUNT do stage.enter(i, true) end
	for i = 1, COUNT do stage.wear(i, false) end
	tween(big, 0.2, { TextTransparency = 1 })
	tween(bigEdge, 0.2, { Transparency = 1 })
	skipHint.Visible = false
	since = os.clock()
	gliding = 1
	task.delay(1.5, function()
		if finished then return end
		open = true
		ui.Visible = true
		local first = 1 -- the first one that he can play
		for i, kind in Heroes.order do
			if not Heroes.holder(kind, player) and (owned(kind) or Heroes.lent(player) == kind) then
				first = i
				break
			end
		end
		look(first)
	end)
end
function look(i: number)
	if busy or finished then return end
	if i ~= looking then FX.sound(gui, "Whoosh", 0.25, 1.9) end
	looking, resting = i, 0
	stage.choose(i)
	local c = chips[i]
	c.scale.Scale = 1.15
	tween(c.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	refresh()
end

local posing = RunService.PreSimulation:Connect(function(dt) stage.pose(dt) end)
RunService:BindToRenderStep("Entry", Enum.RenderPriority.Camera.Value + 1, function(dt)
	stage.step(dt)
	if player:GetAttribute("Watching") then return end -- a boss has the screen now, afterwards it goes on here
	camera.CameraType = Enum.CameraType.Scriptable
	local now = os.clock() - since
	if not over then
		gliding += (math.clamp(entered, 1, COUNT) - gliding) * (1 - math.exp(-4.5 * dt))
		camera.CFrame, camera.FieldOfView = parade(gliding), WIDE
		return
	end
	if not open then -- back, until all can be seen
		local k = math.clamp(now / 0.9, 0, 1)
		camera.CFrame, camera.FieldOfView = camera.CFrame:Lerp(overview(), k * k * (3 - 2 * k)), WIDE
		return
	end
	gliding += (looking - gliding) * (1 - math.exp(-7 * dt))
	near = math.min(near + dt / 0.9, 1)
	local k = near * near * (3 - 2 * near)
	camera.CFrame, camera.FieldOfView = overview():Lerp(close(gliding), k), WIDE + (NEAR - WIDE) * k
	resting = if math.abs(gliding - looking) < 0.4 and near > 0.6 then resting + dt else 0
	if resting > 0.12 then stage.wear(looking, true) end -- not everybody on the way there
end)

-- Choosing -------------------------------------------------------------------------------------------------------------
local function choose()
	if not open or busy or finished then return end
	local kind = Heroes.order[looking]
	local hero, coins = Heroes.list[kind], player:GetAttribute("Coins")
	local holder = Heroes.holder(kind, player)
	if holder or not owned(kind) and Heroes.lent(player) ~= kind then
		if not holder and coins and (if hero.shards then (player:GetAttribute("Shards") or 0) >= hero.shards else coins >= hero.price) then
			tycoon:FireServer("hero", kind)
		else
			go.Rotation = 1.5
			tween(go, 0.3, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		end
		return
	end
	busy = true
	refresh()
	combat:FireServer(kind)
	task.delay(3, function() -- was not heard: the body had just been knocked over or was not there
		if finished then return end
		busy = false
		refresh()
	end)
end
go.Activated:Connect(choose)
robux.Activated:Connect(function()
	local good = Shop.hero(Heroes.order[looking])
	if good then tycoon:FireServer("shop", good.key) end
end)
player:GetAttributeChangedSignal("Shards"):Connect(function() refresh() end)
player:GetAttributeChangedSignal("Coins"):Connect(function() refresh() end)
Heroes.watch(function() if not finished then refresh() end end)
for i, kind in Heroes.order do
	player:GetAttributeChangedSignal("Own_" .. kind):Connect(function()
		refresh()
		if looking == i and player:GetAttribute("Own_" .. kind) and player:GetAttribute("Coins") and open then choose() end -- just bought: play it
	end)
end

local function leave() -- a flash in the colour of the hero, behind it the own base
	if finished then return end
	finished = true
	local hero = Heroes.list[player:GetAttribute("Hero")]
	curtain.BackgroundColor3 = hero.main:Lerp(WHITE, 0.35)
	loading.Text = ""
	FX.sound(gui, "Thunder", 0.35, 1.5)
	tween(curtain, 0.22, { BackgroundTransparency = 0 })
	task.wait(0.26)
	RunService:UnbindFromRenderStep("Entry")
	posing:Disconnect()
	arriving:Disconnect()
	stage.destroy()
	ui.Visible, big.Visible, world.Visible, skipHint.Visible = false, false, false, false
	if not player:GetAttribute("Watching") then
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, Scene.view
		Scene.follow()
		local base = player:GetAttribute("Base")
		if base and not player:GetAttribute("Trial") then -- a newcomer wakes up on the island of his trial, there TrialClient has the camera
			local o = Data.origin(base)
			camera.CFrame = CFrame.lookAt(o * Vector3.new(0, 10, -34), o * Vector3.new(0, 4, 0))
		end
		Scene.hold(false)
	end
	for _, other in hidden do other.Enabled = true end
	for _, kind in core do pcall(function() StarterGui:SetCoreGuiEnabled(kind, true) end) end
	if player:GetAttribute("Menu") == "EntryGui" then player:SetAttribute("Menu", nil) end
	tween(curtain, 0.5, { BackgroundTransparency = 1 })
	task.wait(0.55)
	gui:Destroy()
end
player:GetAttributeChangedSignal("Hero"):Connect(function() if player:GetAttribute("Hero") then leave() end end)
player:GetAttributeChangedSignal("Watching"):Connect(function() -- the film of the boss gives the controls back when it ends
	if player:GetAttribute("Watching") or finished then return end
	task.wait(1)
	if not finished then Scene.hold(true) end
end)

-- Finger, mouse, keys --------------------------------------------------------------------------------------------------
local down: Vector3? = nil
world.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then down = input.Position end
end)
world.InputEnded:Connect(function(input)
	local from = down
	if not from or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
	down = nil
	if not over then begin() return end
	if not open then return end
	local way = input.Position.X - from.X
	if math.abs(way) > 36 then look(math.clamp(looking + (if way < 0 then 1 else -1), 1, COUNT)) return end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	local i = stage.light(ray.Origin, ray.Direction)
	if i then look(i) end
end)
local K = Enum.KeyCode
local STEPS = { [K.Left] = -1, [K.A] = -1, [K.DPadLeft] = -1, [K.Right] = 1, [K.D] = 1, [K.DPadRight] = 1 }
local PLAY = { [K.Return] = true, [K.KeypadEnter] = true, [K.Space] = true, [K.ButtonA] = true }
local DIGITS = { K.One, K.Two, K.Three, K.Four, K.Five, K.Six, K.Seven, K.Eight, K.Nine, K.Zero }
local typing = UserInputService.InputBegan:Connect(function(input, processed)
	if processed or finished or (input.UserInputType ~= Enum.UserInputType.Keyboard and input.UserInputType ~= Enum.UserInputType.Gamepad1) then return end
	if not over then begin() return end
	if not open then return end
	local step, digit = STEPS[input.KeyCode], table.find(DIGITS, input.KeyCode)
	if step then look((looking - 1 + step) % COUNT + 1) elseif digit then look(digit) elseif PLAY[input.KeyCode] then choose() end
end)
gui.Destroying:Connect(function() typing:Disconnect() end)

-- The parade -----------------------------------------------------------------------------------------------------------
if player:GetAttribute("Hero") then leave() return end
loading.Text = ""
tween(curtain, 0.6, { BackgroundTransparency = 1 })
task.wait(0.3)
for i, kind in Heroes.order do
	if over then break end
	entered = i
	stage.enter(i)
	local hero = Heroes.list[kind]
	big.Text, big.TextColor3, big.TextTransparency, bigEdge.Transparency = hero.name, hero.main:Lerp(WHITE, 0.25), 0, 0
	local size = if math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500 then 40 else 72
	big.TextSize = size * 1.35
	tween(big, 0.22, { TextSize = size }, Enum.EasingStyle.Back)
	if FX.quality >= 0.9 then -- a strong device shows the auras already now, two or three at a time
		task.delay(Stage.WALK, function() if not over then stage.wear(i, true) end end)
		task.delay(Stage.WALK + 1.5, function() if not over then stage.wear(i, false) end end)
	end
	task.wait(EACH)
end
if not over then task.wait(0.7) end
begin()
