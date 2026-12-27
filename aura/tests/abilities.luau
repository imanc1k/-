-- Plays every ability of every hero with the real server and client scripts in the pretend world (sim.luau) and checks that nothing goes wrong:
-- no errors, enemies are hurt, everything the effects made is gone afterwards. Run from aura/:
--   lune run tests/abilities.luau [hero]                           all checks
--   lune run tests/abilities.luau film OUT.json atom ult [fps] [view]   writes one ability down for film.mjs
-- PLACE: a place file that holds the models IceLance, DragonHead and Shapes (made by tool/inject, src/boss_place.luau and src/cube_place.luau).
local process, R, fs = require("@lune/process"), require("@lune/roblox"), require("@lune/fs")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage = Sim.game:GetService("ReplicatedStorage")
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep", "RockA", "RockB", "RockC" } do -- film.mjs draws the real shapes
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
for _, item in place:GetService("Lighting"):GetChildren() do if item.ClassName == "BloomEffect" then Sim.import(item, Sim.game:GetService("Lighting")) end end
local island = process.env.ISLAND -- with the real map round him: ISLAND=1, or the heroes of the other bases: ISLAND=dragon,ice
if not island then
	local shop = Sim.new("RemoteEvent") -- of the tycoon, which does not run here
	shop.Name = "Tycoon"
	shop.Parent = storage
end
Sim.modules()

local CLOTHES = { dragon = R.Color3.fromRGB(70, 30, 26), ice = R.Color3.fromRGB(38, 62, 92), atom = R.Color3.fromRGB(54, 34, 78), normal = R.Color3.fromRGB(66, 70, 84), demon = R.Color3.fromRGB(44, 16, 26), bolt = R.Color3.fromRGB(40, 40, 78),
	void = R.Color3.fromRGB(22, 34, 84), water = R.Color3.fromRGB(24, 62, 104), earth = R.Color3.fromRGB(84, 62, 44), wind = R.Color3.fromRGB(196, 214, 208), light = R.Color3.fromRGB(86, 74, 78), poison = R.Color3.fromRGB(42, 58, 34) }
local film = process.args[1] == "film"
local wanted = if film then process.args[3] else nil
local player, spawnBody = Sim.join("Hero", CF.new(0, 3, 6), { Head = R.Color3.fromRGB(232, 190, 150), All = CLOTHES[wanted or "normal"] })
Sim.workspace:SetAttribute("DummyRow", -22) -- the distances below were measured with them there
if island then
	Sim.meadow = true -- film_shot.luau draws the real floor and the day
	local items = {}
	for _, item in Sim.module("server", "TycoonData").ITEMS do table.insert(items, item.id) end
	Sim.saves.p1 = { coins = 0, items = items, time = 0 }
	for _, name in { "TycoonServer", "IslandServer", "HillServer" } do Sim.start("server", name .. ".server.luau") end
end
Sim.start("server", "CombatServer.server.luau")
Sim.start("client", "CombatClient.client.luau")
if island then for _, name in { "TycoonClient", "HillClient" } do Sim.start("client", name .. ".client.luau") end end
if process.env.AURA then Sim.start("client", "AuraClient.client.luau") end
if process.env.COSTUME then
	Sim.start("server", "CostumeServer.server.luau")
	Sim.start("client", "CostumeClient.client.luau")
end
local Moves, Heroes = Sim.module("client", "CombatMoves"), Sim.module("client", "HeroData")
local hero = spawnBody()
local root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
if island then
	Sim.advance(1)
	player:SetAttribute("Hero", wanted or "dragon")
end
for _, slot in Heroes.SLOTS do player:SetAttribute("Has_" .. slot, true) end
for kind in Heroes.list do player:SetAttribute("Own_" .. kind, true) end
if not film then -- the cursor lies where the hero looks
	Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 3, 0)) * CF.Angles(math.rad(-13), 0, 0) * CF.new(0, 0, 25) end
end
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
for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChildOfClass("Humanoid") then table.insert(dummies, m) end end
while #dummies > 3 do table.remove(dummies) end -- not the one in the dojo of the base
local function reset(kind: string, name: string?) -- the hero in front of the plain dummy; what works around him needs him near
	local tags = Sim.game:GetService("CollectionService")
	for other, h in Heroes.list do if other ~= kind then tags:RemoveTag(hero, h.tag) end end
	if kind ~= "normal" and not tags:HasTag(hero, Heroes.list[kind].tag) then tags:AddTag(hero, Heroes.list[kind].tag) end
	local p = if name and kind ~= "normal" then Heroes.list[kind].powers[name] else nil
	local near = p and p.hit and (p.range == 0 and not p.length or (kind == "poison" or kind == "earth") and (name == "four" or name == "skill") or kind == "bolt" and name == "skill" or kind == "light" and name == "skill")
	root.CFrame, root.AssemblyLinearVelocity, humanoid.Health = CF.new(0, 3, if near then -14 else 6), V3.zero, 100
	player:SetAttribute("Ult", Moves.ult.need)
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:GetAttribute("Peaceful") == false then m:SetAttribute("Stunned", true) end end -- a blow of a dummy would break off the cast
end
local function count(): number -- what the effects have in the world right now
	local n = 0
	for _, d in Sim.workspace:GetDescendants() do if d.Parent.Name == "ShapeSpecks" then continue end if d.ClassName == "Part" or d.ClassName == "MeshPart" or d.ClassName == "WedgePart" or d.ClassName == "CornerWedgePart" then n += 1 end end
	return n
end
local function particles(): number
	local n = 0
	for _, e in Sim.effects() do if e.ClassName == "ParticleEmitter" then n += #e._list end end
	return n
end
local function press(name: string) -- the button on the screen; the ultimate goes past the aiming
	local gui = player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui")
	local button = gui:FindFirstChild(if name == "ult" then "Ult" else name)
	if name == "ult" then
		local input = Sim.new("InputObject")
		input.UserInputType = R.Enum.UserInputType.Touch
		input.Position = V3.new(600, 500, 0)
		button.InputBegan:Fire(input)
		Sim.advance(0.1)
		local drag = process.env.DRAG -- "x,y" in pixels: aims somewhere else than at the nearest enemy
		if drag then
			local x, y = string.match(drag, "(%-?%d+),(%-?%d+)")
			input.Position = V3.new(600 + tonumber(x) :: number, 500 + tonumber(y) :: number, 0)
			Sim.game:GetService("UserInputService").InputChanged:Fire(input)
		end
		Sim.game:GetService("UserInputService").InputEnded:Fire(input)
	else
		button.Activated:Fire()
	end
end
local function strike() -- one blow of the fists
	local input = Sim.new("InputObject")
	input.UserInputType = R.Enum.UserInputType.MouseButton1
	Sim.game:GetService("UserInputService").InputBegan:Fire(input, false)
	Sim.game:GetService("UserInputService").InputEnded:Fire(input, false)
end
local function steerBy(x: number, y: number) -- the mouse moves
	local input = Sim.new("InputObject")
	input.UserInputType, input.Delta = R.Enum.UserInputType.MouseMovement, V3.new(x, y, 0)
	Sim.game:GetService("UserInputService").InputChanged:Fire(input)
end
local function lengthOf(kind: string, name: string): number
	local p = kind ~= "normal" and Heroes.list[kind].powers[name]
	if p and p.hit then return p.impact + (p.time or 0) + (p.stay or 0) + (p.after or 0) + (p.trail or 0) + 3.4 end
	return ({ wave = 6, rain = 9.5, skill = 8, ult = 16 } :: any)[name]
end
local function hurtSince(from: number): (number, number)
	local hits, total = 0, 0
	for i = from, #Sim.sent do
		local s = Sim.sent[i]
		if s[3] == "hit" and (s[4].attacker == hero or s[4].kind == "clone") then hits, total = hits + 1, total + s[4].damage end
	end
	return hits, total
end

if film then
	require("./film")(Sim, process.args, function()
		reset(wanted)
		if process.env.COSTUME then
			player:SetAttribute("Costume", true)
			player:SetAttribute("Hero", wanted)
			if process.env.COSTUME == "bare" then -- without his aura, to see nothing but the clothes
				Sim.game:GetService("CollectionService"):RemoveTag(hero, Heroes.list[wanted].tag)
			end
			Sim.advance(4) -- he stands still again
		end
		if process.env.MORTAL then -- the training dummy that never dies would spoil the film of an ultimate
			for _, m in dummies do m:FindFirstChildOfClass("Humanoid"):SetAttribute("Immortal", nil) end
		end
		if process.env.CROWD then -- all of them in one place; CROWD=11: ten studs nearer than CROWD=1
			for i, m in dummies do
				local r = m:FindFirstChild("HumanoidRootPart")
				r.CFrame, r.Anchored = CF.new(({ 0, -4.5, 4 })[i], 3, ({ -22, -25, -26 })[i] + tonumber(process.env.CROWD) - 1) * CF.Angles(0, math.pi, 0), true
			end
		end
		if process.env.FIGHT then player:SetAttribute("Entering", nil) end -- who still chooses his hero cannot be struck
		if process.env.FIGHT then -- the plain dummy stands right before him and begins to strike so many seconds before the film
			root.CFrame = CF.new(0, 3, -14)
			for i, m in dummies do
				local r = m:FindFirstChild("HumanoidRootPart")
				r.CFrame, r.Anchored = if m.Name == "Обычный" then CF.new(0, 3, -18.6) * CF.Angles(0, math.pi, 0) else CF.new(-14 * i, 3, -40), true
			end
		end
		if process.env.LOOT then for _, m in dummies do m:SetAttribute("LastPower", process.env.LOOT) end end -- "dragon_rain": what the thief takes from them
		Sim.advance(3)
		if process.env.FIGHT then
			for _, m in dummies do if m.Name == "Обычный" then m:FindFirstChild("HumanoidRootPart").Anchored = false m:SetAttribute("Stunned", nil) end end
			Sim.advance(tonumber(process.env.FIGHT))
		end
	end, function(name: string)
		if not process.env.PLAIN then press(name) end -- PLAIN=1: only what BLOWS and WALK do
		if process.env.CROWD and not process.env.STILL then for _, m in dummies do m:FindFirstChild("HumanoidRootPart").Anchored = false end end -- so that somebody can be seized
		if process.env.FLY then -- "x,y,x,y...": pixels the mouse goes every half second, for the dragon somebody steers
			local list = string.split(process.env.FLY, ",")
			Sim.task.spawn(function()
				Sim.task.wait(1)
				for i = 1, #list, 2 do
					for _ = 1, 15 do
						steerBy(tonumber(list[i]) :: number / 15, tonumber(list[i + 1]) :: number / 15)
						Sim.task.wait(1 / 30)
					end
				end
			end)
		end
		for _, after in string.split(process.env.AGAIN or "", ",") do if after ~= "" then Sim.task.delay(tonumber(after), press, name) end end -- presses again after so many seconds
		if process.env.WALK then -- "from,to,speed": he walks ahead between these seconds, in a bow
			local w = string.split(process.env.WALK, ",")
			Sim.task.delay(tonumber(w[1]), function()
				local t = tonumber(w[1]) :: number
				while t < (tonumber(w[2]) :: number) do
					local dt = Sim.task.wait()
					t += dt
					root.CFrame *= CF.Angles(0, math.sin(t * 2.2) * dt * 1.1, 0) * CF.new(0, 0, -(tonumber(w[3]) :: number) * dt)
				end
			end)
		end
		if process.env.USE then Sim.task.delay(tonumber(process.env.USE), press, "Stolen") end -- after so many seconds he uses what he has taken
		for _, after in string.split(process.env.BLOWS or "", ",") do if after ~= "" then Sim.task.delay(tonumber(after), strike) end end
	end, hero, lengthOf(wanted :: string, process.args[4]))
	for _, e in Sim.errors do print("ERROR", e) end
	return
end

-- The decay: his enemy loses an arm or a leg; the button rests until one of the two has died.
local function decay()
	local mortal: any = function()
		for _, m in Sim.workspace:GetChildren() do
			local h = m.ClassName == "Model" and m ~= hero and m:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and not h:GetAttribute("Immortal") and not m:GetAttribute("Radius") then return m, h end
		end
	end
	local function lost(m: any): string?
		for _, name in { "RightArm", "LeftArm", "RightLeg", "LeftLeg" } do if m:GetAttribute("Lost" .. name) then return name end end
		return nil
	end
	local function use(): (any, any)
		reset("atom", "rain")
		local m, h = mortal()
		h.Health = h.MaxHealth
		local at = m:FindFirstChild("HumanoidRootPart").Position
		root.CFrame = CF.lookAt(at + V3.new(0, 0, 9), at)
		Sim.advance(0.1)
		press("rain")
		return m, h
	end
	if Heroes.waits(hero, "atom", "rain") then -- from the test before
		local _, first = mortal()
		first.Health = 0
		Sim.advance(6)
	end
	local m, h = use()
	Sim.advance(2)
	check("decay: both stand still, the film runs", m:GetAttribute("Held") == true and hero:GetAttribute("Held") == true and Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Scriptable)
	Sim.advance(5)
	local limb = lost(m)
	local faint = 0
	for _, part in m:GetChildren() do if part:IsA("BasePart") and part:GetAttribute("Decayed") and part.Transparency == 1 and part:FindFirstChild("DecayGlow") then faint += 1 end end
	check("decay: one limb is gone, a shape of light stays", limb ~= nil and faint > 0, `{limb}, {faint} parts`)
	check("decay: both are free again", not m:GetAttribute("Held") and not hero:GetAttribute("Held") and not root.Anchored)
	check("decay: the camera is back", Sim.workspace.CurrentCamera.CameraType ~= R.Enum.CameraType.Scriptable)
	Sim.advance(25)
	check("decay: rests as long as his enemy lives", hero:GetAttribute("Decay") == true and Heroes.waits(hero, "atom", "rain"))
	local sent = #Sim.sent + 1
	press("rain")
	Sim.advance(1)
	local again = false
	for i = sent, #Sim.sent do if Sim.sent[i][3] == "cast" then again = true end end
	check("decay: cannot be used meanwhile", not again)
	if limb and string.find(limb, "Leg") then check("decay: slower on one leg", (h:GetAttribute("Pace") or 16) < (h:GetAttribute("Speed") or 16)) end
	h.Health = 0
	Sim.advance(0.5)
	check("decay: ready again when he has died", not Heroes.waits(hero, "atom", "rain"))
	Sim.advance(6)
	m, h = use()
	Sim.advance(1.5)
	m:Destroy()
	Sim.advance(6)
	check("decay: his enemy has left: ready, the hero is free, the camera is back", not Heroes.waits(hero, "atom", "rain") and not root.Anchored and Sim.workspace.CurrentCamera.CameraType ~= R.Enum.CameraType.Scriptable, `{hero:GetAttribute("Decay")} {root.Anchored} {Sim.workspace.CurrentCamera.CameraType}`)
	check("decay: no errors", #Sim.errors == 0, Sim.errors[1])
end

-- The atom ultimate tells a story: whoever stands there is lifted into the glass cube, shrinks with it and does not survive it.
local function story()
	local remote = storage:FindFirstChild("Combat")
	local NAMED, NAMELESS = R.Enum.HumanoidDisplayDistanceType.Viewer, R.Enum.HumanoidDisplayDistanceType.None
	local sign, line = Sim.new("BillboardGui"), Sim.new("TextLabel") -- something written over the arena
	sign.Enabled = true
	line.Parent, sign.Parent = sign, Sim.workspace
	local function names(): { any }
		local list = {}
		for _, m in Sim.workspace:GetChildren() do
			local h = m.ClassName == "Model" and m:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then table.insert(list, h) end
		end
		return list
	end
	local function throw(name: string, immortal: boolean, crowd: number, far: number)
		reset("atom", "ult")
		local target: any, others = nil, {}
		for _, m in Sim.workspace:GetChildren() do
			local h = m.ClassName == "Model" and m ~= hero and m:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then continue end
			if (h:GetAttribute("Immortal") == true) == immortal and not target then target = m else table.insert(others, m) end
		end
		local body, h = target:FindFirstChild("HumanoidRootPart"), target:FindFirstChildOfClass("Humanoid")
		local home = body.CFrame
		root.CFrame = CF.lookAt(home.Position + V3.new(0, 0, far), home.Position)
		for i = 1, crowd do -- they stay until the cube takes them
			local r = others[i]:FindFirstChild("HumanoidRootPart")
			r.CFrame, r.Anchored = home + V3.new(4 * i, 0, 3), true
		end
		local caged, high, small, most, film_, clean, closed = 0, 0, 1, 0, false, true, 0
		for _, one in names() do one.DisplayDistanceType = NAMED end
		press("ult")
		Sim.advance(9, function()
			local n = 0
			for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m:GetAttribute("Caged") then n += 1 end end
			most = math.max(most, n)
			local bars = player:FindFirstChild("PlayerGui"):FindFirstChild("UltScene")
			if bars then closed = math.max(closed, bars:FindFirstChildOfClass("Frame").Size.Y.Scale) end
			if Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Scriptable then
				film_ = true
				if sign.Enabled or h.DisplayDistanceType ~= NAMELESS then clean = false end
			end
			if not target.Parent then return end
			if target:GetAttribute("Caged") then caged += 1 end
			high, small = math.max(high, body.CFrame.Position.Y - home.Position.Y), math.min(small, target:GetScale())
		end)
		check(`{name}: lifted into the cube`, caged > 60 and high > 2.5, string.format("%.1f studs", high))
		check(`{name}: shrinks with it`, small < 0.45, string.format("to %.2f", small))
		check(`{name}: all of them`, most == crowd + 1, `{most} caught`)
		check(`{name}: the camera shows it, nothing is written in the picture`, film_ and clean)
		check(`{name}: glides back to the living hero, the screen never closes`, closed > 0.05 and closed < 0.1, string.format("bars %.2f", closed))
		if immortal then
			Sim.advance(4)
			local shown = target:FindFirstChild("Head").LocalTransparencyModifier == 0
			check(`{name}: an immortal one is back`, target.Parent and target:GetScale() == 1 and shown and not body.Anchored and not target:GetAttribute("Caged") and (body.CFrame.Position - home.Position).Magnitude < 18, -- it may be after the hero already
				string.format("scale %.2f, shown %s, anchored %s, %.1f studs away", target:GetScale(), tostring(shown), tostring(body.Anchored), (body.CFrame.Position - home.Position).Magnitude))
		else
			check(`{name}: dead`, h.Health <= 0)
			Sim.advance(4)
		end
		local camera = Sim.workspace.CurrentCamera
		check(`{name}: camera and buttons are back`, camera.CameraType == R.Enum.CameraType.Custom and player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui").Enabled and not player:FindFirstChild("PlayerGui"):FindFirstChild("UltScene"))
		local back = sign.Enabled
		for _, one in names() do if one.DisplayDistanceType == NAMELESS then back = false end end
		check(`{name}: names and signs are back`, back)
		Sim.advance(4)
	end
	throw("cube", false, 0, 18)
	throw("cube, immortal", true, 0, 18)
	throw("cube, crowd", false, 2, 18)
	throw("cube, from far away", false, 0, 50)

	-- the own hero is the one inside: another player threw it
	reset("atom", "ult")
	local other = dummies[1]
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero then other = m end end
	local place_ = V3.new(root.CFrame.Position.X, 0, root.CFrame.Position.Z)
	local _, height = Moves.cube(1)
	remote:FireAllClients("power", other, "atom", "ult", CF.new(place_))
	Sim.advance(0.55)
	root.Anchored = true
	remote:FireAllClients("cage", other, { { target = hero, from = root.CFrame, seat = CF.new(place_ + V3.new(0, height, 0)) } })
	local small, film_ = 1, false
	Sim.advance(6, function()
		small = math.min(small, hero:GetScale())
		if Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Scriptable then film_ = true end
	end)
	root.Anchored = false
	Sim.advance(8)
	check("inside oneself: shrinks and is seen", small < 0.45 and film_)
	check("inside oneself: everything is back", hero:GetScale() == 1 and hero:FindFirstChild("Head").LocalTransparencyModifier == 0 and Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)

	-- and this time it kills: the film goes on from outside until there is a new body at the base, nobody looks out of the middle of the vortex
	reset("atom", "ult")
	Sim.advance(1)
	remote:FireAllClients("power", other, "atom", "ult", CF.new(place_))
	Sim.advance(0.55)
	root.Anchored = true
	remote:FireAllClients("cage", other, { { target = hero, from = root.CFrame, seat = CF.new(place_ + V3.new(0, height, 0)) } })
	Sim.advance(Moves.powers.atom.ult.time - 0.55 + 0.1)
	root.Anchored = false
	humanoid.Health = 0
	local camera, near, always = Sim.workspace.CurrentCamera, math.huge, true
	Sim.advance(5, function()
		near = math.min(near, ((camera.CFrame.Position - place_) * V3.new(1, 0, 1)).Magnitude)
		if camera.CameraType ~= R.Enum.CameraType.Scriptable then always = false end
	end)
	check("dead inside: the film goes on until the new body is there", always)
	check("dead inside: never looks out of the vortex", near > 30, string.format("%.1f studs from its middle", near))
	hero:Destroy()
	hero = spawnBody()
	root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
	hero:PivotTo(CF.new(140, 3, 90))
	local flown = 0
	Sim.advance(1.5, function() -- cuts to the base, does not fly over there through the buildings
		local a, b = (camera.CFrame.Position - place_).Magnitude, (camera.CFrame.Position - root.CFrame.Position).Magnitude
		if a > 75 and b > 45 then flown += 1 end
	end)
	check("dead inside: the camera is with the new body", camera.CameraType == R.Enum.CameraType.Custom and (camera.CFrame.Position - root.CFrame.Position).Magnitude < 45 and flown == 0,
		string.format("%.1f studs away, %d frames on the way", (camera.CFrame.Position - root.CFrame.Position).Magnitude, flown))
	check("dead inside: the camera follows the new body, not the dead one", camera.CameraSubject == humanoid)
	check("dead inside: the buttons are back", player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui").Enabled and not player:FindFirstChild("PlayerGui"):FindFirstChild("UltScene"))
	hero:PivotTo(CF.new(0, 3, 6))
	Sim.advance(4)
	for _, e in Sim.errors do print("ERROR", e) end
	check("cube: no errors", #Sim.errors == 0)
	Sim.errors = {}
end

-- A finger holds the button of the ultimate and shows the place by dragging; dragged back to the start nothing happens.
local function finger(kind: string)
	local input_ = Sim.game:GetService("UserInputService")
	local button = player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui"):FindFirstChild("Ult")
	local function drag(x: number, y: number, back: boolean?): (any, any)
		reset(kind, "ult")
		Sim.advance(0.2)
		local from, sent = root.CFrame.Position, #Sim.sent + 1
		local touch = Sim.new("InputObject")
		touch.UserInputType, touch.Position = R.Enum.UserInputType.Touch, V3.new(600, 300, 0)
		button.InputBegan:Fire(touch)
		for _, step in if back then { 1, 0.02 } else { 0.4, 1 } do
			Sim.advance(0.1)
			touch.Position = V3.new(600 + x * step, 300 + y * step, 0)
			input_.InputChanged:Fire(touch)
		end
		Sim.advance(0.1)
		local mark = Sim.module("client", "UltAim").state()
		input_.InputEnded:Fire(touch)
		Sim.advance(2.5) -- until the hero lets go
		for i = sent, #Sim.sent do
			local s = Sim.sent[i]
			if s[3] == "power" or s[3] == "cast" then
				local at = if s[3] == "power" then s[7].Position else s[7].at
				Sim.advance(lengthOf(kind, "ult"))
				return (at - from) * V3.new(1, 0, 1), mark
			end
		end
		return nil, mark
	end
	local reach = Moves.ult.range
	local right, up, half = drag(140, 0), drag(0, -140), drag(0, -55)
	check("finger: to the right", right and right.X > reach * 0.9 and math.abs(right.Z) < reach * 0.2, right)
	check("finger: ahead", up and up.Z < -reach * 0.9 and math.abs(up.X) < reach * 0.2, up)
	check("finger: a shorter way", half and half.Z < -reach * 0.3 and half.Z > -reach * 0.7, half)
	local none, mark = drag(140, 0, true)
	check("finger: back to the start calls it off", none == nil and mark == "cancel" and player:GetAttribute("Ult") >= Moves.ult.need, mark)
	for _, e in Sim.errors do print("ERROR", e) end
	check("finger: no errors", #Sim.errors == 0)
	Sim.errors = {}
end

-- The dragon the player steers: he goes where the mouse points, seizes one, carries him and blows up; hurting the hero puts him out.
local function ride()
	local p = Heroes.list.dragon.powers.five
	local first = Heroes.index("five")
	local camera = Sim.workspace.CurrentCamera
	local function call(turned: boolean)
		reset("dragon")
		root.CFrame, root.AssemblyLinearVelocity = CF.new(0, 3, 10), V3.zero
		Sim.advance(p.cd + 1)
		root.CFrame, humanoid.Health = CF.new(0, 3, 10) * CF.Angles(0, if turned then math.pi else 0, 0), 100
		press("five")
		Sim.advance(p.impact + 0.15)
	end
	local function seen(from: number): (number, number, any, Vector3?)
		local bites, blasts, eaten, last = 0, 0, nil, nil
		for i = from, #Sim.sent do
			local s = Sim.sent[i]
			if s[3] == "hit" and s[4].index == first then bites += 1 elseif s[3] == "hit" and s[4].index == first + 1 then blasts += 1 end
			if s[3] == "cue" and s[7] == "eat" then eaten = s[8] elseif s[3] == "cue" and (s[7] == "at" or s[7] == "over") then last = s[8] end
		end
		return bites, blasts, eaten, last
	end
	local sent = #Sim.sent + 1
	call(false)
	check("ride: the hero is busy and stands", hero:GetAttribute("Riding") == true and humanoid:GetAttribute("Pace") == 0)
	check("ride: the camera is with the dragon", camera.CameraType == R.Enum.CameraType.Scriptable)
	local carried, prey, away = false, nil, 0
	for _ = 1, 80 do
		Sim.advance(0.1)
		local _, _, eaten = seen(sent)
		prey = eaten or prey
		if prey and prey:GetAttribute("Held") then
			carried = true
			away = math.max(away, prey:FindFirstChild("HumanoidRootPart").Position.Y)
		end
		if not hero:GetAttribute("Riding") then break end
	end
	Sim.advance(0.3)
	local bites, blasts = seen(sent)
	check("ride: he seizes somebody", prey ~= nil and carried)
	check("ride: bite and blast", bites == 1 and blasts >= 1, `{bites} {blasts}`)
	check("ride: then he is free", prey and not prey:GetAttribute("Held") and not prey:FindFirstChild("HumanoidRootPart").Anchored)
	check("ride: the hero can go on", hero:GetAttribute("Riding") == nil and humanoid:GetAttribute("Pace") == 16, humanoid:GetAttribute("Pace"))
	Sim.advance(1)
	check("ride: the camera is back", camera.CameraType == R.Enum.CameraType.Custom)

	-- turned away from everybody: up and to the side, then the button again
	sent = #Sim.sent + 1
	call(true)
	local _, _, _, a = seen(sent)
	for _ = 1, 20 do steerBy(20, -12) Sim.advance(1 / 30) end
	Sim.advance(0.6)
	local _, _, _, b = seen(sent)
	check("ride: goes where the mouse points", a and b and b.Y > a.Y + 6 and math.abs(b.X - a.X) > 6, `{a} {b}`)
	press("five")
	Sim.advance(0.3)
	check("ride: the second press ends it", hero:GetAttribute("Riding") == nil)
	Sim.advance(0.5)
	local again = #Sim.sent + 1
	press("five")
	Sim.advance(1.5)
	check("ride: then it has to rest", hero:GetAttribute("Riding") == nil and seen(again) == 0)

	-- a cheater: far away at once
	sent = #Sim.sent + 1
	call(true)
	local fly = storage:FindFirstChild("Combat")
	local _, _, _, from = seen(sent)
	for _ = 1, 6 do fly:FireServer("fly", V3.new(0, 3, 400), V3.zAxis) Sim.advance(0.03) end
	local _, _, _, to = seen(sent)
	check("ride: nobody flies faster than he can", (to - from).Magnitude < p.speed * 0.8, (to - from).Magnitude)
	fly:FireServer("fly", V3.new(0 / 0, 3, 0), V3.zAxis)
	humanoid.Health -= p.breaks + 1
	Sim.advance(0.2)
	check("ride: hurting the hero puts him out", hero:GetAttribute("Riding") == nil)
	Sim.advance(3)
	check("ride: no errors", #Sim.errors == 0)
	for _, e in Sim.errors do print("ERROR", e) end
	table.clear(Sim.errors)
end

-- The ultimate of fire: whoever is in the place goes up in the jaws and does not survive it, whoever has run away in time is not touched, the hero rides and stands where he stood.
local function dive()
	local p = Moves.powers.dragon.ult
	reset("dragon", "ult")
	local plain, late
	for _, m in Sim.workspace:GetChildren() do
		if m.ClassName ~= "Model" or m == hero or not m:FindFirstChildOfClass("Humanoid") then continue end
		if m:FindFirstChildOfClass("Humanoid"):GetAttribute("Immortal") then late = m else plain = m end
	end
	local far, body = late:FindFirstChild("HumanoidRootPart"), plain:FindFirstChild("HumanoidRootPart")
	far.CFrame, body.CFrame = CF.new(5, 3, -22), CF.new(0, 3, -22)
	local victim, runner = plain:FindFirstChildOfClass("Humanoid"), late:FindFirstChildOfClass("Humanoid")
	victim.Health = 10
	Sim.advance(0.1)
	local home, sent = root.CFrame.Position, #Sim.sent + 1
	press("ult")
	Sim.advance(0.55 + p.burst - 0.3)
	far.CFrame = CF.new(60, 3, -22) -- away before the dragon comes
	local high, rode, together, alive = 0, 0, 0, true
	Sim.advance(p.time - p.burst, function()
		high, rode = math.max(high, body.Position.Y), math.max(rode, root.Position.Y)
		if root.Position.Y > 100 then together = math.max(together, (root.Position - body.Position).Magnitude) end
		if victim.Health <= 0 and body.Position.Y > 30 then alive = false end
	end)
	check("dive: carried far up into the sky", high > 180 and rode > 180, `{high} {rode}`)
	check("dive: the hero stays with him", together < 25, together)
	check("dive: nobody dies on the way", alive)
	Sim.advance(p.land + 0.6)
	check("dive: nobody survives it", victim.Health <= 0, victim.Health)
	local touched = false
	for i = sent, #Sim.sent do if Sim.sent[i][3] == "hit" and Sim.sent[i][4].target == late then touched = true end end
	check("dive: who has run away is not touched", not touched and runner.Health > 0)
	check("dive: the hero stands where he stood", (root.Position - home).Magnitude < 3 and not root.Anchored and hero:GetAttribute("Held") == nil, (root.Position - home).Magnitude)
	Sim.advance(4)
	check("dive: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("dive: no errors", #Sim.errors == 0)
	Sim.errors = {}
	Sim.advance(4)
end

-- The fire doubles: a part of the health, they fight by themselves, spare their owner and each other, blow up at the second press and go out with him.
local function doubles()
	local p = Heroes.list.dragon.powers.four
	local tags = Sim.game:GetService("CollectionService")
	local function call(at: number)
		reset("dragon")
		root.CFrame, root.AssemblyLinearVelocity, humanoid.Health = CF.new(0, 3, at), V3.zero, 80
		Sim.advance(p.cd + 1)
		humanoid.Health = 80
		press("four")
		Sim.advance(p.impact + p.birth + 0.3)
		return tags:GetTagged("FireClone")
	end
	local function blows(from: number): (number, number, boolean)
		local n, loud, own = 0, 0, false
		for i = from, #Sim.sent do
			local s = Sim.sent[i]
			if s[3] == "hit" then
				if s[4].kind == "clone" then n += 1 end
				if s[4].kind == "dragon" and s[4].index == Heroes.index("four") + 1 then loud += 1 end
				if s[4].target == hero or tags:HasTag(s[4].target, "FireClone") and (s[4].attacker == hero or tags:HasTag(s[4].attacker, "FireClone")) then own = true end
			end
		end
		return n, loud, own
	end
	local sent = #Sim.sent
	local list = call(6)
	check("doubles: two with a part of the health", #list == 2 and list[1]:FindFirstChildOfClass("Humanoid").MaxHealth == 56, `{#list}`)
	check("doubles: no hero's mark on them", list[1] and not tags:HasTag(list[1], "DragonArms"))
	check("doubles: the button knows", hero:GetAttribute("Clones") == 2)
	Sim.advance(4)
	press("wave") -- goes right through them
	Sim.advance(3)
	local n, _, own = blows(sent)
	check("doubles: they hit by themselves", n >= 6, n)
	check("doubles: spare their owner and each other", not own)
	Sim.advance(4)
	check("doubles: gone after their time", #tags:GetTagged("FireClone") == 0 and hero:GetAttribute("Clones") == nil)
	call(6)
	sent = #Sim.sent
	press("four")
	Sim.advance(p.fly + 0.4)
	local _, loud = blows(sent)
	check("doubles: the second press blows both up", loud >= 2 and #tags:GetTagged("FireClone") == 0, loud)
	Sim.advance(1)
	press("four")
	Sim.advance(2)
	check("doubles: then the power has to rest", #tags:GetTagged("FireClone") == 0)
	list = call(40)
	list[1]:FindFirstChildOfClass("Humanoid"):TakeDamage(500)
	Sim.advance(0.5)
	check("doubles: one is beaten, one is left", hero:GetAttribute("Clones") == 1 and #tags:GetTagged("FireClone") == 1)
	tags:RemoveTag(hero, "DragonArms")
	Sim.advance(1)
	check("doubles: they go with the hero", #tags:GetTagged("FireClone") == 0)
	for _, e in Sim.errors do print("ERROR", e) end
	check("doubles: no errors", #Sim.errors == 0)
	Sim.errors = {}
	reset("dragon")
	Sim.advance(p.cd)
end

for _, kind in if process.args[1] then { process.args[1] } else { "normal", table.unpack(Heroes.order) } do
	reset(kind)
	root.CFrame = CF.new(0, 3, 40)
	Sim.advance(4) -- the mode has settled
	local before = count()
	local function names(): { [string]: number }
		local list = {}
		for _, d in Sim.workspace:GetDescendants() do if d:IsA("BasePart") then local k = d:GetFullName() list[k] = (list[k] or 0) + 1 end end
		return list
	end
	local old = names()
	for _, name in Heroes.SLOTS do
		if not Heroes.has(kind, name) or (process.args[2] and process.args[2] ~= name) then continue end
		reset(kind, name)
		Sim.advance(0.1) -- the camera comes along
		local sent, most, dots, swung = #Sim.sent + 1, 0, 0, #Sim.errors
		press(name)
		if kind == "wind" and name == "four" then Sim.task.delay(0.45, press, name) end -- the second press: down
		if kind == "earth" and name == "four" then for i = 1, 5 do Sim.task.delay(0.7 + i * 0.6, strike) end end -- the golem repeats them
		if kind == "poison" and name == "skill" then -- somebody walks into the empty skin
			Sim.task.delay(1.2, function()
				local skin, dummy = Sim.workspace:FindFirstChild("ShedSkin"), Sim.workspace:FindFirstChild("Бессмертный")
				if not (skin and dummy) then return end
				local body = dummy:FindFirstChild("HumanoidRootPart")
				local home = body.CFrame
				body.CFrame = skin:GetPivot() * CF.new(2, 0, 0)
				Sim.task.delay(1, function() body.CFrame = home end)
			end)
		end
		if kind == "bolt" and name == "wave" then Sim.task.delay(1.4, press, name) end -- the bolt into the rod
		if kind == "bolt" and name == "rain" then for i = 1, 2 do Sim.task.delay(0.2 + i * 0.7, press, name) end end -- the other beats
		if kind == "light" and name == "rain" then Sim.task.delay(1.6, press, name) end -- the feathers come home
		if kind == "light" and name == "skill" then for i = 1, 2 do Sim.task.delay(0.1 + i * 0.6, press, name) end end -- the other two lines
		if kind == "light" and name == "four" then for i = 1, 4 do Sim.task.delay(0.6 + i * 0.7, strike) end end -- something for the scales
		if kind == "light" and name == "five" then Sim.task.delay(1.6, press, name) end -- the glass flies
		if kind == "demon" and name == "wave" then Sim.task.delay(1.4, press, name) end -- he throws him
		if kind == "demon" and name == "rain" then for i = 1, 3 do Sim.task.delay(0.6 + i * 0.7, press, name) end end -- squeezes the heart
		if kind == "demon" and name == "skill" then Sim.task.delay(2, press, name) end -- back through the gates
		if kind == "demon" and name == "five" then for i = 1, 5 do Sim.task.delay(0.9 + i * 0.7, strike) end end -- blows of the true form
		if kind == "ice" and name == "rain" then for i = 1, 6 do Sim.task.delay(0.8 + i * 0.4, press, name) end end -- each press sends one spear off
		Sim.advance(lengthOf(kind, name), function()
			most = math.max(most, count() - before)
			dots = math.max(dots, particles())
		end)
		local hits, total = hurtSince(sent)
		check(`{kind} {name}: hits`, hits > 0 or kind == "void" and name == "five", `{hits} hits, {total} damage, at most {most} parts and {dots} particles`)
		check(`{kind} {name}: no errors`, #Sim.errors == swung)
		root.CFrame = CF.new(0, 3, 40) -- away from the dummies: they strike whoever stands near
		Sim.advance(6)
		check(`{kind} {name}: all gone`, math.abs(count() - before) <= 2, `{count() - before} parts left`)
		if process.env.LEFT then -- what is there now and was not before
			for k, n in names() do if n > (old[k] or 0) then print("   left", n - (old[k] or 0), k) end end
		end
		for _, e in Sim.errors do print("ERROR", e) end
		Sim.errors = {}
	end
	if kind == "atom" and not process.args[2] then story() end
	if kind == "atom" and (not process.args[2] or process.args[2] == "rain") then decay() end
	if kind == "dragon" and not process.args[2] then doubles() ride() end
	if kind == "dragon" and (not process.args[2] or process.args[2] == "ult") then dive() end
	if (kind == "dragon" or kind == "demon") and (not process.args[2] or process.args[2] == "ult") then finger(kind) end
end

-- The powers of the ice hero that go on after the press: the wave, the spears, the mirrors, the ball, the snap of his fingers.
local function ice()
	local list = Heroes.list.ice.powers
	local function call(slot: string, z: number)
		reset("ice")
		Sim.advance(list[slot].cd + 1)
		reset("ice")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, m in Sim.workspace:GetChildren() do -- nobody is weak from the test before
			local h = m ~= hero and m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		press(slot)
		Sim.advance(Moves.get("ice", Heroes.index(slot)).impact + 0.1)
		return #Sim.sent
	end
	local function hits(from: number, slot: string): (number, number)
		local first, last = 0, 0
		for i = from, #Sim.sent do
			local s = Sim.sent[i]
			if s[3] == "hit" and s[4].index == Heroes.index(slot) then first += 1 elseif s[3] == "hit" and s[4].index == Heroes.index(slot) + 1 then last += 1 end
		end
		return first, last
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		for _, m in dummies do if m:GetAttribute("Held") then check(`{what}: nobody is left held`, false, m.Name) end end
	end
	local from = call("wave", 26)
	local start = root.Position
	check("surf: he rides", hero:GetAttribute("Surfing") == true)
	Sim.advance(0.8)
	check("surf: forward and high", start.Z - root.Position.Z > 15 and root.Position.Y > 5, root.Position)
	press("wave")
	Sim.advance(0.15)
	check("surf: the second press ends it", hero:GetAttribute("Surfing") == nil)
	Sim.advance(1.5)
	local a, b = hits(from, "wave")
	check("surf: hits", a + b > 0, `{a} {b}`)
	check("surf: back on the floor", root.Position.Y < 4.5, root.Position)
	loose("surf")
	from = call("rain", 14)
	check("spears: six", hero:GetAttribute("Spears") == 6, hero:GetAttribute("Spears"))
	Sim.advance(0.5)
	for i = 1, 6 do
		press("rain")
		Sim.advance(0.5)
		if i == 5 then check("spears: one is left", hero:GetAttribute("Spears") == 1, hero:GetAttribute("Spears")) end
	end
	a, b = hits(from, "rain")
	check("spears: five and a big one", a >= 5 and b >= 1 and hero:GetAttribute("Spears") == nil, `{a} {b}`)
	from = call("skill", 14)
	Sim.advance(0.7)
	check("mirrors: he is held by his own power", hero:GetAttribute("Held") ~= nil and root.Anchored)
	Sim.advance(4)
	a, b = hits(from, "skill")
	check("mirrors: four strikes and the burst", a >= 4 and b >= 1, `{a} {b}`)
	loose("mirrors")
	from = call("four", 30)
	Sim.advance(3)
	a, b = hits(from, "four")
	check("ball: takes along and bursts", a >= 1 and b >= 1, `{a} {b}`)
	loose("ball")
	from = call("five", -10)
	Sim.advance(3)
	a, b = hits(from, "five")
	check("sword: two cuts and the ground", a >= 2 and b >= 1, `{a} {b}`)
	from = call("ult", 20)
	Sim.advance(1.2)
	local statues = {}
	for _, m in dummies do if m:GetAttribute("Held") then table.insert(statues, m) end end
	check("snap: statues", #statues > 0)
	Sim.advance(Moves.SNAP.snap - 0.6)
	for _, m in statues do
		if m.Name == "Бессмертный" then continue end
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`snap: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h.Health >= h.MaxHealth * 0.5, h and h.Health)
	end
	Sim.advance(3)
	loose("snap")
	check("snap: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("ice: no script errors", #Sim.errors == 0)
	Sim.errors = {}
end
if (process.args[1] or "ice") == "ice" and not process.args[2] then ice() end

-- The powers of the wind hero: the hawk, the place without air, the blows in the sky, the flight, the finger, the way above the clouds.
local function wind()
	local list = Heroes.list.wind.powers
	local fixed, dummies = {}, {} -- some of the first ones have died, others stand there now
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for _, m in dummies do -- so that they can be seized
		local body = m:FindFirstChild("HumanoidRootPart")
		if body then
			table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored })
			body.Anchored = false
		end
	end
	local light = Sim.game:GetService("Lighting")
	local function call(slot: string, z: number): number
		reset("wind")
		Sim.advance(list[slot].cd + 1)
		reset("wind")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.cf, V3.zero end
		for _, m in Sim.workspace:GetChildren() do
			local h = m ~= hero and m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("wind", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function held(): { any }
		local found = {}
		for _, m in dummies do if m:GetAttribute("Held") then table.insert(found, m) end end
		return found
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held") and not hero:GetAttribute("Winging"))
		check(`{what}: he stands on the floor`, root.Position.Y < 5, root.Position)
		check(`{what}: nobody is left held`, #held() == 0)
	end
	local from = call("wave", 14)
	Sim.advance(2.4)
	check("hawk: hits", hurtSince(from) > 0)
	loose("hawk")
	from = call("rain", 14)
	Sim.advance(0.5)
	local caught = held()
	check("no air: they hang", #caught > 0)
	Sim.advance(2.6)
	check("no air: hits", hurtSince(from) > 1, hurtSince(from))
	loose("no air")
	from = call("skill", 14)
	Sim.advance(0.7)
	caught = held()
	check("sky combo: one enemy, high up", #caught == 1 and caught[1]:FindFirstChild("HumanoidRootPart").Position.Y > 12, #caught)
	check("sky combo: the hero is up there too", root.Position.Y > 9, root.Position)
	Sim.advance(3.5)
	check("sky combo: all the blows", hurtSince(from) >= Moves.DANCE.count, hurtSince(from))
	loose("sky combo")
	call("four", 30)
	local start = root.Position
	Sim.advance(1.2)
	check("wings: he flies", hero:GetAttribute("Winging") == true and (root.Position - start).Magnitude > 20, root.Position)
	Sim.advance(6)
	loose("wings, time is over")
	from = call("four", 30)
	Sim.advance(0.5)
	press("four")
	Sim.advance(2.5)
	check("wings: the dive hits", hurtSince(from) > 0)
	loose("wings, dive")
	from = call("five", 12)
	Sim.advance(0.5)
	caught = held()
	check("finger: one enemy stands still", #caught == 1, #caught)
	local body = caught[1] and caught[1]:FindFirstChild("HumanoidRootPart")
	local before = body and body.Position
	Sim.advance(1.3)
	check("finger: he flies far", body ~= nil and (body.Position - before).Magnitude > 30, body and body.Position)
	Sim.advance(3)
	check("finger: hits", hurtSince(from) > 0)
	loose("finger")
	local bright, ambient = light.Brightness, light.OutdoorAmbient
	call("ult", 14)
	Sim.advance(Moves.SKY.calm + 0.2)
	caught = held()
	check("sky: enemies above the clouds", #caught > 0 and caught[1]:FindFirstChild("HumanoidRootPart").Position.Y > 140, #caught)
	check("sky: the hero too", root.Position.Y > 140, root.Position)
	check("sky: the clouds are there", Sim.workspace:FindFirstChild("WindSea") ~= nil and Sim.workspace:FindFirstChild("WindSky") ~= nil)
	Sim.advance(Moves.SKY.land - Moves.SKY.calm)
	for _, m in caught do
		if m.Name == "Бессмертный" then continue end
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`sky: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h.Health >= h.MaxHealth * 0.5, h and h.Health)
	end
	Sim.advance(4)
	loose("sky")
	check("sky: nothing of it is left", Sim.workspace:FindFirstChild("WindSea") == nil and Sim.workspace:FindFirstChild("WindSky") == nil)
	check("sky: the light is as it was", light.Brightness == bright and light.OutdoorAmbient == ambient, light.Brightness)
	check("sky: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("wind: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
if process.args[1] == "wind" and not process.args[2] then wind() end

-- Water: the whips seize, the third shark leaps with its prey, the sphere holds a number of damage, the ocean kills.
local function water()
	local list = Heroes.list.water.powers
	local fixed, dummies = {}, {}
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for _, m in dummies do
		local body = m:FindFirstChild("HumanoidRootPart")
		table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored })
		body.Anchored = false
	end
	local light = Sim.game:GetService("Lighting")
	local function call(slot: string, z: number): number
		reset("water")
		Sim.advance(list[slot].cd + 1)
		reset("water")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.cf, V3.zero end
		for _, m in dummies do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("water", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function held(): { any }
		local found = {}
		for _, m in dummies do if m:GetAttribute("Held") then table.insert(found, m) end end
		return found
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		check(`{what}: nobody is left held`, #held() == 0)
	end
	local from = call("wave", 14)
	Sim.advance(2)
	check("blade: the jet and the water", hurtSince(from) >= 2, hurtSince(from))
	from = call("rain", 14)
	Sim.advance(2.4)
	check("rain: hits three times", hurtSince(from) >= 3, hurtSince(from))
	from = call("skill", 14)
	Sim.advance(0.5)
	check("whips: they hold somebody", #held() > 0)
	check("whips: the hero stands", root.Anchored)
	Sim.advance(3)
	check("whips: two blows and the throw", hurtSince(from) >= 3, hurtSince(from))
	loose("whips")
	from = call("four", 14)
	Sim.advance(Moves.SHARKS.third + 0.3)
	local caught = held()
	check("sharks: the third one leaps with him", #caught == 1 and caught[1]:FindFirstChild("HumanoidRootPart").Position.Y > 8, #caught)
	Sim.advance(2.5)
	check("sharks: three bites", hurtSince(from) >= 3, hurtSince(from))
	loose("sharks")
	local fighter = nil -- the one who strikes back
	for _, m in dummies do if m.Name == "Обычный" then fighter = m end end
	local entering = player:GetAttribute("Entering") -- whoever is still at the entrance cannot be hurt
	player:SetAttribute("Entering", nil)
	from = call("five", -15) -- near his place: he does not go far from it
	if fighter then
		fighter:SetAttribute("Stunned", nil)
	end
	Sim.advance(2.4)
	local touched = 0
	for i = from, #Sim.sent do
		for _, x in Sim.sent[i] do if x == "touch" or type(x) == "table" and table.find(x, "touch") then touched += 1 end end
	end
	check("sphere: takes the blows itself", fighter ~= nil and touched > 0 and humanoid.Health == 100, `{touched} blows, health {humanoid.Health}`)
	Sim.advance(3)
	loose("sphere")
	player:SetAttribute("Entering", entering)
	local bright, ambient = light.Brightness, light.OutdoorAmbient
	call("ult", 14)
	Sim.advance(Moves.OCEAN.shade)
	caught = held()
	check("ocean: they hang in it", #caught > 0 and caught[1]:FindFirstChild("HumanoidRootPart").Position.Y > 7, #caught)
	check("ocean: it is there", Sim.workspace:FindFirstChild("WaterDeep") ~= nil)
	Sim.advance(Moves.OCEAN.land - Moves.OCEAN.shade + 0.2)
	for _, m in caught do
		if m.Name == "Бессмертный" then continue end
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`ocean: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h.Health >= h.MaxHealth * 0.5, h and h.Health)
	end
	Sim.advance(4)
	loose("ocean")
	check("ocean: nothing of it is left", Sim.workspace:FindFirstChild("WaterDeep") == nil and Sim.workspace:FindFirstChild("GreatWhale") == nil)
	check("ocean: the light is as it was", light.Brightness == bright and light.OutdoorAmbient == ambient, light.Brightness)
	check("ocean: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("water: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
local function bolt()
	local list, S = Heroes.list.bolt.powers, Moves.THUNDER
	local fixed, dummies = {}, {}
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for i, m in dummies do
		local body = m:FindFirstChild("HumanoidRootPart")
		table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored, spot = CF.new(({ 0, -5, 5 })[i] or i * 30, 3, 2 - i * 4) * CF.Angles(0, math.pi, 0) })
		body.Anchored = false
	end
	local function call(slot: string, z: number): number
		reset("bolt")
		Sim.advance(list[slot].cd + 1)
		reset("bolt")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.spot, V3.zero end
		for _, m in dummies do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("bolt", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function told(from: number, what: string): number
		local n = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if x == what or type(x) == "table" and table.find(x, what) then n += 1 end end end
		return n
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		local held = 0
		for _, m in dummies do if m:GetAttribute("Held") then held += 1 end end
		check(`{what}: nobody is left held`, held == 0)
	end
	local from = call("wave", 20)
	Sim.advance(0.5)
	local first = hurtSince(from)
	check("rod: bites and waits", first == 1 and hero:GetAttribute("Rod") == true, first)
	press("wave")
	Sim.advance(1)
	check("rod: the second press brings the bolt", told(from, "call") == 1 and hurtSince(from) > first and not hero:GetAttribute("Rod"), hurtSince(from))
	from = call("wave", 20)
	Sim.advance(list.wave.stay + 1)
	check("rod: falls out when nobody calls", told(from, "out") == 1 and hurtSince(from) == 1 and not hero:GetAttribute("Rod"), hurtSince(from))
	from = call("rain", 4)
	Sim.advance(0.2)
	first = hurtSince(from)
	check("drums: the first beat comes at once", first >= 2 and hero:GetAttribute("Drums") == 2, first)
	Sim.advance(0.4)
	for _, f in fixed do f.body.CFrame = f.spot end
	press("rain")
	Sim.advance(0.5)
	local up = 0
	for _, m in dummies do if m:GetAttribute("Held") then up += 1 end end
	check("drums: the second one throws up", up >= 1 and hero:GetAttribute("Drums") == 3, up)
	press("rain")
	Sim.advance(1)
	check("drums: the third one strikes", hurtSince(from) >= first + 3 and not hero:GetAttribute("Drums"), hurtSince(from))
	loose("drums")
	from = call("rain", 10)
	press("rain")
	Sim.advance(list.rain.stay + 2.5)
	check("drums: they go when he stops", told(from, "still") == 1 and not hero:GetAttribute("Drums"))
	loose("drums, left alone")
	from = call("skill", 12)
	first = hurtSince(from)
	Sim.advance(1.5)
	check("dash: nothing at first, then all of it", first == 0 and hurtSince(from) >= 2, `{first}, {hurtSince(from)}`)
	loose("dash")
	from = call("skill", 70)
	Sim.advance(1.5)
	check("dash: alone he goes ahead all the same", root.Position.Z < 52 and hurtSince(from) == 0, root.Position.Z)
	loose("dash, alone")
	from = call("four", 16)
	Sim.advance(1.5)
	check("magnet: they clash", told(from, "clash") == 1 and hurtSince(from) >= 4, hurtSince(from))
	loose("magnet")
	from = call("five", 16)
	Sim.advance(list.five.fall + 0.3)
	first = hurtSince(from)
	for i = 1, 3 do fixed[i].body.CFrame = fixed[i].spot * CF.new(i * 6, 0, 0) end
	Sim.advance(0.3)
	check("cage: whoever goes through the wall is hit", told(from, "zap") >= 1 and hurtSince(from) > first, hurtSince(from))
	Sim.advance(list.five.time + 1)
	loose("cage")
	call("ult", 20)
	Sim.advance(S.touch - 0.1)
	local caught = {}
	for _, m in dummies do if m:GetAttribute("Held") then table.insert(caught, m) end end
	check("thunder: it holds them, he runs down the bolt", #caught > 0 and root.Anchored and root.Position.Y > 3.5, `{#caught} caught, {root.Position.Y}`)
	Sim.advance(S.boom - S.touch - 0.1)
	local well = true
	for _, m in caught do if m:FindFirstChildOfClass("Humanoid").Health <= 0 then well = false end end
	check("thunder: nobody falls before the thunder", well)
	Sim.advance(S.rest - S.boom)
	for _, m in caught do
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`thunder: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h:GetAttribute("Immortal"), h and h.Health)
	end
	Sim.advance(4)
	loose("thunder")
	check("thunder: nothing of the storm is left", Sim.workspace:FindFirstChild("StormField") == nil)
	check("thunder: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("bolt: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
if process.args[1] == "bolt" and not process.args[2] then bolt() end
local function light()
	local list, S = Heroes.list.light.powers, Moves.DUSK
	local fixed, dummies = {}, {}
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for i, m in dummies do
		local body = m:FindFirstChild("HumanoidRootPart")
		table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored, spot = CF.new(({ 0, -5, 5 })[i] or i * 30, 3, 2 - i * 4) * CF.Angles(0, math.pi, 0) })
		body.Anchored = false
	end
	local function call(slot: string, z: number): number
		reset("light")
		Sim.advance(list[slot].cd + 1)
		reset("light")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.spot, V3.zero end
		for _, m in dummies do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("light", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function told(from: number, what: string): number
		local n = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if x == what or type(x) == "table" and table.find(x, what) then n += 1 end end end
		return n
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		local held = 0
		for _, m in dummies do if m:GetAttribute("Held") then held += 1 end end
		check(`{what}: nobody is left held`, held == 0)
	end
	local function damageOf(from: number, index: number): number -- all that number has done since then
		local sum = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if type(x) == "table" and rawget(x, "index") == index then sum += rawget(x, "damage") or 0 end end end
		return sum
	end
	local from = call("wave", 20)
	Sim.advance(1.2)
	check("prism: all seven rays find somebody", hurtSince(from) >= 7, hurtSince(from))
	from = call("rain", 14)
	Sim.advance(0.6)
	local first = hurtSince(from)
	check("feathers: they fly out and wait", first >= 2 and hero:GetAttribute("Plumes") == true, first)
	press("rain")
	Sim.advance(0.8)
	check("feathers: they come home through everybody", told(from, "home") == 1 and hurtSince(from) > first and not hero:GetAttribute("Plumes"), hurtSince(from))
	from = call("rain", 14)
	Sim.advance(list.rain.stay + 1)
	check("feathers: they break when nobody calls", told(from, "out") == 1 and not hero:GetAttribute("Plumes"))
	local plain = Sim.look -- the cursor lies where he looks, wherever that is
	Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 3, 0)) * root.CFrame.Rotation * CF.Angles(math.rad(-13), 0, 0) * CF.new(0, 0, 25) end
	from = call("skill", 12)
	local start = root.Position
	Sim.advance(0.3)
	check("triangle: the first line", hero:GetAttribute("Lines") == 2 and (root.Position - start).Magnitude > 12, (root.Position - start).Magnitude)
	Sim.advance(0.2)
	root.CFrame *= CF.Angles(0, math.rad(120), 0)
	Sim.advance(0.1) -- the cursor comes along
	press("skill")
	Sim.advance(0.5)
	check("triangle: the second line", hero:GetAttribute("Lines") == 3)
	root.CFrame *= CF.Angles(0, math.rad(105), 0) -- not quite where he began: the line finds its way
	Sim.advance(0.1)
	press("skill")
	Sim.advance(0.25)
	fixed[1].body.CFrame, fixed[2].body.CFrame = CF.new(-5, 3, 3), CF.new(-20, 3, 14) -- one in the middle, one outside
	check("triangle: the third one closes it", (root.Position - start).Magnitude < 6, (root.Position - start).Magnitude)
	Sim.advance(1)
	check("triangle: it flares", told(from, "flare") == 1 and damageOf(from, Heroes.index("skill") + 1) > 0 and not hero:GetAttribute("Lines"), damageOf(from, Heroes.index("skill") + 1))
	loose("triangle")
	Sim.look = plain
	from = call("skill", 12)
	Sim.advance(list.skill.stay + 1)
	check("triangle: alone the line goes out", told(from, "out") == 1 and not hero:GetAttribute("Lines"))
	loose("triangle, left alone")
	local last = Heroes.index("four") + 1
	local foe = Sim.workspace:FindFirstChild("Бессмертный")
	from = call("four", 6)
	Sim.advance(list.four.time + 1.5)
	local empty = damageOf(from, last)
	from = call("four", 6)
	for i = 1, 6 do Sim.task.delay(0.3 + i * 0.55, function() foe:FindFirstChild("HumanoidRootPart").CFrame = CF.new(0, 3, -2) root.CFrame = CF.new(0, 3, 3) strike() end) end
	Sim.advance(list.four.time + 1.5)
	check("scales: the more he strikes, the harder it falls", empty > 0 and damageOf(from, last) > empty * 1.3, `{empty}, {damageOf(from, last)}`)
	local blow, foes = Sim.game:GetService("ServerStorage"):FindFirstChild("BossStrike"), Sim.workspace:FindFirstChild("Обычный")
	player:SetAttribute("Entering", nil) -- who still picks his hero cannot be hurt
	from = call("five", 8)
	Sim.advance(0.5)
	check("glass: it stands", hero:GetAttribute("Glazed") == true)
	humanoid.Health = 100
	foes:FindFirstChild("HumanoidRootPart").CFrame = CF.new(0, 3, 0)
	for _ = 1, 3 do blow:Fire(foes, hero, V3.new(0, 0, 1), 1) end
	Sim.advance(0.1)
	check("glass: takes the blows from the front and cracks", humanoid.Health == 100 and told(from, "crack") == 3, `{humanoid.Health}, {told(from, "crack")}`)
	foes:FindFirstChild("HumanoidRootPart").CFrame = CF.new(0, 3, 16)
	blow:Fire(foes, hero, V3.new(0, 0, -1), 1)
	Sim.advance(0.05)
	check("glass: from behind he can be hurt", humanoid.Health < 100, humanoid.Health)
	Sim.advance(1)
	for _, f in fixed do f.body.CFrame = f.spot end
	press("five")
	Sim.advance(0.8)
	local index = Heroes.index("five")
	check("glass: the pieces fly, harder for what it took", told(from, "shatter") == 1 and damageOf(from, index) > 12 * hurtSince(from) and not hero:GetAttribute("Glazed"), `{damageOf(from, index)} in {hurtSince(from)}`)
	call("ult", 20)
	Sim.advance(S.cut - 0.2)
	local caught = {}
	for _, m in dummies do if m:GetAttribute("Held") then table.insert(caught, m) end end
	check("shadow: it holds them", #caught > 0 and root.Anchored, #caught)
	Sim.advance(S.fall - S.cut - 0.1)
	local well = true
	for _, m in caught do if m:FindFirstChildOfClass("Humanoid").Health <= 0 then well = false end end
	check("shadow: nobody falls before the silence is over", well)
	Sim.advance(S.rest - S.fall + 0.5)
	for _, m in caught do
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`shadow: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h:GetAttribute("Immortal"), h and h.Health)
	end
	Sim.advance(4)
	loose("shadow")
	check("shadow: nothing of the dark is left", Sim.workspace:FindFirstChild("DuskField") == nil)
	check("shadow: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("light: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
if process.args[1] == "light" and not process.args[2] then light() end
local function demon()
	local list, S = Heroes.list.demon.powers, Moves.DROWN
	local fixed, dummies = {}, {}
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for i, m in dummies do
		local body = m:FindFirstChild("HumanoidRootPart")
		table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored, spot = CF.new(({ 0, -5, 5 })[i] or i * 30, 3, 2 - i * 4) * CF.Angles(0, math.pi, 0) })
		body.Anchored = false
	end
	local function call(slot: string, z: number, health: number?): number
		reset("demon")
		Sim.advance(list[slot].cd + 1)
		reset("demon")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), health or 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.spot, V3.zero end
		for _, m in dummies do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("demon", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function told(from: number, what: string): number
		local n = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if x == what or type(x) == "table" and table.find(x, what) then n += 1 end end end
		return n
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		local held = 0
		for _, m in dummies do if m:GetAttribute("Held") then held += 1 end end
		check(`{what}: nobody is left held`, held == 0)
	end
	local function damageOf(from: number, index: number): number
		local sum = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if type(x) == "table" and rawget(x, "index") == index then sum += rawget(x, "damage") or 0 end end end
		return sum
	end
	local function got(): any for _, m in dummies do if m:GetAttribute("Held") then return m end end return nil end
	local from = call("wave", 20)
	Sim.advance(0.7)
	local prey = got()
	check("grip: he has one and holds him up", prey ~= nil and hero:GetAttribute("Grip") == true and told(from, "held") == 1)
	if prey then
		root.CFrame = CF.new(0, 3, 20) * CF.Angles(0, math.rad(-90), 0) -- looks to the right
		press("wave")
		Sim.advance(0.8)
		local there = prey:FindFirstChild("HumanoidRootPart").Position
		check("grip: he flies where the hero looks", there.X > 12 and there.Y < 9 and not hero:GetAttribute("Grip"), there)
		check("grip: and it hurts", damageOf(from, Heroes.index("wave") + 1) > 0)
	end
	Sim.advance(1)
	loose("grip")
	from = call("wave", 20)
	Sim.advance(list.wave.stay + 1.2)
	check("grip: alone he throws him, too", told(from, "throw") == 1 and not hero:GetAttribute("Grip"))
	loose("grip, left alone")
	from = call("rain", 16, 50)
	Sim.advance(0.5)
	check("heart: it lies in his hand", hero:GetAttribute("Heart") == 3)
	local before = humanoid.Health
	root.CFrame = CF.new(0, 3, 70) -- wherever he is
	for i = 1, 3 do
		press("rain")
		Sim.advance(0.6)
	end
	check("heart: three times, and it bursts", told(from, "squeeze") == 3 and not hero:GetAttribute("Heart") and damageOf(from, Heroes.index("rain") + 1) > 0, told(from, "squeeze"))
	check("heart: it heals him", humanoid.Health > before + 10, `{before} -> {humanoid.Health}`)
	from = call("rain", 16)
	Sim.advance(list.rain.stay + 1)
	check("heart: it falls to ash when nobody presses", told(from, "out") == 1 and not hero:GetAttribute("Heart"))
	from = call("skill", 20)
	Sim.advance(0.7)
	local there = root.Position
	check("gates: he comes out of the other one", (there - V3.new(0, 3, 20)).Magnitude > 9 and hero:GetAttribute("Gates") == true, there)
	loose("gates")
	press("skill")
	Sim.advance(1)
	check("gates: and back again", (root.Position - V3.new(0, 3, 20)).Magnitude < 9 and not hero:GetAttribute("Gates"), root.Position)
	check("gates: the hands have found somebody", damageOf(from, Heroes.index("skill")) > 0)
	loose("gates, back")
	local blow, foe = Sim.game:GetService("ServerStorage"):FindFirstChild("BossStrike"), Sim.workspace:FindFirstChild("Обычный")
	player:SetAttribute("Entering", nil)
	local index = Heroes.index("four")
	from = call("four", 16)
	Sim.advance(0.5)
	local first = damageOf(from, index)
	humanoid.Health = 100
	for _ = 1, 3 do
		blow:Fire(foe, hero, V3.new(0, 0, 1), 1)
		Sim.advance(0.2)
	end
	local lost = 100 - humanoid.Health
	check("contract: he pays for the hero", told(from, "burn") == 3 and lost > 0 and math.abs(damageOf(from, index) - first - lost) <= lost * 0.4 + 2, `the hero lost {lost}, the other one {damageOf(from, index) - first}`)
	Sim.advance(list.four.time)
	check("contract: the thread tears", told(from, "end") == 1 and damageOf(from, index + 1) > 0)
	humanoid.Health = 100
	blow:Fire(foe, hero, V3.new(0, 0, 1), 1)
	Sim.advance(0.2)
	check("contract: afterwards he feels all of it", told(from, "burn") == 3 and 100 - humanoid.Health > lost / 3 * 1.6, 100 - humanoid.Health)
	from = call("five", 14, 60)
	Sim.advance(0.8)
	check("true form: it is there", hero:GetAttribute("Fiend") == true)
	root.CFrame = CF.new(0, 3, 13)
	for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.spot, V3.zero end
	humanoid.Health = 60
	local mark = #Sim.sent + 1
	strike()
	Sim.advance(0.6)
	check("true form: his claws reach far and heal", hurtSince(mark) > 0 and told(mark, "rake") == 1 and humanoid.Health > 60, `{hurtSince(mark)}, {humanoid.Health}`)
	Sim.advance(list.five.time)
	local seen = false
	for _, d in hero:GetDescendants() do if d.ClassName == "MeshPart" and d.LocalTransparencyModifier == 0 then seen = true end end
	check("true form: he is himself again", told(from, "out") == 1 and not hero:GetAttribute("Fiend") and seen)
	call("ult", 24)
	Sim.advance(S.shut - 0.2)
	local caught = {}
	for _, m in dummies do if m:GetAttribute("Held") then table.insert(caught, m) end end
	check("abyss: it holds them high up", #caught > 0 and root.Anchored, #caught)
	local well = true
	for _, m in caught do if m:FindFirstChildOfClass("Humanoid").Health <= 0 then well = false end end
	check("abyss: nobody dies before the water closes", well)
	Sim.advance(S.rest - S.shut + 0.5)
	for _, m in caught do
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`abyss: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h:GetAttribute("Immortal"), h and h.Health)
	end
	Sim.advance(4)
	loose("abyss")
	check("abyss: nothing of the dark is left", Sim.workspace:FindFirstChild("DrownField") == nil)
	check("abyss: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("demon: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
if process.args[1] == "demon" and not process.args[2] then demon() end
local function earth()
	local list, S = Heroes.list.earth.powers, Moves.CANYON
	local fixed, dummies = {}, {}
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for i, m in dummies do
		local body = m:FindFirstChild("HumanoidRootPart")
		table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored, spot = CF.new(({ 0, -5, 5 })[i] or i * 30, 3, 2 - i * 4) * CF.Angles(0, math.pi, 0) })
		body.Anchored = false
	end
	local function call(slot: string, z: number): number
		reset("earth")
		Sim.advance(list[slot].cd + 1)
		reset("earth")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.spot, V3.zero end
		for _, m in dummies do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("earth", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function told(from: number, what: string): number
		local n = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if x == what or type(x) == "table" and table.find(x, what) then n += 1 end end end
		return n
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		local held = 0
		for _, m in dummies do if m:GetAttribute("Held") then held += 1 end end
		check(`{what}: nobody is left held`, held == 0)
	end
	local base = Sim.workspace:Raycast(V3.new(0, 5, 60), V3.new(0, -20, 0)).Instance
	local pace = humanoid.WalkSpeed
	local from = call("wave", 14)
	Sim.advance(2)
	check("ram: carries them and breaks", hurtSince(from) >= 2 and told(from, "break") == 1, hurtSince(from))
	loose("ram")
	from = call("rain", 14)
	Sim.advance(2.5)
	check("trap: seizes and presses", hurtSince(from) >= 2 and told(from, "shut") == 1 and told(from, "open") == 1, hurtSince(from))
	loose("trap")
	from = call("skill", 5)
	Sim.advance(0.5)
	check("underground: he is below and quick", hero:GetAttribute("Burrowed") == true and humanoid.WalkSpeed > pace, humanoid.WalkSpeed)
	root.CFrame = CF.new(fixed[1].body.CFrame.Position + V3.new(0, 0, 3))
	press("skill")
	Sim.advance(0.3)
	check("underground: the second press brings him up", not hero:GetAttribute("Burrowed") and told(from, "leap") == 1)
	Sim.advance(1.5)
	check("underground: whoever stands there is hit", hurtSince(from) >= 1, hurtSince(from))
	check("underground: his own pace again", humanoid.WalkSpeed == pace, humanoid.WalkSpeed)
	loose("underground")
	from = call("four", 5)
	Sim.advance(0.4)
	check("golem: stands and slows him", hero:GetAttribute("Golem") == true and humanoid.WalkSpeed < pace, humanoid.WalkSpeed)
	for _ = 1, 4 do strike() Sim.advance(0.6) end
	check("golem: repeats the blows", told(from, "punch") >= 3, `{told(from, "punch")} blows, {hurtSince(from)} hits`)
	Sim.advance(4)
	check("golem: falls at the end", not hero:GetAttribute("Golem") and told(from, "fall") == 1 and humanoid.WalkSpeed == pace, humanoid.WalkSpeed)
	from = call("five", 12)
	Sim.advance(3)
	check("weight: presses and throws up", hurtSince(from) >= 2, hurtSince(from))
	loose("weight")
	from = call("five", 70)
	Sim.advance(3)
	check("weight: nobody there, nothing happens", hurtSince(from) == 0)
	local arena, rugs = Sim.new("Folder"), {} -- the discs of the arena lie on the real floor, as in TycoonServer
	arena.Name, arena.Parent = "Tycoon", Sim.workspace
	for i, wide in { 84, 86 } do
		local disc = Sim.new("Part")
		disc.Anchored, disc.Size, disc.CFrame = true, V3.new(0.1, wide, wide), CF.new(0, 0.03 - i * 0.01, 0) * CF.Angles(0, 0, math.pi / 2)
		disc.Shape, disc.Parent = R.Enum.PartType.Cylinder, arena
		table.insert(rugs, disc)
	end
	local plate = Sim.new("SpawnLocation") -- unseen, it lies over the discs in the middle of the arena
	plate.Anchored, plate.Transparency, plate.Size, plate.CFrame = true, 1, V3.new(12, 0.4, 12), CF.new(rugs[1].Position + V3.new(0, 0.5, 0))
	plate.Parent = Sim.workspace
	Sim.rugs = { plate, rugs[1], rugs[2] }
	local isle, sea, road = Sim.new("Folder"), Sim.new("Part"), Sim.new("Part") -- the sea goes on under the ground of the island, as in IslandShapes
	isle.Name, isle.Parent = "Island", Sim.workspace
	sea.Name, sea.Anchored, sea.Size, sea.CFrame, sea.Parent = "Sea", true, V3.new(2048, 1, 2048), CF.new(0, -2.9, 0), isle
	road.Anchored, road.Size, road.CFrame, road.Parent = true, V3.new(10, 0.12, 60), CF.new(rugs[1].Position + V3.new(60, 0, 0)), arena -- beside the gap
	call("ult", 14)
	Sim.advance(S.down - 0.1)
	check("canyon: the discs of the arena are gone too", rugs[1].LocalTransparencyModifier == 1 and rugs[2].LocalTransparencyModifier == 1)
	local wet, inner = 0, 0
	for _, d in Sim.workspace:FindFirstChild("Canyon"):GetChildren() do
		if d.Name == "GroundPiece" and math.abs(d.Position.Y + 2.9) < 0.01 then
			wet += 1
			local off = d.CFrame:PointToObjectSpace(V3.new(0, -2.9, -15))
			if math.abs(off.X) < d.Size.X / 2 and math.abs(off.Z) < d.Size.Z / 2 then inner += 1 end
		end
	end
	check("canyon: no sea in it, but still round the island", sea.LocalTransparencyModifier == 1 and wet == 4 and inner == 0, `{wet} pieces, {inner} in the canyon`)
	check("canyon: a road beside it stays", road.LocalTransparencyModifier == 0)
	local caught, low = {}, 0
	for _, m in dummies do if m:GetAttribute("Held") then table.insert(caught, m) low = math.min(low, m:FindFirstChild("HumanoidRootPart").Position.Y) end end
	check("canyon: they have fallen in", #caught > 0 and low < -30, `{#caught} caught, {low}`)
	check("canyon: the ground is open", Sim.workspace:FindFirstChild("Canyon") ~= nil and base.LocalTransparencyModifier == 1, base.LocalTransparencyModifier)
	Sim.advance(S.rest - S.down)
	for _, m in caught do
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`canyon: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h:GetAttribute("Immortal"), h and h.Health)
		local body = m:FindFirstChild("HumanoidRootPart")
		if h and h.Health > 0 and body then check(`canyon: {m.Name} stands on the ground again`, body.Position.Y > 0, body.Position.Y) end
	end
	Sim.advance(4)
	loose("canyon")
	check("canyon: the ground is whole again", Sim.workspace:FindFirstChild("Canyon") == nil and base.LocalTransparencyModifier == 0, base.LocalTransparencyModifier)
	check("canyon: the discs lie there again", rugs[1].LocalTransparencyModifier == 0 and rugs[2].LocalTransparencyModifier == 0)
	check("canyon: the sea is back", sea.LocalTransparencyModifier == 0)
	arena:Destroy()
	isle:Destroy()
	Sim.rugs = {}
	plate:Destroy()
	check("canyon: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("earth: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
if process.args[1] == "earth" and not process.args[2] then earth() end
local function poison()
	local list = Heroes.list.poison.powers
	local fixed, dummies = {}, {}
	for _, m in Sim.workspace:GetChildren() do if m.ClassName == "Model" and m ~= hero and m:FindFirstChild("HumanoidRootPart") then table.insert(dummies, m) end end
	for i, m in dummies do
		local body = m:FindFirstChild("HumanoidRootPart")
		table.insert(fixed, { body = body, cf = body.CFrame, anchored = body.Anchored, spot = CF.new(({ 0, -5, 5 })[i] or i * 30, 3, 2 - i) * CF.Angles(0, math.pi, 0) })
		body.Anchored = false
	end
	local light = Sim.game:GetService("Lighting")
	local function call(slot: string, z: number): number
		reset("poison")
		Sim.advance(list[slot].cd + 1)
		reset("poison")
		root.CFrame, humanoid.Health = CF.new(0, 3, z), 100
		for _, f in fixed do f.body.CFrame, f.body.AssemblyLinearVelocity = f.spot, V3.zero end
		for _, m in dummies do
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then h.Health = h.MaxHealth end
		end
		local from = #Sim.sent + 1
		press(slot)
		Sim.advance(Moves.get("poison", Heroes.index(slot)).impact + 0.1)
		return from
	end
	local function told(from: number, what: string): number
		local n = 0
		for i = from, #Sim.sent do for _, x in Sim.sent[i] do if x == what or type(x) == "table" and table.find(x, what) then n += 1 end end end
		return n
	end
	local function loose(what: string)
		check(`{what}: the hero is free again`, not root.Anchored and not hero:GetAttribute("Held"))
		local held = 0
		for _, m in dummies do if m:GetAttribute("Held") then held += 1 end end
		check(`{what}: nobody is left held`, held == 0)
	end
	local from = call("wave", 16)
	Sim.advance(2)
	check("fang: the bite and the wound", hurtSince(from) >= 2, hurtSince(from))
	from = call("rain", 16)
	Sim.advance(2.8)
	check("nest: holds and bites", hurtSince(from) >= 4, hurtSince(from))
	from = call("skill", 5)
	Sim.advance(0.4)
	check("shedding: he is away, the skin is there", math.abs(root.Position.Z - 5) > 8 and Sim.workspace:FindFirstChild("ShedSkin") ~= nil, root.Position)
	fixed[1].body.CFrame = CF.new(0, 3, 6)
	Sim.advance(1)
	check("shedding: whoever comes near is hurt, the skin is gone", hurtSince(from) >= 1 and Sim.workspace:FindFirstChild("ShedSkin") == nil, hurtSince(from))
	from = call("skill", 60)
	Sim.advance(9)
	check("shedding: nobody came, nobody is hurt, nothing is left", hurtSince(from) == 0 and Sim.workspace:FindFirstChild("ShedSkin") == nil, hurtSince(from))
	from = call("four", 14)
	Sim.advance(3)
	check("sting: three blows", hurtSince(from) >= 3 and told(from, "strike") == 3, hurtSince(from))
	loose("sting")
	from = call("five", 12)
	for _, f in fixed do f.body.Anchored = true end -- the dummies walk home otherwise
	Sim.advance(5.5)
	for _, f in fixed do f.body.Anchored = false end
	local hits, total = hurtSince(from)
	check("plague: it jumps to the others and gets weaker", told(from, "infect") >= 2 and hits >= 3 and total < 4 + 20 * 3, `{hits} hits, {total}`)
	from = call("five", 60)
	Sim.advance(3)
	check("plague: nobody there, nothing happens", hurtSince(from) == 0)
	local bright, ambient = light.Brightness, light.OutdoorAmbient
	call("ult", 14)
	Sim.advance(Moves.BLOOM.open - 0.5)
	local caught = {}
	for _, m in dummies do if m:GetAttribute("Held") then table.insert(caught, m) end end
	check("drop: they hang in the stems", #caught > 0 and caught[1]:FindFirstChild("HumanoidRootPart").Position.Y > 4, #caught)
	check("drop: it is night", Sim.workspace:FindFirstChild("NightField") ~= nil)
	Sim.advance(Moves.BLOOM.wither - Moves.BLOOM.open + 0.6)
	for _, m in caught do
		local h = m:FindFirstChildOfClass("Humanoid")
		check(`drop: {m.Name} is dead or cannot die`, not h or h.Health <= 0 or h:GetAttribute("Immortal"), h and h.Health)
	end
	Sim.advance(4)
	loose("drop")
	local flowers = 0
	for _, x in Sim.workspace:GetChildren() do if x.Name == "NightBloom" or x.Name == "NightShade" then flowers += 1 end end
	check("drop: nothing of it is left", Sim.workspace:FindFirstChild("NightField") == nil and flowers == 0, flowers)
	check("drop: the light is as it was", light.Brightness == bright and light.OutdoorAmbient == ambient, light.Brightness)
	check("drop: the camera is back", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Custom)
	for _, e in Sim.errors do print("ERROR", e) end
	check("poison: no script errors", #Sim.errors == 0)
	for _, f in fixed do f.body.CFrame, f.body.Anchored = f.cf, f.anchored end
	Sim.errors = {}
end
if process.args[1] == "poison" and not process.args[2] then poison() end
if process.args[1] == "water" and not process.args[2] then water() end


-- With the mouse: the cursor shows the way, unless it lies on a button (whoever clicks the button does not mean the floor behind it).
local function cursor()
	local button = player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui"):FindFirstChild("wave")
	local function way(over: boolean): number -- where the hero looks: 1 at the dummies, -1 at the camera
		reset("ice", "wave")
		Sim.advance(0.1)
		Sim.mouse = R.Vector2.new(640, 700)
		button.GuiState = if over then R.Enum.GuiState.Hover else R.Enum.GuiState.Idle
		local look = Sim.look().LookVector * V3.new(1, 0, 1)
		press("wave")
		local out = root.CFrame.LookVector:Dot(look.Unit)
		Sim.advance(9)
		return out
	end
	check("mouse: an ability goes to the cursor", way(false) < 0.5, way(false))
	check("mouse: a click on the button sends it forward", way(true) > 0.8, way(true))
	button.GuiState, Sim.mouse = R.Enum.GuiState.Idle, R.Vector2.new(640, 360)
	Sim.errors = {}
end
if (process.args[1] or "ice") == "ice" and not process.args[2] then cursor() end

-- The abyss takes the own hero: another player opened it. He watches from outside and is himself again afterwards.
if process.args[1] == "demon" and not process.args[2] then
	reset("normal")
	Sim.advance(6)
	local other, p, at = Sim.body("Other", {}), Moves.DROWN, root.CFrame.Position * V3.new(1, 0, 1)
	other.Parent = Sim.workspace
	other:PivotTo(CF.new(at + V3.new(0, 3, 22)))
	local function open()
		storage:FindFirstChild("Combat"):FireAllClients("cast", other, "demon", "ult", { from = other:GetPivot(), at = at, seed = 3, look = V3.new(0, 0, -1), stand = at + V3.new(0, 0, p.back) })
		Sim.advance(p.gather)
		storage:FindFirstChild("Combat"):FireAllClients("cue", other, "demon", "ult", "caught", { { hero, at + V3.new(0, 3, 0) } })
	end
	open()
	Sim.advance(0.1)
	root.Anchored = true
	storage:FindFirstChild("Combat"):FireAllClients("hold", other, { { target = hero, from = root.CFrame, path = { { 0.4, CF.new(at + V3.new(0, 9, 0)), "out" }, { p.down - p.gather, CF.new(at - V3.new(0, 7, 0)), "in" }, { p.rest - p.gather, CF.new(at - V3.new(0, 9, 0)) } }, pose = "sink", number = 1 } }, p.rest - p.gather)
	local camera, outside, low = Sim.workspace.CurrentCamera, true, math.huge
	Sim.advance(p.rest - p.gather - 0.2, function()
		if camera.CameraType ~= R.Enum.CameraType.Scriptable then outside = false end
		low = math.min(low, camera.CFrame.Position.Y)
	end)
	root.CFrame, root.Anchored = CF.new(at + V3.new(0, 3, 0)), false
	Sim.advance(3)
	check("in the abyss oneself: seen from outside, never from under the floor", outside and low > 1, low)
	check("in the abyss oneself: everything is back", camera.CameraType == R.Enum.CameraType.Custom and player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui").Enabled and not player:FindFirstChild("PlayerGui"):FindFirstChild("UltScene"))
	check("in the abyss oneself: no errors", #Sim.errors == 0)
	for _, e in Sim.errors do print("ERROR", e) end

	-- and this time it kills: the server puts him back on the floor where he stood, the film goes on to its end
	open()
	Sim.advance(p.still - p.gather + 0.2)
	humanoid.Health = 0
	Sim.advance(0.6)
	check("killed in the abyss: he still sees the water close", camera.CameraType == R.Enum.CameraType.Scriptable)
	hero:Destroy()
	hero = spawnBody()
	root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
	hero:PivotTo(CF.new(140, 3, 90))
	Sim.advance(3)
	check("killed in the abyss: the camera is with the new body", camera.CameraType == R.Enum.CameraType.Custom and (camera.CFrame.Position - root.CFrame.Position).Magnitude < 45 and camera.CameraSubject == humanoid,
		string.format("%.1f studs away", (camera.CFrame.Position - root.CFrame.Position).Magnitude))
	check("killed in the abyss: the buttons are back", player:FindFirstChild("PlayerGui"):FindFirstChild("CombatGui").Enabled and not player:FindFirstChild("PlayerGui"):FindFirstChild("UltScene"))
	-- the demon leaves the game in the middle of it
	open()
	Sim.advance(2)
	other:Destroy()
	Sim.advance(8)
	check("killed in the abyss: the film ends some time", camera.CameraType == R.Enum.CameraType.Custom)
	hero:Destroy()
	hero = spawnBody()
	root, humanoid = hero:FindFirstChild("HumanoidRootPart"), hero:FindFirstChildOfClass("Humanoid")
	hero:PivotTo(CF.new(0, 3, 6))
	Sim.advance(2)
	check("killed in the abyss: no errors", #Sim.errors == 0)
	for _, e in Sim.errors do print("ERROR", e) end
end

-- Somebody else, near, far and too far away to be seen.
if not process.args[2] then
	reset("normal")
	root.CFrame = CF.new(0, 3, 40)
	Sim.advance(8) -- the aura of the hero before is gone
	local other = Sim.body("Other", {})
	other.Parent = Sim.workspace
	local function draws(far: number): number
		local at, before, most = V3.new(0, 0, 40 - far), count(), 0
		other:PivotTo(CF.new(at + V3.new(0, 3, 0)))
		storage:FindFirstChild("Combat"):FireAllClients("cast", other, "earth", "ult", { from = CF.new(at + V3.new(0, 3, 0)), at = at + V3.new(0, 0, -15), look = V3.new(0, 0, -1), foot = at, length = 50, seed = 7 })
		Sim.advance(2.5, function() most = math.max(most, count() - before) end)
		Sim.advance(6)
		return most
	end
	local near, far, gone = draws(60), draws(220), draws(500)
	check("others: seen from near and from far", near > 10 and far > 5 and far <= near, `{near} and {far} parts`)
	check("others: nothing is drawn too far away", gone <= 0, `{gone} parts`)
	local function clear(): number return other:FindFirstChild("Head").LocalTransparencyModifier end
	other:PivotTo(CF.new(root.CFrame.Position:Lerp(Sim.look().Position, 0.4)))
	Sim.advance(0.3)
	check("others: whoever stands before the camera is a ghost", clear() > 0.5, clear())
	other:PivotTo(CF.new(8, 3, 34))
	Sim.advance(0.3)
	check("others: and is himself again beside the hero", clear() == 0, clear())
	-- The same in the film of an ultimate: who stands close before the lens is a ghost, who is being filmed is not.
	local spot = V3.new(0, 0, 10)
	storage:FindFirstChild("Combat"):FireAllClients("cast", hero, "earth", "ult", { from = root.CFrame, at = spot, look = V3.new(0, 0, -1), foot = V3.new(0, 0, 40), length = 50, seed = 7 })
	Sim.advance(1.5)
	local eye = Sim.workspace.CurrentCamera.CFrame
	check("others: the film is running", Sim.workspace.CurrentCamera.CameraType == R.Enum.CameraType.Scriptable, `{(eye.Position - spot).Magnitude} studs away`)
	other:PivotTo(CF.new(eye.Position + eye.LookVector * 8 + V3.new(0, -1, 0))) -- the camera is still moving
	Sim.advance(0.25)
	check("others: whoever stands before the lens of the film is a ghost", clear() > 0.5, clear())
	other:PivotTo(CF.new(spot + V3.new(0, 3, 0)))
	Sim.advance(0.25)
	check("others: whoever is filmed is not", clear() == 0, clear())
	eye = Sim.workspace.CurrentCamera.CFrame
	other:PivotTo(CF.new(eye.Position + eye.LookVector * 9))
	Sim.advance(0.25)
	check("others: again a ghost", clear() > 0.5, clear())
	Sim.advance(9)
	other:PivotTo(CF.new(8, 3, 34))
	Sim.advance(0.3)
	check("others: nobody stays a ghost after the film", clear() == 0 and Sim.workspace.CurrentCamera.CameraType ~= R.Enum.CameraType.Scriptable, clear())
	check("others: no errors", #Sim.errors == 0)
	for _, e in Sim.errors do print("ERROR", e) end
	other:Destroy()
end
for text, n in Sim.warnings do print("warning", n, text) end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
