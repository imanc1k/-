-- The eclipse with the real server and client scripts in the pretend world (sim.luau): the film, every blow, the rage, both ends, the sky that comes back. Run from aura/:
--   lune run tests/titan.luau                                    all checks
--   lune run tests/titan.luau film OUT.json enter|smash|stomp|laser|meteors|hole|thorns|roar|fall|sink [fps] [view]     writes it down for film.mjs
-- PLACE: a place file that holds the folder Shapes (made by tool/inject and src/cube_place.luau).
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage, lighting, workspace = Sim.game:GetService("ReplicatedStorage"), Sim.game:GetService("Lighting"), Sim.workspace
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
local shop = Sim.new("RemoteEvent") -- of the tycoon, which does not run here
shop.Name = "Tycoon"
shop.Parent = storage
Sim.modules()
lighting.Brightness, lighting.Ambient, lighting.OutdoorAmbient = 2.98, R.Color3.new(0.38, 0.4, 0.5), R.Color3.new(0.46, 0.49, 0.6)

local film = process.args[1] == "film"
local wanted = process.args[3]
local Data = Sim.module("server", "TitanData")
local Moves = Sim.module("server", "CombatMoves")
Data.FIRST, Data.WARNING, Data.AGAIN = 2, 3, 6
local player, spawnBody = Sim.join("Hero", CF.new(0, 3, 27), { Head = R.Color3.fromRGB(232, 190, 150), All = R.Color3.fromRGB(38, 62, 92) })
local walking = Sim.new("ModuleScript") -- the engine puts it there
walking.Name = "PlayerModule"
walking.Parent = player:FindFirstChild("PlayerScripts")
Sim.start("server", "CombatServer.server.luau")
player:SetAttribute("Entering", nil) -- as if a hero had been picked at the entrance: before that nobody is hurt
Sim.start("client", "CombatClient.client.luau")
local hero = spawnBody()
local root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
if not film then Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 3, 0)) * CF.Angles(math.rad(-6), 0, 0) * CF.new(0, 0, 25) end end
Sim.idle = function() for _, d in hero:GetDescendants() do if d.ClassName == "Motor6D" then d.Transform = CF.identity end end end
Sim.advance(1)

local fails = 0
local function check(what: string, ok: any, extra: any?)
	if not film then print(if ok then "ok  " else "FAIL", what, extra or "") end
	if not ok then fails += 1 end
end
local function errors()
	for _, e in Sim.errors do print("ERROR", e) end
	fails += #Sim.errors
	Sim.errors = {}
end
local function boss(): any return workspace:FindFirstChild(Data.NAME) end
local function people(): number
	local n = 0
	for _, m in workspace:GetChildren() do if m.ClassName == "Model" and m:FindFirstChildOfClass("Humanoid") then n += 1 end end
	return n
end
local function count(): number
	local n = 0
	for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	return n
end
local function sky(): boolean return workspace:FindFirstChild("EclipseSky") ~= nil end
local function hud(name: string): any return player:FindFirstChild("PlayerGui"):FindFirstChild(name) end
local function heal() humanoid.Health = 100 end

errors()
workspace.CurrentCamera.CameraType = R.Enum.CameraType.Custom
Sim.start("server", "TitanServer.server.luau", function(source: string): string -- the test says what he does
	local n
	source, n = string.gsub(source, "local name = choice%[", 'local name = workspace:GetAttribute("Want") or choice[')
	assert(n == 1, "TitanServer has changed")
	return source
end)
Sim.start("client", "TitanClient.client.luau")
local before = people()
local light = lighting.Brightness

if film then
	local far = ({ smash = 17, hole = 24, thorns = 25 } :: any)[wanted] or 28
	if wanted ~= "enter" and wanted ~= "soon" then
		workspace:SetAttribute("Want", if Data.ATTACKS[wanted] then wanted else "stomp")
		while not boss() do Sim.advance(0.5) end
		root.CFrame = CF.new(0, 3, far)
		humanoid.MaxHealth, humanoid.Health = 1e6, 1e6
		if wanted == "roar" then boss():FindFirstChildOfClass("Humanoid").Health = 1000 end
	end
	local length = ({ enter = Data.ENTER + 1, soon = 5, roar = 4, fall = 8, sink = 7 } :: any)[wanted] or (Data.ATTACKS[wanted].time + 1.4)
	require("./film")(Sim, { "film", process.args[2], "titan", wanted, process.args[4] or "15", process.args[5] or "play" }, function() end, function()
		if wanted == "enter" then
			while workspace:GetAttribute("Cutscene") ~= true do Sim.advance(1 / 60) end
		elseif wanted == "fall" then
			boss():FindFirstChildOfClass("Humanoid").Health = 0
		elseif wanted == "sink" then
			Data.STAY = 0
		end
		if wanted == "fall" or wanted == "sink" then
			local n = #Sim.sent
			while true do
				Sim.advance(1 / 60)
				for i = n, #Sim.sent do if Sim.sent[i] and Sim.sent[i][3] == "leave" then return end end
			end
		elseif wanted ~= "enter" and wanted ~= "soon" then
			local n = #Sim.sent
			while true do
				root.CFrame, root.AssemblyLinearVelocity = CF.new(0, 3, far), V3.zero -- the blow before may have thrown him away
				Sim.advance(1 / 60)
				for i = n + 1, #Sim.sent do if Sim.sent[i][3] == "attack" and Sim.sent[i][4] == wanted then return end end
			end
		end
	end, hero, length + 2)
	errors()
	return
end

-- The entrance ---------------------------------------------------------------------------------------------------
Sim.advance(3)
check("one event at a time: the dragon has to wait", workspace:GetAttribute("Event") == "eclipse")
check("the dummies have left the arena", people() < before, `{before} -> {people()}`)
Sim.advance(2.7)
check("everybody watches", workspace:GetAttribute("Cutscene") == true and hud("BossScene").Enabled and workspace.CurrentCamera.CameraType == R.Enum.CameraType.Scriptable)
Sim.advance(1.2)
check("the sky is red", sky() and lighting.Brightness < light, lighting.Brightness)
check("late guests are told", type(workspace:GetAttribute("Eclipse")) == "number")
Sim.advance(10.4)
check("he stands there", boss() ~= nil and boss():FindFirstChildOfClass("Humanoid").Health == Data.HEALTH)
check("the film is over", workspace:GetAttribute("Cutscene") == nil and workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
check("his bar is on the screen", hud("BossHud"):FindFirstChildOfClass("Frame").Visible)
errors()
Sim.advance(3)

-- Every blow ------------------------------------------------------------------------------------------------------
local base = count()
local slow, times = 0, {}
for _, name in { "smash", "stomp", "laser", "meteors", "hole", "thorns" } do
	local a = Data.ATTACKS[name]
	workspace:SetAttribute("Want", name)
	local hits, shown, from = 0, 0, #Sim.sent
	local start, seen = Sim.now, false
	while Sim.now < start + 12 do -- until this blow has been shown once
		heal()
		root.CFrame, root.AssemblyLinearVelocity = CF.new(0, 3, 24), V3.zero
		local clock = os.clock()
		Sim.advance(1 / 60)
		times[name] = math.max(times[name] or 0, os.clock() - clock)
		for i = from + 1, #Sim.sent do
			local s = Sim.sent[i]
			if s[3] == "attack" and s[4] == name then
				if not seen then start = Sim.now - 12 + a.time + 0.4 end
				seen = true
				shown += 1
			end
			if s[3] == "hit" and seen and s[4].attacker == boss() then hits += 1 end
		end
		from = #Sim.sent
	end
	check(`{name}: hits whoever stands still`, seen and hits > 0, `{hits} hits, most parts {count() - base}`)
end
workspace:SetAttribute("Want", "smash")
errors()

-- The camera: further back and looking up while he is near. Roblox turns on from the view of the last frame, so nothing may add up ----------------------------
local camera, Scene, plainLook = workspace.CurrentCamera, Sim.module("client", "UltScene"), Sim.look
local function focus(): Vector3 return root.CFrame.Position + V3.new(0, 1.5, 0) end
local function pitch(): number return math.deg(math.asin(camera.CFrame.LookVector.Y)) end
local function far(): number return (camera.CFrame.Position - focus()).Magnitude end
local function stay(time: number)
	local till = Sim.now + time
	while Sim.now < till do
		heal()
		root.CFrame, root.AssemblyLinearVelocity = CF.new(0, 3, 24), V3.zero
		Sim.advance(1 / 60)
	end
end
workspace:SetAttribute("Want", "stomp")
camera.CFrame = CF.new(focus()) * CF.Angles(math.rad(-13 + 14), 0, 0) * CF.new(0, 0, 28) -- with what he adds
Sim.look = function() return CF.new(focus()) * camera.CFrame.Rotation * CF.new(0, 0, 12.5) end
Sim.module("client", "CombatFX").shakes = false
stay(4)
check("the camera stands back and looks up", math.abs(pitch() - 1) < 1 and math.abs(far() - 28) < 0.6 and math.abs(camera.FieldOfView - 80) < 1, string.format("%.1f degrees, %.1f studs, view %.0f", pitch(), far(), camera.FieldOfView))
Scene.play(function(age) if age > 1.5 then return nil end return CF.new(0, 30, 60), 50 end)
stay(1)
check("a film takes the camera", camera.CameraType == R.Enum.CameraType.Scriptable and far() > 30)
stay(4)
check("after the film the view is the same", camera.CameraType == R.Enum.CameraType.Custom and math.abs(pitch() - 1) < 1 and math.abs(far() - 28) < 0.6, string.format("%.1f degrees, %.1f studs, view %.0f", pitch(), far(), camera.FieldOfView))
errors()

-- The rage --------------------------------------------------------------------------------------------------------
root.CFrame = CF.new(0, 3, 60)
boss():FindFirstChildOfClass("Humanoid").Health = Data.HEALTH * 0.3
for _ = 1, 8 do heal() Sim.advance(1) end
check("he gets furious", boss():GetAttribute("Rage") == true)
errors()
Sim.advance(2)

-- Beaten -----------------------------------------------------------------------------------------------------------
boss():FindFirstChildOfClass("Humanoid").Health = 0
local gone = 0
for i = 1, 16 do
	heal()
	Sim.advance(0.5)
	if not sky() and gone == 0 then gone = i / 2 end
end
check("beaten: he is gone", boss() == nil and workspace:FindFirstChild("TitanShown") == nil, `after {gone} s`)
check("the camera is as before", math.abs(pitch() + 13) < 1 and math.abs(far() - 12.5) < 0.3 and math.abs(camera.FieldOfView - 70) < 1, string.format("%.1f degrees, %.1f studs, view %.0f", pitch(), far(), camera.FieldOfView))
Sim.look = plainLook
Sim.module("client", "CombatFX").shakes = true
check("the old sky is back", not sky() and math.abs(lighting.Brightness - light) < 0.01 and workspace:GetAttribute("Eclipse") == nil)
Sim.advance(4)
check("the dummies are back", people() == before, people())
check("the dragon may come", workspace:GetAttribute("Event") == nil or workspace:GetAttribute("Event") == "eclipse")
errors()

-- He comes again, nobody beats him ---------------------------------------------------------------------------------
Data.STAY = 6
workspace:SetAttribute("Want", "stomp")
local left = false
while workspace:GetAttribute("Event") ~= "eclipse" do Sim.advance(0.5) end
Data.AGAIN = 1e6
for _ = 1, 70 do
	heal()
	Sim.advance(0.5)
	for i = #Sim.sent, math.max(#Sim.sent - 40, 1), -1 do if Sim.sent[i][3] == "leave" and Sim.sent[i][4] == false then left = true end end
	if left and workspace:GetAttribute("Event") == nil then break end
end
check("nobody beat him: he sinks back", left and boss() == nil and not sky())
Sim.advance(12)
check("nothing is left behind", workspace:FindFirstChild("TitanShown") == nil and not sky(), `{count()} parts, {workspace:FindFirstChild("TitanShown")}, {sky()}`)
errors()

-- Called and sent away by the owner of the game (AdminServer) ------------------------------------------------------
Data.STAY = 1e6
Sim.advance(3)
check("he does not come by himself", workspace:GetAttribute("Event") == nil)
workspace:SetAttribute("Call", "eclipse")
Sim.advance(1)
check("he comes when he is called", workspace:GetAttribute("Event") == "eclipse" and workspace:GetAttribute("Call") == nil)
workspace:SetAttribute("Dismiss", true)
Sim.advance(Data.WARNING + 1)
check("called off before he is here", workspace:GetAttribute("Event") == nil and workspace:GetAttribute("Dismiss") == nil and boss() == nil and not sky())
workspace:SetAttribute("Call", "eclipse")
for _ = 1, 60 do
	heal()
	Sim.advance(0.5)
	if boss() then break end
end
heal()
Sim.advance(4)
check("he fights", boss() ~= nil and workspace:GetAttribute("Event") == "eclipse")
workspace:SetAttribute("Dismiss", true)
for _ = 1, 60 do
	heal()
	Sim.advance(0.5)
	if workspace:GetAttribute("Event") == nil then break end
end
check("sent away: he sinks back", boss() == nil and workspace:GetAttribute("Event") == nil and workspace:GetAttribute("Dismiss") == nil and not sky())
Sim.advance(6)
check("the dummies are back again", people() == before, people())
errors()
local worst = {}
for name, t in times do table.insert(worst, `{name} {math.round(t * 1000)} ms`) end
print("slowest frame of the pretend world:", table.concat(worst, ", "))
print(if fails == 0 then "all good" else `{fails} FAILED`)
if fails > 0 then process.exit(1) end
