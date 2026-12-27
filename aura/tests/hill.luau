-- The hill in the middle, the crates and the shields of the bases: three players with the real server scripts, one of them with the real client. Run from aura/:
--   lune run tests/hill.luau        (PLACE as in abilities.luau)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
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
local Data, Tycoon = Sim.module("server", "HillData"), Sim.module("server", "TycoonData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end
local function errors()
	for _, e in Sim.errors do
		print("ERROR", e)
		fails += 1
	end
	Sim.errors = {}
end
Sim.floor = 0.5
Sim.saves.p1 = { coins = 0, items = { "gen1", "gen2", "gen3", "gen4", "wave" }, time = 0 }
Sim.saves.p2 = { coins = 0, items = { "gen1" }, time = 0 }
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
Sim.start("server", "HillServer.server.luau")
local function join(id: number, kind: string): (any, any, any)
	local player, spawnBody = Sim.join("P" .. id, CF.new(id * 6, 3.5, 60), nil, id)
	local body = spawnBody()
	Sim.advance(1)
	storage:FindFirstChild("Combat").OnServerEvent:Fire(player, kind)
	Sim.advance(1)
	return player, body, spawnBody
end
local a, bodyA = join(1, "dragon")
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "HillClient.client.luau")
Sim.look = function() return CF.lookAt(V3.new(0, 20, 40), V3.new(0, 3, 0)) end
Sim.advance(1)
errors()
local world = workspace:FindFirstChild("Tycoon")
local hill = world:FindFirstChild("Hill")
local function rootOf(body: any): any return body:FindFirstChild("HumanoidRootPart") end
local function put(body: any, at: any)
	rootOf(body).AssemblyLinearVelocity = V3.zero
	body:PivotTo(CF.new(at))
	body:FindFirstChildOfClass("Humanoid").Health = 100
end
local AWAY = V3.new(0, 3.5, 200)

-- The hill
local income = a:GetAttribute("Income")
put(bodyA, V3.new(3, 3.5, 0))
Sim.advance(1.6)
check("one alone in the ring takes it", hill:GetAttribute("State") == "claim" and hill:GetAttribute("Claimer") == 1 and not a:GetAttribute("King"), hill:GetAttribute("Progress"))
Sim.advance(2)
check("after three seconds he is the king", a:GetAttribute("King") == true and hill:GetAttribute("KingName") == a.DisplayName)
local before = a:GetAttribute("Coins")
Sim.advance(10)
local got = a:GetAttribute("Coins") - before
check("alone on the server he gets little", math.abs(got - 10 * Data.hill(income, true)) <= Data.hill(income, true) * 1.1, `{got} in 10 s, {Data.hill(income, true)} a second`)
local b, bodyB = join(2, "ice")
put(bodyB, AWAY)
before = a:GetAttribute("Coins")
Sim.advance(10)
got = a:GetAttribute("Coins") - before
check("with others around more", math.abs(got - 10 * Data.hill(income, false)) <= Data.hill(income, false) * 1.1, got)
put(bodyA, V3.new(6, 3.5, 0))
put(bodyB, V3.new(-6, 3.5, 0))
Sim.advance(0.5)
before = a:GetAttribute("Coins")
Sim.advance(4)
check("two in the ring: a fight, nobody gets anything", hill:GetAttribute("State") == "fight" and a:GetAttribute("Coins") == before and a:GetAttribute("King") == true, hill:GetAttribute("State"))
put(bodyA, AWAY)
Sim.advance(3.8)
check("the other one takes it over", b:GetAttribute("King") == true and not a:GetAttribute("King"))
put(bodyB, AWAY + V3.new(20, 0, 0))
Sim.advance(6)
check("he may leave for a moment", b:GetAttribute("King") == true)
Sim.advance(3)
check("but not for long", not b:GetAttribute("King") and hill:GetAttribute("King") == nil)
put(bodyB, V3.new(0, 3.5, 0))
Sim.advance(4)
check("king again", b:GetAttribute("King") == true)
put(bodyA, V3.new(0, 3.5, 4))
bodyA:PivotTo(CF.lookAt(V3.new(0, 3.5, 4), V3.new(0, 3.5, 0)))
bodyB:FindFirstChildOfClass("Humanoid").Health = 1
before = a:GetAttribute("Coins")
storage:FindFirstChild("Combat").OnServerEvent:Fire(a, "hit")
Sim.advance(1)
local reward = Tycoon.reward(income)
check("beating the king is worth three rewards", a:GetAttribute("Coins") - before == reward * (1 + Data.CROWN), `{a:GetAttribute("Coins") - before} of {reward * (1 + Data.CROWN)}`)
check("a dead king is no king", not b:GetAttribute("King"))
errors()
workspace:SetAttribute("Event", "eclipse")
Sim.advance(1)
check("the giant has the arena for himself", world:FindFirstChild("Hill") == nil)
workspace:SetAttribute("Event", nil)
Sim.advance(1)
check("afterwards the hill is back", world:FindFirstChild("Hill") ~= nil)
errors()

-- Crates
put(bodyA, AWAY)
local yard = world:FindFirstChild("Crates")
local most = 0
for _ = 1, 300 do
	Sim.advance(1)
	most = math.max(most, #yard:GetChildren())
end
check("crates fall, never too many", most >= 3 and most <= Data.MOST, most)
local crate, high
for _ = 1, 400 do -- one on the meadow, one on an island in the sky
	for _, m in yard:GetChildren() do
		if m:GetAttribute("At") and m:GetAttribute("High") then high = m elseif m:GetAttribute("At") then crate = m end
	end
	if crate and high and crate.Parent and high.Parent then break end
	Sim.advance(1)
end
do -- the wind carries him up to it
	local place, up = high:GetAttribute("At"), nil
	for _, pad in Sim.module("server", "IslandShapes").pads() do if (pad.middle - place).Magnitude < 1 then up = pad end end
	check("a crate in the sky lies above a column of wind", up ~= nil and place.Y > 40, place.Y)
	local had = a:GetAttribute("Coins")
	put(bodyA, place + V3.new(2, 3.5, 0))
	Sim.advance(0.5)
	check("it can be opened up there", a:GetAttribute("Coins") > had and high:GetAttribute("Opened") ~= nil)
	put(bodyA, AWAY)
	Sim.advance(0.5)
end
local at = crate:GetAttribute("At")
local far = V3.new(at.X, 0, at.Z).Magnitude
local free = true
for i = 1, Tycoon.BASES do if Data.inside(Tycoon.origin(i):PointToObjectSpace(at)) then free = false end end
check("between the arena and the bases", far >= Data.NEAR and far <= Data.FAR and free, far)
local gold = crate:GetAttribute("Gold")
before = a:GetAttribute("Coins")
put(bodyA, at + V3.new(2, 3.5, 0))
Sim.advance(0.5)
check("who comes first gets it at once", a:GetAttribute("Coins") - before == Data.crate(income, gold) and crate:GetAttribute("Opened") and crate:GetAttribute("At") == nil, `{a:GetAttribute("Coins") - before} of {Data.crate(income, gold)}`)
local lid: any
for _, p in crate:GetChildren() do if p:GetAttribute("Piece") == "Lid" then lid = p end end
Sim.advance(1)
check("the lid is open, a piece of light and coins are there", math.abs((crate:GetAttribute("Place").Rotation:Inverse() * lid.CFrame.Rotation).UpVector.Y) < 0.6 and workspace:FindFirstChild("CrateCoin") ~= nil, lid.CFrame.UpVector)
Sim.advance(3)
check("then it is gone, paid only once", crate.Parent == nil and a:GetAttribute("Coins") - before == Data.crate(income, gold) and workspace:FindFirstChild("CrateCoin") == nil)
put(bodyA, AWAY)
errors()

-- The shield. P2 has died: a new body.
Sim.leave(b)
Sim.advance(1)
b, bodyB = join(2, "ice")
Sim.advance(1)
local baseA = world:FindFirstChild("Base" .. a:GetAttribute("Base"))
local originA, originB = Tycoon.origin(a:GetAttribute("Base")), Tycoon.origin(b:GetAttribute("Base"))
local baseB = world:FindFirstChild("Base" .. b:GetAttribute("Base"))
local function wall(base: any): boolean return base:FindFirstChild("Core"):FindFirstChild("Shield"):FindFirstChild("Front").CanCollide end
check("closed from the beginning", baseA:GetAttribute("Shut") == true and baseB:GetAttribute("Shut") == true)
check("the own base is open for its owner, the other one is a wall", not wall(baseA) and wall(baseB))
put(bodyA, originA * V3.new(0, 3.5, -10))
put(bodyB, AWAY)
Sim.advance(6)
check("at home he is covered", a:GetAttribute("Sheltered") == true)
put(bodyB, originA * V3.new(0, 3.5, -14))
Sim.advance(0.5)
check("a stranger is put outside", not Data.inside(originA:PointToObjectSpace(rootOf(bodyB).CFrame.Position)), originA:PointToObjectSpace(rootOf(bodyB).CFrame.Position))
local human = bodyA:FindFirstChildOfClass("Humanoid")
local function strike(from: any, body: any, target: any)
	local p = rootOf(target).CFrame.Position
	body:PivotTo(CF.lookAt(p + V3.new(4, 0, 0), p))
	storage:FindFirstChild("Combat").OnServerEvent:Fire(from, "hit")
	Sim.advance(0.6)
end
put(bodyA, originA * V3.new(41.4, 3.5, -10)) -- close to the wall, the other one stands behind it
Sim.advance(1)
local dir = originA:VectorToWorldSpace(V3.new(1, 0, 0))
local function through(from: any, body: any, target: any, side: number)
	local p = rootOf(target).CFrame.Position
	body:PivotTo(CF.lookAt(p + dir * side, p))
	storage:FindFirstChild("Combat").OnServerEvent:Fire(from, "hit")
	Sim.advance(0.6)
end
through(b, bodyB, bodyA, 4)
check("nobody hurts him through the shield", human.Health == 100, human.Health)
through(a, bodyA, bodyB, -4)
local other = bodyB:FindFirstChildOfClass("Humanoid")
check("he can strike out of it", other.Health < 100, other.Health)
Sim.advance(0.3)
check("but then it does not cover him", not a:GetAttribute("Sheltered"))
Sim.advance(1)
through(b, bodyB, bodyA, 4)
check("and he can be hit", human.Health < 100, human.Health)
put(bodyB, AWAY)
Sim.advance(9)
check("a few seconds of peace bring it back", a:GetAttribute("Sheltered") == true)
put(bodyA, originA * V3.new(Data.GUARD[1], 3.2, Data.GUARD[2]))
Sim.advance(1)
check("the pad opens it, once", baseA:GetAttribute("Shut") == false and not a:GetAttribute("Sheltered"))
put(bodyA, originA * V3.new(0, 3.5, -10))
put(bodyB, originA * V3.new(0, 3.5, 5))
Sim.advance(1)
check("then guests may come in", Data.inside(originA:PointToObjectSpace(rootOf(bodyB).CFrame.Position)))
put(bodyA, originA * V3.new(Data.GUARD[1], 3.2, Data.GUARD[2]))
Sim.advance(1)
check("closed again: the guest is outside", baseA:GetAttribute("Shut") == true and not Data.inside(originA:PointToObjectSpace(rootOf(bodyB).CFrame.Position)))
put(bodyA, originA * V3.new(0, 3.5, -10))
for z = -24, -44, -1 do -- straight on through the gate
	bodyA:PivotTo(originA * CF.new(0, 3.2, z))
	Sim.advance(0.1)
end
check("walking out does not switch it", baseA:GetAttribute("Shut") == true)
Sim.leave(b)
Sim.advance(1)
check("the base of somebody who has left has no shield", baseB:GetAttribute("Shut") == nil and baseB:FindFirstChild("Core") == nil)
local function seen(): (number, number) -- parts of the hill, the crates and a base
	local clear, all = 0, 0
	for _, root in { world:FindFirstChild("Hill"), yard, baseA } do
		for _, d in root:GetDescendants() do if d:IsA("BasePart") then all += 1 if (d.LocalTransparencyModifier or 0) == 0 then clear += 1 end end end
	end
	return clear, all
end
local storm = Sim.new("Folder")
storm.Name, storm.Parent = "StormField", workspace
Sim.advance(0.5)
local clear, all = seen()
check("in the world of an ultimate there is no hill and no base", clear == 0 and all > 200 and not workspace:FindFirstChild("HillBoard"):FindFirstChildOfClass("BillboardGui").Enabled, `{clear} of {all}`)
local home = originA * V3.new(0, 20, -20)
Sim.look = function() return CF.new(home) end
storm:Destroy()
Sim.advance(0.5)
clear, all = seen()
check("afterwards it is there again", clear == all and workspace:FindFirstChild("HillBoard"):FindFirstChildOfClass("BillboardGui").Enabled, `{clear} of {all}`)
errors()
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
