-- The base with the real server and client scripts in the pretend world (sim.luau): coins, all sixteen things, heroes, settings, saves. Run from aura/:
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
Sim.floor = 0.5 -- the bases stand a little higher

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
	root = hero:FindFirstChild("HumanoidRootPart")
	return player
end
local function index(): number return player:GetAttribute("Base") end
local function stand(spot: { number }) -- on a pad of the own base
	root.CFrame, root.AssemblyLinearVelocity = Data.origin(index()) * CF.new(spot[1], 3, spot[2]), V3.zero
	Sim.advance(0.5)
end
local function built(): number return #workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. index()):FindFirstChild("Builds"):GetChildren() end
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
check("too expensive: told how much is missing", built() == 4 and poor and poor[4] == 2000 - coins(), poor and poor[4])
errors()

-- Everything that can be built -------------------------------------------------------------------------------------------
player:SetAttribute("Trained", 1)
Sim.advance(0.2)
local reward = told("reward", n)
check("a dummy pays less than a player", reward and reward[4] == Data.reward(11, true) and Data.reward(11, true) < Data.reward(11), reward and reward[4])
gift(200000)
Sim.advance(0.2)
local rich = coins()
local paid, slowest = 0, 0
for _ = 1, 3 do -- some open only after others
	for _, item in Data.ITEMS do
		local pads = workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. index()):FindFirstChild("Pads")
		if not pads:FindFirstChild(item.id) then continue end
		local clock = os.clock()
		stand(item.pad)
		slowest = math.max(slowest, os.clock() - clock)
		paid += item.price
	end
end
check("all sixteen things stand", built() == #Data.ITEMS, built())
check("each was paid once", rich - coins() == paid, `{rich - coins()} of {paid}`)
local owned = {}
for _, item in Data.ITEMS do owned[item.id] = true end
check("income with everything", player:GetAttribute("Income") == Data.income(owned) and Data.income(owned) > 200, player:GetAttribute("Income"))
local slots = 0
for _, slot in { "wave", "rain", "skill", "four", "five", "ult" } do if player:GetAttribute("Has_" .. slot) == true then slots += 1 end end
check("six powers are open", slots == 6, slots)
Sim.advance(5)
errors()

-- Heroes ------------------------------------------------------------------------------------------------------------------
local cost = 0
for _, kind in Heroes.order do cost += Heroes.list[kind].price end
for _, junk in { "nobody", 5, true, {} } do remote:FireServer("hero", junk) end
remote:FireServer("hero")
remote:FireServer()
Sim.advance(0.5)
errors()
gift(20000) -- some millions
Sim.advance(0.3)
rich = coins()
for _, kind in Heroes.order do
	remote:FireServer("hero", kind)
	remote:FireServer("hero", kind) -- a double click
	Sim.advance(0.3)
end
local mine = 0
for _, kind in Heroes.order do if Heroes.list[kind].price == 0 or player:GetAttribute("Own_" .. kind) == true then mine += 1 end end
check("all ten heroes", mine == 10, mine)
check("each hero was paid once", rich - coins() == cost, `{rich - coins()} of {cost}`)
storage:FindFirstChild("Combat"):FireServer("demon")
Sim.advance(1)
check("the bought hero can be played", player:GetAttribute("Hero") == "demon", player:GetAttribute("Hero"))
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
check("saved every minute", save.coins >= coins() and #save.items == 16 and #save.heroes >= 7 and save.session == "here", save.coins)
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
errors()

-- Back again ----------------------------------------------------------------------------------------------------------------
join()
Sim.advance(3)
check("everything is back", coins() == save.coins and built() == 16 and player:GetAttribute("Own_demon") == true and player:GetAttribute("Set_quality") == "LOW", `{coins()}, {built()} things`)
Sim.saves.p1.session, Sim.saves.p1.coins, Sim.saves.p1.time = "another server", 5, os.time()
Sim.leave(player)
Sim.advance(6)
check("a save that another server uses is not touched", Sim.saves.p1.coins == 5 and Sim.saves.p1.session == "another server")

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
