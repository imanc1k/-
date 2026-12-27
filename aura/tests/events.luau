-- The events for everybody: golden rain, double coins, two teams. Real server scripts, one real client. Run from aura/:
--   lune run tests/events.luau            what each of them does        (PLACE as in abilities.luau)
--   lune run tests/events.luau bosses     more than an hour with both bosses: nothing comes together
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
Sim.modules()
local Data, Tycoon, Hill = Sim.module("server", "EventData"), Sim.module("server", "TycoonData"), Sim.module("server", "HillData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end
local function errors()
	for _, e in Sim.errors do
		print("ERROR", e)
		fails += 1
	end
	Sim.errors = {}
end
local function get(name: string): any return workspace:GetAttribute(name) end
Sim.floor = 0.5
for i = 1, 4 do Sim.saves["p" .. i] = { coins = 0, items = { "gen1", "gen2", "gen3", "gen4", "wave" }, settings = { step = 99 }, time = 0 } end
local long = process.args[1] == "bosses"
if long then Sim.step = 0.1 end
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "HillServer.server.luau")
if long then
	for _, name in { "BossCaveMesh", "ThunderDragon" } do -- how the dragon looks does not matter here
		local model = Sim.new("Model")
		model.Name = name
		Sim.new("Part").Parent = model
		model.Parent = storage
	end
	Sim.start("server", "BossServer.server.luau")
	Sim.start("server", "TitanServer.server.luau")
end
Sim.start("server", "EventServer.server.luau")
local function join(id: number, kind: string): (any, any)
	local player, spawnBody = Sim.join("P" .. id, CF.new(id * 6, 3.5, 60), nil, id)
	local body = spawnBody()
	Sim.advance(1)
	storage:FindFirstChild("Combat").OnServerEvent:Fire(player, kind)
	Sim.advance(1)
	return player, body
end
local a, bodyA = join(1, "dragon")
local world = workspace:FindFirstChild("Tycoon")

if long then
	local b = join(2, "ice")
	local was: string?, since, list, clash, counts, starts = nil, 0, {}, 0, {}, {}
	for _ = 1, 4400 * 2 do
		Sim.advance(0.5)
		local kind = get("Event")
		if Data.list[kind or ""] and (get("Cutscene") or get("BossState")) then clash += 1 end
		if kind == was then continue end
		if was then table.insert(list, `{was} {since // 1}-{Sim.now // 1}`) end
		was, since = kind, Sim.now
		if kind then counts[kind] = (counts[kind] or 0) + 1 end
		if Data.list[kind or ""] then table.insert(starts, Sim.now) end
	end
	print(table.concat(list, ", "))
	check("no boss while an event is on", clash == 0, clash)
	for _, kind in { "dragon", "eclipse", "rain", "double", "teams" } do check(`{kind} comes`, (counts[kind] or 0) >= 1, counts[kind]) end
	local most, least = 0, 1e9
	for i = 2, #starts do
		most, least = math.max(most, starts[i] - starts[i - 1]), math.min(least, starts[i] - starts[i - 1])
	end
	check("one about every twelve minutes", least > 300 and most < 1300, `{least // 1} to {most // 1} s`)
	errors()
	print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
	return
end

Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "HillClient.client.luau")
Sim.start("client", "EventClient.client.luau")
Sim.look = function() return CF.lookAt(V3.new(0, 20, 40), V3.new(0, 3, 0)) end
Sim.advance(1)
errors()
local hud = a:FindFirstChild("PlayerGui"):FindFirstChild("EventHud")
local pill = hud:FindFirstChild("Capsule")
local function rootOf(body: any): any return body:FindFirstChild("HumanoidRootPart") end
local function put(body: any, at: any)
	rootOf(body).AssemblyLinearVelocity = V3.zero
	body:PivotTo(CF.new(at))
	body:FindFirstChildOfClass("Humanoid").Health = 100
end
local function stage(name: string): number
	local n = 0
	for _, p in workspace:FindFirstChild("EventStage"):GetChildren() do if p.Name == name then n += 1 end end
	return n
end
local function call(kind: string)
	workspace:SetAttribute("Call", kind)
	Sim.advance(1)
end
local function over() -- sent away, and everything is as before
	workspace:SetAttribute("Dismiss", true)
	Sim.advance(Data.AFTER + 1.5)
	check("over: nothing is left", get("Event") == nil and get("EventLive") == nil and get("Dismiss") == nil and get("ScoreRed") == nil and a:GetAttribute("EventSide") == nil and not pill.Visible and #workspace:FindFirstChild("EventStage"):GetChildren() == 0, #workspace:FindFirstChild("EventStage"):GetChildren())
	errors()
end
local AWAY = V3.new(0, 3.5, 200)
put(bodyA, AWAY)

-- The golden rain
local yard = world:FindFirstChild("Crates")
Sim.advance(20)
call("rain")
check("it is announced", get("Event") == "rain" and not get("EventLive") and pill.Visible and hud:FindFirstChild("Card").Visible and get("Call") == nil)
local count, known, plain = 0, {}, 0
yard.ChildAdded:Connect(function(m) count += 1 if not m:GetAttribute("Gold") then plain += 1 end end)
Sim.advance(Data.WARNING)
check("then it begins", get("EventLive") == true and stage("SkyCoin") > 10, stage("SkyCoin"))
Sim.advance(Data.OVER + 5)
check("so many golden crates fall, nothing else", count == Data.crates(1) and plain == 0, `{count}, {plain} plain`)
over()

-- Double coins
local income = a:GetAttribute("Income")
local function bank(time: number): number
	local before = a:GetAttribute("Bank")
	Sim.advance(time)
	return a:GetAttribute("Bank") - before
end
local usual = bank(20)
call("double")
Sim.advance(Data.WARNING + 1)
local more = bank(20)
check("the base brings twice as much", math.abs(more / usual - 2) < 0.12, `{usual} and {more} in 20 s`)
check("great coins: over the arena and before the only base", stage("GreatCoin") == 6, stage("GreatCoin"))
local crate
for _, m in yard:GetChildren() do if m:GetAttribute("At") then crate = m end end
local before, gold = a:GetAttribute("Coins"), crate:GetAttribute("Gold")
put(bodyA, crate:GetAttribute("At") + V3.new(2, 3.5, 0))
Sim.advance(0.5)
check("a crate as well", a:GetAttribute("Coins") - before == 2 * Hill.crate(income, gold), a:GetAttribute("Coins") - before)
check("what is shown as income stays the same", a:GetAttribute("Income") == income)
put(bodyA, AWAY)
over()
check("afterwards the base brings what it did", math.abs(bank(20) / usual - 1) < 0.1)

-- The two teams
call("teams")
Sim.advance(Data.WARNING + 2)
check("alone there is no fight of teams", get("EventLive") == nil and get("Event") == nil)
local b, bodyB = join(2, "ice")
local c, bodyC = join(3, "atom")
c:SetAttribute("Trial", 1)
call("teams")
Sim.advance(Data.WARNING + 1)
check("two teams, without the one in his first fight", a:GetAttribute("EventSide") and b:GetAttribute("EventSide") and a:GetAttribute("EventSide") ~= b:GetAttribute("EventSide") and not c:GetAttribute("EventSide"), `{a:GetAttribute("EventSide")} {b:GetAttribute("EventSide")}`)
c:SetAttribute("Trial", nil)
Sim.advance(1.5)
check("afterwards he joins in", c:GetAttribute("EventSide") ~= nil)
-- c with a against b
a:SetAttribute("EventSide", "Red") b:SetAttribute("EventSide", "Blue") c:SetAttribute("EventSide", "Red")
Sim.advance(1.1)
check("rings for all, stones over the others", stage("SideRing") == 3 and stage("SideGem") == 2, `{stage("SideRing")} {stage("SideGem")}`)
local function strike(from: any, body: any, target: any, what: string?)
	local p = rootOf(target).CFrame.Position
	body:PivotTo(CF.lookAt(p + V3.new(4, 0, 0), p))
	storage:FindFirstChild("Combat").OnServerEvent:Fire(from, what or "hit")
	Sim.advance(if what then 3 else 0.6)
end
local health = bodyC:FindFirstChildOfClass("Humanoid")
put(bodyC, AWAY + V3.new(40, 0, 0))
strike(a, bodyA, bodyC)
strike(a, bodyA, bodyC, "wave")
check("nobody hurts his own team", health.Health == 100, health.Health)
put(bodyB, V3.new(60, 3.5, 60)) -- far from every base
Sim.advance(2)
strike(a, bodyA, bodyB)
check("but the others", bodyB:FindFirstChildOfClass("Humanoid").Health < 100)
bodyB:FindFirstChildOfClass("Humanoid").Health = 1
local red = get("ScoreRed")
strike(a, bodyA, bodyB)
Sim.advance(1.2)
check("a victory brings points", get("ScoreRed") - red == Data.BEAT, get("ScoreRed"))
put(bodyA, V3.new(3, 3.5, 0))
put(bodyC, V3.new(-3, 3.5, 0))
Sim.advance(4)
local hill = world:FindFirstChild("Hill")
check("together on the hill is no dispute", hill:GetAttribute("State") == "held" and hill:GetAttribute("King") ~= nil, hill:GetAttribute("State"))
red = get("ScoreRed")
Sim.advance(10)
check("the hill brings points", math.abs(get("ScoreRed") - red - 10 * Data.HOLD) <= 1, get("ScoreRed") - red)
local coinsA, coinsB = a:GetAttribute("Coins"), b:GetAttribute("Coins")
put(bodyA, AWAY)
put(bodyC, AWAY + V3.new(40, 0, 0))
Sim.advance(9)
coinsA, coinsB = a:GetAttribute("Coins"), b:GetAttribute("Coins")
for _ = 1, 200 do
	if get("EventOver") then break end
	Sim.advance(1)
end
Sim.advance(0.3)
check("the winner is paid, who has not fought is not", a:GetAttribute("Coins") - coinsA == Data.prize(income, "win") and b:GetAttribute("Coins") == coinsB, `{a:GetAttribute("Coins") - coinsA} of {Data.prize(income, "win")}`)
check("the result is shown, the capsule is gone", hud:FindFirstChild("Card").Visible and not pill.Visible)
over()
strike(a, bodyA, bodyC)
check("afterwards everybody is an enemy again", health.Health < 100, health.Health)

-- In the first fight of a newcomer nothing of it is shown
call("rain")
Sim.advance(2)
a:SetAttribute("Trial", 1)
Sim.advance(0.5)
check("nothing on the screen of a newcomer", not pill.Visible)
a:SetAttribute("Trial", nil)
Sim.advance(0.5)
check("later it is", pill.Visible)
over()
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
