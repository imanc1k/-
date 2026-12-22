-- A short film with the player's own camera: black bars slide in, the buttons disappear, the hero stands still. Client-side only.
-- Scene.play(shot, done): `shot(age)` gives the place of the camera and its field of view, or nil when the film is over.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local Scene = {}

local IN, OUT = 0.7, 0.8 -- seconds from the view of the player to the first shot and back again
local running = false
function Scene.running(): boolean return running end

local controls: any = nil
local held = false
local function hold(on: boolean)
	held = on
	task.spawn(function() -- the first time it may have to wait for the module
		if not controls then
			pcall(function() controls = (require(player:WaitForChild("PlayerScripts", 3):WaitForChild("PlayerModule", 3)) :: any):GetControls() end)
		end
		if controls and held == on then if on then controls:Disable() else controls:Enable() end end
	end)
end
local function soft(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How much further away a camera must stand so that something `wide` times as broad as high still fits on this screen (a phone held upright).
function Scene.fit(wide: number): number
	local size = workspace.CurrentCamera.ViewportSize
	return math.clamp(wide / math.max(size.X / math.max(size.Y, 1), 0.3), 1, 2.2)
end

function Scene.play(shot: (number) -> (CFrame?, number?), done: (() -> ())?)
	local camera = workspace.CurrentCamera
	if running or not camera or workspace:GetAttribute("Cutscene") then return end
	running = true
	local home = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltScene"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, 6
	gui.Parent = home
	local bars = {}
	for i = 0, 1 do
		local bar = Instance.new("Frame")
		bar.BackgroundColor3, bar.BorderSizePixel = Color3.new(0, 0, 0), 0
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, 0)
		bar.Parent = gui
		table.insert(bars, bar)
	end
	local function slide(height: number, time: number)
		for _, bar in bars do TweenService:Create(bar, TweenInfo.new(time, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, height) }):Play() end
	end
	slide(0.08, 0.4)
	local hidden: { ScreenGui } = {}
	for _, other in home:GetChildren() do
		if other:IsA("ScreenGui") and other ~= gui and other.Name ~= "UltTitle" and other.Enabled then
			other.Enabled = false
			table.insert(hidden, other)
		end
	end
	hold(true)

	local from, view = camera.CFrame, camera.FieldOfView
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local offset = if root then root.CFrame:ToObjectSpace(from) else nil
	local function own(): CFrame -- where the player's camera belongs now
		return if offset and root and root.Parent then root.CFrame * offset else from
	end
	local start, leaving = os.clock(), nil :: number?
	local last, lastView = from, view
	local function finish()
		RunService:UnbindFromRenderStep("UltScene")
		if not workspace:GetAttribute("Cutscene") then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			camera.CFrame = own()
		end
		for _, other in hidden do other.Enabled = true end
		hold(false)
		slide(0, 0.25)
		task.delay(0.3, function() gui:Destroy() end)
		running = false
		if done then done() end
	end
	RunService:BindToRenderStep("UltScene", Enum.RenderPriority.Camera.Value, function()
		local age = os.clock() - start
		if workspace:GetAttribute("Cutscene") then finish() return end -- the boss has the screen now
		if not leaving then
			local cf, fov = shot(age)
			if cf then
				local k = soft(age / IN)
				last, lastView = from:Lerp(cf, k), view + ((fov or 70) - view) * k
			else
				leaving = age
			end
		end
		camera.CameraType = Enum.CameraType.Scriptable
		if leaving then
			local k = soft((age - leaving) / OUT)
			if age - leaving >= OUT then finish() return end
			camera.CFrame, camera.FieldOfView = last:Lerp(own(), k), lastView + (70 - lastView) * k
		else
			camera.CFrame, camera.FieldOfView = last, lastView
		end
	end)
end

return Scene
