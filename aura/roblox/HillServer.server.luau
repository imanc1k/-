-- The hill in the middle of the arena and the crates from the sky. TycoonServer pays (TycoonPay), HillClient shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("HillData")) :: any
local Island = require(ReplicatedStorage:WaitForChild("IslandShapes")) :: any
local Event = require(ReplicatedStorage:WaitForChild("EventData")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local block, drum, glow, float = Kit.block, Kit.drum, Kit.glow, Kit.float
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local GOLD, PALE = Color3.fromRGB(255, 190, 50), Color3.fromRGB(255, 226, 140)
local rng = Random.new()

local pay = ServerStorage:WaitForChild("TycoonPay") :: BindableFunction
local world = workspace:WaitForChild("Tycoon")
local remote = Instance.new("RemoteEvent")
remote.Name = "Hill"
remote.Parent = ReplicatedStorage

local function bodyOf(player: Player): BasePart? -- of somebody who is alive and really here
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 or player:GetAttribute("Entering") or player:GetAttribute("Watching") then return nil end
	return root
end

-- The place: a flat ring, or the fights on it would stumble; four stones round it and a crown above ---------------------------------------
local hill = Instance.new("Model")
hill.Name = "Hill"
local o = C(0, 0, 0)
local DARK, STONE = Color3.fromRGB(44, 40, 60), Color3.fromRGB(94, 88, 116)
drum(hill, o, 0.1, Data.RADIUS * 2 + 5, V(0, 0.05, 0), DARK)
glow(drum(hill, o, 0.1, Data.RADIUS * 2 + 0.9, V(0, 0.08, 0), DARK), 1).Name = "Ring"
drum(hill, o, 0.1, Data.RADIUS * 2, V(0, 0.11, 0), STONE, Enum.Material.Marble)
glow(drum(hill, o, 0.1, 7.4, V(0, 0.13, 0), DARK), 1).Name = "Ring"
drum(hill, o, 0.1, 6.8, V(0, 0.16, 0), DARK)
Kit.each(4, function(way: CFrame)
	local at = way * A(0, math.pi / 4, 0) * C(Data.RADIUS + 3.4, 0, 0)
	block(hill, o, V(3, 0.9, 3), at * C(0, 0.45, 0), DARK)
	block(hill, o, V(2, 4.6, 2), at * C(0, 3, 0), STONE)
	block(hill, o, V(2.6, 0.6, 2.6), at * C(0, 5.5, 0), DARK)
	for i = -1, 1, 2 do glow(block(hill, o, V(0.24, 3.4, 0.4), at * C(i * 1.02, 3, 0), DARK), 1).Name = "Ring" end
	for i = 0, 2 do -- a small bunch of crystals in a golden setting
		local stem = at * A(0, i * math.pi * 2 / 3 + 0.4, 0) * C(0.34, 6.2, 0) * A(0, 0, -0.3)
		glow(block(hill, o, V(0.42, if i == 0 then 2 else 1.4, 0.42), stem * C(0, if i == 0 then 0.6 else 0.35, 0), DARK), 1).Name = "Ring"
	end
	drum(hill, o, 0.4, 1.7, V(0, 0, 0), GOLD, Enum.Material.Metal).CFrame = at * C(0, 5.95, 0) * A(0, 0, math.pi / 2)
end)
local MIDDLE = 15 -- height of the crown: a hero below it never touches it with his effects
Kit.each(10, function(way: CFrame, i: number)
	local at = C(0, MIDDLE, 0) * way
	for _, p in {
		block(hill, o, V(1.75, 1, 0.5), at * C(0, 0, 2.6), GOLD, Enum.Material.Metal),
		block(hill, o, V(0.9, if i % 2 == 0 then 2.4 else 1.5, 0.4), at * C(0, if i % 2 == 0 then 1.4 else 1, 2.6), GOLD, Enum.Material.Metal),
		glow(block(hill, o, Vector3.one * (if i % 2 == 0 then 0.8 else 0.55), at * C(0, if i % 2 == 0 then 3 else 2.1, 2.6) * Kit.DIAMOND, DARK), 2),
	} do
		Kit.around(p, V(0, MIDDLE, 0), 0.6).Name = "Crown" -- HillClient hides it from whoever stands below
	end
end)
for _, p in hill:GetChildren() do p.CanQuery = false end -- the floor below is what the powers look for
hill.Parent = world

local king: Player? = nil
local claimer: Player? = nil
local progress, gone, owed, won = 0, 0, 0, 0
local function crown(player: Player?)
	if king and king.Parent then
		king:SetAttribute("King", nil)
		remote:FireClient(king, "lost", won)
	end
	king, gone, owed, won = player, 0, 0, 0
	hill:SetAttribute("King", if player then player.UserId else nil)
	hill:SetAttribute("KingName", if player then player.DisplayName else nil)
	if not player then return end
	player:SetAttribute("King", true) -- CombatServer pays more for him
	remote:FireAllClients("king", player)
end
local function tell(state: string)
	hill:SetAttribute("State", state)
	hill:SetAttribute("Claimer", if claimer then claimer.UserId else nil)
	hill:SetAttribute("Progress", math.floor(progress * 20 + 0.5) / 20)
end
local function hold(dt: number)
	local here: { Player } = {}
	for _, player in Players:GetPlayers() do
		local root = bodyOf(player)
		local at = root and root.Position
		if at and at.Y < Data.HIGH and V(at.X, 0, at.Z).Magnitude < Data.RADIUS then table.insert(here, player) end
	end
	local own = king
	local side = here[1] and here[1]:GetAttribute("EventSide")
	if side and #here > 1 then -- the two teams (EventServer): people of the same one do not dispute it
		local one = here[1]
		for _, player in here do
			if player:GetAttribute("EventSide") ~= side then side = nil end
			if player == own or player == claimer and one ~= own then one = player end
		end
		if side then here = { one } end
	end
	if own then
		local body = own.Parent and bodyOf(own)
		gone = if table.find(here, own) then 0 else gone + dt
		if not body or gone > Data.KEEP then
			crown(nil)
			own = nil
		end
	end
	if #here > 1 then tell("fight") return end -- as long as they are fighting nobody gets anything
	local one = here[1]
	if not one or one == own then
		progress = math.max(progress - dt / Data.TAKE, 0)
		if progress == 0 then claimer = nil end
		if one and own then
			owed += dt
			if owed >= 1 then
				owed -= 1
				local sum = pay:Invoke(own, "hill", #Players:GetPlayers() < 2) or 0
				won += sum
				hill:SetAttribute("Rate", sum)
			end
		end
		tell(if own then "held" else "free")
		return
	end
	if claimer ~= one then claimer, progress = one, 0 end
	progress = math.min(progress + dt / Data.TAKE, 1)
	if progress >= 1 then
		claimer, progress = nil, 0
		hill:SetAttribute("Rate", nil)
		crown(one)
		tell("held")
	else
		tell("claim")
	end
end

-- Crates ------------------------------------------------------------------------------------------------------------------------------------
type Crate = { model: Model, at: Vector3, gold: boolean, open: number, till: number }
local crates: { Crate } = {}
local yard = Instance.new("Folder")
yard.Name = "Crates"
yard.Parent = world
local shapes = ReplicatedStorage:FindFirstChild("Shapes")
local TURN = A(0, math.pi, 0) -- the importer turns everything half round
local count = 0
local function build(m: Model, place: CFrame, gold: boolean) -- the attribute Piece says Body, Lid, Lock or Hoard: HillClient opens it
	local ready = shapes ~= nil
	for _, piece in Data.PIECES do ready = ready and shapes:FindFirstChild((if gold then piece.gold else piece.plain)[1]) ~= nil end
	if ready then
		for _, piece in Data.PIECES do
			local own = if gold then piece.gold else piece.plain
			local p = shapes:FindFirstChild(own[1]):Clone()
			p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
			p:SetAttribute("Piece", piece.name)
			p.CFrame = place * C(piece.at) * TURN * C(own[2])
			p.CastShadow = piece.name == "Body"
			p.Parent = m
		end
		return
	end
	-- the shapes are not in the place yet: a plain box of blocks that opens just the same
	local wood, band, shine = if gold then Color3.fromRGB(156, 24, 26) else Color3.fromRGB(32, 72, 148), if gold then GOLD else Color3.fromRGB(138, 148, 178), if gold then 2 else 1
	local function as(piece: string, p: BasePart) p:SetAttribute("Piece", piece) end
	as("Body", block(m, place, V(4.2, 1.8, 3), C(0, 0.9, 0), wood, Enum.Material.WoodPlanks))
	as("Hoard", Kit.shine(block(m, place, V(3.9, 0.3, 2.7), C(0, 1.7, 0), DARK), shine))
	as("Lid", block(m, place, V(4.4, 0.6, 3.2), C(0, 2.25, 0), wood, Enum.Material.WoodPlanks))
	as("Lid", block(m, place, V(4.1, 0.6, 2.2), C(0, 2.8, 0), wood, Enum.Material.WoodPlanks))
	for i = -1, 1, 2 do
		as("Body", block(m, place, V(0.5, 1.9, 3.3), C(i * 1.4, 0.95, 0), band, Enum.Material.Metal))
		as("Lid", block(m, place, V(0.5, 1.3, 3.4), C(i * 1.4, 2.6, 0), band, Enum.Material.Metal))
	end
	as("Lock", block(m, place, V(1, 1.1, 0.4), C(0, 1.9, -1.65), PALE, Enum.Material.Metal))
end
local function room(at: Vector3): boolean -- flat dry ground, no rock, tree or wall there: nobody can open a crate that is stuck inside something
	local params = RaycastParams.new()
	local people: { Instance } = { yard }
	for _, m in workspace:GetChildren() do if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then table.insert(people, m) end end
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, people
	local below = workspace:Raycast(at + V(0, 30, 0), V(0, -60, 0), params)
	if not below or math.abs(below.Position.Y - at.Y) > 0.7 or below.Material == Enum.Material.Glass or below.Material == Enum.Material.Water then return false end
	for _, p in workspace:GetPartBoundsInBox(C(at + V(0, 4.5, 0)), V(9, 6, 9)) do
		local body = p:FindFirstAncestorOfClass("Model")
		if p.CanCollide and not (body and body:FindFirstChildOfClass("Humanoid")) then return false end
	end
	return true
end
local function spot(): Vector3?
	for _ = 1, 25 do
		local angle, far = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(Data.NEAR, Data.FAR)
		local at = V(math.sin(angle) * far, 0, math.cos(angle) * far)
		local alone = true
		for _, c in crates do if (c.at - at).Magnitude < 14 then alone = false end end
		if alone and room(at) then return at end
	end
	return nil
end
local function aloft(): Vector3? -- on one of the islands in the sky, the wind carries the heroes up there
	local pads = Island.pads()
	for _ = 1, 6 do
		local at = pads[rng:NextInteger(1, #pads)].middle
		local alone = true
		for _, c in crates do if (c.at - at).Magnitude < 14 then alone = false end end
		if alone then return at end
	end
	return nil
end
local function drop(rain: boolean?)
	if not rain then count += 1 end
	local high = not rain and count % Data.ALOFT == 0
	local at = if high then aloft() else spot()
	if not at then return end
	local gold = rain or count % Data.GOLD == 0
	local m = Instance.new("Model")
	m.Name = "Crate"
	local place = CFrame.lookAt(at, V(0, at.Y, 0)) * A(0, rng:NextNumber(-0.9, 0.9), 0) -- the lock looks more or less towards the arena, where the heroes come from
	build(m, place, gold)
	for _, p in m:GetChildren() do p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false end -- it may come down on somebody
	m:SetAttribute("Place", place)
	m:SetAttribute("Gold", gold)
	m:SetAttribute("Born", workspace:GetServerTimeNow())
	m:SetAttribute("At", at)
	if high then m:SetAttribute("High", true) end
	m.Parent = yard
	table.insert(crates, { model = m, at = at, gold = gold, open = os.clock() + Data.FALL, till = os.clock() + Data.LIFE * (if high then 1.5 else 1) })
end
local function gather()
	for i = #crates, 1, -1 do
		local c = crates[i]
		local best: Player?, far = nil, Data.REACH
		if os.clock() >= c.open then
			for _, player in Players:GetPlayers() do
				local root = bodyOf(player)
				local way = root and root.Position - c.at
				if way and math.abs(way.Y) < 7 and V(way.X, 0, way.Z).Magnitude < far then best, far = player, V(way.X, 0, way.Z).Magnitude end
			end
		end
		local sum = best and pay:Invoke(best, "crate", c.gold) -- nothing while his save is still being read
		if not sum and os.clock() < c.till then continue end
		table.remove(crates, i)
		if sum then -- the coins are his at once, whatever happens to him while the lid opens
			c.model:SetAttribute("At", nil) -- nobody has to look for it any more
			c.model:SetAttribute("Opened", workspace:GetServerTimeNow())
			remote:FireAllClients("crate", c.model, c.gold, best, sum)
			task.delay(Data.SHOW, function() c.model:Destroy() end)
		else
			c.model:Destroy()
		end
	end
end

local last, next = os.clock(), os.clock() + Data.FIRST
local wet, fallen, many = 0, 0, 0 -- the golden rain: since when, how many have come down, how many there will be
while true do
	task.wait(0.2)
	local now = os.clock()
	local dt = now - last
	last = now
	gather()
	if workspace:GetAttribute("Event") == "eclipse" then -- the giant needs the arena
		if hill.Parent == world then
			if king then crown(nil) end
			claimer, progress = nil, 0
			tell("free")
			hill.Parent = ServerStorage
		end
		next = math.max(next, now + 5)
		continue
	end
	if hill.Parent ~= world then hill.Parent = world end
	hold(dt)
	if workspace:GetAttribute("Event") == "rain" then -- only golden ones now (EventServer)
		next = math.max(next, now + 10)
		if not workspace:GetAttribute("EventLive") then
			wet, fallen, many = now, 0, Event.crates(#Players:GetPlayers())
		elseif fallen < many and now - wet >= fallen * Event.OVER / many then
			fallen += 1
			drop(true)
		end
		continue
	end
	if now >= next then
		next = now + rng:NextNumber(Data.EVERY[1], Data.EVERY[2])
		if #crates < Data.MOST and #Players:GetPlayers() > 0 then drop() end
	end
end
