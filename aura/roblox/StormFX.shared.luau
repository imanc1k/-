-- The lightning hero on the screen: scars of light on his skin, iron on his arms and shoulder, two rods on his back between which the current climbs, a rag of a storm cloud; the rod, the drums, the crooked dash,
-- plus and minus, the cage; also his plain blows. What they do to people is decided by HeroStorm after the same times; the ultimate is in ThunderFX. Shapes: src/storm_meshes.py, pictures: src/storm_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit = module("HeroKit")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, GOLD, INK = Color3.new(1, 1, 1), rgb(255, 240, 200), rgb(255, 190, 70), rgb(20, 22, 30)
local HOT, CLOUD = colors(WHITE, PALE, GOLD), colors(rgb(58, 62, 78), rgb(24, 26, 36))
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local PUFFS = { ID.CloudA, ID.CloudB, ID.CloudC, ID.CloudD }
local LINES = { ID.LineA, ID.LineB, ID.LineC }
local Storm = { cast = {}, cue = {} }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- What all of it is made of --------------------------------------------------------------------------------------------------------
-- One wire of lightning between two places that may move: a single ribbon, all its branches are in the picture, which changes as long as it burns.
-- more: width (studs, of the whole picture), bright, z, parent
function Storm.wire(life: number, more: { [string]: any }?): any
	local m = more or {}
	local holder = Kit.spot(HIDDEN, 0.2, life)
	local x, y = Instance.new("Attachment"), Instance.new("Attachment")
	x.Parent, y.Parent = holder, holder
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = x, y
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = LINES[rng:NextInteger(1, 3)], Enum.TextureMode.Stretch, 1, 0
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset = true, 1, 0, m.bright or 3, m.z or 0.3
	beam.Transparency = NumberSequence.new(0)
	beam.Parent = holder
	local w = { holder = holder, beam = beam, turn = false, a = Vector3.zero, b = Vector3.zero }
	function w.set(a: Vector3, b: Vector3)
		w.a, w.b = a, b
		holder.CFrame = C(a)
		if w.turn then a, b = b, a end
		x.WorldPosition, y.WorldPosition = a, b
		local wide = m.width or math.clamp((b - a).Magnitude * 0.42, 1.6, 26)
		beam.Width0, beam.Width1 = wide, wide
	end
	function w.jump() -- another crooked line
		beam.Texture = LINES[rng:NextInteger(1, 3)]
		w.turn = rng:NextNumber() < 0.5
		w.set(w.a, w.b)
	end
	function w.show(clear: number) beam.Transparency = NumberSequence.new(clear) end
	return w
end
-- A bolt: there at once, goes dim, jumps to another line, fades. more: also `beats` (how often it jumps)
function Storm.bolt(a: Vector3, b: Vector3, life: number, more: { [string]: any }?): any
	local m = more or {}
	local w = Storm.wire(life + 0.05, m)
	w.set(a, b)
	local step, beats = 0, m.beats or math.max(math.floor(life / 0.09), 1)
	during(life, function(t)
		local n = math.floor(t * beats)
		if n > step then
			step = n
			w.jump()
		end
		local in1 = t * beats % 1
		w.show(math.clamp((if in1 > 0.62 and beats > 1 then 0.55 else 0) + smooth(0.6, 1, t), 0, 1))
	end)
	return w
end
local bolt = Storm.bolt
function Storm.arc(a: Vector3, b: Vector3) -- a blow jumps on to somebody else
	bolt(a, b, 0.26)
	Kit.sparks(b, 7, 26, 0.5, 0.35, HOT)
end
-- A dark rag of cloud, honest grey billows. more: box and any setting of the particles
function Storm.smoke(at: any, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	Kit.mist(at, math.ceil(count * FX.quality), size, speed, life, CLOUD, Kit.with({ Texture = PUFFS[rng:NextInteger(1, 4)], LightEmission = 0, LightInfluence = 0.1, Brightness = 1, Transparency = seq(1, 0.35, 0.55, 1), RotSpeed = range(-20, 20), Size = seq(size * 0.5, size, size * 1.3) }, more))
end
function Storm.cloud(at: Vector3, size: number, life: number) -- gathers high over a place: that is where the bolt comes from
	for i = 1, 2 do Storm.smoke(at + up(i * 2 - 3), 8, size * 0.6, 2.5, life, { box = V(size, size * 0.15, size), Lifetime = range(life * 0.8, life), Drag = 0, Color = if i == 1 then CLOUD else colors(rgb(96, 100, 118), rgb(44, 46, 60)) }) end
end
-- Where lightning goes into the floor: a fern of light that burns out, soot that stays, sparks and splinters.
function Storm.burn(at: Vector3, size: number, life: number?)
	Kit.floor(at, ID.Soot, size * 0.8, size, 0.06, life or 2.4, WHITE, { bright = 1, high = 0.07 + rng:NextNumber(0, 0.04) })
	Kit.floor(at, ID.Burn, size * 0.5, size * 1.05, 0.05, 0.6, PALE, { bright = 1.7, high = 0.13, close = false, style = Enum.EasingStyle.Quint })
end
function Storm.landing(at: Vector3, size: number, life: number?)
	Storm.burn(at, size * 1.7, life)
	Kit.sparks(at + up(0.5), math.ceil(size * 3 * FX.quality), 26 + size * 3, 0.5, 0.6, HOT, { SpreadAngle = Vector2.new(62, 62), EmissionDirection = Enum.NormalId.Top, Acceleration = up(-60) })
	Kit.debris(at, size * 0.5, 0.2 + size * 0.045, 26 + size, 0.8, rgb(52, 52, 60), { spread = 0.8 })
	Storm.smoke(at + up(0.8), size * 0.9, size * 0.45, size * 1.1, 1, { SpreadAngle = Vector2.new(180, 25) })
	Kit.glow(at + up(1), size * 0.3, size * 0.75, 0.13, colors(PALE, GOLD), { Brightness = 1.6 })
	Kit.light(at + up(3), PALE, 9 + size * 1.4, 2.6, 0.3)
end
local landing = Storm.landing
-- Out of the sky: two or three wires at once and what they do to the floor.
function Storm.sky(at: Vector3, high: number, size: number, life: number, quiet: boolean?)
	local top = at + V(rng:NextNumber(-0.18, 0.18), 1, rng:NextNumber(-0.18, 0.18)) * high
	bolt(top, at, life, { width = math.clamp(high * 0.5, 8, 30), bright = 4 })
	bolt(top + V(rng:NextNumber(-5, 5), 2, rng:NextNumber(-5, 5)), at, life * 0.7, { width = math.clamp(high * 0.36, 6, 22), bright = 2.4 })
	if not quiet then landing(at, size) end
end

-- Scars of light on the skin: they lie on the limbs, always on the side one sees. Gives back what draws them: (how much, how bright)
local LIMBS = {
	{ "RightUpperArm", "RightLowerArm", "Right Arm", 1.5 }, { "LeftUpperArm", "LeftLowerArm", "Left Arm", 1.5 }, { "UpperTorso", "LowerTorso", "Torso", 0.92 }, { "RightUpperLeg", "RightLowerLeg", "Right Leg", 1.35 }, { "LeftUpperLeg", "LeftLowerLeg", "Left Leg", 1.35 },
}
function Storm.scars(character: Model, which: { number }, life: number): ((number, number) -> (), { Part })
	local ropes, holders = {}, {}
	for _, n in which do
		local names = LIMBS[n]
		local a = (character:FindFirstChild(names[1]) or character:FindFirstChild(names[3])) :: BasePart?
		local b = (character:FindFirstChild(names[2]) or a) :: BasePart?
		if not a or not b then continue end
		local rope = Kit.rope(2, a.Position, { texture = ID.Scar, width = math.max(a.Size.X, a.Size.Z) * names[4], life = life, repeats = 0.5, speed = 0, glow = 1, lit = 0, bright = 2, z = 0.1 })
		table.insert(ropes, { rope = rope, a = a, b = b, late = n * 1.3, off = math.max(a.Size.Z, 0.8) * (if n == 3 then 0.6 else 0.72) })
		table.insert(holders, rope.holder)
	end
	return function(grow, bright)
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, r in ropes do
			local a, b = r.a :: BasePart, r.b :: BasePart
			if not a.Parent then continue end
			local top, low = a.CFrame * V(0, a.Size.Y * 0.5, 0), b.CFrame * V(0, -b.Size.Y * 0.5, 0)
			local middle = if a == b then a.Position else (a.CFrame * V(0, -a.Size.Y * 0.5, 0) + b.CFrame * V(0, b.Size.Y * 0.5, 0)) / 2
			local lift = (eye - middle).Unit * r.off
			r.rope.set({ top + lift, middle + lift, low + lift }, grow)
			local beat = (os.clock() * 0.9 + r.late) % 2.6 -- they do not glow evenly: light runs through them like a spasm
			local k = bright * (0.55 + 1.1 * math.exp(-beat * 5) + 0.7 * math.exp(-math.abs(beat - 0.22) * 16))
			for _, beam in r.rope.beams do beam.Brightness = k end
		end
	end, holders
end

-- What he wears ------------------------------------------------------------------------------------------------------------------------
local states: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Storm.swell(character: Model, much: number, time: number) -- more of everything for a while
	local s = states[character]
	if not s then return end
	local mark = os.clock()
	s.goal, s.mark = much, mark
	task.delay(time, function() if s.mark == mark then s.goal = 0 end end)
end
Storm.aura = Kit.aura("bolt", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local rich = FX.quality >= 0.6
	local state = { swell = 0, goal = 0 } :: any
	states[character] = state
	local function limb(...: string): BasePart
		for _, name in { ... } do
			local found = character:FindFirstChild(name)
			if found and found:IsA("BasePart") then return found end
		end
		return root
	end
	local chest = limb("UpperTorso", "Torso")
	local old = chest.Name == "Torso" -- a body of six parts
	local mid = if old then 0 else -0.2
	local arms = { limb("RightLowerArm", "Right Arm"), limb("LeftLowerArm", "Left Arm") }
	local iron = {}
	for i = 1, 2 do iron[i] = keep(Kit.mesh("StormBracer", HIDDEN, 0.1, 1e6)) end
	local cap = keep(Kit.mesh("StormPauldron", HIDDEN, 0.1, 1e6))
	local shoulder = limb("RightUpperArm", "Right Arm")
	local spares = { keep(Kit.mesh("StormRod", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("StormRod", HIDDEN, 0.1, 1e6)) } -- the rods he throws stand on his back
	local draw, holders = Storm.scars(character, { 1, 2, 3 }, 1e6)
	for _, h in holders do keep(h) end
	-- wires that come and go: up between the rods, from the hand to the bracer, from the body into the floor
	local ladder = Storm.wire(1e6, { width = 1.1, bright = 3.4 })
	local leap = Storm.wire(1e6, { bright = 3.2 })
	keep(ladder.holder)
	keep(leap.holder)
	local rag = Kit.carrier(keep, V(2.8, 0.5, 0.8)) -- the cloud lies on his shoulders, behind the neck
	Kit.emitter(rag, { Texture = ID.CloudA, Color = colors(rgb(150, 154, 178), rgb(70, 74, 94)), LightEmission = 0, LightInfluence = 0, Rate = 18 * FX.quality, Lifetime = range(0.9, 1.5), Speed = range(0.2, 0.7), Acceleration = up(0.6), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-24, 24), Size = seq(1.1, 1.9, 2.2), Transparency = seq(1, 0.1, 0.35, 1), ZOffset = -0.2 })
	local tail = Kit.emitter(rag, { Texture = ID.CloudB, Color = CLOUD, LightEmission = 0, LightInfluence = 0.15, Rate = 0, Lifetime = range(0.5, 0.9), Speed = range(0, 0.6), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(1, 2, 2.4), Transparency = seq(0.7, 0.72, 1), ZOffset = -0.6 })
	local dust = Kit.carrier(keep, V(1.6, 2.6, 1))
	Kit.emitter(dust, { Texture = ID.Glow, Color = HOT, LightEmission = 1, LightInfluence = 0, Rate = 9 * FX.quality, Lifetime = range(0.2, 0.45), Speed = range(4, 11), SpreadAngle = Vector2.new(180, 180), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = seq(0.16, 0), Squash = seq(1.7), Brightness = 4, Drag = 2, Acceleration = up(-14) })
	local climb, nextLeap, ends, foot, last = 0, 0.6, 0, 1, root.Position
	return function(dt, t)
		state.swell += (state.goal - state.swell) * math.min(dt * 9, 1)
		local much, grow = state.swell, smooth(0.1, 0.55, t)
		local arrive = 1 - smooth(0, 0.6, t)
		for i, part in iron do
			local arm = arms[i]
			local cf = arm.CFrame * C(0, if arm.Name == "Right Arm" or arm.Name == "Left Arm" then -0.42 else -0.06, 0) * A(0, if i == 1 then -math.pi / 2 else math.pi / 2, 0) -- the keel looks away from the body
			Kit.put(part, cf * C(0, 0, -3 * arrive), V(0.55, 0.52 + 0.02 * much, 0.55) * (0.3 + 0.7 * grow))
		end
		Kit.put(cap, shoulder.CFrame * C(0.02 + 2 * arrive, if old then 0.52 else 0.34, 0) * A(0, -math.pi / 2, 0) * A(-0.14, 0, 0), V(0.92, 0.72, 0.95) * (0.3 + 0.7 * grow))
		local tips, bases = {}, {}
		for i, part in spares do
			local side = if i == 1 then 1 else -1
			local size = 3 * grow + 0.01
			local cf = chest.CFrame * C(side * 0.3, 0.1 + mid + 2 * arrive, 0.74) * A(0.16, 0, -side * 0.5) * C(0, size * 0.34, 0)
			Kit.put(part, cf, V(size * 1.35, size, size * 1.35))
			bases[i], tips[i] = cf * V(0, -0.06 * size, 0), cf * V(0, 0.48 * size, 0)
		end
		draw(grow, 1.5 + 1.6 * math.min(much, 1.4))
		-- the current climbs from the feet of the rods to their tips and tears off
		climb = (climb + dt * (1.1 + much)) % 1.35
		if climb < 1 and grow > 0.9 then
			ladder.set(bases[1]:Lerp(tips[1], climb), bases[2]:Lerp(tips[2], climb))
			ladder.show(0)
			if rng:NextNumber() < dt * 22 then ladder.jump() end
		else
			ladder.show(1)
		end
		if t > nextLeap then
			nextLeap = t + rng:NextNumber(0.35, 1.3) / (1 + 2 * much)
			ends = t + rng:NextNumber(0.07, 0.14)
			local what = rng:NextInteger(1, 4)
			if what == 1 and math.abs(Kit.ground(root.Position).Y - root.Position.Y + 3) < 1 then -- into the floor
				local hand = Kit.palm(limbs[if rng:NextNumber() < 0.5 then "right" else "left"])
				local spot = V(hand.X, root.Position.Y - 2.95, hand.Z) + around(rng:NextNumber(0, TAU), rng:NextNumber(0.6, 2.2))
				leap.set(hand, spot)
				Kit.floor(spot, ID.Burn, 1, 2, 0.05, 0.5, PALE, { bright = 1.3, high = 0.12 })
			elseif what == 2 then
				leap.set(tips[1], cap.Position + up(0.6))
			elseif what == 3 then
				leap.set(cap.Position + up(0.3), iron[1].Position)
			else
				leap.set(tips[2], iron[2].Position)
			end
			leap.jump()
		end
		leap.show(if t < ends then 0 else 1)
		rag.CFrame = chest.CFrame * C(0, 0.85 + mid, 0.95)
		dust.CFrame = root.CFrame
		local fast = (root.AssemblyLinearVelocity * FLAT).Magnitude > 4
		tail.Rate = if fast then 16 * FX.quality else 0
		if ((root.Position - last) * FLAT).Magnitude > 4.6 then -- every step leaves a burn, now and then a spark jumps back to it
			last, foot = root.Position, -foot
			local at = V(root.Position.X, root.Position.Y - 2.95, root.Position.Z) + root.CFrame.RightVector * 0.6 * foot
			if math.abs(Kit.ground(root.Position).Y - at.Y) < 0.6 then
				Kit.floor(at, ID.Burn, 1, 2.7, 0.05, 0.7, PALE, { bright = 1.4, high = 0.12 })
				Kit.sparks(at + up(0.2), 3, 12, 0.22, 0.3, HOT, { EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60) })
				if rich then bolt(at, limbs[if foot > 0 then "rightFoot" else "leftFoot"].Position + up(1), 0.12, { width = 1.4 }) end
			end
		end
	end
end)

function Storm.entrance(character: Model, root: BasePart) -- a bolt comes down and he stands where it went in
	local floor = Kit.ground(root.Position)
	Storm.cloud(floor + up(26), 16, 1.6)
	Storm.sky(floor, 40, 9, 0.4)
	for i = 1, 5 do bolt(floor + up(0.3), floor + around(i / 5 * TAU, rng:NextNumber(6, 9), 0.3), 0.28, { width = 3 }) end
	Storm.swell(character, 1.4, 0.8)
	Kit.shake(floor, 2, 0.4)
	Kit.sound(root, "StormCall", 0.9, 1.1)
end

function Storm.charge(character: Model, root: BasePart, slot: string, time: number)
	Storm.swell(character, if slot == "ult" then 1.8 else 1.1, time + 0.2)
	local floor = Kit.ground(root.Position)
	Kit.sound(root, "StormSpark", 0.8, if slot == "ult" then 0.8 elseif slot == "skill" then 1.5 else 1.1)
	if slot == "skill" then return end
	local many = if slot == "ult" then 6 else 3
	for i = 1, many do -- the current crawls over the floor to him
		task.delay(time * 0.7 * (i - 1) / many, function()
			if not root.Parent then return end
			local from = Kit.ground(root.Position) + around(i * 2.4, rng:NextNumber(4, if slot == "ult" then 9 else 6), 0.25)
			bolt(from, floor + up(0.25), 0.16, { width = 2 })
			Kit.floor(from, ID.Burn, 1, 2.4, 0.05, 0.4, PALE, { bright = 1.2 })
		end)
	end
end

function Storm.swing(root: BasePart, index: number)
	Kit.slashes(root, index, rgb(255, 224, 150), 0.85)
	Kit.sound(root, "Whoosh", 0.6, 1 + index * 0.08)
end
function Storm.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then return end
	look = look.Unit
	local side = look:Cross(up(1))
	local fist = root.Position + look * 2 + up(0.6)
	if index < 4 then
		for i = -1, 1 do if i ~= 0 or index == 3 then bolt(fist, fist + look * rng:NextNumber(5, 7) + side * i * 2.2 + up(rng:NextNumber(-1.4, 1.4) + (if index == 3 then 2 else 0)), 0.17, { width = 2.6 }) end end
		Kit.sparks(fist + look * 3, 7, 30, 0.35, 0.3, HOT)
		Kit.sound(root, "StormHit", if index == 3 then 0.8 else 0.5, 1.1)
	else -- the last one brings the sky down
		local at = Kit.ground(root.Position + look * 6)
		Storm.sky(at, 34, 7, 0.26)
		Kit.shake(at, 1.6, 0.3)
		Kit.sound(root, "StormCall", 0.7, 1.35)
	end
end

-- R. The rod ------------------------------------------------------------------------------------------------------------------------------
local ROD = 6.4
local THICK = V(1.7, 1, 1.7) * ROD
function Storm.cast.wave(c: any)
	local p = c.p
	local root = Kit.rootOf(c.data.target)
	local hand = Kit.palm(Kit.limbs(c.character).right)
	local rod = Kit.mesh("StormRod", HIDDEN, ROD, p.fly + p.stay + 1.6)
	local wire = Storm.wire(p.fly + p.stay + 1.5, { width = 2.2 })
	wire.show(1)
	local s = { rod = rod, wire = wire, root = root, foot = c.at :: Vector3, over = false } :: any
	c.shaft = s
	local off = if root then root.CFrame:ToObjectSpace(CFrame.lookAlong(root.Position, c.look)) else C()
	function s.stands(): CFrame -- in his back, leaning to where it came from; or in the floor
		if root and root.Parent then return root.CFrame * off * C(0, 0.6, 0.2) * A(0.62, 0, 0.12) * C(0, ROD * 0.26, 0) end
		return CFrame.lookAlong(s.foot, c.look) * A(0.2, 0, 0) * C(0, ROD * 0.4, 0)
	end
	function s.top(): Vector3 return s.stands() * V(0, ROD * 0.5, 0) end
	Kit.sound(c.root, "StormRod", 1, 1)
	local trail = 0
	during(p.fly, function(t)
		local goal = if root and root.Parent then root.Position else s.foot
		local at = hand:Lerp(goal, t)
		local way = (goal - hand)
		way = if way.Magnitude > 0.1 then way.Unit else c.look
		Kit.put(rod, Kit.upright(at - way * ROD * 0.3, -way, up(1)) * A(0, t * 14, 0), THICK)
		if t - trail > 0.18 then
			trail = t
			bolt(at - way * 3, at - way * 7 + V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)), 0.16, { width = 1.8 })
		end
	end, function()
		if s.over then return end
		local at = if root and root.Parent then root.Position else s.foot
		Kit.sparks(at, 14, 34, 0.45, 0.4, HOT)
		Kit.star(at, 5, 0.14, colors(PALE))
		s.unmark = Kit.mark(root or s.foot, p.radius, p.stay, GOLD, PALE) -- here the bolt will come down
		if root then Kit.debris(at, 3, 0.25, 18, 0.5, rgb(60, 60, 70)) else landing(s.foot, 3) end
		Kit.shake(at, 0.9, 0.2)
		local draw, holders = nil, {}
		if root and c.data.target.Parent then draw, holders = Storm.scars(c.data.target, { 1, 2, 3 }, p.stay + 1) end
		local nextJump, off2 = 0, 0
		local born = os.clock()
		during(p.stay + 1, function()
			if s.over then return end
			if s.fall then -- nobody has called the bolt
				local k = math.min((os.clock() - s.fall) / 0.6, 1)
				Kit.put(rod, s.stands() * C(0, -1.5 * k, 1.5 * k) * A(1.2 * k, 0, 0), THICK * (1 - 0.6 * k))
				rod.Transparency = k
				wire.show(1)
				return
			end
			local now = os.clock() - born
			Kit.put(rod, s.stands() * A(0, 0, 0.09 * math.exp(-now * 7) * math.sin(now * 60)), THICK)
			if draw then draw(smooth(0, 0.3, now), 1.2) end
			if now > nextJump then -- it wants to have the sky: feelers go up from its tip
				nextJump, off2 = now + rng:NextNumber(0.18, 0.5), now + 0.1
				local top = s.top()
				wire.set(top, top + V(rng:NextNumber(-2, 2), rng:NextNumber(2.5, 5), rng:NextNumber(-2, 2)))
				wire.jump()
			end
			wire.show(if now < off2 then 0 else 1)
		end, function()
			rod:Destroy()
			for _, h in holders do h:Destroy() end
		end)
		s.holders = holders
	end)
end
function Storm.cue.wave(c: any, what: string)
	local s = c.shaft
	if not s then return end
	if what == "out" then
		s.fall = os.clock()
		if s.unmark then s.unmark() end
		for _, h in s.holders or {} do h:Destroy() end
		return
	end
	local p = c.p
	Storm.swell(c.character, 1.4, 0.5)
	local above = (if s.root and s.root.Parent then s.root.Position else s.foot) + up(30)
	Storm.cloud(above, 17, 1.5)
	during(p.call - 0.03, function(t) -- the sky answers: from above and from the rod they grow towards each other
		if rng:NextNumber() < 0.35 then
			local top = s.top()
			bolt(top, top:Lerp(above, 0.12 + 0.3 * t) + V(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), 0.09, { width = 2.4 })
			bolt(above, above:Lerp(top, 0.15 + 0.3 * t) + V(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6)), 0.1, { width = 5 })
		end
	end, function()
		local top = s.top()
		local floor = Kit.ground(if s.root and s.root.Parent then s.root.Position else s.foot + up(2))
		s.over = true
		if s.unmark then s.unmark() end
		s.wire.holder:Destroy()
		for _, h in s.holders or {} do h:Destroy() end
		bolt(above + up(6), top, 0.5, { width = 20, bright = 4.5 })
		bolt(above + V(4, 3, -3), top, 0.36, { width = 14, bright = 3 })
		bolt(above + V(-5, 3, 2), top, 0.24, { width = 14, bright = 3 })
		landing(floor, p.radius * 1.35, 3)
		for i = 1, 6 do bolt(floor + up(0.3), floor + around(i / 6 * TAU + 0.4, p.radius * rng:NextNumber(0.8, 1.1), 0.3), 0.3, { width = 3.4 }) end
		for _, root in Kit.near(floor, p.radius, c.character, 5) do if root ~= s.root then bolt(top, root.Position, 0.3) end end
		-- the iron does not survive it
		local pieces = s.rod
		pieces.Material, pieces.Color, pieces.TextureID = Enum.Material.Neon, PALE, ""
		local cf = s.stands()
		during(0.35, function(t) Kit.put(pieces, cf, THICK * (1 + 0.1 * t)) pieces.Transparency = t end, function() pieces:Destroy() end)
		Kit.shake(floor, 3.2, 0.5)
		Kit.sound(floor, "StormCall", 1.5, 1)
	end)
end

-- T. The drums ---------------------------------------------------------------------------------------------------------------------------------
local DRUMS = { V(-4.7, 0.9, 1.2), V(0, 5.3, 2.4), V(4.7, 0.9, 1.2) }
local SKIN = 3.5
function Storm.cast.rain(c: any)
	local p, root = c.p, c.root :: BasePart
	local life = p.stay * 3 + 1.5
	local s = { parts = {}, wires = {}, hit = {}, over = nil :: number?, seat = root.CFrame } :: any
	c.band = s
	for i = 1, 3 do
		s.parts[i] = Kit.mesh("StormDrum", HIDDEN, 0.1, life)
		if i < 3 then s.wires[i] = Storm.wire(life, { width = 2.6 }) end
	end
	local born = os.clock()
	local flick = 0
	during(life - 0.2, function(_, dt)
		if s.done then return end
		local now = os.clock() - born
		if root.Parent then s.seat = CFrame.lookAlong(s.seat.Position:Lerp(root.Position, math.min(dt * 14, 1)), s.seat.LookVector:Lerp((root.CFrame.LookVector * FLAT).Unit, math.min(dt * 10, 1))) end
		local out = if s.over then smooth(0, 0.35, os.clock() - s.over) else 0
		for i, part in s.parts do
			local come = 1 - (1 - math.min(math.max(now + 0.12 - i * 0.03, 0) / 0.16, 1)) ^ 3
			local since = if s.hit[i] then os.clock() - s.hit[i] else 9
			local dent = math.exp(-since * 9) * math.cos(since * 38)
			local used = if s.hit[i] then smooth(0.35, 0.8, since) else 0
			local cf = s.seat * C(DRUMS[i] * (0.4 + 0.6 * come) + up(0.22 * math.sin(now * 2.4 + i * 2))) * A(if i == 2 then -0.5 else 0, -DRUMS[i].X * 0.13, 0) * C(0, 0, -1.1 * dent)
			local size = SKIN * come * (1 - math.max(used, out)) + 0.01
			Kit.put(part, cf, V(size * (1 + 0.2 * dent), size * (1 + 0.2 * dent), size * (1 - 0.35 * dent)))
			if i < 3 then
				local w = s.wires[i]
				w.set(part.Position, s.parts[i + 1].Position)
				local lit = not s.over and not (s.hit[i] and since > 0.4) and come == 1
				w.show(if lit and math.sin(now * 23 + i * 9) * math.sin(now * 7.7 + i) > 0.25 then 0.1 else 1)
			end
		end
		flick += dt
		if flick > 0.07 then
			flick = 0
			for _, w in s.wires do w.jump() end
		end
	end, function()
		for _, part in s.parts do part:Destroy() end
		for _, w in s.wires do w.holder:Destroy() end
	end)
	Kit.sound(root, "StormSpark", 0.7, 0.9)
end
function Storm.cue.rain(c: any, what: string, n: number?, list: { Model }?)
	local s, p, root = c.band, c.p, c.root :: BasePart
	if not s then return end
	if what == "still" then
		s.over = os.clock()
		task.delay(0.5, function()
			s.done = true
			for _, part in s.parts do part:Destroy() end
			for _, w in s.wires do w.holder:Destroy() end
		end)
		return
	end
	local i = n :: number
	s.hit[i] = os.clock()
	Storm.swell(c.character, 1.2, 0.3)
	local at = Kit.ground(root.Position)
	local drum = (s.seat * C(DRUMS[i])).Position
	Kit.sound(root, "StormDrum", 1.3, 1.12 - 0.1 * i)
	Kit.shake(at, 1.4 + 0.7 * i, 0.35)
	Kit.sparks(drum, 14, 32, 0.4, 0.4, HOT)
	Kit.star(drum, 5, 0.12, colors(PALE))
	bolt(drum, root.Position, 0.2, { width = 3 })
	if i == 1 then -- the air itself is thrown away from him, forks run over the floor
		Storm.smoke(at + up(1), 16, 3.4, p.radius * 4.4, 0.8, { SpreadAngle = Vector2.new(180, 6), EmissionDirection = Enum.NormalId.Front, Drag = 4 })
		for k = 1, 9 do
			local out = around(k / 9 * TAU + rng:NextNumber(-0.2, 0.2), p.radius * rng:NextNumber(0.75, 1))
			bolt(at + up(0.35), at + out + up(0.35), 0.32, { width = 4.4 })
			task.delay(0.05, Storm.burn, at + out * 0.9, 4, 1.6)
		end
	elseif i == 2 then -- from below: whoever stands there is thrown up
		for _, target in list or {} do
			local r = Kit.rootOf(target)
			if not r then continue end
			local floor = Kit.ground(r.Position)
			Storm.landing(floor, 4.5, 2)
			for k = 1, 3 do bolt(floor + around(k * 2.1, 1.4), floor + around(k * 2.1 + 0.8, 1.6, 9), 0.34, { width = 4 }) end
			during(p.air, function() if rng:NextNumber() < 0.1 and r.Parent then bolt(r.Position + up(1.5), r.Position + around(rng:NextNumber(0, TAU), 2.6, -1), 0.1, { width = 1.7 }) end end)
		end
		Storm.smoke(at + up(0.6), 14, 3, 20, 0.9, { box = V(p.radius * 1.4, 0.4, p.radius * 1.4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16) })
	else -- and from above
		Storm.cloud(at + up(30), 26, 1.3)
		task.delay(p.strike - 0.03, function()
			for k, target in list or {} do
				local r = Kit.rootOf(target)
				if not r then continue end
				local floor = Kit.ground(r.Position)
				bolt(at + up(30) + around(k * 1.3, 6), r.Position, 0.42, { width = 15, bright = 4 })
				bolt(at + up(30) + around(k * 1.3 + 1, 5), floor, 0.26, { width = 13, bright = 2.6 })
				landing(floor, 6, 2.6)
			end
			if #(list or {}) == 0 then Storm.sky(at + s.seat.LookVector * 9, 30, 6, 0.35) end
			Kit.sound(at, "StormCall", 1.2, 1.15)
			Kit.shake(at, 3, 0.4)
		end)
	end
end

-- G. The dash -------------------------------------------------------------------------------------------------------------------------------------
function Storm.cast.skill(c: any)
	local p, points, list = c.p, c.data.points :: { Vector3 }, c.data.list :: { Model }
	local stop = c.data.time :: number
	local over = stop + p.wait
	Storm.swell(c.character, 1.7, over)
	Kit.sound(c.root, "StormDash", 1.2, 1)
	local born = os.clock()
	for i = 2, #points do
		task.delay((i - 2) * p.leg, function()
			local a, b = points[i - 1], points[i]
			FX.afterimage(c.character, GOLD)
			-- his way stays in the air as a wire that hardly glows until he stands
			local left = over - (os.clock() - born)
			local w = Storm.wire(left + 0.3, { width = 5.5, bright = 3.4 })
			w.set(a, b)
			local flick = 0
			during(left + 0.26, function(t, dt)
				local s = t * (left + 0.26)
				flick += dt
				if flick > 0.08 then
					flick = 0
					w.jump()
				end
				w.show(if s < 0.1 then 0 elseif s < left then 0.62 else smooth(left + 0.08, left + 0.26, s))
			end)
			local floor = Kit.ground(b)
			Storm.burn(floor, 5, 2)
			Kit.sparks(b, 8, 30, 0.4, 0.35, HOT)
			Kit.shake(b, 0.5, 0.1)
		end)
	end
	for i, target in list do -- they do not know it yet
		local r = Kit.rootOf(target)
		if not r then continue end
		task.delay(i * p.leg, function()
			local draw, holders = Storm.scars(target, { 1, 2, 3 }, over + 0.2)
			during(math.max(over - i * p.leg, 0.05), function(t) draw(smooth(0, 0.3, t), 1 + t) end, function() for _, h in holders do h:Destroy() end end)
		end)
	end
	task.delay(over, function()
		for i, target in list do
			local r = Kit.rootOf(target)
			if not r then continue end
			for k = 1, 3 do
				local out = V(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 0.8), rng:NextNumber(-1, 1)).Unit * 4.4
				bolt(r.Position - out, r.Position + out, 0.24, { width = 4 })
			end
			landing(Kit.ground(r.Position), 4.5, 2)
			Kit.star(r.Position, 5, 0.13, colors(PALE))
			if i <= 3 then Kit.sound(r, "StormHit", 1, 1.1 - i * 0.08) end
		end
		if #list > 0 then
			Kit.sound(points[#points], "StormClash", 0.9, 1.2)
			Kit.shake(points[#points], 2.2, 0.35)
		end
	end)
end

-- Z. Plus and minus ----------------------------------------------------------------------------------------------------------------------------------
local COLD = rgb(176, 208, 255)
function Storm.cast.four(c: any)
	local p, list, at = c.p, c.data.list :: { Model }, c.at :: Vector3
	local time = p.wait + p.pull
	c.meet = at
	Kit.sound(at, "StormPull", 1.2, 1)
	local people = {}
	for i, target in list do
		local r = Kit.rootOf(target)
		if r then table.insert(people, { root = r, plus = i % 2 == 1 }) end
	end
	local rod: MeshPart? = nil
	if #people < 2 then -- the other side is an iron rod
		rod = Kit.mesh("StormRod", HIDDEN, 7, time + 1.2)
		table.insert(people, { plus = #people == 0, spot = at + up(3.4) })
	end
	for _, one in people do
		local color = if one.plus then PALE else COLD
		one.sign = Kit.spot(HIDDEN, 0.2, time + 0.4)
		Kit.burst(one.sign, 1, { Texture = if one.plus then ID.Plus else ID.Minus, Color = colors(color), LightEmission = 1, LightInfluence = 0, Brightness = 2.6, Lifetime = range(time), Speed = range(0), Size = seq(5, 2.5, 2.7, 2.9, 1.6), Transparency = seq(0.6, 0, 0, 0, 0), LockedToPart = true, ZOffset = 2 })
		if one.root then
			Kit.sparks(one.root.Position, 8, 20, 0.4, 0.4, colors(WHITE, color))
			Kit.mark(one.root, 5, time, if one.plus then GOLD else COLD, WHITE)
		end
	end
	local function where(one: any): Vector3 return if one.root and one.root.Parent then one.root.Position else one.spot or at + up(3) end
	local links = {}
	for i = 1, #people - 1 do table.insert(links, { a = people[i], b = people[i + 1], w = Storm.wire(time + 0.05, { width = 3.6 }) }) end
	if #people > 2 then table.insert(links, { a = people[#people], b = people[1], w = Storm.wire(time + 0.05, { width = 3.6 }) }) end
	Kit.field(C(at + up(3)), V(p.radius * 1.5, 5, p.radius * 1.5), 40 * FX.quality, time - 0.3, { Color = HOT, Size = seq(0.22, 0.1), Speed = range(0.4, 1.5), Lifetime = range(0.3, 0.5) })
	local flick = 0
	during(time, function(t, dt)
		local s = t * time
		for _, one in people do one.sign.CFrame = C(where(one) + up(if one.root then 4.4 else 5.4)) end
		if rod then Kit.put(rod, CFrame.lookAlong(at + up(3.2 - 5 * (1 - math.min(s / 0.12, 1))), c.look), 7) end
		flick += dt
		if flick > 0.06 then
			flick = 0
			for _, l in links do l.w.jump() end
		end
		for i, l in links do
			l.w.set(where(l.a), where(l.b))
			l.w.show(if s > 0.12 and math.sin(s * 31 + i * 4) > 0.5 - 1.6 * s / time then 0 else 1)
		end
		if s > p.wait then
			for _, one in people do
				if one.root and rng:NextNumber() < 0.4 then Kit.sparks(one.root.Position, 2, 6, 0.4, 0.3, colors(WHITE, if one.plus then GOLD else COLD)) end
			end
		end
	end, function() if rod then task.delay(0.35, function() rod:Destroy() end) end end)
end
function Storm.cue.four(c: any)
	local at = (c.meet or c.at) :: Vector3
	local mid = at + up(3.4)
	Kit.star(mid, 9, 0.14, colors(PALE))
	for i = 1, 10 do bolt(mid, mid + around(i / 10 * TAU, rng:NextNumber(7, 11), rng:NextNumber(-3, 6)), 0.32, { width = 4.6 }) end
	landing(at, 9, 2.8)
	Kit.sparks(mid, 34, 52, 0.55, 0.55, HOT)
	Kit.shake(at, 3.2, 0.45)
	Kit.sound(at, "StormClash", 1.4, 1)
end

-- B. The cage -----------------------------------------------------------------------------------------------------------------------------------------
function Storm.cast.five(c: any)
	local p, at = c.p, c.at :: Vector3
	local count, life = p.count, p.fall + p.time + p.shut
	local s = { rods = {}, wires = {}, tops = {} } :: any
	c.cage = s
	Storm.cloud(at + up(26), 22, 1.4)
	Kit.sound(at, "StormCage", 1.3, 1)
	local HIGH = 10
	for i = 1, count do
		local foot = Kit.ground(at + around(i / count * TAU, p.radius) + up(3))
		s.tops[i] = foot + up(HIGH * 0.8)
		local rod = Kit.mesh("StormRod", HIDDEN, HIGH, life + 1)
		s.rods[i] = rod
		local lean = A(rng:NextNumber(-0.08, 0.08), i, rng:NextNumber(-0.08, 0.08))
		local late = (i - 1) * 0.05
		local fallen = false
		during(life + 0.8, function(t)
			local now = t * (life + 0.8)
			local k = math.clamp((now - late) / 0.2, 0, 1)
			local sink = smooth(life + 0.15, life + 0.75, now)
			Kit.put(rod, C(foot + up(HIGH * 0.38 + 34 * (1 - k) - HIGH * 0.9 * sink)) * lean, V(HIGH * 1.8, HIGH, HIGH * 1.8))
			if k == 1 and not fallen then
				fallen = true
				landing(foot, 3.2, life)
				Kit.shake(foot, 0.7, 0.12)
			end
		end, function() rod:Destroy() end)
	end
	for i = 1, count do
		for n = 1, if FX.quality < 0.6 then 1 else 2 do
			local w = Storm.wire(life + 0.2, { width = 3.8, bright = 2.6 })
			w.show(1)
			table.insert(s.wires, { w = w, i = i, n = n })
		end
	end
	local flick = 0
	during(life, function(t, dt)
		local now = t * life
		if now < p.fall - 0.05 then return end
		flick += dt
		local jumps = flick > 0.075
		if jumps then flick = 0 end
		for _, x in s.wires do
			local a, b = s.tops[x.i], s.tops[x.i % count + 1]
			local h = if x.n == 1 then -0.6 - 1.6 * ((now * 0.8 + x.i * 0.37) % 1) else -5.6 + 1.7 * ((now * 0.9 + x.i * 0.61) % 1)
			x.w.set(a + up(h), b + up(h))
			if jumps and rng:NextNumber() < 0.6 then x.w.jump() end
			local shine = math.sin(now * 13 + x.i * 2.3 + x.n) * math.sin(now * 5.1 + x.i)
			x.w.show(if s.ends then 0 elseif shine > -0.35 then 0 else 0.55)
		end
	end, function() for _, x in s.wires do x.w.holder:Destroy() end end)
end
function Storm.cue.five(c: any, what: string, target: Model?)
	local s, p, at = c.cage, c.p, c.at :: Vector3
	if not s then return end
	if what == "zap" then
		local r = Kit.rootOf(target)
		if not r then return end
		local near = table.clone(s.tops)
		table.sort(near, function(a, b) return (a - r.Position).Magnitude < (b - r.Position).Magnitude end)
		for i = 1, 2 do bolt(near[i], r.Position, 0.3, { width = 4.4, bright = 4 }) end
		Kit.sparks(r.Position, 14, 34, 0.45, 0.4, HOT)
		Storm.burn(Kit.ground(r.Position), 4, 1.6)
		Kit.sound(r, "StormZap", 1.1, 1)
		return
	end
	s.ends = true
	task.delay(p.shut, function()
		local mid = at + up(2.5)
		for _, top in s.tops do bolt(top, mid, 0.34, { width = 6, bright = 4 }) end
		for i = 1, 5 do bolt(mid, at + around(i / 5 * TAU, p.radius * 0.8, 0.3), 0.3, { width = 4 }) end
		landing(at, 10, 2.4)
		Kit.shake(at, 2.6, 0.4)
		Kit.sound(at, "StormClash", 1.2, 0.9)
	end)
end

-- X. See ThunderFX
Storm.cast.ult, Storm.cue.ult = module("ThunderFX").bind(Storm)
return Storm
