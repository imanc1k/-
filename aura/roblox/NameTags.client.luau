-- Names and life over the heads of the others, instead of Roblox's own: those lie on top of each other when several fight in one place.
-- Whoever is nearest keeps his place, the names behind him move up a row, and from the fourth on only the life is shown.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Kit = require(ReplicatedStorage:WaitForChild("UiKit")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local FAR = 75 -- studs
local WIDE, HIGH = 130, 26 -- pixels
local ROWS = 3

type Tag = { human: Humanoid, root: BasePart, gui: BillboardGui, name: TextLabel, fill: Frame, away: number, row: number }
local tags: { [Humanoid]: Tag } = {}

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do (item :: any)[key] = value end
	item.Parent = parent
	return item
end

local add: (Humanoid) -> ()
function add(human: Humanoid)
	local body = human.Parent
	if tags[human] or not body or body == player.Character then return end
	local root = body:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	if human.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None then -- the bosses have a bar of their own; somebody in a film gets his name back later
		human:GetPropertyChangedSignal("DisplayDistanceType"):Once(function() add(human) end)
		return
	end
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	human.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local function called(): string
		local other = Players:GetPlayerFromCharacter(body)
		return if other then other.DisplayName elseif human.DisplayName ~= "" then human.DisplayName else body.Name
	end
	local gui = make("BillboardGui", root, { Name = "NameTag", Size = UDim2.fromOffset(WIDE, HIGH), StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0), SizeOffset = Vector2.new(0, 0.5), LightInfluence = 0, Enabled = false, MaxDistance = FAR })
	local name = make("TextLabel", gui, { Name = "Who", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 17), Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextTruncate = Enum.TextTruncate.AtEnd, Text = called() })
	Kit.ink(name, 2)
	local bar = make("Frame", gui, { Name = "Life", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(62, 5), BackgroundColor3 = Color3.fromRGB(60, 34, 78) })
	make("UIStroke", bar, { Color = Kit.INK, Thickness = 2 })
	local fill = make("Frame", bar, { Name = "Fill", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	local function life()
		local part = math.clamp(human.Health / math.max(human.MaxHealth, 1), 0, 1)
		fill.Size = UDim2.fromScale(part, 1)
		fill.BackgroundColor3 = if part > 0.5 then Color3.fromRGB(92, 230, 96) elseif part > 0.25 then Color3.fromRGB(255, 190, 50) else Color3.fromRGB(255, 70, 80)
	end
	human.HealthChanged:Connect(life)
	human:GetPropertyChangedSignal("MaxHealth"):Connect(life)
	human:GetPropertyChangedSignal("DisplayName"):Connect(function() name.Text = called() end)
	life()
	tags[human] = { human = human, root = root, gui = gui, name = name, fill = fill, away = 0, row = 0 }
end
local function look(item: Instance)
	if item:IsA("Humanoid") then task.delay(0.3, add, item) end -- whoever puts it there still sets its name and whether it has one
end
workspace.DescendantAdded:Connect(look)
for _, item in workspace:GetDescendants() do look(item) end

local since = 0
RunService.Heartbeat:Connect(function(passed)
	since += passed
	if since < 0.1 then return end
	since = 0
	local camera = workspace.CurrentCamera
	local film = Scene.running() or workspace:GetAttribute("Cutscene") ~= nil or player:GetAttribute("Menu") == "EntryGui"
	local eye = camera.CFrame.Position
	local seen: { Tag } = {}
	for human, tag in tags do
		if not tag.root:IsDescendantOf(workspace) then
			tags[human] = nil
			tag.gui:Destroy()
			continue
		end
		tag.away = (tag.root.Position - eye).Magnitude
		local body = tag.root.Parent :: Instance
		local head = body:FindFirstChild("Head") :: BasePart?
		local there = head ~= nil and head.Transparency < 0.9 and not body:GetAttribute("Burrowed") and not body:GetAttribute("Riding") -- nobody is given away by his name
		local on = there and not film and human.Health > 0 and not human:GetAttribute("Hush") and tag.away < FAR and tag.root.Parent ~= player.Character
		if tag.gui.Enabled ~= on then tag.gui.Enabled = on end
		if on then table.insert(seen, tag) end
	end
	table.sort(seen, function(a, b) return a.away < b.away end)
	local places: { Vector3 } = {}
	for _, tag in seen do
		local at = camera:WorldToViewportPoint(tag.root.Position + Vector3.new(0, 3.1, 0))
		if at.Z <= 0 then continue end
		local row, x = 0, at.X
		local function taken(): boolean
			for _, p in places do if math.abs(p.X - x) < WIDE * 0.8 and math.abs(p.Y - (at.Y - row * HIGH)) < HIGH - 2 then return true end end
			return false
		end
		while row < ROWS and taken() do row += 1 end
		local full = row < ROWS
		if not full then row = 0 end
		if tag.name.Visible ~= full then tag.name.Visible = full end
		if tag.row ~= row then
			tag.row = row
			tag.gui.SizeOffset = Vector2.new(0, 0.5 + row)
		end
		local crowd = row > 0 or not full or #seen > 3 -- the stars of the reborn (RebirthClient) would lie on the names in the upper rows
		if (tag.root:GetAttribute("Crowd") == true) ~= crowd then tag.root:SetAttribute("Crowd", if crowd then true else nil) end
		if full then table.insert(places, Vector3.new(x, at.Y - row * HIGH, 0)) end
	end
end)
