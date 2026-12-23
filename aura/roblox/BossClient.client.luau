-- Shows the thunder dragon: the entrance that every player watches, its movements, warnings on the floor, lightning, breath and health bar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Data = require(ReplicatedStorage:WaitForChild("BossData")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local remote = ReplicatedStorage:WaitForChild("Boss") :: RemoteEvent
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local CAVE: CFrame = Data.CAVE
local v = Data.v
local GLOW, RING, DUST = "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__", "rbxassetid://__DUST__"
local PALE, BLUE, VIOLET = Color3.fromRGB(215, 238, 255), Color3.fromRGB(80, 165, 255), Color3.fromRGB(125, 80, 255)
local rng = Random.new()

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function clock(): number return workspace:GetServerTimeNow() end

-- Lightning: a jagged chain of thin neon parts, kept and used again. ------------------------------------
local spare: { Part } = {}
local function stick(): Part
	local p = table.remove(spare)
	if p then return p end
	p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	return p
end
local function bolt(a: Vector3, b: Vector3, width: number, life: number, color: Color3?)
	local count = math.clamp(math.floor((a - b).Magnitude / 3), 5, 14)
	local parts, last = {}, a
	local length = (a - b).Magnitude
	for i = 1, count do
		local p = a:Lerp(b, i / count)
		if i < count then p += Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * length * 0.05 end
		local s = stick()
		s.Size = Vector3.new(width, width, (p - last).Magnitude + width * 0.5)
		s.CFrame = CFrame.lookAt((p + last) / 2, p + Vector3.new(0, 1e-3, 0))
		s.Color = color or PALE
		s.Transparency = 0
		s.Parent = workspace
		table.insert(parts, s)
		last = p
	end
	task.delay(life, function()
		for _, s in parts do
			s.Parent = nil
			table.insert(spare, s)
		end
	end)
end

local function plate(at: Vector3, texture: string, color: Color3, from: number, to: number, time: number, life: number) -- picture on the floor
	local p = FX.anchor(CFrame.new(at + Vector3.new(0, 0.25, 0)), Vector3.new(from, 0.05, from), life)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = texture
	d.Color3 = Color3.new(color.R * 2, color.G * 2, color.B * 2)
	d.Parent = p
	tween(p, time, { Size = Vector3.new(to, 0.05, to) }, Enum.EasingStyle.Linear)
	task.delay(math.max(life - 0.3, 0), function() tween(d, 0.3, { Transparency = 1 }) end)
	return p
end
local function danger(at: Vector3, radius: number, time: number) -- where it will hit: a ring that fills up
	plate(at, RING, BLUE, radius * 2.2, radius * 2.2, 0.1, time)
	plate(at, GLOW, VIOLET, 1, radius * 2.4, time, time)
end
local function dust(at: Vector3, size: number, count: number)
	FX.burst(FX.anchor(CFrame.new(at), Vector3.new(size, 0.4, size), 3), count, {
		Texture = DUST, LightEmission = 0.1, LightInfluence = 0.6, Color = ColorSequence.new(Color3.fromRGB(135, 145, 190)), Lifetime = NumberRange.new(0.8, 1.8), Speed = NumberRange.new(8, 26),
		SpreadAngle = Vector2.new(75, 75), Drag = 3, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(size * 0.35, size * 0.9), Transparency = NumberSequence.new(0.45, 1),
	})
end
local function near(range: number): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - CAVE.Position).Magnitude < range
end
local function quake(power: number, time: number)
	if near(110) then FX.shake(power, time) end
end

-- The dragon ---------------------------------------------------------------------------------------------
type Dragon = { model: Model, bones: { [string]: Bone }, rest: { [string]: CFrame }, at: { [string]: Vector3 }, light: PointLight, clip: string?, start: number, birth: number, yaw: number, shownYaw: number, side: number, mouth: Vector3, look: Vector3 }
local dragon: Dragon? = nil

local function awake(): Dragon?
	if dragon then return dragon end
	local template = ReplicatedStorage:FindFirstChild("ThunderDragon")
	if not template then return nil end
	local model = template:Clone() :: Model
	local d: Dragon = { model = model, bones = {}, rest = {}, at = {}, light = Instance.new("PointLight"), clip = nil, start = 0, birth = os.clock(), yaw = 0, shownYaw = 0, side = 1, mouth = CAVE.Position, look = CAVE.LookVector }
	local pivot = model:GetPivot()
	for _, item in model:GetDescendants() do
		if item:IsA("Bone") then
			d.bones[item.Name] = item
			local place = pivot:ToObjectSpace(item.WorldCFrame)
			d.rest[item.Name], d.at[item.Name] = place.Rotation, place.Position
		elseif item:IsA("BasePart") then
			item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = false, false, false, false
			item.Anchored = true
		end
	end
	if not (d.at.Root and d.at.Spine and d.at.Chest and d.at.Head) then warn("ThunderDragon: bones are missing") return nil end
	d.light.Color, d.light.Range, d.light.Brightness = BLUE, 40, 0.6
	model:PivotTo(CAVE)
	model.Name = "ThunderDragonShown"
	model.Parent = workspace
	local holder = Instance.new("Attachment") -- in front of the chest: closer to the paws the light burns them white
	holder.Parent = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	holder.WorldPosition = CAVE * Vector3.new(0, 18, -14)
	d.light.Parent = holder
	dragon = d
	return d
end
local function asleep()
	if dragon then dragon.model:Destroy() end
	dragon = nil
end
local function play(name: string?, start: number)
	local d = awake()
	if d then d.clip, d.start = name, start end
end

local function move(d: Dragon, dt: number)
	local time = clock() - d.start
	local aim = 0
	d.shownYaw += (d.yaw - d.shownYaw) * (1 - math.exp(-dt * 5))
	local body = math.clamp(d.shownYaw, -180, 180)
	if d.clip == "breath" then
		local a = Data.ATTACKS.breath
		local t = math.clamp((time - a.wind) / a.sweep, 0, 1)
		aim = Data.breathAngle(t, d.side) * math.clamp(time / 0.8, 0, 1) * math.clamp((a.time - time) / 0.6, 0, 1)
	end
	if d.clip and d.clip ~= "leave" and time > (if d.clip == "enter" then Data.ENTER else Data.ATTACKS[d.clip].time) then d.clip = nil end
	local offset, pose = Data.pose(d.clip, time, os.clock() - d.birth, aim, d.at)
	d.model:PivotTo(CAVE * CFrame.Angles(0, math.rad(body), 0))
	for name, q in pose do
		local bone = d.bones[name]
		if not bone then continue end
		local rest = d.rest[name]
		local turned = rest:Inverse() * q * rest
		bone.Transform = if name == "Root" then CFrame.new(rest:Inverse() * offset) * turned else turned
	end
	local jaw, head = d.bones.Jaw, d.bones.Head
	if jaw and head then
		local whole = head.TransformedWorldCFrame * d.rest.Head:Inverse() -- axes of the model carried by the head
		d.look = whole.LookVector
		d.mouth = head.TransformedWorldCFrame.Position + whole.LookVector * 5 - whole.UpVector * 0.8
	end
	d.light.Brightness = 0.6 + (if d.clip then 0.6 else 0) + math.random() * 0.2
end

-- Entrance: the camera of every player goes to the cave and comes back. ---------------------------------------
local scene = false
local skip = false
local gui = Instance.new("ScreenGui")
gui.Name = "BossScene"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None -- the bars reach the edges of a phone with a notch
gui.DisplayOrder = 50
gui.Enabled = false
gui.Parent = home
local function frame(anchorY: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0, anchorY)
	f.Position = UDim2.fromScale(0, anchorY)
	f.Size = UDim2.fromScale(1, 0)
	f.Parent = gui
	return f
end
local top, bottom = frame(0), frame(1)
local curtain = frame(0)
curtain.Size = UDim2.fromScale(1, 1)
curtain.BackgroundTransparency = 1
curtain.ZIndex = 5
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Size = UDim2.fromScale(0.8, 0.13)
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.Text = "ГРОЗОВОЙ ДРАКОН"
title.TextColor3 = PALE
title.TextTransparency = 1
title.Parent = gui
local edge = Instance.new("UIStroke")
edge.Color, edge.Thickness, edge.Transparency = Color3.fromRGB(14, 22, 66), 4, 1
edge.Parent = title
local skipButton = Instance.new("TextButton")
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.Position = UDim2.new(1, -70, 0.89, 0)
skipButton.Size = UDim2.fromOffset(150, 46)
skipButton.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
skipButton.BackgroundTransparency = 0.35
skipButton.TextColor3 = Color3.new(1, 1, 1)
skipButton.Font = Enum.Font.GothamBold
skipButton.TextSize = 16
skipButton.Text = "ПРОПУСТИТЬ"
skipButton.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 12)
round.Parent = skipButton
skipButton.Activated:Connect(function() skip = true end)

local controls: any = nil
local function hold(on: boolean) -- nobody walks off a base while watching
	if not controls then
		pcall(function() controls = (require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 3)) :: any):GetControls() end)
	end
	if controls then if on then controls:Disable() else controls:Enable() end end
end

local EVENTS = { -- what happens besides the movement; the times are those of the clip "enter"
	{ 0.15, function() quake(0.5, 1.4) end },
	{ 1.55, function() -- left claw
		local at = CAVE * v(-8.6, 6, 0.5)
		dust(at, 7, 14)
		FX.sound(FX.anchor(CFrame.new(at), Vector3.one, 4), "HitSound", 1, 0.5)
		quake(1.4, 0.4)
	end },
	{ 2.15, function()
		local at = CAVE * v(8.6, 6, 0.5)
		dust(at, 7, 14)
		FX.sound(FX.anchor(CFrame.new(at), Vector3.one, 4), "HitSound", 1, 0.45)
		quake(1.6, 0.4)
	end },
	{ 2.5, function() quake(0.8, 0.8) end },
	{ 3.15, function() -- leaps out
		local at = CAVE.Position
		for i = 1, 8 do
			local a = i / 8 * 2 * math.pi
			bolt(at + Vector3.new(math.cos(a) * 9, 0, math.sin(a) * 9), at + Vector3.new(math.cos(a + 1) * 7, 52, math.sin(a + 1) * 7), 0.4, 0.22)
		end
		dust(at + Vector3.new(0, 1, 0), 20, 30)
		plate(at, RING, BLUE, 10, 90, 0.8, 1)
		FX.sound(FX.anchor(CFrame.new(at), Vector3.one, 5), "Thunder", 1, 0.6)
		quake(3, 0.9)
		if scene then FX.screenFlash() end
	end },
	{ 4.72, function() -- wings snap open
		dust(CAVE * v(0, 8, 1), 18, 16)
		FX.sound(FX.anchor(CAVE, Vector3.one, 4), "Whoosh", 1, 0.5)
		quake(1.4, 0.4)
	end },
	{ 5.4, function() -- roar
		FX.sound(FX.anchor(CAVE + Vector3.new(0, 18, 0), Vector3.one, 5), "Thunder", 1, 0.42)
		quake(2.4, 1.6)
		for i = 0, 6 do
			task.delay(i * 0.2, function()
				local side = if i % 2 == 0 then 1 else -1
				bolt(CAVE * v(side * 25, -8, 21), CAVE * v(side * rng:NextNumber(17, 34), rng:NextNumber(-18, 14), 0), 0.22, 0.12)
			end)
		end
		if not scene then return end
		title.Position = UDim2.fromScale(0.3, 0.76)
		tween(title, 0.3, { Position = UDim2.fromScale(0.5, 0.76), TextTransparency = 0 }, Enum.EasingStyle.Back)
		tween(edge, 0.3, { Transparency = 0 })
		task.delay(1.7, function()
			tween(title, 0.35, { TextTransparency = 1 })
			tween(edge, 0.35, { Transparency = 1 })
		end)
	end },
} :: { { any } }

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

local function watch(start: number)
	if scene then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	scene, skip = true, false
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
		local t = math.clamp(clock() - start, 0, Data.ENTER)
		camera.CameraType = Enum.CameraType.Scriptable
		local size = camera.ViewportSize
		local tall = math.clamp(1.78 / math.max(size.X / math.max(size.Y, 1), 0.4), 1, 2) -- a phone held upright needs a wider view
		camera.FieldOfView = math.clamp(Data.track(Data.FOV, t) * tall, 20, 100)
		camera.CFrame = CFrame.lookAt(CAVE * Data.track(Data.CAMERA, t), CAVE * Data.track(Data.LOOK, t))
	end)
	while clock() - start < Data.ENTER - 0.35 and not skip do task.wait() end
	tween(curtain, 0.3, { BackgroundTransparency = 0 })
	task.wait(0.32)
	RunService:UnbindFromRenderStep("BossScene")
	camera.CameraType = if oldType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else oldType
	camera.FieldOfView = 70 -- not the old one: an effect may have widened it just then
	if offset and root and root.Parent then camera.CFrame = root.CFrame * offset end
	Scene.follow()
	curtains(false)
	hold(false)
	title.TextTransparency, edge.Transparency = 1, 1
	tween(top, 0.3, { Size = UDim2.fromScale(1, 0) })
	tween(bottom, 0.3, { Size = UDim2.fromScale(1, 0) })
	tween(curtain, 0.35, { BackgroundTransparency = 1 })
	task.wait(0.4)
	gui.Enabled = false
	scene = false
end

-- Health bar and messages ------------------------------------------------------------------------------------
local hud = Instance.new("ScreenGui")
hud.Name = "BossHud"
hud.ResetOnSpawn = false
hud.Parent = home
local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 78) -- below the heroes
bar.Size = UDim2.new(0.42, 0, 0, 16)
bar.BackgroundColor3 = Color3.fromRGB(16, 19, 34)
bar.BackgroundTransparency = 0.2
bar.Visible = false
bar.Parent = hud
local limit = Instance.new("UISizeConstraint")
limit.MaxSize, limit.MinSize = Vector2.new(520, 16), Vector2.new(200, 16)
limit.Parent = bar
local barEdge = Instance.new("UIStroke")
barEdge.Color, barEdge.Thickness = BLUE, 2
barEdge.Parent = bar
local fill = Instance.new("Frame")
fill.BackgroundColor3 = Color3.fromRGB(95, 170, 255)
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(1, 1)
fill.Parent = bar
for _, item in { bar, fill } do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = item
end
local name = Instance.new("TextLabel")
name.BackgroundTransparency = 1
name.AnchorPoint = Vector2.new(0.5, 0)
name.Position = UDim2.new(0.5, 0, 1, 3)
name.Size = UDim2.fromOffset(260, 18)
name.Font = Enum.Font.GothamBlack
name.TextSize = 14
name.TextColor3 = PALE
name.TextStrokeTransparency = 0.4
name.Text = "ГРОЗОВОЙ ДРАКОН"
name.Parent = bar
local note = Instance.new("TextLabel")
note.BackgroundTransparency = 1
note.AnchorPoint = Vector2.new(0.5, 0.5)
note.Position = UDim2.fromScale(0.5, 0.32)
note.Size = UDim2.new(0.9, 0, 0, 40)
note.Font = Enum.Font.GothamBlack
note.TextSize = 26
note.TextWrapped = true
note.TextColor3 = PALE
note.TextTransparency, note.TextStrokeTransparency = 1, 1
note.Parent = hud
local noteMark = 0
local function say(text: string, time: number)
	noteMark += 1
	local mark = noteMark
	note.Text = text
	tween(note, 0.25, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
	task.delay(time, function()
		if mark == noteMark then tween(note, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
	end)
end

-- Attacks ----------------------------------------------------------------------------------------------------
local function strikeDown(place: Vector3, radius: number)
	bolt(place + Vector3.new(rng:NextNumber(-6, 6), 44, rng:NextNumber(-6, 6)), place, 0.55, 0.14)
	task.delay(0.07, bolt, place + Vector3.new(rng:NextNumber(-8, 8), 44, rng:NextNumber(-8, 8)), place, 0.3, 0.12, BLUE)
	local spot = FX.anchor(CFrame.new(place + Vector3.new(0, 0.5, 0)), Vector3.one, 2)
	FX.burst(spot, 16, { Texture = GLOW, Color = ColorSequence.new(PALE, BLUE), Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(16, 40), SpreadAngle = Vector2.new(70, 70), Drag = 3, Size = NumberSequence.new(1.2, 0), Brightness = 3 })
	plate(place, RING, BLUE, 2, radius * 2.6, 0.3, 0.4)
	FX.sound(spot, "Thunder", 0.45, 1.5)
	quake(0.8, 0.2)
end
local function after(start: number, time: number, act: () -> ()) -- in step with the server
	task.delay(math.max(start + time - clock(), 0), act)
end

local SHOW: { [string]: (number, number, number) -> () } = {
	slam = function(yaw, start)
		local a = Data.ATTACKS.slam
		local place = (CAVE * CFrame.Angles(0, math.rad(yaw), 0)) * Vector3.new(0, 0, -a.ahead)
		danger(place, a.radius, a.wind)
		after(start, a.wind, function()
			dust(place, 12, 22)
			plate(place, RING, PALE, 4, a.radius * 3, 0.4, 0.5)
			FX.sound(FX.anchor(CFrame.new(place), Vector3.one, 4), "HitSound", 1, 0.4)
			quake(2.6, 0.6)
		end)
	end,
	breath = function(yaw, start, side)
		local a = Data.ATTACKS.breath
		after(start, a.wind, function()
			local finish = start + a.wind + a.sweep
			local spot = FX.anchor(CAVE, Vector3.one, a.sweep + 2)
			FX.sound(spot, "Whoosh", 1, 0.35)
			while clock() < finish do
				local d = dragon
				local t = (clock() - start - a.wind) / a.sweep
				local way = (CAVE * CFrame.Angles(0, math.rad(yaw + Data.breathAngle(t, side)), 0)).LookVector
				local far = CAVE.Position + way * a.range
				local mouth = if d then d.mouth else CAVE.Position + way * 8 + Vector3.new(0, 18, 0)
				for _ = 1, 2 do bolt(mouth, far + Vector3.new(rng:NextNumber(-3, 3), 0.5, rng:NextNumber(-3, 3)), 0.45, 0.07) end
				bolt(mouth, CAVE.Position + way * rng:NextNumber(18, a.range), 0.25, 0.07, BLUE)
				quake(0.5, 0.15)
				task.wait(0.06)
			end
		end)
	end,
	ring = function(_, start)
		local a = Data.ATTACKS.ring
		plate(CAVE.Position, RING, VIOLET, a.from * 2.2, a.from * 2.6, a.wind, a.wind)
		after(start, a.wind, function()
			dust(CAVE.Position + Vector3.new(0, 1, 0), 22, 20)
			FX.sound(FX.anchor(CAVE, Vector3.one, 4), "Thunder", 1, 0.8)
			quake(2, 0.5)
			local parts = {}
			local COUNT = 40
			for _ = 1, COUNT do
				local s = stick()
				s.Color, s.Transparency = BLUE, 0.15
				s.Parent = workspace
				table.insert(parts, s)
			end
			while true do
				local radius = a.from + (clock() - start - a.wind) * a.speed
				if radius > a.to then break end
				local wide = 2 * math.pi * radius / COUNT
				for i, s in parts do
					local angle = i / COUNT * 2 * math.pi
					s.Size = Vector3.new(wide * 1.05, 1.1 + 0.8 * math.random(), 0.5)
					s.CFrame = CFrame.new(CAVE.Position) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.8, -radius)
				end
				RunService.RenderStepped:Wait()
			end
			for _, s in parts do
				s.Parent = nil
				table.insert(spare, s)
			end
		end)
	end,
}

local function warm(time: number) -- shows the dragon under the ground first: without this it climbs out before its pictures have loaded
	local template = ReplicatedStorage:FindFirstChild("ThunderDragon")
	if not template or dragon then return end
	local copy = template:Clone() :: Model
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch = true, false, false, false end
	end
	copy:PivotTo(CAVE * CFrame.new(0, -70, 0))
	copy.Parent = workspace
	task.delay(time, function() copy:Destroy() end)
end

local NOTES: { [string]: (any, any, any, any) -> () } = {
	soon = function(time)
		say("В пещере просыпается грозовой дракон!", time - 1)
		warm(time + 3)
	end,
	enter = function(start)
		play("enter", start)
		task.spawn(watch, start)
		for _, e in EVENTS do after(start, e[1], e[2]) end
	end,
	attack = function(what, yaw, start, side)
		play(what, start)
		local d = dragon
		if d then d.yaw, d.side = d.yaw + (yaw - d.yaw + 180) % 360 - 180, side end -- the short way round
		local show = SHOW[what]
		if show then show(yaw, start, side) end
	end,
	mark = function(places, time)
		for _, place in places do
			danger(place, Data.ATTACKS.bolts.radius, time)
			task.delay(time, strikeDown, place, Data.ATTACKS.bolts.radius)
		end
	end,
	leave = function(won, start)
		play("leave", start)
		quake(2, 1.2)
		say(if won then "Дракон побеждён!" else "Дракон вернулся в пещеру", 4)
		after(start, Data.LEAVE, function()
			if workspace:GetAttribute("BossState") ~= "enter" then asleep() end
		end)
	end,
}
remote.OnClientEvent:Connect(function(what: string, a: any, b: any, c: any, d: any)
	local act = NOTES[what]
	if act then act(a, b, c, d) end
end)
if workspace:GetAttribute("BossState") == "fight" then awake() end -- joined in the middle of the fight

RunService.RenderStepped:Connect(function(dt: number)
	local d = dragon
	if d and (scene or near(420)) then move(d, dt) end
	local boss = workspace:FindFirstChild("Грозовой дракон")
	local humanoid = boss and boss:FindFirstChildOfClass("Humanoid")
	local shown = humanoid ~= nil and humanoid.Health > 0 and near(130)
	bar.Visible = shown
	if humanoid and shown then
		fill.Size = UDim2.fromScale(math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1), 1)
		fill.BackgroundColor3 = if boss:GetAttribute("Rage") then Color3.fromRGB(190, 95, 255) else Color3.fromRGB(95, 170, 255)
	end
end)
