-- Shows the lord of the eclipse: the film of his entrance that every player watches, his body, his steps and blows, the health bar. Where and when comes from TitanServer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Data, Kit, Ui = module("TitanData"), module("HeroKit"), module("BossUi")
local Wyrm = module("BossData")
local shapes = ReplicatedStorage:WaitForChild("Shapes")
if not shapes:WaitForChild("TitanTorso", 10) then return end
local Sky = module("TitanSky")
local remote = ReplicatedStorage:WaitForChild("Titan") :: RemoteEvent
local FX, ID, tween, during, rng = Kit.FX, Kit.ID, Kit.tween, Kit.during, Kit.rng
local range, seq, colors, up, around = Kit.range, Kit.seq, Kit.colors, Kit.up, Kit.around
local V, C, A, rgb, TAU = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, 2 * math.pi
local BACK, LINEAR = Enum.EasingStyle.Back, Enum.EasingStyle.Linear
local S: number, HOME: Vector3 = Data.SIZE, Data.HOME
local FLAT = V(1, 0, 1)
local WHITE, PALE, HOT, MAIN, CORE, DEEP, ROCK = Color3.new(1, 1, 1), rgb(255, 205, 190), rgb(255, 120, 60), rgb(255, 38, 60), rgb(255, 50, 176), rgb(130, 0, 26), rgb(48, 26, 36)
local FIRE, EMBER, SOOT = colors(PALE, HOT, MAIN, DEEP), colors(PALE, MAIN, DEEP), colors(rgb(120, 22, 34), rgb(24, 4, 12))
local SEAL, BOOM = "rbxassetid://__SEALTITAN__", "rbxassetid://__BOOMFIRE__" -- his circle; an explosion that cools down from yellow to black
local BURN = colors(WHITE, rgb(255, 190, 180), rgb(255, 120, 130))
local COLD, BLAZE = rgb(62, 0, 66), rgb(255, 208, 238) -- the light in his cracks when he is calm and when he strikes. Violet: everything round him is red

local function clock(): number return workspace:GetServerTimeNow() end
local function eye(): Vector3 local c = workspace.CurrentCamera return if c then c.CFrame.Position else HOME end
local function near(reach: number): boolean return (eye() - HOME).Magnitude < reach end
local function after(start: number, time: number, act: () -> ()) task.delay(math.max(start + time - clock(), 0), act) end -- in step with the server
local function boom(at: Vector3, power: number, time: number) Kit.shake(at, power, time) end
local function noise(at: Vector3, name: string, volume: number, speed: number) if near(220) then Kit.sound(at, name, volume, speed) end end
local function dust(at: Vector3, count: number, size: number, speed: number)
	Kit.smoke(at, count, size, speed, 1.7, SOOT, { box = V(size, 0.5, size), SpreadAngle = Vector2.new(80, 80), Transparency = seq(0.35, 0.6, 1) })
end

-- His body -------------------------------------------------------------------------------------------------
type Titan = {
	folder: Model, plates: { [string]: BasePart }, cores: { [string]: BasePart }, place: Vector3, look: Vector3, bones: { [string]: CFrame }, from: { [string]: CFrame }?, blend: number, clip: string?, start: number, birth: number,
	side: number, walk: number, step: number, lamp: PointLight, spots: { any }, glow: number, flash: number, health: number, gone: boolean,
}
local titan: Titan? = nil

local FLAMES = { -- bone, place in its frame, width, how many, how big
	{ "Head", V(0, 0.42, 0.18), 0.42, 12, 5.4 }, { "Torso", V(0.92, 1.42, 0.05), 0.42, 9, 4.6 }, { "Torso", V(-0.92, 1.42, 0.05), 0.42, 9, 4.6 }, { "ForearmR", V(0, -0.5, 0.2), 0.3, 7, 3.6 }, { "ForearmL", V(0, -0.5, 0.2), 0.3, 7, 3.6 },
}
-- The fire in his cracks is not the same everywhere: his face burns brightest, towards the hands and feet it cools down to violet. All in one colour nobody could tell where he looks.
local HEAT: { [string]: Color3 } = {
	Head = rgb(255, 176, 84), Torso = rgb(255, 64, 150), Arm = rgb(226, 40, 170), Forearm = rgb(255, 60, 176), Hand = rgb(255, 120, 190), Thigh = rgb(150, 26, 176), Shin = rgb(104, 20, 156),
}
local function shapeOf(bone: string): string return "Titan" .. string.gsub(bone, "[RL]$", "") end
local function awake(place: Vector3, look: Vector3): Titan
	if titan then return titan end
	local folder = Instance.new("Model")
	folder.Name = "TitanShown"
	folder.Parent = workspace
	local edge = Instance.new("Highlight")
	edge.FillTransparency, edge.OutlineColor, edge.OutlineTransparency, edge.DepthMode = 1, rgb(255, 150, 226), 0.3, Enum.HighlightDepthMode.Occluded
	edge.Parent = folder
	local t: Titan = {
		folder = folder, plates = {}, cores = {}, place = place, look = look, bones = {}, from = nil, blend = 0, clip = nil, start = 0, birth = os.clock(), side = 1, walk = 0, step = 0, lamp = nil :: any, spots = {}, glow = -1, flash = 0,
		health = 0, gone = false,
	}
	for _, bone in Data.BONES do
		local name = shapeOf(bone)
		local plate, core = Kit.mesh(name, C(0, -300, 0), S, 1e6), Kit.mesh(name .. "Core", C(0, -300, 0), S, 1e6)
		core.TextureID = ""
		core.Material, core.Color = Enum.Material.Neon, HEAT[string.gsub(bone, "[RL]$", "")] or CORE
		plate.Parent, core.Parent = folder, folder
		t.plates[bone], t.cores[bone] = plate, core
	end
	for _, f in FLAMES do
		local spot = Kit.spot(C(0, -300, 0), V(f[3], 0.05, f[3]) * S, 1e6)
		spot.Parent = folder
		local e = Kit.emitter(spot, Kit.with(Kit.BOOK, {
			Texture = ID.Flame, Color = colors(rgb(255, 176, 232), rgb(255, 50, 160), rgb(104, 0, 96)), LightEmission = 0.75, Brightness = 2, Rate = (f[4] :: number) * math.min(FX.quality, 1.2), Lifetime = range(0.55, 0.95), Speed = range(5, 11),
			EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16), Rotation = range(-14, 14), Size = seq(f[5] * 0.7, f[5], f[5] * 0.5), Transparency = seq(0.35, 0.25, 1), ZOffset = -2,
		}))
		table.insert(t.spots, { part = spot, bone = f[1], at = f[2], flame = e })
	end
	local back = Kit.spot(C(0, -300, 0), V(1.4, 1, 0.3) * S, 1e6) -- black smoke behind him, sparks out of his cracks
	back.Parent = folder
	Kit.emitter(back, Kit.with(Kit.BOOK, {
		Texture = ID.Smoke, Color = SOOT, LightEmission = 0.05, LightInfluence = 0.2, Rate = 7 * math.min(FX.quality, 1.2), Lifetime = range(1.6, 2.6), Speed = range(4, 9), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24),
		Rotation = range(0, 360), RotSpeed = range(-20, 20), Size = seq(6, 13, 17), Transparency = seq(0.55, 0.65, 1), ZOffset = -4,
	}))
	Kit.emitter(back, { Texture = ID.Glow, Color = FIRE, LightEmission = 1, Brightness = 4, Rate = 16 * FX.quality, Lifetime = range(1, 2.2), Speed = range(3, 12), SpreadAngle = Vector2.new(180, 180), Acceleration = up(7), Size = seq(0.55, 0), ZOffset = 1 })
	table.insert(t.spots, { part = back, bone = "Torso", at = V(0, 0.8, 0.45) })
	for i = -1, 1, 2 do -- his eyes
		local eye = Kit.spot(C(0, -300, 0), 0.2, 1e6)
		eye.Parent = folder
		Kit.emitter(eye, { Texture = ID.Glow, Color = colors(rgb(255, 246, 214), rgb(255, 190, 90)), LightEmission = 1, LightInfluence = 0, Brightness = 3, Rate = 5, Lifetime = range(0.5), Speed = range(0), Size = seq(2.2, 2.8, 2.2), Transparency = seq(1, 0.05, 1), LockedToPart = true, ZOffset = 1.5 })
		table.insert(t.spots, { part = eye, bone = "Head", at = V(i * 0.14, 0.1, -0.42) })
	end
	local front = Kit.spot(C(0, -300, 0), 0.2, 1e6)
	front.Parent = folder
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = rgb(255, 80, 180), 40, 0.6
	lamp.Parent = front
	t.lamp = lamp
	table.insert(t.spots, { part = front, bone = "Torso", at = V(0, 0.9, -1.35) })
	titan = t
	return t
end
local function asleep()
	local t = titan
	titan = nil
	if t then t.folder:Destroy() end
end
local function play(t: Titan, name: string?, start: number)
	t.from, t.blend = table.clone(t.bones), os.clock()
	t.clip, t.start = name, start
end
local function frame(t: Titan): CFrame return CFrame.lookAlong(t.place, t.look) end
local function mouth(t: Titan): Vector3
	local head = t.bones.Head
	return if head then head * (Data.MOUTH * S) else t.place + up(3.2 * S)
end

local MIDDLE = V(0, 2.5, 0)
local function foot(t: Titan, side: number) -- a step makes the floor shake
	local at = frame(t) * V(0.46 * S * side, 0.3, -0.5 * S * t.walk)
	dust(at, 6, 6, 10)
	noise(at, "CanyonStamp", 0.5, 0.34)
	boom(at, 0.55, 0.22)
end
local function move(t: Titan, dt: number)
	local boss = workspace:FindFirstChild(Data.NAME)
	local root = boss and boss:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and not t.gone then
		local was = t.place
		t.place = t.place:Lerp(root.Position - up(8), 1 - math.exp(-dt * 10))
		local want = root.CFrame.LookVector * FLAT
		if want.Magnitude > 0.1 then
			local turn = math.atan2(t.look:Cross(want).Y, t.look:Dot(want))
			t.look = (A(0, turn * (1 - math.exp(-dt * 8)), 0) * t.look * FLAT).Unit
		end
		local speed = ((t.place - was) * FLAT).Magnitude / math.max(dt, 1e-3)
		t.walk += (math.clamp(speed / Data.SPEED, 0, 1) - t.walk) * (1 - math.exp(-dt * 7))
		if t.walk > 0.06 then
			local old = t.step
			t.step += dt * math.min(speed * 0.6 / (S * math.max(t.walk, 0.3)), 1.1)
			if t.walk > 0.3 then
				if math.floor(old) ~= math.floor(t.step) then foot(t, 1) end
				if math.floor(old + 0.5) ~= math.floor(t.step + 0.5) then foot(t, -1) end
			end
		end
	else
		t.walk *= math.exp(-dt * 6)
	end
	local time, aim = clock() - t.start, 0
	if t.clip == "laser" then
		local a = Data.ATTACKS.laser
		aim = Data.laserAngle(math.clamp((time - a.wind) / a.sweep, 0, 1), t.side) * math.clamp(time / 0.9, 0, 1) * math.clamp((a.time - time) / 0.7, 0, 1)
	end
	if t.clip and not t.gone and time > Data.LENGTH[t.clip] then
		t.from, t.blend, t.clip = table.clone(t.bones), os.clock(), nil
	end
	local pose, c = Data.pose(t.clip, time, os.clock() - t.birth, t.walk, t.step, aim)
	local base, mix = frame(t), math.clamp((os.clock() - t.blend) / 0.22, 0, 1)
	mix = mix * mix * (3 - 2 * mix)
	for bone, local_ in pose do
		local at = MIDDLE + (local_.Position - MIDDLE) * c.size
		local goal = base * C(at * S) * local_.Rotation
		if t.from and mix < 1 and t.from[bone] then goal = t.from[bone]:Lerp(goal, mix) end
		t.bones[bone] = goal
		Kit.put(t.plates[bone], goal, S * math.max(c.size, 0.02))
		Kit.put(t.cores[bone], goal, S * math.max(c.size, 0.02))
	end
	for _, s in t.spots do s.part.CFrame = C(t.bones[s.bone] * (s.at * S)) end
	-- the light in his cracks breathes, rises before a blow and jumps when he is hit
	local humanoid = boss and boss:FindFirstChildOfClass("Humanoid")
	if humanoid then
		if humanoid.Health < t.health - 0.5 then t.flash = 1 end
		t.health = humanoid.Health
	end
	t.flash = math.max(t.flash - dt * 6, 0)
	local angry = boss ~= nil and boss:GetAttribute("Rage") == true
	local glow = c.glow + 0.16 * math.sin(os.clock() * 2.6) + (if angry then 0.5 else 0) + t.flash * 2.2
	if math.abs(glow - t.glow) > 0.03 then
		t.glow = glow
		local color = if glow < 1.7 then COLD:Lerp(CORE, math.clamp(glow / 1.7, 0, 1) ^ 1.15) else CORE:Lerp(BLAZE, math.clamp((glow - 1.7) / 2.3, 0, 1))
		for _, core in t.cores do core.Color = color end
		t.lamp.Brightness = 0.3 + 0.3 * glow
	end
end

-- The entrance ---------------------------------------------------------------------------------------------
local function fist(at: Vector3) -- a hand falls on the edge of the rift
	Kit.crack(at, 26, 5, MAIN)
	dust(at, 14, 9, 26)
	Kit.debris(at, 9, 2.4, 34, 1.3, ROCK)
	Kit.sparks(at, 26, 46, 1, 0.8, FIRE)
	Kit.ring(at, 3, 34, 0.5, PALE, MAIN)
	noise(at, "CanyonStamp", 1, 0.36)
	boom(at, 2.6, 0.5)
end
local function hole(place: Vector3, time: number) -- the rift in the floor that he climbs out of
	local at = place + up(0.22)
	Kit.floor(at, SEAL, 6, 64, 0.9, time, rgb(255, 70, 80), { bright = 1.7, spin = 0.03, close = 0.8, high = 0.02 })
	Kit.floor(at, ID.Pool, 2, 40, 0.7, time, WHITE, { bright = 1.25, spin = 0.16, close = 0.9, high = 0.08 })
	Kit.floor(at, ID.Pool, 1, 27, 0.8, time, rgb(255, 120, 110), { bright = 1, spin = -0.24, close = 0.9, high = 0.14 })
	Kit.field(C(at), V(24, 0.4, 24), 30 * FX.quality, time - 1.2, { Color = FIRE, Size = seq(0.9, 0), Speed = range(12, 30), Lifetime = range(0.8, 1.8) })
	Kit.field(C(at), V(20, 0.4, 20), 7, time - 1.2, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = SOOT, LightEmission = 0.05, LightInfluence = 0.2, Brightness = 1, Size = seq(8, 15, 20), Lifetime = range(1.4, 2.2), Speed = range(8, 16), Transparency = seq(0.5, 0.65, 1), Rotation = range(0, 360) }))
	Kit.light(at + up(3), MAIN, 60, 3, time)
end
local function enter(start: number)
	local t = awake(HOME, Data.FACE)
	t.place, t.look, t.gone = HOME, Data.FACE, false
	play(t, "enter", start)
	t.from = nil
	task.spawn(function()
		Ui.watch(start, Data.ENTER, function(x) return CFrame.lookAt(HOME + Data.track(Data.CAMERA, x), HOME + Data.track(Data.LOOK, x)), Data.track(Data.FOV, x) end)
	end)
	local events: { { any } } = {
		{ 0.05, function() boom(eye(), 0.7, 0.8) end },
		{ 0.3, function() -- the first crack in the sky
			for i = 0, 2 do
				task.delay(i * 0.13, function() Kit.bolt(Sky.PLACE + V(rng:NextNumber(-20, 20), 150 - i * 40, 4), Sky.PLACE + V(rng:NextNumber(-50, 50), -90 - i * 25, 4), 30, PALE, MAIN, 0.3, { length = 200 }) end)
			end
			noise(eye(), "Thunder", 0.8, 0.7)
		end },
		{ Data.DARK, function()
			Sky.open(true)
			noise(eye(), "Thunder", 1, 0.4)
			boom(eye(), 3, 1.1)
		end },
		{ Data.DARK + 0.5, function() noise(eye(), "Whoosh", 1, 0.3) end },
		{ 2.3, function()
			hole(HOME, 8.2)
			boom(HOME, 1.4, 1)
		end },
		{ 4.05, function() fist(frame(t) * (V(1.5, 0.02, -0.85) * S)) end },
		{ 4.8, function() fist(frame(t) * (V(-1.5, 0.02, -0.85) * S)) end },
		{ 5.2, function() boom(HOME, 0.9, 2.6) end },
		{ 7.5, function() fist(frame(t) * (V(0.6, 0.02, -0.5) * S)) end },
		{ 9.55, function() -- roars
			local at = mouth(t)
			Ui.title("ВЛАДЫКА ЗАТМЕНИЯ", rgb(255, 92, 92), rgb(40, 0, 10), 1.7)
			noise(at, "Thunder", 1, 0.32)
			noise(at, "Whoosh", 1, 0.25)
			boom(HOME, 3.2, 1.5)
			for i = 0, 3 do
				task.delay(i * 0.16, function()
					Kit.ring(HOME + up(0.6), 14, 110, 0.9, PALE, MAIN)
					Kit.burst(Kit.spot(at, 0.2, 1.4), 1, { Texture = ID.Ring, Color = colors(PALE, MAIN), Lifetime = range(0.8), Speed = range(0), Size = seq(4, 74), Transparency = seq(0.1, 1), LightEmission = 1, Brightness = 3, ZOffset = 2 })
				end)
			end
			for i = 1, 6 do
				task.delay(i * 0.14, function()
					local a = i / 6 * TAU + 0.5
					Kit.bolt(HOME + around(a, 30, 90), HOME + around(a + 0.4, 34), 7, PALE, MAIN, 0.4, { flicker = true })
					Kit.crack(HOME + around(a + 0.4, 34), 13, 2.4, MAIN)
				end)
			end
			dust(HOME + up(1), 22, 14, 50)
			if FX.flashes then FX.screenFlash() end
		end },
	}
	for _, e in events do after(start, e[1], e[2]) end
end

-- What he does -------------------------------------------------------------------------------------------------
local WARN = rgb(255, 206, 84) -- the world is red here, so what warns is yellow
local function danger(at: Vector3, radius: number, time: number) -- here it will hit: the inner ring reaches the outer one when it does
	if time < 0.05 then return end
	Kit.floor(at, ID.Pool, radius * 2, radius * 2.15, 0.2, time + 0.1, rgb(120, 16, 20), { bright = 1, high = 0.18, clear = 0.25, spin = 0.05 })
	Kit.floor(at, ID.Ring, radius * 2.6, radius * 2.2, 0.15, time, WARN, { bright = 1.6, high = 0.24 })
	Kit.floor(at, ID.Ring, 1.5, radius * 2.2, time, time, WARN, { bright = 1.6, high = 0.27, style = LINEAR })
end
local function blast(at: Vector3, size: number, strong: boolean?)
	local hides = Kit.covers(at + up(size * 0.26), size) -- in front of the own hero it is smaller and thin
	local wide = size * (1 - 0.35 * hides)
	Kit.flip(at + up(wide * 0.26), BOOM, wide, 0.75, BURN, { LightEmission = 0.3, Brightness = 1.6, Transparency = seq(0.62 * hides) }, if strong and hides < 0.3 then 2 else 1)
	Kit.sparks(at + up(1), if strong then 34 else 14, size * 2.6, 1.1, 0.9, FIRE, { Acceleration = up(-40) })
	Kit.ring(at + up(0.3), size * 0.3, size * 1.7, 0.4, PALE, MAIN)
	dust(at, math.ceil((if strong then 14 else 6) * (1 - 0.7 * hides)), size * 0.5, size * 1.4)
end

local SHOW: { [string]: (Titan, number, CFrame, any) -> () } = {
	smash = function(t, start, body)
		local a = Data.ATTACKS.smash
		local at = body * V(0, 0, -a.ahead)
		danger(at, a.radius, start + a.wind - clock())
		after(start, 0.55, function() Kit.light(at + up(26), MAIN, 50, 5, 0.8) end)
		after(start, a.wind, function()
			Kit.crack(at, 44, 5, MAIN)
			blast(at, 22, true)
			Kit.debris(at, 14, 3, 52, 1.6, ROCK)
			for i = 1, 11 do -- the floor breaks up around the fists
				local w = i / 11 * TAU
				task.delay(rng:NextNumber(0, 0.12), function()
					Kit.grow("Thorn", C(at + around(w, a.radius * 0.86)) * A(0, -w + math.pi / 2, 0) * A(-0.55, 0, 0), rng:NextNumber(5, 9), 0.16, 0.9)
				end)
			end
			Kit.light(at + up(4), HOT, 50, 8, 0.5)
			noise(at, "CanyonStamp", 1, 0.3)
			noise(at, "Thunder", 0.8, 0.5)
			boom(at, 3.4, 0.7)
		end)
	end,
	stomp = function(t, start, body)
		local a = Data.ATTACKS.stomp
		local at = body * V(0.55 * S, 0, -0.4 * S)
		danger(at, 7, start + a.wind - clock())
		after(start, a.wind, function()
			local middle = body.Position
			fist(at)
			local rings = {}
			for i, layer in { { 1, HOT, 0.1, 22 }, { 0.965, MAIN, 0.35, 44 }, { 1.02, DEEP, 0.55, 30 } } do rings[i] = { part = Kit.mesh("Torus", C(middle), 1, 4, Kit.neon(layer[2] :: Color3, layer[3] :: number)), k = layer[1] :: number, high = layer[4] :: number } end
			local wave = Kit.floor(middle, ID.Ring, 4, 4, 0.05, 4, MAIN, { bright = 2, high = 0.2 })
			local life, mark = (a.to - a.from) / a.speed, 0
			during(life, function(x)
				local radius = a.from + x * (a.to - a.from)
				for _, r in rings do Kit.put(r.part, C(middle + up(0.8)), V(radius * 2 * r.k, r.high * (1 - 0.5 * x), radius * 2 * r.k)) end
				wave.Size = V(radius * 2.2, 0.05, radius * 2.2)
				if x > mark then -- stones and fire run along with it
					mark = x + 0.055
					for i = 1, math.floor(7 * math.clamp(FX.quality, 0.5, 1.2)) do
						local p = middle + around(rng:NextNumber(0, TAU), radius)
						if (p - eye()).Magnitude < 90 then
							Kit.flip(p + up(1.4), BOOM, 5, 0.55, BURN, { LightEmission = 0.3, Brightness = 1.6, EmissionDirection = Enum.NormalId.Top, Speed = range(3, 6) })
							if i % 3 == 0 then Kit.debris(p, 1, 1.4, 22, 0.8, ROCK) end
						end
					end
				end
			end, function()
				for _, r in rings do r.part:Destroy() end
				wave:Destroy()
			end)
		end)
	end,
	laser = function(t, start, body, more)
		local a = Data.ATTACKS.laser
		t.side = more.side
		local wait = start + a.wind - clock()
		for i = 0, 10 do -- the way it will take
			Kit.floor(Data.laserSpot(body, i / 10, more.side, more.far), ID.Ring, 0.5, 5, 0.3 + i * 0.05, wait + a.sweep * i / 10, WARN, { bright = 1.6, high = 0.24, close = 0.2 })
		end
		local ball = Kit.spot(mouth(t), 0.4, a.time)
		do
			local charge = Kit.emitter(ball, { Texture = ID.Glow, Color = colors(PALE, HOT, MAIN), LightEmission = 1, Brightness = 2, Rate = 16, Lifetime = range(0.3), Speed = range(0), Size = seq(6, 2), Transparency = seq(0.4, 1), ZOffset = 3 })
			local drawn = Kit.emitter(ball, { Texture = ID.Glow, Color = EMBER, LightEmission = 1, Brightness = 4, Rate = 60 * FX.quality, Lifetime = range(0.4), Speed = range(-34, -26), SpreadAngle = Vector2.new(180, 180), Size = seq(0.2, 1.1), Transparency = seq(1, 0), Squash = seq(1.5), Orientation = Enum.ParticleOrientation.VelocityParallel })
			during(a.time - 0.6, function() ball.Position = mouth(t) end, function() charge.Enabled = false end)
			task.delay(wait, function() drawn.Enabled = false end)
		end
		noise(HOME, "Whoosh", 1, 0.4)
		after(start, a.wind, function()
			local first = Data.laserSpot(body, 0, more.side, more.far)
			local holder, tip, beams = Kit.ray(mouth(t), first, 6, MAIN, a.sweep + 0.3, { keep = true, speed = 6, length = 26 })
			noise(first, "Thunder", 1, 1.4)
			noise(first, "Whoosh", 1, 0.3)
			local hot = Kit.spot(first, 0.4, a.sweep + 1)
			local lamp = Kit.light(hot, HOT, 34, 5, a.sweep + 0.4)
			lamp.Brightness = 2
			local spray = Kit.emitter(hot, { Texture = ID.Glow, Color = FIRE, LightEmission = 1, Brightness = 5, Rate = 110 * FX.quality, Lifetime = range(0.3, 0.8), Speed = range(18, 52), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(65, 65), Acceleration = up(-60), Size = seq(1.2, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.6) })
			local mark = 0
			during(a.sweep, function(x)
				local at = Data.laserSpot(body, x, more.side, more.far)
				local from = mouth(t)
				holder.Position, tip.WorldPosition, hot.Position = from, at, at + up(0.6)
				local wide = 1 + 0.12 * math.sin(os.clock() * 60)
				for i, beam in beams do
					beam.Width0 = 6 * ({ 1.15, 0.7, 0.3 })[i] * wide * 0.7
					beam.Width1 = 6 * ({ 1.15, 0.7, 0.3 })[i] * wide
				end
				if x > mark then
					mark = x + 0.05
					Kit.floor(at, ID.Crack, 5, 13, 0.1, 2.6, rgb(255, 70, 40), { bright = 2.2, high = 0.14 })
					task.delay(0.28, blast, at, 10)
					boom(at, 1.1, 0.25)
				end
			end, function()
				spray.Enabled = false
				for _, beam in beams do tween(beam, 0.25, { Width0 = 0, Width1 = 0 }) end
			end)
		end)
	end,
	meteors = function(t, start)
		after(start, 0.7, function()
			noise(HOME, "Whoosh", 1, 0.35)
			for _, bone in { "HandR", "HandL" } do
				local at = t.bones[bone]
				if at then
					Kit.star(at.Position + up(3), 26, 0.5, colors(PALE, MAIN))
					Kit.bolt(at.Position + up(2), Sky.PLACE:Lerp(at.Position, 0.55), 6, PALE, MAIN, 0.5, { flicker = true })
				end
			end
		end)
	end,
	hole = function(t, start, body)
		local a = Data.ATTACKS.hole
		local floor = body * V(0, 0, -a.ahead)
		local at = floor + up(15) -- the hero has to be seen below it
		local fit = math.clamp((eye() - at).Magnitude / 42, 0.5, 1) -- it hangs over the one he aims at: for him it is smaller, from far away it looks as big
		local spot = Kit.spot(mouth(t), 0.4, a.time + 1)
		local ball = Instance.new("Part")
		ball.Shape, ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = Enum.PartType.Ball, true, false, false, false, false
		ball.Material, ball.Color, ball.Size = Enum.Material.SmoothPlastic, Color3.new(0, 0, 0), Vector3.one
		ball.Parent = spot
		local function face(size: number, life: number, spin: number, texture: string, color: Color3, z: number, clear: number) -- always turned to the camera
			Kit.burst(spot, 1, { Texture = texture, Color = colors(color), LightEmission = if texture == ID.Hole then 0.05 else 1, Brightness = 2, Lifetime = range(life), Speed = range(0), LockedToPart = true, RotSpeed = range(spin), Rotation = range(0, 360), Size = seq(size), Transparency = seq(1, clear, clear, clear, clear, clear, 1), ZOffset = z })
		end
		face(14, a.wind - 0.1, 260, ID.Hole, WHITE, 3, 0)
		after(start, a.wind - 0.42, function() -- grows while he throws it: the picture of the ring must never come later than the ball
			if not spot.Parent then return end
			local life = 0.42 + a.pull + 0.1
			local size, clear = {}, {}
			for _, key in { { 0, 9 }, { 0.42 / life, 26 }, { 0.6 / life, 31 }, { 1, 32 } } do table.insert(size, NumberSequenceKeypoint.new(key[1], key[2] * fit)) end
			for _, key in { { 0, 1 }, { 0.12 / life, 0 }, { 0.95, 0 }, { 1, 1 } } do table.insert(clear, NumberSequenceKeypoint.new(key[1], key[2])) end
			Kit.burst(spot, 1, { Texture = ID.Hole, Color = colors(WHITE), LightEmission = 0.05, Brightness = 2, Lifetime = range(life), Speed = range(0), LockedToPart = true, RotSpeed = range(190), Rotation = range(0, 360), Size = NumberSequence.new(size), Transparency = NumberSequence.new(clear), ZOffset = 6 }) -- its black disc is a third of it and hides the edge of the ball
		end)
		local pull = Kit.emitter(spot, { Texture = ID.Glow, Color = EMBER, LightEmission = 1, Brightness = 4, Rate = 70 * FX.quality, Lifetime = range(0.55), Speed = range(-30, -20), SpreadAngle = Vector2.new(180, 180), Size = seq(0.2, 1.2), Transparency = seq(1, 0), Squash = seq(1.8), Orientation = Enum.ParticleOrientation.VelocityParallel })
		local stones = {}
		danger(floor, a.radius, start + a.wind + a.pull - clock())
		after(start, a.wind, function()
			face(44 * fit, a.pull + 0.1, -70, ID.Swirl, rgb(150, 10, 30), 0, 0.5)
			Kit.floor(floor, ID.Swirl, 16, a.reach * 2, 0.4, a.pull, rgb(180, 10, 30), { bright = 1.5, spin = -0.55, close = 0.18, high = 0.15, clear = 0.35 })
			pull.Rate, pull.Speed, pull.Lifetime, pull.Size = 90 * FX.quality, range(-46, -34), range(0.75), seq(0.3, 2.2)
			for i = 1, math.floor(9 * math.clamp(FX.quality, 0.5, 1.2)) do
				local k = rng:NextNumber(1.4, 3.6)
				stones[i] = { part = FX.rock(C(floor), V(k, k * 0.8, k * 0.9), ROCK, a.pull + 1), angle = rng:NextNumber(0, TAU), far = rng:NextNumber(16, 38), high = rng:NextNumber(-9, 5), late = rng:NextNumber(0, 0.35) }
			end
			noise(at, "Whoosh", 1, 0.22)
			noise(at, "Thunder", 0.7, 0.35)
		end)
		during(a.wind + a.pull, function(x)
			local time = x * (a.wind + a.pull)
			local right, left = t.bones.HandR, t.bones.HandL
			local palms = if right and left then (right.Position + left.Position) / 2 + t.look * 2 else mouth(t)
			local k = Kit.smooth(a.wind - 0.35, a.wind + 0.1, time)
			local here = palms:Lerp(at, k) + up(5 * 4 * k * (1 - k) * 0.4)
			spot.Position = here
			ball.Position = here
			local size = 3.8 * Kit.smooth(0.25, 1.2, time) * (1 - k) + (8.8 * fit + 0.4 * math.sin(os.clock() * 30)) * k
			if time > a.wind + a.pull - 0.14 then size *= 0.35 end
			ball.Size = Vector3.one * math.max(size, 0.1)
			if k >= 1 then
				local p = (time - a.wind) / a.pull
				for _, s in stones do
					local q = math.clamp((p - s.late) / (1 - s.late), 0, 1) ^ 1.7
					s.angle += 0.045 + 0.1 * q
					s.part.CFrame = C(at + around(s.angle, s.far * (1 - q), s.high * (1 - q) - 6 * (1 - math.min(p * 6, 1)))) * A(s.angle * 3, s.angle * 2, 0)
					s.part.LocalTransparencyModifier = 1 - Kit.smooth(9, 17, (s.part.Position - eye()).Magnitude) -- one that flies past the camera would hide everything
				end
				if time < a.wind + a.pull - 0.2 then boom(at, 0.5, 0.2) end
			end
		end, function()
			pull.Enabled = false
			spot:Destroy()
			for _, s in stones do s.part:Destroy() end
			Kit.star(at, 44, 0.3, colors(WHITE, PALE, MAIN))
			blast(at - up(6), 20, true)
			for i = 1, 5 do blast(floor + around(i * 1.257, a.radius * 0.75), 11) end
			Kit.crack(floor, 46, 4.5, MAIN)
			Kit.debris(floor, 16, 2.6, 60, 1.6, ROCK)
			Kit.ring(floor + up(0.5), 8, a.radius * 5, 0.6, PALE, MAIN)
			Kit.light(at, HOT, 60, 9, 0.6)
			noise(at, "Thunder", 1, 0.5)
			noise(at, "CanyonStamp", 1, 0.28)
			boom(at, 3.6, 0.8)
		end)
		-- everybody is drawn towards it; each client moves its own hero
		local start_, link = start + a.wind, nil :: RBXScriptConnection?
		link = RunService.Heartbeat:Connect(function(dt)
			local now = clock()
			if now < start_ then return end
			if now > start_ + a.pull and link then link:Disconnect() return end
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not root or not humanoid or humanoid.Health <= 0 or root.Anchored then return end
			local way = (floor - root.Position) * FLAT
			if way.Magnitude < 2.5 or way.Magnitude > a.reach then return end
			root.CFrame += way.Unit * a.force * math.min((now - start_) / 0.5, 1) * dt
		end)
	end,
	thorns = function(t, start, body, more)
		local a = Data.ATTACKS.thorns
		local from = body.Position
		local wait = start + a.wind - clock()
		for _, way in more.ways do -- the floor glows where they will come out
			for i = 1, 9 do
				task.delay(math.max(wait, 0) * i / 14, function()
					Kit.floor(from + way * (Data.BODY * 0.6 + a.length * (i - 0.5) / 9), ID.Crack, 3, a.width * 3, 0.15, wait * (1 - i / 14) + 0.3 + a.length * i / 9 / a.speed, MAIN, { bright = 2.2, high = 0.14 })
				end)
			end
		end
		after(start, 0.55, function()
			fist(body * V(1.05 * S, 0, -1.2 * S))
		end)
		after(start, a.wind, function()
			noise(from, "Thunder", 0.9, 0.6)
			boom(from, 2, 0.9)
			local steps = math.floor(a.length / 4.4)
			for _, way in more.ways do
				local side = way:Cross(Vector3.yAxis)
				for i = 1, steps do
					task.delay(i * 4.4 / a.speed, function()
						local p = from + way * (Data.BODY * 0.6 + i * 4.4)
						local fit = math.clamp((p - eye()).Magnitude / 46, 0.15, 1) ^ 1.2 * (1 - 0.6 * Kit.covers(p + up(3), 9)) -- not a wall in front of the camera or of the hero
						for n = -1, 1 do
							local big = (if n == 0 then 12 else 7) * rng:NextNumber(0.85, 1.2) * (1 - 0.25 * i / steps) * fit
							Kit.grow("Thorn", CFrame.lookAlong(p + side * n * 2.6, way) * A(-0.42 + rng:NextNumber(-0.15, 0.15), 0, -0.35 * n), big, 0.13, 0.75 + 0.02 * i)
						end
						if i % 2 == 0 then
							Kit.debris(p, 2, 1.5, 30, 0.9, ROCK)
							dust(p, 3, 6, 14)
							Kit.sparks(p + up(1), 8, 34, 0.9, 0.6, FIRE)
						end
					end)
				end
			end
		end)
	end,
	roar = function(t, start)
		after(start, 0.65, function()
			Sky.rage(true)
			Ui.say("Владыка Затмения в ярости!", 2.4, rgb(255, 120, 110))
			local at = mouth(t)
			noise(at, "Thunder", 1, 0.34)
			noise(at, "Whoosh", 1, 0.25)
			boom(HOME, 3, 1.3)
			for i = 0, 3 do
				task.delay(i * 0.2, function()
					Kit.ring(t.place + up(0.6), 10, 96, 0.8, PALE, MAIN)
					Kit.burst(Kit.spot(at, 0.2, 1.2), 1, { Texture = ID.Ring, Color = colors(PALE, MAIN), Lifetime = range(0.7), Speed = range(0), Size = seq(4, 66), Transparency = seq(0.1, 1), LightEmission = 1, Brightness = 3, ZOffset = 2 })
				end)
			end
			for i = 1, 5 do Kit.bolt(t.place + around(i * 1.25, 24, 80), t.place + around(i * 1.25 + 0.3, 20), 6, PALE, MAIN, 0.45, { flicker = true }) end
		end)
	end,
}

local function meteor(place: Vector3, wind: number) -- falls out of the burning ring
	local a = Data.ATTACKS.meteors
	danger(place, a.radius, wind)
	local fall = 0.85
	task.delay(math.max(wind - fall, 0), function()
		local from = place + (Data.SKY + V(rng:NextNumber(-0.25, 0.25), 0.55, 0)).Unit * 150
		local size = rng:NextNumber(5.5, 8)
		local rock = Kit.mesh("Boulder", C(from), size, fall + 0.2, { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(235, 92, 104) })
		local seen = (place - eye()).Magnitude < 130
		local flame = Kit.spot(from, size * 0.4, fall + 1.2)
		local e = Kit.emitter(flame, Kit.with(Kit.BOOK, { Texture = BOOM, Color = BURN, LightEmission = 0.3, Brightness = 1.6, Rate = (if seen then 34 else 14) * math.min(FX.quality, 1.2), Lifetime = range(0.35, 0.6), Speed = range(0, 4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(size * 1.7, size * 0.8), Transparency = seq(0.1, 1) }))
		Kit.streak(flame, size * 0.8, 0.32, HOT, DEEP)
		during(fall, function(x)
			local at = from:Lerp(place + up(size * 0.3), x ^ 1.5)
			flame.Position = at
			Kit.put(rock, C(at) * A(x * 7, x * 5, 0), size)
		end, function()
			e.Enabled = false
			rock:Destroy()
			blast(place, 15, seen)
			Kit.crack(place, 18, 3, MAIN)
			if seen then
				Kit.debris(place, 7, 1.8, 40, 1.1, ROCK)
				Kit.light(place + up(3), HOT, 30, 6, 0.4)
				noise(place, "CanyonStamp", 0.8, 0.42)
				boom(place, 1.3, 0.35)
			end
		end)
	end)
end

local function defeat(t: Titan, start: number) -- the eclipse swallows him
	local at = function(): Vector3 return t.place + up(MIDDLE.Y * S) end
	after(start, 1, function()
		fist(t.place + t.look * 6)
		dust(t.place + up(1), 18, 11, 34)
	end)
	for i = 1, 9 do -- light breaks out of the cracks
		after(start, 1.5 + i * 0.22, function()
			local way = rng:NextUnitVector()
			way = V(way.X, math.abs(way.Y) * 0.8, way.Z).Unit
			Kit.ray(at(), at() + way * rng:NextNumber(30, 60), rng:NextNumber(2, 5), PALE:Lerp(MAIN, 0.35), 0.8, { length = 40 })
			Kit.sparks(at() + way * 6, 14, 40, 1.2, 0.7, FIRE)
			boom(t.place, 0.6 + i * 0.12, 0.3)
		end)
	end
	after(start, 2.6, function()
		local spot = Kit.spot(at(), 0.4, 2.4)
		Kit.burst(spot, 1, { Texture = ID.Hole, Color = colors(WHITE), LightEmission = 0.35, Brightness = 2, Lifetime = range(1.6), Speed = range(0), RotSpeed = range(300), Size = seq(2, 30, 62, 80), Transparency = seq(0.6, 0, 0, 0, 0.1), ZOffset = -3 })
		Kit.emitter(spot, { Texture = ID.Glow, Color = EMBER, LightEmission = 1, Brightness = 4, Rate = 110 * FX.quality, Lifetime = range(0.8), Speed = range(-56, -40), SpreadAngle = Vector2.new(180, 180), Size = seq(0.3, 2), Transparency = seq(1, 0), Squash = seq(1.8), Orientation = Enum.ParticleOrientation.VelocityParallel })
		task.delay(1.4, function() for _, e in spot:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end end)
		noise(at(), "Whoosh", 1, 0.2)
	end)
	after(start, Data.GONE, function()
		local middle = at()
		asleep()
		Sky.close()
		Kit.star(middle, if FX.flashes then 74 else 34, 0.45, colors(PALE, MAIN)) -- it may dazzle, but the arena stays visible
		blast(middle - up(8), 38, true)
		blast(t.place, 26, true)
		for i = 0, 2 do task.delay(i * 0.12, function() Kit.ring(t.place + up(1), 10, 130 - i * 24, 0.9, WHITE, MAIN) end) end
		Kit.debris(middle, 26, 4.5, 74, 2.4, ROCK, { spread = 1.4 })
		Kit.crack(t.place, 60, 5, MAIN)
		Kit.light(middle, PALE, 60, 4, 0.9)
		noise(middle, "Thunder", 1, 0.36)
		boom(t.place, 4, 1.2)
	end)
end
local function sink(t: Titan, start: number)
	hole(t.place, Data.SINK + 0.4)
	after(start, 0.8, function()
		noise(mouth(t), "Thunder", 1, 0.3)
		boom(t.place, 2, 1.4)
	end)
	after(start, Data.SINK - 0.2, function()
		asleep()
		Sky.close()
		dust(t.place + up(1), 16, 12, 30)
		Kit.ring(t.place + up(0.6), 6, 80, 0.7, PALE, MAIN)
	end)
end

-- What the server says --------------------------------------------------------------------------------------------
local function warm(time: number) -- shows him under the ground first: without this he climbs out before his meshes and pictures have loaded
	for _, bone in Data.BONES do
		local name = shapeOf(bone)
		Kit.mesh(name, C(HOME - up(90)), S * 0.5, time)
		Kit.mesh(name .. "Core", C(HOME - up(90)), S * 0.5, time)
	end
	for i, texture in { SEAL, ID.Eclipse, ID.Rift, ID.Hole, ID.Swirl, ID.Pool, BOOM, ID.Flame } do Kit.floor(HOME - V(i * 8, 80, 0), texture, 6, 6, 0.1, time, WHITE) end
	Kit.warm("titan")
	Kit.develop({ BOOM, ID.Flame, ID.Smoke, ID.Hole, ID.Swirl, ID.Ring, ID.Impact, ID.Glow, ID.Dust, ID.Bolt, ID.BoltB }, time)
end
local finished: Instance? = nil -- the server keeps its model a moment longer than we show him
local NOTES: { [string]: (any, any, any, any, any) -> () } = {
	soon = function(time)
		Ui.say("Небо темнеет… Приближается затмение!", time - 1, rgb(255, 130, 120))
		warm(time + 4)
		boom(HOME, 0.6, 2)
	end,
	enter = function(start) enter(start) end,
	attack = function(what, place, look, start, more)
		local t = awake(place, look)
		t.gone = false
		play(t, what, start)
		local show = SHOW[what]
		if show and near(260) then show(t, start, CFrame.lookAlong(place, look), more) end
	end,
	mark = function(places, wind)
		if not near(260) then return end
		for i, place in places do task.delay((i - 1) * 0.03, meteor, place, wind - (i - 1) * 0.03) end
	end,
	leave = function(won, place, look, start)
		local t = titan
		finished = workspace:FindFirstChild(Data.NAME)
		Sky.rage(false)
		Ui.say(if won then "Владыка Затмения повержен!" else "Затмение проходит… Владыка вернулся во тьму", 4.5, rgb(255, 150, 130))
		if not t then Sky.close() return end
		t.gone = true
		play(t, if won then "fall" else "sink", start)
		if won then defeat(t, start) else sink(t, start) end
	end,
}
remote.OnClientEvent:Connect(function(what: string, ...)
	local act = NOTES[what] :: any
	if act then act(...) end
end)
if workspace:GetAttribute("Eclipse") then Sky.open(false) end -- joined in the middle of it

-- He does not fit on the screen: while he is near, the camera of the player stands further back, looks up a little and sees more.
local STAND, TILT, WIDER = 28, math.rad(14), 10 -- studs from the hero, angle, degrees of view
local lift, seen = 0, false -- how much of it, is he near
local added, taken = nil :: CFrame?, nil :: CFrame? -- what lies on top of Roblox's own view, what was taken off in this frame
local free, looked = RaycastParams.new(), 0
RunService:BindToRenderStep("TitanBefore", Enum.RenderPriority.Camera.Value - 1, function() -- Roblox turns on from its own last view, not from ours
	local camera = workspace.CurrentCamera
	taken = nil
	if not added or camera.CameraType ~= Enum.CameraType.Custom then return end -- a film ends with the view it began with: it is taken off after that
	camera.CFrame *= added:Inverse()
	added, taken = nil, added
end)
RunService:BindToRenderStep("TitanView", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local camera = workspace.CurrentCamera
	local big: Vector3?, near_, off = nil, 85, 105 -- the giant himself, or the dragon in its cave: from the usual place only its belly could be seen
	if titan then
		big = titan.place
	elseif workspace:GetAttribute("BossState") == "fight" then
		big, near_, off = Wyrm.CAVE.Position, Wyrm.RADIUS + 12, Wyrm.RADIUS + 26
	end
	local close = big ~= nil and not Ui.running() and (camera.CFrame.Position - big).Magnitude < (if seen then off else near_)
	if close ~= seen then
		seen = close
		FX.view(if close then WIDER else 0)
	end
	lift += ((if close then 1 else 0) - lift) * (1 - math.exp(-dt * 2.4))
	if camera.CameraType ~= Enum.CameraType.Custom then -- a film has begun with the view of the frame before
		added = added or taken
		return
	end
	if lift < 0.004 or added then return end
	local view = camera.CFrame
	local far = (view.Position - camera.Focus.Position).Magnitude
	if far < 2 then return end -- through the eyes of the hero
	local back = math.max(STAND - far, 0) * lift
	if back > 0.3 then
		if os.clock() > looked + 1 then
			looked, free.FilterDescendantsInstances = os.clock(), Kit.people()
		end
		local wall = workspace:Raycast(view.Position, -view.LookVector * (back + 1.5), free)
		if wall then back = math.clamp(wall.Distance - 1.5, 0, back) end
	end
	local pitch = math.asin(math.clamp(view.LookVector.Y, -1, 1))
	local turn = TILT * lift * Kit.smooth(-0.9, -0.45, pitch) * (1 - Kit.smooth(0.15, 0.5, pitch)) -- whoever looks down on the floor or up at the sky wants to
	added = C(0, 0, back) * A(turn, 0, 0)
	camera.CFrame = view * (added :: CFrame)
end)

local bar = Ui.bar("ВЛАДЫКА ЗАТМЕНИЯ", rgb(255, 206, 200), rgb(235, 40, 62), rgb(255, 120, 40))
RunService.RenderStepped:Connect(function(dt: number)
	local boss = workspace:FindFirstChild(Data.NAME)
	local root = boss and boss:FindFirstChild("HumanoidRootPart") :: BasePart?
	local t = titan
	if root and not t and boss ~= finished then t = awake(root.Position - up(8), root.CFrame.LookVector) end
	if t and (Ui.running() or near(420)) then move(t, math.min(dt, 0.1)) end
	local humanoid = boss and boss:FindFirstChildOfClass("Humanoid")
	local shown = humanoid ~= nil and humanoid.Health > 0 and near(140)
	bar(if shown and humanoid then humanoid.Health / math.max(humanoid.MaxHealth, 1) else nil, boss ~= nil and boss:GetAttribute("Rage") == true)
end)
