-- The menu of the owner with the real server and client scripts in the pretend world (sim.luau): who may use it, and what every button does. Run from aura/:
--   lune run tests/admin.luau        (PLACE as in abilities.luau)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF, Enum = R.Vector3, R.CFrame, R.Enum
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
Sim.modules()
local Data, Heroes, Moves = Sim.module("server", "TycoonData"), Sim.module("server", "HeroData"), Sim.module("server", "CombatMoves")
Sim.floor = 0.5

local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local function errors()
	for _, e in Sim.errors do print("ERROR", e) end
	fails += #Sim.errors
	Sim.errors = {}
end

for _, file in { "CombatServer", "TycoonServer", "AdminServer", "PromoServer" } do Sim.start("server", file .. ".server.luau") end
Sim.saves.p2 = { coins = 40, items = { "gen1" }, time = 0 }
local owner, ownerBody = Sim.join("Owner", CF.new(0, 3.5, 0), nil, 1)
local own = ownerBody()
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "AdminClient.client.luau")
Sim.look = function() return CF.new(own:FindFirstChild("HumanoidRootPart").CFrame.Position + V3.new(0, 14, 0)) * CF.Angles(-0.5, 0, 0) * CF.new(0, 0, 25) end
Sim.advance(3)
local friend, friendBody = Sim.join("Friend", CF.new(9, 3.5, 0), nil, 2)
local other = friendBody()
Sim.advance(3)
errors()

local remote, tycoon = storage:FindFirstChild("Admin"), storage:FindFirstChild("Tycoon")
local home = owner:FindFirstChild("PlayerGui")
local menu = home:FindFirstChild("AdminMenu")
local function root(body: any): any return body:FindFirstChild("HumanoidRootPart") end
local function life(body: any): any return body:FindFirstChildOfClass("Humanoid") end
local function coins(who: any): number return who:GetAttribute("Coins") end
local function builds(who: any): number -- without the building site (camp)
	local all = workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. who:GetAttribute("Base")):FindFirstChild("Builds")
	return #all:GetChildren() - (if all:FindFirstChild("camp") then 1 else 0) - (if all:FindFirstChild("vault") then 1 else 0)
end
local function pads(who: any): number return #workspace:FindFirstChild("Tycoon"):FindFirstChild("Base" .. who:GetAttribute("Base")):FindFirstChild("Pads"):GetChildren() end
local function slots(who: any): number
	local n = 0
	for _, slot in Heroes.SLOTS do if who:GetAttribute("Has_" .. slot) == true then n += 1 end end
	return n
end
local function heroes(who: any): number
	local n = 0
	for _, kind in Heroes.order do if who:GetAttribute("Own_" .. kind) == true then n += 1 end end
	return n
end
local PAID = 0
for _, kind in Heroes.order do if Heroes.list[kind].price > 0 or Heroes.list[kind].shards then PAID += 1 end end
local answer: { any } = {} -- the last one: words, good
remote.OnClientEvent:Connect(function(...) answer = { ... } end)
local function ask(what: any, who: any, value: any?): boolean -- as the window does
	answer = {}
	remote:FireServer(what, who, value)
	Sim.advance(0.3)
	return answer[2] == true
end
local function steal(what: any, who: any, value: any?) -- somebody else sends the same by a trick
	answer = {}
	remote.OnServerEvent:Fire(friend, what, who, value)
	Sim.advance(0.3)
end
local function button(act: string, words: string?): any
	for _, b in menu:GetDescendants() do if b:IsA("TextButton") and b.Name == act and (not words or b.Text == words) then return b end end
	return nil
end
local function gift(): any -- the last present that the friend was told about
	for i = #Sim.others, 1, -1 do local s = Sim.others[i] if s[2] == "Tycoon" and s[3] == friend and s[4] == "gift" then return s[5] end end
	return nil
end

-- Who may do it ------------------------------------------------------------------------------------------------------
check("the owner has the menu", owner:GetAttribute("Admin") == true and home:FindFirstChild("AdminButton") ~= nil and menu ~= nil)
check("the friend has not", friend:GetAttribute("Admin") == nil)
local poor = coins(friend)
friend:SetAttribute("Admin", true) -- a cheater can only change his own copy of it, the server does not look at it
for _, what in { "coins", "all", "heroes", "base", "god", "rush", "ult", "heal", "restart", "arena", "bring", "go", "eclipse", "dragon", "dismiss" } do
	steal(what, friend, 1000)
	steal(what, owner, 1000)
end
friend:SetAttribute("Admin", nil)
check("the server ignores everybody else", coins(friend) < poor + 60 and heroes(friend) == 0 and builds(friend) <= 2 and not friend:GetAttribute("God") and not owner:GetAttribute("Rush") and workspace:GetAttribute("Call") == nil and #answer == 0, coins(friend))
local before = coins(owner)
for _, junk in { { "coins" }, { "coins", owner }, { "coins", owner, "5" }, { "coins", owner, 0 / 0 }, { "coins", owner, -500 }, { "coins", owner, 0 }, { "coins", workspace, 5 }, { "coins", { Parent = 1 }, 5 }, { "nothing", owner, 5 }, { 5, owner, 5 }, {} } :: { { any } } do
	remote:FireServer(junk[1], junk[2], junk[3])
end
Sim.advance(0.3)
check("nonsense changes nothing", coins(owner) - before < 5, coins(owner) - before)
errors()

-- Money ---------------------------------------------------------------------------------------------------------------
before = coins(owner)
check("coins for himself", ask("coins", owner, 100000) and coins(owner) - before >= 100000 and coins(owner) - before < 100010, answer[1])
before = coins(friend)
check("coins for the friend", ask("coins", friend, 1234567.8) and coins(friend) - before >= 1234567 and coins(friend) - before < 1234580, answer[1])
check("the friend is told who gave them", gift() and gift().what == "coins" and gift().sum == 1234567 and gift().from == "Owner")
ask("coins", owner, 1e300)
check("one present has a limit", coins(owner) <= 1.0002e9 + 1e5, coins(owner))
for _ = 1, 1100 do remote:FireServer("coins", owner, 1e9) end
Sim.advance(0.5)
check("nobody has more than a billion times thousand", coins(owner) == 1e12, coins(owner))
check("it still fits on the screen", #home:FindFirstChild("TycoonGui"):FindFirstChildOfClass("Frame"):FindFirstChildOfClass("TextLabel").Text <= 17)
errors()

-- Everything open ----------------------------------------------------------------------------------------------------
for player, kind in { [owner] = "dragon", [friend] = "ice" } do -- a house stands as soon as its element is known
	if not player:GetAttribute("Hero") then player:SetAttribute("Hero", kind) end
end
check("the whole base of the friend", ask("base", friend) and slots(friend) == 6 and pads(friend) == 0, answer[1])
Sim.advance(4)
check("everything stands there", builds(friend) == #Data.ITEMS, builds(friend))
check("he earns with it", friend:GetAttribute("Income") > 200, friend:GetAttribute("Income"))
check("but he has no new heroes", heroes(friend) == 0)
check("all heroes for him", ask("heroes", friend) and heroes(friend) == PAID and gift().what == "heroes", heroes(friend))
check("everything at once for the owner", ask("all", owner) and heroes(owner) == PAID and slots(owner) == 6, answer[1])
Sim.advance(4)
check("his base is complete too", builds(owner) == #Data.ITEMS, builds(owner))
check("twice changes nothing", ask("all", owner) and builds(owner) == #Data.ITEMS)
Sim.advance(1)
local function saved(id: string): (number, number)
	local s, n = Sim.saves[id], 0
	for _ in s.heroes or {} do n += 1 end
	return #s.items, n
end
local items, bought = saved("p2")
check("the presents are saved", items == #Data.ITEMS and bought == PAID and Sim.saves.p2.coins >= 1234567, `{items} things, {bought} heroes, {Sim.saves.p2.coins} coins`)
errors()

-- In the fight -------------------------------------------------------------------------------------------------------
storage:FindFirstChild("Combat"):FireServer("demon")
storage:FindFirstChild("Combat").OnServerEvent:Fire(friend, "ice")
Sim.advance(1)
check("the owner plays a hero he was given", owner:GetAttribute("Hero") == "demon" and friend:GetAttribute("Hero") == "ice")
life(other).Health = 20
check("healed", ask("heal", friend) and life(other).Health == life(other).MaxHealth, answer[1])
friend:SetAttribute("Ult", 0)
check("the ultimate is ready", ask("ult", friend) and friend:GetAttribute("Ult") == Moves.ult.need)
check("immortal", ask("god", friend) and friend:GetAttribute("God") == true and life(other):GetAttribute("Immortal") == true, answer[1])
local function beat(body: any, times: number): number -- the owner strikes him with bare hands; gives back the lowest health
	local low = 1e9
	for _ = 1, times do
		root(own).CFrame, root(own).AssemblyLinearVelocity = CF.lookAt(V3.new(0, 3.5, 60), V3.new(0, 3.5, 0)), V3.zero
		root(body).CFrame, root(body).AssemblyLinearVelocity = CF.new(0, 3.5, 56), V3.zero
		storage:FindFirstChild("Combat"):FireServer()
		Sim.advance(0.55)
		if life(body) then low = math.min(low, life(body).Health) end
	end
	return low
end
check("no blow hurts him", beat(other, 8) == life(other).MaxHealth, life(other).Health)
other:Destroy()
other = friendBody()
Sim.advance(1)
check("the next body is immortal too", life(other):GetAttribute("Immortal") == true)
check("mortal again", ask("god", friend) and friend:GetAttribute("God") == nil and life(other):GetAttribute("Immortal") == nil, answer[1])
Sim.advance(4) -- fresh bodies are protected for a moment
check("now it hurts", beat(other, 4) < life(other).MaxHealth, life(other).Health)
errors()

local combat = storage:FindFirstChild("Combat")
local function used(slot: string, times: number, gap: number): number -- how often the server lets the owner do it
	local number = Heroes.move("demon", slot)
	local from = #Sim.others
	for _ = 1, times do
		combat:FireServer(slot, V3.new(0, 0.5, 30))
		Sim.advance(gap)
	end
	local n = 0
	for i = from + 1, #Sim.others do local s = Sim.others[i] if s[2] == "Combat" and s[4] == "swing" and s[6] == number then n += 1 end end -- the friend sees each of them
	return n
end
root(own).CFrame = CF.new(0, 3.5, 60)
root(other).CFrame = CF.new(200, 3.5, 60)
local gap = Moves.get("demon", (Heroes.move("demon", "wave"))).lock + 0.2
local tired = used("wave", 4, gap)
check("rush on", ask("rush", owner) and owner:GetAttribute("Rush") == true and owner:GetAttribute("Ult") == Moves.ult.need, answer[1])
local quick = used("wave", 4, gap)
check("without waiting", tired < 4 and quick == 4, `{tired} before, {quick} now, a blow every {gap} s`)
local lock = Moves.get("demon", (Heroes.move("demon", "ult"))).lock + 0.3
check("the ultimate stays charged", used("ult", 2, lock) == 2 and owner:GetAttribute("Ult") == Moves.ult.need)
Sim.advance(3)
check("rush off", ask("rush", owner) and owner:GetAttribute("Rush") == nil)
check("back to normal", used("ult", 1, lock) == 1 and owner:GetAttribute("Ult") < Moves.ult.need, owner:GetAttribute("Ult"))
Sim.advance(3)
errors()

-- From place to place --------------------------------------------------------------------------------------------------
local function flat(a: any, b: any): number return ((root(a).CFrame.Position - root(b).CFrame.Position) * V3.new(1, 0, 1)).Magnitude end
check("to the friend", ask("go", friend) and flat(own, other) < 8 and flat(own, other) > 3, flat(own, other))
root(own).CFrame = CF.new(-90, 3.5, 40)
Sim.advance(0.2)
check("the friend to the owner", ask("bring", friend) and flat(own, other) < 8 and math.abs(root(own).CFrame.X + 90) < 3, flat(own, other))
check("to the arena", ask("arena", friend) and math.abs((root(other).CFrame.Position * V3.new(1, 0, 1)).Magnitude - 32) < 3, root(other).CFrame.Position)
check("home", ask("home", friend) and (root(other).CFrame.Position - Data.origin(friend:GetAttribute("Base")).Position).Magnitude < 40, root(other).CFrame.Position)
other:SetAttribute("Held", true)
check("not out of somebody's hands", not ask("arena", friend) and answer[2] == false, answer[1])
other:SetAttribute("Held", nil)
check("nobody visits himself", not ask("go", owner) and not ask("bring", owner))
errors()

-- The bosses: only the call, the rest is in titan.luau and boss_fight.luau ----------------------------------------------------------------
check("no boss to send away", not ask("dismiss", owner) and workspace:GetAttribute("Dismiss") == nil, answer[1])
check("the eclipse is called", ask("eclipse", owner) and workspace:GetAttribute("Call") == "eclipse", answer[1])
check("one at a time", not ask("dragon", owner) and workspace:GetAttribute("Call") == "eclipse", answer[1])
workspace:SetAttribute("Call", nil)
workspace:SetAttribute("Event", "eclipse")
check("not twice", not ask("eclipse", owner) and workspace:GetAttribute("Call") == nil)
check("sent away", ask("dismiss", owner) and workspace:GetAttribute("Dismiss") == true, answer[1])
workspace:SetAttribute("Event", nil)
workspace:SetAttribute("Dismiss", nil)
errors()

-- The window -------------------------------------------------------------------------------------------------------------
local crown = home:FindFirstChild("AdminButton"):FindFirstChild("AdminButton")
crown.Activated:Fire()
Sim.advance(0.4)
check("the crown opens the window", menu.Enabled and owner:GetAttribute("Menu") == "AdminMenu")
local function people(): number
	local n = 0
	for _, c in menu:GetDescendants() do if c.Name == "Player" or c.Name == "Me" then n += 1 end end
	return n
end
check("both players are in it", people() == 2, people())
button("god").Activated:Fire()
Sim.advance(0.3)
check("a switch shows its state", owner:GetAttribute("God") == true and string.find(button("god").Text, "ВКЛ", 1, true) and button("god").BackgroundColor3.G > 0.6, button("god").Text)
button("god").Activated:Fire()
Sim.advance(0.3)
check("and goes off again", owner:GetAttribute("God") == nil and string.find(button("god").Text, "ВЫКЛ", 1, true) ~= nil)
check("for himself: begin again, no visits", button("restart").Visible and not button("go").Visible)
menu:FindFirstChild("Player", true).Activated:Fire()
Sim.advance(0.1)
check("for the friend: visits, his progress is safe", not button("restart").Visible and button("go").Visible and button("bring").Visible)
before = coins(friend)
button("coins", "+10 000").Activated:Fire()
Sim.advance(0.3)
check("a button gives coins to the chosen one", coins(friend) - before >= 10000 and coins(friend) - before < 10500 and menu.Enabled, coins(friend) - before)
local sum = menu:FindFirstChild("Sum", true)
sum.Text = "12a3 45"
check("only digits in the field", sum.Text == "12345", sum.Text)
before = coins(friend)
button("coins", "МОНЕТ").Activated:Fire()
Sim.advance(0.3)
check("any sum", coins(friend) - before >= 12345 and coins(friend) - before < 12800, coins(friend) - before)
button("coins", "МОНЕТ").Activated:Fire()
Sim.advance(0.3)
check("a second tap does not give it again", answer[2] == false and menu.Enabled and sum.Text == "", answer[1])
sum.Text = "777"
before = coins(friend)
sum.FocusLost:Fire(true)
Sim.advance(0.3)
check("Enter gives as well", coins(friend) - before >= 777 and coins(friend) - before < 1300, coins(friend) - before)
button("go").Activated:Fire()
Sim.advance(0.4)
check("after a visit the window is closed", flat(own, other) < 8 and not menu.Enabled and owner:GetAttribute("Menu") == nil)
local shielded = Data.origin(friend:GetAttribute("Base"))
local guarded = Sim.module("server", "HillData")
Sim.advance(2)
check("the shield of the friend lets the visitor stay", owner:GetAttribute("Guest") == friend:GetAttribute("Base") and guarded.inside(shielded:PointToObjectSpace(root(own).CFrame.Position)))
root(own).CFrame = CF.new(0, 3.5, 0)
Sim.advance(0.5)
check("until he leaves", owner:GetAttribute("Guest") == nil)
root(own).CFrame = shielded * CF.new(0, 3.5, 5)
Sim.advance(0.5)
check("then it is closed for him too", not guarded.inside(shielded:PointToObjectSpace(root(own).CFrame.Position)))
errors()

workspace:SetAttribute("Cutscene", true)
crown.Activated:Fire()
Sim.advance(0.3)
check("not during a film", not menu.Enabled and owner:GetAttribute("Menu") == nil)
workspace:SetAttribute("Cutscene", nil)

-- What others pay Robux for ----------------------------------------------------------------------------------------------
local Shards, Pets = Sim.module("server", "ShardData"), Sim.module("server", "PetData")
local function gems(who: any): number return who:GetAttribute("Shards") or 0 end
local had = gems(friend)
steal("shards", friend, 500)
steal("pass", friend, "Double")
steal("pets", friend)
check("a stranger gets no shards, purchases or pets", gems(friend) == had and not friend:GetAttribute("Pass_Double") and (friend:GetAttribute("Pets") or "") == "" and #answer == 0)
check("shards", ask("shards", friend, 300) and gems(friend) == had + 300 and gift().what == "shards", gems(friend))
check("a wrong sum of shards", not ask("shards", friend, -5) and not ask("shards", friend, 0 / 0) and not ask("shards", friend, "x") and gems(friend) == had + 300)
check("not more shards than fit", ask("shards", friend, 1e12) and gems(friend) == Shards.MOST, gems(friend))
check("double coins on", ask("pass", friend, "Double") and friend:GetAttribute("Pass_Double") == true, answer[1])
Sim.advance(2)
check("that is saved as a present, not as paid for", Sim.saves.p2.given[1] == "Double" and Sim.saves.p2.shards == Shards.MOST)
check("and off", ask("pass", friend, "Double") and not friend:GetAttribute("Pass_Double"), answer[1])
check("collects by itself", ask("pass", friend, "Auto") and friend:GetAttribute("Pass_Auto") == true)
check("no such pass", not ask("pass", friend, "Void") and not ask("pass", friend, "Power") and not ask("pass", friend, {}))
check("stronger for a while", ask("boost", friend, "Power") and ask("boost", friend, "Life"), answer[1])
check("no such boost", not ask("boost", friend, "Double") and not ask("boost", friend, 5))
check("an egg", ask("egg", friend, "coin") and (friend:GetAttribute("Pets") or "") ~= "", answer[1])
check("no such egg", not ask("egg", friend, "gold"))
check("all pets", ask("pets", friend) and select(2, string.gsub(friend:GetAttribute("Pets"), ":" .. Pets.TOP, "")) >= 10, friend:GetAttribute("Pets"))
check("then the egg is empty", not ask("egg", friend, "coin"), answer[1])
errors()

-- The friend leaves while he is chosen ------------------------------------------------------------------------------------------
crown.Activated:Fire()
Sim.advance(0.3)
Sim.leave(friend)
Sim.advance(0.5)
check("who has left is no longer there", people() == 1 and button("restart").Visible and Sim.saves.p2.coins > 1e6, Sim.saves.p2.coins)
check("nothing for somebody who is gone", not ask("coins", friend, 5) and #answer == 0)

-- Everything from the beginning ------------------------------------------------------------------------------------------------------
before = coins(owner)
button("restart").Activated:Fire()
Sim.advance(0.3)
check("one tap is not enough", coins(owner) == before and string.find(button("restart").Text, "ТОЧНО", 1, true) ~= nil, button("restart").Text)
Sim.advance(4)
check("it forgets the first tap", button("restart").Text == "НАЧАТЬ ЗАНОВО")
button("restart").Activated:Fire()
button("restart").Activated:Fire()
Sim.advance(1)
check("twice: everything is as on the first day", coins(owner) < 20 and heroes(owner) == 0 and slots(owner) == 0 and builds(owner) == 0 and pads(owner) > 0 and owner:GetAttribute("Hero") == nil, `{coins(owner)} coins, {builds(owner)} things, hero {owner:GetAttribute("Hero")}`)
check("the powers are gone", own:GetAttribute("Mode") == nil or own:GetAttribute("Mode") == "normal", own:GetAttribute("Mode"))
check("the hero menu comes instead", home:FindFirstChild("HeroMenu").Enabled and not menu.Enabled and owner:GetAttribute("Menu") == "HeroMenu")
Sim.advance(1)
items, bought = saved("p1")
check("that is saved too", items == 0 and bought == 0 and Sim.saves.p1.coins < 20, `{items} things, {bought} heroes, {Sim.saves.p1.coins} coins`)
combat:FireServer("dragon")
Sim.advance(1)
check("a free hero can be picked", owner:GetAttribute("Hero") == "dragon" and not home:FindFirstChild("HeroMenu").Enabled and owner:GetAttribute("Menu") == nil)
combat:FireServer("demon")
Sim.advance(1)
check("the owner may change to any other, nothing has to be bought", owner:GetAttribute("Hero") == "demon", owner:GetAttribute("Hero"))
errors()
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
