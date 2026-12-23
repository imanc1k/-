-- Wind: a small whirl at the feet and ribbons of air; blades, a vacuum, a dance, a leap, an air cannon and a typhoon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Blocks, FX, ID = Kit.Blocks, Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE, PALE, MAIN, DEEP = Color3.new(1, 1, 1), rgb(240, 255, 248), rgb(140, 245, 200), rgb(40, 170, 150)
local AIR, SOFT, DUST = colors(WHITE, PALE, MAIN), colors(PALE, MAIN, DEEP), colors(rgb(226, 238, 230), rgb(150, 178, 168))
local FRESH, LEAF, SEA = rgb(205, 255, 232), rgb(62, 128, 100), rgb(20, 92, 80) -- the last two are for neon, which shines twice as bright
local WORLD = Enum.ParticleOrientation.FacingCameraWorldUp
local SPIN = { Texture = ID.Twister, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = range(26), Orientation = WORLD, LockedToPart = true, Speed = range(0) }

local Wind = { cast = {}, cue = {} }

-- Lines of air that run round `carrier.at` while it lasts. `shape(k)` gives radius and height of line k (0..1).
local function lines(count: number, life: number, width: number, speed: number, shape: (number, number) -> (Vector3, number, number))
	local list = {}
	for i = 1, math.max(math.floor(count * math.min(FX.quality, 1.2) + 0.5), 3) do
		local part = Kit.spot(C(0, -500, 0), 0.2, life + 0.6)
		local trail = Kit.streak(part, width * rng:NextNumber(0.6, 1.2), 0.42, FRESH, if i % 2 == 0 then MAIN else DEEP)
		trail.Enabled = false
		list[i] = { part = part, trail = trail, turn = rng:NextNumber(0, TAU), k = i / count }
	end
	Kit.during(life, function(t)
		local s = t * life
		for _, l in list do
			local at, far, high = shape(l.k, s)
			l.part.CFrame = C(at + around(l.turn + s * speed * (1.3 - 0.5 * l.k), far, high))
			if s > 0.03 then l.trail.Enabled = true end
		end
	end, function()
		for _, l in list do l.trail.Enabled = false end
	end)
end
local function gust(at: Vector3, size: number) -- a ring of air and dust that spreads over the floor
	Kit.ring(at + up(0.4), 2, size * 2.2, 0.4, WHITE, MAIN)
	Kit.mist(at + up(0.8), math.floor(size * 0.8), size * 0.5, size * 2.4, 0.8, SOFT, { SpreadAngle = Vector2.new(180, 20), EmissionDirection = Enum.NormalId.Front })
end

Wind.aura = Kit.aura("wind", function(character, root, limbs, keep)
	local whirl = Kit.carrier(keep, 0.2)
	Kit.emitter(whirl, Kit.with(SPIN, { Color = colors(MAIN), Rate = 4, Lifetime = range(0.5), Size = seq(4.8), Transparency = seq(1, 0.5, 0.5, 1), Brightness = 1.6, LightEmission = 0.5, ZOffset = -1 }))
	local leaves = Kit.carrier(keep, Vector3.new(4.5, 4, 4.5))
	Kit.emitter(leaves, Kit.with(Kit.BOOK, { Texture = ID.Wisp, Color = AIR, Rate = 5, Lifetime = range(0.5, 0.8), Speed = range(1, 3), EmissionDirection = Enum.NormalId.Top, Rotation = range(-30, 30), Size = seq(1.4, 2.2), Transparency = seq(0.4, 1), Brightness = 2.5, LightEmission = 0.9 }))
	local runners = {}
	for i = 1, 5 do
		local part = keep(Kit.spot(root.Position, 0.2, 1e6))
		Kit.streak(part, 0.2, 0.5, FRESH, MAIN)
		runners[i] = part
	end
	local ribbons = {} -- two long ribbons that hang in the air behind the shoulders
	for i = 1, 2 do
		local rope = Kit.rope(5, root.Position, { texture = ID.Stream, width = function(k) return 0.7 - 0.45 * k end, along = { PALE, MAIN, DEEP }, fade = function(k) return 0.2 + 0.4 * k end, life = 1e6, repeats = 1, speed = 1.4, glow = 0.6, bright = 1.6 })
		keep(rope.holder)
		ribbons[i] = { rope = rope, points = nil }
	end
	return function(dt, t)
		local grow = smooth(0, 0.6, t)
		local body = root.CFrame
		whirl.CFrame = C(body.Position + up(-0.6))
		leaves.CFrame = C(body.Position - up(0.5))
		for i, part in runners do
			local a = i / 5 * TAU + t * (4 + i * 0.3)
			part.CFrame = C(body.Position + around(a, (1.7 + 0.35 * i) * grow, -2.6 + i * 0.95 + 0.4 * math.sin(t * 2 + i)))
		end
		for i, ribbon in ribbons do
			local s = i * 2 - 3
			local start = body * Vector3.new(s * 0.7, 0.9, 0.55)
			local points = ribbon.points
			if not points or (points[1] - start).Magnitude > 25 then
				points = {}
				for j = 0, 5 do points[j + 1] = start + body.LookVector * -j * 0.9 end
				ribbon.points = points
			end
			points[1] = start
			for j = 2, 6 do -- each piece follows the one before it
				local rest = body:VectorToWorldSpace(Vector3.new(s * 0.18, 0.22 + 0.3 * math.sin(t * 5 - j * 0.9 + i), 0.9))
				local goal = points[j - 1] + rest
				points[j] = points[j]:Lerp(goal, math.min(dt * 11, 1))
				local way = points[j] - points[j - 1]
				if way.Magnitude > 1.15 then points[j] = points[j - 1] + way.Unit * 1.15 end
			end
			ribbon.rope.set(points, grow)
		end
	end
end)

function Wind.entrance(_, root: BasePart)
	local floor = Kit.ground(root.Position)
	lines(12, 1, 0.9, 9, function(k, s) return floor, 1.5 + 5 * k * smooth(0, 0.4, s) + 1, 0.6 + k * 12 * smooth(0, 0.5, s) end)
	Kit.burst(Kit.spot(floor + up(6), 0.2, 1.4), 1, Kit.with(SPIN, { Color = colors(MAIN), Lifetime = range(1.1), Size = seq(4, 15, 17), Transparency = seq(0.6, 0.35, 1), Brightness = 1.7, LightEmission = 0.5 }))
	gust(floor, 11)
	Kit.shake(floor, 1.1, 0.4)
	Kit.sound(root, "Whoosh", 1, 0.45)
end

local function flying(from: CFrame, size: number, length: number, time: number, roll: number, lean: number?, ghosts: number?) -- a crescent of pressed air; `lean`: its flat side looks back at the camera
	local blade = Kit.mesh("Crescent", from, size, time + 0.3, Kit.neon(LEAF, 0.1))
	local edge = Kit.mesh("Crescent", from, size, time + 0.3, Kit.neon(SEA, 0.35))
	local tips = {}
	for i = 1, 2 do
		tips[i] = Kit.spot(from, 0.2, time + 0.6)
		Kit.streak(tips[i], 0.3 * size / 8, 0.2, FRESH, MAIN)
	end
	local left = 0 -- how many after-images it has left behind
	local arcs = {} -- the great ones shine: a bright arc that looks back at the hero
	if ghosts then
		for i = 1, 2 do
			local board, images = Kit.picture(ID.Slash, if i == 1 then 2.4 else 1.5, time + 0.3)
			for _, image in images do image.ImageColor3 = if i == 1 then PALE else MAIN end
			arcs[i] = { board = board, images = images, wide = if i == 1 then 1.75 else 2.15 }
		end
	end
	Kit.during(time, function(t)
		local cf = from * C(0, 0, -length * t) * A(lean or 0, 0, 0) * A(0, 0, roll)
		local s = size * (if ghosts then 0.5 + 0.85 * t else 0.55 + 0.45 * smooth(0, 0.25, t)) -- the great ones grow on their way
		Kit.put(blade, cf, Vector3.new(s, s * 1.2, s))
		if ghosts and t < 0.95 and t * ghosts > left then
			left += 1
			local ghost = Kit.mesh("Crescent", cf, s, 0.34, Kit.neon(if left % 2 == 0 then MAIN else SEA, 0.55))
			Kit.tween(ghost, 0.32, { Transparency = 1, Size = ghost.Size * 1.25 })
		end
		for i, arc in arcs do
			local wide = s * arc.wide
			arc.board.CFrame, arc.board.Size = from * C(0, 0, -length * t + (i - 1) * 1.6) * A(0, 0, roll) * C(0, -wide * 0.2, 0), Vector3.new(wide, wide, 0.05)
			for _, image in arc.images do image.ImageTransparency = (if i == 1 then 0 else 0.35) + 0.65 * smooth(0.8, 1, t) end
		end
		Kit.put(edge, cf * C(0, 0, s * 0.1), Vector3.new(s * 1.12, s * 0.8, s * 1.5))
		for i, tip in tips do tip.CFrame = cf * C((i * 2 - 3) * s * 0.48, 0, s * 0.1) end
		if t > 0.8 then blade.Transparency, edge.Transparency = 0.1 + (t - 0.8) * 4.5, 0.35 + (t - 0.8) * 3.2 end
	end, function()
		blade:Destroy()
		edge:Destroy()
		for _, arc in arcs do arc.board:Destroy() end
	end)
end

function Wind.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 1.12)
	Kit.sound(root, "Whoosh", 0.7, 1.1 + index * 0.1)
end
function Wind.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * Kit.FLAT
	if look.Magnitude < 0.01 then return end
	local from = CFrame.lookAlong(root.Position + up(0.5), look) * C(0, 0, -2)
	if index < 4 then
		flying(from, 6, 16, 0.2, ({ 0.35, -0.35, 1.45 })[index])
	else
		for i = -1, 1 do flying(from * A(0, i * 0.3, 0), 9, 22, 0.26, i * 0.5) end
		gust(Kit.ground(root.Position + look * 5), 9)
	end
end

function Wind.cast.wave(c)
	local p = c.p
	for i = 1, p.count do
		local side = i - (p.count + 1) / 2
		task.delay((i - 1) * p.gap, function()
			local from = CFrame.lookAlong(c.from.Position + up(0.6), c.look) * A(0, math.rad(side * 7), 0) * C(0, 0, -3)
			flying(from, 16, p.length, p.time, -side * 0.95, 0.5, 7)
			Kit.path(from, p.length, 6, p.time, function(j, floor, cf)
				Kit.mist(floor + up(0.7), 2, 4, 7, 0.6, SOFT)
				if j % 2 == 0 then Kit.ring(floor + up(3), 1, 9, 0.3, WHITE, MAIN) end
				Kit.floor(floor, ID.Slash, 5, 10, 0.1, 0.9, PALE, { bright = 1.2, clear = 0.4, turn = Kit.yaw(cf.LookVector) + 1.57 })
			end)
			Kit.star(from.Position, 6, 0.18, AIR)
			Kit.sound(c.root, "Whoosh", 1, 1.25 + i * 0.12)
			Kit.shake(c.from.Position, 0.7, 0.15)
		end)
	end
end

-- Everything is sucked into one point, then it tears.
function Wind.cast.rain(c)
	local p, at, R = c.p, c.at, c.p.radius
	local heart = at + up(5)
	local life = p.time
	local eye = Kit.sphere(heart, 0.4, rgb(16, 40, 38), 0.1, life + 0.1)
	for i = 1, 2 do -- two discs of cloud round it
		local disc, images = Kit.picture(ID.Swirl, 1.8, life + 0.1)
		Kit.during(life, function(t)
			local s = R * (if i == 1 then 1.7 else 1.15) * smooth(0, 0.25, t) * (1 - 0.72 * smooth(0.55, 1, t))
			disc.CFrame = C(heart) * A(math.pi / 2 + (if i == 1 then 0.18 else -0.5), 0, 0) * A(0, 0, t * life * (if i == 1 then 9 else -12))
			disc.Size = Vector3.new(s, s, 0.05)
			for _, image in images do image.ImageColor3, image.ImageTransparency = if i == 1 then MAIN else PALE, 0.3 end
		end, function() end)
	end
	local ball = Kit.spot(heart, R * 1.8, life + 0.6)
	local pull = Kit.emitter(ball, { -- dust and leaves run inwards
		Texture = ID.Glow, Color = AIR, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rate = 130, Lifetime = range(0.35, 0.5), Speed = range(R * 1.9, R * 2.2), Size = seq(0.3, 0.9, 0), Squash = seq(2.2), Brightness = 2.5, LightEmission = 0.8,
	})
	Kit.emitter(ball, {
		Texture = ID.Dust, Color = SOFT, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Rate = 26, Lifetime = range(0.5, 0.7), Speed = range(R * 1.2, R * 1.5), Rotation = range(0, 360), Size = seq(4, 1), Transparency = seq(0.95, 0.6, 0.9), LightEmission = 0.3,
	})
	lines(8, life, 0.45, 7, function(k, s) return heart, R * (1 - 0.85 * ((s * 1.6 + k) % 1)), (k - 0.5) * 8 * (1 - (s * 1.6 + k) % 1) end)
	Kit.during(life, function(t) eye.Size = Vector3.one * (0.5 + 3 * smooth(0, 0.8, t) - 2.4 * smooth(0.88, 1, t)) end, function()
		for _, e in ball:GetChildren() do (e :: any).Enabled = false end
	end)
	pull.Rate *= 1
	Kit.sound(at, "Whoosh", 1, 0.4)
	task.delay(life, function() -- and out again
		Kit.star(heart, 20, 0.22, AIR)
		Kit.mist(heart, 14, 6, 26, 0.7, SOFT)
		Kit.glow(heart, 5, 13, 0.3, SOFT)
		for i = 0, 2 do
			local hoop, turn = Kit.hoop(0.5, if i == 1 then WHITE else MAIN, 2.2), C(heart) * A(i * 1.1, i * 0.8, 0)
			Kit.during(0.42, function(t) hoop(turn * A(0, 0, 0.4 * t), 2 + R * 2.2 * (1 - (1 - t) ^ 3), 0.1 + 0.9 * smooth(0.35, 1, t)) end, function() end)
		end
		Kit.sparks(heart, 44, 74, 1.1, 0.6, AIR)
		gust(at, R)
		Kit.shake(at, 2.2, 0.4)
		Kit.sound(at, "Thunder", 0.7, 1.2)
	end)
end

-- The dance: blades circle the hero.
function Wind.cast.skill(c)
	local p = c.p
	local life = p.time
	local blades = {}
	for i = 1, 6 do
		blades[i] = Kit.mesh("Crescent", c.from, 1, life + 0.1, Kit.neon(if i % 2 == 0 then LEAF else SEA, 0.5))
	end
	local whirl = Kit.spot(c.from, 0.2, life + 0.6)
	local cloud = Kit.emitter(whirl, Kit.with(SPIN, { Color = colors(MAIN), Rate = 5, Lifetime = range(0.45), Size = seq(p.radius * 1.5), Transparency = seq(1, 0.62, 0.62, 1), Brightness = 1.6, LightEmission = 0.5, ZOffset = -2 }))
	lines(5, life, 0.3, 8, function(k) return if c.root.Parent then c.root.Position else c.from.Position, p.radius * (0.3 + 0.3 * k), -2.4 + k * 7 end)
	local mark, turn = 0, rng:NextNumber(0, 360)
	Kit.during(life, function(t)
		local s = t * life
		if not c.root.Parent then return end
		local at = c.root.Position
		whirl.CFrame = C(at + up(3))
		local wide = smooth(0, 0.14, t)
		if s > mark then -- long arcs of air, one after the other, each at its own slant
			mark = s + 0.075
			turn += 137
			local flat = CFrame.fromMatrix(at + up(rng:NextNumber(-1.6, 2.4)), Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis) * A(rng:NextNumber(-0.16, 0.16), rng:NextNumber(-0.16, 0.16), 0)
			Kit.sweep(flat, p.radius * rng:NextNumber(1.1, 2.1) * wide, turn, turn + 250, 0.34, if rng:NextNumber() < 0.4 then FRESH elseif rng:NextNumber() < 0.6 then MAIN else DEEP)
		end
		for i, blade in blades do
			local a = i / 6 * TAU + s * (if i % 2 == 0 then 15 else 12.5)
			local far = p.radius * (if i % 2 == 0 then 0.86 else 0.5) * wide
			local spot = at + around(a, far, (i % 3) * 1.3 - 1)
			Kit.put(blade, CFrame.lookAlong(spot, around(a + 1.25, 1)) * A(0, 0, (i % 3 - 1) * 0.5), (if i % 2 == 0 then 5.4 else 4) * wide)
		end
	end, function()
		cloud.Enabled = false
		for _, blade in blades do blade:Destroy() end
		if not c.root.Parent then return end
		local from = CFrame.lookAlong(c.root.Position, c.look)
		for i = 1, 8 do flying(from * A(0, i / 8 * TAU, 0) * C(0, 0, -3), 7, 16, 0.24, (i % 2) * 0.6 - 0.3) end
		gust(Kit.ground(c.root.Position), p.radius)
		Kit.shake(c.root.Position, 1.6, 0.35)
		Kit.sound(c.root, "Whoosh", 1, 0.8)
	end)
	for i = 0, 5 do task.delay(i * life / 6, Kit.sound, c.root, "Whoosh", 0.6, 1.1 + i * 0.08) end
end

-- Up into the sky and down on somebody.
function Wind.cast.four(c)
	local p, from = c.p, c.from.Position
	local floor = Kit.ground(from)
	local goal = c.at + up(2.95)
	gust(floor, 10)
	Kit.burst(Kit.spot(floor + up(4), 0.2, 0.9), 1, Kit.with(SPIN, { Color = colors(MAIN), Lifetime = range(0.6), Size = seq(4, 11, 12), Transparency = seq(0.4, 0.4, 1), Brightness = 1.7, LightEmission = 0.5 }))
	lines(6, p.time, 0.3, 9, function(k) return if c.root.Parent then c.root.Position else from, 1.2 + k * 1.4, -2.5 + 5 * k end)
	if c.own and c.root.Parent then
		local root, humanoid = c.root, c.character:FindFirstChildOfClass("Humanoid")
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = Kit.people()
		local wall = workspace:Raycast(from, (goal - from) * Kit.FLAT, params) -- does not jump into a wall
		if wall then goal = Kit.ground(wall.Position - ((goal - from) * Kit.FLAT).Unit * 3) + up(2.95) end
		if humanoid then humanoid.PlatformStand = true end
		Kit.during(p.time, function(t)
			if not root.Parent or root.Anchored then return end
			local at = from:Lerp(goal, t) + up(p.height * 4 * t * (1 - t))
			local way = (goal - from) * Kit.FLAT
			root.CFrame = CFrame.lookAlong(at, if way.Magnitude > 1 then way.Unit else c.look)
			root.AssemblyLinearVelocity = Vector3.zero
		end, function()
			if humanoid then humanoid.PlatformStand = false end
			if root.Parent and not root.Anchored then
				root.CFrame = CFrame.lookAlong(goal, c.look)
				root.AssemblyLinearVelocity = Vector3.zero
				if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Landed) end
			end
		end)
	end
	Kit.floor(c.at, "rbxassetid://__SEALWIND__", p.radius * 2.6, p.radius * 1.9, p.time, p.time + 0.5, WHITE, { bright = 1.4, spin = 0.8, close = 0.3 }) -- everybody sees where it comes down
	Kit.sound(c.root, "Whoosh", 1, 0.8)
	task.delay(p.time, function()
		local at = c.at
		gust(at, p.radius * 1.25)
		Kit.crack(at, p.radius * 1.9, 1.5, MAIN)
		Kit.star(at + up(1.5), 14, 0.22, AIR)
		Kit.debris(at, 7, 1.1, 38, 1, rgb(140, 150, 146))
		Kit.burst(Kit.spot(at + up(6), 0.2, 1.3), 1, Kit.with(SPIN, { Color = colors(MAIN), Lifetime = range(0.9), Size = seq(8, 16, 20), Transparency = seq(0.35, 0.4, 1), Brightness = 1.7, LightEmission = 0.5 }))
		for i = 1, 8 do flying(CFrame.lookAlong(at + up(1.4), around(i / 8 * TAU, 1)) * C(0, 0, -3), 6.5, p.radius, 0.24, 0) end
		Kit.shake(at, 2.2, 0.4)
		Kit.sound(at, "Thunder", 0.7, 0.9)
	end)
end

-- A shot of pressed air.
function Wind.cast.five(c)
	local p = c.p
	local from = CFrame.lookAlong(c.from.Position + up(0.4), c.look) * C(0, 0, -3)
	Kit.star(from.Position, 10, 0.2, AIR)
	local ball = Kit.sphere(from.Position, 4, PALE, 0.35, p.time + 0.1)
	Kit.emitter(ball, { Texture = ID.Glow, Color = AIR, Rate = 90, Lifetime = range(0.15, 0.3), Speed = range(2, 12), SpreadAngle = Vector2.new(180, 180), Size = seq(1.6, 0), Brightness = 3, LightEmission = 0.9 })
	local runners = {}
	for i = 1, 4 do
		runners[i] = Kit.spot(from, 0.2, p.time + 0.6)
		Kit.streak(runners[i], 0.8, 0.3, FRESH, MAIN)
	end
	for i = 1, 9 do -- the tube of rings it leaves behind
		task.delay((i - 1) / 9 * p.time, function()
			local cf = from * C(0, 0, -p.length * (i - 0.5) / 9) * A(math.pi / 2, 0, 0)
			local hoop = Kit.hoop(0.7, if i % 2 == 0 then WHITE else MAIN, 2.4)
			Kit.during(0.62, function(t) hoop(cf, 3 + (10 + i * 0.8) * (1 - (1 - t) ^ 3), 0.1 + 0.9 * smooth(0.3, 1, t)) end, function() end)
		end)
	end
	Kit.path(from, p.length, 8, p.time, function(_, floor) Kit.mist(floor + up(0.8), 3, 5, 13, 0.8, SOFT, { SpreadAngle = Vector2.new(180, 30) }) end)
	Kit.during(p.time, function(t)
		local cf = from * C(0, 0, -p.length * t)
		ball.CFrame, ball.Size = cf, Vector3.new(5, 5, 8.5)
		for i, part in runners do part.CFrame = cf * A(0, 0, t * 26 + i / 4 * TAU) * C(3, 0, 1) end
	end, function()
		local at = from * Vector3.new(0, 0, -p.length)
		ball:Destroy()
		Kit.star(at, 15, 0.2, AIR)
		Kit.mist(at, 10, 5, 22, 0.6, SOFT)
		Kit.sparks(at, 24, 46, 1, 0.5, AIR)
	end)
	gust(Kit.ground(c.from.Position), 9)
	Kit.shake(c.from.Position, 1.7, 0.35)
	Kit.sound(c.root, "Thunder", 0.8, 1.7)
	Kit.sound(c.root, "Whoosh", 1, 0.6)
end

-- The typhoon.
function Wind.cast.ult(c)
	local p, at, R, S = c.p, c.at, c.p.radius, Blocks.STYLES.wind
	local life, HIGH = p.time, 62
	Blocks.dusk(at, S, life + 0.3)
	Kit.film(c, { { 0, 18, 50, 4, 19, 84 }, { 2.2, 58, 54, 5, 24, 86 }, { 4.4, 104, 56, 7, 21, 84 }, { 5.2, 118, 62, 11, 16, 80 } })
	Kit.floor(at, ID.Swirl, 6, R * 2.9, 0.6, life + 0.4, MAIN, { bright = 1.5, spin = 1.4, close = 0.4, clear = 0.15 })
	Kit.floor(at, ID.Swirl, 6, R * 1.9, 0.6, life + 0.4, PALE, { bright = 1.4, spin = 2.2, close = 0.4, high = 0.24, clear = 0.2 })
	Kit.crack(at, R * 2.2, life + 0.8, DEEP)
	local body = Kit.spot(at + up(HIGH * 0.46), 0.2, life + 1.4)
	for i, layer in { { MAIN, 1, 0.25, -1.5 }, { PALE, 0.74, 0.45, 0 }, { DEEP, 1.2, 0.55, -3 } } do -- the funnel: three films, one inside the other
		Kit.emitter(body, Kit.with(SPIN, {
			Color = colors(layer[1] :: Color3), Rate = 3.2, Lifetime = range(0.75), FlipbookFramerate = range(24 + i * 5), Size = seq(HIGH * (layer[2] :: number)), Transparency = seq(1, layer[3] :: number, layer[3] :: number, 1),
			Brightness = 1.6, LightEmission = 0.4, ZOffset = layer[4],
		}))
	end
	local ground = Kit.spot(at + up(1.2), Vector3.new(R * 1.7, 1, R * 1.7), life + 1.6)
	Kit.emitter(ground, Kit.with(Kit.BOOK, { Texture = ID.Smoke, Color = DUST, LightEmission = 0.05, LightInfluence = 0.3, Rate = 34, Lifetime = range(0.7, 1.2), Speed = range(6, 14), SpreadAngle = Vector2.new(180, 25), Rotation = range(0, 360), RotSpeed = range(90, 200), Size = seq(4, 8), Transparency = seq(0.7, 0.45, 1) }))
	local top = Kit.spot(at + up(HIGH), Vector3.new(R * 2, 3, R * 2), life + 2)
	Kit.emitter(top, Kit.with(Kit.BOOK, { Texture = ID.Smoke, FlipbookMode = Enum.ParticleFlipbookMode.PingPong, Color = colors(rgb(120, 170, 160), rgb(38, 66, 66)), LightEmission = 0.05, Rate = 26, Lifetime = range(1, 1.6), Speed = range(2, 6), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(60, 120), Size = seq(6, 12), Transparency = seq(1, 0.25, 1) }))
	local function funnel(k: number, s: number): number return (4 + (R * 0.95 - 4) * k ^ 1.4) * smooth(0, 0.6, s) end
	lines(18, life, 0.9, 6, function(k, s) return at, funnel(k, s), 1 + k * HIGH * 0.92 end)
	local rubble = {} -- pieces of the floor fly round
	local rim = Kit.rim(life + 0.8, MAIN, PALE, 0.7)
	for i = 1, math.floor(18 * math.min(FX.quality, 1.2)) do
		local size = rng:NextNumber(1, 3.8)
		rubble[i] = { part = rim(FX.rock(C(at), Vector3.new(size, size * 0.8, size), rgb(150, 168, 160), life + 0.8)), k = rng:NextNumber(0.06, 0.95), turn = rng:NextNumber(0, TAU), speed = rng:NextNumber(5, 8) }
	end
	local bands = {} -- ribbons of air climb round the funnel, so that it is a body and not a picture
	for i = 1, if FX.quality < 0.6 then 2 else 5 do
		bands[i] = Kit.rope(12, at, { texture = ID.Stream, width = function(k) return 0.8 + 4.4 * k end, along = if i % 2 == 0 then { WHITE, PALE, MAIN } else { PALE, MAIN, DEEP }, fade = function(k) return 0.15 + 0.85 * k ^ 3 end, life = life + 0.4, repeats = 1, speed = 2.4, glow = 0.5, bright = 1.5, lean = true })
	end
	for i = 1, 2 do -- the whole sky turns above it
		local disc, images = Kit.picture(ID.Swirl, if i == 1 then 0.9 else 1.2, life + 0.5)
		for _, image in images do image.ImageColor3 = if i == 1 then rgb(38, 74, 72) else rgb(110, 190, 165) end
		Kit.during(life + 0.4, function(t)
			local s = t * (life + 0.4)
			local on = smooth(0, 0.9, s) * (1 - smooth(life - 0.1, life + 0.4, s))
			local wide = R * (if i == 1 then 9 else 5.4) * (0.4 + 0.6 * on)
			disc.CFrame, disc.Size = C(at + up(HIGH * (if i == 1 then 1.12 else 1))) * A(math.pi / 2, 0, 0) * A(0, 0, s * (if i == 1 then 0.9 else 1.7)), Vector3.new(wide, wide, 0.05)
			for _, image in images do image.ImageTransparency = 1 - (if i == 1 then 0.85 else 0.45) * on end
		end, function() disc:Destroy() end)
	end
	for i = 1, 11 do -- lightning runs down the funnel
		task.delay(0.5 + i * (life - 0.7) / 11, function()
			local a, k = rng:NextNumber(0, TAU), rng:NextNumber(0.35, 0.95)
			local low = math.max(k - rng:NextNumber(0.3, 0.6), 0.04)
			Kit.bolt(at + around(a, funnel(k, 9), k * HIGH * 0.92), at + around(a + rng:NextNumber(0.5, 1.4), funnel(low, 9) + 1, low * HIGH * 0.92), 3.2, WHITE, MAIN, 0.26)
			Kit.light(at + up(HIGH * 0.4), PALE, 60, 7, 0.22)
		end)
	end
	Kit.during(life, function(t)
		local s = t * life
		body.CFrame = C(at + up(HIGH * 0.46) + around(s * 1.7, 1.3)) -- it staggers
		local whole = smooth(0, 0.6, s) * (1 - smooth(life - 0.3, life, s))
		for i, band in bands do
			local points = {}
			for j = 0, 12 do
				local k = j / 12
				points[j + 1] = at + around(i / #bands * TAU + s * 6.2 - k * 4.6, funnel(k, s) * 1.03, 0.8 + k * HIGH * 0.9) + around(s * 1.7, 2.6 * k)
			end
			band.set(points, whole)
		end
		for _, r in rubble do
			local k = math.min(r.k, s * 0.5)
			r.part.CFrame = C(at + around(r.turn + s * r.speed, funnel(k, s) + 1.6, 1 + k * HIGH * 0.85)) * A(s * r.speed, s * 3, 0)
		end
	end, function()
		for i, r in rubble do
			local out = (r.part.Position - at) * Kit.FLAT
			out = if out.Magnitude > 0.1 then out.Unit else around(i, 1)
			Kit.tween(r.part, 0.7, { CFrame = r.part.CFrame * A(4, 3, 0) + out * 34 - up(4), Size = r.part.Size * 0.2 })
		end
		for _, part in { body, ground, top } do
			for _, e in part:GetChildren() do (e :: any).Enabled = false end
		end
	end)
	for i = 0, 8 do
		task.delay(i * life / 9, function()
			Kit.shake(at, 1 + 0.12 * i, 0.5)
			Kit.sound(at, "Whoosh", 1, 0.32 + (i % 3) * 0.06)
		end)
	end
	task.delay(life, function()
		Kit.star(at + up(10), 40, 0.26, AIR)
		Kit.mist(at + up(9), 20, 12, 44, 0.9, SOFT)
		Kit.glow(at + up(9), 12, 34, 0.35, SOFT)
		for i = 0, 3 do
			local cf = C(at + up(2 + i * 9)) * A(0.1 * i, 0, 0)
			local hoop = Kit.hoop(0.85, if i % 2 == 0 then WHITE else MAIN, 2.4)
			Kit.during(0.75, function(t) hoop(cf, 8 + (R * 3.8 - i * 9) * (1 - (1 - t) ^ 3), 0.05 + 0.95 * smooth(0.35, 1, t)) end, function() end)
		end
		for i = 1, 12 do flying(CFrame.lookAlong(at + up(2 + (i % 3) * 2), around(i / 12 * TAU, 1)) * C(0, 0, -5), 13, 34, 0.36, (i % 3 - 1) * 0.6) end
		gust(at, R * 1.3)
		Blocks.embers(at + up(4), S, 44, 84, 1.3)
		Kit.shake(at, 4, 0.8)
		Kit.sound(at, "Thunder", 1, 0.8)
	end)
end

return Wind
