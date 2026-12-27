-- The ultimate of the ice hero on the screen: frost runs over the floor, everybody in it turns into a statue, silence. He walks past them, lifts his hand, snaps his fingers,
-- and behind his back they all break. Whom it catches is decided by HeroFrost after the same times (Moves.SNAP).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later")
local Ice = module("IceFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, SNOW, CYAN, DEEP = Color3.new(1, 1, 1), rgb(225, 248, 255), rgb(110, 205, 255), rgb(30, 100, 235)
local COLD, GLASS = colors(WHITE, SNOW, CYAN), colors(SNOW, CYAN, DEEP)
local FROST = "rbxassetid://__ICEFROST__"
local S = Moves.SNAP
local Snap = {}

local function flakes(at: Vector3, count: number, speed: number, size: number, box: any?)
	Kit.burst(Kit.spot(at, box or 1, 2.2), count, {
		Texture = ID.Flake, Color = colors(WHITE), LightEmission = 0.7, Lifetime = range(0.8, 1.8), Speed = range(speed * 0.3, speed), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = V(0, -5, 0),
		Rotation = range(0, 360), RotSpeed = range(-150, 150), Size = seq(size * 1.3, size * 0.3), Brightness = 2.2,
	})
end

-- The film. For the hero, and for whoever stands in the ice.
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local c, look = f.c, f.look
	local side = f.side
	local wide = Scene.fit(1.1)
	local lens: number? = nil -- the side with fewer statues: nobody shall stand right before the camera
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
	local function clear(at: Vector3, eye: Vector3): Vector3 -- not through a building
		local off = eye - at
		local wall = workspace:Raycast(at, off, walls)
		return if wall then at + off.Unit * math.max(wall.Distance - 1.2, 4) else eye
	end
	local begin = os.clock() - f.born
	local last = c.p.frost + S.rest + 0.45
	local hero = c.root.Position
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		if c.root.Parent then hero = c.root.Position end
		local t = s - c.p.frost -- his own time
		-- the frost runs over the place
		local eye = c.at - look * 30 * wide + side * 12 * wide + up(17 - 3 * s)
		local at, view = c.at + up(2), 66
		-- low beside him, the statues pass between him and the lens
		if t > 0.2 and not lens then
			local sum = 0
			for _, one in f.statues do sum += math.sign((one.at() - c.at):Dot(side)) end
			lens = if sum > 0 then -1 else 1
		end
		local a = smooth(0.25, 1.05, t)
		eye = eye:Lerp(hero + side * ((lens or 1) * 11.5 * wide) + look * 6 + up(0.6), a)
		at, view = at:Lerp(hero + up(0.8) - look * 0.5, a), view - 12 * a
		-- before him, close: the hand
		local b = smooth(S.walk - 0.85, S.walk + 0.15, t)
		eye = eye:Lerp(hero + look * (9.5 * wide) - side * (2.7 * wide) + up(0.9), b)
		at, view = at:Lerp(hero + up(1.6) - side * 1.1, b), view - 8 * b
		local close = smooth(S.lift - 0.15, S.snap, t)
		view -= 7 * close
		-- everything breaks behind his back
		local d = smooth(S.snap + 0.02, S.snap + 0.4, t)
		eye += (look * 8 * wide + up(1.6)) * d
		at, view = at:Lerp(hero + up(4.4) - look * 6, d), view + 27 * d
		return CFrame.lookAt(clear(at, eye), at), view, (eye - at).Magnitude * 0.55
	end)
end

local function freezeOver(f: any) -- the first part: the floor, the rim, the cold light
	local c = f.c
	local at, R = c.at :: Vector3, c.p.radius
	local life = c.p.frost + S.snap
	Kit.floor(at, FROST, 8, R * 2.5, c.p.frost, life + 1.6, WHITE, { bright = 1.25, high = 0.1 })
	Kit.floor(at, FROST, 4, R * 1.5, c.p.frost * 0.8, life + 1.6, SNOW, { bright = 1, high = 0.16 })
	for i = 1, 3 do task.delay(i * 0.07, Kit.ring, at + up(0.4), 6, R * 2 + i * 7, 0.55, SNOW, DEEP) end
	local from = Kit.ground(c.from.Position)
	for i = 1, 5 do task.delay(i * 0.03, Kit.floor, from:Lerp(at, i / 6), FROST, 4, 12, 0.15, life + 1, WHITE, { bright = 1.2 }) end -- from his hand on the floor
	local count = math.floor(16 * math.max(FX.quality, 0.6))
	for i = 1, count do
		task.delay(c.p.frost * 0.8 + 0.02 * (i % 4), function()
			local out = around(i / count * TAU, 1)
			local tall = rng:NextNumber(5, 10)
			local foot = Kit.ground(at + out * (R + 2.5 + rng:NextNumber(0, 2)))
			Kit.grow(if i % 2 == 0 then "IceSpireA" else "IceSpireB", CFrame.lookAlong(foot - up(0.4), out) * A(-rng:NextNumber(0.1, 0.45), 0, 0), V(tall * 1.2, tall, tall * 1.2), 0.2, life - c.p.frost + rng:NextNumber(-0.05, 0.12))
		end)
	end
	Kit.smoke(at + up(1), math.ceil(12 * FX.quality), 10, 40, 1.1, GLASS, { LightEmission = 0.3, LightInfluence = 0, Transparency = seq(0.6, 0.72, 1), box = V(R, 1, R) })
	Kit.sound(at, "IceBoom", 0.9, 1.5)
	Kit.sound(at, "IceWhoosh", 1, 0.4)
	Kit.shake(at, 2, 0.45)
	-- snow that nearly stands still
	local snow = Kit.field(C(at + up(9)), V(R * 2, 16, R * 2), 60 * FX.quality, life - 0.2, {
		Texture = ID.Flake, Color = colors(WHITE), LightEmission = 0.6, Lifetime = range(2.4, 3.4), Speed = range(0.1, 0.5), SpreadAngle = Vector2.new(180, 180), RotSpeed = range(-12, 12), Rotation = range(0, 360), Size = seq(0, 0.9, 0.8, 0), Brightness = 2,
	})
	snow:Emit(math.floor(50 * FX.quality))
	Kit.light(at + up(12), rgb(170, 215, 255), 60, 1.6, life + 0.4)
	local tone = Instance.new("ColorCorrectionEffect") -- the world loses its colours
	tone.Name, tone.Parent = "SnapLight", Lighting
	tone.Enabled = not FX.unseen(at)
	Later:AddItem(tone, life + 2.4)
	Kit.tween(tone, 0.5, { Saturation = -0.45, Contrast = 0.1, Brightness = 0.03, TintColor = rgb(214, 234, 255) })
	f.tone = tone
end

local function entomb(f: any, target: Model)
	local root = Kit.rootOf(target)
	if not root then return end
	local life = S.snap - (os.clock() - f.born - f.c.p.frost)
	local edge = Instance.new("Highlight")
	edge.Adornee, edge.DepthMode, edge.FillColor, edge.OutlineColor, edge.FillTransparency, edge.OutlineTransparency = target, Enum.HighlightDepthMode.Occluded, rgb(95, 175, 245), WHITE, 1, 0.35
	edge.Parent = workspace
	Kit.tween(edge, 0.35, { FillTransparency = 0.42 })
	Later:AddItem(edge, life + 0.6)
	local foot = root.Position - up(3)
	local tomb: any = nil
	task.delay(0.16, function() -- he is moved out of the way first
		if not root.Parent then return end
		foot = Kit.ground(root.Position)
		tomb = Kit.mesh("IceTomb", C(foot - up(5)) * A(0, rng:NextNumber(0, TAU), 0), V(6.4, 4.4, 6.4), life + 0.5, { Transparency = 0.42 })
		Kit.move(tomb, 0.24, C(foot - up(0.2)) * A(0, rng:NextNumber(0, TAU), 0), V(6.4, 4.6, 6.4), Enum.EasingStyle.Back)
		Kit.star(root.Position + up(1), 6, 0.2, COLD)
		flakes(root.Position, math.floor(8 * FX.quality), 14, 0.5)
		Kit.smoke(foot + up(1), 2, 4, 6, 0.9, GLASS, { LightEmission = 0.3, Transparency = seq(0.6, 0.75, 1) })
		Kit.sound(root.Position, "IceCrack", 0.6, rng:NextNumber(1.5, 2))
	end)
	table.insert(f.statues, { target = target, root = root, edge = edge, at = function() return if root.Parent then root.Position else foot + up(3) end, tomb = function() return tomb end })
end

local function shatter(f: any)
	local c = f.c
	local at, R = c.at :: Vector3, c.p.radius
	for i, s in f.statues do
		local spot = s.at()
		task.delay((spot - f.hero()).Magnitude * 0.006, function() -- the sound reaches the nearest first
			s.edge:Destroy()
			local tomb = s.tomb()
			if tomb then tomb:Destroy() end
			Kit.debris(spot - up(1), 9, 2, 46, 1.7, SNOW, { name = "IceSpireB", spread = 0.9, gravity = 46 })
			Kit.debris(spot, 7, 1.1, 34, 1.5, rgb(140, 205, 255), { props = { Material = Enum.Material.Neon, Transparency = 0.15 }, spread = 1.1, gravity = 46 })
			flakes(spot, math.floor(18 * FX.quality), 44, 0.8)
			Kit.star(spot + up(1), 11, 0.2, COLD)
			Kit.flip(spot + up(1), ID.Splash, 15, 0.55, COLD, { LightEmission = 0.35, Transparency = seq(0.2, 0.45, 1) })
			Kit.ring(Kit.ground(spot) + up(0.4), 2, 18, 0.4, SNOW, DEEP)
			if i <= 4 then Kit.sound(spot, "IceCrack", 1, rng:NextNumber(1.1, 1.6)) end
		end)
		task.spawn(function() -- nothing is left of whoever is dead
			for _ = 1, 12 do
				local humanoid = s.target:FindFirstChildOfClass("Humanoid")
				if s.target.Parent and humanoid and humanoid.Health <= 0 then
					for _, part in s.target:GetDescendants() do
						if part:IsA("BasePart") or part:IsA("Decal") then (part :: any).LocalTransparencyModifier = 1 end
					end
					return
				end
				task.wait(0.04)
			end
		end)
	end
	for i = 1, 3 do task.delay(0.03 + i * 0.07, Kit.ring, at + up(0.6 + i * 3), 8, R * 3 + i * 16, 0.7, SNOW, DEEP) end
	Kit.crack(at, R * 2.1, 2.2, CYAN)
	Kit.grow("IceBurst", C(at - up(0.3)), V(20, 17, 20), 0.14, 1.1)
	Kit.smoke(at + up(3), math.ceil(10 * FX.quality), 13, 44, 1.3, GLASS, { LightEmission = 0.3, LightInfluence = 0, Transparency = seq(0.5, 0.68, 1), box = V(R, 2, R) })
	flakes(at + up(8), math.floor(50 * FX.quality), 16, 0.8, V(R * 2, 14, R * 2))
	Kit.light(at + up(8), CYAN, 60, 7, 0.8)
	Kit.sound(at, "IceBoom", 1, 1)
	Kit.shake(at, 4.4, 0.8)
	Kit.tween(f.tone, 0.12, { Saturation = 0.25, Contrast = 0.2, Brightness = 0.05, TintColor = WHITE })
	task.delay(0.6, Kit.tween, f.tone, 1.2, { Saturation = 0, Contrast = 0, Brightness = 0 })
end

local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Snap.cast(c: any)
	local look = c.data.look :: Vector3
	local f = { c = c, look = look, side = V(-look.Z, 0, look.X), born = os.clock(), statues = {}, watched = false } :: any
	shows[c.character] = f
	f.hero = function() return if c.root.Parent then c.root.Position else c.at end
	if c.own then watch(f) end
	for side = -1, 1, 2 do Ice.throw(c.character, side, c.p.frost + S.rest) end -- his hands are empty: the snap has to be seen
	freezeOver(f)
	local start = c.p.frost
	for i = 0, 7 do -- his steps: the only sound
		local at = S.glide + (i + 0.5) * math.pi / S.step
		if at > S.walk then break end
		task.delay(start + at, function()
			local foot = Kit.ground(f.hero())
			Kit.floor(foot, FROST, 1.5, 5, 0.2, 2.4, WHITE, { bright = 1.5, high = 0.2 })
			Kit.sound(foot, "IceCrack", 0.22, 2.4)
			Kit.sparks(foot + up(0.3), 4, 7, 0.4, 0.5, COLD)
		end)
	end
	task.delay(start + S.lift - 0.12, function() -- light gathers between his fingers
		local hand = Kit.limbs(c.character).right
		local spark = Kit.spot(Kit.palm(hand), 0.2, 0.7)
		local time = S.snap - S.lift + 0.1
		Kit.light(spark, SNOW, 12, 3, time)
		Kit.emitter(spark, { Texture = ID.Glow, Color = COLD, Rate = 30, Lifetime = range(0.12), Speed = range(0), LockedToPart = true, Size = seq(0.7, 1.3), Transparency = seq(0.3, 0.6), LightEmission = 1, Brightness = 2 })
		Kit.during(time, function() if hand.Parent then spark.CFrame = C(Kit.palm(hand)) end end, function() spark:Destroy() end)
	end)
	task.delay(start + S.snap - 0.03, function()
		local hand = Kit.palm(Kit.limbs(c.character).right)
		Kit.star(hand, 5, 0.18, COLD)
		Kit.sound(hand, "IceCrack", 1, 3)
		local hoop = Kit.hoop(0.35, SNOW, 2)
		local face = CFrame.lookAlong(hand, look) * A(math.pi / 2, 0, 0)
		Kit.during(0.35, function(t) hoop(face, 1 + 26 * (1 - (1 - t) ^ 2), t) end, function() end)
		shatter(f)
	end)
end
function Snap.cue(c: any, _: string, list: { Model })
	local f = shows[c.character]
	if not f then return end
	for _, target in list do
		if target then
			entomb(f, target)
			if target == Players.LocalPlayer.Character then watch(f) end
		end
	end
end

return Snap
