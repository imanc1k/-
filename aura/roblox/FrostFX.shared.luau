-- The powers of the ice hero on the screen: the wave he rides, the spears behind his back, the mirrors, the ball that rolls, the great sword.
-- What they do to people is decided by HeroFrost after the same times; the finger snap is in SnapFX. Shapes: src/ice_meshes.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Heroes, Ice, Movement, Scene, Later = module("HeroKit"), module("HeroData"), module("IceFX"), module("Movement"), module("UltScene"), module("Later")
local Snap = module("SnapFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, SNOW, CYAN, DEEP = Color3.new(1, 1, 1), rgb(225, 248, 255), rgb(110, 205, 255), rgb(30, 100, 235)
local COLD, GLASS = colors(WHITE, SNOW, CYAN), colors(SNOW, CYAN, DEEP)
local FROST = "rbxassetid://__ICEFROST__"
local MIST = { LightEmission = 0.3, LightInfluence = 0, Transparency = seq(0.6, 0.72, 1) }
local FLAT = Kit.FLAT
local Frost = { cast = { ult = Snap.cast }, cue = { ult = Snap.cue } }

-- What all of them share ---------------------------------------------------------------------------------------------------
local function flakes(at: any, count: number, speed: number, size: number, box: any?)
	Kit.burst(Kit.spot(at, box or 1, 1.6), count, {
		Texture = ID.Flake, Color = colors(WHITE), LightEmission = 0.7, Lifetime = range(0.6, 1.3), Speed = range(speed * 0.3, speed), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = V(0, -5, 0),
		Rotation = range(0, 360), RotSpeed = range(-150, 150), Size = seq(size * 1.3, size * 0.3), Brightness = 2.2,
	})
end
local function shards(at: Vector3, count: number, size: number, speed: number, life: number?) -- cut ice flies apart
	Kit.debris(at, count, size, speed, life or 1, SNOW, { name = "IceSpireB", spread = 0.8 })
end
local function frost(at: Vector3, size: number, life: number) Kit.floor(at, FROST, size * 0.35, size, 0.18, life, WHITE, { bright = 1.35, high = 0.07 + rng:NextNumber(0, 0.05) }) end
-- A flower of spikes breaks out of the floor and falls to pieces later.
local function bloom(at: Vector3, size: number, stay: number, loud: number)
	frost(at, size * 1.5, stay + 1.2)
	Kit.grow("IceBurst", C(at - up(0.2)) * A(0, rng:NextNumber(0, TAU), 0), V(size, size * rng:NextNumber(0.85, 1.1), size), 0.13, stay)
	Kit.glow(at + up(size * 0.2), size * 0.5, size * 0.9, 0.22, GLASS, { Transparency = seq(0.35, 1) })
	Kit.ring(at + up(0.4), 2, size * 2.1, 0.4, SNOW, DEEP)
	Kit.smoke(at + up(1), math.ceil(4 * FX.quality), size * 0.45, 16, 0.9, GLASS, MIST)
	flakes(at + up(size * 0.35), math.floor(14 * FX.quality), 26, 0.6)
	shards(at + up(1), 6, size * 0.1, 40)
	Kit.light(at + up(3), CYAN, 16 + size, 5, 0.45)
	Kit.light(at + up(size * 0.6), CYAN, 14 + size, 1.6, stay + 0.3) -- else the ice is grey in the night
	Kit.sound(at, "IceCrack", loud, 1.35)
	Kit.shake(at, loud * 1.8, 0.28)
	task.delay(stay + 0.12, function()
		flakes(at + up(size * 0.3), math.floor(8 * FX.quality), 15, 0.6)
		shards(at + up(size * 0.25), 4, size * 0.09, 22, 0.8)
	end)
end
local function snowTail(part: BasePart, rate: number, size: number): { ParticleEmitter }
	return {
		Kit.emitter(part, { Texture = ID.Flake, Color = colors(WHITE), Rate = rate * FX.quality, Lifetime = range(0.4, 0.9), Speed = range(2, 8), SpreadAngle = Vector2.new(180, 180), RotSpeed = range(-150, 150), Size = seq(size, size * 0.2), Brightness = 2.2, LightEmission = 0.7, Acceleration = V(0, -8, 0) }),
		Kit.emitter(part, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = GLASS, Rate = rate * 0.4 * FX.quality, LightEmission = 0.3, LightInfluence = 0, Lifetime = range(0.5, 0.9), Speed = range(1, 5), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(size * 1.5, size * 4), Transparency = seq(0.7, 0.8, 1) })),
	}
end

-- Before the release ---------------------------------------------------------------------------------------------------------
local swords: { [Model]: any } = {}
local SWORD = 14 -- its scale; the point is so many studs away from the hand
local function drawSword(character: Model, root: BasePart) -- grows in the right hand and stays there until he has struck three times
	local limbs = Kit.limbs(character)
	local hand = limbs.right
	local life = Heroes.list.ice.powers.five.duration + 0.25
	local blade, core = Kit.mesh("IceBlade", hand.CFrame, 0.1, life + 0.3), Kit.mesh("IceBladeCore", hand.CFrame, 0.1, life + 0.3, Kit.with(Kit.neon(rgb(90, 190, 255)), { TextureID = "" }))
	local tip, half = Kit.spot(hand.Position, 0.3, life + 0.4), Kit.spot(hand.Position, 0.3, life + 0.4)
	Kit.streak(tip, 3.4, 0.2, SNOW, CYAN)
	Kit.streak(half, 2.2, 0.16, CYAN, DEEP)
	local tail = snowTail(tip, 34, 0.9)
	Kit.light(half, CYAN, 18, 2.4, life)
	local sword = { over = false }
	swords[character] = sword
	Kit.sound(root, "IceWhoosh", 1, 0.5)
	Kit.during(life, function(t)
		local s = t * life
		local size = SWORD * (0.08 + 0.92 * (1 - (1 - math.clamp((s - 0.1) / 0.4, 0, 1)) ^ 3))
		if not hand.Parent then return end
		local arm, ahead = -hand.CFrame.UpVector, hand.CFrame.LookVector
		local way = (arm * 0.9 + ahead * 0.42).Unit
		local palm = Kit.palm(hand)
		local low = -math.max(palm.Y - (root.Position.Y - 3.4), 0) / size -- the point may cut the floor, but not vanish in it
		if way.Y < low then
			local flat = way * FLAT
			if flat.Magnitude < 0.1 then flat = root.CFrame.LookVector * FLAT end
			way = (flat.Unit + up(math.max(low, -0.9))).Unit
		end
		local cf = Kit.upright(palm, way, hand.CFrame.RightVector)
		Kit.put(blade, cf, size)
		Kit.put(core, cf, V(size * 1.5, size, size * 1.2))
		tip.CFrame, half.CFrame = C(cf * V(0, size * 0.92, 0)), C(cf * V(0, size * 0.5, 0))
	end, function() -- it breaks in his hand
		if swords[character] == sword then swords[character] = nil end
		for _, e in tail do e.Enabled = false end
		blade:Destroy()
		core:Destroy()
		for i = 1, 3 do
			local at = tip.Position:Lerp(half.Position, i - 1)
			shards(at, 3, 1.3, 14, 0.7)
			flakes(at, 6, 12, 0.6)
		end
	end)
	Kit.flip(root.Position + up(4), ID.Splash, 9, 0.45, COLD, { LightEmission = 0.4 })
end
local OVER = 6.2 -- so high over his middle the ball hangs before he pushes it
local function meet(character: Model, root: BasePart, time: number) -- both balls leave the hands and melt into one over his head
	local a, b = Ice.throw(character, 1, time + 2.4), Ice.throw(character, -1, time + 2.4)
	local from = { a or root.Position, b or root.Position }
	local balls = {}
	for i = 1, 2 do
		balls[i] = Kit.mesh("FrostBall", C(from[i]), 2.4, time + 0.2, { TextureID = "", Color = if i == 1 then rgb(156, 214, 255) else rgb(60, 140, 235) })
	end
	local one = Kit.mesh("IceBall", C(from[1]), 0.05, time + 0.1)
	local fog = Kit.spot(root.Position + up(OVER), 0.5, time + 1)
	local tail = snowTail(fog, 40, 1.1)
	local small = Heroes.list.ice.powers.four.small
	Kit.during(time, function(t)
		local s = t * time
		local over = root.Position + up(OVER)
		local k = smooth(0, 0.62, t)
		for i, ball in balls do
			local angle = i * math.pi + s * 16
			local wide = 3.2 * math.sin(k * math.pi) + 0.6 * (1 - k)
			Kit.put(ball, C(from[i]:Lerp(over, k) + around(angle, wide, 0)) * A(s * 9, s * 7, 0), 2.4 * (1 - smooth(0.6, 0.8, t)) + 0.05)
		end
		Kit.put(one, C(over) * A(-s * 5, s * 3, 0), math.max(small * 2 * smooth(0.5, 0.95, t), 0.05))
		fog.CFrame = C(over)
	end, function()
		for _, ball in balls do ball:Destroy() end
		one:Destroy()
		for _, e in tail do e.Enabled = false end
	end)
	task.delay(time * 0.6, function()
		if not root.Parent then return end
		Kit.star(root.Position + up(OVER), 7, 0.16, COLD)
		Kit.sound(root, "IceCrack", 0.7, 1.8)
	end)
end
function Frost.charge(character: Model, root: BasePart, slot: string, time: number)
	if slot == "five" then
		drawSword(character, root)
	elseif slot == "four" then
		meet(character, root, time)
	else
		FX.waveCharge(root, time, if slot == "wave" then V(0, -2, -1) else V(0.9, 0.4, -1.4), "ice")
		if slot == "wave" or slot == "ult" then frost(Kit.ground(root.Position), 9, 1.4) end
	end
end

-- The wave -------------------------------------------------------------------------------------------------------------------------
local SCALE = 5.5 -- of the wave; its back is 0.8 high where he stands
local waves: { [Model]: any } = {}
function Frost.cast.wave(c: any)
	local p, root = c.p, c.root
	local strong = FX.quality >= 0.6
	local life = p.time + 0.9
	local look = c.look
	local people = Kit.people()
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, people
	local pos = root.Position
	local floor = Kit.ground(pos, people).Y
	local lift, bank, run = 0, 0, 0
	local wave = Kit.mesh("IceWave", C(pos - up(20)), SCALE, life + 0.3)
	local spray = { Kit.spot(pos, V(1.5, 1, 1.5), life + 1.5), Kit.spot(pos, V(1.5, 1, 1.5), life + 1.5) }
	local tails = { snowTail(spray[1], if strong then 60 else 26, 1.4), snowTail(spray[2], if strong then 60 else 26, 1.4) }
	local lamp = Kit.spot(pos, 0.2, life)
	Kit.light(lamp, CYAN, 26, 2.4, 1000)
	local s = { over = false, at = 0 }
	waves[c.character] = s
	local humanoid = c.character:FindFirstChildOfClass("Humanoid") :: Humanoid?
	if c.own then
		FX.widen(12, p.time)
		if humanoid then humanoid.AutoRotate = false end
	end
	Kit.sound(root, "IceWhoosh", 1, 0.45)
	Kit.sound(root, "IceBoom", 0.6, 1.5)
	Kit.shake(pos, 1.4, 0.35)
	local function leave() -- he jumps off the crest and runs on
		if s.left then return end
		s.left = true
		if not c.own or not root.Parent then return end
		if humanoid then humanoid.AutoRotate = not Players.LocalPlayer:GetAttribute("ShiftLock") end
		if root.Anchored then return end
		root.AssemblyLinearVelocity = look * 26 + up(38)
		Movement.carry(look)
	end
	s.leave = leave
	Kit.during(life, function(t, dt)
		local now = t * life
		if now > p.time + 0.5 and not s.over then -- the word of the server is late
			s.over, s.at = true, now
			leave()
		end
		if s.over and s.at == 0 then s.at = now end
		local gone = if s.over then now - s.at else 0
		local rise = smooth(0, 0.32, now)
		if not s.over then
			if not root.Parent then return end
			lift += (p.crest * rise - lift) * (1 - math.exp(-16 * dt))
			if c.own then
				local wish = Movement.wish() * FLAT
				local turned = 0
				if wish.Magnitude > 0.2 then -- the stick, or the keys as the camera looks
					local angle = math.atan2(look.Z * wish.X - look.X * wish.Z, look:Dot(wish))
					turned = math.clamp(angle, -p.turn * dt, p.turn * dt)
					look = (A(0, turned, 0) * look).Unit
				end
				bank += (math.clamp(turned / math.max(dt, 0.001) / p.turn, -1, 1) * 0.32 - bank) * (1 - math.exp(-7 * dt))
				local step = look * p.speed * dt * smooth(-0.1, 0.35, now)
				local wall = workspace:Raycast(V(pos.X, floor + 3, pos.Z), step + look * 3.5, walls)
				if wall and wall.Normal.Y < 0.6 then step -= wall.Normal * math.min(step:Dot(wall.Normal), 0) end -- slides along it
				local next_ = pos + step * FLAT
				local under = workspace:Raycast(V(next_.X, floor + 7, next_.Z), up(-26), walls)
				if under then
					pos = next_
					floor += (under.Position.Y - floor) * (1 - math.exp(-14 * dt))
				end
				if not root.Anchored then
					root.CFrame = CFrame.lookAlong(V(pos.X, floor + 3 + lift, pos.Z), look) * A(0, 0, bank)
					root.AssemblyLinearVelocity = Vector3.zero
				end
			else
				local seen = root.CFrame.LookVector * FLAT
				local side = root.CFrame.RightVector
				if seen.Magnitude > 0.1 then look = look:Lerp(seen.Unit, 1 - math.exp(-12 * dt)).Unit end
				bank = math.asin(math.clamp(side.Y, -0.5, 0.5))
				pos = root.Position
				floor = pos.Y - 3 - lift
			end
		else
			pos += look * 34 * dt * math.exp(-gone * 5) -- runs out and breaks
		end
		local foot = V(pos.X, floor, pos.Z)
		local down = smooth(0.02, 0.32, gone)
		local size = SCALE * (0.25 + 0.75 * rise)
		local cf = CFrame.lookAlong(foot - up(size * 1.25 * down + 0.15), look) * A(-0.5 * down, 0, bank * 0.8)
		Kit.put(wave, cf * C(0, 0, 0.1 * size), V(size * (0.9 + 0.1 * rise), size * (1 + 0.04 * math.sin(now * 17)), size))
		for i, part in spray do part.CFrame = cf * C((i * 2 - 3) * size * 0.8, size * 0.28, -size * 0.3) end
		lamp.CFrame = cf * C(0, size, -size * 0.9)
		run += dt * p.speed * (if s.over then 0 else 1)
		if run > 4.2 then -- a road of ice stays behind him
			run = 0
			local back = foot - look * 5
			frost(back, 15, 2.2)
			for i = -1, 1, 2 do
				local tall = rng:NextNumber(2.6, 5)
				local out = V(-look.Z, 0, look.X) * i
				local spot = back + out * rng:NextNumber(5.5, 7.5)
				Kit.grow(if i > 0 then "IceSpireA" else "IceSpireB", CFrame.lookAlong(spot - up(0.3), out) * A(-rng:NextNumber(0.25, 0.6), 0, 0), V(tall * 1.2, tall, tall * 1.2), 0.14, rng:NextNumber(0.8, 1.3))
			end
			if strong then Kit.smoke(foot + look * 4 + up(1), 2, 5, 9, 0.8, GLASS, MIST) end
		end
	end, function()
		for _, list in tails do for _, e in list do e.Enabled = false end end
		if waves[c.character] == s then waves[c.character] = nil end
		leave()
		wave:Destroy()
	end)
end
function Frost.cue.wave(c: any, _: string, place: Vector3, look: Vector3)
	local s = waves[c.character]
	if s then
		s.over = true
		s.leave()
	end
	task.wait(0.12)
	bloom(place, 15, 0.9, 1)
	Kit.crack(place, 22, 1.8, CYAN)
	Kit.flip(place + up(4), ID.Splash, 24, 0.55, COLD, { LightEmission = 0.35, Transparency = seq(0.2, 0.4, 1) })
	for i = -1, 1, 2 do bloom(place + look * 6 + V(-look.Z, 0, look.X) * i * 6, 8, 0.8, 0.3) end
	Kit.sound(place, "IceBoom", 1, 1.2)
end

-- The spears -------------------------------------------------------------------------------------------------------------------------
local LONG = 6.4
local racks: { [Model]: any } = {}
local function burstSpear(at: Vector3, look: Vector3, last: boolean)
	if last then
		bloom(at, 14, 1.2, 1)
		Kit.crack(at, 20, 1.6, CYAN)
		Kit.flip(at + up(4), ID.Splash, 20, 0.5, COLD, { LightEmission = 0.35, Transparency = seq(0.15, 0.4, 1) })
		Kit.sound(at, "IceBoom", 0.9, 1.4)
		return
	end
	frost(at, 7, 1.6)
	for i = 1, 3 do
		local out = A(0, (i - 2) * 0.8, 0) * look
		local tall = rng:NextNumber(3, 4.6)
		Kit.grow("IceSpireA", CFrame.lookAlong(at - up(0.3) + out * 0.8, out) * A(-0.65, 0, 0), V(tall * 1.2, tall, tall * 1.2), 0.1, 0.55)
	end
	Kit.star(at + up(2.5), 5, 0.14, COLD)
	Kit.ring(at + up(0.4), 1, 10, 0.3, SNOW, DEEP)
	flakes(at + up(2), math.floor(9 * FX.quality), 24, 0.5)
	shards(at + up(2), 4, 0.8, 34, 0.7)
	Kit.sound(at, "IceCrack", 0.7, 1.7)
	Kit.shake(at, 0.7, 0.15)
end
function Frost.cast.rain(c: any)
	local p, root = c.p, c.root
	local rack = { spears = {}, left = p.count, over = false } :: any
	racks[c.character] = rack
	for i = 1, p.count do
		local mesh = Kit.mesh("IceSpear", root.CFrame, 0.1, p.stay + 1)
		rack.spears[i] = { mesh = mesh, slot = i, at = root.CFrame, size = 0, born = (i - 1) * 0.05 }
	end
	Kit.sound(root, "IceWhoosh", 0.9, 1.3)
	Kit.flip(root.Position + up(1.5) - c.look * 2, ID.Splash, 11, 0.4, COLD, { LightEmission = 0.4, ZOffset = -2 })
	local back = Kit.spot(root.Position, V(5, 4, 0.5), p.stay + 1)
	local snow = Kit.emitter(back, { Texture = ID.Flake, Color = colors(WHITE), Rate = 9, Lifetime = range(0.7, 1.2), Speed = range(0.5, 2), Size = seq(0.8, 0.2), Brightness = 2, LightEmission = 0.7, Acceleration = V(0, -3, 0) })
	Kit.during(p.stay + 0.4, function(t, dt)
		if not root.Parent then return end
		local now = t * (p.stay + 0.4)
		local frame = root.CFrame
		back.CFrame = frame * C(0, 1.5, 1.8)
		local many = #rack.spears
		for i, spear in rack.spears do
			local grow = 1 - (1 - math.clamp((now - spear.born) / 0.3, 0, 1)) ^ 3
			local last = many == 1
			local angle = if last then 0 else (i - (many + 1) / 2) * math.min(0.42, 1.9 / many)
			local out = V(math.sin(angle), math.cos(angle), 0)
			local far = (if last then 6.2 else 4.7) + 0.14 * math.sin(now * 2.4 + i * 1.7)
			local goal = frame * CFrame.lookAlong(V(0, 0.4, 1.7) + out * far * grow, out, V(0, 0, 1))
			spear.size += ((if last then LONG * 1.75 else LONG) * grow - spear.size) * (1 - math.exp(-14 * dt))
			spear.at = if (spear.at.Position - goal.Position).Magnitude > 25 then goal else spear.at:Lerp(goal, 1 - math.exp(-20 * dt))
			Kit.put(spear.mesh, spear.at * A(0, 0, now * 0.9), math.max(spear.size, 0.05))
		end
	end, function()
		snow.Enabled = false
		if racks[c.character] == rack then racks[c.character] = nil end
	end)
end
function Frost.cue.rain(c: any, what: string, target: Model?, at: Vector3, left: number)
	local rack = racks[c.character]
	if not rack then return end
	if what == "drop" then -- their time is over: they fall and break
		for _, spear in rack.spears do
			spear.mesh:Destroy()
			shards(spear.at.Position, 2, 0.9, 10, 0.7)
			flakes(spear.at.Position, 4, 8, 0.5)
		end
		table.clear(rack.spears)
		return
	end
	local last = left == 0
	local spear = table.remove(rack.spears, if left % 2 == 1 then 1 else #rack.spears) -- from both ends of the fan
	if not spear then return end
	local p = c.p
	local from, size = spear.at, if last then LONG * 1.9 else LONG
	local tail = Kit.spot(from, 0.3, p.fly + 0.7)
	Kit.streak(tail, if last then 3 else 1.5, 0.22, SNOW, CYAN)
	Kit.streak(tail, if last then 1.2 else 0.6, 0.34, CYAN, DEEP)
	Kit.sound(from.Position, "IceWhoosh", if last then 1 else 0.8, if last then 0.7 else 1.5)
	Kit.star(from.Position, if last then 6 else 3, 0.12, COLD)
	local prey = Kit.rootOf(target)
	local goal = at + up(1.2)
	local spot = from.Position
	Kit.during(p.fly, function(t)
		if prey and prey.Parent then goal = prey.Position end
		local was = spot
		spot = from.Position:Lerp(goal, t ^ 1.5) + up(2.4 * math.sin(t * math.pi) * (1 - t))
		local way = if (spot - was).Magnitude > 0.05 then (spot - was).Unit else (goal - from.Position).Unit
		if (goal - from.Position).Magnitude < 0.5 then way = c.look end
		local face = from:Lerp(CFrame.lookAlong(spot, way), smooth(0, 0.3, t)).Rotation + spot
		Kit.put(spear.mesh, face * A(0, 0, t * 14), size)
		tail.CFrame = C(spot)
	end, function()
		spear.mesh:Destroy()
		local ground = Kit.ground(goal)
		local way = (goal - from.Position) * FLAT
		burstSpear(ground, if way.Magnitude > 0.5 then way.Unit else c.look, last)
	end)
end

-- The mirrors ------------------------------------------------------------------------------------------------------------------------
local TALL = 7.6
function Frost.cast.skill(c: any)
	local p, d = c.p, c.data
	local middle, spots, order = c.at :: Vector3, d.spots :: { Vector3 }, d.order :: { number }
	local strong = FX.quality >= 0.6
	local over = d.over :: number
	local mirrors = {}
	frost(middle, 30, over + 1.2)
	Kit.sound(middle, "IceBoom", 0.8, 1.6)
	for i, foot in spots do
		task.delay((i - 1) * 0.05, function()
			local cf = CFrame.lookAlong(foot - up(0.1), ((middle - foot) * FLAT + V(0.01, 0, 0)).Unit)
			local life = over + 0.6
			local frame = Kit.grow("IceMirror", cf, TALL, 0.24, life)
			local glass = Kit.grow("IceMirrorGlass", cf, TALL, 0.24, life, { TextureID = "", Color = rgb(150, 222, 255), Transparency = 0.32, Reflectance = 0.22 })
			mirrors[i] = { cf = cf, frame = frame, glass = glass }
			frost(foot, 8, over + 1)
			Kit.smoke(foot + up(1), 3, 4, 10, 0.8, GLASS, MIST)
			flakes(foot + up(3), math.floor(6 * FX.quality), 16, 0.5)
			Kit.sound(foot, "IceCrack", 0.5, 1.3 + i * 0.12)
			task.delay(0.26, Kit.star, foot + up(5.5), 4, 0.25, COLD)
		end)
	end
	local function flash(i: number, out: boolean)
		local m = mirrors[i]
		if not m then return end
		local at = m.cf * V(0, 3.6, 0)
		Kit.star(at, if out then 9 else 6, 0.16, COLD)
		Kit.glow(m.cf * V(0, 3.6, -0.5), 4, 8, 0.2, GLASS, { Transparency = seq(0.4, 1) })
		flakes(at, math.floor(8 * FX.quality), 22, 0.5)
		if out then shards(at, 3, 0.6, 20, 0.6) end
	end
	-- he is only seen between two mirrors
	local hidden = false
	local function hide(on: boolean)
		if hidden == on then return end
		hidden = on
		Ice.hide(c.character, on)
		for _, item in c.character:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = if on then 1 else 0 end
		end
	end
	local tail = Kit.spot(c.root.Position, 0.3, over + 1)
	local ribbon = Kit.streak(tail, 3, 0.2, SNOW, CYAN)
	local thin = Kit.streak(tail, 1, 0.34, CYAN, DEEP)
	local eye: Part? = nil
	local camera = workspace.CurrentCamera
	if c.own and not Scene.running() then -- the camera stays with the place, not with him: it would shake to and fro
		eye = Kit.spot(c.root.Position, 0.2, over + 2)
		camera.CameraSubject = eye :: any
	end
	local begin = c.root.Position
	local turn = p.dash + p.pause
	Kit.during(over + 0.2, function(t)
		local now = t * (over + 0.2)
		if eye then eye.CFrame = C(begin:Lerp(middle + up(4), smooth(0, 0.4, now))) end
		if not c.root.Parent then return end
		tail.CFrame = C(c.root.Position)
		local late = now - p.rise
		local inside = late < 0 and now > (p.rise - p.pause) * 0.75 or late >= 0 and late % turn > p.dash and late < turn * p.count
		hide(inside)
		ribbon.Enabled, thin.Enabled = not inside, not inside
	end, function()
		hide(false)
		if eye then Scene.follow() end
	end)
	for i = 1, p.count do
		task.delay(p.rise + (i - 1) * turn, function()
			flash(order[i], true)
			Kit.sound(middle, "IceWhoosh", 1, 0.9 + i * 0.12)
			for k = 1, if strong then 2 else 1 do
				task.delay(p.dash * k * 0.35, function() if c.character.Parent and not hidden then FX.afterimage(c.character, CYAN) end end)
			end
			local way = (spots[order[i + 1]] - spots[order[i]]) * FLAT
			task.wait(p.dash * 0.5)
			local cut = CFrame.lookAlong(middle + up(3), if way.Magnitude > 0.5 then way.Unit else c.look)
			Kit.sweep(cut * A(math.pi / 2, 0, 0) * A(0, rng:NextNumber(-0.5, 0.5), 0), 17, -150, 30, 0.26, if i % 2 == 0 then SNOW else CYAN)
			Kit.sparks(middle + up(3), math.floor(14 * FX.quality), 44, 0.8, 0.4, COLD)
			Kit.shake(middle, 0.9, 0.15)
			task.wait(p.dash * 0.5)
			flash(order[i + 1], false)
		end)
	end
	task.delay(over, function() -- all of them burst inwards
		for _, m in mirrors do
			m.frame:Destroy()
			m.glass:Destroy()
			local at = m.cf * V(0, 3.6, 0)
			for k = 1, if strong then 4 else 2 do
				local piece = Kit.mesh(if k % 2 == 0 then "IceSpireA" else "IceSpireB", C(at + V(0, (k - 2.5) * 1.6, 0)) * A(k, k * 2, 0), rng:NextNumber(1.6, 2.6), 0.6)
				Kit.move(piece, 0.2, CFrame.lookAt(middle + up(1 + k), at) * A(-math.pi / 2, 0, 0), 1.6, Enum.EasingStyle.Quad)
				Later:AddItem(piece, 0.22)
			end
			flakes(at, math.floor(8 * FX.quality), 26, 0.6)
			Kit.flip(at, ID.Splash, 10, 0.4, COLD, { LightEmission = 0.35, Transparency = seq(0.3, 0.5, 1) })
		end
		Kit.sound(middle, "IceCrack", 1, 1.9)
		task.wait(0.13)
		bloom(middle, 16, 1.1, 1)
		Kit.crack(middle, 24, 1.8, CYAN)
		Kit.sound(middle, "IceBoom", 1, 1.3)
	end)
end

-- The ball ---------------------------------------------------------------------------------------------------------------------------
local balls: { [Model]: any } = {}
function Frost.cast.four(c: any)
	local p, length, time = c.p, c.data.length :: number, c.data.time :: number
	local strong = FX.quality >= 0.6
	local people = Kit.people()
	local from = c.from.Position
	local side = V(-c.look.Z, 0, c.look.X)
	local ball = Kit.mesh("IceBall", C(from + up(OVER)), p.small * 2, time + 1)
	local fog = Kit.spot(from, 1, time + 1.6)
	local tails = snowTail(fog, if strong then 80 else 30, 1.8)
	local lamp = Kit.spot(from, 0.2, time + 0.8)
	Kit.light(lamp, CYAN, 26, 2, 1000)
	local s = { over = false, place = nil } :: any
	balls[c.character] = s
	local rolled, was, ran, floor = 0, 0, 0, Kit.ground(from, people).Y
	Kit.sound(c.root, "IceWhoosh", 1, 0.5)
	Kit.during(time + 0.35, function(t, dt)
		if s.over then return end
		local now = t * (time + 0.35)
		local k = math.min(now / time, 1)
		local far = Heroes.roll(k) * length
		local radius = p.small + (p.big - p.small) * k
		local flat = from + c.look * far
		floor += (Kit.ground(V(flat.X, floor + 3, flat.Z), people).Y - floor) * (1 - math.exp(-14 * dt))
		local fall = smooth(0, 0.16, k)
		local middle = V(flat.X, floor + radius + (from.Y + OVER - floor - radius) * (1 - fall ^ 2), flat.Z)
		rolled += (far - was) / radius
		local cf = CFrame.fromAxisAngle(side, -rolled) * Kit.yawed(c.look)
		Kit.put(ball, cf + middle, radius * 2)
		Heroes.mouths[c.character], Heroes.radii[c.character] = cf + middle, radius
		Heroes.pull(c.character)
		local foot = V(flat.X, floor, flat.Z)
		fog.CFrame, fog.Size = C(foot + up(0.8)), V(radius * 1.6, 1, radius * 1.6)
		lamp.CFrame = C(middle + up(radius + 3))
		ran += far - was
		was = far
		if ran > 4.5 and fall >= 1 then
			ran = 0
			frost(foot, 4 + radius * 2, 2)
			Kit.shake(foot, 0.35 + radius * 0.14, 0.16)
			if strong then
				Kit.smoke(foot + up(1), 2, 3 + radius * 0.8, 14, 0.7, GLASS, MIST)
				shards(foot, 3, 0.4 + radius * 0.14, 22 + radius * 2, 0.7)
			end
			Kit.sound(foot, "IceCrack", 0.3 + radius * 0.08, 0.6)
		end
	end, function()
		if not s.over then Frost.cue.four(c, "over", from + c.look * length) end
		ball:Destroy()
	end)
	s.stop = function()
		ball:Destroy()
		for _, e in tails do e.Enabled = false end
		task.delay(0.3, function() if balls[c.character] == s then balls[c.character], Heroes.mouths[c.character], Heroes.radii[c.character] = nil, nil, nil end end)
	end
end
function Frost.cue.four(c: any, _: string, place: Vector3)
	local s = balls[c.character]
	if not s or s.over then return end
	s.over = true
	s.stop()
	local at = Kit.ground(place + up(1))
	bloom(at, 20, 1.3, 1)
	Kit.crack(at, 32, 2, CYAN)
	shards(at + up(6), 14, 2.4, 60, 1.4)
	flakes(at + up(6), math.floor(36 * FX.quality), 50, 0.9)
	Kit.flip(at + up(6), ID.Splash, 30, 0.6, COLD, { LightEmission = 0.3, Transparency = seq(0.2, 0.45, 1) })
	Kit.smoke(at + up(4), math.ceil(8 * FX.quality), 11, 30, 1.2, GLASS, MIST)
	for i = 0, 1 do task.delay(i * 0.09, Kit.ring, at + up(1 + i * 4), 6, 52 - i * 12, 0.55, SNOW, DEEP) end
	Kit.sound(at, "IceBoom", 1, 0.9)
	Kit.shake(at, 3, 0.55)
end

-- The sword --------------------------------------------------------------------------------------------------------------------------
local function slash(root: BasePart, way: number, from: number, to: number, time: number, tilt: number)
	local cf = root.CFrame
	local basis = CFrame.fromMatrix(cf * V(0, 0.6, -0.5), cf.RightVector * way, cf.LookVector, cf.UpVector * way) * A(0, math.rad(tilt), 0)
	Kit.sweep(basis, 30, from, to, time, CYAN)
	Kit.sweep(basis * C(0, 0, 0.1), 24, from - 8, to, time * 0.85, SNOW)
end
function Frost.cast.five(c: any)
	local p, root = c.p, c.root
	local function still(): boolean return root.Parent ~= nil and swords[c.character] ~= nil end
	task.delay(p.first - 0.07, function()
		if not still() then return end
		slash(root, 1, -130, 20, 0.34, -8)
		Kit.sound(root, "IceWhoosh", 1, 0.6)
		Kit.shake(root.Position, 1, 0.2)
		local look = root.CFrame.LookVector
		flakes(root.Position + look * 9, math.floor(14 * FX.quality), 34, 0.6, V(12, 2, 4))
	end)
	task.delay(p.second - 0.1, function()
		if not still() then return end
		slash(root, -1, -330, 10, 0.42, 10)
		Kit.sound(root, "IceWhoosh", 1, 0.5)
		Kit.shake(root.Position, 1.3, 0.25)
		local ground = Kit.ground(root.Position)
		Kit.ring(ground + up(0.5), 8, 38, 0.4, SNOW, DEEP)
		frost(ground, 24, 1.6)
	end)
	task.delay(p.third - 0.28, function()
		if not still() then return end
		Kit.sound(root, "IceWhoosh", 1, 0.38)
		Kit.sweep(CFrame.fromMatrix(root.Position + up(3) + root.CFrame.LookVector * 2, -Vector3.yAxis, root.CFrame.LookVector, root.CFrame.RightVector), 32, -170, 0, 0.36, CYAN)
	end)
end
function Frost.cue.five(c: any, _: string, from: CFrame)
	local p = c.p
	local look = from.LookVector
	local first = Kit.ground(from.Position + look * 9)
	Kit.crack(first, 26, 2, CYAN)
	Kit.star(first + up(2), 12, 0.16, COLD)
	Kit.sound(first, "IceBoom", 1, 1.05)
	Kit.shake(first, 3, 0.5)
	local steps = 6
	Kit.path(from * C(0, 0, -4), p.length, steps, p.time, function(i, floor)
		local size = 9 + 10 * (i / steps) ^ 0.8
		bloom(floor, size, p.stay - i * 0.05, 0.45)
		Kit.crack(floor, 12, 1.6, CYAN)
	end)
end

return Frost
