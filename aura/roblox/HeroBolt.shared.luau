-- Lightning: a ring of thunder drums on the back, sparks that jump about the body, and bolts for everything else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(255, 252, 214), rgb(255, 214, 50), rgb(110, 80, 255)
local HOT, COLD, CLOUD = colors(WHITE, PALE, MAIN), colors(PALE, MAIN, DEEP), colors(rgb(70, 62, 120), rgb(24, 20, 58))

local SEAL = "rbxassetid://__SEALBOLT__"

local Bolt = { cast = {}, cue = {} }

local function wander(size: number): Vector3 return Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * size end

local function landing(at: Vector3, size: number) -- where a bolt goes into the floor
	Kit.star(at + up(0.8), size * 1.15, 0.2, HOT)
	Kit.crack(at, size * 1.7, 1.1, MAIN)
	Kit.arcs(at + up(1), math.ceil(size / 3), size * 0.75, 0.35, COLD)
	Kit.sparks(at + up(0.5), math.floor(size * 2.4), 24 + size * 3, 0.9, 0.55, HOT, { SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top })
	Kit.light(at + up(3), PALE, 16 + size * 2, 7, 0.35)
end
local function strike(from: Vector3, at: Vector3, width: number, life: number) -- a crooked bolt in two pieces with a side branch
	local middle = from:Lerp(at, rng:NextNumber(0.4, 0.6)) + wander((from - at).Magnitude * 0.07) * Vector3.new(1, 0.2, 1)
	Kit.bolt(from, middle, width, MAIN, DEEP, life)
	Kit.bolt(middle, at, width, MAIN, DEEP, life)
	Kit.bolt(middle, middle:Lerp(at, 0.55) + wander(width * 2.4 + 3), width * 0.45, MAIN, DEEP, life * 0.7)
end

Bolt.aura = Kit.aura("bolt", function(_, root, limbs, keep)
	local wheel, images = Kit.picture(SEAL, 1, 1e6) -- a wheel of runes turns behind him, sparks jump from drum to drum on its rim
	keep(wheel)
	for _, image in images do image.ImageColor3, image.ImageTransparency = MAIN, 0.78 end -- hardly there: it stands between him and the camera
	local rim, rims = Kit.picture(ID.Ring, 1, 1e6)
	keep(rim)
	for _, image in rims do image.ImageColor3, image.ImageTransparency = MAIN, 0.2 end
	local drums = {}
	for i = 1, 6 do
		local drum = keep(Kit.spot(root.Position, Vector3.one * 0.4, 1e6))
		drum.Shape, drum.Transparency, drum.Material, drum.Color = Enum.PartType.Ball, 0, Enum.Material.Neon, MAIN
		Kit.emitter(drum, Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = COLD, Rate = 4, Lifetime = range(0.12, 0.2), Speed = range(0), Rotation = range(0, 360), Size = seq(0.9, 1.5), Brightness = 4, LightEmission = 1, LockedToPart = true }))
		drums[i] = drum
	end
	local chest = Kit.carrier(keep, Vector3.new(1.6, 2.4, 1))
	Kit.emitter(chest, Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = COLD, Rate = 6, Lifetime = range(0.1, 0.2), Speed = range(0), Rotation = range(0, 360), Size = seq(1.1, 1.8), Brightness = 4, LightEmission = 1, ZOffset = 0.6, LockedToPart = true }))
	Kit.emitter(chest, { Texture = ID.Glow, Color = HOT, Rate = 10, Lifetime = range(0.25, 0.5), Speed = range(6, 14), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = seq(0.3, 0), Squash = seq(1.5), Brightness = 4, LightEmission = 1 })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Parent = MAIN, 11, chest
	local parts = { limbs.right, limbs.left, limbs.rightFoot, limbs.leftFoot, limbs.head, limbs.waist }
	local nextArc, nextLink, at = 0, 0, 0
	return function(_, t)
		local grow = smooth(0, 0.5, t)
		local body = root.CFrame
		local hub, wide = body * C(0, 1.5, 1.5), 6.4 * grow + 0.05
		wheel.CFrame, wheel.Size = hub * A(0, 0, t * 0.45), Vector3.new(wide, wide, 0.05)
		rim.CFrame, rim.Size = hub, Vector3.new(wide * 1.06, wide * 1.06, 0.05)
		for i, drum in drums do
			local a = i / 6 * TAU + t * 0.45
			drum.CFrame = hub * C(math.cos(a) * wide * 0.48, math.sin(a) * wide * 0.48, 0)
		end
		chest.CFrame = body
		light.Brightness = 0.35 + 0.6 * math.abs(math.noise(t * 9, 3))
		local slow = math.min(FX.quality, 1.2)
		if t > nextLink and grow > 0.9 then -- round the wheel
			nextLink = t + 0.1 / slow
			at = at % 6 + 1
			Kit.bolt(drums[at].Position, drums[at % 6 + 1].Position, 0.9, MAIN, DEEP, 0.26, { length = 9 })
		end
		if t > nextArc then -- a spark jumps from limb to limb
			nextArc = t + rng:NextNumber(0.08, 0.26) / slow
			local i = rng:NextInteger(1, #parts)
			local j = (i + rng:NextInteger(1, #parts - 1) - 1) % #parts + 1
			Kit.bolt(parts[i].Position, parts[j].Position, 0.55, MAIN, DEEP, 0.15)
			if rng:NextNumber() < 0.3 then Kit.bolt(drums[rng:NextInteger(1, 6)].Position, parts[i].Position, 0.7, MAIN, DEEP, 0.17) end
		end
	end
end)

function Bolt.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	task.delay(0.2, function()
		strike(floor + Vector3.new(6, 70, -8), floor, 7, 0.4)
		strike(floor + Vector3.new(-9, 70, 5), floor, 4, 0.3)
		landing(floor, 9)
		Kit.ring(floor + up(0.4), 2, 26, 0.4, PALE, MAIN)
		Kit.shake(floor, 1.8, 0.4)
		Kit.sound(root, "Thunder", 0.9, 1.1)
	end)
end

function Bolt.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1.02)
	Kit.sound(root, "Whoosh", 0.55, 1.2 + index * 0.1)
end
function Bolt.strike(root: BasePart, index: number)
	local at = (root.CFrame * CFrame.new(0, 0.5, -4.6)).Position
	Kit.arcs(at, 2, if index == 4 then 5 else 3, 0.25, COLD)
	Kit.bolt((root.CFrame * CFrame.new(if index % 2 == 0 then -1.4 else 1.4, 0.4, -0.6)).Position, at + root.CFrame.LookVector * 3 + wander(1), 1.5, MAIN, DEEP, 0.18)
	if index == 4 then
		local floor = Kit.ground(at)
		strike(floor + up(42) + wander(6), floor, 5, 0.32)
		landing(floor, 8)
		Kit.sound(root, "Thunder", 0.7, 1.4)
	end
end

-- The bolt runs from one to the next.
function Bolt.cast.wave(c)
	local list = {}
	for _, target in c.data.list or {} do
		local root = Kit.rootOf(target)
		if root then table.insert(list, root.Position) end
	end
	if #list == 0 then list = { c.at + up(1.5) } end
	local from = c.from * Vector3.new(0.6, 0.6, -1.6)
	Kit.star(from, 5, 0.2, HOT)
	Kit.arcs(from, 2, 3.4, 0.25, COLD)
	for i, at in list do
		local start = from
		task.delay((i - 1) * c.p.gap, function()
			Kit.bolt(start, at, 5 - math.min(i, 4) * 0.35, MAIN, DEEP, 0.44, { flicker = true })
			Kit.bolt(start, at + wander(1.6), 2.4, DEEP, DEEP, 0.55)
			for _ = 1, 3 do
				local on = start:Lerp(at, rng:NextNumber(0.15, 0.85))
				Kit.bolt(on, on + wander(6), 1.4, MAIN, DEEP, 0.3)
			end
			Kit.star(at, 7.5, 0.2, HOT)
			Kit.arcs(at, 3, 4.4, 0.4, COLD)
			Kit.sparks(at, 14, 34, 0.8, 0.45, HOT)
			Kit.light(at, PALE, 18, 6, 0.25)
			Kit.sound(at, "Thunder", 0.55, 1.5 + i * 0.08)
		end)
		from = at
	end
	Kit.shake(c.from.Position, 0.9, 0.25)
end

-- A thundercloud gathers and strikes.
function Bolt.cast.rain(c)
	local at, R, life = c.at, c.p.radius, c.p.time + 1.3
	c.sky = at + up(23)
	local cloud = Kit.spot(c.sky, Vector3.new(R * 1.7, 3, R * 1.7), life + 2)
	local puffs = Kit.emitter(cloud, Kit.with(Kit.BOOK, {
		Texture = ID.Smoke, FlipbookMode = Enum.ParticleFlipbookMode.PingPong, Color = CLOUD, LightEmission = 0.05, LightInfluence = 0.1, Rate = 30, Lifetime = range(1.4, 2), Speed = range(0.5, 2), SpreadAngle = Vector2.new(180, 180),
		Rotation = range(0, 360), RotSpeed = range(-20, 20), Size = seq(5, 10, 11), Transparency = seq(1, 0.15, 0.2, 1),
	}))
	puffs:Emit(math.floor(20 * FX.quality))
	local inside = Kit.emitter(cloud, Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = COLD, Rate = 16, Lifetime = range(0.12, 0.22), Speed = range(0), Rotation = range(0, 360), Size = seq(6, 9), Brightness = 5, LightEmission = 1, ZOffset = 2 }))
	Kit.floor(at, ID.Ring, 4, R * 2.1, 0.4, life, MAIN, { bright = 1.4, clear = 0.45 })
	Kit.light(c.sky - up(6), DEEP, 50, 3, life)
	task.delay(life - 0.6, function() puffs.Enabled, inside.Enabled = false, false end)
	Kit.sound(at, "Thunder", 0.5, 0.6)
end
function Bolt.cue.rain(c, spot: Vector3, final: boolean)
	local sky = (c.sky or spot + up(23)) + Vector3.new(rng:NextNumber(-8, 8), -1, rng:NextNumber(-8, 8))
	if not final then
		strike(sky, spot, 5.2, 0.4)
		landing(spot, 6)
		Kit.sound(spot, "Thunder", 0.55, rng:NextNumber(1.2, 1.6))
		Kit.shake(spot, 0.9, 0.18)
		return
	end
	for i = 1, 6 do
		local a = i / 6 * TAU
		strike(c.sky + around(a, 9), spot + around(a, 5), 5, 0.5)
	end
	strike(c.sky, spot, 13, 0.65)
	landing(spot, 15)
	Kit.ring(spot + up(0.5), 3, 40, 0.45, PALE, MAIN)
	Kit.debris(spot, 9, 1.3, 44, 1.1, rgb(74, 70, 96))
	Kit.shake(spot, 2.6, 0.5)
	Kit.sound(spot, "Thunder", 1, 0.85)
end

-- Ball lightning: slow, crackling, everything close to it is struck.
function Bolt.cast.skill(c)
	local p = c.p
	local start = c.from.Position + c.look * 4 + up(0.4)
	local core = Kit.sphere(start, 2.1, WHITE, 0, p.time + 0.6)
	local shell = Kit.sphere(start, 3.4, MAIN, 0.55, p.time + 0.6)
	local around1, around2 = Kit.mesh("Torus", C(start), 5, p.time + 0.6, Kit.neon(MAIN)), Kit.mesh("Torus", C(start), 5, p.time + 0.6, Kit.neon(DEEP))
	Kit.emitter(core, Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = COLD, Rate = 34, Lifetime = range(0.12, 0.24), Speed = range(0), Rotation = range(0, 360), Size = seq(4, 6.4), Brightness = 5, LightEmission = 1, LockedToPart = true, ZOffset = 1 }))
	Kit.emitter(core, { Texture = ID.Glow, Color = COLD, Rate = 24, Lifetime = range(0.3, 0.6), Speed = range(1, 4), SpreadAngle = Vector2.new(180, 180), Size = seq(3.4, 0), Transparency = seq(0.5, 1), Brightness = 2, LightEmission = 1 })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = PALE, 26, 2, core
	local mark, burn, turn = 0, 0, 0
	Kit.during(p.time, function(t, dt)
		turn += dt
		local at = start + c.look * p.speed * p.time * t + up(0.5 * math.sin(turn * 5))
		local pulse = smooth(0, 0.08, t) * (1 + 0.1 * math.sin(turn * 26)) * (1 + 0.5 * smooth(0.86, 1, t))
		core.CFrame, core.Size = C(at), Vector3.one * 2.1 * pulse
		shell.CFrame, shell.Size = C(at), Vector3.one * 3.4 * pulse
		Kit.put(around1, C(at) * A(turn * 5, turn * 3, 0), 4.9 * pulse)
		Kit.put(around2, C(at) * A(turn * -4, 0, turn * 6), 5.8 * pulse)
		if turn > mark then -- it strikes the floor and whoever is near
			mark = turn + 0.09 / math.min(FX.quality, 1.2)
			local near = Kit.near(at, p.radius, c.character, 3)
			local goal = if #near > 0 and rng:NextNumber() < 0.75 then near[rng:NextInteger(1, #near)].Position + wander(0.6) else at + Vector3.new(rng:NextNumber(-1, 1), -0.6, rng:NextNumber(-1, 1)).Unit * rng:NextNumber(4, 8)
			Kit.bolt(at, goal, 1.5, MAIN, DEEP, 0.16)
			if rng:NextNumber() < 0.4 then Kit.sparks(goal, 5, 20, 0.6, 0.3, HOT) end
		end
		if turn > burn then
			burn = turn + 0.35
			Kit.floor(Kit.ground(at), ID.Crack, 2, 9, 0.1, 1, MAIN, { bright = 1.6 })
		end
	end, function()
		for _, part in { core, shell, around1, around2 } do part:Destroy() end
		local at = start + c.look * p.speed * p.time
		for i = 1, 9 do Kit.bolt(at, at + around(i / 9 * TAU, p.radius * 0.8, rng:NextNumber(-2, 6)), 2.6, MAIN, DEEP, 0.34) end
		Kit.star(at, 16, 0.25, HOT)
		Kit.glow(at, 8, 22, 0.35, COLD)
		Kit.ring(at - up(2.4), 3, p.radius * 2.2, 0.4, PALE, MAIN)
		Kit.sparks(at, 40, 60, 1.1, 0.7, HOT)
		Kit.shake(at, 2, 0.4)
		Kit.sound(at, "Thunder", 0.9, 1)
	end)
end

-- Turns into lightning and is somewhere else.
function Bolt.cast.four(c)
	local p, from = c.p, c.from.Position
	local to = from + c.look * p.length
	if c.own then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = Kit.people()
		local wall = workspace:Raycast(from, c.look * (p.length + 2), params)
		if wall then to = wall.Position - c.look * 2.5 end
		if c.root.Parent and not c.root.Anchored then c.root.CFrame, c.root.AssemblyLinearVelocity = CFrame.lookAlong(to, c.look), Vector3.zero end
	end
	local before = from
	local side = Vector3.new(-c.look.Z, 0, c.look.X)
	for i = 1, 5 do -- a zigzag along the way
		local at = if i == 5 then to else from:Lerp(to, i / 5) + side * (if i % 2 == 0 then 2.6 else -2.6) + up(rng:NextNumber(-1, 1.6))
		Kit.bolt(before, at, 4.4, MAIN, DEEP, 0.42)
		Kit.bolt(before, at + wander(1), 1.8, DEEP, DEEP, 0.5)
		Kit.arcs(at, 1, 5, 0.4, COLD)
		before = at
	end
	Kit.ray(from, to, 2.2, MAIN, 0.3)
	for i = 0, 5 do Kit.sparks(from:Lerp(to, i / 5), 6, 26, 0.8, 0.5, HOT) end
	Kit.path(c.from, p.length, 4, 0.02, function(_, floor) Kit.floor(floor, ID.Crack, 4, 13, 0.1, 1.1, MAIN, { bright = 2 }) end)
	Kit.star(from, 8, 0.22, HOT)
	Kit.star(to, 10, 0.25, HOT)
	Kit.light(to, PALE, 24, 7, 0.35)
	FX.afterimage(c.character, MAIN)
	Kit.shake(to, 1.4, 0.3)
	Kit.sound(c.root, "Thunder", 0.8, 1.6)
end

-- A cage of lightning turns round the hero.
function Bolt.cast.five(c)
	local p = c.p
	local posts = {}
	for i = 1, 6 do -- balls of lightning
		posts[i] = Kit.sphere(c.from.Position, 0.7, WHITE, 0, p.time + 0.5)
		Kit.emitter(posts[i], Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = COLD, Rate = 26, Lifetime = range(0.12, 0.22), Speed = range(0), Rotation = range(0, 360), Size = seq(2.6, 4), Brightness = 5, LightEmission = 1, LockedToPart = true, ZOffset = 0.5 }))
		Kit.emitter(posts[i], { Texture = ID.Glow, Color = if i % 2 == 0 then COLD else colors(DEEP), Rate = 12, Lifetime = range(0.25), Speed = range(0), LockedToPart = true, Size = seq(2.2, 1.4), Transparency = seq(0.45, 1), Brightness = 2, LightEmission = 1 })
	end
	local plate = Kit.floor(Kit.ground(c.from.Position), SEAL, 4, p.radius * 2, 0.35, p.time + 0.4, WHITE, { bright = 1.6, close = 0.3 })
	local mark, pulse, now = 0, 0, 0
	Kit.during(p.time, function(t, dt)
		now += dt
		if not c.root.Parent then return end
		local floor = c.root.Position - up(2.9)
		local far = p.radius * 0.72 * smooth(0, 0.08, t)
		plate.CFrame = C(floor + up(0.14)) * A(0, now * 0.9, 0)
		for i, post in posts do post.CFrame = C(floor + around(i / 6 * TAU + now * 2.2, far, 2.4 + 1.2 * math.sin(now * 4 + i * 2))) end
		if now > mark then
			mark = now + 0.06 / math.min(FX.quality, 1.2)
			local i = rng:NextInteger(1, 6)
			Kit.bolt(posts[i].Position, posts[i % 6 + 1].Position, 2.4, MAIN, DEEP, 0.24)
			Kit.bolt(posts[i].Position, floor + around(rng:NextNumber(0, TAU), far * rng:NextNumber(0.3, 1.1)), 1.2, MAIN, DEEP, 0.18)
		end
		if now > pulse then -- together with the damage
			pulse = now + p.time / p.ticks
			Kit.ring(floor + up(0.4), far * 0.6, p.radius * 2.1, 0.35, PALE, MAIN)
			for _, root in Kit.near(c.root.Position, p.radius, c.character, 5) do
				Kit.bolt(posts[rng:NextInteger(1, 6)].Position, root.Position, 2, MAIN, DEEP, 0.22)
				Kit.star(root.Position, 4, 0.15, HOT)
			end
		end
	end, function()
		for _, post in posts do
			Kit.sparks(post.Position, 6, 26, 0.7, 0.4, HOT)
			post:Destroy()
		end
		if c.root.Parent then
			local at = c.root.Position
			for i = 1, 10 do Kit.bolt(at, at + around(i / 10 * TAU, p.radius, rng:NextNumber(-2, 5)), 2.2, MAIN, DEEP, 0.32) end
			Kit.ring(at - up(2.4), 3, p.radius * 2.5, 0.4, PALE, MAIN)
			Kit.shake(at, 1.8, 0.35)
			Kit.sound(c.root, "Thunder", 0.8, 1.1)
		end
	end)
	Kit.sound(c.root, "Thunder", 0.5, 1.8)
end

-- A spear made of a whole thunderstorm.
function Bolt.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.bolt
	local lean = CFrame.lookAlong(at, (up(-1) + c.look * 0.28).Unit, c.look)
	local life = p.time + p.after + 0.9
	Blocks.dusk(at, S, life)
	Kit.film(c, { { 0, 24, 46, 5, 17, 78 }, { 0.5, 30, 44, 5, 13, 76 }, { 2.2, 62, 46, 9, 11, 72 } })
	local spear = Kit.rim(life, rgb(140, 96, 255), PALE, 0.6)(Kit.mesh("LightSpear", lean * C(0, 0, 130), Vector3.new(46, 60, 58), life, { TextureID = "", Color = rgb(168, 138, 255) })) -- the gold of its picture belongs to the light hero
	local blade = Kit.mesh("Drop", C(0, -500, 0), 1, life, Kit.neon(rgb(196, 168, 255), 0.4)) -- its glowing heart
	Kit.streak(spear, 9, 0.35, PALE, DEEP)
	Kit.light(spear, PALE, 60, 8, life)
	c.spear = at + (lean.LookVector * -26)
	local now, mark = 0, 0
	Kit.during(life, function(t, dt)
		now += dt
		local fall = math.min(now / p.time, 1)
		local far = 130 * (1 - fall ^ 2.2) + 25
		local shake = if now > p.time then wander(0.25) else Vector3.zero
		local gone = smooth(life - 0.5, life, now)
		Kit.put(spear, (lean + shake) * C(0, 0, far), Vector3.new(46, 60, 58) * (1 - gone * 0.6))
		spear.Transparency = gone
		Kit.put(blade, (lean + shake) * A(math.pi / 2, 0, 0) * C(0, far - 29, 0), Vector3.new(5, 60, 5) * (1 - gone * 0.9))
		blade.Transparency = 0.4 + gone * 0.6
		if now > mark then
			mark = now + 0.05 / math.min(FX.quality, 1.2)
			local on = (lean * C(0, 0, far + rng:NextNumber(-26, 28))).Position
			Kit.bolt(on, on + wander(13), 1.9, MAIN, DEEP, 0.18)
			if now > p.time then Kit.bolt(c.spear, at + around(rng:NextNumber(0, TAU), rng:NextNumber(5, R)), 1.8, MAIN, DEEP, 0.2) end
		end
	end, function() end)
	task.delay(p.time, function()
		Kit.star(at + up(4), 46, 0.3, HOT)
		Blocks.pillar(at, S, 110, 13, 0.6)
		Blocks.crater(at, S, R * 0.62, 13, 2.2)
		for i = 1, 10 do task.delay(i % 3 * 0.03, function() -- no cloud: violet haze rolls away over the floor under a crown of lightning
			local way = around(i / 10 * TAU, 1)
			Kit.mist(CFrame.lookAlong(at + way * 4 + up(2.5), way), 2, 13, 46, 1.1, colors(rgb(222, 208, 255), DEEP, rgb(34, 20, 110)), { box = 1, EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(9, 9), Transparency = seq(0.3, 0.66, 1), Brightness = 1.6 })
			Kit.arcs(at + way * R * 0.4 + up(4 + i % 2 * 3), 1, 13, 0.45, colors(WHITE, rgb(196, 170, 255), DEEP))
		end) end
		Blocks.embers(at + up(2), S, 60, 80, 1.5)
		Blocks.lamp(at + up(8), rgb(226, 214, 255), 7, 0.8)
		Kit.crack(at, R * 2.6, 3, MAIN)
		Kit.ring(at + up(0.7), 4, R * 3.4, 0.5, PALE, MAIN)
		Kit.ring(at + up(4), 4, R * 2.6, 0.7, MAIN, DEEP)
		for i = 1, 14 do -- bolts creep over the floor, not all of them in the same frame
			task.delay(i % 5 * 0.025, function()
				local a = i / 14 * TAU + rng:NextNumber(-0.15, 0.15)
				local middle = at + around(a, R * 0.55, 1) + wander(2) * Kit.FLAT
				Kit.bolt(at + up(1), middle, 3.4, MAIN, DEEP, 0.5)
				Kit.bolt(middle, at + around(a + rng:NextNumber(-0.3, 0.3), R * 1.15, 0.6), 2.4, MAIN, DEEP, 0.6)
			end)
		end
		for i = 1, 5 do task.delay(i * 0.02, strike, at + around(i / 5 * TAU, 30, 85), at + around(i / 5 * TAU, R * 0.4), 5, 0.4) end
		Kit.shake(at, 4, 0.8)
		Kit.sound(at, "Thunder", 1, 0.7)
	end)
end
function Bolt.cue.ult(c, spot: Vector3)
	strike(spot + Vector3.new(rng:NextNumber(-10, 10), 62, rng:NextNumber(-10, 10)), spot, 6, 0.34)
	if c.spear then Kit.bolt(c.spear, spot, 3, MAIN, DEEP, 0.3) end
	landing(spot, 10)
	Kit.ring(spot + up(0.5), 2, 20, 0.35, PALE, MAIN)
	Kit.shake(spot, 1.5, 0.25)
	Kit.sound(spot, "Thunder", 0.8, rng:NextNumber(1, 1.3))
end

return Bolt
