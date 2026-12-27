-- The hill in the middle of the arena and the crates from the sky. TycoonServer pays (TycoonPay), HillClient shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("HillData")) :: any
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
	glow(float(block(hill, o, Vector3.one * 1.3, at * C(0, 7.4, 0) * Kit.DIAMOND, DARK), 1.2, 0.3), 2).Name = "Ring"
end)
local MIDDLE = 15 -- height of the crown: a hero below it never touches it with his effects
Kit.each(10, function(way: CFrame, i: number)
	local at = C(0, MIDDLE, 0) * way
	for _, p in {
		block(hill, o, V(1.75, 1, 0.5), at * C(0, 0, 2.6), GOLD, Enum.Material.Metal),
		block(hill, o, V(0.9, if i % 2 == 0 then 2.4 else 1.5, 0.4), at * C(0, if i % 2 == 0 then 1.4 else 1, 2.6), GOLD, Enum.Material.Metal),
		glow(block(hill, o, Vector3.one * (if i % 2 == 0 then 0.8 else 0.55), at * C(0, if i % 2 == 0 then 3 else 2.1, 2.6) * Kit.DIAMOND, DARK), 2),
	} do
		Kit.around(p, V(0, MIDDLE, 0), 0.6)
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
local count = 0
local function drop()
	count += 1
	local gold = count % Data.GOLD == 0
	local angle, far = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(Data.NEAR, Data.FAR)
	local at = V(math.sin(angle) * far, 0, math.cos(angle) * far)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local place = C(at) * A(0, rng:NextNumber(0, 6), 0)
	local wood, band, shine = if gold then GOLD else Color3.fromRGB(122, 74, 40), if gold then Color3.fromRGB(150, 60, 170) else Color3.fromRGB(70, 74, 92), if gold then 2 else 1
	local skin = if gold then Enum.Material.Metal else Enum.Material.WoodPlanks
	block(m, place, V(4.2, 2.2, 3), C(0, 1.1, 0), wood, skin)
	Kit.shine(block(m, place, V(4.05, 0.3, 2.85), C(0, 2.3, 0), DARK), shine) -- light from the gap under the lid
	block(m, place, V(4.4, 0.6, 3.2), C(0, 2.75, 0), wood, skin)
	block(m, place, V(4.1, 0.6, 2.2), C(0, 3.3, 0), wood, skin)
	for i = -1, 1, 2 do
		block(m, place, V(0.5, 2.5, 3.3), C(i * 1.4, 1.25, 0), band, Enum.Material.Metal)
		block(m, place, V(0.5, 1.3, 3.4), C(i * 1.4, 3.1, 0), band, Enum.Material.Metal)
	end
	block(m, place, V(1, 1.1, 0.4), C(0, 2.2, -1.65), PALE, Enum.Material.Metal)
	for _, p in m:GetChildren() do p.CanCollide, p.CanQuery = false, false end -- it may come down on somebody
	m:SetAttribute("Gold", gold)
	m:SetAttribute("Born", workspace:GetServerTimeNow())
	m:SetAttribute("At", at)
	m.Parent = yard
	table.insert(crates, { model = m, at = at, gold = gold, open = os.clock() + Data.FALL, till = os.clock() + Data.LIFE })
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
		c.model:Destroy()
		if sum then remote:FireAllClients("crate", c.at, c.gold, best, sum) end
	end
end

local last, next = os.clock(), os.clock() + Data.FIRST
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
	if now >= next then
		next = now + rng:NextNumber(Data.EVERY[1], Data.EVERY[2])
		if #crates < Data.MOST and #Players:GetPlayers() > 0 then drop() end
	end
end
