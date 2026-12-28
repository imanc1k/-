-- Balance of the heroes: measures what every power does and lets two heroes fight each other, both played by the same simple bot on the real server scripts.
-- The bots do not dodge like people and only use what the server knows, so the numbers compare the heroes with each other, nothing else. Run from aura/:
--   lune run tests/duel.luau powers [hero,hero...]          every power alone against somebody who stands still: damage, seconds he cannot act
--   lune run tests/duel.luau fight SEED ROUNDS A:B A:B...    duels to the death: a line "A B wins of A, wins of B, draws, mean seconds" for each pair
local process, R = require("@lune/process"), require("@lune/roblox")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local FLAT = V3.new(1, 0, 1)
local storage, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.workspace
Sim.shapes()
Sim.modules()
Sim.start("server", "CombatServer.server.luau", function(s) return (string.gsub(s, "for _, info in DUMMIES do", "for _, info in {} do", 1)) end) -- no training dummies between the two
Sim.step = 1 / 30
Sim.advance(1)
local Moves, Heroes = Sim.module("server", "CombatMoves"), Sim.module("server", "HeroData")
local remote = storage:FindFirstChild("Combat")
local tags = Sim.game:GetService("CollectionService")

type Fighter = { player: any, spawn: () -> any, body: any, root: any, human: any, kind: string, next: number, side: number, turn: number, pressed: { [string]: number }, held: any }
local function fighter(id: number, at: any): Fighter
	local player, spawn = Sim.join("F" .. id, at, nil, id)
	for _, slot in Heroes.SLOTS do player:SetAttribute("Has_" .. slot, slot ~= "ult") end
	for kind in Heroes.list do player:SetAttribute("Own_" .. kind, true) end
	return { player = player, spawn = spawn, kind = "", next = 0, side = 1, turn = 0, pressed = {} } :: any
end
local function enter(f: Fighter, kind: string, at: any, health: number) -- a fresh body, all powers rested
	if f.body then f.body:Destroy() end
	f.player:SetAttribute("Hero", nil)
	Sim.advance(0.5)
	f.body = f.spawn()
	f.root, f.human = f.body:FindFirstChild("HumanoidRootPart"), f.body:FindFirstChildOfClass("Humanoid")
	Sim.advance(1)
	for _ = 1, 30 do -- what is left of the last fight may still have hold of him
		if Heroes.modeOf(f.body) == kind then break end
		remote.OnServerEvent:Fire(f.player, kind)
		Sim.advance(0.5)
	end
	f.root.CFrame, f.kind, f.pressed = at, kind, {}
	f.human.MaxHealth, f.human.Health = health, health
	Sim.advance(0.7)
	assert(Heroes.modeOf(f.body) == kind, "no hero " .. kind)
end
local function busy(f: Fighter): boolean -- cannot act
	local b = f.body
	return b:GetAttribute("Stunned") ~= nil or b:GetAttribute("Held") ~= nil or b:GetAttribute("Caged") ~= nil or f.root.Anchored
end
local function press(f: Fighter, slot: string, aim: any?, more: any?) remote.OnServerEvent:Fire(f.player, slot, aim, more) end

-- What the clients of the two do with the words of the server: they fly when they are pushed.
local function pushes(all: { Fighter })
	for _, s in Sim.others do
		if s[4] == "push" then for _, f in all do if f.player == s[3] and f.root.Parent then f.root.AssemblyLinearVelocity = s[5] end end end
	end
	for _, s in Sim.sent do if s[3] == "push" and all[1].root.Parent then all[1].root.AssemblyLinearVelocity = s[4] end end -- the first of them is the player of the screen
	table.clear(Sim.others)
	table.clear(Sim.sent)
end

local function buttons(f: Fighter): { { string } } -- whose power, which one, the name of its button: the thief has one more for what he has taken
	local out = {}
	for _, slot in Heroes.SLOTS do table.insert(out, { f.kind, slot, slot }) end
	local kind, slot = Heroes.stolen(f.body)
	if f.kind == "void" and kind then table.insert(out, { kind, slot, "stolen" }) end
	return out
end
local WALKS = { Surfing = "wave", Winging = "four", Burrowed = "skill" } -- his own client moves him meanwhile
local function second(f: Fighter, foe: Fighter, way: any, far: number, now: number): boolean -- the presses after the first one
	local body = f.body
	local taken = Heroes.stolen(body)
	local since = function(slot: string): number return now - (f.pressed[slot] or 0) end
	if body:GetAttribute("Riding") then
		press(f, "fly", f.root.Position, (foe.root.Position - f.root.Position).Unit)
		return true
	end
	for state, slot in WALKS do
		if not body:GetAttribute(state) then continue end
		local kind, name = if f.kind == "void" then taken or "water" else f.kind, if f.kind == "void" then "stolen" else slot
		local speed = Heroes.list[kind].powers[slot].speed or 30
		if not f.root.Anchored then f.root.CFrame = CF.lookAlong(f.root.Position + way * math.min(speed * Sim.step, far), way) end
		if far < (if slot == "four" then 14 elseif slot == "skill" then 3 else 5) and since(name) > 0.8 then press(f, name, foe.root.Position) end
		return true
	end
	if busy(f) then return true end
	for _, b in buttons(f) do
		local kind, slot, name = b[1], b[2], b[3]
		if slot == "four" and kind == "dragon" then
			if body:GetAttribute("Clones") and since(name) > (if far < 30 then 3 else 6) then press(f, name) return true end
			continue
		end
		if not Heroes.again(body, kind, slot) then continue end
		local wait = if slot == "five" then 2 elseif slot == "skill" and kind == "demon" then 1.5 elseif slot == "wave" then 0.9 else 0.5
		if since(name) > wait then
			if kind == "ice" and slot == "rain" and far > 55 then continue end
			f.pressed[name] = now - wait + 0.35
			press(f, name, if kind == "light" then way else foe.root.Position)
			return true
		end
	end
	return false
end
local function reachOf(kind: string, slot: string): number -- from how far away a player would try it
	local p = Heroes.list[kind].powers[slot]
	if not p.hit then return ({ wave = 60, rain = 34, skill = 44 } :: any)[slot] end
	if kind == "void" and slot == "five" then return 16 end -- the mirror: when a blow may come
	if p.range > 0 then return p.range * 0.9 end
	return if p.length then p.length * 0.75 elseif kind == "dragon" or slot == "wave" and kind == "ice" then 40 elseif p.reach then p.reach * 0.8 elseif p.radius then p.radius * 0.8 else 20
end
local NEAREST = { dragonrain = 11, dragonfive = 13 } -- nobody in his senses calls the meteors or the dragon with the enemy right in front of him
local function think(f: Fighter, foe: Fighter)
	local now = Sim.now
	if f.human.Health <= 0 or foe.human.Health <= 0 then return end
	local gap = (foe.root.Position - f.root.Position) * FLAT
	local far = gap.Magnitude
	local way = if far > 0.2 then gap.Unit else f.root.CFrame.LookVector
	if second(f, foe, way, far, now) or busy(f) then return end
	f.root.CFrame = CF.lookAlong(f.root.Position, way)
	if now > f.turn then f.side, f.turn = ({ -1, 0, 1 })[math.random(3)], now + 0.4 + math.random() * 0.5 end
	local step = way * (if far > 6 then 1 else 0) + V3.new(-way.Z, 0, way.X) * f.side * (if far > 6 then 0.8 else 0.5)
	if step.Magnitude > 0.05 then f.human:Move(step.Unit) end
	if now < f.next then return end
	f.next = now + 0.04 + math.random() * 0.08 -- the fingers of a player
	local ready = {}
	local held = f.body:GetAttribute("Stolen")
	if held ~= f.held then f.held, f.pressed.stolen = held, nil end -- a new one is rested
	for _, b in buttons(f) do
		local kind, slot, name = b[1], b[2], b[3]
		if slot == "ult" or Heroes.waits(f.body, kind, slot) or far > reachOf(kind, slot) or far < (NEAREST[kind .. slot] or 0) then continue end
		local _, cooldown = Heroes.move(kind, slot)
		if now - (f.pressed[name] or -100) > cooldown then table.insert(ready, name) end
	end
	if #ready > 0 and now - (f.pressed.any or 0) > 1.2 then
		local slot = ready[math.random(#ready)]
		f.pressed[slot], f.pressed.any = now, now
		press(f, slot, foe.root.Position)
	elseif far < 9 then
		press(f, "hit")
	end
end

local a, b = fighter(1, CF.new(0, 3, 0)), fighter(2, CF.new(0, 3, -20))
local mode = process.args[1]
if mode == "powers" then
	a.player:SetAttribute("Hero", nil)
	print("hero    slot   cd     damage  a second  held s  slow s")
	local kinds = if process.args[2] then string.split(process.args[2], ",") else Heroes.order
	for _, kind in kinds do
		a.player:SetAttribute("Hero", nil) -- each hero only once on a server
		local whole, holds = 0, 0
		for _, slot in { "blows", "wave", "rain", "skill", "four", "five" } do
			enter(b, if kind == "water" then "bolt" else "water", CF.new(0, 3, if kind == "dragon" and slot == "rain" then -24 else -9) * CF.Angles(0, math.pi, 0), 10000)
			enter(a, kind, CF.new(0, 3, 0), 10000)
			b.human.Health = 10000
			local cd = 10
			if slot ~= "blows" then
				local _, cooldown = Heroes.move(kind, slot)
				cd = cooldown
				a.pressed[slot] = Sim.now
				press(a, slot, b.root.Position)
			end
			local from, held, slowed = Sim.now, 0, 0
			local home = b.root.Position
			while Sim.now - from < (if slot == "blows" then 10 else 11) do
				Sim.advance(Sim.step)
				pushes({ a, b })
				if busy(b) or (b.human:GetAttribute("Pace") or 16) == 0 then held += Sim.step elseif (b.human:GetAttribute("Pace") or 19) < 12 then slowed += Sim.step end
				local gap = (b.root.Position - a.root.Position) * FLAT
				local way = if gap.Magnitude > 0.2 then gap.Unit else a.root.CFrame.LookVector
				if not second(a, b, way, gap.Magnitude, Sim.now) and slot == "blows" and not busy(a) then
					a.root.CFrame = CF.lookAlong(a.root.Position, way)
					if gap.Magnitude > 5 then a.human:Move(way) end
					if gap.Magnitude < 9 then press(a, "hit") end
				end
			end
			local damage = 10000 - b.human.Health
			if slot ~= "blows" then whole, holds = whole + damage / cd, holds + held / cd end
			print(string.format("%-7s %-6s %4.0f  %7.1f  %7.2f  %6.1f  %6.1f", kind, slot, cd, damage, damage / cd, held, slowed))
		end
		print(string.format("%-7s all five powers: %.2f damage a second, enemy held %.0f%% of the time", kind, whole, holds * 100))
	end
else
	math.randomseed(tonumber(process.args[2]) :: number)
	for i = 4, #process.args do
		local pair = string.split(process.args[i], ":")
		local wins, draws, time = { 0, 0 }, 0, 0
		for round = 1, tonumber(process.args[3]) :: number do
			enter(a, pair[1], CF.new(0, 3, 15), 100)
			enter(b, pair[2], CF.new(0, 3, -15) * CF.Angles(0, math.pi, 0), 100)
			a.human.Health, b.human.Health = 100, 100
			local from = Sim.now
			while a.human.Health > 0 and b.human.Health > 0 and Sim.now - from < 60 do
				Sim.advance(Sim.step, nil)
				pushes({ a, b })
				if round % 2 == 0 then think(a, b) think(b, a) else think(b, a) think(a, b) end
			end
			time += Sim.now - from
			if a.human.Health > 0 and b.human.Health > 0 or a.human.Health <= 0 and b.human.Health <= 0 then draws += 1 elseif a.human.Health > 0 then wins[1] += 1 else wins[2] += 1 end
			Sim.advance(3)
			table.clear(Sim.others)
		end
		print(pair[1], pair[2], wins[1], wins[2], draws, string.format("%.1f", time / (tonumber(process.args[3]) :: number)))
	end
end
for i, e in Sim.errors do if i < 6 then print("ERROR", e) end end
