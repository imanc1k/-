-- Rebirth with the real scripts: the altar, what goes and what stays, the save, the three gifts and their button. Run from aura/:
--   lune run tests/rebirth.luau        (PLACE as in abilities.luau)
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
local Data, Rebirth = Sim.module("server", "TycoonData"), Sim.module("server", "RebirthData")
Sim.floor = 0.5
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end

-- The rules
check("the income grows by a half each time, ten times", Rebirth.times(0) == 1 and Rebirth.times(1) == 1.5 and Rebirth.times(10) == 6 and Rebirth.times(99) == 6)
check("no gift before the first time", Rebirth.gift(0, 1) == nil and Rebirth.gift(nil, nil) == nil)
check("only a gift he has", Rebirth.gift(1, 3) == 1 and Rebirth.gift(3, 2) == 2 and Rebirth.gift(9, nil) == 3 and Rebirth.gift(3, 0 / 0) == 3 and Rebirth.gift(3, "2") == 3)

local all, missing = {}, {}
for _, item in Data.ITEMS do
	table.insert(all, item.id)
	if item.id ~= "core" then table.insert(missing, item.id) end
end
Sim.saves.p1 = { coins = 260000, items = missing, time = 0, shards = 70, pets = { ice = 2 }, pet = "ice", settings = { quality = "LOW" }, heroes = {} } -- an old save: nothing in it about rebirth or the first tasks
Sim.start("server", "CombatServer.server.luau", function(s) return (string.gsub(s, "for _, info in DUMMIES do", "for _, info in {} do", 1)) end)
Sim.start("server", "TycoonServer.server.luau")
local player, hero, root, human
local function join()
	local body
	player, body = Sim.join("Hero", CF.new(0, 3.5, 0))
	hero = body()
	player:SetAttribute("Hero", "dragon")
	root, human = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
end
join()
Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 5, 14)) end
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "RebirthClient.client.luau")
Sim.advance(3)
player:SetAttribute("Entering", nil)
local remote, fight = storage:FindFirstChild("Tycoon"), storage:FindFirstChild("Combat")
local home = player:FindFirstChild("PlayerGui")
local menu = home:FindFirstChild("RebirthMenu")
local function base(): any return workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. player:GetAttribute("Base")) end
local function stand(spot: { number })
	Sim.floor = 0.5 + Data.high(spot[3])
	root.CFrame, root.AssemblyLinearVelocity = Data.origin(player:GetAttribute("Base")) * CF.new(spot[1], Data.high(spot[3]) + 3, spot[2]), V3.zero
	Sim.advance(0.5)
end
local function get(name: string): any return player:GetAttribute(name) end
local button = home:FindFirstChild("CombatGui"):FindFirstChild("Gift")

check("no altar while something is left to build", base():FindFirstChild("Altar") == nil)
check("no button, no stars", not button.Visible and get("Rebirths") == 0)
remote:FireServer("rebirth")
Sim.advance(0.3)
check("asking without the whole base changes nothing", get("Rebirths") == 0 and #base():FindFirstChild("Builds"):GetChildren() == #missing + (if base():FindFirstChild("Builds"):FindFirstChild("vault") then 1 else 0)) -- the vault of the element is a gift
stand(Data.byId.core.pad)
Sim.advance(4)
check("the last thing is built, the altar stands", base():FindFirstChild("Altar") ~= nil and get("Coins") < 260000)
remote:FireServer("rebirth")
Sim.advance(0.3)
check("not from far away", get("Rebirths") == 0)
stand(Rebirth.ALTAR)
check("the altar opens the window", menu.Enabled and get("Menu") == "RebirthMenu" and get("Rebirths") == 0)
local go = menu:FindFirstChild("Go", true)
go.Activated:Fire()
Sim.advance(0.3)
check("one press only asks again", get("Rebirths") == 0 and menu.Enabled)
Sim.advance(6)
go.Activated:Fire()
Sim.advance(0.3)
check("and forgets it after a while", get("Rebirths") == 0)
menu:FindFirstChild("Later", true).Activated:Fire()
check("later closes it", not menu.Enabled and get("Menu") == nil)
Sim.advance(1)
check("it does not open again while he stands there", not menu.Enabled)
stand({ 0, 0, 1 })
stand(Rebirth.ALTAR)
go.Activated:Fire()
go.Activated:Fire()
Sim.floor = 0.5
Sim.advance(1.5)
check("reborn", get("Rebirths") == 1)
check("coins, bank and buildings are gone", get("Coins") == 0 and get("Bank") <= 1 and #base():FindFirstChild("Builds"):GetChildren() == 1 and base():FindFirstChild("Builds"):FindFirstChild("camp") ~= nil and base():FindFirstChild("Altar") == nil, `{get("Coins")} {get("Bank")}`)
check("he stands in his yard again", (base() and (Data.origin(get("Base")):PointToObjectSpace(root.Position) - V3.new(0, 3, -31)).Magnitude < 4))
for _, slot in { "wave", "rain", "skill", "four", "five", "ult" } do if not get("Has_" .. slot) then check("keeps " .. slot, false) end end
check("shards, pet, costume and settings stay", get("Shards") == 70 and get("Pet") == "ice" and get("Costume") == true and get("Set_quality") == "LOW")
check("saved at once", Sim.saves.p1.rebirths == 1 and #Sim.saves.p1.items == 0 and Sim.saves.p1.coins == 0 and Sim.saves.p1.shards == 70)
check("the button has come with the shield", button.Visible and get("Set_gift") == 1)
check("no task for newcomers", get("Task") == nil and get("Trial") == nil)
remote:FireServer("rebirth")
Sim.advance(0.3)
check("not twice", get("Rebirths") == 1)

local function build(id: string)
	local item = Data.byId[id]
	Sim.floor = 0.5
	stand({ 0, -40, 1 })
	stand(item.pad)
	return base():FindFirstChild("Builds"):FindFirstChild(id) ~= nil
end
check("the first source is free", build("gen1"))
check("half more income", math.abs(get("Income") - 2 * 1.5 * 1.06) < 0.01, get("Income"))
player:SetAttribute("Kills", (get("Kills") or 0) + 40)
Sim.advance(0.5)
check("the second one costs what it did", build("gen2"))
local coins = get("Coins")
local pad = base():FindFirstChild("Pads"):FindFirstChild("wave")
check("the pad of a power is free", pad and pad:GetAttribute("Price") == 0)
check("and is built without coins", build("wave") and get("Coins") >= coins, `{coins} {get("Coins")}`)

-- The gifts: V
local function press(way: any?) fight:FireServer("gift", way) Sim.advance(0.1) end
Sim.floor = 0.5
stand({ 0, -40, 1 })
local foe, foeBody = Sim.join("Foe", root.CFrame * CF.new(0, 0, -5), nil, 2)
local enemy = foeBody()
Sim.advance(1)
foe:SetAttribute("Hero", "ice")
Sim.advance(1)
local arena = CF.new(0, 3.5, 60)
local function meet() -- on the arena, face to face
	for _, a in { { root, arena }, { enemy:FindFirstChild("HumanoidRootPart"), arena * CF.new(0, 0, -4) * CF.Angles(0, math.pi, 0) } } do a[1].CFrame, a[1].AssemblyLinearVelocity = a[2], V3.zero end
end
player:SetAttribute("Sheltered", nil)
meet()
Sim.advance(0.5)
button.Activated:Fire()
Sim.advance(0.2)
local resting = false
for _, l in button:GetChildren() do if l:IsA("TextLabel") and l.Text == "22" then resting = true end end
check("the button rests after it", resting)
human.Health = 100
for _ = 1, 3 do
	meet()
	fight.OnServerEvent:Fire(foe)
	Sim.advance(0.5)
end
check("the shield takes the blows", human.Health == 100, human.Health)
Sim.advance(3)
local health = human.Health
for _ = 1, 4 do
	meet()
	fight.OnServerEvent:Fire(foe)
	Sim.advance(0.6)
end
check("afterwards they hurt again", human.Health < health, human.Health)
press()
human.Health = 100
for _ = 1, 3 do
	meet()
	fight.OnServerEvent:Fire(foe)
	Sim.advance(0.6)
end
check("no second shield while it rests", human.Health < 100, human.Health)
foe:SetAttribute("Set_gift", 1)
fight.OnServerEvent:Fire(foe, "gift")
remote:FireServer("settings", { gift = 3 })
Sim.advance(0.2)
check("cannot choose what he does not have", get("Set_gift") == 1)
Sim.leave(player)
Sim.advance(2)

Sim.saves.p1.rebirths = 3
join()
Sim.advance(2)
player:SetAttribute("Entering", nil)
check("the next visit: still reborn, no trial, powers there", get("Rebirths") == 3 and get("Trial") == nil and get("Has_ult") == true and get("Set_gift") == 1, get("Set_gift"))
remote.OnServerEvent:Fire(player, "settings", { gift = 2 })
Sim.advance(0.2)
check("chooses the jump", get("Set_gift") == 2)
root.CFrame, root.AssemblyLinearVelocity = arena, V3.zero
Sim.advance(0.3)
local from = root.Position
fight.OnServerEvent:Fire(player, "gift", V3.new(1, 0, 0))
Sim.advance(0.1)
check("he is 26 studs away on the floor", math.abs(root.Position.X - from.X - 26) < 1.5 and math.abs(root.Position.Y - from.Y) < 1, root.Position)
fight.OnServerEvent:Fire(player, "gift", V3.new(1, 0, 0))
Sim.advance(0.1)
check("not twice in a row", math.abs(root.Position.X - from.X - 26) < 1.5)
Sim.advance(14)
for _, wrong in { V3.new(0 / 0, 0, 0), V3.new(1e6, 0, 0), "x", {} } do fight.OnServerEvent:Fire(player, "gift", wrong) end
Sim.advance(0.1)
check("nonsense never takes him farther", (root.Position - V3.new(from.X + 26, from.Y, from.Z)).Magnitude < 28)
Sim.advance(14)
root.Anchored = true
local held = root.Position
fight.OnServerEvent:Fire(player, "gift", V3.new(1, 0, 0))
Sim.advance(0.1)
check("nobody who is held gets away", (root.Position - held).Magnitude < 0.1)
root.Anchored = false
remote.OnServerEvent:Fire(player, "settings", { gift = 3 })
Sim.advance(0.2)
human.Health = 40
fight.OnServerEvent:Fire(player, "gift")
Sim.advance(0.1)
check("healed by a third", math.abs(human.Health - 73) < 2, human.Health)

-- The top: no altar any more
Sim.leave(player)
Sim.advance(2)
Sim.saves.p1.rebirths, Sim.saves.p1.items = 10, all
join()
Sim.advance(2)
check("ten times is the end", get("Rebirths") == 10 and base():FindFirstChild("Altar") == nil)
Sim.leave(player)
Sim.advance(2)
Sim.saves.p1.rebirths = 9
join()
Sim.advance(2)
check("before that it stands", base():FindFirstChild("Altar") ~= nil)
local b = base()
Sim.leave(player)
Sim.advance(2)
check("the altar goes with its owner", b:FindFirstChild("Altar") == nil)
for _, e in Sim.errors do
	print("ERROR", e)
	fails += 1
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
