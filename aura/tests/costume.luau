-- The costumes: who wears one and when, that it hangs on the limbs, is in nobody's way, goes with the body, and that the coat stays off the legs. Run from aura/:
--   lune run tests/costume.luau        (PLACE as in abilities.luau, with the shapes of src/costume_meshes.py)
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage = Sim.game:GetService("ReplicatedStorage")
Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild("Shapes"), storage)
Sim.modules()
local player, spawnBody = Sim.join("Hero", CF.new(0, 3, 0))
Sim.start("server", "CostumeServer.server.luau")
Sim.start("client", "CostumeClient.client.luau")
local hero = spawnBody()
Sim.advance(0.5)
local Costume = Sim.module("server", "Costume")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local function pieces(): { any }
	local folder = hero:FindFirstChild("Costume")
	return if folder then folder:GetChildren() else {}
end
local shapes = storage:FindFirstChild("Shapes")

check("nothing at the start", #pieces() == 0)
player:SetAttribute("Hero", "dragon")
Sim.advance(0.5)
check("a hero alone brings no costume", #pieces() == 0)
player:SetAttribute("Costume", true)
Sim.advance(0.5)
for kind, suit in Costume.list do
	player:SetAttribute("Hero", kind)
	Sim.advance(0.5)
	local list, corners, loose = pieces(), 0, 0
	for _, p in list do
		if p.CanCollide or p.CanQuery or p.CanTouch or p.Anchored or not p.Massless then loose += 1 end
		local joint = p:FindFirstChildOfClass("Weld") or p:FindFirstChildOfClass("Motor6D")
		if not joint or not joint.Part0 or (p.CFrame.Position - joint.Part0.CFrame.Position).Magnitude > 2.2 then
			loose += 1
			print("  far from its limb:", p.Name)
		end
	end
	local all = #suit.pieces * 2 - 2 - (if table.find(suit.pieces, "Head") then 1 else 0) + (if suit.tails then Costume.TAILS else 0) -- chest, belt and head are single
	for _ in suit.without or {} do all -= 1 end
	check(kind .. ": every piece is there", #list == all, #list .. " of " .. all)
	check(kind .. ": they hang on the limbs and are in nobody's way", loose == 0)
	for _, what in suit.pieces do if not shapes:FindFirstChild(suit.mesh .. what) then check("shape " .. suit.mesh .. what, false) end end
end
player:SetAttribute("Hero", "nobody")
Sim.advance(0.3)
check("a hero without a costume takes it off", #pieces() == 0)

-- the coat
player:SetAttribute("Hero", "ice")
Sim.advance(1)
local tail = hero:FindFirstChild("Costume"):FindFirstChild("SuitIceTail3")
local root = hero:FindFirstChild("HumanoidRootPart")
local function back(): number return root.CFrame:PointToObjectSpace(tail.CFrame.Position).Z end
local still = back()
check("it hangs behind him", still > 0.5 and still < 1.8, still)
do -- a real body whose shapes overlap: the joints say how long the legs are, 1.5 here
	local marks = {}
	local function mark(limb: string, name: string, y: number)
		local m = Sim.new("Attachment")
		m.Name, m.Position, m.Parent = name .. "RigAttachment", V3.new(0, y, 0), hero:FindFirstChild(limb)
		table.insert(marks, m)
	end
	mark("LowerTorso", "RightHip", -0.15)
	mark("RightUpperLeg", "RightHip", 0.3) mark("RightUpperLeg", "RightKnee", -0.3)
	mark("RightLowerLeg", "RightKnee", 0.3) mark("RightLowerLeg", "RightAnkle", -0.25)
	mark("RightFoot", "RightAnkle", 0.05)
	local long = tail.Size.Y
	player:SetAttribute("Hero", "nobody")
	Sim.advance(0.3)
	player:SetAttribute("Hero", "ice")
	Sim.advance(1)
	local short = hero:FindFirstChild("Costume"):FindFirstChild("SuitIceTail3").Size.Y
	check("short legs get a short coat", math.abs(short / long - 1.5 / 2.5 * 1.2 / 1.217) < 0.03, short / long)
	for _, m in marks do m:Destroy() end
	player:SetAttribute("Hero", "nobody")
	Sim.advance(0.3)
	player:SetAttribute("Hero", "ice")
	Sim.advance(1)
	tail = hero:FindFirstChild("Costume"):FindFirstChild("SuitIceTail3")
end
local hip = hero:FindFirstChild("RightUpperLeg"):FindFirstChild("RightHip")
hip.Transform = CF.Angles(-1, 0, 0)
Sim.advance(0.5)
local foot = root.CFrame:PointToObjectSpace(hero:FindFirstChild("RightFoot").CFrame.Position).Z
check("a leg that swings back lifts it", foot > 1 and back() > foot * 0.8, back() .. ", foot " .. foot)
hip.Transform = CF.identity
Sim.advance(1)
root.AssemblyLinearVelocity = V3.new(0, 0, 0)
local human = hero:FindFirstChildOfClass("Humanoid")
local most = 0
for _ = 1, 60 do
	human:Move(V3.new(0, 0, -1))
	Sim.advance(1 / 60)
	most = math.max(most, back())
end
check("it flies up behind a runner", most > still + 0.3, most)

-- body gone, body back
hero:Destroy()
hero = spawnBody()
Sim.advance(1)
check("it is back after the respawn", #pieces() > 5, #pieces())
player:SetAttribute("Costume", nil)
Sim.advance(0.3)
check("switched off", #pieces() == 0)
for i = 1, 6 do player:SetAttribute("Costume", i % 2 == 1 or nil) end
player:SetAttribute("Costume", true)
Sim.advance(0.5)
local folders = 0
for _, k in hero:GetChildren() do if k.Name == "Costume" then folders += 1 end end
check("quick switching leaves one costume", folders == 1, folders)
for _, e in Sim.errors do check("error " .. e, false) end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
