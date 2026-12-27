-- The eclipse: the sky tears open, the map turns red and the lord of the eclipse climbs out of the arena. When he comes, whom he attacks, when he leaves. Whoever has struck him gets shards (ShardData).
-- Damage goes through CombatServer (BossStrike), so shields work against him too; everything that is seen is drawn by TitanClient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("TitanData")) :: any
local strike = ServerStorage:WaitForChild("BossStrike") :: BindableEvent
local remote = Instance.new("RemoteEvent")
remote.Name = "Titan"
remote.Parent = ReplicatedStorage
local rng = Random.new()
local FLAT = Vector3.new(1, 0, 1)
local home: Vector3 = Data.HOME
local STEP = 0.05

local shapes = ReplicatedStorage:WaitForChild("Shapes", 10)
if not shapes or not shapes:FindFirstChild("TitanTorso") then
	warn("TitanServer: the shapes of the giant are missing, there will be no eclipse")
	return
end

type Fighter = { player: Player, character: Model, root: BasePart, away: number }
type Fight = { boss: Model, humanoid: Humanoid, place: Vector3, look: Vector3, on: boolean }

local function flat(v: Vector3): Vector3 return v * FLAT end
local function fighters(from: Vector3): { Fighter } -- living players in the arena, the nearest to `from` first
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not humanoid or not root or humanoid.Health <= 0 then continue end
		if flat(root.Position - home).Magnitude > Data.FIELD or math.abs(root.Position.Y - home.Y) > 45 then continue end
		table.insert(list, { player = player, character = character, root = root, away = flat(root.Position - from).Magnitude })
	end
	table.sort(list, function(a, b) return a.away < b.away end)
	return list
end
local function floorOf(p: Vector3): Vector3 return Vector3.new(p.X, home.Y, p.Z) end
local function towards(from: Vector3, to: Vector3, otherwise: Vector3): Vector3
	local way = flat(to - from)
	return if way.Magnitude > 0.1 then way.Unit else otherwise
end
local function frame(f: Fight): CFrame return CFrame.lookAlong(f.place, f.look) end
local function show(f: Fight) f.boss:PivotTo(frame(f) * CFrame.new(0, 8, 0)) end
local function hit(f: Fight, target: Fighter, from: Vector3, index: number)
	if f.on then strike:Fire(f.boss, target.character, towards(from, target.root.Position, f.look), index) end
end
local function around(f: Fight, at: Vector3, radius: number, index: number) -- everybody who stands there is thrown away from him
	for _, t in fighters(at) do
		if t.away <= radius and t.root.Position.Y - home.Y < 26 then hit(f, t, f.place, index) end
	end
end

local ATTACKS: { [string]: (Fight, any, any) -> () } = {
	smash = function(f, a)
		task.wait(a.wind)
		around(f, f.place + f.look * a.ahead, a.radius, a.hit)
	end,
	stomp = function(f, a)
		task.wait(a.wind)
		local start, passed = os.clock(), {} :: { [Player]: boolean }
		while f.on do
			local radius = a.from + (os.clock() - start) * a.speed
			if radius > a.to then break end
			for _, t in fighters(f.place) do
				if passed[t.player] or math.abs(t.away - radius) > a.thick then continue end
				passed[t.player] = true
				if t.root.Position.Y - 3 - home.Y < a.high - 2 then hit(f, t, f.place, a.hit) end -- jumped over it otherwise
			end
			task.wait(STEP)
		end
	end,
	laser = function(f, a, more)
		task.wait(a.wind)
		local start, last = os.clock(), {} :: { [Player]: number }
		while f.on do
			local t = (os.clock() - start) / a.sweep
			if t >= 1 then break end
			local spot = Data.laserSpot(frame(f), t, more.side, more.far)
			for _, target in fighters(spot) do
				if target.away > a.width or os.clock() - (last[target.player] or 0) < 0.6 or target.root.Position.Y - home.Y > 12 then continue end
				last[target.player] = os.clock()
				hit(f, target, f.place, a.hit)
			end
			task.wait(STEP)
		end
	end,
	meteors = function(f, a)
		for round = 1, a.rounds do
			local places = {}
			for i, t in fighters(f.place) do
				if i > 6 then break end
				table.insert(places, floorOf(t.root.Position + flat(t.root.AssemblyLinearVelocity) * rng:NextNumber(0, 1)))
			end
			for _ = 1, if f.boss:GetAttribute("Rage") then 3 else 2 do -- and some at random
				local angle = rng:NextNumber(0, 2 * math.pi)
				table.insert(places, home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(10, 38))
			end
			remote:FireAllClients("mark", places, a.wind, round)
			task.delay(a.wind, function()
				local seen: { [Player]: boolean } = {}
				for _, place in places do
					for _, t in fighters(place) do
						if t.away > a.radius then break end
						if seen[t.player] then continue end
						seen[t.player] = true
						hit(f, t, place, a.hit)
					end
				end
			end)
			task.wait(a.every)
		end
	end,
	hole = function(f, a) -- the pull itself is done by every client with its own hero
		task.wait(a.wind + a.pull)
		around(f, f.place + f.look * a.ahead, a.radius, a.hit)
	end,
	thorns = function(f, a, more)
		task.wait(a.wind)
		local start, seen = os.clock(), {} :: { [Player]: boolean }
		local from = f.place
		while f.on do
			local far = Data.BODY * 0.6 + (os.clock() - start) * a.speed
			for _, t in fighters(from) do
				if seen[t.player] or t.root.Position.Y - 3 - home.Y > 7 then continue end
				for _, way in more.ways do
					local off = flat(t.root.Position - from)
					local ahead = off:Dot(way)
					if ahead > 0 and math.abs(ahead - far) < 3 and (off - way * ahead).Magnitude < a.width then
						seen[t.player] = true
						hit(f, t, from, a.hit)
						break
					end
				end
			end
			if far > a.length then break end
			task.wait(STEP)
		end
	end,
}
local PREPARE: { [string]: (Fight, any, Fighter, { Fighter }) -> any } = { -- what the clients have to know about an attack besides its name
	laser = function(_, a, target) return { side = if rng:NextNumber() < 0.5 then -1 else 1, far = math.clamp(target.away, a.near, a.range) } end,
	thorns = function(f, a, _, list)
		local ways = {}
		for i, t in list do
			if i <= a.most then table.insert(ways, towards(f.place, t.root.Position, f.look)) end
		end
		local turn = 1
		while #ways < a.most do -- alone: two more to the left and to the right
			table.insert(ways, CFrame.Angles(0, math.rad(24 * turn), 0) * ways[1])
			turn = -turn
		end
		return { ways = ways }
	end,
}

local function walk(f: Fight, time: number, angry: boolean) -- comes nearer to the closest player
	local over = os.clock() + time
	while os.clock() < over and f.humanoid.Health > 0 do
		local dt = task.wait(STEP)
		local target = fighters(f.place)[1]
		local goal = if target then target.root.Position else home
		local want = towards(f.place, goal, f.look)
		local turn = math.atan2(f.look:Cross(want).Y, f.look:Dot(want))
		local most = (if angry then 4.2 else 2.8) * dt
		f.look = CFrame.Angles(0, math.clamp(turn, -most, most), 0) * f.look
		local far = flat(goal - f.place).Magnitude
		if far > (if target then 13 else 1.5) and math.abs(turn) < 1 then
			local next = f.place + f.look * math.min((if angry then Data.FAST else Data.SPEED) * dt, far)
			local out = flat(next - home)
			f.place = home + (if out.Magnitude > Data.ROAM then out.Unit * Data.ROAM else out)
		end
		show(f)
	end
end

local function fight(f: Fight): boolean -- true: beaten, false: nobody managed it in time
	local start, lastSeen, strong, previous = os.clock(), os.clock(), 1, ""
	while f.humanoid.Health > 0 do
		local list = fighters(f.place)
		local now = os.clock()
		if now - start > Data.STAY or now - lastSeen > Data.LONELY or workspace:GetAttribute("Dismiss") then return false end
		local angry = f.humanoid.Health < f.humanoid.MaxHealth * Data.RAGE
		if #list == 0 then
			walk(f, 0.5, angry)
			continue
		end
		lastSeen = now
		if #list > strong then -- more players came: more health, the same part of it is left
			local part = f.humanoid.Health / f.humanoid.MaxHealth
			strong = #list
			f.humanoid.MaxHealth = Data.HEALTH + Data.MORE * (strong - 1)
			f.humanoid.Health = f.humanoid.MaxHealth * part
		end
		if angry and not f.boss:GetAttribute("Rage") then
			f.boss:SetAttribute("Rage", true)
			remote:FireAllClients("attack", "roar", f.place, f.look, workspace:GetServerTimeNow())
			task.wait(Data.ROAR)
			continue
		end

		local target = list[rng:NextInteger(1, math.min(#list, 3))]
		local choice = {}
		for name in ATTACKS do
			if name ~= previous and (name ~= "smash" or target.away < 27) and (name ~= "hole" or target.away > 8) then table.insert(choice, name) end
		end
		table.sort(choice)
		if target.away < 20 and previous ~= "smash" then table.insert(choice, "smash") end -- whoever is near gets the fists more often
		local name = choice[rng:NextInteger(1, #choice)]
		previous = name
		f.look = towards(f.place, target.root.Position, f.look)
		show(f)
		local a = Data.ATTACKS[name]
		local more = if PREPARE[name] then PREPARE[name](f, a, target, list) else {}
		local begin = os.clock()
		remote:FireAllClients("attack", name, f.place, f.look, workspace:GetServerTimeNow(), more)
		ATTACKS[name](f, a, more)
		local over = begin + a.time
		while os.clock() < over and f.humanoid.Health > 0 do task.wait(STEP) end
		walk(f, if angry then 0.7 else 1.7, angry)
	end
	return true
end

local function create(): Fight
	local boss = Instance.new("Model")
	boss.Name = Data.NAME
	boss:SetAttribute("Boss", true)
	boss:SetAttribute("Worth", "eclipse")
	boss:SetAttribute("Radius", Data.BODY)
	local function piece(name: string, size: Vector3, at: CFrame): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.Transparency, p.CastShadow, p.CanCollide, p.CanTouch = true, 1, false, false, false
		p.Size, p.CFrame = size, at
		p.Parent = boss
		return p
	end
	local look = Data.FACE
	local root = piece("HumanoidRootPart", Vector3.new(2, 2, 2), CFrame.lookAlong(home + Vector3.new(0, 8, 0), look))
	root.CanQuery = false
	piece("Body", Vector3.new(24, Data.BODY * 2, Data.BODY * 2), CFrame.new(home + Vector3.new(0, 12, 0)) * CFrame.Angles(0, 0, math.pi / 2)).Shape = Enum.PartType.Cylinder
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck, humanoid.BreakJointsOnDeath, humanoid.EvaluateStateMachine = false, false, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- he has his own bar on the screen
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.MaxHealth, humanoid.Health = Data.HEALTH, Data.HEALTH
	humanoid.Parent = boss
	boss.PrimaryPart = root
	boss.Parent = workspace
	return { boss = boss, humanoid = humanoid, place = home, look = look, on = true }
end

local function eclipse()
	remote:FireAllClients("soon", Data.WARNING)
	task.wait(Data.WARNING)
	if workspace:GetAttribute("Dismiss") then return end -- sent away before he was here
	workspace:SetAttribute("Cutscene", true) -- nobody can be hurt while the screens show him
	remote:FireAllClients("enter", workspace:GetServerTimeNow())
	workspace:SetAttribute("Eclipse", workspace:GetServerTimeNow() + Data.DARK) -- from this moment the sky is red, also for those who join later
	task.wait(Data.ENTER)
	workspace:SetAttribute("Cutscene", nil)
	local f = create()
	local won = fight(f)
	f.on = false
	local time = if won then Data.FALL else Data.SINK
	remote:FireAllClients("leave", won, f.place, f.look, workspace:GetServerTimeNow())
	task.wait(if won then Data.GONE else time) -- the light comes back when the eclipse has swallowed him
	workspace:SetAttribute("Eclipse", nil)
	f.boss:Destroy()
	task.wait(time)
end

local function rest(time: number) -- until it is time again, or until the owner of the game calls (AdminServer)
	local over = os.clock() + time
	while os.clock() < over and workspace:GetAttribute("Call") ~= "eclipse" do task.wait(0.5) end
end
task.spawn(function()
	while #Players:GetPlayers() == 0 do task.wait(1) end
	rest(Data.FIRST)
	while true do
		while workspace:GetAttribute("Event") do task.wait(3) end -- the dragon of the cave is busy: one thing at a time
		workspace:SetAttribute("Event", "eclipse")
		if workspace:GetAttribute("Call") == "eclipse" then workspace:SetAttribute("Call", nil) end
		eclipse()
		workspace:SetAttribute("Dismiss", nil)
		workspace:SetAttribute("Event", nil)
		rest(Data.AGAIN)
	end
end)
