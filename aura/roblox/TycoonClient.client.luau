-- Shows the tycoon: coins on the screen, pads, moving energy, buildings that jump out of the ground, an arrow to the next goal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Trial = require(ReplicatedStorage:WaitForChild("TrialData")) :: any
local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthData")) :: any
local CollectionService = game:GetService("CollectionService")
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local remote = ReplicatedStorage:WaitForChild("Tycoon") :: RemoteEvent
local world = workspace:WaitForChild("Tycoon")
local player = Players.LocalPlayer
local Kit = require(ReplicatedStorage:WaitForChild("UiKit")) :: any
local GOLD, GREEN, RED = Color3.fromRGB(255, 205, 70), Color3.fromRGB(70, 215, 100), Color3.fromRGB(190, 55, 55)
local GLOW, RING, FLOW = "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__", "rbxassetid://__STREAM__"

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- Screen -------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "TycoonGui"
gui.ResetOnSpawn = false
local home = player:WaitForChild("PlayerGui")
gui.Parent = home
local function label(parent: Instance, position: UDim2, size: UDim2, textSize: number, color: Color3): (TextLabel, UIStroke)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = position, size
	l.Font = Enum.Font.GothamBlack
	l.TextSize = textSize
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = ""
	l.Parent = parent
	return l, Kit.ink(l, math.clamp(textSize * 0.13, 1.2, 2.4))
end
-- The row at the top, beside Roblox's own buttons: coins and income, shards of the bosses (ShardData), stars of the rebirths. The green plus comes from ShopClient.
local PLUM = Color3.fromRGB(88, 52, 140)
local panel = Instance.new("Frame")
panel.Name = "Purse"
panel.Size = UDim2.fromOffset(330, 40)
panel.BackgroundTransparency = 1
panel.Parent = gui
Kit.plate(panel, "slab", PLUM, { Name = "Plate", Position = UDim2.fromOffset(18, 3), Size = UDim2.fromOffset(166, 36) })
local MIDDLE = Vector2.new(0.5, 0.5)
local function badge(parent: Instance, name: string, x: number, size: number): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = Kit.picture(parent, name, { AnchorPoint = MIDDLE, Position = UDim2.fromOffset(x, 20), Size = UDim2.fromOffset(size, size) })
	return scale
end
local pop = badge(panel, "coin", 22, 46)
local coinsLabel = label(panel, UDim2.fromOffset(46, 4), UDim2.fromOffset(114, 21), 18, Color3.new(1, 1, 1))
local incomeLabel, incomeInk = label(panel, UDim2.fromOffset(46, 23), UDim2.fromOffset(114, 12), 10, Color3.fromRGB(150, 255, 165))
incomeInk.Thickness = 1.2
type Chip = { frame: Frame, plate: ImageLabel, words: TextLabel, pop: UIScale, wide: number }
local function chip(name: string, picture: string): Chip
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(60, 40)
	frame.Parent = panel
	local plate = Kit.plate(frame, "slab", PLUM, { Name = "Plate", Position = UDim2.fromOffset(13, 6), Size = UDim2.fromOffset(40, 29) })
	local scale = badge(frame, picture, 15, 34)
	return { frame = frame, plate = plate, words = label(frame, UDim2.fromOffset(32, 7), UDim2.fromOffset(60, 25), 14, Color3.new(1, 1, 1)), pop = scale, wide = 0 }
end
local shards, stars = chip("Shards", "gem"), chip("Stars", "star")
local crystalPop = shards.pop
local row = Kit.row(home)
local function short(sum: number): string return if sum < 1e5 then Data.text(sum) elseif sum < 1e6 then `{sum // 1e3}K` else `{math.floor(sum / 1e5) / 10}M` end
local function chips() -- one after the other, as wide as their numbers
	local x = 202
	shards.words.Text, stars.words.Text = short(player:GetAttribute("Shards") or 0), tostring(player:GetAttribute("Rebirths") or 0)
	stars.frame.Visible = (player:GetAttribute("Rebirths") or 0) > 0 -- how often he has begun anew
	for _, c in { shards, stars } do
		if not c.frame.Visible then continue end
		local wide = #c.words.Text * 10 + 32
		c.frame.Position, c.frame.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(13 + wide, 40)
		c.plate.Size, c.words.Size = UDim2.fromOffset(wide, 29), UDim2.fromOffset(wide - 22, 25)
		x += wide + 17
	end
	panel.Size = UDim2.fromOffset(x, 40)
	row:SetAttribute("Taken", if panel.Visible then x + 4 else 0)
end
for _, name in { "Shards", "Rebirths" } do player:GetAttributeChangedSignal(name):Connect(chips) end
panel:GetPropertyChangedSignal("Visible"):Connect(chips)
chips()

-- The next thing to do, on a ribbon under the menus: a small line and a large one.
local goal = Instance.new("Frame")
goal.Name = "Goal"
goal.BackgroundTransparency = 1
goal.Position, goal.Size = UDim2.fromOffset(26, 56), UDim2.fromOffset(226, 40)
goal.Visible = false
goal.Parent = gui
local ribbon = Kit.plate(goal, "slab", GREEN, { Name = "Plate" })
Kit.picture(goal, "hammer", { AnchorPoint = MIDDLE, Position = UDim2.new(0, 4, 0.5, -1), Size = UDim2.fromOffset(44, 44) })
local goalSmall, smallInk = label(goal, UDim2.fromOffset(30, 4), UDim2.new(1, -48, 0, 12), 9, Color3.new(1, 1, 1))
smallInk.Thickness = 1.2
local goalLabel = label(goal, UDim2.fromOffset(30, 15), UDim2.new(1, -46, 1, -20), 12, Color3.new(1, 1, 1))
goalLabel.TextWrapped = true
local quiet = false -- a message stands in its place
local function aim(small: string, large: string, color: Color3)
	goalSmall.Text, goalLabel.Text, ribbon.ImageColor3 = small, large, color
	goal.Size = UDim2.fromOffset(226, if (utf8.len(large) or 0) > 21 then 52 else 40)
	goal.Visible = large ~= "" and not quiet
end
local toast, toastInk = label(gui, UDim2.fromScale(0.5, 0.24), UDim2.fromOffset(460, 44), 26, Color3.new(1, 1, 1))
toast.AnchorPoint = Vector2.new(0.5, 0.5)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextTransparency, toastInk.Transparency = 1, 1

toast.TextWrapped = true
local low = false -- the screen of a phone: messages take the place of the goal under the coins, nothing in front of the hero
local function place()
	low = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500
	toast.AnchorPoint = if low then Vector2.zero else Vector2.new(0.5, 0.5)
	toast.Position, toast.Size = if low then UDim2.fromOffset(20, 58) else UDim2.fromScale(0.5, 0.24), if low then UDim2.fromOffset(238, 56) else UDim2.fromOffset(math.min(760, gui.AbsoluteSize.X - 2 * 226), 64) -- between the panel and its like on the right
	local at, free = gui.AbsolutePosition, row.AbsolutePosition
	panel.Position = UDim2.fromOffset(free.X - at.X + 6, free.Y - at.Y + math.max(row.AbsoluteSize.Y, 44) / 2 - 18) -- in the row of Roblox's own buttons, right of them
	toast.TextXAlignment = if low then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	toast.TextYAlignment = if low then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
end
for _, one in { gui, row } do
	for _, key in { "AbsoluteSize", "AbsolutePosition" } do one:GetPropertyChangedSignal(key):Connect(place) end
end
place()

local toastMark = 0
local function say(text: string, color: Color3, time: number?)
	toastMark += 1
	local mark = toastMark
	local size = if low then 16 else 26
	quiet = low or gui.AbsoluteSize.X <= 1200 -- in a small window the two would touch
	if quiet then goal.Visible = false end
	toast.Text, toast.TextColor3 = text, color
	toast.TextTransparency, toastInk.Transparency = 0, 0
	toast.TextSize = size * 1.3
	tween(toast, 0.25, { TextSize = size }, Enum.EasingStyle.Back)
	task.delay(time or 1.6, function()
		if toastMark ~= mark then return end
		tween(toast, 0.4, { TextTransparency = 1 })
		tween(toastInk, 0.4, { Transparency = 1 })
		task.wait(0.4)
		if toastMark ~= mark then return end
		quiet = false
		goal.Visible = goalLabel.Text ~= ""
	end)
end

local bell = Instance.new("BindableEvent") -- HillClient has something to say as well
bell.Name = "Say"
bell.Event:Connect(say)
bell.Parent = gui

local target, shown = 0, 0 -- the number rolls up to the real one
local function coinsChanged()
	local new = player:GetAttribute("Coins") or 0
	if new - target > (if player:GetAttribute("Pass_Auto") then (player:GetAttribute("Income") or 0) else 0) then -- not at every step of the automatic collecting
		pop.Scale = 1.35
		tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	target = new
end
player:GetAttributeChangedSignal("Coins"):Connect(coinsChanged)
coinsChanged()
shown = target

-- Pads, goal and guide ------------------------------------------------------------------------------
local function myBase(): Instance?
	local index = player:GetAttribute("Base")
	return index and world:FindFirstChild("Base" .. index)
end
local function rootOf(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local guide = FX.anchor(CFrame.new(), Vector3.one * 0.2, 1e9) -- glowing path from the player to the next thing to do
guide.Name = "TycoonGuide"
local from, to = Instance.new("Attachment"), Instance.new("Attachment")
from.Parent, to.Parent = guide, guide
local path = Instance.new("Beam")
path.Attachment0, path.Attachment1 = from, to
path.Texture = FLOW
path.TextureMode = Enum.TextureMode.Static
path.TextureLength, path.TextureSpeed = 8, 1.6
path.Width0, path.Width1 = 0.7, 1.6
path.FaceCamera = true
path.LightEmission, path.LightInfluence = 0.6, 0
path.Transparency = NumberSequence.new(0.5, 0.1)
path.Color = ColorSequence.new(GOLD)
path.Enabled = false
path.Parent = guide
local goalAt: Vector3? = nil
local goalLevel = 1 -- its storey

local function nearest(list: { Instance }, where: (Instance) -> Vector3?): Vector3?
	local root = rootOf()
	local best: Vector3?, far = nil, math.huge
	for _, item in if root then list else {} do
		local at = where(item)
		local away = at and (at - (root :: BasePart).Position).Magnitude or math.huge
		if away < far then best, far = at, away end
	end
	return best
end
local PLACES: { [string]: () -> Vector3? } = { -- where a task leads to that has nothing to do with a pad
	crate = function()
		local yard = world:FindFirstChild("Crates")
		return nearest(if yard then yard:GetChildren() else {}, function(m) return m:GetAttribute("At") end)
	end,
	hill = function() return if world:FindFirstChild("Hill") then Vector3.new(0, 0.5, 0) else nil end,
	beat = function()
		return nearest(CollectionService:GetTagged("Dummy"), function(m)
			local humanoid, root = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart") :: BasePart?
			return if humanoid and root and humanoid.Health > 0 and not humanoid:GetAttribute("Immortal") and m.Parent == workspace then root.Position - Vector3.new(0, 2.5, 0) else nil
		end)
	end,
}
local BLUE = Color3.fromRGB(110, 205, 255)
local READY, ORANGE = Color3.fromRGB(38, 176, 78), Color3.fromRGB(226, 132, 30) -- the ribbon

local function refresh()
	local base = myBase()
	local coins, bank, income = player:GetAttribute("Coins") or 0, player:GetAttribute("Bank") or 0, player:GetAttribute("Income") or 0
	incomeLabel.Text = `+{Data.text(income)} в сек`
	for _, other in world:GetChildren() do -- only the own pads are shown
		local pads = other:FindFirstChild("Pads")
		if not pads or other == base then continue end
		for _, pad in pads:GetChildren() do
			pad.Transparency = 1
			local b = pad:FindFirstChild("Board")
			if b then b.Enabled = false end
		end
	end
	goalAt, goalLevel = nil, 1
	local small, large, tone = "", "", PLUM -- what the ribbon says
	local function show() aim(small, large, tone) end
	panel.Visible = player:GetAttribute("Trial") == nil -- no coins on the island of the trial
	if not base or not panel.Visible then show() return end
	local job = Trial.TASKS[player:GetAttribute("Task") or 0]
	local best: BasePart?, price = nil, math.huge
	local pads = base:FindFirstChild("Pads")
	for _, pad in if pads then pads:GetChildren() else {} do
		local cost = pad:GetAttribute("Price") or 0
		pad.Color = if coins >= cost then GREEN else RED
		pad.Transparency = if coins >= cost then 0 else 0.35
		local own = pad:FindFirstChild("Board")
		local card = own and own:FindFirstChild("Card")
		local edge, text = card and card:FindFirstChild("Edge"), card and card:FindFirstChild("Price")
		if edge and text then -- green: can be bought right now
			edge.Color = if coins >= cost then GREEN else RED
			text.TextColor3 = if coins >= cost then Color3.fromRGB(150, 255, 170) else Color3.fromRGB(255, 215, 90)
		end
		local item = Data.byId[pad.Name]
		if item and cost < price and (not job or job.what ~= "buy" or job.item == pad.Name) then best, price = pad, cost end
	end
	local core = base:FindFirstChild("Core")
	local collect = core and core:FindFirstChild("Collect") :: BasePart?
	local board = collect and collect:FindFirstChild("Board")
	local sum = board and board:FindFirstChild("Price", true) :: TextLabel?
	if sum then sum.Text = Data.text(bank) end
	if job and (best or job.what ~= "buy") then -- the first minutes: the arrow follows the task
		local count = if job.count then ` ({player:GetAttribute("Beaten") or 0}/{job.count})` elseif job.what == "buy" and price > 0 then ` ({Data.text(math.min(coins + bank, price))}/{Data.text(price)})` else ""
		small, large, tone = `ЗАДАНИЕ {player:GetAttribute("Task")}/{#Trial.TASKS}`, job.text .. count, ORANGE
		show()
		local place = PLACES[job.what]
		local pad = if job.what == "collect" or job.what == "buy" and coins < price then collect else best
		if place then goalAt = place() elseif job.what == "buy" and coins + bank < price then goalAt = nil elseif pad then goalAt = pad.Position end
		path.Color = ColorSequence.new(if place then BLUE elseif pad == collect then GOLD else GREEN)
		return
	end
	if not best then
		if not pads or income == 0 then show() return end
		local stand = base:FindFirstChild("Altar")
		local plate = stand and stand:FindFirstChild("Plate") :: BasePart?
		if plate then
			small, large, tone = "ВСЁ ПОСТРОЕНО", `Алтарь на крыше: доход x{Rebirth.times((player:GetAttribute("Rebirths") or 0) + 1)}`, ORANGE
			show()
			goalAt, goalLevel = plate.Position, Rebirth.ALTAR[3]
			path.Color = ColorSequence.new(GOLD)
			return
		end
		local next: any = nil -- the base is complete: heroes are left
		for _, kind in Heroes.order do
			local hero = Heroes.list[kind]
			if hero.price > 0 and not player:GetAttribute("Own_" .. kind) and (not next or hero.price < next.price) then next = hero end
		end
		small, large = if next then "НОВАЯ СТИХИЯ" else "ВСЁ ПОСТРОЕНО", if next then `{next.name}  {Data.text(next.price)}` else "Все стихии твои!"
		tone = if next and coins >= next.price then READY else PLUM
		show()
		if collect and bank > income * 30 then goalAt = collect.Position end
		path.Color = ColorSequence.new(GOLD)
		return
	end
	local named = Data.name(Data.byId[best.Name], player:GetAttribute("Hero"))
	small, large, tone = if coins >= price then "МОЖНО СТРОИТЬ" else "ЦЕЛЬ", if coins >= price then named else `{named}  {Data.text(price)}`, if coins >= price then READY else PLUM
	show()
	local go = if coins >= price then best elseif coins + bank >= price then collect else nil
	if go then
		goalAt = go.Position
		goalLevel = if go == best then Data.byId[best.Name].pad[3] or 1 else 1
	end
	path.Color = ColorSequence.new(if go == collect then GOLD else GREEN)
end
local lit: { [Instance]: string } = {}
local INSIDE = { library = true, forge = true, trove = true, globe = true, pets = true, lamps = true, throne = true, suit = true, hall = true, heal = true, heart = true } -- stands in the rooms: nobody sees it from another base
local SMALL = 3 -- studs: from the arena such a part is a few points on a phone
local FINE = { "Lantern", "Chandelier", "Rail", "Eave", "Crystal", "Rotor", "Hand", "Plinth", "Banner" } -- the ends of the names of the shapes (BaseModels) that are only seen from close by: a third of all the triangles of a base
local function fine(name: string): boolean
	for _, ending in FINE do if string.sub(name, -#ending) == ending then return true end end
	return false
end
local function lamps() -- far bases without their lamps and their smallest parts: eight full ones have more than two hundred lamps and fifteen thousand parts
	local eye = workspace.CurrentCamera.CFrame.Position
	for i = 1, Data.BASES do
		local base = world:FindFirstChild("Base" .. i)
		local builds = base and base:FindFirstChild("Builds")
		if not builds then continue end
		local gone = world:GetAttribute("Elsewhere") == true -- HillClient: an ultimate has put a world of its own over the arena, there stands no base
		local near = not gone and (Data.origin(i).Position - eye).Magnitude < 165
		local state = `{gone} {near} {#builds:GetChildren()} {base:GetAttribute("Kind")} {base:GetAttribute("Owner")}`
		if lit[base] == state then continue end
		lit[base] = state
		for _, d in base:GetDescendants() do
			if d:IsA("PointLight") or d:IsA("ParticleEmitter") then
				d.Enabled = near
			elseif d:IsA("BillboardGui") then
				d.Enabled = not gone
			elseif d:IsA("BasePart") then
				local clear = if gone or not near and (math.max(d.Size.X, d.Size.Y, d.Size.Z) < SMALL or INSIDE[d.Parent.Name] or fine(d.Name)) then 1 else 0
				if d.LocalTransparencyModifier ~= clear then d.LocalTransparencyModifier = clear end
			end
		end
	end
end
world:GetAttributeChangedSignal("Elsewhere"):Connect(lamps)
task.spawn(function()
	while true do
		refresh()
		lamps()
		task.wait(0.25)
	end
end)

-- Moving parts: crystals turn, energy runs along the belt. -----------------------------------------------
type Mover = { part: BasePart, home: CFrame, spin: number, bob: number, around: Vector3?, phase: number }
local movers: { [Instance]: Mover } = {}
local rising: { [Instance]: boolean } = {} -- buildings coming out of the ground
local function adopt(p: Instance)
	if not p:IsA("BasePart") or p:GetAttribute("Spin") == nil then return end
	movers[p] = { part = p, home = p.CFrame, spin = p:GetAttribute("Spin"), bob = p:GetAttribute("Bob") or 0, around = p:GetAttribute("Around"), phase = (p.CFrame.Position.X + p.CFrame.Position.Z) % 6 }
end
local function turning(home: Instance)
	home.DescendantAdded:Connect(adopt)
	home.DescendantRemoving:Connect(function(p) movers[p] = nil end)
	for _, p in home:GetDescendants() do adopt(p) end
end
turning(world)
local function island(home: Instance?) if home and home.Name == "Island" then turning(home) end end -- the stones over the roads, the shaft of the dragon
island(workspace:FindFirstChild("Island"))
workspace.ChildAdded:Connect(island)

type Orb = { part: Part, points: { Vector3 }, t: number }
local orbs: { Orb } = {}
local FALL, BELT = 0.35, 9 -- seconds on the chute, studs per second on the belt
local function emit(origin: CFrame, item: any, color: Color3)
	local size = 0.7 + (item.income or 0) ^ 0.4 * 0.2
	local p = FX.anchor(origin, Vector3.one * size, 12)
	p.Shape = Enum.PartType.Ball
	p.Material, p.Reflectance = Enum.Material.SmoothPlastic, 0.12
	p.Color = color
	p.Transparency = 0
	origin *= CFrame.new(0, Data.high(item.level), 0)
	local y = 0.35 + size / 2
	table.insert(orbs, { part = p, t = 0, points = { origin * Vector3.new(item.x, 2.4 + size / 2, item.z - 4.2), origin * Vector3.new(item.x, y, Data.BELT), origin * Vector3.new(if item.x == 0 then 0 else math.sign(item.x) * 3.4, y, Data.BELT) } })
end

local nextOrb: { [Instance]: number } = {}
RunService.RenderStepped:Connect(function(dt: number)
	if shown ~= target then
		local step = (target - shown) * math.min(dt * 9, 1)
		shown = if math.abs(target - shown) < 1 then target else shown + step
	end
	coinsLabel.Text = Data.text(shown + 0.5)
	coinsLabel.TextSize = math.min(18, 172 // #coinsLabel.Text) -- a billion has to fit in as well
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for _, m in movers do
		if (m.home.Position - eye).Magnitude > 170 or rising[m.part.Parent] then continue end
		local turn = CFrame.Angles(0, now * m.spin % (2 * math.pi), 0)
		local lift = Vector3.new(0, m.bob * math.sin(now * 2 + m.phase), 0)
		if m.around then
			local pivot = CFrame.new(m.around)
			m.part.CFrame = pivot * turn * pivot:Inverse() * m.home + lift
		else
			m.part.CFrame = CFrame.new(m.home.Position + lift) * turn * m.home.Rotation
		end
	end
	for index = 1, Data.BASES do
		local base = world:FindFirstChild("Base" .. index)
		local builds = base and base:FindFirstChild("Builds")
		local origin = Data.origin(index)
		if not builds or (origin.Position - eye).Magnitude > 140 then continue end
		for _, m in builds:GetChildren() do
			local item = Data.byId[m.Name]
			if not item or string.sub(m.Name, 1, 3) ~= "gen" or (item.level or 1) >= 3 or now < (nextOrb[m] or 0) then continue end
			nextOrb[m] = now + (if builds:FindFirstChild("boost") then 0.8 else 1.3)
			local crystal = m:FindFirstChildOfClass("Part")
			for _, p in m:GetChildren() do
				if p:GetAttribute("Tone") == 2 then crystal = p break end
			end
			if crystal then emit(origin, item, crystal.Color) end
		end
	end
	for i = #orbs, 1, -1 do
		local o = orbs[i]
		o.t += dt
		local a, b, c = o.points[1], o.points[2], o.points[3]
		local belt = (c - b).Magnitude / BELT
		if o.t < FALL then
			local k = o.t / FALL
			o.part.CFrame = CFrame.new(a:Lerp(b, k) + Vector3.new(0, 1.2 * k * (1 - k), 0))
		elseif o.t < FALL + belt then
			o.part.CFrame = CFrame.new(b:Lerp(c, (o.t - FALL) / belt))
		else
			o.part:Destroy()
			table.remove(orbs, i)
		end
	end
	local root = rootOf()
	local at = goalAt
	if at and root then -- another storey: first to the stairs
		local origin = Data.origin(player:GetAttribute("Base") or 1)
		local step = Data.way(origin:PointToObjectSpace(root.Position), goalLevel)
		if step then at = origin * step end
	end
	path.Enabled = at ~= nil and root ~= nil and (at - root.Position).Magnitude > 6 and not Scene.running()
	if at and root then
		from.WorldPosition = root.Position - Vector3.new(0, 2, 0)
		to.WorldPosition = at + Vector3.new(0, 0.8, 0)
	end
end)

-- Something new is built --------------------------------------------------------------------------------
local function rise(m: Instance)
	task.wait() -- all parts have arrived
	if not m:GetAttribute("Fresh") or not m.Parent then return end
	rising[m] = true
	local item = Data.byId[m.Name]
	local floor = Data.high(item and item.level) -- of the storey it stands on
	local sum, count = Vector3.zero, 0
	for _, p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local goal, solid = p.CFrame, p.CanCollide
		local height = math.max(goal.Position.Y - floor, 0)
		sum, count = sum + goal.Position, count + 1
		p.CanCollide = false -- whoever stands there is not carried up or squeezed
		p.CFrame = goal - Vector3.new(0, math.min(height, 20) + 6, 0)
		task.delay(math.min(height * 0.035, 0.8), function() -- the lower parts come first
			tween(p, 0.55, { CFrame = goal }, Enum.EasingStyle.Back)
			task.wait(0.55)
			p.CanCollide = solid
		end)
	end
	task.delay(1.45, function() rising[m] = nil end)
	if count == 0 then return end
	local at = sum / count
	local spot = FX.anchor(CFrame.new(at.X, floor + 0.8, at.Z), Vector3.new(9, 0.2, 9), 3)
	FX.sound(spot, "Thunder", 0.5, 1.7)
	FX.sound(spot, "Whoosh", 0.8, 0.8)
	FX.burst(spot, 2, { Texture = RING, Color = ColorSequence.new(GOLD), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.5, 0.8), Size = NumberSequence.new(4, 30), Transparency = NumberSequence.new(0, 1), Brightness = 2 })
	FX.burst(spot, 45, { Texture = GLOW, Color = ColorSequence.new(Color3.fromRGB(255, 235, 170), GOLD), Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(12, 32), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -26, 0), Size = NumberSequence.new(0.9, 0), Brightness = 2.5 })
end
for i = 1, Data.BASES do
	task.spawn(function()
		local builds = world:WaitForChild("Base" .. i):WaitForChild("Builds")
		builds.ChildAdded:Connect(rise)
		builds.ChildRemoved:Connect(function(m) nextOrb[m] = nil end)
	end)
end

local function opened(slot: string): string -- the name of the power of the hero who is played now
	local hero = Heroes.list[player:GetAttribute("Hero") or ""]
	local name = if hero then hero.powers[slot].name elseif Heroes.has("normal", slot) then nil else "способность стихии"
	if slot == "ult" then return `Открыта УЛЬТА{if hero then " " .. name else ""}! Бей врагов, чтобы её зарядить` end
	return `Открыто: {name or "новая способность"}! Жми кнопку или {Heroes.KEYS[slot]}`
end
-- The pad on the roof: a high arc from the edge down to the arena. The LinearVelocity tells Movement to keep its hands off.
local FLIGHT, FAR = 2.1, -150 -- seconds, the place in front of the own base (z) where he lands
local flying = false
local function launch(index: number)
	local root = rootOf()
	local humanoid = root and (root.Parent :: Model):FindFirstChildOfClass("Humanoid")
	if flying or not root or not humanoid or root.Anchored or Scene.running() then return end
	flying = true
	local from_ = root.Position
	local way = Data.origin(index) * Vector3.new(0, 3.5, FAR) - from_
	local g = workspace.Gravity * 0.45 -- slower than a fall: he flies
	local up = way.Y / FLIGHT + g * FLIGHT / 2
	local hold = Instance.new("Attachment")
	hold.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = hold
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.MaxForce = 1e6
	push.VectorVelocity = Vector3.new(way.X / FLIGHT, up, way.Z / FLIGHT)
	push.Parent = root
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	FX.shake(0.4, 0.35)
	local puff = FX.anchor(CFrame.new(from_ - Vector3.new(0, 2.6, 0)), Vector3.new(6, 0.2, 6), 2)
	FX.sound(puff, "Whoosh", 0.9, 0.7)
	FX.burst(puff, 2, { Texture = RING, Color = ColorSequence.new(GOLD), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.4, 0.7), Size = NumberSequence.new(2, 16), Transparency = NumberSequence.new(0, 1), Brightness = 2 })
	local began = os.clock()
	while push.Parent and os.clock() - began < FLIGHT and humanoid.Health > 0 and not root.Anchored and not (root.Parent :: Model):GetAttribute("Stunned") do
		local t = os.clock() - began
		push.VectorVelocity = Vector3.new(way.X / FLIGHT, up - g * t, way.Z / FLIGHT)
		if t > 0.4 and humanoid.FloorMaterial ~= Enum.Material.Air then break end -- he has come down on something
		RunService.Heartbeat:Wait()
	end
	push:Destroy()
	hold:Destroy()
	flying = false
end

local events: { [string]: (any) -> () } = {
	bought = function(id)
		local item = Data.byId[id]
		local again = (player:GetAttribute("Rebirths") or 0) > 0 -- he had his powers all the time
		local help = if item.unlock then (if again then nil else opened(item.unlock)) else item.help
		say(help or (if item.income then `{Data.name(item, player:GetAttribute("Hero"))}: +{item.income} в секунду` else `Построено: {Data.name(item, player:GetAttribute("Hero"))}`), Color3.fromRGB(255, 225, 130), if help then 3.2 else 1.8)
		FX.shake(0.4, 0.35)
	end,
	hero = function(kind) -- bought
		local hero = Heroes.list[kind]
		say(if player:GetAttribute("Hero") then `{hero.name}: стихия открыта! Выбери её при следующем входе` else `{hero.name} теперь твоя стихия!`, hero.pale, 3)
		FX.shake(0.5, 0.5)
		local root = rootOf()
		if not root then return end
		local at = FX.anchor(root.CFrame, Vector3.new(4, 1, 4), 2.5)
		FX.sound(at, "Thunder", 0.5, 1.6)
		FX.burst(at, 3, { Texture = RING, Color = ColorSequence.new(hero.main), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.5, 0.9), Size = NumberSequence.new(1, 12), Transparency = NumberSequence.new(0, 1), Brightness = 2.5 })
		FX.burst(at, 50, { Texture = GLOW, Color = ColorSequence.new(hero.pale, hero.main), Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -24, 0), Size = NumberSequence.new(0.5, 0), Brightness = 3 })
	end,
	collect = function(sum)
		say(`+{Data.text(sum)}`, GOLD, 0.9)
		local root = rootOf()
		if not root then return end
		local at = FX.anchor(root.CFrame, Vector3.new(3, 1, 3), 1.5)
		FX.sound(at, "Whoosh", 0.4, 2.2)
		FX.burst(at, math.clamp(math.floor(sum / 5), 6, 24), { Texture = GLOW, Color = ColorSequence.new(GOLD), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -20, 0), Size = NumberSequence.new(0.7, 0), Brightness = 2.5 })
	end,
	gift = function(g) -- from the owner of the game (AdminServer)
		local words = { coins = `дарит тебе {Data.text(g.sum or 0)} монет!`, shards = `дарит тебе осколки: {Data.text(g.sum or 0)}`, boost = "усиливает тебя на 15 минут!", pass = "дарит тебе покупку из магазина!", pets = "дарит тебе всех питомцев!", heroes = "открывает тебе все стихии!", base = "достраивает всю твою базу!", all = "открывает тебе всех героев и всю базу!" }
		say(`{g.from} {words[g.what]}`, Color3.fromRGB(255, 225, 130), 3.5)
		local root = rootOf()
		if not root then return end
		local at = FX.anchor(root.CFrame, Vector3.new(4, 1, 4), 2.5)
		FX.sound(at, "Whoosh", 0.7, 1.6)
		FX.burst(at, 2, { Texture = RING, Color = ColorSequence.new(GOLD), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.5, 0.9), Size = NumberSequence.new(1, 11), Transparency = NumberSequence.new(0, 1), Brightness = 2.2 })
		FX.burst(at, 40, { Texture = GLOW, Color = ColorSequence.new(Color3.fromRGB(255, 235, 170), GOLD), Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(12, 28), SpreadAngle = Vector2.new(38, 38), Acceleration = Vector3.new(0, -24, 0), Size = NumberSequence.new(0.6, 0), Brightness = 2.5 })
	end,
	shards = function(sum) -- a boss has fallen
		task.wait(1.6) -- first the words of its fall
		say(`Осколки затмения: +{sum}`, Color3.fromRGB(215, 165, 255), 3)
		crystalPop.Scale = 1.6
		tween(crystalPop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		local root = rootOf()
		if not root then return end
		local at = FX.anchor(root.CFrame, Vector3.new(4, 1, 4), 2)
		FX.sound(at, "Whoosh", 0.6, 1.9)
		FX.burst(at, 26, { Texture = GLOW, Color = ColorSequence.new(Color3.fromRGB(240, 205, 255), Color3.fromRGB(150, 60, 255)), Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(10, 24), SpreadAngle = Vector2.new(38, 38), Acceleration = Vector3.new(0, -22, 0), Size = NumberSequence.new(0.6, 0), Brightness = 2.5 })
	end,
	launch = launch,
	task = function(g) -- one of the first tasks is done
		task.wait(1.7) -- first what he has got for it
		say(if g.last then `Все задания выполнены! +{Data.text(g.coins)}. Строй дальше и верни ульту` else `Задание выполнено! +{Data.text(g.coins)}`, Color3.fromRGB(150, 255, 170), if g.last then 4 else 1.8)
	end,
	suit = function(on) say(if on then Data.name(Data.byId.suit, player:GetAttribute("Hero")) else "Костюм снят", Color3.fromRGB(255, 225, 130), 1.8) end,
	portal = function(level)
		local root = rootOf()
		if not root then return end
		local at = FX.anchor(root.CFrame, Vector3.new(4, 1, 4), 1.5)
		FX.sound(at, "Whoosh", 0.6, 1.8)
		FX.burst(at, 24, { Texture = GLOW, Color = ColorSequence.new(GOLD), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(40, 40), Size = NumberSequence.new(0.6, 0), Brightness = 2.5 })
		say(if level > #Data.STAIRS then "Крыша" else `Этаж {level}`, Color3.new(1, 1, 1), 1)
	end,
	paid = function(g) -- for Robux
		say(if g.minutes then `Спасибо! {g.name}: {g.minutes} минут` else `Спасибо! {g.name} теперь твоё навсегда`, Color3.fromRGB(255, 225, 130), 3.5)
		local root = rootOf()
		if not root then return end
		local at = FX.anchor(root.CFrame, Vector3.new(4, 1, 4), 2.5)
		FX.sound(at, "Whoosh", 0.7, 1.6)
		FX.burst(at, 40, { Texture = GLOW, Color = ColorSequence.new(Color3.fromRGB(255, 235, 170), GOLD), Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(12, 28), SpreadAngle = Vector2.new(38, 38), Acceleration = Vector3.new(0, -24, 0), Size = NumberSequence.new(0.6, 0), Brightness = 2.5 })
	end,
	faded = function(key) say(if key == "Power" then "Урон x2 закончился" else "Жизни x2 закончились", Color3.new(1, 1, 1), 2.5) end,
	paidLater = function() say("Покупка прошла. Если она не появилась, зайди в игру ещё раз", Color3.new(1, 1, 1), 5) end,
	reward = function(sum) say(`Победа! +{Data.text(sum)}`, GOLD, 1.2) end,
	crown = function(sum) say(`Царь горы свергнут! +{Data.text(sum)}`, GOLD, 2) end,
	guard = function(on)
		if on then say("Щит включён: чужие не войдут, и дома тебя не ранить", Color3.fromRGB(150, 215, 255), 2.6) else say("Щит выключен: базу могут навестить все", Color3.fromRGB(255, 190, 130), 2.6) end
	end,
	shut = function(name) say(`Щит! Это база игрока {name}`, Color3.fromRGB(150, 215, 255), 1.8) end,
	poor = function(missing) say(`Не хватает {Data.text(missing)}`, Color3.fromRGB(255, 130, 120), 1.2) end,
	poorShards = function(missing) say(`Не хватает осколков: {missing}. Их дают боссы`, Color3.fromRGB(200, 170, 255), 1.8) end,
	loading = function() say("Загружаю сохранение…", Color3.new(1, 1, 1), 4) end,
	nosave = function() say("Сохранение сейчас не работает, прогресс не запишется", Color3.fromRGB(255, 130, 120), 5) end,
	full = function() say("Все базы заняты. Как только одна освободится, она твоя", Color3.new(1, 1, 1), 5) end,
	home = function(index) -- look into the base
		local o = Data.origin(index)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(o * Vector3.new(0, 11, -46), o * Vector3.new(0, 4, 0))
	end,
}
remote.OnClientEvent:Connect(function(what: string, value: any)
	local act = events[what]
	if act then act(value) end
end)
