-- What both bosses need on the screen: the film of the entrance that everybody watches, the name, the health bar, messages. Client-side only.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Scene = require(game:GetService("ReplicatedStorage"):WaitForChild("UltScene")) :: any
local Kit = require(game:GetService("ReplicatedStorage"):WaitForChild("UiKit")) :: any
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local Ui = {}

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function clock(): number return workspace:GetServerTimeNow() end
local function make(class: string, parent: Instance?, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do (item :: any)[key] = value end
	item.Parent = parent
	return item
end

-- Black bars, a curtain, the name in big letters and a button to skip ----------------------------------------
local gui = make("ScreenGui", home, { Name = "BossScene", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 50, Enabled = false }) -- the bars reach the edges of a phone with a notch
local function frame(anchorY: number): Frame
	return make("Frame", gui, { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, anchorY), Position = UDim2.fromScale(0, anchorY), Size = UDim2.fromScale(1, 0) })
end
local top, bottom, curtain = frame(0), frame(1), frame(0)
curtain.Size, curtain.BackgroundTransparency, curtain.ZIndex = UDim2.fromScale(1, 1), 1, 5
local title = make("TextLabel", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.13), Font = Enum.Font.FredokaOne, TextScaled = true, TextTransparency = 1 })
local edge = make("UIStroke", title, { Thickness = 4, Transparency = 1 })
local skipButton = make("TextButton", gui, {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -70, 0.89, 0), Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(16, 19, 30), BackgroundTransparency = 0.35,
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 16, Text = "ПРОПУСТИТЬ",
})
skipButton.BackgroundColor3 = Kit.VIOLET
Kit.button(skipButton)
local running, skip = false, false
skipButton.Activated:Connect(function() skip = true end)
function Ui.running(): boolean return running end

local controls: any = nil
local function hold(on: boolean) -- nobody walks off a base while watching
	if not controls then
		pcall(function() controls = (require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 3)) :: any):GetControls() end)
	end
	if controls then if on then controls:Disable() else controls:Enable() end end
end
local hidden: { ScreenGui } = {}
local CORE = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Health }
local wasOn: { Enum.CoreGuiType } = {}
local function curtains(on: boolean)
	if on then
		for _, other in home:GetChildren() do -- buttons and counters are out of the way for the scene
			if other:IsA("ScreenGui") and other ~= gui and other.Enabled then
				other.Enabled = false
				table.insert(hidden, other)
			end
		end
		for _, kind in CORE do
			if StarterGui:GetCoreGuiEnabled(kind) then
				StarterGui:SetCoreGuiEnabled(kind, false)
				table.insert(wasOn, kind)
			end
		end
	else
		for _, other in hidden do other.Enabled = true end
		table.clear(hidden)
		for _, kind in wasOn do StarterGui:SetCoreGuiEnabled(kind, true) end
		table.clear(wasOn)
	end
end

function Ui.title(text: string, color: Color3, dark: Color3, time: number)
	if not running then return end
	title.Text, title.TextColor3, edge.Color = text, color, dark
	title.Position = UDim2.fromScale(0.3, 0.76)
	tween(title, 0.3, { Position = UDim2.fromScale(0.5, 0.76), TextTransparency = 0 }, Enum.EasingStyle.Back)
	tween(edge, 0.3, { Transparency = 0 })
	task.delay(time, function()
		tween(title, 0.35, { TextTransparency = 1 })
		tween(edge, 0.35, { Transparency = 1 })
	end)
end

-- Everybody watches: `shot(t)` gives the place of the camera and its field of view on a wide screen, `start` is a time of the server.
function Ui.watch(start: number, length: number, shot: (number) -> (CFrame, number))
	local camera = workspace.CurrentCamera
	if running or not camera then return end
	running, skip = true, false
	local oldType, oldPlace = camera.CameraType, camera.CFrame
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local offset = if root then root.CFrame:ToObjectSpace(oldPlace) else nil
	gui.Enabled = true
	curtains(true)
	hold(true)
	top.Size, bottom.Size = UDim2.fromScale(1, 0), UDim2.fromScale(1, 0)
	tween(top, 0.4, { Size = UDim2.fromScale(1, 0.085) })
	tween(bottom, 0.4, { Size = UDim2.fromScale(1, 0.085) })
	curtain.BackgroundTransparency = 0
	tween(curtain, 0.5, { BackgroundTransparency = 1 })
	RunService:BindToRenderStep("BossScene", Enum.RenderPriority.Camera.Value, function()
		camera.CameraType = Enum.CameraType.Scriptable
		local size = camera.ViewportSize
		local tall = math.clamp(1.78 / math.max(size.X / math.max(size.Y, 1), 0.4), 1, 2) -- a phone held upright needs a wider view
		local place, view = shot(math.clamp(clock() - start, 0, length))
		camera.FieldOfView = math.clamp(view * tall, 20, 100)
		camera.CFrame = place
	end)
	while clock() - start < length - 0.35 and not skip do task.wait() end
	tween(curtain, 0.3, { BackgroundTransparency = 0 })
	task.wait(0.32)
	RunService:UnbindFromRenderStep("BossScene")
	camera.CameraType = if oldType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else oldType
	camera.FieldOfView = Scene.view -- not the old one: an effect may have widened it just then
	if offset and root and root.Parent then camera.CFrame = root.CFrame * offset end
	Scene.follow()
	player:SetAttribute("Watching", nil)
	local combat = game:GetService("ReplicatedStorage"):FindFirstChild("Combat") :: RemoteEvent?
	if combat then combat:FireServer("seen") end -- from now on he can hit and be hit
	curtains(false)
	hold(false)
	title.TextTransparency, edge.Transparency = 1, 1
	tween(top, 0.3, { Size = UDim2.fromScale(1, 0) })
	tween(bottom, 0.3, { Size = UDim2.fromScale(1, 0) })
	tween(curtain, 0.35, { BackgroundTransparency = 1 })
	task.wait(0.4)
	gui.Enabled = false
	running = false
end

-- Health bars and messages ------------------------------------------------------------------------------------
local hud = make("ScreenGui", home, { Name = "BossHud", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }) -- the bar stands between Roblox's own buttons at the top
local band = make("Frame", hud, { BackgroundColor3 = Color3.fromRGB(10, 3, 10), BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5) }) -- dark, fades to both sides: the sky behind the words may be red
make("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.28, 0), NumberSequenceKeypoint.new(0.72, 0), NumberSequenceKeypoint.new(1, 1) }) })
local note = make("TextLabel", hud, {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Font = Enum.Font.GothamBlack, TextWrapped = true, TextTransparency = 1, ZIndex = 2,
})
local noteEdge = make("UIStroke", note, { Color = Color3.fromRGB(24, 0, 12), Thickness = 2.5, Transparency = 1 })
local function place() -- on a phone the messages come at the lower edge, between the thumbs: nothing in front of the hero
	local small = math.min(hud.AbsoluteSize.X, hud.AbsoluteSize.Y) <= 500
	note.AnchorPoint, note.TextSize = Vector2.new(0.5, if small then 1 else 0.5), if small then 16 elseif hud.AbsoluteSize.X <= 1000 then 22 else 28
	note.Position, note.Size = if small then UDim2.new(0.5, -40, 1, -6) else UDim2.new(0.5, 0, 0, math.max(hud.AbsoluteSize.Y * 0.24, 210)), if small then UDim2.new(1, -470, 0, 40) else UDim2.new(0, math.min(hud.AbsoluteSize.X * 0.9, 1100, hud.AbsoluteSize.X - 2 * 226), 0, 64)
	band.AnchorPoint, band.Position = note.AnchorPoint, note.Position
	band.Size = if small then UDim2.new(1, -320, 0, 34) else UDim2.new(0, 900, 0, 52)
	noteEdge.Thickness = if small then 1.5 else 2.5
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
local noteMark = 0
function Ui.say(text: string, time: number, color: Color3)
	noteMark += 1
	local mark = noteMark
	note.Text, note.TextColor3 = text, color:Lerp(Color3.new(1, 1, 1), 0.5)
	local function show(time_: number, clear: number, dark: number)
		tween(note, time_, { TextTransparency = clear })
		tween(noteEdge, time_, { Transparency = clear })
		tween(band, time_, { BackgroundTransparency = dark })
	end
	show(0.25, 0, 0.3)
	task.delay(time, function()
		if mark == noteMark then show(0.4, 1, 1) end
	end)
end
local shownBars: { Frame } = {}
local seat = { x = 0, y = 14, wide = 300 } -- in the row of the coins (Kit.lane)
local function stand() -- both bosses at once: one below the other
	for i, one in shownBars do one.Position, one.Size = UDim2.fromOffset(seat.x, seat.y + (i - 1) * 42), UDim2.fromOffset(seat.wide, 14) end
end
Kit.lane(hud, home, function(x, wide)
	seat = { x = x, y = Kit.row(home).AbsolutePosition.Y - hud.AbsolutePosition.Y + 12, wide = math.min(wide, 440) - 8 }
	stand()
end)
-- A thin bar at the upper edge, above the heads of the bosses. Gives back a function that shows how much is left (nil hides it).
function Ui.bar(name: string, pale: Color3, main: Color3, rage: Color3): (number?, boolean?) -> ()
	local bar = make("Frame", hud, { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(52, 26, 70), Visible = false })
	make("UIStroke", bar, { Color = Kit.INK, Thickness = 3 })
	local lost = make("Frame", bar, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }) -- what was taken just now
	local fill = make("Frame", bar, { BackgroundColor3 = main, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	for _, item in { bar, lost, fill } do make("UICorner", item, { CornerRadius = UDim.new(1, 0) }) end
	Kit.ink(make("TextLabel", bar, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(300, 18), Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = pale, Text = name, ZIndex = 3 }))
	local shown, behind = 1, 1
	return function(left: number?, angry: boolean?)
		if bar.Visible ~= (left ~= nil) then
			bar.Visible = left ~= nil
			if left then table.insert(shownBars, bar) else table.remove(shownBars, table.find(shownBars, bar)) end
			stand()
		end
		if not left then
			shown, behind = 1, 1
			return
		end
		shown = left
		behind = math.max(behind + (shown - behind) * 0.04, shown)
		fill.Size, lost.Size = UDim2.fromScale(math.clamp(shown, 0, 1), 1), UDim2.fromScale(math.clamp(behind, 0, 1), 1)
		fill.BackgroundColor3 = if angry then rage else main
	end
end

return Ui
