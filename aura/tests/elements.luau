-- One element for one player on a server, picked once: eight players with the real server scripts, one of them with the real menus. Run from aura/:
--   lune run tests/elements.luau        (PLACE as in abilities.luau)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim, Layout = require("./sim"), require("./layout")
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
workspace:SetAttribute("FreeHeroes", nil) -- as in the real game
local Data, Heroes = Sim.module("server", "TycoonData"), Sim.module("server", "HeroData")
Sim.floor = 0.5
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local function errors()
	for _, e in Sim.errors do
		print("ERROR", e)
		fails += 1
	end
	Sim.errors = {}
end
Sim.saves.p1 = { coins = 90000, items = { "gen1", "walls" }, heroes = {}, time = 0 }
Sim.saves.p2 = { coins = 0, items = { "gen1" }, heroes = { "wind", "demon" }, time = 0 }
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local me, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0), nil, 1)
local hero = spawnBody()
local home = me:FindFirstChild("PlayerGui")
Layout.install(Sim, Layout.SCREENS.pro)
Sim.look = function() return CF.new(0, 14, 0) * CF.Angles(-0.5, 0, 0) * CF.new(0, 0, 25) end
for _, name in { "EntryClient", "CombatClient", "TycoonClient" } do Sim.start("client", name .. ".client.luau") end
local combat, tycoon = storage:FindFirstChild("Combat"), storage:FindFirstChild("Tycoon")
local function guest(n: number): any
	local player, body = Sim.join("Guest" .. n, CF.new(n * 5, 3.5, 0), nil, n)
	body()
	Sim.advance(1.5)
	return player
end
local function pick(player: any, kind: string)
	combat.OnServerEvent:Fire(player, kind)
	Sim.advance(0.6)
end
local function has(player: any): any return player:GetAttribute("Hero") end
local function button(name: string): any return home:FindFirstChild("EntryGui"):FindFirstChild(name, true) end

local second = guest(2)
pick(second, "dragon")
check("the first one gets his element", has(second) == "dragon", has(second))
Sim.advance(14)
errors()
check("the choice of the other player opens at a free element", button("Choice").Visible and button("Go").Text == "ИГРАТЬ" and button("Card"):FindFirstChildOfClass("TextLabel").Text == Heroes.list.ice.name, button("Go").Text)
check("the taken one is marked", button("Choice"):FindFirstChild("dragon"):FindFirstChild("Taken").Visible and not button("Choice"):FindFirstChild("ice"):FindFirstChild("Taken").Visible)
button("Choice"):FindFirstChild("dragon").Activated:Fire()
Sim.advance(1)
check("and says who has it", string.find(button("Go").Text, "ЗАНЯТО", 1, true) and string.find(button("Go").Text, second.DisplayName, 1, true), button("Go").Text)
button("Go").Activated:Fire()
Sim.advance(1)
check("the button does not give it", has(me) == nil)
pick(me, "dragon")
check("nor does the server", has(me) == nil, has(me))
pick(me, "demon")
check("nor one that is not his", has(me) == nil, has(me))

button("Choice"):FindFirstChild("ice").Activated:Fire()
Sim.advance(1)
local third = guest(3)
combat.OnServerEvent:Fire(third, "ice") -- both in the same moment
combat.OnServerEvent:Fire(me, "ice")
Sim.advance(1)
check("two at once: only one gets it", has(third) == "ice" and has(me) == nil, `{has(third)} {has(me)}`)
check("the open menu knows at once", string.find(button("Go").Text, "ЗАНЯТО", 1, true) ~= nil, button("Go").Text)

local fourth = guest(4)
pick(fourth, "atom")
check("all three free ones are taken now", has(fourth) == "atom")
check("then the cheapest one that is left is lent", Heroes.lent(me) == "wind", Heroes.lent(me))
check("nothing for somebody who still has one of his own", Heroes.lent(second) == nil)
button("Choice"):FindFirstChild("wind").Activated:Fire()
Sim.advance(1)
check("the button says so", button("Go").Text == "ИГРАТЬ В ЭТОТ РАЗ", button("Go").Text)
pick(me, "water")
check("only that one", has(me) == nil, has(me))
button("Go").Activated:Fire()
Sim.advance(2)
check("he plays the lent one without paying", has(me) == "wind" and me:GetAttribute("Coins") >= 90000 and not me:GetAttribute("Own_wind"), `{has(me)} {me:GetAttribute("Coins")}`)
errors()

for n = 5, 8 do
	local player = guest(n)
	pick(player, Heroes.lent(player) or "nothing")
	check(`player {n} is not left without an element`, has(player) ~= nil, has(player))
end
local seen, twice = {}, false
for _, player in Sim.game:GetService("Players"):GetPlayers() do
	if seen[has(player)] then twice = true end
	seen[has(player)] = true
end
check("eight players, eight elements", not twice)
errors()

-- Once and for the whole visit
pick(me, "wind")
check("the same one again changes nothing", has(me) == "wind")
Sim.leave(fourth)
Sim.advance(1)
pick(me, "atom")
check("nobody changes his element on the way", has(me) == "wind", has(me))
local menu = home:FindFirstChild("HeroMenu")
local function words(): { [string]: boolean }
	local all = {}
	for _, d in menu:GetDescendants() do if d:IsA("TextLabel") or d:IsA("TextButton") then all[d.Text] = true end end
	return all
end
home:FindFirstChild("HeroButtons"):FindFirstChild("HeroButton").Activated:Fire()
Sim.advance(0.5)
check("the menu shows what is taken and what is his", menu.Enabled and words()["ЗАНЯТО"] and words()["ТВОЯ"])
menu:FindFirstChild("atom", true).Activated:Fire()
Sim.advance(0.3)
check("another one of his own waits for the next visit", words()["ОТКРЫТА. ВЫБОР ПРИ ВХОДЕ"])
tycoon:FireServer("hero", "water")
Sim.advance(1)
check("he can buy one meanwhile and keeps his own", me:GetAttribute("Own_water") == true and has(me) == "wind", has(me))
hero:FindFirstChildOfClass("Humanoid").Health = 0
Sim.advance(1)
spawnBody()
Sim.advance(2)
check("after a defeat he still has it", has(me) == "wind" and me.Character:GetAttribute("Mode") ~= "normal")

-- Free again when he leaves
local late = guest(9)
pick(late, "atom")
check("the element of somebody who left is free again", has(late) == "atom", has(late))
Sim.leave(second)
Sim.advance(1)
second = guest(2)
pick(second, "demon")
check("who comes back chooses anew", has(second) == "demon", has(second))
errors()
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
