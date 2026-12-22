-- Plays every ability of every hero with the real server and client scripts in the pretend world (sim.luau) and checks that nothing goes wrong:
-- no errors, enemies are hurt, everything the effects made is gone afterwards. Run from aura/:
--   lune run tests/abilities.luau [hero]                           all checks
--   lune run tests/abilities.luau film OUT.json atom ult [fps] [view]   writes one ability down for film.mjs
-- PLACE: a place file that holds the models IceLance and DragonHead (made by tool/inject and src/boss_place.luau).
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage = Sim.game:GetService("ReplicatedStorage")
for _, name in { "IceLance", "DragonHead" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
local frame = Sim.new("MeshPart")
frame.Name = "CubeFrame"
frame.Parent = storage
for _, item in place:GetService("Lighting"):GetChildren() do if item.ClassName == "BloomEffect" then Sim.import(item, Sim.game:GetService("Lighting")) end end
Sim.modules()

local TAG = { dragon = "DragonArms", ice = "IceMode", atom = "AtomMode" }
local MOVE = { wave = "WAVE", rain = "RAIN", skill = "SKILL", ult = "ULT" }
local CLOTHES = { dragon = R.Color3.fromRGB(70, 30, 26), ice = R.Color3.fromRGB(38, 62, 92), atom = R.Color3.fromRGB(54, 34, 78), normal = R.Color3.fromRGB(66, 70, 84) }
local film = process.args[1] == "film"
local wanted = if film then process.args[3] else nil
local player, spawnBody = Sim.join("Hero", CF.new(0, 3, 6), { Head = R.Color3.fromRGB(232, 190, 150), All = CLOTHES[wanted or "normal"] })
Sim.start("server", "CombatServer.server.luau")
Sim.start("client", "CombatClient.client.luau")
local Moves = Sim.module("client", "CombatMoves")
local hero = spawnBody()
local root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
for _, name in MOVE do player:SetAttribute("Has_" .. string.lower(name), true) end
Sim.idle = function() for _, d in hero:GetDescendants() do if d.ClassName == "Motor6D" then d.Transform = CF.identity end end end
Sim.advance(1.5)

local fails = #Sim.errors
local function check(what: string, ok: any, extra: any?)
	if not film then print(if ok then "ok  " else "FAIL", what, extra or "") end
	if not ok then fails += 1 end
end
for _, e in Sim.errors do print("ERROR", e) end
Sim.errors = {}

local dummies = {}
for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero then table.insert(dummies, m) end end
local function reset(kind: string, name: string?) -- the hero in front of the plain dummy, the dome of ice needs him near
	local tags = Sim.game:GetService("CollectionService")
	if kind ~= "normal" and not tags:HasTag(hero, TAG[kind]) then
		for _, tag in TAG do tags:RemoveTag(hero, tag) end
		tags:AddTag(hero, TAG[kind])
	elseif kind == "normal" then
		for _, tag in TAG do tags:RemoveTag(hero, tag) end
	end
	root.CFrame, root.AssemblyLinearVelocity, humanoid.Health = CF.new(0, 3, if kind == "ice" and name == "skill" then -12 else 6), V3.zero, 100
	player:SetAttribute("Ult", Moves.ult.need)
end
local function count(): number -- what the effects have in the world right now
	local n = 0
	for _, d in Sim.workspace:GetDescendants() do if d.ClassName == "Part" or d.ClassName == "MeshPart" or d.ClassName == "WedgePart" or d.ClassName == "CornerWedgePart" then n += 1 end end
	return n
end
local function particles(): number
	local n = 0
	for _, e in Sim.effects() do if e.ClassName == "ParticleEmitter" then n += #e._list end end
	return n
end
local BUTTON = { wave = "ВОЛНА", rain = "ДОЖДЬ" }
local function press(name: string) -- the button on the screen; the ultimate goes past the aiming
	local gui = player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui")
	local buttons = {}
	for _, b in gui:GetChildren() do if b.ClassName == "TextButton" then table.insert(buttons, b) end end
	if name == "ult" then
		local input = Sim.new("InputObject")
		input.UserInputType = R.Enum.UserInputType.Touch
		input.Position = V3.new(600, 500, 0)
		buttons[6].InputBegan:Fire(input)
		Sim.advance(0.1)
		Sim.game:GetService("UserInputService").InputEnded:Fire(input)
	else
		buttons[if name == "wave" then 2 elseif name == "rain" then 3 else 5].Activated:Fire()
	end
end
local LENGTH = { wave = 6, rain = 9.5, skill = 8, ult = 13 }
local function hurtSince(from: number): (number, number)
	local hits, total = 0, 0
	for i = from, #Sim.sent do
		local s = Sim.sent[i]
		if s[3] == "hit" and s[4].attacker == hero then hits, total = hits + 1, total + s[4].damage end
	end
	return hits, total
end

if film then
	require("./film")(Sim, process.args, function()
		reset(wanted)
		Sim.advance(3)
	end, press, hero, LENGTH)
	for _, e in Sim.errors do print("ERROR", e) end
	return
end

for _, kind in if process.args[1] then { process.args[1] } else { "dragon", "ice", "atom", "normal" } do
	reset(kind)
	Sim.advance(4) -- the mode has settled
	local before = count()
	for _, name in { "wave", "rain", "skill", "ult" } do
		if kind == "normal" and (name == "skill" or name == "ult") then continue end
		reset(kind, name)
		local sent, most, dots, swung = #Sim.sent + 1, 0, 0, #Sim.errors
		press(name)
		Sim.advance(LENGTH[name], function()
			most = math.max(most, count() - before)
			dots = math.max(dots, particles())
		end)
		local hits, total = hurtSince(sent)
		check(`{kind} {name}: hits`, hits > 0, `{hits} hits, {total} damage, at most {most} parts and {dots} particles`)
		check(`{kind} {name}: no errors`, #Sim.errors == swung)
		Sim.advance(6)
		check(`{kind} {name}: all gone`, math.abs(count() - before) <= 2, `{count() - before} parts left`)
		for _, e in Sim.errors do print("ERROR", e) end
		Sim.errors = {}
	end
end
for text, n in Sim.warnings do print("warning", n, text) end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
