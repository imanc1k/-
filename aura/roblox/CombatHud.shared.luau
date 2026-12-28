-- What the player presses: the row of abilities, the list of heroes and the settings. It only shows and asks: CombatClient and the server decide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local Shop = require(ReplicatedStorage:WaitForChild("ShopData")) :: any
local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthData")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("UiKit")) :: any
local player = Players.LocalPlayer

local INK, PANEL, WHITE = Kit.INK, Kit.CARD, Color3.new(1, 1, 1)
local GOLD, GREEN, RED = Color3.fromRGB(255, 205, 70), Kit.GREEN, Color3.fromRGB(235, 95, 85)
local BOLD, BLACK = Enum.Font.GothamBold, Enum.Font.GothamBlack
local GREETING = "ВЫБЕРИ СТИХИЮ"
local Hud = {}

-- Small parts ---------------------------------------------------------------------------------------------------
local function make(class: string, parent: Instance?, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do (item :: any)[key] = value end
	item.Parent = parent
	return item
end
local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function round(parent: Instance, radius: number?) make("UICorner", parent, { CornerRadius = if radius then UDim.new(0, radius) else UDim.new(1, 0) }) end
local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	return make("UIStroke", parent, { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function text(parent: Instance, words: string, size: number, color: Color3, props: { [string]: any }?): TextLabel
	local l = make("TextLabel", nil, { BackgroundTransparency = 1, Font = BOLD, TextSize = size, TextColor3 = color, Text = words, Size = UDim2.fromScale(1, 1) })
	for key, value in props or {} do l[key] = value end
	l.Parent = parent
	return l
end
local function shade(parent: Instance, a: Color3, b: Color3, turn: number?) make("UIGradient", parent, { Color = ColorSequence.new(a, b), Rotation = turn or 90 }) end
local function press(b: GuiButton, scale: UIScale) -- the button gives way under the finger
	b.MouseButton1Down:Connect(function() tween(scale, 0.06, { Scale = 0.88 }) end)
	b.MouseButton1Up:Connect(function() tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(scale, 0.18, { Scale = 1 }) end)
end

-- A text button with a slanted plate that gives way under the finger. `shape`: "tile" for an upright one.
local function button(b: TextButton, shape: string?): TextButton
	Kit.button(b, shape)
	press(b, b:FindFirstChildOfClass("UIScale") or make("UIScale", b, {}))
	return b
end

-- One round button: dark ink outside, a rim in the colour of the hero (`edge`), a dark well with the picture, and a shadow that drains away while it cools down.
type Disk = { button: ImageButton, icon: Frame, name: TextLabel, count: TextLabel, veil: UIGradient, cover: Frame, edge: UIStroke, fill: UIGradient, scale: UIScale, key: TextLabel, last: string }
local RIM = 3.5
local function disk(parent: Instance, key: string): Disk
	local middle, half = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	local b = make("ImageButton", parent, { AnchorPoint = middle, BackgroundColor3 = INK, AutoButtonColor = false, Image = "" })
	round(b)
	local shadow = make("Frame", b, { Name = "Shadow", BackgroundColor3 = Color3.fromRGB(20, 8, 30), BackgroundTransparency = 0.5, Position = UDim2.fromOffset(0, 3), Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	round(shadow)
	local well = make("Frame", b, { Name = "Well", AnchorPoint = middle, Position = half, Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = WHITE })
	round(well)
	local fill = make("UIGradient", well, { Rotation = 90 })
	local edge = stroke(well, WHITE, RIM)
	make("UIGradient", edge, { Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 140, 160)), Rotation = 90 })
	local scale = make("UIScale", b, {})
	local icon = make("Frame", b, { BackgroundTransparency = 1, AnchorPoint = middle, Position = half, Size = UDim2.fromScale(0.92, 0.92) })
	local cover = make("Frame", b, { AnchorPoint = middle, Position = half, BackgroundColor3 = Color3.fromRGB(14, 6, 22), BackgroundTransparency = 0.25, Size = UDim2.new(1, -5, 1, -5), Visible = false, ZIndex = 2 })
	round(cover)
	local veil = make("UIGradient", cover, { Rotation = 90 })
	local count = text(b, "", 26, WHITE, { Font = BLACK, ZIndex = 4 })
	Kit.ink(count, 2.5)
	local name = text(b, "", 11, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.new(1.3, 0, 0, 13), Font = BLACK, ZIndex = 5 })
	Kit.ink(name)
	local hint = text(b, key, 12, WHITE, { AnchorPoint = middle, Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(if #key > 1 then 38 else 22, 19), BackgroundColor3 = Kit.VIOLET, BackgroundTransparency = 0, Font = BLACK, ZIndex = 6 })
	round(hint, 6)
	stroke(hint, INK, 2)
	press(b, scale)
	return { button = b, icon = icon, name = name, count = count, veil = veil, cover = cover, edge = edge, fill = fill, scale = scale, key = hint, last = "" }
end
local function sign(parent: Instance, key: string, picture: string?): Disk -- a button that is only its picture: the row of the menus
	local d = disk(parent, key)
	d.button.BackgroundTransparency = 1
	for _, name in { "Shadow", "Well" } do (d.button:FindFirstChild(name) :: any).Visible = false end
	d.icon.Size = UDim2.fromScale(1, 1)
	d.key.Position = UDim2.fromScale(0.5, 1)
	if picture then Kit.picture(d.icon, picture) end
	return d
end
-- The row of the menus under Roblox's own buttons: heroes, pets, rewards, settings, and the crown of the owner.
local function spot(place: number): (UDim2, UDim2) return UDim2.fromOffset(37 + (place - 1) * 48, 26), UDim2.fromOffset(44, 44) end
local function dim(d: Disk, left: number) -- how much of the button still lies in the shadow, 0..1
	d.cover.Visible = left > 0.001
	if left <= 0.001 then return end
	local k = math.clamp(1 - left, 0.002, 0.996)
	d.veil.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(k, 1), NumberSequenceKeypoint.new(k + 0.002, 0), NumberSequenceKeypoint.new(1, 0) })
end

-- A window over everything: the game dark behind it, a violet panel, its name on a red plate that sticks out at the top, X. `from`: where the panel begins;
-- a window with tabs lets them stick out as well. The places in the window are counted from its upper edge, not from that of the panel.
local function sheet(home: Instance, name: string, order: number, words: string, most: Vector2, picture: string?, from: number?): any
	local gui = make("ScreenGui", home, { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, Enabled = false, ClipToDeviceSafeArea = false })
	make("TextButton", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = Color3.fromRGB(18, 6, 32), BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false }) -- nothing behind it can be pressed; as far as the round corners of a phone
	local window = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(0.94, 0, 0.88, 0), BackgroundTransparency = 1 })
	make("UISizeConstraint", window, { MaxSize = most })
	local top = from or 8
	local floor = make("Frame", window, { Name = "Floor", Position = UDim2.fromOffset(0, top + 6), Size = UDim2.new(1, 0, 1, -top), BackgroundColor3 = Color3.fromRGB(20, 8, 30), BackgroundTransparency = 0.35 }) -- its shadow
	round(floor, 20)
	local panel = make("Frame", window, { Name = "Panel", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), BackgroundColor3 = WHITE })
	round(panel, 20)
	shade(panel, Kit.PLUM, Kit.DEEP)
	stroke(panel, INK, 4)
	round(Kit.stripes(panel), 20)
	local growth = make("UIScale", window, {})
	local plate = make("Frame", window, { Name = "Heading", BackgroundTransparency = 1, Rotation = -2 })
	Kit.plate(plate, "slab", Kit.RED)
	local heading = text(plate, words, 24, WHITE, { Position = UDim2.fromOffset(if picture then 34 else 18, 0), Size = UDim2.new(1, if picture then -48 else -36, 1, -4), Font = BLACK })
	Kit.ink(heading, 3)
	if picture then Kit.picture(plate, picture, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 12, 0.5, -2), Size = UDim2.fromOffset(52, 52), ZIndex = 2 }) end
	local close = make("TextButton", window, { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, top - 8), Size = UDim2.fromOffset(44, 42), BackgroundColor3 = Kit.RED, Text = "", Font = BLACK, TextSize = 18, TextColor3 = WHITE, ZIndex = 3 })
	button(close, "tile")
	Kit.picture(close, "cross", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -1), Size = UDim2.fromOffset(28, 28), ZIndex = 3 })

	local probe = Kit.row(home) -- the part of Roblox's row at the top that its own buttons leave free
	local function header() -- the name stands beside those buttons, not under them
		local at, free = window.AbsolutePosition, probe.AbsolutePosition
		local under = at.Y - 6 < free.Y + probe.AbsoluteSize.Y
		plate.Position = UDim2.fromOffset(if under then math.max((free.X - at.X) / growth.Scale + 24, 26) else 26, -6)
		plate.Size = UDim2.fromOffset(math.max((utf8.len(heading.Text) or 0) * 19 + (if picture then 66 else 50), 170), 44)
	end
	window:GetPropertyChangedSignal("AbsolutePosition"):Connect(header)
	probe:GetPropertyChangedSignal("AbsolutePosition"):Connect(header)
	heading:GetPropertyChangedSignal("Text"):Connect(header)
	header()
	return { gui = gui, window = window, growth = growth, heading = heading, close = close }
end
-- Tabs that stick out of the upper edge of a window (sheet with `from` = 62). Gives back a function that shows which one is open.
local function tabs(window: Instance, list: { { string } }, chosen: (string) -> ()): (string) -> ()
	local all = {}
	for i, tab in list do
		local b = make("TextButton", window, { Name = tab[1], Font = BLACK, TextSize = 14, TextColor3 = WHITE, Text = tab[2], BackgroundColor3 = Kit.DULL, ZIndex = 2 })
		button(b)
		all[tab[1]] = { b = b, i = i }
		b.Activated:Connect(function() chosen(tab[1]) end)
	end
	return function(name: string)
		for key, tab in all do
			local on = key == name
			tab.b.BackgroundColor3, tab.b.TextColor3 = if on then Kit.GOLD else Kit.DULL, if on then WHITE else Color3.fromRGB(205, 188, 240)
			tab.b.Position = UDim2.new(0.03 + (tab.i - 1) * 0.89 / #list, 0, 0, if on then 40 else 44)
			tab.b.Size = UDim2.new(0.89 / #list, -8, 0, if on then 40 else 35)
		end
	end
end
Hud.parts = { make = make, tween = tween, round = round, stroke = stroke, text = text, shade = shade, press = press, disk = disk, sign = sign, sheet = sheet, spot = spot, button = button, tabs = tabs, kit = Kit }

-- Phones and tablets: an arc round the button of the blow, beside Roblox's jump button, right of the hero. x and y of the middle from the lower right corner, width.
local TOUCH = {
	small = { punch = { 143, 60, 78 }, dash = { 224, 36, 46 }, wave = { 227, 98, 50 }, rain = { 195, 151, 50 }, skill = { 141, 176, 50 }, four = { 85, 162, 50 }, five = { 41, 124, 50 }, stolen = { 252, 159, 54 }, gift = { 28, 190, 44 }, ult = { 87, 235, 64 } },
	large = { punch = { 228, 140, 108 }, dash = { 342, 108, 66 }, wave = { 354, 196, 72 }, rain = { 304, 278, 72 }, skill = { 225, 318, 72 }, four = { 140, 302, 72 }, five = { 64, 252, 72 }, stolen = { 390, 288, 74 }, gift = { 58, 342, 66 }, ult = { 150, 407, 94 } },
}

-- api: attack(down), dash(), dashes(), cast(slot), gift(), aim(input), release(), pick(kind), buy(kind), mode(), aiming(), ready, total, touch(boolean), set(name, value)
function Hud.build(api: any): any
	local home = player:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", home, { Name = "CombatGui", ResetOnSpawn = false })
	local hud = {}

	-- The row -----------------------------------------------------------------------------------------------------
	local punch, dash = disk(gui, "ЛКМ"), disk(gui, "Q")
	punch.button.Name, dash.button.Name = "Punch", "Dash"
	Kit.picture(punch.icon, "punch", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86) })
	Kit.picture(dash.icon, "dash", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72) })
	punch.name.Text, dash.name.Text = "УДАР", "РЫВОК"
	local slots: { [string]: Disk } = {}
	for _, slot in Heroes.SLOTS do
		slots[slot] = disk(gui, Heroes.KEYS[slot])
		slots[slot].button.Name = if slot == "ult" then "Ult" else slot
	end
	local spikes = Kit.spikes(slots.ult.button, GOLD, { Name = "Spikes", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5), ZIndex = 0, Visible = false }) -- a crown of rays: the ultimate is ready
	local stolen = disk(gui, Heroes.KEYS.stolen) -- only the thief has it: the power he has taken
	stolen.button.Name, stolen.button.Visible = "Stolen", false
	stolen.button.Activated:Connect(function() api.cast("stolen") end)
	local gift = disk(gui, Rebirth.KEY) -- of the rebirth: only who has begun his base anew has it
	gift.button.Name, gift.button.Visible = "Gift", false
	gift.fill.Color = ColorSequence.new(Color3.fromRGB(92, 58, 20), Color3.fromRGB(40, 20, 24))
	gift.edge.Color = GOLD
	gift.button.Activated:Connect(function() api.gift() end)
	local function gifted(): any return Rebirth.GIFTS[Rebirth.gift(player:GetAttribute("Rebirths"), player:GetAttribute("Set_gift")) or 0] end
	local tip = text(gui, "", 16, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(420, 40), Position = UDim2.new(0.5, 0, 1, -108), ZIndex = 7, Font = BLACK, TextWrapped = true, TextTransparency = 1 })
	local tipEdge = make("UIStroke", tip, { Color = INK, Thickness = 2, Transparency = 1 })
	local tipMark = 0
	function hud.say(words: string, color: Color3?, time: number?)
		tipMark += 1
		local mark = tipMark
		tip.Text, tip.TextColor3, tip.TextTransparency, tipEdge.Transparency = words, color or WHITE, 0, 0
		task.delay(time or 1.8, function()
			if mark ~= tipMark then return end
			tween(tip, 0.3, { TextTransparency = 1 })
			tween(tipEdge, 0.3, { Transparency = 1 })
		end)
	end
	function hud.over(): boolean -- the cursor lies on a button: it does not point at a place in the world
		for _, item in gui:GetChildren() do
			local state = if item:IsA("GuiButton") then item.GuiState else nil
			if state == Enum.GuiState.Hover or state == Enum.GuiState.Press then return true end
		end
		return false
	end
	local function locked(slot: string): boolean return not player:GetAttribute("Has_" .. slot) end
	local function shortOf(slot: string): string? -- why it cannot be used at all
		if not locked(slot) then return nil end
		for _, item in Data.ITEMS do
			if item.unlock == slot then return `Сначала построй на базе «{item.name}» за {Data.text(item.price)} монет` end
		end
		return "Эта способность ещё закрыта"
	end
	hud.shortOf = shortOf

	local function held(b: GuiButton, act: (boolean) -> ())
		b.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			act(true)
			input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then act(false) end
			end)
		end)
	end
	held(punch.button, api.attack)
	dash.button.Activated:Connect(api.dash)
	for slot, d in slots do
		if slot == "ult" then
			d.button.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then api.aim(input) end
			end)
		else
			d.button.Activated:Connect(function() api.cast(slot) end)
		end
	end

	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	api.touch(touch)
	local shown = "" -- the hero whose buttons these are
	local own: Disk? = nil -- the button of the list of heroes
	local function layout()
		local size = gui.AbsoluteSize
		for _, d in { punch, dash, stolen, gift, own } do d.key.Visible = not touch end
		for _, d in slots do d.key.Visible = not touch end
		local function put(d: Disk, x: number, y: number, width: number) -- middle of the button, measured from the lower right corner
			d.button.Position, d.button.Size = UDim2.new(1, -x, 1, -y), UDim2.fromOffset(width, width)
			d.count.TextSize, d.name.TextSize = width * 0.36, math.max(width * 0.155, 10)
		end
		if touch then -- on a tablet Roblox's jump button is larger and stands further in
			local small = math.min(size.X, size.Y) <= 500
			for name, spot in if small then TOUCH.small else TOUCH.large do
				put(if name == "punch" then punch elseif name == "dash" then dash elseif name == "stolen" then stolen elseif name == "gift" then gift else slots[name], table.unpack(spot))
			end
			tip.AnchorPoint, tip.TextXAlignment, tip.TextYAlignment = Vector2.new(1, 0), Enum.TextXAlignment.Right, Enum.TextYAlignment.Top -- above the buttons, right of the coins
			tip.Position, tip.Size, tip.TextSize = UDim2.new(1, -16, 0, 4), UDim2.new(1, -306, 0, 60), if small then 15 else 18 -- right of the row of the menus
		else
			tip.AnchorPoint, tip.TextXAlignment, tip.TextYAlignment = Vector2.new(0.5, 1), Enum.TextXAlignment.Center, Enum.TextYAlignment.Bottom
			tip.Size, tip.TextSize = UDim2.fromOffset(460, 40), 16
			local row = { punch, dash, slots.wave, slots.rain, slots.skill, slots.four, slots.five, slots.ult }
			if shown == "void" then table.insert(row, 8, stolen) end
			if gifted() then table.insert(row, #row, gift) end -- the ultimate stays the last one
			local step = math.min(84, (size.X - 40) / #row)
			for i, d in row do
				put(d, 0, 54, if i == 1 or i == #row then step * 0.93 else step * 0.86)
				d.button.Position = UDim2.new(0.5, (i - (#row + 1) / 2) * step, 1, -54)
			end
			tip.Position = UDim2.new(0.5, 0, 1, -108)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	player:GetAttributeChangedSignal("Admin"):Connect(layout)
	UserInputService.LastInputTypeChanged:Connect(function(kind)
		local now: boolean? = if kind == Enum.UserInputType.Touch then true elseif kind == Enum.UserInputType.Keyboard or string.find(kind.Name, "Mouse") then false else nil
		if now == nil or now == touch then return end
		touch = now
		api.touch(touch)
		layout()
	end)
	layout()

	local worn: any = nil -- the gift on the button
	local function wear()
		worn = gifted()
		gift.button.Visible = worn ~= nil
		if worn then
			gift.name.Text = worn.name
			for _, old in gift.icon:GetChildren() do old:Destroy() end
			Kit.picture(gift.icon, worn.id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74) })
		end
		layout()
	end
	for _, name in { "Rebirths", "Set_gift" } do player:GetAttributeChangedSignal(name):Connect(wear) end
	wear()
	local function rests(now: number) -- the shadow on the gift
		local seconds = (api.ready.gift or 0) - now
		dim(gift, if seconds > 0 then math.clamp(seconds / math.max(api.total.gift or 1, 0.1), 0, 1) else 0)
		local number = if seconds <= 0 then "" elseif seconds >= 1 then tostring(math.ceil(seconds)) else string.format("%.1f", seconds)
		if gift.count.Text == number then return end
		if number == "" then
			gift.scale.Scale = 1.18
			tween(gift.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		gift.count.Text = number
	end

	local held_: string? = nil -- the stolen power on the button
	local function dress(kind: string) -- colours, pictures and names of the hero
		shown = kind
		stolen.button.Visible = kind == "void"
		held_ = nil
		layout()
		local hero = Heroes.list[kind]
		local main, deep, dark = if hero then hero.main else Color3.fromRGB(255, 205, 110), if hero then hero.deep else Color3.fromRGB(150, 90, 30), if hero then hero.dark else Color3.fromRGB(40, 28, 14)
		for _, d in { punch, dash } do
			d.fill.Color = ColorSequence.new(deep:Lerp(dark, 0.5), dark)
			d.edge.Color = main:Lerp(WHITE, 0.3)
		end
		for slot, d in slots do
			d.button.Visible = Heroes.has(kind, slot)
			d.fill.Color = ColorSequence.new(deep:Lerp(dark, 0.25), dark)
			d.edge.Color = main
			d.last = ""
			if hero then Icons.icon(d.icon, kind, slot) else Icons.other(d.icon, "punch") end
		end
	end

	local function robbed(now: number) -- the button of the stolen power: whose it is, how long he still has it, how long it rests
		local d = stolen
		local kind, slot = Heroes.stolen(player.Character)
		local key = if kind then `{kind}_{slot}` else "none"
		if key ~= held_ then
			held_ = key
			local hero = Heroes.list[kind or "void"]
			Icons.icon(d.icon, kind or "void", slot or "wave")
			d.fill.Color = ColorSequence.new(hero.deep:Lerp(hero.dark, 0.25), hero.dark)
			if kind then
				d.scale.Scale = 1.3
				tween(d.scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end
		Icons.fade(d.icon, if kind then 0 else 0.7)
		local number, words, left = "", "ПУСТО", 0
		d.edge.Color, d.edge.Thickness = Color3.fromRGB(90, 110, 150), RIM
		if kind and slot then
			local hero = Heroes.list[kind]
			local out = Heroes.again(player.Character, kind, slot)
			local ends = math.max(((player.Character :: Model):GetAttribute("StolenEnds") or 0) - workspace:GetServerTimeNow(), 0)
			words = if out then "ЕЩЁ РАЗ" else `{hero.powers[slot].name}  {math.ceil(ends)}` -- two spaces: Lang puts the two halves into English one by one
			d.edge.Color, d.edge.Thickness = hero.main:Lerp(WHITE, 0.35 + 0.35 * math.sin(now * (if out or ends < 5 then 12 else 5))), 4
			local seconds = (api.ready.stolen or 0) - now
			if seconds > 0 and not out then
				left = math.clamp(seconds / math.max(api.total.stolen or 1, 0.1), 0, 1)
				number = if seconds >= 1 then tostring(math.ceil(seconds)) else string.format("%.1f", seconds)
			end
		end
		dim(d, left)
		if d.count.Text ~= number then d.count.Text = number end
		if d.name.Text ~= words then d.name.Text = words end
	end

	local tick_, charged, taught = 0, true, 0
	RunService.Heartbeat:Connect(function(dt)
		tick_ += dt
		if tick_ < 0.05 then return end
		tick_ = 0
		local kind = api.mode()
		if kind ~= shown then dress(kind) end
		local now = os.clock()
		local learns = not touch or player:GetAttribute("Trial") ~= nil or player:GetAttribute("Task") ~= nil -- on a phone the names are there only in the first minutes: they would cover the pictures
		for _, d in { punch, dash, gift } do d.name.Visible = learns end
		if kind == "void" then robbed(now) end
		if worn then rests(now) end
		local hero = Heroes.list[kind]
		local left, back = api.dashes()
		dim(dash, if left > 0 then 0 else math.clamp((back - now) / Moves.dash.cooldown, 0, 1))
		local dashName = if left > 1 then `РЫВОК x{left}` else "РЫВОК"
		if dash.name.Text ~= dashName then dash.name.Text = dashName end
		for slot, d in slots do
			local shut = locked(slot)
			local words, number, left = if hero then hero.powers[slot].name elseif slot == "wave" then "ВОЛНА" else "ДОЖДЬ", "", 0
			if slot == "ult" then
				local full = if shut then 0 else math.clamp((player:GetAttribute("Ult") or 0) / Moves.ult.need, 0, 1)
				local aiming = api.aiming()
				left = 1 - full
				if full >= 1 and not charged and hero and taught < 2 then -- the first times: how it is aimed
					taught += 1
					hud.say(if touch then "Ульта готова! Зажми её кнопку и веди пальцем, куда ударить" else `Ульта готова! Зажми {Heroes.KEYS.ult} и наведи мышкой`, hero.pale, 4)
				end
				charged = full >= 1
				if aiming then words = if aiming == "cancel" then "ОТМЕНА" else "ЦЕЛЬСЯ" end
				if full < 1 and not shut then number = `{math.floor(full * 100)}%` end
				d.edge.Color = if full >= 1 and hero then hero.main:Lerp(WHITE, 0.35 + 0.35 * math.sin(now * 6)) else Color3.fromRGB(120, 115, 100)
				d.edge.Thickness = if full >= 1 then 4 + math.sin(now * 6) else RIM
				spikes.Visible = full >= 1
				if full >= 1 and hero then spikes.ImageColor3, spikes.Rotation = hero.main:Lerp(WHITE, 0.15), now * 14 % 360 end
			else
				local seconds = (api.ready[slot] or 0) - now
				local out = Heroes.again(player.Character, kind, slot) -- something of his is still out: the same button gives it the next order
				if out then words = out end
				d.edge.Color = if not hero then WHITE elseif out then hero.main:Lerp(WHITE, 0.35 + 0.35 * math.sin(now * 9)) else hero.main
				d.edge.Thickness = if out then 4 + math.sin(now * 9) else RIM
				if seconds > 0 and not out then
					left = math.clamp(seconds / math.max(api.total[slot] or 1, 0.1), 0, 1)
					if seconds > 0.95 or left < 0.9 then number = if seconds >= 1 then tostring(math.ceil(seconds)) else string.format("%.1f", seconds) end
				end
			end
			if not shut and Heroes.waits(player.Character, kind, slot) then words, number, left = "ЖДЁТ", "⌛", 1 end
			if shut then number, left = " ", 1 end
			if shut and not d.lock then d.lock = Kit.picture(d.button, "padlock", { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), ZIndex = d.count.ZIndex }) end
			if d.lock then d.lock.Visible = shut == true end
			dim(d, left)
			if d.count.Text ~= number then
				if number == "" and d.last ~= "" and d.last ~= " " then -- ready again
					d.scale.Scale = 1.18
					tween(d.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				end
				d.count.Text, d.last = number, number
			end
			if d.name.Text ~= words then d.name.Text = words end
			d.name.Visible = learns or hero == nil or words ~= hero.powers[slot].name
			Icons.fade(d.icon, if shut then 0.6 else 0)
		end
	end)

	-- The buttons in the panel of the coins --------------------------------------------------------------------------
	local top = make("ScreenGui", home, { Name = "HeroButtons", ResetOnSpawn = false, DisplayOrder = 1 })
	local heroes = sign(top, "H")
	heroes.button.Name = "HeroButton"
	heroes.button.Position, heroes.button.Size = spot(1)
	own = heroes
	layout()
	local gear = sign(top, "", "gear")
	gear.button.Name = "SettingsButton"
	gear.key.Visible = false
	gear.button.Position, gear.button.Size = spot(4)

	-- The list of heroes --------------------------------------------------------------------------------------------------
	local frame = sheet(home, "HeroMenu", 20, GREETING, Vector2.new(1020, 580), "fire")
	local menu, window, growth, heading, close = frame.gui, frame.window, frame.growth, frame.heading, frame.close
	local purse = text(window, "", 18, GOLD, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 8), Size = UDim2.new(0.4, 0, 0, 36), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Right })

	local grid = make("Frame", window, { Position = UDim2.fromOffset(12, 46), Size = UDim2.new(0.6, -18, 1, -58), BackgroundTransparency = 1 })
	make("UIGridLayout", grid, { CellSize = UDim2.new(0.25, -6, 1 / 3, -6), CellPadding = UDim2.fromOffset(7, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	local side = make("Frame", window, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 46), Size = UDim2.new(0.4, -10, 1, -58), BackgroundColor3 = PANEL, ClipsDescendants = true })
	round(side, 14)
	local sideEdge = stroke(side, WHITE, 3)
	local title = text(side, "", 24, WHITE, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 28), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Left })
	local about = text(side, "", 13, Color3.fromRGB(205, 212, 232), { Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 34), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	local list = make("ScrollingFrame", side, { Position = UDim2.fromOffset(8, 72), Size = UDim2.new(1, -12, 1, -128), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
	local lines = make("UIListLayout", list, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	local tiles = make("UIGridLayout", nil, { CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	local rows = {}
	local asked: string? = nil -- on a phone: the power whose words are shown
	local refresh: () -> ()
	for i, slot in Heroes.SLOTS do
		local row = make("TextButton", list, { Name = slot, Size = UDim2.new(1, -8, 0, 42), BackgroundColor3 = INK, BackgroundTransparency = 0.55, LayoutOrder = i, Text = "", AutoButtonColor = false })
		round(row, 10)
		local plate = make("Frame", row, { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = WHITE })
		round(plate, 9)
		local paint = make("UIGradient", plate, { Rotation = 90 })
		local icon = make("Frame", plate, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
		local name = text(row, "", 13, WHITE, { Position = UDim2.fromOffset(46, 3), Size = UDim2.new(1, -86, 0, 15), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Left })
		local words = text(row, "", 11, Color3.fromRGB(190, 198, 220), { Position = UDim2.fromOffset(46, 18), Size = UDim2.new(1, -50, 0, 23), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
		local mark = text(row, if slot == "ult" then "УЛЬТА" else "", 10, GOLD, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3), Size = UDim2.fromOffset(50, 14), Font = BLACK, TextXAlignment = Enum.TextXAlignment.Right })
		rows[slot] = { icon = icon, paint = paint, name = name, words = words, row = row, plate = plate, mark = mark, edge = stroke(plate, WHITE, 0) }
		row.Activated:Connect(function()
			asked = slot
			refresh()
		end)
	end
	local tall, compact = 0, false
	local function fit() -- the six powers fill the height there is: lines with words, on the low screen of a phone six pictures whose words come when one is touched
		local size = list.AbsoluteSize / growth.Scale
		if size.Y <= 0 then return end
		local small = size.Y < 230
		local high = if small then math.floor((size.Y - 7) / 2) else math.clamp(math.floor((size.Y - 27) / #Heroes.SLOTS), 38, 64)
		if small == compact and high == tall then return end
		tall, compact = high, small
		lines.Parent, tiles.Parent = if small then nil else list, if small then list else nil
		list.ScrollingEnabled, list.ScrollBarThickness = not small, if small then 0 else 4
		tiles.CellSize = UDim2.fromOffset(math.floor((size.X - 13) / 3), high)
		local k = high / 42
		for slot, row in rows do
			row.words.Visible, row.mark.Visible = not small, not small
			row.name.TextXAlignment = if small then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			row.name.TextColor3 = if small and slot == "ult" then GOLD else WHITE
			if small then
				local w = math.min(high - 17, (size.X - 13) / 3 - 6)
				row.plate.Size, row.plate.Position = UDim2.fromOffset(w, w), UDim2.new(0.5, -w / 2, 0, 3)
				row.name.TextSize, row.name.Position, row.name.Size = 11, UDim2.new(0, 0, 1, -14), UDim2.new(1, 0, 0, 13)
				continue
			end
			row.row.Size, row.plate.Size, row.plate.Position = UDim2.new(1, -8, 0, high), UDim2.fromOffset(high - 6, high - 6), UDim2.fromOffset(3, 3)
			row.name.TextSize, row.words.TextSize = math.floor(13 * k ^ 0.6 + 0.5), math.floor(11 * k ^ 0.6 + 0.5)
			row.name.Position, row.name.Size = UDim2.fromOffset(high + 4, 3 * k), UDim2.new(1, -high - 44, 0, 15 * k)
			row.words.Position, row.words.Size = UDim2.fromOffset(high + 4, 18 * k), UDim2.new(1, -high - 8, 0, high - 18 * k - 1)
		end
		refresh()
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local go = make("TextButton", side, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.new(1, -20, 0, 42), BackgroundColor3 = GREEN, Font = BLACK, TextSize = 18, TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
	button(go)

	local robux = make("TextButton", side, { Name = "Robux", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -9), Size = UDim2.new(0.42, -14, 0, 42), BackgroundColor3 = GREEN, Font = BLACK, TextSize = 17, TextColor3 = WHITE, Text = "", Visible = false })
	button(robux)
	local looking = "dragon"
	local cards: { [string]: any } = {}
	local function owned(kind: string): boolean return Heroes.owns(player, kind) end
	local GREY, RED = Kit.DULL, Color3.fromRGB(186, 52, 78)
	function refresh()
		local coins, current = player:GetAttribute("Coins") or 0, player:GetAttribute("Hero")
		local shards = player:GetAttribute("Shards") or 0
		purse.Text = if Heroes.list[looking].shards then `{Data.text(shards)} осколков` else `{Data.text(coins)} монет`
		heading.Text = if current then "СТИХИИ" else GREETING
		close.Visible = current ~= nil
		for kind, card in cards do
			local hero = Heroes.list[kind]
			local mine = owned(kind)
			card.edge.Color = if kind == looking then GOLD elseif kind == current then GREEN else INK
			card.edge.Thickness = 3
			card.veil.BackgroundTransparency = if mine then 1 else 0.45 -- those that are not bought yet stand in the shadow
			local taken = Heroes.holder(kind, player) ~= nil
			card.price.Text = if kind == current then "ТВОЯ" elseif taken then "ЗАНЯТО" elseif mine then "ОТКРЫТ" elseif hero.shards then `{hero.shards} осколков` else Data.text(hero.price)
			card.price.TextColor3 = if kind == current then GREEN elseif taken then Color3.fromRGB(255, 130, 130) elseif mine then Color3.fromRGB(200, 210, 235) elseif (if hero.shards then shards >= hero.shards else coins >= hero.price) then Color3.fromRGB(150, 255, 170) else GOLD
		end
		local hero = Heroes.list[looking]
		title.Text, title.TextColor3 = hero.name, hero.main:Lerp(WHITE, 0.25)
		about.Text = (if hero.trait then `{hero.trait}. ` else "") .. hero.about
		sideEdge.Color = hero.main
		if compact and asked then about.Text = `{hero.powers[asked].name}: {hero.powers[asked].about}` end
		for slot, row in rows do
			local p = hero.powers[slot]
			row.edge.Color, row.edge.Thickness = hero.main:Lerp(WHITE, 0.4), if compact and asked == slot then 2.5 else 0
			Icons.icon(row.icon, looking, slot)
			row.paint.Color = ColorSequence.new(hero.deep, hero.dark)
			row.name.Text = p.name .. (if touch then "" else `  [{Heroes.KEYS[slot]}]`)
			row.words.Text = p.about
		end
		if looking == current then
			go.Text, go.BackgroundColor3 = "ТЫ УЖЕ ИГРАЕШЬ ЗА НЕГО", GREY
		elseif current and owned(looking) and hero.shards then
			go.Text, go.BackgroundColor3 = "ИГРАТЬ", GREEN -- he is paid for: his owner may change to him at any time
		elseif current and owned(looking) then
			go.Text, go.BackgroundColor3 = "ВЫБОР ПРИ ВХОДЕ", GREY -- picked once for the whole visit
		elseif not current and Heroes.holder(looking, player) then
			go.Text, go.BackgroundColor3 = `ЗАНЯТО: {(Heroes.holder(looking, player) :: Player).DisplayName}`, RED
		elseif not current and not owned(looking) and Heroes.lent(player) == looking then
			go.Text, go.BackgroundColor3 = "ИГРАТЬ В ЭТОТ РАЗ", GREEN
		elseif owned(looking) then
			go.Text, go.BackgroundColor3 = "ИГРАТЬ", GREEN
		elseif hero.shards then
			go.Text, go.BackgroundColor3 = Heroes.offer(hero, shards)
		elseif coins >= hero.price then
			go.Text, go.BackgroundColor3 = `КУПИТЬ ЗА {Data.text(hero.price)}`, Color3.fromRGB(214, 150, 30)
		else
			go.Text, go.BackgroundColor3 = `НУЖНО ЕЩЁ {Data.text(hero.price - coins)}`, Color3.fromRGB(186, 52, 78)
		end
		local good = if hero.shards and not owned(looking) then Shop.hero(looking) else nil -- the second way to him
		robux.Visible = good ~= nil
		go.AnchorPoint, go.Position = if good then Vector2.new(0, 1) else Vector2.new(0.5, 1), if good then UDim2.new(0, 10, 1, -9) else UDim2.new(0.5, 0, 1, -9)
		go.Size = if good then UDim2.new(0.58, -10, 0, 42) else UDim2.new(1, -20, 0, 42)
		go.TextSize = if good then 14 else 18
		if good then robux.Text = `{good.price} R$` end
	end
	for i, kind in Heroes.order do
		local hero = Heroes.list[kind]
		local card = make("ImageButton", grid, { Name = kind, LayoutOrder = i, BackgroundColor3 = WHITE, AutoButtonColor = false, Image = "", ClipsDescendants = true })
		round(card, 12)
		shade(card, hero.deep:Lerp(hero.dark, 0.2), hero.dark:Lerp(Color3.new(0, 0, 0), 0.3))
		local edge = stroke(card, INK, 3)
		local face = make("Frame", card, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -12), Size = UDim2.fromScale(1, 1) })
		make("UIAspectRatioConstraint", face, { AspectRatio = 1, AspectType = Enum.AspectType.ScaleWithParentSize, DominantAxis = Enum.DominantAxis.Width })
		Icons.face(face, kind)
		local veil = make("Frame", card, { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		round(veil, 12)
		local name = text(card, hero.name, if hero.shards then 10 else 14, WHITE, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -17), Size = UDim2.new(1, 0, 0, 17), Font = BLACK, ZIndex = 3 })
		make("UIStroke", name, { Color = INK, Thickness = 2.5 })
		local price = text(card, "", if hero.shards then 9 else 12, GOLD, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 15), Font = BLACK, ZIndex = 3 })
		cards[kind] = { edge = edge, veil = veil, price = price }
		card.Activated:Connect(function()
			looking, asked = kind, nil
			refresh()
		end)
	end
	fit()
	local function open(on: boolean)
		if on == menu.Enabled then return end
		if on then
			looking, asked = player:GetAttribute("Hero") or looking, nil
			refresh()
			growth.Scale = 0.86
			tween(growth, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
			player:SetAttribute("Menu", menu.Name) -- the fight waits: no blows while choosing
		elseif player:GetAttribute("Menu") == menu.Name then
			player:SetAttribute("Menu", nil)
		end
		menu.Enabled = on
	end
	hud.open = open
	function hud.look(kind: string) -- the menu shows this hero
		looking, asked = kind, nil
		if menu.Enabled then refresh() end
	end
	robux.Activated:Connect(function()
		local good = Shop.hero(looking)
		if good then api.robux(good.key) end
	end)
	go.Activated:Connect(function()
		local coins, hero = player:GetAttribute("Coins") or 0, Heroes.list[looking]
		local current = player:GetAttribute("Hero")
		if looking == current then
			open(false)
		elseif owned(looking) and hero.shards then
			api.pick(looking)
		elseif not current and not Heroes.holder(looking, player) and (owned(looking) or Heroes.lent(player) == looking) then
			api.pick(looking)
		elseif owned(looking) or not current and Heroes.holder(looking, player) then
			go.Rotation = 1.5 -- his choice stands until he leaves, or somebody else has it
			tween(go, 0.3, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		elseif coins >= hero.price then
			api.buy(looking)
		else
			go.Rotation = 1.5
			tween(go, 0.3, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		end
	end)
	close.Activated:Connect(function() open(false) end)
	heroes.button.Activated:Connect(function() open(not menu.Enabled) end)
	local function heroChanged()
		local kind = player:GetAttribute("Hero")
		heroes.fill.Color = if kind then ColorSequence.new(Heroes.list[kind].deep, Heroes.list[kind].dark) else ColorSequence.new(Color3.fromRGB(90, 70, 30), Color3.fromRGB(30, 24, 12))
		heroes.edge.Color = if kind then Heroes.list[kind].main else GOLD
		if kind then
			Icons.badge(heroes.icon, kind)
			open(false)
		end
		if menu.Enabled then refresh() end
	end
	player:GetAttributeChangedSignal("Hero"):Connect(heroChanged)
	Heroes.watch(function() if menu.Enabled then refresh() end end)
	for _, name in { "Coins", "Shards" } do player:GetAttributeChangedSignal(name):Connect(function() if menu.Enabled then refresh() end end) end
	for _, kind in Heroes.order do
		player:GetAttributeChangedSignal("Own_" .. kind):Connect(function()
			if not menu.Enabled then return end
			refresh()
			if player:GetAttribute("Own_" .. kind) and looking == kind and (Heroes.list[kind].shards or not player:GetAttribute("Hero")) then api.pick(kind) end -- just bought: play it
		end)
	end
	heroChanged()

	-- Settings ----------------------------------------------------------------------------------------------------------------
	local box = make("Frame", top, { Position = UDim2.fromOffset(266, 4), Size = UDim2.fromOffset(262, 206), BackgroundColor3 = PANEL, Visible = false })
	round(box, 14)
	stroke(box, INK, 4)
	text(box, "Качество эффектов", 13, WHITE, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 18), TextXAlignment = Enum.TextXAlignment.Left })
	local levels = {}
	for i, level in { { "AUTO", "Авто" }, { "LOW", "Низк." }, { "MEDIUM", "Сред." }, { "HIGH", "Выс." }, { "ULTRA", "Ультра" } } do
		local b = make("TextButton", box, { Position = UDim2.fromOffset(10 + (i - 1) * 49, 28), Size = UDim2.fromOffset(46, 32), BackgroundColor3 = Kit.DULL, Text = level[2], Font = BLACK, TextSize = 9, TextColor3 = WHITE })
		button(b, "tile")
		levels[level[1]] = b
		b.Activated:Connect(function() api.set("quality", level[1]) end)
	end
	local switches = {}
	for i, s in { { "shake", "Тряска камеры" }, { "flash", "Вспышки экрана" }, { "music", "Музыка" } } do
		text(box, s[2], 13, WHITE, { Position = UDim2.fromOffset(12, 30 + i * 42), Size = UDim2.new(1, -96, 0, 34), TextXAlignment = Enum.TextXAlignment.Left })
		local b = make("TextButton", box, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 30 + i * 42), Size = UDim2.fromOffset(74, 34), Font = BLACK, TextSize = 13, TextColor3 = WHITE, Text = "" })
		button(b)
		switches[s[1]] = b
		b.Activated:Connect(function() api.set(s[1], not api.settings[s[1]]) end)
	end
	-- Which gift of the rebirth lies on the button: only when there are two to choose from.
	local giftRow = make("Frame", box, { Name = "Gifts", Position = UDim2.fromOffset(0, 202), Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1, Visible = false })
	text(giftRow, "Дар перерождения", 13, WHITE, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 18), TextXAlignment = Enum.TextXAlignment.Left })
	local gifts = {}
	for i, g in Rebirth.GIFTS do
		local b = make("TextButton", giftRow, { Name = g.id, Position = UDim2.fromOffset(10 + (i - 1) * 82, 21), Size = UDim2.fromOffset(78, 34), BackgroundColor3 = Kit.DULL, Text = g.name, Font = BLACK, TextSize = 9, TextColor3 = WHITE })
		button(b)
		gifts[i] = b
		b.Activated:Connect(function() if i <= (player:GetAttribute("Rebirths") or 0) then api.set("gift", i) end end)
	end
	local function choice()
		local count = player:GetAttribute("Rebirths") or 0
		local now = Rebirth.gift(count, player:GetAttribute("Set_gift"))
		giftRow.Visible = count >= 2
		box.Size = UDim2.fromOffset(262, if count >= 2 then 268 else 202)
		for i, b in gifts do
			b.Visible = i <= count
			b.BackgroundColor3 = if i == now then GREEN else Kit.DULL
		end
	end
	for _, name in { "Rebirths", "Set_gift" } do player:GetAttributeChangedSignal(name):Connect(choice) end
	choice()
	function hud.settings() -- shows what is chosen
		for level, b in levels do b.BackgroundColor3 = if api.settings.quality == level then GREEN else Kit.DULL end
		for name, b in switches do
			b.Text = if api.settings[name] then "ВКЛ" else "ВЫКЛ"
			b.BackgroundColor3 = if api.settings[name] then GREEN else Color3.fromRGB(186, 52, 78)
		end
	end
	gear.button.Activated:Connect(function()
		box.Visible = not box.Visible
		top.DisplayOrder = if box.Visible then 3 else 1 -- over the button of the owner
	end)
	hud.settings()

	GuiService.MenuOpened:Connect(function() api.attack(false) end)
	return hud
end

return Hud
