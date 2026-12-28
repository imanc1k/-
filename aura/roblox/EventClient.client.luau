-- Shows the events for everybody (EventData): the name, a capsule with the time or the points of the teams at the upper edge, coins from the sky, the great coin over the arena, the colours of the teams.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Data = require(ReplicatedStorage:WaitForChild("EventData")) :: any
local Tycoon = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("UiKit")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local remote = ReplicatedStorage:WaitForChild("Event") :: RemoteEvent
local world = workspace:WaitForChild("Tycoon")
local player = Players.LocalPlayer
local home = player:WaitForChild("PlayerGui")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rng = Random.new()
local GOLD, PALE, WHITE, DARK = Color3.fromRGB(255, 196, 60), Color3.fromRGB(255, 236, 160), Color3.new(1, 1, 1), Color3.fromRGB(14, 12, 26)
local GLOW, RING = "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__"

local function make(class: string, parent: Instance?, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do (item :: any)[key] = value end
	item.Parent = parent
	return item
end
local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- The capsule: in the place of the health bar of a boss, the two never come together --------------------------------------------------------------
local gui = make("ScreenGui", home, { Name = "EventHud", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets })
local pill = make("Frame", gui, { Name = "Capsule", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 9), Size = UDim2.new(0.34, 0, 0, 26), BackgroundTransparency = 1, Visible = false })
local frame = Kit.plate(pill, "slab", Color3.fromRGB(88, 52, 140), { Name = "Plate" })
local pop = make("UIScale", pill, {})
local function area(): (Frame, UIGradient) -- a part of the plate in another colour: the frame cuts it off where it ends
	local f = make("Frame", pill, { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1) })
	local colour = Kit.plate(f, "fill", WHITE, { Name = "Colour" })
	local function fit() colour.Size = UDim2.fromOffset(pill.AbsoluteSize.X / math.max(pop.Scale, 0.1), pill.AbsoluteSize.Y / math.max(pop.Scale, 0.1)) end
	pill:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return f, make("UIGradient", colour, { Rotation = 90 })
end
local back, backTint = area() -- the blue team
local fill, fillTint = area() -- the time that is left, or the red team
local chest = Kit.picture(pill, "chest", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, -1), Size = UDim2.fromScale(1.25, 1.25), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 2 })
local function words(size: number, x: Enum.TextXAlignment, props: { [string]: any }): TextLabel
	local l = make("TextLabel", pill, { BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = size, TextColor3 = WHITE, TextXAlignment = x, ZIndex = 3, Text = "" })
	for key, value in props do l[key] = value end
	Kit.ink(l, 1.8)
	return l
end
local left = words(13, Enum.TextXAlignment.Left, { Position = UDim2.new(0, 30, 0, -2), Size = UDim2.new(1, -80, 1, 0) })
local right = words(13, Enum.TextXAlignment.Right, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, -2), Size = UDim2.new(0, 70, 1, 0) })
local middle = words(14, Enum.TextXAlignment.Center, { Position = UDim2.fromOffset(0, -2), Size = UDim2.fromScale(1, 1) })
local hint = words(12, Enum.TextXAlignment.Center, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4), Size = UDim2.fromOffset(440, 16), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })

-- The name in great letters: as the messages of the bosses, on a phone at the lower edge between the thumbs --------------------------------------------
local card = make("Frame", gui, { Name = "Card", BackgroundTransparency = 1, Visible = false })
local grow = make("UIScale", card, {})
local FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) })
local band = make("Frame", card, { BackgroundColor3 = DARK, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
make("UIGradient", band, { Transparency = FADE })
local lines = {}
for i = 0, 1 do
	local l = make("Frame", card, { BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, i), Position = UDim2.fromScale(0.5, i), Size = UDim2.new(1, 0, 0, 3) })
	make("UIGradient", l, { Transparency = FADE })
	table.insert(lines, l)
end
local title = make("TextLabel", card, { BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextColor3 = WHITE, ZIndex = 2, Text = "" })
local shade = make("UIGradient", title, { Rotation = 90 })
make("UIStroke", title, { Color = DARK, Thickness = 3 })
local under = make("TextLabel", card, { BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextColor3 = PALE, ZIndex = 2, Text = "" })
make("UIStroke", under, { Color = DARK, Thickness = 2 })
local small = false
local function place()
	small = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500
	card.AnchorPoint = Vector2.new(0.5, if small then 1 else 0.5)
	card.Position = if small then UDim2.new(0.5, -40, 1, -4) else UDim2.new(0.5, 0, 0, math.max(gui.AbsoluteSize.Y * 0.24, 206))
	title.TextSize, under.TextSize = if small then 15 elseif gui.AbsoluteSize.X < 1100 then 26 else 44, if small then 14 elseif gui.AbsoluteSize.X < 1100 then 18 else 24
	local wide = gui.AbsoluteSize.X >= 1300 -- a large screen
	left.TextSize, right.TextSize, middle.TextSize, hint.TextSize = if wide then 17 else 12, if wide then 17 else 13, if wide then 19 else 14, if wide then 15 else 12
	hint.Size = if small then UDim2.fromOffset(270, 28) else UDim2.fromOffset(560, 20)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
local row = Kit.row(home)
local write: () -> () = function() end -- puts the words where they belong
Kit.lane(gui, home, function(middleX, wide) -- in the row of the coins, as long as there is room in the middle or at the right
	pill.Size = UDim2.fromOffset(math.min(wide, 420), 36)
	local tight = wide < 260 -- small phones: the name above, the time below it
	write = function()
		left.TextSize = if tight then 10 elseif gui.AbsoluteSize.X >= 1300 then 17 else 12
		left.Position, left.Size = UDim2.new(0, 30, 0, if tight then 2 else -2), UDim2.new(1, if tight then -38 else -80, if tight then 0.4 else 1, 0)
		right.Position = if tight then UDim2.new(1, -12, 0.4, 0) else UDim2.new(1, -14, 0, -2)
		right.Size = UDim2.new(0, 70, if tight then 0.45 else 1, 0)
	end
	write()
	pill.Position = UDim2.fromOffset(middleX, row.AbsolutePosition.Y - gui.AbsolutePosition.Y + math.max(row.AbsoluteSize.Y, 44) / 2 - 16)
end)
local cardMark = 0
local function announce(text: string, more: string, main: Color3, pale: Color3, time: number)
	cardMark += 1
	local mark, two = cardMark, more ~= ""
	card.Size = if small then UDim2.new(1, -430, 0, if two then 42 else 26) else UDim2.new(0, 860, 0, if two then 98 else 66)
	title.Size, under.Size = UDim2.fromScale(1, if two then 0.6 else 1), UDim2.fromScale(1, if two then 0.36 else 0)
	under.Position, under.Visible = UDim2.fromScale(0, 0.58), two
	title.Text, under.Text = text, more
	shade.Color = ColorSequence.new(pale, main)
	for _, l in lines do l.BackgroundColor3 = main end
	card.Visible, grow.Scale = true, 1.5
	tween(grow, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(time, function()
		if mark ~= cardMark then return end
		tween(grow, 0.18, { Scale = 0.02 })
		task.wait(0.2)
		if mark == cardMark then card.Visible = false end
	end)
end
local function rootOf(who: Player): BasePart?
	local character = who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function chime(name: string, volume: number, speed: number)
	local root = rootOf(player)
	if root then FX.sound(root, name, volume, speed) end
end

-- What there is to see in the world ---------------------------------------------------------------------------------------------------------------------------------------
local stage = make("Folder", workspace, { Name = "EventStage" })
local function solid(size: Vector3, color: Color3, material: Enum.Material, round: boolean?): Part -- only on this screen, in nobody's way
	return make("Part", stage, { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = size, Color = color, Material = material, Shape = if round then Enum.PartType.Cylinder else Enum.PartType.Block })
end
type Drop = { part: BasePart, x: number, z: number, y: number, floor: number, speed: number, spin: number }
local drops: { Drop } = {}
local ground = RaycastParams.new()
ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { stage }
local HIGH, NEAR, WIDE = 70, 15, 80 -- the coins from the sky: never close to the hero
local function again(d: Drop, middleOf: Vector3)
	local a, far = rng:NextNumber(0, 2 * math.pi), NEAR + (WIDE - NEAR) * math.sqrt(rng:NextNumber())
	d.x, d.z = middleOf.X + math.cos(a) * far, middleOf.Z + math.sin(a) * far
	d.y, d.speed, d.spin = middleOf.Y + HIGH, rng:NextNumber(26, 40), rng:NextNumber(3, 8)
	local hit = workspace:Raycast(V(d.x, d.y, d.z), V(0, -HIGH - 30, 0), ground)
	d.floor = if hit then hit.Position.Y else middleOf.Y - 30
end
local function shower(on: boolean)
	local many = if on then math.floor(46 * FX.quality) else 0
	while #drops > many do table.remove(drops).part:Destroy() end
	local root = rootOf(player)
	while root and #drops < many do
		local d: Drop = { part = solid(V(0.3, 2.1, 2.1), GOLD, Enum.Material.Metal, true), x = 0, z = 0, y = 0, floor = 0, speed = 0, spin = 0 }
		d.part.Name = "SkyCoin"
		again(d, root.Position)
		d.y = d.floor + rng:NextNumber(0, HIGH) -- not all in one row at the beginning
		table.insert(drops, d)
	end
end

type Great = { at: Vector3, parts: { { part: BasePart, at: CFrame } } }
local greats: { Great } = {}
local function great(at: Vector3, size: number) -- a coin that turns, with x2 above it
	local g: Great = { at = at, parts = {} }
	local function add(size_: Vector3, color: Color3, material: Enum.Material, offset: CFrame, round: boolean?): BasePart
		local p = solid(size_ * size, color, material, round)
		p.Name = "GreatCoin"
		table.insert(g.parts, { part = p, at = C(offset.Position * size) * offset.Rotation })
		return p
	end
	local rim = add(V(0.2, 2, 2), Color3.fromRGB(214, 136, 24), Enum.Material.Metal, C(0, 0, 0), true)
	add(V(0.26, 1.66, 1.66), GOLD, Enum.Material.SmoothPlastic, C(0, 0, 0), true)
	add(V(0.3, 0.62, 0.62), PALE, Enum.Material.SmoothPlastic, A(math.pi / 4, 0, 0))
	local board = make("BillboardGui", rim, { Size = UDim2.fromScale(size * 2.6, size * 1.3), StudsOffsetWorldSpace = V(0, size * 1.65, 0), LightInfluence = 0, MaxDistance = 420, Adornee = rim })
	make("UIStroke", make("TextLabel", board, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, TextScaled = true, Text = "x2", TextColor3 = PALE }), { Color = Color3.fromRGB(120, 60, 0), Thickness = 3 })
	make("ParticleEmitter", rim, { Texture = GLOW, Color = ColorSequence.new(PALE, GOLD), LightEmission = 1, LightInfluence = 0, Rate = 9 * FX.quality, Lifetime = NumberRange.new(0.9, 1.6), Speed = NumberRange.new(2, 5) , SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -5, 0), Size = NumberSequence.new(size * 0.2, 0) })
	table.insert(greats, g)
end
local function coins(on: boolean)
	for _, g in greats do for _, p in g.parts do p.part:Destroy() end end
	table.clear(greats)
	if not on then return end
	great(V(0, 34, 0), 5)
	for i = 1, Tycoon.BASES do
		local base = world:FindFirstChild("Base" .. i)
		if base and base:GetAttribute("Owner") then great(Tycoon.origin(i) * V(0, 46, -70), 4.5) end -- over the gate
	end
end

type Mark = { ring: BasePart, pictures: { Decal }, gem: BasePart? }
local marks: { [Player]: Mark } = {}
local function unmark(who: Player)
	local m = marks[who]
	marks[who] = nil
	if not m then return end
	m.ring:Destroy()
	if m.gem then m.gem:Destroy() end
end
local function seen(who: Player): BasePart? -- his body, unless he is dead or hidden by one of his powers
	local character = who.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not head or head.Transparency > 0.6 or who ~= player and head.LocalTransparencyModifier > 0.6 then return nil end
	return rootOf(who)
end
local function colours(now: number, hidden: boolean) -- a ring at the feet, and a stone over the heads of the others
	for _, who in Players:GetPlayers() do
		local info = Data.SIDES[who:GetAttribute("EventSide") or ""]
		if not info then unmark(who) continue end
		local m = marks[who]
		if not m then
			local ring = solid(V(6, 0.05, 6), info.main, Enum.Material.SmoothPlastic)
			ring.Name, ring.Transparency = "SideRing", 1
			local gem = if who ~= player then solid(V(1.1, 1.1, 1.1), info.main, Enum.Material.SmoothPlastic) else nil
			if gem then gem.Name = "SideGem" end
			m = { ring = ring, pictures = { make("Decal", ring, { Face = Enum.NormalId.Top, Texture = RING }), make("Decal", ring, { Face = Enum.NormalId.Top, Texture = RING }) }, gem = gem }
			marks[who] = m
		end
		local root = if hidden then nil else seen(who)
		for _, d in m.pictures do d.Color3, d.Transparency = info.main, if root then 0 else 1 end -- two of them: clear enough on the white stones of the arena
		if m.gem then
			m.gem.Color, m.gem.Transparency = info.main, if root then 0 else 1
			if root then m.gem.CFrame = C(root.Position + V(0, 5.4 + math.sin(now * 3) * 0.2, 0)) * A(0, now * 2, 0) * A(math.pi / 4, 0, math.atan(math.sqrt(0.5))) end
		end
		if root then m.ring.CFrame = C(root.Position - V(0, 2.75, 0)) * A(0, now * 0.8, 0) end
	end
end
Players.PlayerRemoving:Connect(unmark)
local light = make("ColorCorrectionEffect", Lighting, { Name = "EventLight" })

-- The state of the server, also for somebody who comes in the middle of it ----------------------------------------------------------------------------------------------
local kind: string?, live = nil, false
local coated = "" -- which colours the capsule has
local function begin(new: string?, now: boolean)
	local before = kind
	kind, live = new, now
	local info = if new then Data.list[new] else nil
	shower(new == "rain" and now)
	coins(new == "double" and now)
	tween(light, 1.2, { TintColor = if now and new == "rain" then Color3.fromRGB(255, 242, 212) else WHITE, Saturation = if now and new == "rain" then 0.1 else 0 })
	if not info then
		pill.Visible = false
		coated = ""
		return
	end
	if new ~= before then
		announce(info.name, "", info.main, info.pale, 3)
		chime("DawnGlint", 0.9, 0.8)
	elseif now then
		pop.Scale = 1.25
		tween(pop, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		chime("Thunder", 0.35, 1.7)
	end
end
local function paint()
	local info = kind and Data.list[kind]
	if not info then return end
	pill.Visible = not workspace:GetAttribute("EventOver")
	local side = Data.SIDES[player:GetAttribute("EventSide") or ""]
	local rest = math.max((workspace:GetAttribute("EventEnds") or 0) - workspace:GetServerTimeNow(), 0)
	local versus = kind == "teams" and live
	local coat = kind .. (if versus then "+" else "")
	if coat ~= coated then
		coated = coat
		local red, blue = Data.SIDES.Red, Data.SIDES.Blue
		write()
		back.Visible, chest.Visible = versus, not versus
		backTint.Color = ColorSequence.new(blue.main:Lerp(WHITE, 0.25), blue.main:Lerp(DARK, 0.25))
		fillTint.Color = if versus then ColorSequence.new(red.main:Lerp(WHITE, 0.25), red.main:Lerp(DARK, 0.25)) else ColorSequence.new(info.main, info.deep)
	end
	frame.ImageColor3 = (if side then side.main else info.main):Lerp(Color3.fromRGB(60, 30, 100), 0.6)
	local whole = math.ceil(rest)
	local clock = `{whole // 60}:{string.format("%02d", whole % 60)}`
	if versus then
		left.TextSize, left.Position, left.Size = right.TextSize, UDim2.new(0, 16, 0, -2), UDim2.new(0, 70, 1, 0) -- the points of both teams
		right.Position, right.Size = UDim2.new(1, -16, 0, -2), UDim2.new(0, 70, 1, 0)
		local red, blue = workspace:GetAttribute("ScoreRed") or 0, workspace:GetAttribute("ScoreBlue") or 0
		left.Text, right.Text, middle.Text = tostring(red), tostring(blue), clock
		fill.Size = UDim2.fromScale(math.clamp((red + 6) / (red + blue + 12), 0.12, 0.88), 1) -- a few points at the beginning do not tear it to one side
		hint.Text, hint.TextColor3 = if side then side.yours else "", if side then side.pale else WHITE
	else
		left.Text, right.Text, middle.Text = info.name, if live then clock else `Через {whole}`, ""
		fill.Size = UDim2.fromScale(if live then math.clamp(rest / info.time, 0.08, 1) else 1, 1)
		hint.Text, hint.TextColor3 = if kind == "teams" and side then side.yours else info.hint, if kind == "teams" and side then side.pale else info.pale
	end
end

local checked = 0
RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	if now > checked then
		checked = now + 0.1
		local new = if Data.plays(player) then workspace:GetAttribute("Event") else nil -- nothing of it in the first fight of a newcomer
		if not Data.list[new or ""] then new = nil end -- a boss
		local on = new ~= nil and workspace:GetAttribute("EventLive") == true
		if new ~= kind or on ~= live then begin(new, on) end
		paint()
	end
	if not kind then
		if next(marks) then for who in marks do unmark(who) end end
		return
	end
	local hidden = world:GetAttribute("Elsewhere") == true or Scene.running() -- the ultimates with a world of their own, and all films
	if kind == "teams" then colours(now, hidden) end
	local root = rootOf(player)
	for _, d in drops do
		d.y -= d.speed * dt
		if d.y < d.floor and root then again(d, root.Position) end
		d.part.LocalTransparencyModifier = if hidden then 1 else 0
		d.part.CFrame = C(d.x, d.y, d.z) * A(d.y * 0.1 * d.spin * 0.4, d.y * 0.07 * d.spin, 0)
	end
	for i, g in greats do
		local cf = C(g.at + V(0, math.sin(now * 1.6 + i) * 0.8, 0)) * A(0, now * 1.5 + i, 0)
		for _, p in g.parts do
			p.part.CFrame = cf * p.at
			p.part.LocalTransparencyModifier = if hidden then 1 else 0
			for _, c in p.part:GetChildren() do if c:IsA("BillboardGui") or c:IsA("ParticleEmitter") then c.Enabled = not hidden end end
		end
	end
end)

remote.OnClientEvent:Connect(function(what: string, best: string?, sum: number)
	if what ~= "result" then return end
	local won = Data.SIDES[best or ""]
	local look = won or Data.list.teams
	announce(if won then won.win else "НИЧЬЯ!", if sum > 0 then `+{Tycoon.text(sum)}` else "", look.main, look.pale, 4.5)
	chime(if best == player:GetAttribute("EventSide") then "DawnGlint" else "Whoosh", 0.9, if best then 0.9 else 0.6)
end)
