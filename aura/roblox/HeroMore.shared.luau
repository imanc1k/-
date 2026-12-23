-- Two more powers for each of the first three heroes: fire doubles and the dragon he steers, decay ray and leap through space.
-- Client-side visuals only, called by HeroFX like the newer heroes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Clones = require(ReplicatedStorage:WaitForChild("CloneFX")) :: any
local Ride = require(ReplicatedStorage:WaitForChild("RideFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any
local FX, ID = Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local More = { dragon = { cast = {}, cue = {} }, atom = { cast = {}, cue = {} } }

-- Fire ------------------------------------------------------------------------------------------------------
More.dragon.cast.four = Clones.cast -- two burning doubles step out of him
function More.dragon.cue.four(c, what: string, data: any) Clones[what](c, data) end

More.dragon.cast.five, More.dragon.cue.five = Ride.cast, Ride.cue -- the dragon the player steers

-- Atom ----------------------------------------------------------------------------------------------------------
local LILAC, VIOLET, INK = rgb(240, 200, 255), rgb(190, 70, 255), rgb(85, 25, 225)
local PLASMA, DECAY = colors(WHITE, LILAC, VIOLET), colors(LILAC, VIOLET, INK)

-- Three electrons circle round the hero, their thin rays meet in front of him and become the ray of decay, wound round by two threads and crossed by rings; it follows the look.
function More.atom.cast.four(c)
	local p, time = c.p, c.p.time
	local limbs = Kit.limbs(c.character)
	local life = time + 0.35
	local holder, tip, beams = Kit.ray(c.from.Position, c.from.Position + c.look * p.length, 5.6, VIOLET, life, { keep = true, length = 14, speed = 7 })
	local orb, shell = Kit.sphere(c.from.Position, 1.7, WHITE, 0, life), Kit.sphere(c.from.Position, 2.8, VIOLET, 0.5, life)
	local hoops = {}
	for i = 1, 5 do hoops[i] = Kit.mesh("Torus", C(0, -500, 0), 0.1, life, Kit.neon(if i % 2 == 0 then LILAC else VIOLET, 0.15)) end
	local ring1, ring2 = Kit.mesh("Torus", C(0, -500, 0), 0.1, life, Kit.neon(LILAC)), Kit.mesh("Torus", C(0, -500, 0), 0.1, life, Kit.neon(INK))
	local electrons = {}
	for i = 1, 3 do
		local from, goal, thin = Kit.ray(c.from.Position, c.from.Position + c.look * 9, 1.5, if i == 2 then LILAC else VIOLET, life, { keep = true, length = 8, speed = 9 })
		local ball = Kit.sphere(c.from.Position, 0.05, WHITE, 0, life)
		Kit.streak(ball, 0.8, 0.22, LILAC, INK)
		electrons[i] = { from = from, goal = goal, beams = thin, ball = ball, haze = Kit.sphere(c.from.Position, 0.05, VIOLET, 0.5, life) }
	end
	local COUNT = 12
	local threads = {}
	if FX.quality >= 0.6 then
		for i = 1, 2 do threads[i] = Kit.rope(COUNT, c.from.Position, { texture = ID.Stream, width = 0.9, color = if i == 1 then PLASMA else DECAY, life = life, glow = 1, lit = 0, bright = 3, speed = 5 }) end
	end
	local wide = {}
	for i, beam in beams do wide[i] = beam.Width0 end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Kit.people()
	local mark, now, hit = 0, 0, c.from.Position + c.look * p.length
	Kit.during(time + 0.2, function(_, dt)
		now += dt
		if not c.root.Parent then return end
		local look = (c.root.CFrame.LookVector * Kit.FLAT).Unit
		local a = Kit.palm(limbs.right) + look * 1.5
		local wall = workspace:Raycast(a, look * p.length, params)
		hit = if wall then wall.Position else a + look * p.length
		local reach = (hit - a).Magnitude * smooth(0, 0.12, now)
		local b = a + look * reach
		local power = smooth(0, 0.1, now) * (1 - smooth(time, time + 0.2, now)) * (1 + 0.12 * math.sin(now * 47))
		holder.CFrame = C(a)
		tip.WorldPosition = b
		for i, beam in beams do beam.Width0, beam.Width1 = wide[i] * power * 0.7, wide[i] * power * 1.3 end
		local across = look:Cross(up(1)).Unit
		local meet = a + look * math.min(8, reach)
		for i, e in electrons do -- wide apart, so the rays pass the hero on all sides
			local angle = i / 3 * TAU + now * 3.4
			local q = c.root.Position + look * 1.2 + up(1.9) + (across * math.cos(angle) * 5.4 + up(3.9 * math.sin(angle))) * smooth(0, 0.22, now)
			e.from.CFrame, e.ball.CFrame, e.haze.CFrame = C(q), C(q), C(q)
			e.goal.WorldPosition = meet
			e.ball.Size, e.haze.Size = Vector3.one * (0.95 * power + 0.02), Vector3.one * (1.8 * power + 0.02)
			for n, beam in e.beams do beam.Width0, beam.Width1 = 1.5 * ({ 1.7, 1.1, 0.38 })[n] * power * 0.6, 1.5 * ({ 1.7, 1.1, 0.38 })[n] * power * 1.2 end
		end
		orb.CFrame, orb.Size = C(a), Vector3.one * 1.7 * math.max(power, 0.02)
		shell.CFrame, shell.Size = C(a), Vector3.one * 2.8 * math.max(power, 0.02)
		Kit.put(ring1, C(a) * A(now * 9, now * 4, 0), 4 * power + 0.05)
		Kit.put(ring2, C(a) * A(0, now * -7, now * 8), 4.8 * power + 0.05)
		for i, hoop in hoops do -- rings run along the ray and grow
			local k = (now * 1.9 + i / #hoops) % 1
			Kit.put(hoop, Kit.upright(a + look * reach * k, look, up(1)), (2.6 + 4.6 * k) * power + 0.05)
			hoop.Transparency = 0.15 + 0.85 * smooth(0.7, 1, k)
		end
		for i, thread in threads do
			local points = {}
			local side = look:Cross(up(1)).Unit
			for n = 0, COUNT do
				local k = n / COUNT
				local angle = k * 13 - now * 15 + i * math.pi
				points[n + 1] = a + look * reach * k + (side * math.cos(angle) + up(math.sin(angle))) * (0.6 + 1.9 * k)
			end
			thread.set(points, power)
		end
		if now > mark and now < time then
			mark = now + 0.1
			Kit.sparks(b, 7, 34, 0.9, 0.45, PLASMA)
			Kit.glow(b, 5, 9, 0.2, DECAY)
			Kit.arcs(a + look * reach * rng:NextNumber(), 1, 5, 0.22, DECAY)
			local floor = Kit.ground(a + look * reach * rng:NextNumber(0.15, 1))
			Kit.floor(floor, ID.Crack, 2, 8, 0.1, 0.9, VIOLET, { bright = 2 })
			Kit.shake(a, 0.6, 0.15)
		end
	end, function()
		for _, part in { orb, shell, ring1, ring2 } do part:Destroy() end
		for _, e in electrons do
			e.ball.Transparency = 1
			e.haze:Destroy()
			e.from:Destroy()
		end
		for _, hoop in hoops do hoop:Destroy() end
		for _, thread in threads do thread.fade(0.1) end
	end)
	Kit.light(holder, VIOLET, 34, 6, time + 0.2)
	task.delay(time, function() -- the last hit
		if not c.root.Parent then return end
		local at = Kit.ground(hit - (hit - c.root.Position).Unit * 2)
		Atom.blast(at, 1.7)
		Kit.shake(at, 1.8, 0.4)
	end)
	Kit.sound(c.root, "Thunder", 0.8, 1.7)
	for i = 0, 3 do task.delay(i * 0.35, Kit.sound, c.root, "Whoosh", 0.7, 0.45 + i * 0.08) end
end

-- Space folds up here and unfolds there; where he was, it goes off.
function More.atom.cast.five(c)
	local from, to = c.from.Position, c.at + up(2.95)
	local way = (to - from) * Kit.FLAT
	local look = if way.Magnitude > 1 then way.Unit else c.look
	FX.afterimage(c.character, VIOLET)
	if c.own and c.root.Parent and not c.root.Anchored then c.root.CFrame, c.root.AssemblyLinearVelocity = CFrame.lookAlong(to, look), Vector3.zero end
	-- there: three rings swing open round him
	local hoops = {}
	for i = 1, 3 do hoops[i] = Kit.hoop(0.6, if i == 2 then LILAC else VIOLET, 2.6) end
	Kit.during(0.5, function(t)
		local open = 1 - (1 - t) ^ 3
		for i, hoop in hoops do
			hoop(C(to) * A(0, i * TAU / 3, 0) * A((1 - open) * 4 + 0.35 * i, 0, (1 - open) * 2), 1 + (6 + 3.5 * i) * open, smooth(0.45, 1, t))
		end
	end, function() end)
	Kit.star(to, 12, 0.24, PLASMA)
	Kit.glow(to, 4, 11, 0.35, DECAY)
	Kit.sparks(to, 26, 44, 1, 0.6, PLASMA)
	Kit.arcs(to, 5, 7, 0.4, DECAY)
	Kit.floor(Kit.ground(to), ID.Swirl, 3, 18, 0.3, 0.8, VIOLET, { bright = 2.2, spin = 1.4 })
	Kit.light(to, VIOLET, 30, 7, 0.45)
	task.delay(0.12, function()
		Kit.ring(to - up(2.4), 2, c.p.radius * 1.7, 0.35, LILAC, INK)
		Kit.shake(to, 1.3, 0.3)
	end)
	-- the way between
	Kit.ray(from, to, 1.8, VIOLET, 0.35)
	for i = 1, 3 do
		local runner = Kit.spot(from, 0.2, 0.7)
		Kit.streak(runner, 0.6, 0.32, LILAC, INK)
		local phase = i * TAU / 3
		Kit.during(0.16, function(t)
			local frame = CFrame.lookAt(from:Lerp(to, t), to + look * 0.1)
			runner.CFrame = frame * C(around(phase + t * 9, 0) + Vector3.new(math.cos(phase + t * 9), math.sin(phase + t * 9), 0) * 2.4 * math.sin(t * math.pi))
		end, function() end)
	end
	-- here: everything is sucked into one point
	local ball, core = Kit.sphere(from, 12, INK, 0.7, 0.5), Kit.sphere(from, 0.5, WHITE, 0, 0.5)
	Kit.burst(Kit.spot(from, 15, 0.8), 34, {
		Texture = ID.Glow, Color = DECAY, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.8), Lifetime = range(0.3), Speed = range(22, 26), Size = seq(1, 0.3), Transparency = seq(0.3, 0), Brightness = 4, LightEmission = 1,
	})
	Kit.during(0.34, function(t)
		ball.Size = Vector3.one * (12 - 11.4 * t * t)
		ball.Transparency = 0.7 - 0.6 * t
		core.Size = Vector3.one * (0.5 + 1.6 * t)
	end, function()
		ball:Destroy()
		core:Destroy()
		Atom.blast(Kit.ground(from), 2)
		Kit.star(from, 15, 0.25, PLASMA)
		Kit.shake(from, 2, 0.4)
	end)
	Kit.sound(from, "Whoosh", 1, 0.5)
	Kit.sound(to, "Whoosh", 0.9, 1.5)
end

return More
