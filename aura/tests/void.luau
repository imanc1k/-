-- The thief: buying him for shards and with a pass, every power that he can take, how long he keeps it, the mirror, the ultimate. Real server scripts, one real client. Run from aura/:
--   lune run tests/void.luau        (PLACE as in abilities.luau)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local CF = R.CFrame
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
local Heroes = Sim.module("server", "HeroData")
Sim.floor = 0.5
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local function errors(what: string)
	local seen = {}
	for _, e in Sim.errors do
		if not seen[tostring(e)] then print("ERROR", what, e) end
		seen[tostring(e)] = true
	end
	check(`{what}: no errors`, #Sim.errors == 0)
	Sim.errors = {}
end
Sim.saves.p1 = { coins = 0, shards = 1200, items = { "gen1" }, heroes = {}, time = 0 }
Sim.saves.p2 = { coins = 0, items = { "gen1" }, heroes = {}, time = 0 }
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local combat, tycoon = storage:FindFirstChild("Combat"), storage:FindFirstChild("Tycoon")
local thief, spawnThief = Sim.join("Hero", CF.new(0, 3.5, 0), nil, 1)
local foe, spawnFoe = Sim.join("Foe", CF.new(0, 3.5, -12), nil, 2)
local me, him = spawnThief(), spawnFoe()
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "AuraClient.client.luau")
Sim.advance(3)
local function press(player: any, what: string, aim: any?) combat.OnServerEvent:Fire(player, what, aim) end

-- Buying ---------------------------------------------------------------------------------------------------------------
press(thief, "void")
Sim.advance(0.5)
check("nobody plays him unpaid", thief:GetAttribute("Hero") ~= "void")
press(thief, "ice")
press(foe, "dragon")
Sim.advance(0.5)
check("he begins with ice", thief:GetAttribute("Hero") == "ice", thief:GetAttribute("Hero"))
tycoon.OnServerEvent:Fire(foe, "hero", "void")
tycoon.OnServerEvent:Fire(thief, "hero", "void")
tycoon.OnServerEvent:Fire(thief, "hero", "void") -- a double click
Sim.advance(1)
check("a thousand shards, once", thief:GetAttribute("Own_void") == true and thief:GetAttribute("Shards") == 200, thief:GetAttribute("Shards"))
check("not without them", foe:GetAttribute("Own_void") == nil)
check("it is in the save", table.find(Sim.saves.p1.heroes, "void") ~= nil and Sim.saves.p1.shards == 200)
press(thief, "void")
Sim.advance(1)
check("his at once, in the middle of the visit", thief:GetAttribute("Hero") == "void" and Heroes.modeOf(me) == "void")
press(thief, "wind")
Sim.advance(0.5)
check("but no way back to the others", thief:GetAttribute("Hero") == "void")
errors("buying")

-- The theft --------------------------------------------------------------------------------------------------------------
local function health(body: any): any return body:FindFirstChildOfClass("Humanoid") end
local function rest(far: number?) -- both fresh, face to face
	for _, x in { { me, 0, 0 }, { him, -(far or 12), math.pi } } do
		local body = x[1]
		health(body).MaxHealth, health(body).Health = 5000, 5000
		body.HumanoidRootPart.CFrame = CF.new(0, 3.5, x[2]) * CF.Angles(0, x[3], 0)
	end
	for _, p in { thief, foe } do for _, slot in Heroes.SLOTS do p:SetAttribute("Has_" .. slot, true) end end
end
local function at(body: any): any return body.HumanoidRootPart.Position end
rest()
press(thief, "stolen", at(him))
Sim.advance(0.6)
check("the button is empty before the first theft", me:GetAttribute("Stolen") == nil)
errors("the empty button")
him:SetAttribute("LastPower", "dragon_wave")
press(thief, "wave", at(him))
Sim.advance(2)
check("he takes what the enemy has used", me:GetAttribute("Stolen") == "dragon_wave", me:GetAttribute("Stolen"))
check("the enemy keeps his", Heroes.modeOf(him) == "dragon")
Sim.advance(21)
check("after twenty seconds it is gone", me:GetAttribute("Stolen") == nil)

local again, hurt, count = 0, 0, 0
local only = process.args[1] -- one power alone: "ice_wave"
for _, kind in Heroes.order do
	for _, slot in Heroes.SLOTS do
		if not Heroes.stealable(kind, slot) or only and only ~= `{kind}_{slot}` then continue end
		count += 1
		rest(if kind == "dragon" and slot == "rain" then 24 else 12)
		me:SetAttribute("Stolen", `{kind}_{slot}`)
		me:SetAttribute("StolenEnds", workspace:GetServerTimeNow() + 20)
		Sim.advance(0.2)
		press(thief, "stolen", at(him))
		local before = health(him).Health
		local second, low = false, before
		for _ = 1, 24 do
			Sim.advance(0.25)
			low = math.min(low, health(him).Health)
			if Heroes.again(me, kind, slot) or me:GetAttribute("Riding") or me:GetAttribute("Surfing") or me:GetAttribute("Winging") or me:GetAttribute("Burrowed") then
				second = true
				press(thief, "stolen", at(him))
			end
		end
		if second then again += 1 end
		if low < before then hurt += 1 end
		me:SetAttribute("Stolen", nil)
		local _, cooldown = Heroes.move(kind, slot)
		Sim.advance(math.max(cooldown - 5, 6)) -- only a real theft gives a rested power
		if #Sim.errors > 0 then errors(`{kind}_{slot}`) end
		local free = not me.HumanoidRootPart.Anchored and not me:GetAttribute("Held") and Heroes.modeOf(me) == "void" and not him.HumanoidRootPart.Anchored
		if not free or low == before then check(`{kind}_{slot}: {if free then "it does something" else "both are free afterwards"}`, free and (slot == "four" or slot == "five" or slot == "skill"), `{if second then "with a second press" else ""}`) end
	end
end
check("every power in his hands", count == if only then 1 else 48, `{count} powers, {hurt} hurt, {again} with a second press`)
errors("the stolen powers")

-- His own --------------------------------------------------------------------------------------------------------------
for _, slot in { "rain", "skill", "four" } do
	rest()
	Sim.advance(0.5)
	press(thief, slot, at(him))
	Sim.advance(4)
	check(`{slot} strikes`, health(him).Health < 5000, health(him).Health)
end
rest(6)
Sim.advance(1)
press(thief, "five", at(him))
Sim.advance(0.5)
local mine = health(me).Health
press(foe, "hit")
Sim.advance(1.4)
check("the mirror throws a blow back", health(me).Health == mine and health(him).Health < 5000, `{health(me).Health} {health(him).Health}`)
Sim.advance(3)
thief:SetAttribute("Ult", 100)
rest(16)
press(thief, "ult", at(him))
Sim.advance(9)
check("the ultimate kills", not him.Parent or health(him).Health <= 0, him.Parent and health(him).Health)
check("he is free again", not me.HumanoidRootPart.Anchored)
errors("his own powers")

-- The pass ----------------------------------------------------------------------------------------------------------------
Sim.leave(thief)
Sim.advance(3)
thief, spawnThief = Sim.join("Hero", CF.new(0, 3.5, 0), nil, 1)
me = spawnThief()
Sim.advance(3)
check("still his after coming back", thief:GetAttribute("Own_void") == true)
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
