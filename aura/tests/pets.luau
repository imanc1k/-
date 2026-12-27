-- The pets with the real scripts: eggs, prices, bonus, save, and how they follow their hero. Run from aura/:   lune run tests/pets.luau
local R = require("@lune/roblox")
local fs = require("@lune/fs")
local Sim = require("./sim")
local storage = Sim.game:GetService("ReplicatedStorage")
Sim.modules()
Sim.floor = 0.5
local Pets, Data = Sim.module("server", "PetData"), Sim.module("server", "TycoonData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local shapes = Sim.new("Folder")
shapes.Name = "Shapes"
shapes.Parent = storage
local glb = fs.readFile("models/pets.glb")
for kind, pieces in Pets.PIECES do
	for piece in pieces do
		local name = `Pet{string.upper(string.sub(kind, 1, 1))}{string.sub(kind, 2)}{piece}`
		if not string.find(glb, `"{name}"`, 1, true) then check(name .. " is in pets.glb", false) end
		local m = Sim.new("MeshPart")
		m.Name = name
		m.Parent = shapes
	end
end
for _, name in { "IceLance", "DragonHead", "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do -- what the heroes wait for
	local m = Sim.new("MeshPart")
	m.Name = name
	m.Parent = storage
end
check("ten pets, one for each element (the thief has none)", #Pets.ORDER == 10)
for i, kind in Sim.module("server", "HeroData").order do if i <= 10 and not (Pets.list[kind] and Pets.PIECES[kind]) then check("a pet for " .. kind, false) end end
local all = {}
for _, kind in Pets.ORDER do all[kind] = Pets.TOP end
check("an egg is empty when everybody is at the top", #Pets.inside("coin", all) == 0 and #Pets.inside("shard", all) == 0)
check("written and read", Pets.read(Pets.write({ ice = 2, demon = 5 })).demon == 5 and next(Pets.read("nobody:3")) == nil and next(Pets.read(nil)) == nil)
local sum, have = 0, {}
for _ = 1, 30 do
	sum += Pets.price("coin", have)
	local kind = Pets.inside("coin", have)[1]
	have[kind] = (have[kind] or 0) + 1
end
check("all coin eggs together", sum > 2e6 and sum < 8e6, Data.text(sum))
check("bonus from 5 to 15", Pets.bonus("ice", 1) == 5 and Pets.bonus("demon", 5) == 15 and Pets.bonus(nil, nil) == 0)

Sim.saves.p1 = { coins = 20000, items = { "gen1", "gen2" }, shards = 60, time = 0, settings = { step = 99 } } -- a save from before there were pets
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
Sim.look = function()
	local root = Sim.player and Sim.player.Character and Sim.player.Character:FindFirstChild("HumanoidRootPart")
	return R.CFrame.new((if root then root.Position else R.Vector3.zero) + R.Vector3.new(0, 5, 14))
end
local remote = storage:FindFirstChild("Tycoon")
local player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
local hero = body()
player:SetAttribute("Hero", "dragon")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "PetClient.client.luau")
Sim.start("client", "PetMenu.client.luau")
Sim.advance(3)
local income, coins = player:GetAttribute("Income"), player:GetAttribute("Coins")
check("an old save has no pets and keeps its coins", player:GetAttribute("Pets") == "" and coins >= 20000, coins)
local function ask(...) remote:FireServer(...) Sim.advance(0.3) end
ask("egg", "coin")
local kind = player:GetAttribute("Pet")
check("an egg for coins", kind ~= nil and Pets.list[kind].egg == "coin" and player:GetAttribute("Coins") <= coins - 4900, kind)
check("he brings more coins", math.abs(player:GetAttribute("Income") - income * 1.05) < 1e-6, player:GetAttribute("Income"))
Sim.advance(1)
check("he is in the save", Sim.saves.p1.pets[kind] == 1 and Sim.saves.p1.pet == kind)
local menu = player:FindFirstChild("PlayerGui"):FindFirstChild("PetMenu")
check("the egg opens on the screen", menu.Enabled and menu:FindFirstChild("Hatch").Visible)
Sim.advance(3)
menu:FindFirstChild("Hatch").Activated:Fire()
check("and goes away", not menu:FindFirstChild("Hatch").Visible)
ask("egg", "shard")
check("an egg for shards", player:GetAttribute("Shards") == 10 and #string.split(player:GetAttribute("Pets"), ",") == 2, player:GetAttribute("Pets"))
ask("egg", "shard")
check("no second one without shards", player:GetAttribute("Shards") == 10 and #string.split(player:GetAttribute("Pets"), ",") == 2)
for _, wrong in { "gold", 7, {}, false } do ask("egg", wrong) ask("pet", wrong) end
ask("egg")
ask("pet", "nobody")
check("nonsense changes nothing", player:GetAttribute("Pet") == kind and #string.split(player:GetAttribute("Pets"), ",") == 2)
player:SetAttribute("Entering", nil) -- the entrance is over (EntryClient)
local yard = Sim.workspace:FindFirstChild("Pets")
player:SetAttribute("Menu", nil)
Sim.advance(1)
local model = yard:FindFirstChild("Pet")
local root = hero:FindFirstChild("HumanoidRootPart")
local function away() return (model.PrimaryPart.Position - root.Position).Magnitude end
check("one pet beside him", model ~= nil and #yard:GetChildren() == 1 and away() < 7, model and away())
local most, still = 0, 0
for i = 1, 60 do -- he runs
	root.CFrame += R.Vector3.new(0, 0, -16 / 20)
	Sim.advance(0.05)
	most = math.max(most, away())
end
check("it keeps up", most < 14, most)
Sim.advance(2)
still = away()
check("and stands beside him again", still < 7, still)
check("its feet are on the floor or it flies", model.PrimaryPart.Position.Y > 0.5 and model.PrimaryPart.Position.Y < 5, model.PrimaryPart.Position.Y)
ask("pet", kind)
check("sent home", player:GetAttribute("Pet") == nil and #yard:GetChildren() == 0 and math.abs(player:GetAttribute("Income") - income) < 1e-6)
ask("pet", kind)
check("taken along again", player:GetAttribute("Pet") == kind)
local nest = Sim.game:GetService("ServerStorage"):FindFirstChild("TycoonEgg")
check("a present", nest:Invoke(player, "shard") ~= nil and player:GetAttribute("Shards") == 10)
local pets = player:GetAttribute("Pets")
Sim.leave(player)
Sim.advance(3)
check("somebody who has left", nest:Invoke(player, "coin") == nil and #yard:GetChildren() == 0)
Sim.saves.p1.pets.rubbish, Sim.saves.p1.pets.wind = 3, 99
player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
Sim.advance(3)
check("everything is there after coming back", player:GetAttribute("Pet") == kind and Pets.read(player:GetAttribute("Pets")).wind == Pets.TOP, `{pets} -> {player:GetAttribute("Pets")}`)
for _, e in Sim.errors do
	print("ERROR", e)
	fails += 1
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
