-- The first minutes of a newcomer with the real scripts in the pretend world: trial, dark moment, own base, all tasks. Run from aura/:
--   lune run tests/first.luau [HERO]                       all checks (PLACE as in abilities.luau)
--   lune run tests/first.luau film OUT.json HERO SCENE     a picture for film.mjs. SCENE: island, crowd, gate
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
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
local film = process.args[1] == "film"
local kind = process.args[if film then 3 else 1] or "dragon"
local scene = process.args[4]
local Data, Trial, Heroes = Sim.module("server", "TycoonData"), Sim.module("server", "TrialData"), Sim.module("server", "HeroData")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
Sim.floor = 0
Sim.meadow = film -- the real floor and the day
for _, name in { "CombatServer", "TycoonServer", "IslandServer", "HillServer", "TrialServer" } do Sim.start("server", name .. ".server.luau") end
local player, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0))
player:SetAttribute("Entering", true)
spawnBody()
Layout.install(Sim, Layout.SCREENS[process.env.SCREEN or "pro"])
local function root(): any return player.Character:FindFirstChild("HumanoidRootPart") end
local last = V3.zero
Sim.look = function()
	last = if player.Character and root() then root().CFrame.Position else last
	return CF.new(last + V3.new(0, 3, 0)) * CF.Angles(math.rad(-13), 0, 0) * CF.new(0, 0, 25)
end
for _, name in { "CombatClient", "TycoonClient", "HillClient", "TrialClient" } do Sim.start("client", name .. ".client.luau") end
Sim.advance(1.5)
local combat, trial = storage:FindFirstChild("Combat"), storage:FindFirstChild("Trial")
local function shadows(): { any }
	local list = {}
	for _, m in workspace:GetChildren() do
		local h = m:FindFirstChildOfClass("Humanoid")
		if m.Name == "Тень" and h and h.Health > 0 then table.insert(list, m) end
	end
	return list
end
local function has(): number
	local n = 0
	for _, slot in Heroes.SLOTS do if player:GetAttribute("Has_" .. slot) then n += 1 end end
	return n
end
local function island(): any
	for _, m in workspace:FindFirstChild("Island"):GetChildren() do if string.find(m.Name, "^Trial") then return m end end
	return nil
end
local function saved(): any return Sim.saves.p1 end
local clock0 = os.clock
local spent = 0
local function go(t: number) spent += t Sim.advance(t) end

combat:FireServer(kind)
go(0.6)
if film then
	local o = Trial.origin(player:GetAttribute("Trial"))
	local views = { island = { V3.new(0, 11, 48), V3.new(0, 3, 0) }, high = { V3.new(80, 70, 110), V3.new(0, -4, 0) }, crowd = { V3.new(0, 9, 22), V3.new(0, 3, -12) }, gate = { V3.new(0, 10, -30), V3.new(0, 3, -64) } }
	root().Anchored = true
	if scene == "crowd" then go(15) end
	if scene == "gate" then
		trial:FireServer("skip")
		go(3)
		local base = Data.origin(player:GetAttribute("Base"))
		for _, at in { Data.byId.gen1.pad, Data.COLLECT, Data.byId.gen2.pad, Data.COLLECT, Data.byId.wave.pad } do
			player.Character:PivotTo(base * CF.new(at[1], 3.5, at[2]))
			go(40)
		end
		player.Character:PivotTo(base * CF.new(0, 3.5, -40))
		root().Anchored = true
		go(1)
		o = base
	end
	local v = views[scene]
	Sim.look = function() return CF.lookAt(o * v[1], o * v[2]) end
	workspace.CurrentCamera.FieldOfView = 70
	go(0.5)
	fs.writeFile(process.args[2], serde.encode("json", { fps = 1, frames = { require("./film_shot")(Sim) } }))
	for _, e in Sim.errors do print("ERROR", e) end
	return
end

-- The trial ------------------------------------------------------------------------------------------------------------
local slot = player:GetAttribute("Trial")
check("a newcomer goes to the trial", slot ~= nil)
check("all powers of his element are his", has() == #Heroes.SLOTS, has())
local origin = Trial.origin(slot)
check("he stands on the island", (root().Position - origin.Position).Magnitude < 60)
check("the island is there", island() ~= nil)
check("three shadows", #shadows() == 3, #shadows())
check("his coins are hidden", player.PlayerGui.TycoonGui.Purse.Visible == false)
local gui = player.PlayerGui:FindFirstChild("TrialGui")
check("he reads what to do", gui.Enabled and gui.Order.Title.Text ~= "")
local before = player.Character:FindFirstChildOfClass("Humanoid").Health
for _ = 1, 40 do -- fights as somebody who presses everything
	if #shadows() == 0 or player:GetAttribute("Ult") == 100 then break end
	local s = shadows()[1]
	local at = s:FindFirstChild("HumanoidRootPart").Position
	if not root().Anchored then player.Character:PivotTo(CF.lookAlong(at + V3.new(0, 0, 4), V3.new(0, 0, -1))) end
	combat:FireServer("punch")
	go(0.35)
	combat:FireServer("wave", at)
	go(0.35)
end
print("     first shadows after", spent, "left", #shadows())
check("nothing hurts him", player.Character:FindFirstChildOfClass("Humanoid").Health >= before)
for _ = 1, 160 do if player:GetAttribute("Ult") == 100 and #shadows() >= 5 then break end go(0.1) end
check("the crowd comes and the ultimate is ready", #shadows() >= 5 and player:GetAttribute("Ult") == 100, #shadows())
for _ = 1, 40 do
	if player:GetAttribute("Ult") ~= 100 then break end
	if not root().Anchored then player.Character:PivotTo(origin * CF.new(0, 3.5, 6)) end
	combat:FireServer("ult", origin * V3.new(0, 0, -13))
	go(0.3)
end
check("the ultimate is used", player:GetAttribute("Ult") ~= 100)
local count, used = #shadows(), spent
local left = count
for _ = 1, 300 do
	if not player:GetAttribute("Trial") then break end
	left = #shadows()
	go(0.1)
end
check("the ultimate gets most of them", left <= 2, `{count} -> {left}`)
print(string.format("     ultimate: %d shadows, trial over %.1f s after it, %.1f s in all", count, spent - used, spent))
check("the trial ends by itself", player:GetAttribute("Trial") == nil)
go(1.5)
check("the powers are gone", has() == 0, has())
check("no charge is left", player:GetAttribute("Ult") == 0)
local base = Data.origin(player:GetAttribute("Base"))
check("he stands on his base", (root().Position - base.Position).Magnitude < 60)
check("he has his element", Heroes.modeOf(player.Character) == kind, Heroes.modeOf(player.Character))
check("he is free to move", not root().Anchored and not player.Character:GetAttribute("Stunned"))
check("no coins from the trial", player:GetAttribute("Coins") == 0, player:GetAttribute("Coins"))
go(3)
check("island and shadows are gone", island() == nil and #shadows() == 0, #shadows())
check("the screen is clear again", not gui.Enabled and not player.PlayerGui.TrialDark.Enabled and player.PlayerGui.TycoonGui.Purse.Visible)
check("the save knows it", saved().settings.step == 1)

-- The tasks ------------------------------------------------------------------------------------------------------------
local start = spent
local function stand(at: { number })
	player.Character:PivotTo(base * CF.new(at[1], 3.5, at[2]))
	go(0.5)
end
local function off() player.Character:PivotTo(base * CF.new(0, 3.5, -30)) go(1.2) end
local goal = player.PlayerGui.TycoonGui
local pay = Sim.game:GetService("ServerStorage"):FindFirstChild("TycoonPay")
local WALK = 5 -- seconds on foot between two places
for i, job in Trial.TASKS do
	go(2.2)
	check(`task {i}: {job.text}`, player:GetAttribute("Task") == i, player:GetAttribute("Task"))
	local line = nil
	for _, l in goal:GetDescendants() do if l.ClassName == "TextLabel" and string.find(l.Text, "ЗАДАНИЕ " .. i, 1, true) then line = l.Text end end
	check("     it stands on the screen", line ~= nil, line)
	if job.what == "buy" then
		local item = Data.byId[job.item]
		for _ = 1, 400 do
			if player:GetAttribute("Coins") + player:GetAttribute("Bank") >= item.price then break end
			go(0.5)
		end
		stand(Data.COLLECT)
		off()
		stand(item.pad)
		off()
	elseif job.what == "collect" then
		go(3)
		stand(Data.COLLECT)
		off()
	elseif job.what == "beat" then
		check("     two shadows at the gate", #shadows() == 2, #shadows())
		go(WALK)
		for _ = 1, 60 do
			local s = shadows()[1]
			if not s then break end
			player.Character:PivotTo(CF.lookAlong(s:FindFirstChild("HumanoidRootPart").Position + V3.new(0, 0, 4), V3.new(0, 0, -1)))
			combat:FireServer("punch")
			go(0.35)
		end
	else
		go(WALK * 2)
		pay:Invoke(player, job.what, false)
	end
	go(0.3)
	print(string.format("     done at %d:%02d after the trial, %d coins, +%d/s", (spent - start) // 60, (spent - start) % 60 // 1, player:GetAttribute("Coins"), player:GetAttribute("Income")))
end
check("no task is left", player:GetAttribute("Task") == nil)
go(4)
Sim.leave(player)
go(1)
check("the save keeps that he is through", saved().settings.step == #Trial.TASKS + 1, saved().settings.step)

-- Others -----------------------------------------------------------------------------------------------------------------
Sim.saves.p2 = { coins = 5, items = { "gen1" }, time = 0 }
local old, oldBody = Sim.join("Old", CF.new(0, 3.5, 0), nil, 2)
oldBody()
go(1)
old:SetAttribute("Hero", kind)
go(1)
check("who has played before gets neither trial nor tasks", old:GetAttribute("Trial") == nil and old:GetAttribute("Task") == nil and has() ~= nil)
local a, aBody = Sim.join("A", CF.new(0, 3.5, 0), nil, 3)
local b, bBody = Sim.join("B", CF.new(0, 3.5, 0), nil, 4)
aBody()
bBody()
go(1)
a:SetAttribute("Hero", "ice")
b:SetAttribute("Hero", "wind")
go(1)
check("two at the same time have an island each", a:GetAttribute("Trial") and b:GetAttribute("Trial") and a:GetAttribute("Trial") ~= b:GetAttribute("Trial"))
Sim.leave(a)
go(3)
check("whoever leaves takes only his own along", island() ~= nil and b:GetAttribute("Trial") ~= nil)
check("without a word of him the trial counts as not done", Sim.saves.p3.settings == nil or Sim.saves.p3.settings.step == nil)
go(60)
check("nobody stays there for ever", b:GetAttribute("Trial") == nil and island() == nil and #shadows() == 0)
for _, e in Sim.errors do print("ERROR", e) fails += 1 end
print(if fails == 0 then "\nall good" else `\n{fails} FAILED`)
if fails > 0 then process.exit(1) end
