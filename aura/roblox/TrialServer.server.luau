-- The trial of a newcomer (TrialData): builds his island, sends the shadows, charges the ultimate and brings him back. TycoonServer decides who gets one and goes on afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("TrialData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local Styles = require(ReplicatedStorage:WaitForChild("BaseStyles")) :: any
local Island = require(ReplicatedStorage:WaitForChild("IslandShapes")) :: any
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

local foe = ServerStorage:WaitForChild("Foe") :: BindableFunction -- CombatServer
local over = ServerStorage:WaitForChild("TrialOver") :: BindableEvent -- TycoonServer takes him home
local remote = Instance.new("RemoteEvent")
remote.Name = "Trial"
remote.Parent = ReplicatedStorage

-- The island -------------------------------------------------------------------------------------------------------------------
local function build(slot: number, kind: string): Model
	local m, o = Instance.new("Model"), Data.origin(slot)
	m.Name = "Trial" .. slot
	local land = Island.lands[kind]
	local half, floor = Data.HALF, land.floor or Enum.Material.Grass
	local function disc(x: number, z: number, wide: number, top: number, color: Color3, material: Enum.Material) -- thin enough for the canyon, and rays go through
		local p = Kit.drum(m, o, 0.1, wide, V(x, top - 0.05, z), color, material)
		p.Shape, p.CanCollide, p.CanQuery, p.CastShadow = Enum.PartType.Cylinder, false, false, false
	end
	Kit.block(m, o, V(half * 2, 16, half * 2), C(0, -8, 0), land.ground, floor)
	for i, wide in { 150, 116, 74, 36 } do -- the rock under it
		Kit.block(m, o, V(wide, 14, wide), C(0, -8 - i * 13, 0) * A(0, i * 0.5, 0), land.rock:Lerp(Color3.new(0, 0, 0), i * 0.07), Enum.Material.Slate).CanQuery = false
	end
	for i = 1, 9 do
		local a = i * 2.4
		disc(math.sin(a) * (20 + i * 5), math.cos(a) * (20 + i * 5), 16 + i % 4 * 6, 0.03 + i * 0.008, land.patch, floor)
	end
	Kit.use(Styles[kind])
	disc(0, 0, 58, 0.12, Kit.P[2], Enum.Material.Marble)
	disc(0, 0, 55, 0.14, Kit.P[5], Kit.P.fine)
	disc(0, 0, 24, 0.16, Kit.P[2], Enum.Material.Marble)
	disc(0, 0, 21.6, 0.18, Kit.P[4], Kit.P.fine)
	for i = 1, 8 do
		local way = A(0, (i - 0.5) * math.pi / 4, 0)
		local at = o * way * C(0, 0, -44)
		Kit.put(m, at, V(4.4, 1, 4.4), C(0, 0.5, 0), 4)
		Kit.put(m, at, V(2.8, 9, 2.8), C(0, 5.5, 0), 5)
		Kit.put(m, at, V(4, 0.9, 4), C(0, 10.4, 0), 4)
		Kit.jewel(Kit.float(Kit.gem(m, at, 2.2, C(0, 13.4, 0), 2), 0.8, 0.4))
		Kit.P.tree(m, o * way * A(0, 0.4, 0) * C(0, 0, -72), 1.3 + i % 3 * 0.25, if i % 2 == 0 then 1 else -1)
	end
	Kit.use(nil)
	for i = 1, 6 do -- smaller islands and clouds round it
		local a = i * 1.05 + 0.5
		Island.islet(m, o * C(math.sin(a) * (165 + i % 3 * 25), i * 13 % 40 - 6, math.cos(a) * (165 + i % 3 * 25)), 34 + i % 3 * 10)
		for _, b in { { 0, 0, 46 }, { 34, -5, 34 }, { -36, -6, 38 } } do
			Island.round(m, o * V(math.sin(a + 0.5) * 190 + b[1], b[2] - 34, math.cos(a + 0.5) * 190), b[3], Color3.new(1, 1, 1), Enum.Material.SmoothPlastic).Name = "Cloud"
		end
	end
	for i = 0, 3 do
		local wall = Kit.block(m, o, V(half * 2, 200, 4), A(0, i * math.pi / 2, 0) * C(0, 90, -Data.FENCE - 2), land.rock, Enum.Material.SmoothPlastic)
		wall.Name, wall.Transparency, wall.CastShadow, wall.CanQuery = "Edge", 1, false, false
	end
	m.Parent = workspace:FindFirstChild("Island") or workspace -- the canyon and the films of the ultimates know that folder
	return m
end

-- The course of it ---------------------------------------------------------------------------------------------------------------
type Run = { slot: number, seen: boolean, skipped: boolean }
local runs: { [Player]: Run } = {}
local function free(): number?
	local taken = {}
	for _, r in runs do taken[r.slot] = true end
	for slot = 1, Data.SLOTS do if not taken[slot] then return slot end end
	return nil
end
local function place(player: Player, slot: number)
	local character = player.Character
	if character then character:PivotTo(Data.origin(slot) * C(Data.START)) end
end

local function run(player: Player, r: Run)
	local land = build(r.slot, player:GetAttribute("Hero"))
	local origin = Data.origin(r.slot)
	local shadows: { Model } = {}
	local function send(list: { Vector3 })
		for _, at in list do table.insert(shadows, foe:Invoke({ name = "Тень", home = origin * at, color = Data.SHADOW, health = Data.HEALTH, sight = 60 })) end
	end
	local function alive(): number
		local n = 0
		for _, s in shadows do
			local humanoid = s:FindFirstChildOfClass("Humanoid")
			if s.Parent and humanoid and humanoid.Health > 0 then n += 1 end
		end
		return n
	end
	local function wait_(most: number, done: () -> boolean) -- the film of a boss does not count
		local left = most
		while left > 0 and runs[player] == r and not r.skipped and not done() do
			local dt = task.wait(0.1)
			if not player:GetAttribute("Watching") then left -= dt end
		end
	end
	place(player, r.slot)
	remote:FireClient(player, "begin")
	send(Data.FIRST)
	wait_(Data.POWERS, function() return alive() == 0 end)
	if runs[player] == r and not r.skipped then
		send(Data.CROWD)
		player:SetAttribute("Ult", Moves.ult.need)
		remote:FireClient(player, "ult")
		wait_(Data.ULT, function() return (player:GetAttribute("Ult") or 0) < Moves.ult.need end)
		if (player:GetAttribute("Ult") or 0) < Moves.ult.need then
			r.seen = false
			remote:FireClient(player, "used") -- his screen says when the film is over
			wait_(Data.AFTER, function() return r.seen end)
		end
	end
	if runs[player] == r then
		remote:FireClient(player, "over")
		task.wait(0.7) -- until his screen is dark
	end
	if runs[player] == r then
		runs[player] = nil
		over:Fire(player)
	end
	task.wait(1)
	for _, s in shadows do s:Destroy() end
	land:Destroy()
end

local go = Instance.new("BindableFunction") -- TycoonServer asks when a newcomer has picked his element. False: no island is free
go.Name = "TrialGo"
go.OnInvoke = function(player: Player): boolean
	local slot = free()
	if not slot or runs[player] or not Heroes.list[player:GetAttribute("Hero") or ""] then return false end
	local r: Run = { slot = slot, seen = false, skipped = false }
	runs[player] = r
	player:SetAttribute("Trial", slot)
	task.spawn(run, player, r)
	return true
end
go.Parent = ServerStorage

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character) -- the fire hero burns up in his own ultimate and comes back
		task.wait(0.2)
		local r = runs[player]
		if r and player.Character == character then place(player, r.slot) end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do watch(player) end
Players.PlayerRemoving:Connect(function(player) runs[player] = nil end)
remote.OnServerEvent:Connect(function(player: Player, what: any)
	local r = runs[player]
	if not r then return end
	if what == "skip" then r.skipped = true elseif what == "seen" then r.seen = true end
end)
