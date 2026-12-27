-- The thunder dragon in its cave: when it comes, whom it attacks, when it leaves. Whoever has struck it gets shards (ShardData).
-- Damage goes through CombatServer (BossStrike), so shields work against it too; everything that is seen is drawn by BossClient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("BossData")) :: any
local strike = ServerStorage:WaitForChild("BossStrike") :: BindableEvent
local remote = Instance.new("RemoteEvent")
remote.Name = "Boss"
remote.Parent = ReplicatedStorage
local rng = Random.new()
local FLAT = Vector3.new(1, 0, 1)
local center: Vector3 = Data.CAVE.Position

-- Cave: the look is a mesh, here are the solid walls and the road. -----------------------------------
local cave = Instance.new("Folder")
cave.Name = "BossCave"
cave.Parent = workspace
local function solid(size: Vector3, at: CFrame, seen: Color3?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame = size, at
	p.Transparency = if seen then 0 else 1
	p.Material = Enum.Material.Slate
	if seen then p.Color = seen end
	p.CastShadow = seen ~= nil
	p.Parent = cave
	return p
end
local SIDES = 24
for i = 0, SIDES - 1 do -- the gap in the ring is the entrance, towards the arena
	local angle = i / SIDES * 2 * math.pi
	if math.min(angle, 2 * math.pi - angle) < math.rad(16) then continue end
	solid(Vector3.new(2 * math.pi * (Data.RADIUS + 4) / SIDES + 1.5, 26, 4), Data.CAVE * CFrame.Angles(0, angle, 0) * CFrame.new(0, 13, -(Data.RADIUS + 4)))
end
local roadFrom, roadTo = center.Z + Data.RADIUS - 2, -44
solid(Vector3.new(12, 0.14, roadTo - roadFrom), CFrame.new(center.X, 0.01, (roadFrom + roadTo) / 2), Color3.fromRGB(54, 58, 76)).CanCollide = false

-- The meshes come from Blender (aura/src/boss_*.py) and lie in ReplicatedStorage. Without them the dragon would be invisible, so it stays at home.
local look = ReplicatedStorage:WaitForChild("BossCaveMesh", 10)
if not look or not ReplicatedStorage:WaitForChild("ThunderDragon", 10) then
	warn("BossServer: ThunderDragon or BossCaveMesh is missing, the boss is off")
	return
end
local shape = look:Clone() :: Model
for _, p in shape:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local crystal = string.find(p.Name, "Crystal") ~= nil
	p.Material = if crystal then Enum.Material.Neon else Enum.Material.Slate
	p.Color = if p.Name == "CrystalBlue" then Color3.fromRGB(30, 105, 190) elseif crystal then Color3.fromRGB(78, 42, 180) else Color3.fromRGB(58, 56, 78)
end
shape:PivotTo(Data.CAVE)
shape.Parent = cave
local ground = solid(Vector3.new(0.12, 2 * Data.RADIUS + 6, 2 * Data.RADIUS + 6), CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(46, 45, 62))
ground.Shape, ground.CanCollide = Enum.PartType.Cylinder, false
local pool = solid(Vector3.new(0.3, 24, 24), CFrame.new(center + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(24, 104, 176)) -- it climbs out of this
pool.Shape, pool.Material, pool.CanCollide = Enum.PartType.Cylinder, Enum.Material.Neon, false
for i = 1, 6 do
	local angle = i / 6 * 2 * math.pi + 0.5
	local lamp = solid(Vector3.one, Data.CAVE * CFrame.Angles(0, angle, 0) * CFrame.new(0, 7, -34))
	lamp.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = if i % 2 == 0 then Color3.fromRGB(90, 160, 255) else Color3.fromRGB(150, 100, 255), 34, 0.8
	light.Parent = lamp
end

type Fighter = { player: Player, character: Model, root: BasePart, humanoid: Humanoid, away: number }
local function fighters(range: number): { Fighter } -- living players around the dragon, the nearest first
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not humanoid or not root or humanoid.Health <= 0 then continue end
		local away = ((root.Position - center) * FLAT).Magnitude
		if away <= range and math.abs(root.Position.Y - center.Y) < 40 then table.insert(list, { player = player, character = character, root = root, humanoid = humanoid, away = away }) end
	end
	table.sort(list, function(a, b) return a.away < b.away end)
	return list
end
local function floorOf(p: Vector3): Vector3 return Vector3.new(p.X, center.Y, p.Z) end
local function outwards(p: Vector3, from: Vector3): Vector3
	local way = (p - from) * FLAT
	return if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis
end
local function yawTo(p: Vector3): number -- 0 = towards the arena
	local at = Data.CAVE:PointToObjectSpace(p)
	return math.deg(math.atan2(-at.X, -at.Z))
end
local function direction(yaw: number): Vector3 return (Data.CAVE * CFrame.Angles(0, math.rad(yaw), 0)).LookVector end

local function create(): (Model, Humanoid)
	local boss = Instance.new("Model")
	boss.Name = "Грозовой дракон"
	boss:SetAttribute("Boss", true)
	boss:SetAttribute("Worth", "dragon")
	boss:SetAttribute("Radius", Data.BODY)
	local function piece(name: string, size: Vector3, at: CFrame): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.Transparency, p.CastShadow = true, 1, false
		p.Size, p.CFrame = size, at
		p.Parent = boss
		return p
	end
	local root = piece("HumanoidRootPart", Vector3.new(2, 2, 2), Data.CAVE * CFrame.new(0, 8, 0))
	root.CanCollide, root.CanQuery = false, false
	piece("Body", Vector3.new(18, Data.BODY * 2, Data.BODY * 2), Data.CAVE * CFrame.new(0, 9, 0) * CFrame.Angles(0, 0, math.pi / 2)).Shape = Enum.PartType.Cylinder
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck, humanoid.BreakJointsOnDeath, humanoid.EvaluateStateMachine = false, false, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- it has its own bar on the screen
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.MaxHealth, humanoid.Health = Data.HEALTH, Data.HEALTH
	humanoid.Parent = boss
	boss.PrimaryPart = root
	return boss, humanoid
end

type Fight = { boss: Model, humanoid: Humanoid, yaw: number, on: boolean }
local function hit(f: Fight, target: Fighter, way: Vector3, index: number)
	if f.on then strike:Fire(f.boss, target.character, way, index) end
end

local ATTACKS: { [string]: (Fight, any, { Fighter }) -> () } = {
	bolts = function(f, a, _)
		for _ = 1, a.rounds do
			local places = {}
			for i, t in fighters(Data.RADIUS + 6) do
				if i > 6 then break end
				table.insert(places, floorOf(t.root.Position + t.root.AssemblyLinearVelocity * FLAT * rng:NextNumber(0, 1.1)))
			end
			local lone = rng:NextNumber(0, 2 * math.pi) -- one more at random
			table.insert(places, center + Vector3.new(math.cos(lone), 0, math.sin(lone)) * rng:NextNumber(18, Data.RADIUS - 6))
			remote:FireAllClients("mark", places, a.wind)
			task.delay(a.wind, function()
				local seen: { [Player]: boolean } = {}
				for _, place in places do
					for _, t in fighters(Data.RADIUS + 12) do
						if seen[t.player] or ((t.root.Position - place) * FLAT).Magnitude > a.radius then continue end
						seen[t.player] = true
						hit(f, t, outwards(t.root.Position, place), a.hit)
					end
				end
			end)
			task.wait(a.every)
		end
	end,
	slam = function(f, a, _)
		local place = center + direction(f.yaw) * a.ahead
		task.wait(a.wind)
		for _, t in fighters(Data.RADIUS) do
			if ((t.root.Position - place) * FLAT).Magnitude <= a.radius then hit(f, t, outwards(t.root.Position, center), a.hit) end
		end
	end,
	breath = function(f, a, _)
		task.wait(a.wind)
		local start = os.clock()
		local last: { [Player]: number } = {}
		while f.on do
			local t = (os.clock() - start) / a.sweep
			if t >= 1 then break end
			local yaw = f.yaw + Data.breathAngle(t, f.boss:GetAttribute("Side") or 1)
			for _, target in fighters(a.range) do
				local off = math.abs((yawTo(target.root.Position) - yaw + 180) % 360 - 180)
				if off > a.width or os.clock() - (last[target.player] or 0) < 0.6 then continue end
				last[target.player] = os.clock()
				hit(f, target, outwards(target.root.Position, center), a.hit)
			end
			task.wait(0.1)
		end
	end,
	ring = function(f, a, _)
		task.wait(a.wind)
		local start = os.clock()
		local passed: { [Player]: boolean } = {}
		while f.on do
			local radius = a.from + (os.clock() - start) * a.speed
			if radius > a.to then break end
			for _, t in fighters(a.to + 2) do
				if passed[t.player] or math.abs(t.away - radius) > a.thick then continue end
				passed[t.player] = true
				local feet = t.root.Position.Y - 3
				if feet - center.Y < a.high - 2 then hit(f, t, outwards(t.root.Position, center), a.hit) end -- jumped over it otherwise
			end
			task.wait(0.05)
		end
	end,
}

local function fight(f: Fight): boolean -- true: beaten, false: nobody managed it in time
	local start, lastSeen, strong = os.clock(), os.clock(), 1
	local previous = ""
	while f.humanoid.Health > 0 do
		task.wait(0.1)
		local near = fighters(Data.RADIUS + 4)
		local now = os.clock()
		if now - start > Data.STAY and #near == 0 or now - start > Data.STAY * 2 or workspace:GetAttribute("Dismiss") then return false end
		if #near == 0 then
			if now - lastSeen > 20 and strong > 0 then -- left alone: it heals
				strong = 1
				f.humanoid.MaxHealth = Data.HEALTH
				f.humanoid.Health = Data.HEALTH
				lastSeen = now
			end
			continue
		end
		lastSeen = now
		if #near > strong then -- more players came: more health, the same part of it is left
			local part = f.humanoid.Health / f.humanoid.MaxHealth
			strong = #near
			f.humanoid.MaxHealth = Data.HEALTH + Data.MORE * (strong - 1)
			f.humanoid.Health = f.humanoid.MaxHealth * part
		end
		local angry = f.humanoid.Health < f.humanoid.MaxHealth * Data.RAGE
		if angry ~= (f.boss:GetAttribute("Rage") == true) then f.boss:SetAttribute("Rage", angry) end

		local target = near[rng:NextInteger(1, math.min(#near, 3))]
		f.yaw = yawTo(target.root.Position)
		local choice = {}
		for name in ATTACKS do
			if name ~= previous and (name ~= "slam" or target.away < 32) then table.insert(choice, name) end
		end
		table.sort(choice)
		local name = choice[rng:NextInteger(1, #choice)]
		previous = name
		local a = Data.ATTACKS[name]
		f.boss:SetAttribute("Side", if rng:NextNumber() < 0.5 then -1 else 1)
		remote:FireAllClients("attack", name, f.yaw, workspace:GetServerTimeNow(), f.boss:GetAttribute("Side"))
		local begin = os.clock()
		ATTACKS[name](f, a, near)
		local rest = a.time + (if angry then 0.35 else 1.1) - (os.clock() - begin)
		local wake = os.clock() + rest
		while os.clock() < wake and f.humanoid.Health > 0 do task.wait(0.1) end
	end
	return true
end

local function visit()
	remote:FireAllClients("soon", Data.WARNING)
	task.wait(Data.WARNING)
	if workspace:GetAttribute("Dismiss") then return end -- sent away before it was here
	for _, player in Players:GetPlayers() do -- the cave may be too far away to be loaded
		task.spawn(function() pcall(function() player:RequestStreamAroundAsync(center, 4) end) end)
	end
	task.wait(1)
	workspace:SetAttribute("Cutscene", true) -- nobody can be hurt while the screens show the dragon
	workspace:SetAttribute("BossState", "enter")
	remote:FireAllClients("enter", workspace:GetServerTimeNow())
	task.wait(Data.ENTER)
	workspace:SetAttribute("Cutscene", nil)
	local boss, humanoid = create()
	boss.Parent = workspace
	workspace:SetAttribute("BossState", "fight")
	local f: Fight = { boss = boss, humanoid = humanoid, yaw = 0, on = true }
	local won = fight(f)
	f.on = false
	workspace:SetAttribute("BossState", "leave")
	remote:FireAllClients("leave", won, workspace:GetServerTimeNow())
	task.wait(Data.LEAVE)
	boss:Destroy()
	workspace:SetAttribute("BossState", nil)
end

local function rest(time: number) -- until it is time again, or until the owner of the game calls (AdminServer)
	local over = os.clock() + time
	while os.clock() < over and workspace:GetAttribute("Call") ~= "dragon" do task.wait(0.5) end
end
task.spawn(function()
	while #Players:GetPlayers() == 0 do task.wait(1) end
	rest(Data.FIRST)
	while true do
		while workspace:GetAttribute("Event") do task.wait(2) end -- the eclipse first: one thing at a time
		workspace:SetAttribute("Event", "dragon")
		if workspace:GetAttribute("Call") == "dragon" then workspace:SetAttribute("Call", nil) end
		visit()
		workspace:SetAttribute("Dismiss", nil)
		workspace:SetAttribute("Event", nil)
		rest(Data.AGAIN)
	end
end)
