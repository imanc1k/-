-- The poison hero on the screen: the veins that glow under his skin and the snake on his shoulders, the bite, the nest, the shed skin, the tail of a scorpion, the plague; also his plain blows.
-- What they do to people is decided by HeroVenom after the same times; the last drop is in BloomFX. Shapes: src/venom_meshes.py, pictures: src/venom_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Later = module("HeroKit"), module("CombatMoves"), module("Later")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, VIOLET, DEEP, INK, TOXIC = Color3.new(1, 1, 1), rgb(214, 184, 244), rgb(136, 72, 204), rgb(58, 24, 94), rgb(9, 5, 15), rgb(150, 232, 62)
local HAZE = colors(rgb(58, 34, 84), rgb(18, 10, 28))
local WORLD = Enum.ParticleOrientation.FacingCameraWorldUp
local ALONG = Enum.ParticleOrientation.VelocityParallel
local FLAT = Kit.FLAT
local HIDDEN = C(0, -500, 0)
local Venom = { cast = {}, cue = {} }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- What all of it is made of --------------------------------------------------------------------------------------------------------
-- A black mirror that lies on the floor.
function Venom.pool(at: Vector3, size: number, life: number, grow: number?): (Part, Decal)
	return Kit.floor(at, ID.Mirror, size * 0.25, size, grow or 0.35, life, WHITE, { bright = 1.25, high = 0.09 + rng:NextNumber(0, 0.05), style = Enum.EasingStyle.Quint, close = 0.5 })
end
local pool = Venom.pool
-- Drops of venom that are thrown up: heavy black ones, some that catch the violet light, a few green ones, haze. The body of a splash are the jets of `gush`.
function Venom.splash(at: Vector3, size: number, more: { [string]: any }?)
	local m = more or {}
	local box = Kit.spot(at + up(0.3), V(size * 0.3, 0.2, size * 0.3), 1.6)
	local count = (m.drops or size * 1.5) * FX.quality
	for i, tone in { colors(rgb(30, 16, 46), INK), colors(TOXIC), colors(rgb(206, 160, 255), VIOLET) } do
		FX.burst(box, math.ceil(count * (if i == 1 then 1.3 elseif i == 2 then 0.12 else 0.5)), {
			Texture = ID.Glow, Color = tone, LightEmission = if i == 1 then 0 else 0.8, LightInfluence = 0, Lifetime = range(0.45, 1), Speed = range(size * 1.6, size * 4), SpreadAngle = Vector2.new(38, 38), EmissionDirection = Enum.NormalId.Top,
			Acceleration = up(-66), Size = if i == 1 then seq(0.42, 0.34, 0.1) else seq(0.2, 0.16, 0.04), Brightness = if i == 1 then 1 else 2, Orientation = ALONG, Squash = seq(1.4),
		})
	end
	Kit.mist(at + up(size * 0.25), math.ceil(3 * FX.quality), size * 0.9, size * 0.6, 1, HAZE, { LightEmission = 0, Transparency = seq(0.45, 0.7, 1) })
	if not m.dry then pool(at, size * 1.1, m.stay or 2) end
end
local splash = Venom.splash
-- A rope of thick venom.
function Venom.stream(count: number, at: Vector3, width: any, life: number, more: { [string]: any }?): any
	return Kit.rope(count, at, Kit.with({ texture = ID.Venom, width = width, life = life, repeats = 0.5, speed = 0.7, lit = 0, bright = 1.6 }, more))
end
local stream = Venom.stream
-- Jets of it that shoot out of one place to all sides, bend and fall back.
function Venom.gush(at: Vector3, wide: number, high: number, time: number)
	local many, JOINTS = if FX.quality < 0.6 then 4 else 7, 6
	local jets = {}
	for i = 1, many do
		local thick = high * rng:NextNumber(0.14, 0.24)
		jets[i] = { out = around(i / many * TAU + rng:NextNumber(-0.25, 0.25), wide * (if i == many then 0.15 else rng:NextNumber(0.55, 1.05))), high = high * (if i == many then 1.15 else rng:NextNumber(0.55, 1)), late = rng:NextNumber(0, 0.12),
			rope = stream(JOINTS, at, function(k) return thick * (1 - 0.78 * k) end, time + 0.2, { speed = 1.6 }) }
	end
	during(time, function(t)
		for _, jet in jets do
			local s = math.max(t * 1.55 - jet.late, 0.01)
			local points = {}
			for j = 0, JOINTS do
				local age = math.max(s - 0.55, 0) + (math.min(s, 1) - math.max(s - 0.55, 0)) * j / JOINTS
				points[j + 1] = at + jet.out * (0.1 + age) + up(jet.high * 4 * age * (1 - age))
			end
			jet.rope.set(points, smooth(0, 0.12, s) * (1 - smooth(0.62, 1.15, s)))
		end
	end, function() for _, jet in jets do jet.rope.holder:Destroy() end end)
end
local gush = Venom.gush
-- A viper. `size` of its head; set(points from the tail to the neck, open jaws in degrees, scale, look)
function Venom.viper(at: Vector3, size: number, life: number, count: number?, more: { [string]: any }?): any
	return Kit.serpent(at, Kit.with({
		head = "Viper", size = size, count = count or 10, life = life, texture = ID.Hide, color = colors(WHITE), repeats = 0.5, lit = 0, bright = 1.7,
		width = function(k: number): number return size * (0.08 + 0.4 * smooth(0, 0.5, k) - 0.1 * smooth(0.8, 1, k)) end,
	}, more))
end
local viper = Venom.viper
-- Vipers that climb round somebody from the floor to his chest and stay there. Gives back what ends it.
function Venom.coil(root: BasePart, count: number, size: number, time: number, begin: number?): () -> ()
	local over, JOINTS = false, 16
	for i = 1, if FX.quality < 0.6 then 1 else count do
		local snake = viper(root.Position, size * (1.08 - 0.12 * i), time + 0.3, JOINTS)
		local first, way = (begin or 0) + i / count * TAU, i % 2 * 2 - 1
		during(time, function(t)
			if not root.Parent then return end
			local age = t * time
			local climb = smooth(0, math.min(0.45, time * 0.5), age)
			local points = {}
			for j = 0, JOINTS do
				local k = j / JOINTS * math.max(climb, 0.03)
				points[j + 1] = root.Position + around(first + way * (k * TAU * 1.6 + age * 0.9), 1.6 - 0.3 * k + 1.8 * (1 - k) ^ 5, -2.7 + 3.9 * k)
			end
			local head = points[JOINTS + 1]
			local tangent, inward = (head - points[JOINTS]).Unit, (root.Position + up(1) - head).Unit
			snake.set(points, 10 + 34 * math.max(math.sin(age * 8 + i), 0) ^ 4, if over then 0.01 else smooth(0, 0.08, t) * (1 - smooth(0.95, 1, t)), tangent:Lerp(inward, 0.4))
		end, function() snake.fade(0.05) end)
	end
	return function() over = true end
end
-- A wound that bursts: snakes of venom shoot out of it to all sides and dive into the floor.
function Venom.hydra(at: Vector3, count: number, size: number, far: number)
	if FX.quality < 0.6 then count = math.ceil(count / 2) end
	local begin = rng:NextNumber(0, TAU)
	for i = 1, count do
		local out, high = around(begin + i / count * TAU, far * rng:NextNumber(0.8, 1.15)), far * rng:NextNumber(0.55, 0.9)
		local snake = viper(at, size, 0.95, 10)
		during(0.8, function(t)
			local head, back = 1 - (1 - math.min(t * 1.5, 1)) ^ 1.8, math.max(t * 1.7 - 0.7, 0)
			local points = {}
			for j = 0, 10 do
				local k = math.min(back, 0.97) + (math.max(head, math.min(back, 0.97) + 0.02) - math.min(back, 0.97)) * j / 10
				points[j + 1] = at + out * k + up(high * 4 * k * (1 - k) - 1.6 * k)
			end
			snake.set(points, 70 * (1 - t), smooth(0, 0.08, t) * (1 - smooth(0.84, 1, t)))
		end, function() snake.fade(0.05) end)
	end
end

-- Veins under a skin: a net of light that lies on the limbs. Gives back what draws it: (how much of it, how bright)
local LIMBS = {
	{ "RightUpperArm", "RightLowerArm", "Right Arm" }, { "LeftUpperArm", "LeftLowerArm", "Left Arm" }, { "UpperTorso", "LowerTorso", "Torso" }, { "RightUpperLeg", "RightLowerLeg", "Right Leg" }, { "LeftUpperLeg", "LeftLowerLeg", "Left Leg" },
}
function Venom.veins(character: Model, which: { number }, life: number, color: ColorSequence): ((number, number) -> (), { Part })
	local ropes, holders = {}, {}
	for _, n in which do
		local names = LIMBS[n]
		local a = (character:FindFirstChild(names[1]) or character:FindFirstChild(names[3])) :: BasePart?
		local b = (character:FindFirstChild(names[2]) or a) :: BasePart?
		if not a or not b then continue end
		local wide = math.max(a.Size.X, a.Size.Z) * (if n == 3 then 0.95 else 1.12)
		local rope = Kit.rope(2, a.Position, { texture = ID.Veins, width = wide, life = life, repeats = 0.5, speed = 0, color = color, glow = 1, lit = 0, bright = 2, z = if n == 3 then 0.75 else 0.6 })
		table.insert(ropes, { rope = rope, a = a, b = b })
		table.insert(holders, rope.holder)
	end
	return function(grow, bright)
		for _, r in ropes do
			local a, b = r.a :: BasePart, r.b :: BasePart
			if not a.Parent then continue end
			local top = a.CFrame * V(0, a.Size.Y * 0.46, 0)
			local low = b.CFrame * V(0, -b.Size.Y * 0.5, 0)
			r.rope.set({ top, if a == b then a.Position else (a.CFrame * V(0, -a.Size.Y * 0.5, 0) + b.CFrame * V(0, b.Size.Y * 0.5, 0)) / 2, low }, grow)
			for _, beam in r.rope.beams do beam.Brightness = bright end
		end
	end, holders
end
-- Somebody is sick with it: veins on all his limbs, dark haze round him, a pulse that gets faster. Gives back what ends it.
function Venom.infest(target: Model, life: number, more: { [string]: any }?): () -> ()
	local root = Kit.rootOf(target)
	if not root then return function() end end
	local m = more or {}
	local draw, holders = Venom.veins(target, if FX.quality < 0.6 then { 1, 2, 3 } else { 1, 2, 3, 4, 5 }, life + 0.1, colors(m.color or rgb(178, 104, 255)))
	local smoke = Kit.spot(root.CFrame, V(2, 4, 2), life + 1.5)
	Kit.emitter(smoke, { Texture = ID.Dust, Color = HAZE, LightEmission = 0, LightInfluence = 0, Rate = 16 * FX.quality, Lifetime = range(0.6, 1), Speed = range(0.5, 2), Acceleration = up(3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(1.4, 3.4), Transparency = seq(1, 0.55, 1) })
	Kit.emitter(smoke, { Texture = ID.Glow, Color = colors(TOXIC), LightEmission = 0.9, LightInfluence = 0, Rate = 7 * FX.quality, Lifetime = range(0.5, 0.9), Speed = range(1, 3), Acceleration = up(4), SpreadAngle = Vector2.new(180, 180), Size = seq(0.16, 0), Brightness = 2 })
	local over, beat = false, 0
	local function stop()
		if over then return end
		over = true
		for _, h in holders do h:Destroy() end
		for _, e in smoke:GetChildren() do (e :: any).Enabled = false end
	end
	local last = os.clock()
	during(life, function(t)
		if over then return end
		if not root.Parent then stop() return end
		local now = os.clock()
		beat += (now - last) * (6 + 22 * t * t)
		last = now
		smoke.CFrame = root.CFrame
		draw(smooth(0, 0.25, t), (m.bright or 1.6) * (0.55 + 0.6 * t + 0.5 * math.max(math.sin(beat), 0) ^ 3))
	end, stop)
	return stop
end
local infest = Venom.infest

-- The aura ------------------------------------------------------------------------------------------------------------------------------
local states: { [Model]: { swell: number, goal: number } } = setmetatable({}, { __mode = "k" }) :: any
function Venom.swell(character: Model, much: number, time: number)
	local state = states[character]
	if not state then return end
	state.goal = much
	task.delay(time, function() if state.goal == much then state.goal = 0 end end)
end
Venom.aura = Kit.aura("poison", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local rich = FX.quality >= 0.6
	local state = { swell = 0, goal = 0 }
	states[character] = state
	local draw, holders = Venom.veins(character, { 1, 2 }, 1e6, colors(rgb(196, 128, 255)))
	for _, h in holders do keep(h) end
	-- black drops fall from the fingers and smoke where they land
	local hands = {}
	for i, limb in { limbs.right, limbs.left } do
		local drip, fume = Kit.carrier(keep, 0.3), Kit.carrier(keep, V(0.6, 0.1, 0.6))
		Kit.emitter(drip, { Texture = ID.Glow, Color = colors(rgb(34, 16, 54), INK), LightEmission = 0, LightInfluence = 0, Rate = 9 * FX.quality, Lifetime = range(0.42, 0.5), Speed = range(0, 0.6), Acceleration = up(-24), Size = seq(0.3, 0.26, 0.16), Orientation = ALONG, Squash = seq(1.5) })
		Kit.emitter(fume, { Texture = ID.Dust, Color = colors(rgb(92, 58, 128), rgb(26, 14, 40)), LightEmission = 0.05, LightInfluence = 0, Rate = 6 * FX.quality, Lifetime = range(0.6, 1), Speed = range(0.6, 1.4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20), Rotation = range(0, 360), Size = seq(0.5, 1.7), Transparency = seq(0.5, 0.7, 1) })
		-- and a black smoke with a violet heart runs along the arm
		Kit.emitter(drip, { Texture = ID.Dust, Color = colors(rgb(128, 70, 190), rgb(20, 10, 32)), LightEmission = 0.15, LightInfluence = 0, Rate = 13 * FX.quality, Lifetime = range(0.5, 0.9), Speed = range(0.4, 1.4), SpreadAngle = Vector2.new(50, 50), Acceleration = up(1.6), Rotation = range(0, 360), Size = seq(0.8, 1.7), Transparency = seq(0.45, 0.65, 1), ZOffset = -0.4 })
		hands[i] = { limb = limb, drip = drip, fume = fume }
	end
	-- the snake: it never stops sliding round his neck and shoulders
	local JOINTS = if rich then 16 else 10
	local snake = viper(root.Position, 0.92, 1e6, JOINTS)
	for _, item in { snake.rope.holder, snake.top, snake.jaw } do keep(item) end
	local chest = limbs.chest :: BasePart
	local last, foot = root.Position, 1
	return function(dt, t)
		state.swell += (state.goal - state.swell) * math.min(dt * 7, 1)
		local grow, much = smooth(0, 0.7, t), state.swell
		draw(grow, 2 + 0.7 * math.max(math.sin(t * 2.6), 0) ^ 4 + 1.6 * much)
		local floor = root.Position.Y - 2.85
		for _, h in hands do
			local at = Kit.palm(h.limb)
			h.drip.CFrame, h.fume.CFrame = C(at - up(0.35)), C(at.X, floor, at.Z)
		end
		local body, half = chest.CFrame, chest.Size / 2
		local points = {}
		local head = t * 0.5
		for j = 0, JOINTS do
			local k = j / JOINTS
			local a = head - (1 - k) * 5.3
			local s, co = math.sin(a), math.cos(a) -- s > 0: behind the neck
			local y = half.Y * (1.12 - 0.62 * s * s - (if s < 0 then 0.2 * s * s else 0)) + 0.05 * math.sin(k * 20 - t * 4)
			local lift = smooth(0.82, 1, k) * (0.34 + 0.1 * math.sin(t * 1.3))
			points[j + 1] = body * V(co * (half.X + 0.24 + lift * 0.5), y + lift, s * (half.Z + 0.3 + lift * 0.6))
		end
		local gaze = body:VectorToWorldSpace(V(-math.sin(head) * 0.7 + math.cos(head) * 0.35, 0.05 + 0.12 * math.sin(t * 1.3), math.cos(head) * 0.7 + math.sin(head) * 0.35))
		snake.set(points, 4 + 26 * math.clamp(much, 0, 1) + 14 * math.max(math.sin(t * 0.9), 0) ^ 12, grow, gaze)
		if ((root.Position - last) * FLAT).Magnitude > 4.6 then -- every step leaves a dark place
			last, foot = root.Position, -foot
			if rich then pool(V(root.Position.X, floor - 0.12, root.Position.Z) + root.CFrame.RightVector * 0.6 * foot, 1.9, 1.3, 0.2) end
		end
	end
end)

function Venom.entrance(character: Model, root: BasePart)
	local floor = Kit.ground(root.Position)
	pool(floor, 17, 2.6, 0.5)
	gush(floor, 7, 9, 0.95)
	splash(floor, 11, { dry = true, drops = 30 })
	for i = 1, 3 do -- three of them rise, look round, and are gone
		local a, base = i / 3 * TAU + 0.5, floor + around(i / 3 * TAU + 0.5, 5)
		local snake = viper(base, 2.6, 1.9, 9)
		during(1.7, function(t)
			local high = 8 * smooth(0, 0.28, t) * (1 - smooth(0.7, 1, t))
			local points = {}
			for j = 0, 9 do
				local k = j / 9
				points[j + 1] = base + up(high * k - 0.6) + around(a, 1.5 * math.sin(k * 3 + t * 5) * k - 2 * k * k) + around(a + 1.57, 0.9 * math.sin(k * 5 - t * 7) * k)
			end
			snake.set(points, 50 * math.sin(math.min(t * 1.4, 1) * math.pi) ^ 2, smooth(0, 0.12, t) * (1 - smooth(0.86, 1, t)), root.Position + up(1) - points[10])
		end, function() snake.fade(0.05) end)
	end
	Venom.swell(character, 1, 1)
	Kit.shake(floor, 1.1, 0.4)
	Kit.sound(root, "VenomNest", 0.8, 1.2)
	Kit.sound(root, "VenomBurst", 0.8, 1)
end

-- Before the release and the plain blows ---------------------------------------------------------------------------------------------------
function Venom.charge(character: Model, root: BasePart, slot: string, time: number)
	Venom.swell(character, if slot == "ult" then 1.6 else 1, time + 0.4)
	local floor = Kit.ground(root.Position)
	pool(floor, if slot == "ult" then 9 else 6.5, time + 0.7, time)
	local e = Kit.spot(C(floor + up(0.3)), V(6, 0.3, 6), time + 1) -- drops leave the floor
	Kit.emitter(e, { Texture = ID.Glow, Color = colors(rgb(70, 34, 110), INK), LightEmission = 0, LightInfluence = 0, Rate = 46 * FX.quality, Lifetime = range(0.35, 0.6), Speed = range(4, 9), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Size = seq(0.1, 0.34, 0.1), Orientation = ALONG, Squash = seq(1) })
	task.delay(time, function() for _, x in e:GetChildren() do (x :: any).Enabled = false end end)
	Kit.sound(root, "VenomHiss", 0.5, 1.1)
end
function Venom.swing(root: BasePart, index: number)
	Kit.slashes(root, index, rgb(150, 92, 220), 1.05)
	Kit.sound(root, "VenomHiss", 0.35, 1.5 + index * 0.08)
end
function Venom.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then return end
	local at = root.Position + look.Unit * 5
	if index < 4 then
		splash(at - up(1), 4.4, { dry = true })
	else
		local floor = Kit.ground(at)
		gush(floor, 5, 6, 0.75)
		splash(floor, 10, { drops = 20 })
		Kit.sound(floor, "VenomBurst", 0.8, 1.15)
		Kit.shake(floor, 1, 0.25)
	end
end

-- R: a snake of black venom shoots out of the hand, bites, and is gone in the wound; a second later the wound bursts ----------------------------------
function Venom.cast.wave(c: any)
	local p, look = c.p, c.look
	local side = look:Cross(up(1))
	local hand = Kit.limbs(c.character).right
	local prey = Kit.rootOf(c.data.target)
	local from = Kit.palm(hand)
	local spot = c.at + up(0.6)
	local JOINTS, all = 14, p.fly + 0.42
	local snake = viper(from, 3, all + 0.2, JOINTS)
	Kit.sound(c.root, "VenomBite", 1, 1)
	splash(from, 4.5, { dry = true })
	local bitten = false
	local flow = Kit.spot(from, 0.8, all + 1)
	Kit.emitter(flow, { Texture = ID.Glow, Color = colors(rgb(40, 20, 64), INK), LightEmission = 0, LightInfluence = 0, Rate = 130 * FX.quality, Lifetime = range(0.4, 0.8), Speed = range(1, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-30), Size = seq(0.5, 0.2), Orientation = ALONG, Squash = seq(1) })
	Kit.emitter(flow, { Texture = ID.Dust, Color = HAZE, LightEmission = 0, LightInfluence = 0, Rate = 50 * FX.quality, Lifetime = range(0.4, 0.7), Speed = range(0, 2), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(2, 3.6), Transparency = seq(0.55, 1) })
	during(all, function(t)
		local s = t * all
		local start = if hand.Parent then Kit.palm(hand) else from
		local goal = if prey and prey.Parent then prey.Position + up(0.7) else spot
		local way = goal - start
		local length = math.max(way.Magnitude, 0.1)
		local ahead = 1 - (1 - math.clamp(s / p.fly, 0, 1)) ^ 1.7
		local behind = smooth(p.fly * 0.72, all, s) -- the tail follows into the wound
		local points = {}
		for j = 0, JOINTS do
			local k = behind + (math.max(ahead, behind + 0.01) - behind) * j / JOINTS
			local free = math.sin(math.min(k, 1) * math.pi)
			points[j + 1] = start + way * k + side * 1.7 * free * math.sin(k * length * 0.3 - s * 26) + up((1.1 * math.sin(k * length * 0.22 - s * 15) + 1.6) * free)
		end
		local open = 78 * smooth(0, 0.5, ahead) * (1 - smooth(p.fly - 0.03, p.fly + 0.03, s))
		snake.set(points, open, smooth(0, 0.1, t) * (1 - 0.9 * smooth(p.fly + 0.14, all, s)), if ahead > 0.6 then way else nil)
		flow.CFrame = C(points[JOINTS + 1])
		if s >= p.fly and not bitten then
			bitten = true
			splash(goal - up(1.2), 7, { dry = true, drops = 18 })
			gush(goal - up(1), 5, 5.5, 0.7)
			local mark = Kit.mark(prey or goal, p.big, p.wait, VIOLET, PALE)
			Kit.star(goal, 5, 0.16, colors(PALE, VIOLET))
			Kit.shake(goal, 1, 0.2)
			if c.data.target then
				local sick = infest(c.data.target, p.wait + 0.2, { bright = 2.2 })
				local free = Venom.coil(prey, 2, 1.5, p.wait + 0.15)
				c.ends = function() sick() free() mark() end
			else
				pool(Kit.ground(goal), 6, p.wait + 0.3)
				c.ends = mark
			end
		end
	end, function()
		snake.fade(0.05)
		for _, e in flow:GetChildren() do (e :: any).Enabled = false end
	end)
end
function Venom.cue.wave(c: any, _: string, at: Vector3)
	if c.ends then c.ends() end
	local big = c.p.big
	gush(at, big * 0.85, 11, 0.95)
	splash(at, big * 1.5, { drops = 40, stay = 2.6 })
	Venom.hydra(at + up(1.5), 5, 2.2, big * 1.1)
	Kit.ring(at + up(0.4), 2, big * 2, 0.35, VIOLET, INK)
	Kit.glow(at + up(2.5), 3, 6, 0.25, colors(rgb(190, 110, 255)), { Brightness = 2 })
	Kit.debris(at, 5, 0.8, 30, 1, rgb(44, 38, 54))
	Kit.shake(at, 2, 0.4)
	Kit.sound(at, "VenomBurst", 1.1, 1)
end

-- T: the floor turns black, they come out of it ------------------------------------------------------------------------------------------------
function Venom.cast.rain(c: any)
	local p, at, R = c.p, c.at :: Vector3, c.p.radius
	local all = p.creep + p.time
	Kit.sound(at, "VenomNest", 1.1, 1)
	pool(at, R * 2.5, all + 1.2, p.creep)
	Kit.shake(at, 0.8, all)
	local fume = Kit.spot(C(at + up(0.5)), V(R * 1.7, 0.3, R * 1.7), all + 1.5)
	local haze = Kit.emitter(fume, { Texture = ID.Dust, Color = colors(rgb(84, 50, 122), rgb(22, 12, 34)), LightEmission = 0, LightInfluence = 0, Rate = 26 * FX.quality, Lifetime = range(0.8, 1.3), Speed = range(1, 3), EmissionDirection = Enum.NormalId.Top, Rotation = range(0, 360), Size = seq(3, 6), Transparency = seq(1, 0.62, 1) })
	task.delay(all, function() haze.Enabled = false end)
	c.nest = {}
	-- those that find nobody rear up all over the place
	local many = if FX.quality < 0.6 then 4 else 8
	for i = 1, many do
		local a = i * 2.39996
		local base = at + around(a, R * (0.35 + 0.6 * (i / many) ^ 0.5))
		task.delay(rng:NextNumber(0, 0.25), function()
			local size = rng:NextNumber(1.5, 2.3)
			local life = all - 0.1
			local snake = viper(base, size, life + 0.2, 9)
			splash(base, 4.5, { dry = true, drops = 5 })
			local high, turn, pace = size * rng:NextNumber(1.9, 2.7), rng:NextNumber(0, TAU), rng:NextNumber(3, 5)
			during(life, function(t)
				local s = t * life
				local lean = around(a + math.pi + math.sin(s * 1.3 + i) * 0.8, 1) -- they look for the middle
				local lunge = math.max(math.sin(s * pace + i), 0) ^ 6
				local rise = high * smooth(0, 0.22, t) * (1 - smooth(0.88, 1, t))
				local points = {}
				for j = 0, 9 do
					local k = j / 9
					points[j + 1] = base + around(turn + k * 3.4, (1 - k) * 2.2 * (1 - k)) + up(rise * k ^ 1.4 * (1 - 0.35 * lunge) - 0.25 * (1 - k)) + lean * (k * k * (1.2 + 3 * lunge)) + around(turn + 1.6, 0.5 * math.sin(k * 5 - s * 6) * k)
				end
				snake.set(points, 10 + 56 * lunge, smooth(0, 0.12, t) * (1 - smooth(0.9, 1, t)), lean + up(0.1 - 0.4 * lunge))
			end, function() snake.fade(0.05) end)
		end)
	end
end
function Venom.cue.rain(c: any, what: string, list: { Model }?)
	local p = c.p
	if what == "coil" then
		for n, target in list or {} do
			local root = Kit.rootOf(target)
			if not root then continue end
			for i = 1, if FX.quality < 0.6 then 1 else 2 do
				local JOINTS, size = 18, 1.75 - i * 0.2
				local begin, way = n * 1.7 + i * math.pi, i * 2 - 3
				local fat = if target:GetAttribute("Radius") then 3 else 1
				local snake = viper(root.Position, size, p.time + 0.5, JOINTS)
				local s = { snake = snake, root = root, bite = 0 }
				table.insert(c.nest, s)
				during(p.time + 0.3, function(t)
					if not root.Parent or s.gone then return end
					local age = t * (p.time + 0.3)
					local up_ = smooth(0, 0.42, age) -- climbs from the floor to his chest
					local points = {}
					local base = root.Position - up(2.9)
					for j = 0, JOINTS do
						local k = j / JOINTS * up_ + (1 - up_) * 0.02 * j / JOINTS
						local a = begin + way * (k * TAU * 1.75 + age * 0.35)
						local far = (1.65 - 0.35 * k + 2 * (1 - k) ^ 5 + 0.08 * math.sin(k * 14 - age * 9)) * fat
						points[j + 1] = base + around(a, far, 0.2 + 3.5 * k ^ 1.15 * (if i == 1 then 1 else 0.72))
					end
					local head = points[JOINTS + 1]
					local inward = root.Position + up(1.1) - head
					local tangent = (head - points[JOINTS]).Unit
					points[JOINTS + 1] += inward.Unit * 0.5 * s.bite
					snake.set(points, 12 + 40 * math.max(math.sin(age * 7 + n), 0) ^ 4 + 50 * s.bite, smooth(0, 0.08, t) * (1 - smooth(0.93, 1, t)), tangent:Lerp(inward.Unit, 0.35 + 0.6 * s.bite))
				end, function() snake.fade(0.05) end)
			end
			local over = infest(target, p.time + 0.1, { bright = 1.1 })
			task.delay(p.time + 0.1, over)
		end
	elseif what == "bite" then
		local at = c.at :: Vector3
		for _, s in c.nest or {} do s.bite = 1 end
		local seen = {}
		for _, s in c.nest or {} do
			if seen[s.root] or not s.root.Parent then continue end
			seen[s.root] = true
			local floor = Kit.ground(s.root.Position)
			gush(floor, 4, 7, 0.75)
			splash(floor, 10, { drops = 20, dry = true })
		end
		Kit.ring(at + up(0.4), 3, c.p.radius * 2.3, 0.4, VIOLET, INK)
		Kit.shake(at, 1.7, 0.35)
		Kit.sound(at, "VenomBite", 1, 0.85)
		Kit.sound(at, "VenomBurst", 0.7, 1.15)
	end
end

-- G: he slips out of his skin ------------------------------------------------------------------------------------------------------------------
local function skinOf(character: Model): Model? -- his shape as thin as paper, without anything that lives
	local was = character.Archivable
	character.Archivable = true
	local copy = character:Clone() :: Model?
	character.Archivable = was
	if not copy then return nil end
	local skin = Instance.new("Model")
	skin.Name = "ShedSkin"
	for _, part in copy:GetChildren() do
		if not part:IsA("BasePart") or part.Name == "HumanoidRootPart" or part.Transparency > 0.9 then continue end
		for _, item in part:GetChildren() do if not item:IsA("SpecialMesh") then item:Destroy() end end
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material, part.Color, part.Transparency = Enum.Material.SmoothPlastic, rgb(178, 160, 190), 0.42
		if part:IsA("MeshPart") then part.TextureID = ID.Shed end
		part.LocalTransparencyModifier = 0
		part.Parent = skin
	end
	copy:Destroy()
	skin.Parent = workspace
	return skin
end
function Venom.cast.skill(c: any)
	local p, look = c.p, c.look
	local from = c.from.Position
	local floor = Kit.ground(from)
	local skin = skinOf(c.character)
	Kit.sound(c.root, "VenomShed", 1.1, 1)
	splash(floor, 7, { drops = 16, stay = p.stay })
	gush(floor, 4.5, 6, 0.8)
	Kit.smoke(from, math.ceil(5 * FX.quality), 3.4, 7, 0.6, HAZE)
	-- the hero: low, with two snakes beside him
	local side = look:Cross(up(1))
	Kit.rush(c, c.data.length or p.length, p.time, 1.2)
	local time = p.time + 0.35
	for i = -1, 1, 2 do
		local snake = viper(from, 1.7, time + 0.2, 9)
		local trail: { Vector3 } = {}
		for j = 1, 10 do trail[j] = from end
		during(time, function(t)
			if not c.root.Parent then return end
			local at = c.root.Position - up(1.7) + side * i * (1.9 + 0.5 * math.sin(t * 16)) + look * 1.5
			for j = 1, 9 do trail[j] = trail[j]:Lerp(trail[j + 1], 0.42) end -- the body is dragged behind the head
			trail[10] = at
			snake.set(trail, 34, smooth(0, 0.1, t) * (1 - smooth(0.7, 1, t)), look)
		end, function() snake.fade(0.05) end)
	end
	task.delay(p.time, function() if c.root.Parent then splash(Kit.ground(c.root.Position), 6, { drops = 10, stay = 1.2 }) end end)
	if not skin then return end
	Later:AddItem(skin, p.stay + 1.5)
	local parts = {}
	for _, part in skin:GetChildren() do table.insert(parts, { part = part :: BasePart, at = CFrame.new(floor):ToObjectSpace((part :: BasePart).CFrame), size = (part :: BasePart).Size }) end
	local state = { swell = 0, gone = false }
	c.skin = { model = skin, floor = floor, state = state, parts = parts }
	local draw, holders = Venom.veins(skin, { 1, 2, 3, 4, 5 }, p.stay + 1.5, colors(TOXIC))
	c.skin.holders = holders
	local born = os.clock()
	during(p.stay + 1.2, function()
		if state.gone or not skin.Parent then return end
		local s = os.clock() - born
		local k = 1 + 0.3 * state.swell
		local sway = C(floor) * A(0.035 * math.sin(s * 1.9), 0, 0.045 * math.sin(s * 1.4 + 1)) -- it weighs nothing
		for _, d in parts do
			d.part.CFrame = sway * (d.at.Rotation + d.at.Position * k)
			if state.swell > 0 then d.part.Size = d.size * (1 + 0.45 * state.swell) end
		end
		draw(smooth(0.2, 0.8, s), 0.5 + 0.5 * math.max(math.sin(s * 3), 0) ^ 3 + 3 * state.swell)
	end)
end
function Venom.cue.skill(c: any, what: string)
	local skin = c.skin
	if not skin or skin.state.gone then return end
	local floor, state = skin.floor, skin.state
	local function gone()
		state.gone = true
		skin.model:Destroy()
		for _, h in skin.holders do h:Destroy() end
	end
	if what == "fade" then -- nobody came: it falls to dust
		for _, d in skin.parts do Kit.tween(d.part, 0.6, { Transparency = 1 }) end
		Kit.smoke(floor + up(3), math.ceil(4 * FX.quality), 3, 3, 0.9, HAZE)
		task.delay(0.65, gone)
		return
	end
	Kit.sound(floor, "VenomPlague", 0.8, 1.8)
	during(0.22, function(t)
		state.swell = t
		for _, d in skin.parts do d.part.Color = rgb(178, 160, 190):Lerp(rgb(70, 34, 110), t) end
	end, function()
		gone()
		local R = c.p.radius
		gush(floor, R * 0.9, 12, 1)
		splash(floor, R * 1.75, { drops = 36, stay = 2.6 })
		Kit.debris(floor + up(3), 14, 1.1, 26, 1.3, WHITE, { name = "NightPetal", props = { TextureID = ID.Shed, Color = rgb(178, 160, 190), Transparency = 0.2 }, gravity = 34, spread = 1.2 }) -- rags of it
		Kit.ring(floor + up(0.5), 3, R * 2.2, 0.35, VIOLET, INK)
		Kit.shake(floor, 2.4, 0.45)
		Kit.sound(floor, "VenomBurst", 1.2, 0.9)
	end)
end

-- Z: the tail of a scorpion, twice as high as a house, grows out of his back -----------------------------------------------------------------------
function Venom.cast.four(c: any)
	local s, look = Moves.STING, c.look
	local side = look:Cross(up(1))
	local LINKS, life = 9, s.rest + 0.45
	local links = {}
	for i = 1, LINKS do links[i] = Kit.mesh("StingLink", HIDDEN, 1, life + 0.1) end
	local tip = Kit.mesh("StingTip", HIDDEN, 1, life + 0.1)
	local floor = Kit.ground(c.root.Position)
	Kit.sound(c.root, "VenomTail", 1, 1)
	gush(floor - look * 2.5, 4, 5, 0.7)
	splash(floor - look * 2.5, 7, { drops = 14 })
	Kit.shake(floor, 0.9, 0.5)
	local wet = Kit.spot(HIDDEN, 0.8, life + 1) -- it runs from the hook
	Kit.emitter(wet, { Texture = ID.Glow, Color = colors(rgb(60, 28, 96), INK), LightEmission = 0, LightInfluence = 0, Rate = 70 * FX.quality, Lifetime = range(0.5, 0.9), Speed = range(0, 2), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-34), Size = seq(0.5, 0.36, 0.1), Orientation = ALONG, Squash = seq(1.4) })
	Kit.emitter(wet, { Texture = ID.Dust, Color = HAZE, LightEmission = 0, LightInfluence = 0, Rate = 40 * FX.quality, Lifetime = range(0.3, 0.6), Speed = range(0, 1), Rotation = range(0, 360), Size = seq(2, 3.4), Transparency = seq(0.5, 1) })
	local tail = { goal = nil :: Vector3?, since = 0, from = Vector3.zero, now = Vector3.zero, big = false }
	c.tail = tail
	local born = os.clock()
	local STEPS = 40
	during(life, function()
		if not c.root.Parent then return end
		local age = os.clock() - born
		local grow = smooth(0, 0.42, age) * (1 - smooth(s.rest - 0.05, life - 0.02, age))
		if grow < 0.02 then for _, part in links do Kit.hide(part) end Kit.hide(tip) return end
		local base = c.root.Position - look * 0.7 - up(0.5)
		local rest = base + look * (3.5 + 1.2 * math.sin(age * 3)) + up(14.5 + 0.8 * math.sin(age * 4.3)) + side * (6.5 + 1.6 * math.sin(age * 2.1)) -- to one side: straight up it would stand before the aim
		local at, hit = rest, 0
		if tail.goal then
			local t = os.clock() - tail.since
			hit = if t < 0.17 then (t / 0.17) ^ 2.2 else 1 - smooth(if tail.big then 0.5 else 0.12, if tail.big then 0.85 else 0.4, t) -- a blow, and slowly back
			local cock = math.sin(math.clamp(t / 0.17, 0, 1) * math.pi) * 1.5
			at = rest:Lerp(tail.goal + up(if tail.big then 3.6 else 4.8), hit) + up(cock)
		end
		local far = ((at - base) * FLAT):Dot(look)
		local p1, p2 = base - look * (8.5 - 2 * hit) + side * 5 * (1 - hit) + up(1), base + look * (-2.5 + hit * far * 0.62) + up(18 - 2.5 * hit) + ((at - base):Dot(side) * 0.6) * side
		local list, long = { [0] = base }, { [0] = 0 }
		for i = 1, STEPS do -- equal pieces of the bow
			local t = i / STEPS
			local q = 1 - t
			list[i] = base * q ^ 3 + p1 * (3 * q * q * t) + p2 * (3 * q * t * t) + at * t ^ 3
			long[i] = long[i - 1] + (list[i] - list[i - 1]).Magnitude
		end
		local total, n = long[STEPS] * grow, 0
		local function on(d: number): Vector3
			while n < STEPS - 1 and long[n + 1] < d do n += 1 end
			return list[n]:Lerp(list[n + 1], math.clamp((d - long[n]) / math.max(long[n + 1] - long[n], 1e-3), 0, 1))
		end
		local before = list[0]
		local step = total / LINKS
		local frame = C(base)
		for i, part in links do
			local after = on(step * i)
			local way = after - before
			if way.Magnitude < 0.01 then way = -look * 0.01 end
			frame = CFrame.lookAlong(before, way, side:Cross(way.Unit))
			local wide = (2.7 - 1.15 * i / LINKS) * (0.35 + 0.65 * grow)
			Kit.put(part, frame, V(wide, wide, step * 1.1))
			before = after
		end
		Kit.put(tip, frame.Rotation + before, 2.7 * grow)
		wet.CFrame = C(before + (frame.LookVector * 5.2 - frame.UpVector * 1.2) * grow)
	end, function()
		for _, e in wet:GetChildren() do (e :: any).Enabled = false end
		for _, part in links do part:Destroy() end
		tip:Destroy()
	end)
end
function Venom.cue.four(c: any, _: string, i: number, spot: Vector3)
	local tail = c.tail
	if not tail then return end
	tail.goal, tail.since, tail.big = spot, os.clock(), i == 3
	Kit.sound(spot, "VenomSting", if i == 3 then 1.2 else 0.9, if i == 3 then 0.85 else 1.15)
	task.delay(0.16, function()
		if not c.root.Parent then return end
		if i < 3 then
			Kit.crack(spot, 8, 1.4, rgb(120, 60, 190))
			splash(spot, 8, { drops = 20, stay = 1.5 })
			gush(spot, 5, 7, 0.8)
			Kit.debris(spot, 6, 0.9, 32, 1, rgb(70, 64, 78))
			Kit.shake(spot, 1.6, 0.25)
		else -- it goes through the floor, and what is in it comes up all around
			local R = c.p.big
			Kit.crack(spot, R * 2.6, 2.6, rgb(150, 84, 230))
			gush(spot, R, 13, 1.1)
			splash(spot, R * 1.8, { drops = 40, stay = 2.8 })
			for n = 1, 5 do task.delay(0.05 + n * 0.03, gush, spot + around(n / 5 * TAU, R * 0.75), 2.5, 7, 0.8) end
			Kit.debris(spot, 14, 1.5, 48, 1.4, rgb(70, 64, 78))
			Kit.ring(spot + up(0.5), 3, R * 2.6, 0.4, PALE, DEEP)
			Kit.glow(spot + up(2), 4, 8, 0.25, colors(rgb(180, 100, 255)), { Brightness = 2 })
			Kit.shake(spot, 3.6, 0.6)
			Kit.sound(spot, "VenomBurst", 1, 0.8)
		end
	end)
end

-- B: one touch ---------------------------------------------------------------------------------------------------------------------------------
function Venom.cast.five(c: any)
	local prey = Kit.rootOf(c.data.target)
	Kit.sound(c.root, "VenomHiss", 0.8, 1.3)
	local hand = Kit.limbs(c.character).right
	splash(Kit.palm(hand) - up(1), 4, { dry = true })
	if not prey then return end
	local way = (prey.Position - c.from.Position) * FLAT
	if way.Magnitude > 4 then
		c.look = way.Unit
		Kit.rush(c, way.Magnitude - 3 - (c.data.target:GetAttribute("Radius") or 0), 0.15, 0.6)
	end
end
function Venom.cue.five(c: any, what: string, list: { Model }, more: any, strength: number?)
	c.sick = c.sick or {}
	if what == "infect" then
		for _, target in list do
			local root = Kit.rootOf(target)
			if not root then continue end
			c.sick[target] = infest(target, c.p.time + 0.1, { bright = 2.2 })
			splash(root.Position - up(1), 5.5, { dry = true })
			Kit.sound(root, "VenomPlague", 0.9, 1)
			gush(Kit.ground(root.Position), 5, 7, 0.8)
			local mark = Kit.mark(root, c.p.jump, c.p.time, VIOLET, PALE)
			local free = Venom.coil(root, 3, 1.35, c.p.time + 0.05, rng:NextNumber(0, TAU))
			local sick = c.sick[target]
			c.sick[target] = function() sick() free() mark() end
			-- black veins of it creep over the floor as far as it will jump: run
			local arms, many = {}, if FX.quality < 0.6 then 5 else 9
			for i = 1, many do arms[i] = { a = i / many * TAU + rng:NextNumber(-0.2, 0.2), far = rng:NextNumber(0.75, 1), wave = rng:NextNumber(0, TAU), rope = stream(7, root.Position, function(k) return 1.5 * (1 - 0.85 * k) end, c.p.time + 0.2, { speed = -1.2 }) } end
			during(c.p.time, function(t)
				if not root.Parent then return end
				local floor = V(root.Position.X, Kit.ground(root.Position, Kit.people()).Y + 0.25, root.Position.Z)
				for _, arm in arms do
					local points = {}
					for j = 0, 7 do
						local k = j / 7 * smooth(0, 0.85, t)
						points[j + 1] = floor + around(arm.a + 0.34 * math.sin(k * 7 + arm.wave + t * 2) * k, 0.4 + c.p.jump * arm.far * k)
					end
					arm.rope.set(points, smooth(0, 0.1, t))
				end
			end, function() for _, arm in arms do arm.rope.holder:Destroy() end end)
		end
		return
	end
	for _, target in list do
		if c.sick[target] then c.sick[target]() end
		local root = Kit.rootOf(target)
		if not root then continue end
		local floor, k = Kit.ground(root.Position), 0.55 + 0.45 * (strength or 1)
		gush(floor, 6 * k, 9 * k, 0.85)
		splash(floor, 12 * k, { drops = 30 })
		Venom.hydra(floor + up(3), 4, 1.9 * k, 6 * k)
		Kit.shake(floor, 1.6 * k, 0.3)
		Kit.sound(floor, "VenomBurst", 0.9 * k, 1.2)
	end
	for _, pair in more do -- a black snake of it springs over
		local a, b = Kit.rootOf(pair[1]), Kit.rootOf(pair[2])
		if not a or not b then continue end
		local from = a.Position
		local snake = viper(from, 3, 0.6, 9)
		during(0.42, function(t)
			local head, back = math.min(t * 1.25, 1), math.max(t * 1.5 - 0.5, 0)
			local points = {}
			for j = 0, 9 do
				local k = back + (math.max(head, back + 0.01) - back) * j / 9
				points[j + 1] = from:Lerp(b.Position, k) + up(4.5 * 4 * k * (1 - k))
			end
			snake.set(points, 60 * (1 - t), smooth(0, 0.15, t) * (1 - smooth(0.85, 1, t)))
		end, function() snake.fade(0.05) end)
	end
end

local Bloom = module("BloomFX")
Venom.cast.ult, Venom.cue.ult = Bloom.bind(Venom)

return Venom
