-- A short film with the player's own camera: black bars slide in, the buttons disappear, the hero stands still. Client-side only.
-- Scene.play(shot, done): `shot(age)` gives the place of the camera, its field of view and how far away its subject is, or nil when the film is over.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local Scene = { view = 70 } -- the field of view when nothing plays with it (see FX.view)

local IN, OUT = 0.7, 0.9 -- seconds from the view of the player to the first shot and back again
local SHUT = 0.24 -- to a new body at the base nobody flies back: the bars close like an eye and open there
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
Scene.hold = hold -- also for the entrance (EntryClient)
local function soft(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

function Scene.follow() -- the camera belongs to the body the player has now: the engine forgets to switch it while a film is running
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then workspace.CurrentCamera.CameraSubject = humanoid end
end

-- Hides the name and the health bar over somebody until the function it returns is called. Several may ask for it at the same time.
local quiet: { [Humanoid]: { was: Enum.HumanoidDisplayDistanceType, count: number } } = {}
function Scene.hush(humanoid: Humanoid): () -> ()
	local q = quiet[humanoid] or { was = humanoid.DisplayDistanceType, count = 0 }
	quiet[humanoid] = q
	q.count += 1
	humanoid:SetAttribute("Hush", true) -- for NameTags
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local over = false
	return function()
		if over then return end
		over = true
		q.count -= 1
		if q.count > 0 then return end
		quiet[humanoid] = nil
		humanoid:SetAttribute("Hush", nil)
		humanoid.DisplayDistanceType = q.was
	end
end

-- Nothing written in the picture: names, signs over the bases, the list of players. Gives back what it has hidden.
local function clean(): () -> ()
	local back: { () -> () } = {}
	for _, item in workspace:GetDescendants() do
		if item:IsA("Humanoid") then
			table.insert(back, Scene.hush(item))
		elseif item:IsA("BillboardGui") and item.Enabled and item:FindFirstChildWhichIsA("TextLabel", true) then
			item.Enabled = false
			table.insert(back, function() item.Enabled = true end)
		end
	end
	local list = Enum.CoreGuiType.PlayerList
	pcall(function()
		if not StarterGui:GetCoreGuiEnabled(list) then return end
		StarterGui:SetCoreGuiEnabled(list, false)
		table.insert(back, function() StarterGui:SetCoreGuiEnabled(list, true) end)
	end)
	return function() for _, undo in back do undo() end end
end

-- How much further away a camera must stand so that something `wide` times as broad as high still fits on this screen (a phone held upright).
function Scene.fit(wide: number): number
	local size = workspace.CurrentCamera.ViewportSize
	return math.clamp(wide / math.max(size.X / math.max(size.Y, 1), 0.3), 1, 2.2)
end

function Scene.play(shot: (number) -> (CFrame?, number?, number?), done: (() -> ())?)
	local camera = workspace.CurrentCamera
	if running or not camera or workspace:GetAttribute("Cutscene") then return end
	running = true
	local home = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltScene"
	gui.ScreenInsets, gui.ResetOnSpawn, gui.DisplayOrder = Enum.ScreenInsets.None, false, 6 -- the bars reach the edges of a phone with a notch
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
	local undo = clean()

	local from, view = camera.CFrame, camera.FieldOfView
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local offset = if root then root.CFrame:ToObjectSpace(from) else nil
	local function own(): CFrame -- where the player's camera belongs now, also behind a new body
		local now = player.Character
		local body = now and now:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if offset and body then body.CFrame * offset else from
	end
	local start, leaving, blink = os.clock(), nil :: number?, false
	local last, lastView = from, view
	local function homeward(k: number): CFrame -- the way back leads round the hero: on a straight line the camera would fly through him
		local goal = own()
		local now = player.Character
		local body = now and now:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not body then return last:Lerp(goal, k) end
		local middle = body.Position
		local a, b = last.Position - middle, goal.Position - middle
		local far, near = Vector2.new(a.X, a.Z).Magnitude, Vector2.new(b.X, b.Z).Magnitude
		if far < 1 or near < 1 then return last:Lerp(goal, k) end
		local angle = math.atan2(a.X, a.Z)
		angle += ((math.atan2(b.X, b.Z) - angle + math.pi) % (2 * math.pi) - math.pi) * k
		local wide = far + (near - far) * k
		return CFrame.new(middle + Vector3.new(math.sin(angle) * wide, a.Y + (b.Y - a.Y) * k, math.cos(angle) * wide)) * last:Lerp(goal, k).Rotation
	end
	local function finish()
		RunService:UnbindFromRenderStep("UltScene")
		Scene.far = nil
		if not workspace:GetAttribute("Cutscene") then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = Scene.view
			camera.CFrame = own()
			Scene.follow()
		end
		local function giveBack()
			for _, other in hidden do other.Enabled = true end
			undo()
		end
		if workspace:GetAttribute("Cutscene") then -- the boss is climbing out: everything comes back after his film
			local waiting: RBXScriptConnection
			waiting = workspace:GetAttributeChangedSignal("Cutscene"):Connect(function()
				if workspace:GetAttribute("Cutscene") then return end
				waiting:Disconnect()
				giveBack()
			end)
		else
			giveBack()
		end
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
			local cf, fov, far = shot(age)
			Scene.far = if cf then far else nil
			if cf then
				local k = soft(age / IN)
				last, lastView = from:Lerp(cf, k), view + ((fov or 70) - view) * k
			else
				leaving = age
				blink = player.Character ~= character
				if blink then slide(0.51, SHUT) end
			end
		end
		camera.CameraType = Enum.CameraType.Scriptable
		if leaving and blink then
			camera.CFrame, camera.FieldOfView = last, lastView
			if age - leaving >= SHUT + 0.06 then finish() end
		elseif leaving then
			local k = soft((age - leaving) / OUT)
			if age - leaving >= OUT then finish() return end
			camera.CFrame, camera.FieldOfView = homeward(k), lastView + (Scene.view - lastView) * k
		else
			camera.CFrame, camera.FieldOfView = last, lastView
		end
	end)
end

return Scene
