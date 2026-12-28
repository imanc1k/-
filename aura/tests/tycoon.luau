-- The base with the real server and client scripts in the pretend world (sim.luau): coins, everything on three storeys, heroes, settings, saves. Run from aura/:
--   lune run tests/tycoon.luau        (PLACE as in abilities.luau)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
Sim.modules()
local Data, Heroes = Sim.module("server", "TycoonData"), Sim.module("server", "HeroData")
Sim.floor = 0.5 -- the bases stand a little higher. The pretend world has only one floor: `stand` moves it to the storey

local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local function errors(allowed: string?)
	for _, e in Sim.errors do
		if allowed and string.find(e, allowed, 1, true) then continue end
		print("ERROR", e)
		fails += 1
	end
	Sim.errors = {}
end
local function told(what: string, from: number): any -- the last message of this kind since then
	for i = #Sim.sent, from, -1 do
		if Sim.sent[i][2] == "Tycoon" and Sim.sent[i][3] == what then return Sim.sent[i] end
	end
	return nil
end

-- A save from the time before the ten heroes, with a thing that no longer exists.
Sim.saves.p1 = { coins = 777, items = { "gen1", "gen2", "wave", "castle" }, time = 0 }

local player, hero, root, remote
local function join(): any
	local spawnBody
	player, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0))
	hero = spawnBody()
	player:SetAttribute("Hero", "dragon") -- his element: from here on his house stands
	root = hero:FindFirstChild("HumanoidRootPart")
	return player
end
local function index(): number return player:GetAttribute("Base") end
local function stand(spot: { number }) -- on a pad of the own base
	Sim.floor = 0.5 + Data.high(spot[3])
	root.CFrame, root.AssemblyLinearVelocity = Data.origin(index()) * CF.new(spot[1], Data.high(spot[3]) + 3, spot[2]), V3.zero
	Sim.advance(0.5)
end
local function built(): number -- the building site (camp) and the vault of the element are no purchases
	local all = workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. index()):FindFirstChild("Builds")
	return #all:GetChildren() - (if all:FindFirstChild("camp") then 1 else 0) - (if all:FindFirstChild("vault") then 1 else 0)
end
local function coins(): number return player:GetAttribute("Coins") end
local function gift(times: number) player:SetAttribute("Kills", (player:GetAttribute("Kills") or 0) + times) end

Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
join()
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "TycoonClient.client.luau")
Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 14, 0)) * CF.Angles(-0.5, 0, 0) * CF.new(0, 0, 25) end
Sim.advance(3)
remote = storage:FindFirstChild("Tycoon")
errors()

-- The old save -------------------------------------------------------------------------------------------------------
check("an old save is read", coins() == 777, coins())
check("what was built stands again, unknown things are left out", built() == 3, built())
check("its power is there", player:GetAttribute("Has_wave") == true and player:GetAttribute("Has_rain") == false)
check("income of the two sources", player:GetAttribute("Income") == 5, player:GetAttribute("Income"))
check("the save is locked by this server", Sim.saves.p1.session == "here")
check("the player stands on the own base", (root.CFrame.Position - Data.origin(index()).Position).Magnitude < 40)

-- Coins ---------------------------------------------------------------------------------------------------------------
Sim.advance(10)
local bank = player:GetAttribute("Bank")
check("the vault fills up", bank >= 55 and bank <= 80, bank)
local before = coins()
stand(Data.COLLECT)
check("coins come from the vault", coins() - before >= bank and player:GetAttribute("Bank") <= 5, coins() - before)
local n = #Sim.sent
local ultimate = Data.byId.gen4
stand(ultimate.pad)
check("a closed thing cannot be bought", coins() >= before and built() == 3)
stand(Data.byId.gen3.pad)
check("the next one can", built() == 4 and coins() < before + 200, coins())
n = #Sim.sent
stand(Data.byId.rain.pad)
local poor = told("poor", n)
check("too expensive: told how much is missing", built() == 4 and poor and poor[4] == Data.byId.rain.price - coins(), poor and poor[4])
errors()

-- Everything that can be built -------------------------------------------------------------------------------------------
player:SetAttribute("Trained", 1)
Sim.advance(0.2)
local reward = told("reward", n)
check("a dummy pays less than a player", reward and reward[4] == Data.reward(11, true) and Data.reward(11, true) < Data.reward(11), reward and reward[4])
gift(2000000)
Sim.advance(0.2)
local rich = coins()
local paid, slowest = 0, 0
for _ = 1, 12 do -- some open only after others
	for _, item in Data.ITEMS do
		local pads = workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. index()):FindFirstChild("Pads")
		if not pads:FindFirstChild(item.id) then continue end
		root.CFrame = Data.origin(index()) * CF.new(0, 3, -25) -- off the last pad: two things in the same place are two visits
		Sim.advance(0.2)
		local clock = os.clock()
		stand(item.pad)
		slowest = math.max(slowest, os.clock() - clock)
		paid += item.price
	end
end
check("all things stand", built() == #Data.ITEMS, built())
check("each was paid once", rich - coins() == paid, `{rich - coins()} of {paid}`)
local owned = {}
for _, item in Data.ITEMS do owned[item.id] = true end
check("income with everything", player:GetAttribute("Income") == Data.income(owned) and Data.income(owned) > 2000, player:GetAttribute("Income"))
local slots = 0
for _, slot in { "wave", "rain", "skill", "four", "five", "ult" } do if player:GetAttribute("Has_" .. slot) == true then slots += 1 end end
check("six powers are open", slots == 6, slots)
Sim.advance(5)
errors()

-- What the house does for its owner ------------------------------------------------------------------------------------
local humanoid = hero:FindFirstChildOfClass("Humanoid")
local function inside(): Vector3 return Data.origin(index()):PointToObjectSpace(root.CFrame.Position) end
stand({ 0, -25 })
humanoid.Health = 20
Sim.advance(0.5)
stand(Data.byId.heal.pad)
Sim.advance(2)
check("the pool does not heal right after a blow", humanoid.Health < 40, humanoid.Health)
Sim.advance(9)
check("then it does", humanoid.Health > 70, humanoid.Health)
stand({ 0, -25 })
for level = 1, 4 do
	Sim.floor = 0.5 + Data.high(level)
	root.CFrame = Data.origin(index()) * CF.new(Data.PORTAL[1], Data.high(level) + 3, Data.PORTAL[2])
	Sim.advance(0.2)
	Sim.floor = 0.5 + Data.high(level % 4 + 1)
	Sim.advance(1.5) -- longer than one look of the server: it must not take him twice
	check(`the portal of storey {level} leads one up`, math.abs(inside().Y - Data.high(level % 4 + 1) - 3) < 1.5, inside().Y)
	stand({ 0, -25 })
end
Sim.floor = 0.5 + Data.high(4)
root.CFrame = Data.origin(index()) * CF.new(0, Data.high(4) + 3, -9)
Sim.advance(0.4)
Sim.floor = 0
local peak = 0
Sim.advance(2.4, function() peak = math.max(peak, inside().Y) end)
check("the pad on the roof throws him to the arena", peak > 40 and inside().Z < -85 and math.abs(inside().X) < 4 and root:FindFirstChildOfClass("LinearVelocity") == nil, `{math.floor(peak)} high, {math.floor(-inside().Z)} far`)
local stones = 0
for _, d in workspace:GetDescendants() do if d.Name == "Stone" and d.Material == R.Enum.Material.SmoothPlastic then stones += 1 end end
check("the hall shows all ten elements", stones == 10, stones)
for _, item in Data.ITEMS do -- the pads can be reached: nothing solid stands on them (checked against the real parts)
	local spot = V3.new(item.pad[1], Data.high(item.pad[3]) + 3.2, item.pad[2])
	for _, part in workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. index()):GetDescendants() do
		if not part:IsA("BasePart") or not part.CanCollide then continue end
		local at = part.CFrame:PointToObjectSpace(Data.origin(index()) * spot)
		if math.abs(at.X) < part.Size.X / 2 and math.abs(at.Y) < part.Size.Y / 2 and math.abs(at.Z) < part.Size.Z / 2 then check(`nothing stands on the pad of {item.id}`, false, part.Parent.Name) end
	end
end
do -- the way over the stairs: whoever follows the guide gets to every storey and back
	for _, trip in { { 1, 3 }, { 3, 1 }, { 1, 2 }, { 2, 3 }, { 2, 1 }, { 1, 4 }, { 4, 1 }, { 3, 4 }, { 4, 3 } } do
		local at, steps = V3.new(-20, Data.high(trip[1]) + 3, 5), 0
		while steps < 3000 do
			local goal = Data.way(at, trip[2])
			if not goal then break end
			steps += 1
			local way = (goal - at) * V3.new(1, 0, 1)
			at += (if way.Magnitude > 0.1 then way.Unit * 0.5 else V3.zero)
			for _, s in Data.STAIRS do -- the ramp under his feet
				local foot, top = V3.new(s.foot[1], 0, s.foot[2]), V3.new(s.top[1], 0, s.top[2])
				local low = Data.high(table.find(Data.STAIRS, s))
				local t = ((at - foot) * V3.new(1, 0, 1)):Dot((top - foot).Unit) / (top - foot).Magnitude
				local off = ((at - foot) * V3.new(1, 0, 1) - (top - foot) * t).Magnitude
				if off < s.wide / 2 and t > -0.05 and t < 1.05 and math.abs(at.Y - 3 - low - t * Data.LEVEL) < 2 then at = V3.new(at.X, low + math.clamp(t, 0, 1) * Data.LEVEL + 3, at.Z) end
			end
		end
		check(`guide from storey {trip[1]} to {trip[2]}`, steps < 3000, steps)
	end
end
Sim.floor = 0.5
stand({ 0, -25 })
errors()

-- The costume ----------------------------------------------------------------------------------------------------------------
check("who buys the costume wears it", player:GetAttribute("Costume") == true)
stand(Data.byId.suit.pad)
check("the arch takes it off", player:GetAttribute("Costume") == nil and told("suit", 1)[4] == false)
Sim.advance(2)
check("once for each visit", player:GetAttribute("Costume") == nil)
stand({ 0, -25 })
stand(Data.byId.suit.pad)
check("and puts it on again", player:GetAttribute("Costume") == true)
stand({ 0, -25 })
stand(Data.byId.suit.pad) -- off: this has to be in the save
stand({ 0, -25 })
remote:FireServer("settings", { costume = true })
Sim.advance(0.3)
check("only the arch changes it", player:GetAttribute("Costume") == nil)
for _, kind in Heroes.order do
	local suit = Sim.module("server", "Costume").list[kind]
	check(`the pad names the costume of {kind}`, not suit and kind == "void" or suit and Data.name(Data.byId.suit, kind) == "Костюм: " .. suit.name)
end
errors()

-- Heroes ------------------------------------------------------------------------------------------------------------------
local cost = 0
for _, kind in Heroes.order do cost += Heroes.list[kind].price end
for _, junk in { "nobody", 5, true, {} } do remote:FireServer("hero", junk) end
remote:FireServer("hero")
remote:FireServer()
Sim.advance(0.5)
errors()
gift(200) -- some millions
Sim.advance(0.3)
rich = coins()
for _, kind in Heroes.order do
	remote:FireServer("hero", kind)
	remote:FireServer("hero", kind) -- a double click
	Sim.advance(0.3)
end
local mine = 0
for _, kind in Heroes.order do if Heroes.list[kind].price == 0 and not Heroes.list[kind].shards or player:GetAttribute("Own_" .. kind) == true then mine += 1 end end
check("all ten heroes, the thief is for shards", mine == 10, mine)
check("no hero takes coins", rich - coins() == cost, `{rich - coins()} of {cost}`)
storage:FindFirstChild("Combat"):FireServer("demon")
Sim.advance(1)
check("a hero that used to cost coins can be played", player:GetAttribute("Hero") == "demon", player:GetAttribute("Hero"))
errors()

-- Settings ------------------------------------------------------------------------------------------------------------------
remote:FireServer("settings", { quality = "LOW", shake = false, flash = true, coins = 1e9 })
remote:FireServer("settings", { quality = "best", shake = "no" })
remote:FireServer("settings", "LOW")
Sim.advance(0.5)
check("settings are kept, nonsense is not", player:GetAttribute("Set_quality") == "LOW" and player:GetAttribute("Set_shake") == false and player:GetAttribute("Set_flash") == true and player:GetAttribute("Set_coins") == nil)

-- Saving --------------------------------------------------------------------------------------------------------------------
Sim.advance(62)
local save = Sim.saves.p1
check("saved every minute", save.coins >= coins() and #save.items == #Data.ITEMS and save.session == "here", save.coins)
stand({ 0, -25 })
local all = coins() + player:GetAttribute("Bank")
Sim.leave(player)
Sim.advance(2)
save = Sim.saves.p1
check("saved when leaving, the vault too", math.abs(save.coins - all) <= Data.income(owned), `{save.coins} of {all}`)
check("the lock is open again", save.session == nil)
local taken = 0
for _, base in workspace:FindFirstChild("Tycoon"):GetChildren() do if base:GetAttribute("Owner") then taken += 1 end end
check("the base is free and empty", taken == 0)
do -- a full base from the time of the sixteen things: what holds the old things up today comes as a present
	local old = {}
	for _, id in { "gen1", "gen2", "wave", "walls", "gen3", "gate", "rain", "gen4", "towers", "skill", "boost", "four", "gen5", "five", "ult", "heart" } do old[id] = true end
	Data.whole(old)
	local n = 0
	for _ in old do n += 1 end
	check("an old full base gets the second floor as a present, nothing else", n == 17 and old.floor2, n)
end
errors()

-- Back again ----------------------------------------------------------------------------------------------------------------
join()
Sim.advance(3)
check("everything is back", coins() == save.coins and built() == #Data.ITEMS and Heroes.owns(player, "demon") and player:GetAttribute("Set_quality") == "LOW", `{coins()}, {built()} things`)
Sim.saves.p1.session, Sim.saves.p1.coins, Sim.saves.p1.time = "another server", 5, os.time()
Sim.leave(player)
Sim.advance(6)
check("a save that another server uses is not touched", Sim.saves.p1.coins == 5 and Sim.saves.p1.session == "another server")

-- A costume that was taken off stays off, one that was on stays on
Sim.saves.p1.session, Sim.saves.p1.time = nil, 0
check("the save knows that it is off", Sim.saves.p1.settings.costume == false)
join()
Sim.advance(6)
check("taken off: stays off in the next game", player:GetAttribute("Costume") == nil)
stand(Data.byId.suit.pad)
stand({ 0, -25 })
Sim.leave(player)
Sim.advance(2)
join()
Sim.advance(6)
check("put on: is on in the next game", player:GetAttribute("Costume") == true)
Sim.leave(player)
Sim.advance(2)
Sim.saves.p1.session, Sim.saves.p1.time = "another server", os.time()
errors()

-- Two servers at once ---------------------------------------------------------------------------------------------------------
n = #Sim.sent
join()
Sim.advance(6)
check("waits for the other server", player:GetAttribute("Base") == nil and told("loading", n) ~= nil)
Sim.saves.p1.session, Sim.saves.p1.coins = nil, 12345 -- the other one has let go
Sim.advance(8)
check("then takes the newest save", coins() == 12345 and player:GetAttribute("Base") ~= nil, coins())
Sim.leave(player)
Sim.advance(2)
errors()

-- Without the cloud -------------------------------------------------------------------------------------------------------------
local kept = Sim.saves.p1.coins
Sim.offline = true
n = #Sim.sent
join()
Sim.advance(45)
check("no cloud: can play, is told that nothing is saved", player:GetAttribute("Base") ~= nil and told("nosave", n) ~= nil and coins() == 0, coins())
Sim.offline = false
gift(10)
Sim.advance(65)
Sim.leave(player)
Sim.advance(2)
check("the good save is not overwritten by the empty game", Sim.saves.p1.coins == kept, Sim.saves.p1.coins)
errors("the cloud does not answer")

-- The server closes ---------------------------------------------------------------------------------------------------------------
join()
Sim.advance(2)
gift(100)
Sim.advance(0.5)
local last = coins()
for _, f in Sim.closing do Sim.task.spawn(f) end
Sim.advance(3)
check("saved when the server closes", Sim.saves.p1.coins >= last and Sim.saves.p1.session == nil, `{Sim.saves.p1.coins} of {last}`)
errors()
print(`half a second with a purchase takes at most {string.format("%.0f", slowest * 1000)} ms`)
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
