-- Every hero: the aura comes with him, goes out when he falls, leaves nothing behind and is back after the respawn. Run from aura/:
--   lune run tests/aura.luau        (PLACE as in abilities.luau)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local CF = R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage = Sim.game:GetService("ReplicatedStorage")
for _, name in { "IceLance", "DragonHead" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
local frame = Sim.new("MeshPart")
frame.Name = "CubeFrame"
frame.Parent = storage
Sim.modules()

local player, spawnBody = Sim.join("Hero", CF.new(0, 3, 40))
Sim.start("server", "CombatServer.server.luau")
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "AuraClient.client.luau")
local hero = spawnBody()
Sim.idle = function() for _, d in hero:GetDescendants() do if d.ClassName == "Motor6D" then d.Transform = CF.identity end end end
Sim.look = function() return CF.new(0, 12, 60) * CF.Angles(-0.3, 0, 0) end
Sim.advance(2)

local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local function effects(): number -- what can be seen in the world besides the bodies, the floor and the dummies
	local n = 0
	for _, d in Sim.workspace:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Transparency < 0.99 and not d:FindFirstAncestorOfClass("Model") then n += 1 end
		elseif d.ClassName == "ImageLabel" then
			local card = d:FindFirstAncestorOfClass("BillboardGui")
			if d.ImageTransparency < 0.99 and not (card and card.Size.X.Scale < 0.01) then n += 1 end
		elseif d.ClassName == "Highlight" then
			if d.FillTransparency < 0.99 or d.OutlineTransparency < 0.99 then n += 1 end
		elseif d.ClassName == "ParticleEmitter" then
			n += #d._list
		end
	end
	return n
end
local function errors(): number
	local n = #Sim.errors
	for _, e in Sim.errors do print("ERROR", e) end
	Sim.errors = {}
	return n
end
errors()
local plain = effects()
local remote = storage:FindFirstChild("CombatEvent")
for _, d in storage:GetChildren() do if d.ClassName == "RemoteEvent" and not remote then remote = d end end
for _, kind in { "dragon", "ice", "atom" } do
	remote:FireServer(kind)
	Sim.advance(5)
	local on = effects() - plain
	check(kind .. ": aura is on", on > 5, on .. " things")
	hero:FindFirstChildOfClass("Humanoid").Health = 0
	Sim.advance(3)
	check(kind .. ": nothing burns on the dead body", effects() - plain <= 0, effects() - plain)
	hero:Destroy()
	Sim.advance(1)
	check(kind .. ": nothing is left on the floor", effects() - plain <= 0, effects() - plain)
	hero = spawnBody()
	Sim.advance(6)
	check(kind .. ": aura is back after the respawn", effects() - plain > 5, effects() - plain)
	hero:Destroy() -- a body that is taken away without a death, like a reset
	Sim.advance(1.6)
	check(kind .. ": taken away without a death", effects() - plain <= 0, effects() - plain)
	hero = spawnBody()
	Sim.advance(6)
	remote:FireServer(kind) -- off again
	Sim.advance(4)
	check(kind .. ": switched off", effects() - plain <= 0, effects() - plain)
	check(kind .. ": no errors", errors() == 0)
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
