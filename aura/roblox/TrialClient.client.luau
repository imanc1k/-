-- What a newcomer sees of his trial (TrialServer): what to do, a button to skip it, and the dark moment in which his powers go out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Trial") :: RemoteEvent
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Data, Heroes, FX, Scene = module("TrialData"), module("HeroData"), module("CombatFX"), module("UltScene")
local Parts = module("CombatHud").parts
local make, tween, round, stroke, text, press = Parts.make, Parts.tween, Parts.round, Parts.stroke, Parts.text, Parts.press
local INK, WHITE = Color3.fromRGB(10, 12, 20), Color3.new(1, 1, 1)
local BLACK = Enum.Font.GothamBlack

local gui = make("ScreenGui", nil, { Name = "TrialGui", ResetOnSpawn = false, Enabled = false })
gui.Parent = player:WaitForChild("PlayerGui")
local order = make("Frame", gui, { Name = "Order", BackgroundColor3 = INK, BackgroundTransparency = 0.25, Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(196, 70) }) -- where the coins are otherwise
round(order, 14)
local edge = stroke(order, WHITE, 2)
local title = text(order, "", 16, WHITE, { Name = "Title", Font = BLACK, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 22) })
local under = text(order, "", 13, Color3.fromRGB(214, 220, 238), { Name = "Under", Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 34), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
local grow = make("UIScale", order, {})
local skip = make("TextButton", gui, { Name = "Skip", Position = UDim2.fromOffset(14, 150), Size = UDim2.fromOffset(126, 40), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Font = BLACK, TextSize = 13, TextColor3 = WHITE, Text = "ПРОПУСТИТЬ", AutoButtonColor = true })
round(skip, 12)
press(skip, make("UIScale", skip, {}))
skip.Activated:Connect(function()
	skip.Visible = false
	remote:FireServer("skip")
end)

local dark = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "TrialDark", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 35, Enabled = false })
local curtain = make("Frame", dark, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = Color3.fromRGB(8, 9, 18), BackgroundTransparency = 1 })
local gone = text(dark, "СИЛА УГАСЛА", 44, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.94, 0, 0, 60), Font = BLACK, TextTransparency = 1 })
local back = text(dark, "Построй базу, и она вернётся", 20, Color3.fromRGB(255, 225, 130), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.new(0.94, 0, 0, 30), TextTransparency = 1 })

local function tell(words: string, small: string)
	title.Text, under.Text = words, small
	grow.Scale = 1.1
	tween(grow, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	if math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500 then return end
	local line = player.PlayerGui:FindFirstChild("TycoonGui") -- on a large screen in the middle as well: nobody looks into the corner
	local bell = line and line:FindFirstChild("Say") :: BindableEvent?
	if bell then bell:Fire(words, edge.Color, 2.6) end
end
local function sea() -- from the high cameras of the ultimates the far sea of the great island would be a blue square with straight edges
	local island = workspace:FindFirstChild("Island")
	local water = island and island:FindFirstChild("Sea", true)
	if water and water:IsA("BasePart") then water.Transparency = if player:GetAttribute("Trial") then 1 else 0 end
end
player:GetAttributeChangedSignal("Trial"):Connect(sea)
local acts: { [string]: () -> () } = {
	begin = function()
		sea()
		local hero = Heroes.list[player:GetAttribute("Hero") or "dragon"]
		edge.Color = hero.main
		tell("ПОБЕДИ ТЕНЕЙ!", "Все силы твои: жми кнопки")
		skip.Visible, gui.Enabled = true, true
		task.wait(0.35) -- EntryClient has its flash on the screen until then
		local o = Data.origin(player:GetAttribute("Trial") or 1)
		if not player:GetAttribute("Watching") then workspace.CurrentCamera.CFrame = CFrame.lookAt(o * (Data.START + Vector3.new(0, 7, 15)), o * Vector3.new(0, 3, 0)) end
	end,
	ult = function() tell("УЛЬТА ГОТОВА!", "Накрой их всех одним ударом") end,
	used = function()
		gui.Enabled = false
		task.wait(3)
		if not Scene.running() then task.wait(4) end -- the cube of the atom hero has no film
		while Scene.running() do task.wait(0.1) end
		task.wait(1.6)
		remote:FireServer("seen")
	end,
	over = function()
		gui.Enabled, dark.Enabled = false, true
		gone.TextSize = if math.min(dark.AbsoluteSize.X, dark.AbsoluteSize.Y) <= 500 then 32 else 52
		FX.sound(gui, "Thunder", 0.4, 0.7)
		tween(curtain, 0.5, { BackgroundTransparency = 0 })
		tween(gone, 0.5, { TextTransparency = 0 })
		task.wait(0.7)
		tween(back, 0.4, { TextTransparency = 0 })
		task.wait(1.9)
		for _, item in { gone, back } do tween(item, 0.4, { TextTransparency = 1 }) end
		tween(curtain, 0.6, { BackgroundTransparency = 1 })
		task.wait(0.65)
		dark.Enabled = false
	end,
}
remote.OnClientEvent:Connect(function(what: string)
	local act = acts[what]
	if act then act() end
end)
