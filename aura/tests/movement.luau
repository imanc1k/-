-- How the own hero moves, with the real scripts in the pretend world (sim.luau): speed, stopping, jumps, dashes, shift lock, who may fight during the film of a boss.
-- Run from aura/:  lune run tests/movement.luau        (PLACE as in abilities.luau)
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
require("./layout").install(Sim, require("./layout").SCREENS.pc)
Sim.modules()
Sim.floor = 0.5
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local player, spawnBody = Sim.join("Hero", CF.new(60, 3.5, 60), nil, 1)
local hero = spawnBody()
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "ShiftLock.client.luau")
local yaw = 0
workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
local root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 2, 0)) * CF.Angles(0, yaw, 0) * CF.Angles(-0.2, 0, 0) * CF.new(0, 0, 12) end
local input = Sim.game:GetService("UserInputService")
local stick = V3.zero
-- the stick: like Roblox, every frame before Movement reads it
Sim.game:GetService("RunService"):BindToRenderStep("Stick", 100, function() humanoid._p.MoveDirection = stick end)
local function key(code: string)
	local item = { KeyCode = (Enum.KeyCode :: any)[code], UserInputType = Enum.UserInputType.Keyboard }
	input.InputBegan:Fire(item, false)
	input.InputEnded:Fire(item, false)
end
local function speed(): number return (root.AssemblyLinearVelocity * V3.new(1, 0, 1)).Magnitude end
local function place_(): any return root.CFrame.Position end
Sim.advance(4)
player:SetAttribute("Menu", nil)

-- Running
stick = V3.new(1, 0, 0)
Sim.advance(0.2)
check("he walks at once", speed() > 13, speed())
Sim.advance(1.3)
check("and breaks into a run", math.abs(speed() - 24) < 0.8, speed())
local from = place_()
stick = V3.zero
Sim.advance(0.6)
local slide = (place_() - from).Magnitude
check("a short slide, then he stands", speed() < 0.5 and slide > 1 and slide < 4.5, slide)
stick = V3.new(1, 0, 0) Sim.advance(1.5)
stick = V3.new(-1, 0, 0) from = os.clock()
Sim.advance(0.25)
check("turning round is quick", root.AssemblyLinearVelocity.X < -8, root.AssemblyLinearVelocity.X)
humanoid:SetAttribute("Pace", 8) Sim.advance(0.5)
check("cold: slow and no running", speed() < 8.5, speed())
humanoid:SetAttribute("Pace", 16) stick = V3.zero Sim.advance(1)

-- Jumps
local function highest(time: number): number
	local top = 0
	Sim.advance(time, function() top = math.max(top, place_().Y - 3.5) end)
	return top
end
humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
local once = highest(1.2)
humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
Sim.advance(0.25) input.JumpRequest:Fire()
local twice = highest(1.6)
check("a second jump goes higher", twice > once + 3, `{once} {twice}`)
humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
Sim.advance(0.25)
local top = 0
for _ = 1, 40 do -- a finger that stays on the button
	input.JumpRequest:Fire()
	Sim.advance(1 / 60)
	top = math.max(top, place_().Y - 3.5)
end
Sim.advance(0.2) input.JumpRequest:Fire()
top = math.max(top, highest(1.5))
check("never a third one", top < twice + 1, top)
check("on the floor again", math.abs(place_().Y - 3.5) < 0.1)

-- Dashes
Sim.advance(3)
from = place_()
stick = V3.new(0, 0, -1) key("Q") Sim.advance(0.02) stick = V3.zero
Sim.advance(0.8)
local far = (place_() - from).Magnitude
check("a dash is about 15 studs and a slide", far > 13 and far < 21, far)
from = place_() key("Q") Sim.advance(0.5)
check("a second one right away", (place_() - from).Magnitude > 12)
from = place_() key("Q") Sim.advance(0.5)
check("no third one", (place_() - from).Magnitude < 3, (place_() - from).Magnitude)
Sim.advance(2.5)
humanoid:ChangeState(Enum.HumanoidStateType.Jumping) Sim.advance(0.3)
local high = place_().Y key("Q") Sim.advance(0.2)
check("a dash in the air goes straight", math.abs(place_().Y - high) < 1.5, place_().Y - high)
Sim.advance(3)

-- Shift lock
key("LeftShift") Sim.advance(0.1)
check("shift lock: the mouse stays in the middle", player:GetAttribute("ShiftLock") == true and input.MouseBehavior == Enum.MouseBehavior.LockCenter)
yaw = 1 Sim.advance(0.1)
local look = CF.Angles(0, 1, 0).LookVector
check("shift lock: he looks where the camera looks", root.CFrame.LookVector:Dot(look) > 0.999)
stick = CF.Angles(0, 1, 0).RightVector Sim.advance(0.5)
check("shift lock: walks sideways, still looks ahead", root.CFrame.LookVector:Dot(look) > 0.999 and root.AssemblyLinearVelocity:Dot(stick) > 14)
stick = -look Sim.advance(0.02) key("Q") Sim.advance(0.1)
check("shift lock: dashes backwards without turning", root.CFrame.LookVector:Dot(look) > 0.999 and root.AssemblyLinearVelocity:Dot(look) < -30, `{root.CFrame.LookVector:Dot(look)} {root.AssemblyLinearVelocity:Dot(look)}`)
stick = V3.zero Sim.advance(1)
player:SetAttribute("Menu", "x") Sim.advance(0.1)
check("shift lock: a menu gets the mouse", input.MouseBehavior == Enum.MouseBehavior.Default)
player:SetAttribute("Menu", nil) Sim.advance(0.1)
check("shift lock: and gives it back", input.MouseBehavior == Enum.MouseBehavior.LockCenter)
key("LeftShift") Sim.advance(0.1)
check("shift lock: off", input.MouseBehavior == Enum.MouseBehavior.Default and humanoid.AutoRotate)

-- Bodies in the way
local postBody
do
	local _, make = Sim.join("Post2", CF.new(60, 3.5, 20), nil, 4)
	postBody = make()
end
Sim.advance(3)
postBody:PivotTo(CF.new(60, 3.5, 20))
root.CFrame = CF.new(60, 3.5, 50) yaw = 0
stick = V3.new(0, 0, -1)
local near = math.huge
Sim.advance(2.5, function() near = math.min(near, (place_() - postBody:FindFirstChild("HumanoidRootPart").CFrame.Position).Magnitude) end)
check("he stops in front of somebody", near > 2.4 and near < 3.6, near)
root.CFrame = CF.new(60, 3.5, 32) near = math.huge key("Q")
Sim.advance(0.6, function() near = math.min(near, (place_() - postBody:FindFirstChild("HumanoidRootPart").CFrame.Position).Magnitude) end)
check("a dash does not run into him either", near > 1.8, near)
stick = V3.zero
Sim.advance(1)
for _, aside in { 0, 1.5 } do -- the whole series of blows, also when he does not look quite at him
	postBody:PivotTo(CF.new(60 + aside, 3.5, 20))
	root.CFrame = CF.new(60, 3.5, 23.5)
	local behind, hits = false, 0
	local health = postBody:FindFirstChildOfClass("Humanoid")
	health.Health = 100
	Sim.game:GetService("Players"):GetPlayerFromCharacter(postBody):SetAttribute("Entering", nil) -- has chosen his hero
	local seen = 100
	Sim.advance(2.5)
	input.InputBegan:Fire({ KeyCode = Enum.KeyCode.World0, UserInputType = Enum.UserInputType.MouseButton1 }, false)
	Sim.advance(2.2, function()
		if health.Health < seen - 0.5 then hits += 1 end
		seen = health.Health
		local to = postBody:FindFirstChild("HumanoidRootPart").CFrame.Position - place_()
		if root.CFrame.LookVector:Dot(to) < 0 then behind = true end
	end)
	input.InputEnded:Fire({ KeyCode = Enum.KeyCode.World0, UserInputType = Enum.UserInputType.MouseButton1 }, false)
	check("a series of blows hits and does not run past him", hits >= 4 and not behind, `{hits} hits`)
	Sim.advance(3)
end
postBody:Destroy()
Sim.advance(1)

-- The film of a boss
local other, otherBody = Sim.join("Other", CF.new(60, 3.5, 60), nil, 2)
local victim = otherBody()
for _, p in { player, other } do p:SetAttribute("Entering", nil) end -- as if both had picked a hero at the entrance: before that nobody is hurt
local health = victim:FindFirstChildOfClass("Humanoid")
Sim.advance(1.5)
local function blow()
	yaw = 0
	root.CFrame = CF.new(60, 3.5, 64) -- looks at -Z
	victim:PivotTo(CF.new(60, 3.5, 60))
	input.InputBegan:Fire({ KeyCode = Enum.KeyCode.World0, UserInputType = Enum.UserInputType.MouseButton1 }, false)
	Sim.advance(0.1)
	input.InputEnded:Fire({ KeyCode = Enum.KeyCode.World0, UserInputType = Enum.UserInputType.MouseButton1 }, false)
	Sim.advance(1.5)
end
local combat = storage:FindFirstChild("Combat")
workspace:SetAttribute("Cutscene", true) Sim.advance(0.1)
blow()
check("film: who watches cannot hit", health.Health == 100, health.Health)
player:SetAttribute("Watching", nil) -- what "seen" does, see BossUi
blow()
check("film: who watches cannot be hit", health.Health == 100, health.Health)
other:SetAttribute("Watching", nil)
blow()
check("film: two who have skipped it can fight", health.Health < 100, health.Health)
combat.OnServerEvent:Fire(other, "seen")
workspace:SetAttribute("Cutscene", nil) Sim.advance(0.1)
check("film: over for everybody", player:GetAttribute("Watching") == nil and other:GetAttribute("Watching") == nil)
workspace:SetAttribute("Cutscene", true) Sim.advance(0.1)
combat.OnServerEvent:Fire(player, "seen") Sim.advance(0.1)
check("film: the server lets go of who has skipped", player:GetAttribute("Watching") == nil and other:GetAttribute("Watching") == true)

for _, e in Sim.errors do print("ERROR", e) end
fails += #Sim.errors
print(if fails == 0 then "ALL OK" else `{fails} FAILED`)
process.exit(if fails == 0 then 0 else 1)
