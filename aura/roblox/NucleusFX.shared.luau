-- The powers of the atom hero on the screen: the chain reaction, the black hole, the accelerator, the quantum copies. The decay is in DecayFX, the glass cube in AtomUlt.
-- What they do to people is decided by HeroAtom after the same times. Shapes: src/atom_meshes.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Heroes, Ult, Aura, Spark, Decay = module("HeroKit"), module("HeroData"), module("AtomUlt"), module("AtomAura"), module("AtomSpark"), module("DecayFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, PINK, VIOLET, INK = Color3.new(1, 1, 1), rgb(246, 214, 255), rgb(225, 85, 255), rgb(120, 40, 250), rgb(34, 6, 84)
local GOLD, FIRE = rgb(255, 232, 190), rgb(255, 140, 70)
local PLASMA, DECAY = colors(WHITE, PALE, PINK), colors(PALE, PINK, VIOLET)
local FLAT = Kit.FLAT
local atom, boom, gather = Spark.atom, Spark.boom, Spark.gather
local Nucleus = { cast = { rain = Decay.cast }, cue = {} }

local function chestOf(model: Model?): BasePart? return Kit.rootOf(model) end

-- Before the release ---------------------------------------------------------------------------------------------------------
local rings: { [Model]: any } = {}
local RING = 4.1 -- scale of the accelerator: he stands in the middle of it
local function spinUp(character: Model, root: BasePart, time: number)
	local p = Heroes.list.atom.powers.four
	local limbs = Kit.limbs(character)
	local life = time + p.time + 0.5
	local ring = Kit.mesh("AtomRing", root.CFrame, 0.2, life + 0.2)
	local inner = Kit.hoop(life, PINK, 2.4)
	local runners = {}
	for i = 1, if FX.quality >= 0.6 then 6 else 3 do
		local ball = Kit.sphere(root.Position, 0.3, WHITE, 0, life)
		Kit.streak(ball, 0.7, 0.2, if i % 2 == 0 then PINK else PALE, VIOLET)
		runners[i] = ball
	end
	local ball, shell = Kit.sphere(root.Position, 0.2, WHITE, 0, time + 0.1), Kit.sphere(root.Position, 0.3, PINK, 0.55, time + 0.1)
	local lamp = Kit.spot(root.Position, 0.2, life)
	local light = Kit.light(lamp, PINK, 24, 1, 1000)
	local s = { fired = false }
	rings[character] = s
	Kit.sound(root, "AtomCharge", 1, 1.35 / time)
	local angle, turn, born = 0, 0, os.clock()
	Kit.during(life, function(_, dt)
		if not root.Parent then return end
		local age = os.clock() - born
		local k = math.clamp(age / time, 0, 1)
		local out = smooth(life - 0.35, life, age)
		if age > time + 0.5 and not s.fired then out = 1 end -- never let go
		angle += dt * (1 + 13 * k * k) * (1 - out)
		turn += dt * (4 + 26 * k * k)
		local open = 1 - (1 - math.min(age / 0.3, 1)) ^ 3
		local kick = if s.fired then 0.12 * math.sin(age * 60) else 0
		local seat = CFrame.lookAlong(root.Position, root.CFrame.LookVector * FLAT) * C(0, 0.9, 1.9 + 0.5 * open + kick)
		local scale = RING * open * (1 - out) * (1 + 0.05 * k * math.sin(age * 40))
		Kit.put(ring, seat * A(0, 0, angle), math.max(scale, 0.02))
		inner(seat * A(math.pi / 2, 0, 0), 1.9 * scale, 0.85 - 0.4 * k + out)
		for i, r in runners do
			local a = turn * (if i % 2 == 0 then -1 else 1) + i * TAU / #runners
			r.CFrame = seat * C(math.cos(a) * 0.68 * scale, math.sin(a) * 0.68 * scale, -0.1 - 0.5 * k)
			r.Transparency = if out > 0.5 then 1 else 0
		end
		lamp.CFrame = seat
		light.Brightness = (0.3 + 1.1 * k) * (1 - out)
		local hands = (Kit.palm(limbs.right) + Kit.palm(limbs.left)) / 2
		ball.CFrame, shell.CFrame = C(hands), C(hands)
		ball.Size, shell.Size = Vector3.one * (0.3 + 1 * k), Vector3.one * (0.5 + (1.6 + 0.3 * math.sin(age * 50)) * k)
	end, function()
		if rings[character] == s then rings[character] = nil end
	end)
	for i = 0, 3 do task.delay(time * i / 4.5, gather, lamp, 9 + i * 2, time * 0.3, 14) end
end

function Nucleus.charge(character: Model, root: BasePart, slot: string, time: number)
	local limbs = Kit.limbs(character)
	if slot == "ult" then
		Ult.charge(character, root, time)
		if character == game:GetService("Players").LocalPlayer.Character then FX.widen(14, time + 0.5) end -- the cube hangs high: show more of the sky
	elseif slot == "four" then
		spinUp(character, root, time)
	elseif slot == "wave" then
		local a = atom(time + 0.05, 3, 0.16)
		Kit.sound(root, "AtomBlink", 0.5, 1.3)
		Kit.during(time, function(t)
			a.place(C(Kit.palm(limbs.right) + up(0.7)), 1.7 * smooth(0, 0.7, t), 2.6 - 1.2 * t, t * 14)
		end, a.gone)
	elseif slot == "skill" then
		local ball = Kit.sphere(root.Position, 0.2, Color3.new(), 0, time + 0.05)
		local hoop = Kit.hoop(time + 0.05, FIRE, 3)
		gather(limbs.right, 8, time * 0.8, 20)
		Kit.during(time, function(t)
			local at = (Kit.palm(limbs.right) + Kit.palm(limbs.left)) / 2 + root.CFrame.LookVector * 0.6
			ball.CFrame, ball.Size = C(at), Vector3.one * 1.3 * t
			hoop(CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * A(math.pi / 2, 0, 0), 2.6 * t, 0)
		end, function() end)
	elseif slot == "five" then
		gather(root, 9, time, 26)
	else
		gather(limbs.right, 6, time, 14)
	end
end

-- The chain reaction ---------------------------------------------------------------------------------------------------------------
local function fly(c: any, shots: { any }, time: number, generation: number)
	for i, s in shots do
		local body = chestOf(s.target)
		local a = atom(time + 0.05, if generation == 1 then 4 else 3, 0.2)
		local size = 2.1 + 0.55 * generation
		local flat = (s.to - s.from) * FLAT
		local side = if flat.Magnitude > 1 then flat.Unit:Cross(up(1)) else around(i * math.pi + generation, 1)
		local bend = side * (if i % 2 == 0 then 1 else -1) * (if generation == 1 then 1.5 elseif flat.Magnitude > 2 then flat.Magnitude * 0.3 else 13) + up(if generation == 1 then 1 else 5)
		local tail = Kit.spot(s.from, 0.2, time + 0.6)
		Kit.streak(tail, 1.5 + 0.3 * generation, 0.24, PINK, VIOLET)
		Kit.light(tail, PINK, 16, 3, time + 0.2)
		Kit.during(time, function(t)
			local to = if body and body.Parent then body.Position else s.to
			local k = 1 - t
			local at = s.from * k * k + ((s.from + to) / 2 + bend) * 2 * k * t + to * t * t
			tail.CFrame = C(at)
			a.place(C(at), size, size * 0.95, t * 16)
		end, function()
			a.gone()
			local at = if body and body.Parent then body.Position else s.to
			boom(at, 1.2 + 0.6 * generation, generation > 1 or #shots == 1)
			if i == 1 then
				Kit.sound(at, "AtomZap", 0.9, 1.25 - 0.2 * generation)
				if generation == c.p.generations then Kit.sound(at, "AtomBoom", 0.7, 1.5) end
				Kit.shake(at, 0.5 + 0.6 * generation, 0.3)
			end
		end)
	end
end
function Nucleus.cast.wave(c: any)
	fly(c, c.data.shots, c.data.time, 1)
	Kit.star(c.data.shots[1].from, 5, 0.18, PLASMA)
	Kit.sound(c.root, "Whoosh", 0.8, 1.2)
end
function Nucleus.cue.wave(c: any, _: string, shots: { any }, time: number, generation: number) fly(c, shots, time, generation) end

-- The black hole ---------------------------------------------------------------------------------------------------------------------
function Nucleus.cast.skill(c: any)
	local p, middle = c.p, c.at
	local ground = middle - up(p.high)
	local strong = FX.quality >= 0.6
	local life = p.time + 0.25
	local BALL = 8.5
	local ball = Kit.sphere(middle, 0.2, Color3.new(), 0, life)
	local edge, halo = Kit.hoop(life, GOLD, 4), Kit.hoop(life, FIRE, 2.4) -- light that is bent round it: always turned to the eye
	local discs = {}
	for i, d in { { ID.Swirl, FIRE, 3.3, 2.6, 0.15 }, { ID.Swirl, GOLD, 2.55, 4.4, 0 }, { ID.Ring, GOLD, 2.2, 1, 0 }, { ID.Swirl, VIOLET, 4.3, 1.5, 0.35 } } do
		if i == 4 and not strong then break end
		local part, images = Kit.picture(d[1], 3, life)
		for _, image in images do image.ImageColor3 = d[2] end
		table.insert(discs, { part = part, images = images, wide = d[3], speed = d[4], clear = d[5] })
	end
	local tilt = A(0.32, 0, 0.2)
	local stones = {}
	for i = 1, math.ceil(18 * FX.quality) do
		local far, size = rng:NextNumber(6, p.radius), rng:NextNumber(0.5, 1.6)
		local from = Kit.ground(ground + around(i * 2.4, far)) 
		table.insert(stones, { part = FX.rock(C(from), V(size, size * 0.7, size * 0.9), rgb(74, 62, 92), life), from = from, far = far, angle = i * 2.4, late = rng:NextNumber(0, 0.45), high = rng:NextNumber(-0.8, 0.8), size = size })
	end
	local pull = Kit.emitter(Kit.spot(middle, p.radius * 1.5, life + 0.6), {
		Texture = ID.Glow, Color = colors(VIOLET, PINK, GOLD), Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(2.2), Rate = 60 * FX.quality, Lifetime = range(0.5), Speed = range(18, 24), Size = seq(0.9, 0.2), Transparency = seq(0.8, 0.1), Brightness = 3, LightEmission = 1,
	})
	Kit.crack(ground, p.radius * 1.5, p.time + 1.4, VIOLET)
	Kit.floor(ground, ID.Swirl, p.radius * 0.8, p.radius * 2, 0.5, p.time, VIOLET, { bright = 1.4, spin = 0.9 })
	local lamp = Kit.spot(middle, 0.2, life)
	Kit.light(lamp, FIRE, 34, 3, 1000)
	Kit.sound(lamp, "AtomDrone", 1, 3.4 / (p.time + 0.6))
	Kit.sound(lamp, "Whoosh", 1, 0.4)
	Kit.shake(middle, 1, p.time)
	Kit.during(p.time, function(t)
		local age = t * p.time
		local open = smooth(0, p.open, age)
		local fall = 1 - smooth(p.time - 0.22, p.time, age) -- it falls in on itself
		local size = BALL * open * (1 + 0.03 * math.sin(age * 23)) * fall
		local shown = open * (0.25 + 0.75 * fall) * BALL
		ball.CFrame, ball.Size = C(middle), Vector3.one * math.max(size, 0.05)
		local eye = workspace.CurrentCamera.CFrame.Position
		local face = CFrame.lookAt(middle, eye) * A(math.pi / 2, 0, 0)
		edge(face, math.max(size * 1.34, 0.1), 0)
		halo(face, math.max(size * 1.62, 0.1), 0.35 + 0.1 * math.sin(age * 17))
		for _, d in discs do
			d.part.CFrame = C(middle) * tilt * A(0, -age * d.speed * (1 + t), 0) * A(math.pi / 2, 0, 0)
			d.part.Size = V(d.wide * shown, d.wide * shown, 0.05)
			for _, image in d.images do image.ImageTransparency = d.clear end
		end
		for _, s in stones do
			local k = math.clamp((t - s.late) / (0.97 - s.late), 0, 1)
			local far = s.far * (1 - k ^ 1.5) + 2 * k
			local at = middle + around(s.angle + 9 * k ^ 1.7, far, s.high * far * 0.3)
			local lift = smooth(0, 0.35, k)
			s.part.CFrame = C(s.from:Lerp(at, lift)) * A(k * 14, k * 9 + s.angle, 0)
			s.part.Size = V(s.size, s.size * 0.7, s.size * 0.9) * (1 - 0.8 * smooth(0.75, 1, k))
			if k >= 1 then s.part.Transparency = 1 end
		end
	end, function()
		pull.Enabled = false
		edge(C(0, -500, 0), 1, 1)
		halo(C(0, -500, 0), 1, 1)
		ball.Transparency = 1
		for _, d in discs do for _, image in d.images do image.ImageTransparency = 1 end end
		for _, s in stones do s.part.Transparency = 1 end
		boom(middle, 3, true)
		Kit.ring(ground + up(0.5), 3, p.radius * 2.4, 0.55, GOLD, VIOLET)
		Kit.debris(ground + up(1), 9, 1.4, 48, 1.1, rgb(74, 62, 92))
		Kit.smoke(ground + up(2), math.ceil(7 * FX.quality), 9, 26, 1.1, colors(PINK, VIOLET, INK))
		Kit.sound(middle, "AtomBoom", 1, 0.95)
		Kit.shake(middle, 2.8, 0.55)
	end)
end

-- The accelerator ------------------------------------------------------------------------------------------------------------------------
function Nucleus.cast.four(c: any)
	local p, root = c.p, c.root
	local limbs = Kit.limbs(c.character)
	local s = rings[c.character]
	if s then s.fired = true end
	local strong = FX.quality >= 0.6
	local life = p.time + 0.25
	local people = RaycastParams.new()
	people.FilterDescendantsInstances = Kit.people()
	local holder, tip, beams = Kit.ray(root.Position, root.Position + c.look * 10, 7.5, PINK, life, { keep = true, speed = 7, length = 22 })
	local wide = {}
	for i, b in beams do wide[i] = b.Width0 end
	local COUNT = if strong then 18 else 10
	local strands = {}
	for i = 1, if strong then 3 else 2 do
		strands[i] = Kit.rope(COUNT, root.Position, { texture = ID.Stream, width = function(k) return 0.5 + 0.7 * k end, color = colors(if i == 1 then PALE elseif i == 2 then PINK else VIOLET), life = life, glow = 1, bright = 3, speed = 3, lit = 0 })
	end
	local hoops = {}
	for i = 1, if strong then 6 else 3 do hoops[i] = Kit.hoop(life, if i % 2 == 0 then PALE else PINK, 3) end
	local muzzle, core = Kit.sphere(root.Position, 2.4, PINK, 0.45, life), Kit.sphere(root.Position, 1.6, WHITE, 0, life)
	local hit = Kit.spot(root.Position, 1.5, life + 0.8)
	Kit.light(hit, PINK, 30, 4, 1000)
	Kit.light(holder, PINK, 30, 4, 1000)
	local spray = {
		Kit.emitter(hit, { Texture = ID.Glow, Color = PLASMA, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.8), Rate = 90 * FX.quality, Lifetime = range(0.25, 0.6), Speed = range(20, 60), SpreadAngle = Vector2.new(180, 180), Drag = 2, Size = seq(1.1, 0), Brightness = 4, LightEmission = 1 }),
		Kit.emitter(hit, Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = DECAY, Rate = 22 * FX.quality, Lifetime = range(0.15, 0.3), Speed = range(0, 4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(5, 9), Brightness = 5, LightEmission = 1 })),
	}
	Kit.sound(root, "AtomBoom", 1, 1.3)
	for i = 0, 3 do task.delay(i * p.time / 4, Kit.sound, root, "AtomZap", 0.6, 0.6 + 0.08 * i) end
	if c.own then FX.punchFov(12, 0.5) end
	local born, scorched = os.clock(), 0
	Kit.during(life, function(_, dt)
		if not root.Parent then return end
		local age = os.clock() - born
		local look = root.CFrame.LookVector * FLAT
		look = if look.Magnitude > 0.01 then look.Unit else c.look
		local from = (Kit.palm(limbs.right) + Kit.palm(limbs.left)) / 2 + look * 0.8
		local wall = workspace:Raycast(from, look * p.length, people)
		local far = (if wall then wall.Distance else p.length) * smooth(0, 0.09, age)
		local to = from + look * math.max(far, 1)
		local strength = smooth(0, 0.07, age) * (1 - smooth(p.time, life, age)) * (1 + 0.09 * math.sin(age * 70))
		holder.CFrame, tip.WorldPosition = C(from), to
		for i, b in beams do b.Width0, b.Width1 = wide[i] * strength * 0.75, wide[i] * strength * 1.3 end
		local frame = CFrame.lookAlong(from, look)
		for i, strand in strands do
			local points = {}
			for n = 0, COUNT do
				local k = n / COUNT
				local a = k * far * 0.32 - age * 26 + i * TAU / #strands
				local r = (1.3 + 2.7 * math.min(k * 3, 1)) * strength
				points[n + 1] = (frame * C(math.cos(a) * r, math.sin(a) * r, -k * far)).Position
			end
			strand.set(points, math.max(strength, 0.01))
		end
		for i, hoop in hoops do
			local k = (age * 2.1 + i / #hoops) % 1
			hoop(frame * C(0, 0, -k * far) * A(math.pi / 2, 0, 0), (6 + 8 * k) * strength, 0.15 + 0.8 * k ^ 2)
		end
		muzzle.CFrame, core.CFrame, hit.CFrame = C(from), C(from), C(to)
		muzzle.Size, core.Size = Vector3.one * math.max(3 * strength, 0.05), Vector3.one * math.max(1.9 * strength, 0.05)
		scorched += dt
		if scorched > 0.11 and age < p.time then
			scorched = 0
			Kit.floor(Kit.ground(from:Lerp(to, rng:NextNumber(0.15, 1))), ID.Crack, 3, 11, 0.1, 1, PINK, { bright = 2 })
			Kit.shake(from, 1, 0.16)
			if strong then Kit.star(from, 6, 0.12, PLASMA) end
		end
	end, function() for _, e in spray do e.Enabled = false end end)
	task.delay(p.time, function() -- the last push
		if not root.Parent then return end
		boom(hit.Position - (hit.Position - root.Position).Unit * 1.5, 2.3, true)
		Kit.sound(hit, "AtomBoom", 0.9, 1.1)
		Kit.shake(hit.Position, 1.8, 0.4)
	end)
end

-- The quantum copies ---------------------------------------------------------------------------------------------------------------------
local function seen(character: Model, on: boolean)
	Aura.hide(character, not on)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then (d :: any).LocalTransparencyModifier = if on then 0 else 1 end
	end
end
local function double(character: Model, root: BasePart, color: Color3, life: number): (CFrame, number) -> () -- a body of light in the shape he has right now
	local parts = {}
	for _, part in character:GetChildren() do
		if not part:IsA("BasePart") or part.Name == "HumanoidRootPart" or part.Transparency > 0.9 then continue end
		local ghost = part:Clone()
		ghost:ClearAllChildren()
		ghost.Anchored, ghost.CanCollide, ghost.CanQuery, ghost.CanTouch, ghost.CastShadow = true, false, false, false, false
		ghost.Material, ghost.Color, ghost.LocalTransparencyModifier, ghost.Transparency = Enum.Material.Neon, color, 0, 1
		if ghost:IsA("MeshPart") then ghost.TextureID = "" end
		ghost.Name, ghost.Parent = "Afterimage", workspace
		module("Later"):AddItem(ghost, life)
		table.insert(parts, { ghost, root.CFrame:ToObjectSpace(part.CFrame) })
	end
	return function(cf, clear)
		for _, p in parts do p[1].CFrame, p[1].Transparency = cf * p[2], clear end
	end
end
function Nucleus.cast.five(c: any)
	local p, root, character = c.p, c.root, c.character
	local middle, behind, look, total = c.at, c.data.behind, c.data.look, c.data.total
	local from = c.from.Position
	local copies = {}
	for i = 1, p.count do copies[i] = double(character, root, if i % 2 == 0 then PINK else rgb(170, 90, 255), total + 0.4) end
	-- he falls into atoms: they hang in the air for a moment and shoot off to the enemy
	seen(character, false)
	Kit.sparks(from, 34, 18, 0.7, 0.6, PLASMA, { box = V(2, 5, 1) })
	Kit.glow(from, 3, 8, 0.25, DECAY)
	Kit.ring(from - up(2.4), 1, 11, 0.35, PALE, VIOLET)
	Kit.sound(from, "AtomBlink", 1, 1)
	for i = 1, math.ceil(12 * FX.quality) do
		local ball = Kit.sphere(from + V(rng:NextNumber(-1, 1), rng:NextNumber(-2.5, 2.5), rng:NextNumber(-0.6, 0.6)), rng:NextNumber(0.25, 0.5), if i % 3 == 0 then WHITE else PINK, 0, 0.8)
		Kit.streak(ball, 0.3, 0.16, PALE, VIOLET)
		local a, bend = ball.Position, around(i * 2.4, 5, rng:NextNumber(0, 5))
		Kit.during(p.start + 0.02 * (i % 4), function(t)
			local k = t * t
			ball.CFrame = C(a:Lerp(middle, k) + bend * math.sin(k * math.pi))
		end, function() ball.Transparency = 1 end)
	end
	task.delay(p.start * 0.55, gather, middle, 13, p.start * 0.45, 20)
	-- five of him, from five sides
	for i = 1, p.count do
		local angle = (i - 1) * 2 * TAU / p.count + 0.4 -- a star
		local way = around(angle, 1, if i % 2 == 0 then -0.12 else 0.22).Unit
		local draw = copies[i]
		task.delay(p.start + (i - 1) * p.gap - 0.06, function()
			local target = chestOf(c.data.target)
			local at = if target then target.Position else middle
			local a, b = at - way * 11, at + way * 8
			local trail = Kit.spot(a, 0.2, 0.7)
			Kit.streak(trail, 3.4, 0.2, if i % 2 == 0 then PALE else PINK, VIOLET)
			Kit.star(a, 4, 0.14, DECAY)
			Kit.during(0.3, function(t)
				local k = if t < 0.4 then (t / 0.4) ^ 1.6 * 0.58 else 0.58 + 0.42 * (1 - (1 - (t - 0.4) / 0.6) ^ 2)
				local cf = CFrame.lookAt(a:Lerp(b, k), b + way)
				draw(cf * A(0, 0, (i % 3 - 1) * 0.5), 0.12 + 0.88 * smooth(0.55, 1, t))
				trail.CFrame = cf
			end, function() draw(C(0, -500, 0), 1) end)
			task.wait(0.11)
			Kit.sweep(CFrame.lookAt(at, at + way) * A(0, 0, i * 1.3), 9, -70, 70, 0.16, if i % 2 == 0 then PALE else PINK)
			Kit.star(at, 6 + i * 0.7, 0.16, PLASMA)
			Kit.sparks(at, 8, 34, 0.8, 0.35, PLASMA)
			Kit.sound(at, "AtomZap", 0.55, 1.05 + 0.14 * i) -- a rising scale
			Kit.shake(at, 0.7, 0.12)
		end)
	end
	-- he comes together behind the enemy, and it goes off
	task.delay(total - p.back, function()
		gather(behind, 10, p.back * 0.5, 34)
		Kit.sound(behind, "AtomBlink", 0.8, 1.5)
		task.wait(p.back * 0.5)
		boom(middle, 2.2, true)
		Kit.sound(middle, "AtomBoom", 0.9, 1.35)
		Kit.shake(middle, 1.8, 0.35)
		seen(character, true)
		FX.afterimage(character, PALE)
		Kit.glow(behind, 3, 9, 0.3, PLASMA)
		Kit.ring(behind - up(2.4), 1, 13, 0.35, PALE, VIOLET)
		Kit.arcs(behind, 4, 5, 0.35, DECAY)
	end)
end

return Nucleus
