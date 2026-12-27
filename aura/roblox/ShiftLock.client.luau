-- Shift lock: the hero always faces where the camera looks. A button on phones, the left Shift key on computers. It replaces the one of Roblox, which works only
-- for players who have switched it on in their own settings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local SHOULDER = Vector3.new(1.9, 0.5, 0) -- the camera looks over the right shoulder
local on = false

local gui = Instance.new("ScreenGui")
gui.Name = "LockGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.Name = "Lock"
button.AnchorPoint = Vector2.new(1, 1)
button.Size = UDim2.fromOffset(60, 60)
button.BackgroundColor3 = Color3.fromRGB(18, 24, 36)
button.BackgroundTransparency = 0.3
button.Font = Enum.Font.GothamBold
button.TextSize = 13
button.TextColor3 = Color3.new(1, 1, 1)
button.Text = "ШИФТ\nЛОК"
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

local dot = Instance.new("Frame") -- crosshair, only while locked
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(7, 7)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BackgroundTransparency = 0.15
dot.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = dot
local rim = Instance.new("UIStroke")
rim.Color = Color3.new(0, 0, 0)
rim.Transparency = 0.4
rim.Parent = dot

local function layout() -- at the right edge, above the abilities (see TOUCH in CombatHud)
	local size = gui.AbsoluteSize
	local small = math.min(size.X, size.Y) <= 500
	button.Size, button.TextSize = if small then UDim2.fromOffset(48, 48) else UDim2.fromOffset(60, 60), if small then 11 else 13
	button.Visible = UserInputService.TouchEnabled and not UserInputService.MouseEnabled or UserInputService:GetLastInputType() == Enum.UserInputType.Touch
	local gift = (player:GetAttribute("Rebirths") or 0) > 0 -- the seventh button takes this place, it is needed more often
	button.Position = if small then UDim2.new(1, -18, 1, if gift then -228 else -174) else UDim2.new(1, -30, 1, if gift then -380 else -307)
end
player:GetAttributeChangedSignal("Rebirths"):Connect(layout)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService.LastInputTypeChanged:Connect(layout)
layout()

local held = false -- is the mouse kept in the middle by us
local function free(): boolean -- the mouse is needed for something else, or a film has the screen
	return not on or player:GetAttribute("Flying") == true or player:GetAttribute("Menu") ~= nil or player:GetAttribute("Watching") == true or Scene.running() or UserInputService:GetFocusedTextBox() ~= nil or GuiService.MenuIsOpen
end
local function mouse()
	if not UserInputService.MouseEnabled then return end
	if not free() then
		held = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter -- every frame: Roblox's camera lets go of it after the right button
		UserInputService.MouseIconEnabled = false
	elseif held then
		held = false
		if player:GetAttribute("Flying") then return end -- his dragon has it
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end

local function apply()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	player:SetAttribute("ShiftLock", on)
	remote:FireServer("locked", on)
	dot.Visible = on
	stroke.Color = if on then Color3.fromRGB(120, 255, 160) else Color3.fromRGB(150, 165, 190)
	stroke.Thickness = if on then 4 else 2
	button.TextColor3 = if on then Color3.fromRGB(150, 255, 180) else Color3.new(1, 1, 1)
	if not humanoid then return end
	humanoid.AutoRotate = not on
	TweenService:Create(humanoid, TweenInfo.new(0.2), { CameraOffset = if on then SHOULDER else Vector3.zero }):Play()
end
local function toggle()
	on = not on
	apply()
	mouse()
end
button.Activated:Connect(toggle)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.LeftShift or UserInputService:GetFocusedTextBox() then return end
	if player:GetAttribute("Menu") or player:GetAttribute("Watching") or Scene.running() then return end
	toggle()
end)
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid")
	apply()
end)
apply()

RunService:BindToRenderStep("ShiftLock", Enum.RenderPriority.Camera.Value + 1, function() -- after the camera has turned, else the hero is a frame late
	mouse()
	dot.Visible = on and not free()
	if not on then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root then return end
	if humanoid.AutoRotate and not character:GetAttribute("Stunned") then humanoid.AutoRotate = false end -- somebody else has given it back
	if humanoid.Health <= 0 or character:GetAttribute("Stunned") or humanoid.Sit or humanoid.PlatformStand or root.Anchored or root.CFrame.UpVector.Y < 0.9 then return end -- knocked down: leave it to physics
	local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if workspace.CurrentCamera.CameraType == Enum.CameraType.Custom and look.Magnitude > 0.05 then root.CFrame = CFrame.lookAlong(root.Position, look.Unit) end
end)
