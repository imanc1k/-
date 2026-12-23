-- Shift lock for phones: the character always faces where the camera looks. Computers already have it on the Shift key.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
if not UserInputService.TouchEnabled then return end

local player = Players.LocalPlayer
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
	button.Position = if small then UDim2.new(1, -18, 1, -174) else UDim2.new(1, -30, 1, -307)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local function apply()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	player:SetAttribute("ShiftLock", on)
	dot.Visible = on
	stroke.Color = if on then Color3.fromRGB(120, 255, 160) else Color3.fromRGB(150, 165, 190)
	stroke.Thickness = if on then 4 else 2
	button.TextColor3 = if on then Color3.fromRGB(150, 255, 180) else Color3.new(1, 1, 1)
	if not humanoid then return end
	humanoid.AutoRotate = not on
	TweenService:Create(humanoid, TweenInfo.new(0.2), { CameraOffset = if on then SHOULDER else Vector3.zero }):Play()
end
button.Activated:Connect(function()
	on = not on
	apply()
end)
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid")
	apply()
end)
apply()

RunService.RenderStepped:Connect(function()
	if not on then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root then return end
	if humanoid.Health <= 0 or humanoid.Sit or humanoid.PlatformStand or root.Anchored or root.CFrame.UpVector.Y < 0.9 then return end -- knocked down: leave it to physics
	local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude > 0.05 then root.CFrame = CFrame.lookAlong(root.Position, look.Unit) end
end)
