-- The demon on the screen: horns, black armour with a heart that beats in the crack of the breast, six wet tendrils full of violet light on the back that open in his powers; the huge arm, the heart in his hand,
-- the gates, the burning thread, his true form with four arms; also his plain blows. No circles and no red light on the floor: he is black, and only what is alive in him glows.
-- What it does to people is decided by HeroFiend after the same times; the ultimate is in DrownFX. Shapes: src/fiend_meshes.py, pictures: src/fiend_textures.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves = module("HeroKit"), module("CombatMoves")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local PALE, MAIN, DEEP, BLACK = rgb(222, 180, 255), rgb(150, 44, 255), rgb(62, 10, 128), rgb(14, 8, 20)
local SKIN = if ID.VoidSkin == "" then {} else { TextureID = ID.VoidSkin } -- the shapes of his powers are violet inside, his own body stays black and red
local HOT = colors(PALE, MAIN, DEEP)
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local Fiend = { cast = {}, cue = {}, early = 0.26 }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end
local function flat(way: Vector3, other: Vector3): Vector3
	way *= FLAT
	return if way.Magnitude > 0.05 then way.Unit else other
end
local function unit(way: Vector3, other: Vector3): Vector3 return if way.Magnitude > 0.01 then way.Unit else other end

-- What all of it is made of ----------------------------------------------------------------------------------------------------------
-- Something that bends by itself between two places: one beam, so there are no joints to be seen. layers: { texture, width, props }
local function facing(at: Vector3, way: Vector3): CFrame -- a beam leaves an attachment along its X axis
	local side = way:Cross(if math.abs(way.Y) < 0.95 then Kit.UP else Vector3.xAxis).Unit
	return CFrame.fromMatrix(at, way, side:Cross(way), side)
end
local function band(life: number, layers: { any }): any
	local holder = Kit.spot(HIDDEN, 0.2, life)
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent, to.Parent = holder, holder
	local beams = {}
	for i, layer in layers do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = from, to, layer[1], Enum.TextureMode.Stretch, 1, 0
		b.FaceCamera, b.Segments, b.LightEmission, b.LightInfluence, b.Brightness, b.Color, b.Transparency = true, if FX.quality < 0.6 then 12 else 22, 0, 0.1, 1.6, colors(Color3.new(1, 1, 1)), NumberSequence.new(0)
		for key, value in layer[3] or {} do (b :: any)[key] = value end
		b.Parent = holder
		beams[i] = { beam = b, wide = layer[2] }
	end
	local r = { holder = holder, beams = beams }
	-- leaves `a` along `out`, arrives at `b` along `way`; k: how wide it is now, bend: how much it swings out
	function r.set(a: Vector3, out: Vector3, b: Vector3, way: Vector3, k: number?, bend: number?)
		if not holder.Parent then return end
		holder.CFrame = C(a)
		from.WorldCFrame, to.WorldCFrame = facing(a, out), facing(b, way)
		local far = (b - a).Magnitude * (bend or 1)
		for _, x in beams do
			x.beam.CurveSize0, x.beam.CurveSize1 = far * 0.52, far * 0.42
			x.beam.Width0, x.beam.Width1 = x.wide * (k or 1), x.wide * (k or 1)
		end
	end
	return r
end
-- A tendril: a wet skin that can be seen through, bright liquid in it that runs to the point. Two shapes on the same row of bones (src/tendril_meshes.py), laid along a curve.
local LIQUID, LIGHT = MAIN, PALE
local KINDS = { coil = { "FiendCoil", 14, 0.5 }, lash = { "FiendLash", 14, 0.33 }, great = { "FiendGreat", 26, 0.85 } } -- shape, bones, how thick
local function rig(name: string, joints: number, life: number, props: { [string]: any }): any
	local part = Kit.mesh(name, HIDDEN, 1, life, props)
	local r = { part = part, bones = {}, rest = {} }
	for i = 1, joints do
		local bone = part:FindFirstChild(string.format("%sJoint%02d", name, i), true)
		if not bone then -- the shapes are not in this place yet
			part:Destroy()
			return nil
		end
		r.bones[i] = bone
	end
	for i, bone in r.bones do
		local rest = (bone :: any).CFrame
		local above = bone.Parent
		while above and above ~= part do
			if above:IsA("Bone") then rest = above.CFrame * rest end
			above = above.Parent
		end
		r.rest[i] = rest
	end
	return r
end
local function lay(r: any, frames: { CFrame }) -- every bone goes to its place on the curve; a bone hangs on the part or on the bone before it
	local part = r.part
	if not part.Parent then return end
	part.CFrame = frames[1] -- so that it is not left out while its bones are in the picture
	local now = {}
	for i, bone in r.bones do
		local goal = frames[i] * r.rest[i].Rotation
		local above = if i > 1 and bone.Parent == r.bones[i - 1] then now[i - 1] else frames[1] * (r.rest[i] * bone.CFrame:Inverse())
		bone.Transform = (above * bone.CFrame):Inverse() * goal
		now[i] = goal
	end
end
function Fiend.tendril(kind: string, life: number): any
	local row = KINDS[kind] :: any
	local name, joints, thick = row[1], row[2], row[3]
	local clear = if FX.quality < 0.6 then 0 else 0.28
	local skin = rig(name, joints, life, { Transparency = clear, Reflectance = 0.06 })
	if not skin then return band(life, { { ID.FiendArm, thick * 2, { Brightness = 1.25 } } }) end
	local core = if FX.quality < 0.6 then nil else rig(name .. "Core", joints, life, Kit.with({ TextureID = "" }, Kit.neon(LIQUID)))
	local holder = Instance.new("Folder")
	holder.Name, holder.Parent = "Tendril", workspace
	skin.part.Parent = holder
	if core then core.part.Parent = holder end
	local clots = {} -- brighter clots that swim along in it
	for i = 1, if core then 2 else 0 do
		local clot = FX.anchor(HIDDEN, Vector3.one * 0.1, life)
		clot.Shape, clot.Material, clot.Color, clot.Transparency, clot.Parent = Enum.PartType.Ball, Enum.Material.Neon, LIQUID, 0, holder
		clots[i] = clot
	end
	module("Later"):AddItem(holder, life)
	local r = { holder = holder, frames = {}, phase = rng:NextNumber(0, 6) }
	-- as the ropes: leaves `a` along `out`, arrives at `b` along `way`. k below 1: a part of it is still in his back
	-- coil: from b on it winds round `at`: { at, r, share (of its length that gets there), turns, rise, tight (0..1) }
	function r.set(a: Vector3, out: Vector3, b: Vector3, way: Vector3, k: number?, bend: number?, coil: any?)
		if not holder.Parent then return end
		local clock, slide = os.clock(), 1 - math.min(k or 1, 1)
		local share, ahead, aside = 1, way, way
		if coil then -- it passes him on the right and goes on round him
			share, ahead = coil.share, flat(way, out)
			aside = ahead:Cross(up(1))
			b, way = coil.at + aside * coil.r - up(coil.rise * 0.5), ahead
		end
		local far = (b - a).Magnitude * (bend or 1)
		local p1, p2 = a + out * far * 0.52, b - way * far * 0.42
		local side = out:Cross(if math.abs(out.Y) < 0.95 then Kit.UP else Vector3.xAxis).Unit
		local frames = r.frames
		local function point(t: number): Vector3
			if t > share then
				local u = (t - share) / (1 - share)
				local angle, wide = u * coil.turns * TAU, coil.r * (1 - 0.18 * u)
				return coil.at + aside * math.cos(angle) * wide + ahead * math.sin(angle) * wide + up(coil.rise * (u - 0.5))
			end
			t /= share
			local s = 1 - t
			local ripple = math.sin(t * 8 - clock * 3.2 + r.phase) * 0.2 * t * thick * 2
			return a * s ^ 3 + p1 * 3 * s * s * t + p2 * 3 * s * t * t + b * t ^ 3 + side * ripple
		end
		for i = 1, joints do
			local t = math.max((i - 1) / (joints - 1) - slide, 0)
			local at = point(t)
			local along = unit(if t < 0.98 then point(t + 0.02) - at else at - point(t - 0.02), out)
			side = unit(side - along * side:Dot(along), side) -- carried along, so that it never twists
			frames[i] = CFrame.fromMatrix(at, side, along)
		end
		lay(skin, frames)
		if core then lay(core, frames) end
		for i, clot in clots do
			local t = (clock * 0.42 + r.phase + i / #clots) % 1
			local size = thick * 0.8 * math.sin(math.pi * math.min(t * 1.15 + 0.08, 1)) * (1 - slide)
			clot.Size = Vector3.one * math.max(size, 0.05)
			clot.CFrame = if slide > 0.6 then HIDDEN else C(point(t * 0.86))
		end
	end
	function r.clear(k: number) -- 1: not to be seen
		skin.part.Transparency = math.max(clear, k)
		for _, x in { if core then core.part else skin.part, table.unpack(clots) } do x.Transparency = math.max(if x == skin.part then clear else 0, k) end
	end
	function r.away() for i = 1, joints do r.frames[i] = HIDDEN * C(0, i * 0.5, 0) end lay(skin, r.frames) if core then lay(core, r.frames) end for _, clot in clots do clot.CFrame = HIDDEN end end
	function r.at(t: number): Vector3 -- a place on it
		local f = r.frames[math.clamp(math.round(t * (joints - 1)) + 1, 1, joints)]
		return if f then f.Position else HIDDEN.Position
	end
	return r
end
-- An arm with a hand that is open or closed. o: width (of the arm), scale (of the hand), life, clear
function Fiend.arm(o: { [string]: any }): any
	local props = Kit.with({ Transparency = o.clear or 0 }, SKIN)
	local r = { rope = band(o.life, { { ID.FiendArm, o.width, { Brightness = 1.3 } } }), open = Kit.mesh("FiendHand", HIDDEN, 0.1, o.life, props), fist = Kit.mesh("FiendFist", HIDDEN, 0.1, o.life, props) }
	-- out of `base` along `out`, to the wrist `tip`, arriving along `way`; the palm looks along `look`
	function r.set(base: Vector3, out: Vector3, tip: Vector3, way: Vector3, look: Vector3, closed: boolean, grow: number?, bend: number?)
		if not r.open.Parent then return end
		local g = grow or 1
		r.rope.set(base, out, tip + way * o.scale * 0.1 * g, way, g, bend)
		Kit.put(if closed then r.fist else r.open, Kit.upright(tip, way, look), o.scale * g + 0.001)
		Kit.hide(if closed then r.open else r.fist)
	end
	function r.gone()
		r.rope.holder:Destroy()
		r.open:Destroy()
		r.fist:Destroy()
	end
	return r
end
-- Black flakes with a burning edge that come off him. more: way, spread, box, up
function Fiend.ash(at: any, count: number, size: number, speed: number, life: number, more: { [string]: any }?)
	local m = more or {}
	local upward = m.way and math.abs(m.way.Y) > 0.98
	Kit.burst(Kit.spot(if upward then C(at) * A(math.pi / 2, 0, 0) elseif m.way then CFrame.lookAlong(at, m.way) else at, m.box or 0.8, life + 0.2), math.max(math.ceil(count * FX.quality), 1), {
		Texture = ID.FiendAsh, Color = colors(Color3.new(1, 1, 1)), LightEmission = 0.1, LightInfluence = 0, Brightness = 1.8, Lifetime = range(life * 0.5, life), Speed = range(speed * 0.35, speed), Drag = 2.2,
		SpreadAngle = if m.way then Vector2.new(m.spread or 26, m.spread or 26) else Vector2.new(180, 180), EmissionDirection = Enum.NormalId.Front, Rotation = range(0, 360), RotSpeed = range(-300, 300),
		Acceleration = up(m.up or -14), Size = seq(size, size * 0.8, 0),
	})
end
local ash = Fiend.ash
function Fiend.spark(at: Vector3, count: number, speed: number, more: { [string]: any }?) Kit.sparks(at, math.ceil(count * FX.quality), speed, 0.4, 0.4, HOT, Kit.with({ Brightness = 2.6 }, more)) end
-- A flake that is a real thing: chunks of black crystal with a red heart
local function chips(at: Vector3, count: number, size: number, speed: number, life: number, floor: number?)
	for i = 1, math.max(math.floor(count * FX.quality), 1) do
		local part = Kit.mesh("FiendHeart", HIDDEN, 0.1, life + 0.1, if i % 2 == 0 then Kit.with({ TextureID = "" }, Kit.neon(LIQUID)) else { TextureID = "", Color = BLACK })
		local out, turn, scale = around(rng:NextNumber(0, TAU), speed * rng:NextNumber(0.3, 0.9), speed * rng:NextNumber(0.2, 0.9)), rng:NextNumber(0, 6), size * rng:NextNumber(0.5, 1.2)
		during(life, function(t)
			local now = t * life
			local p = at + out * now * (1 - 0.3 * t) + up(-30 * now * now)
			if floor and p.Y < floor + 0.15 then p = V(p.X, floor + 0.15, p.Z) end
			Kit.put(part, C(p) * A(now * 9 + turn, now * 7, turn), scale * (1 - smooth(0.7, 1, t)) + 0.01)
		end, function() part:Destroy() end)
	end
end
local function cut(at: Vector3, look: Vector3, size: number, tilt: number, life: number) -- the way of the tendrils through the air
	local side = look:Cross(up(1))
	for i = -1, 1 do
		local r = band(life + 0.05, { { ID.PlasmaBeam, (if i == 0 then 1.5 else 0.6) * size / 8, { LightEmission = 0.8, LightInfluence = 0, Brightness = 2, Color = colors(LIGHT, LIQUID) } } })
		local lean = CFrame.fromAxisAngle(look, tilt)
		local along, across = lean:VectorToWorldSpace(side), lean:VectorToWorldSpace(up(1))
		local mid = at + across * i * size * 0.13
		during(life, function(t)
			local k, l = math.min(t / 0.35, 1), smooth(0.3, 1, t)
			local a, b = mid + along * size * (-0.5 + l), mid + along * size * (-0.5 + k)
			r.set(a, unit(along + look * 0.9, along), b, unit(along - look * 0.9, along), 1 - 0.6 * l)
		end)
	end
end

local function floorOf(root: BasePart): number return Kit.ground(root.Position).Y end
-- The liquid spatters: round drops that fly on with the blow, fall and lie on the floor for a moment
local function splash(at: Vector3, look: Vector3, count: number, floor: number)
	for _ = 1, math.max(math.floor(count * FX.quality), 2) do
		local drop = FX.anchor(C(at), Vector3.one * 0.1, 0.8)
		drop.Shape, drop.Material, drop.Color, drop.Transparency = Enum.PartType.Ball, Enum.Material.Neon, LIQUID, 0
		local speed = look * rng:NextNumber(4, 20) + V(rng:NextNumber(-9, 9), rng:NextNumber(0, 13), rng:NextNumber(-9, 9))
		local size = rng:NextNumber(0.16, 0.5)
		during(0.7, function(t)
			local now = t * 0.7
			local p = at + speed * now + up(-32 * now * now)
			local down = p.Y < floor + 0.06
			if down then p = V(p.X, floor + 0.06, p.Z) end
			drop.Size = Vector3.one * size * (1 - smooth(0.55, 1, t)) + Vector3.one * 0.02
			drop.CFrame = C(p)
		end, function() drop:Destroy() end)
	end
end

-- What he wears ---------------------------------------------------------------------------------------------------------------------------
local states: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
function Fiend.open(character: Model, open: number, time: number) -- the tendrils spread for a while
	local s = states[character]
	if not s then return end
	local mark = os.clock()
	s.goal, s.mark = open, mark
	task.delay(time, function() if s.mark == mark then s.goal = 0 end end)
end
function Fiend.stow(character: Model, time: number) -- back into his body for so long, then they grow again
	local s = states[character]
	if s then s.stow = os.clock() + time end
end
-- One of them lashes: it coils back to `coil`, shoots to `from`, tears through to `to` and comes home. In studs from the middle of his breast, z back, so that it goes with him.
-- `hit`: when it is in the middle of its way through them, `rest`: how long it takes to come home.
function Fiend.lash(character: Model, i: number, coil: Vector3, from: Vector3, to: Vector3, hit: number, rest: number)
	local s = states[character]
	if s then s.stabs[i] = { coil = coil, from = from, to = to, born = os.clock(), hit = hit, rest = rest } end
end
local function veil(character: Model, on: boolean) -- in his true form there is nothing left of the man
	local s = states[character]
	if s then s.away = on end
	Fiend.aura.veil(character, on)
	for _, item in character:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = if on then 1 else 0 end end
end
-- where it grows, which kind, folded: tip and where the tip points, open: the same. In studs from the middle of the breast, x outwards, z back.
local TENDRILS = {
	{ V(0.42, 0.62, 0.42), "coil", V(3.5, 3.1, 1.3), V(0.5, -0.8, -0.35), V(5.6, 5.6, -2.2), V(0.1, -0.6, -0.8) },
	{ V(0.5, 0.05, 0.45), "coil", V(4.3, -0.4, 1.3), V(-0.1, -0.9, -0.45), V(6.9, 1.1, -2.2), V(-0.35, -0.35, -0.85) },
	{ V(0.34, -0.45, 0.42), "lash", V(2.9, -2.1, 1.7), V(-0.35, -0.5, -0.8), V(4.9, -1.7, -1.6), V(-0.4, 0.2, -0.9) },
}
Fiend.aura = Kit.aura("demon", function(character: Model, root: BasePart, limbs: any, keep: (any) -> any)
	local state = { open = 0, goal = 0, stabs = {}, away = false, stow = 0, inside = 0 } :: any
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
	local head = limbs.head
	local horns, cage, heart = keep(Kit.mesh("FiendHorns", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("FiendCage", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("FiendHeart", HIDDEN, 0.1, 1e6, { Material = Enum.Material.Neon }))
	local arms, shoulders = { limb("RightLowerArm", "Right Arm"), limb("LeftLowerArm", "Left Arm") }, { limb("RightUpperArm", "Right Arm"), limb("LeftUpperArm", "Left Arm") }
	local cuffs, caps = {}, {}
	for i = 1, 2 do cuffs[i], caps[i] = keep(Kit.mesh("FiendGauntlet", HIDDEN, 0.1, 1e6)), keep(Kit.mesh("FiendPauldron", HIDDEN, 0.1, 1e6)) end
	local tendrils = {}
	for i = 1, 6 do
		tendrils[i] = Fiend.tendril(TENDRILS[(i + 1) // 2][2], 1e6)
		if tendrils[i].at then for _, part in tendrils[i].holder:GetChildren() do keep(part) end end -- they fade one by one
		keep(tendrils[i].holder)
	end
	local dust = Kit.carrier(keep, V(2.4, 3.6, 1.6))
	Kit.emitter(dust, { Texture = ID.FiendAsh, Color = colors(Color3.new(1, 1, 1)), LightEmission = 0.1, LightInfluence = 0, Brightness = 1.6, Rate = 6 * FX.quality, Lifetime = range(0.9, 1.7), Speed = range(0.3, 1), Acceleration = up(1.4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-90, 90), Size = seq(0, 0.26, 0.18, 0) })
	local drops = {} -- of the liquid: they come off the great ones and fall
	for i = 1, math.floor(6 * FX.quality) do
		local part = keep(FX.anchor(HIDDEN, Vector3.one * 0.1, 1e6))
		part.Shape, part.Material, part.Color, part.Transparency = Enum.PartType.Ball, Enum.Material.Neon, LIQUID, 0
		drops[i] = { part = part, age = -i * 0.27, life = 0.9, from = HIDDEN.Position, speed = Vector3.zero, size = 0.2 }
	end
	local pace, last = Vector3.zero, root.Position
	return function(dt, t)
		state.open += (state.goal - state.open) * math.min(dt * 10, 1)
		if dt > 0 then
			pace = pace:Lerp((root.Position - last) / dt, math.min(dt * 7, 1))
			last = root.Position
		end
		local arrive = 1 - smooth(0, 0.6, t)
		state.inside = math.clamp(state.inside + (if os.clock() < state.stow then 7 else -1.6) * dt, 0, 1)
		local grow = 0.3 + 0.7 * smooth(0.05, 0.5, t)
		local beat = math.max(math.sin(t * 5.2), 0) ^ 6 + 0.6 * math.max(math.sin(t * 5.2 - 0.9), 0) ^ 6
		if state.away then
			for _, part in { horns, cage, heart, cuffs[1], cuffs[2], caps[1], caps[2] } do Kit.hide(part) end
			for i = 1, 6 do if tendrils[i].away then tendrils[i].away() else tendrils[i].set(HIDDEN.Position, up(1), HIDDEN.Position + up(1), up(1), 0) end end
			for _, drop in drops do drop.part.CFrame = HIDDEN end
			dust.CFrame = HIDDEN
			return
		end
		local size = math.max(head.Size.Y, 1)
		Kit.put(horns, head.CFrame * C(0, size * 0.36 + 2 * arrive, -0.05), size * 0.92 * grow)
		Kit.put(cage, chest.CFrame * C(0, 0.02 + mid * 0.2, -4 * arrive), V(1.04 * chest.Size.X / 2, chest.Size.Y / 1.72, 1.08 * chest.Size.Z) * grow)
		Kit.put(heart, chest.CFrame * C(0, 0.12 + mid * 0.2, -0.5 * chest.Size.Z - 0.02 - 4 * arrive), V(0.6, 0.66, 0.5) * grow * (0.9 + 0.2 * beat))
		for i = 1, 2 do
			local side = if i == 1 then 1 else -1
			local low = if arms[i].Name == "Right Arm" or arms[i].Name == "Left Arm" then -0.42 else -0.06
			Kit.put(cuffs[i], arms[i].CFrame * C(side * 3 * arrive, low, 0) * A(0, -side * math.pi / 2, 0), V(0.66, 0.6, 0.66) * grow)
			Kit.put(caps[i], shoulders[i].CFrame * C(side * (0.04 + 3 * arrive), if old then 0.5 else 0.32, 0) * A(0, -side * math.pi / 2, 0) * A(-0.14, 0, 0), V(0.8, 0.7, 0.86) * grow)
		end
		local body = chest.CFrame
		local turn = CFrame.lookAlong(body.Position, flat(root.CFrame.LookVector, -Vector3.zAxis)) -- blows go where he goes, however his breast turns in them
		local drag = body:VectorToObjectSpace(pace) * 0.035 -- they trail behind when he runs
		drag = V(math.clamp(drag.X, -1, 1), math.clamp(drag.Y, -1.2, 1.2), math.clamp(drag.Z, -1.6, 1.6))
		for i = 1, 6 do
			local row, side = TENDRILS[(i + 1) // 2], if i % 2 == 1 then 1 else -1
			local k = math.clamp(state.open, 0, 1.2)
			local wave, wave2 = math.sin(t * (1.5 + 0.8 * k) + i * 1.7), math.cos(t * (1.2 + 0.6 * k) + i * 2.3)
			local tip = row[3]:Lerp(row[5], k) + V(0.3 * wave, 0.4 * wave2, 0.3 * wave) * (0.7 + 0.8 * k) - drag * (1 - 0.4 * k)
			local way = row[4]:Lerp(row[6], k) + V(0.25 * wave2, 0.3 * wave, 0) - drag * 0.3
			local base = row[1] + up(mid)
			local function to(v: Vector3): Vector3 return V(v.X * side, v.Y, v.Z) end
			local a, out = body * to(base), body:VectorToWorldSpace(to(V(0.7, 1.05 - 0.75 * ((i + 1) // 2 - 1), 0.6)).Unit)
			local b, along = body * to(tip), body:VectorToWorldSpace(unit(to(way), up(1)))
			local bend = 1.2
			local stab = state.stabs[i]
			if stab then
				local now, home = os.clock() - stab.born, b
				local reach, sweep = stab.hit - 0.045, 0.1 -- the last moment before it is there, how long it tears
				local coil, from, to2 = turn * stab.coil, turn * stab.from, turn * stab.to
				local out2 = 0 -- how straight it is
				if now < reach - 0.05 then
					b = home:Lerp(coil, smooth(0, 1, now / math.max(reach - 0.05, 0.01)))
				elseif now < reach then
					out2 = (now - reach + 0.05) / 0.05
					b = coil:Lerp(from, out2)
				elseif now < reach + sweep then
					out2 = 1
					b = from:Lerp(to2, (now - reach) / sweep) + turn.LookVector * 1.2 * math.sin(math.pi * (now - reach) / sweep)
				elseif now < reach + sweep + stab.rest then
					local k = smooth(0, 1, (now - reach - sweep) / stab.rest)
					out2 = 1 - k
					b = to2:Lerp(home, k)
				else
					state.stabs[i] = nil
				end
				along = unit(along:Lerp(unit(b - a, along), out2), along)
				bend = 1.2 - 0.5 * out2
			end
			tendrils[i].set(a, out, a:Lerp(b, grow), along, if tendrils[i].at then smooth(0.05, 0.7, t) * (1 - smooth(0, 1, state.inside)) else grow, bend)
		end
		for i, d in drops do
			d.age += dt
			if d.age > d.life and tendrils[1].at then
				d.age, d.life, d.size = 0, rng:NextNumber(0.6, 1), rng:NextNumber(0.12, 0.26)
				d.from = tendrils[1 + i % 4].at(rng:NextNumber(0.45, 1))
				d.speed = V(rng:NextNumber(-1.6, 1.6), rng:NextNumber(0.5, 3), rng:NextNumber(-1.6, 1.6)) * (1 + state.open)
			end
			if d.age < 0 or not tendrils[1].at then continue end
			d.part.Size = Vector3.one * (d.size * (1 - 0.8 * math.clamp(d.age / d.life, 0, 1)))
			d.part.CFrame = C(d.from + d.speed * d.age + up(-14 * d.age * d.age))
		end
		dust.CFrame = root.CFrame
	end
end)

-- A gate: black horns out of the floor and in them a hole where something moves. set(where it stands, how far open)
local function gate(life: number): any
	local frame, hole = Kit.mesh("FiendGate", HIDDEN, 0.1, life, SKIN), FX.anchor(HIDDEN, V(1, 1, 0.1), life)
	local hall = {}
	for i, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Color3, d.Parent = face, ID.FiendRift, Color3.new(1.5, 1.5, 1.5), hole
		hall[i] = d
	end
	local g = { frame = frame, at = HIDDEN }
	function g.set(cf: CFrame, k: number, wide: number?)
		g.at = cf
		Kit.put(frame, cf * C(0, -6 * (1 - k), 0), V(3.4, 3.1, 3.2))
		local open = math.clamp(wide or k, 0, 1)
		local pulse = 1 + 0.04 * math.sin(os.clock() * 7)
		hole.CFrame, hole.Size = cf * C(0, 3.5, 0), V(4.4 * open * pulse + 0.05, 7 * math.min(open * 1.4, 1) * pulse + 0.05, 0.1)
		local clear = 0.8 * Kit.covers(cf.Position + up(3.5), 5) -- never a wall before his own eyes
		frame.Transparency = clear
		for _, d in hall do d.Transparency = if open < 0.03 then 1 else clear end
	end
	function g.gone()
		frame:Destroy()
		hole:Destroy()
	end
	return g
end

function Fiend.entrance(character: Model, root: BasePart) -- the black gate stands up behind him, the tendrils tear it apart
	local floor = Kit.ground(root.Position)
	local look = flat(root.CFrame.LookVector, -Vector3.zAxis)
	local g = gate(1.8)
	local cf = CFrame.lookAlong(floor - look * 2.6, look)
	Kit.sound(root, "FiendGate", 1, 1)
	during(1.25, function(t) g.set(cf, 1 - (1 - math.min(t / 0.22, 1)) ^ 3 - smooth(0.78, 1, t), smooth(0.1, 0.3, t) * (1 - smooth(0.6, 0.78, t))) end, g.gone)
	task.delay(0.35, function()
		if not root.Parent then return end
		Fiend.open(character, 1.15, 0.9)
		ash(floor - look * 2 + up(4), 22, 0.7, 18, 1.2, { box = V(4, 5, 0.6), up = -6 })
		Kit.shake(floor, 1.6, 0.3)
		Kit.sound(root, "FiendRake", 0.9, 0.8)
	end)
end

function Fiend.charge(character: Model, root: BasePart, slot: string, time: number)
	if slot == "ult" or slot == "skill" then return end
	Fiend.open(character, if slot == "wave" then 0.5 else 1, time + 0.7)
	Kit.sound(root, "FiendBeat", 0.8, 1)
	local limbs = Kit.limbs(character)
	for i = 1, 4 do -- burning flakes run together in his hand
		task.delay(time * 0.6 * (i - 1) / 4, function()
			if root.Parent then ash(Kit.palm(if slot == "rain" then limbs.left else limbs.right), 4, 0.36, 4, 0.4, { up = 2 }) end
		end)
	end
end
function Fiend.swing(root: BasePart, index: number)
	local character = root.Parent :: Model
	if character:GetAttribute("Fiend") then return end
	local hit = math.min(Moves.kits.demon[index].impact, Fiend.early)
	Fiend.open(character, 0.8, hit + 0.5)
	if index < 3 then -- both great ones of one side tear across, the small one after them
		local s = if index == 1 then 1 else -1
		local n = if index == 1 then 1 else 2
		Fiend.lash(character, n, V(s * 6, 4.5, 4), V(s * 5, 3, -7.5), V(-s * 4.5, -0.6, -8), hit, 0.3)
		Fiend.lash(character, n + 2, V(s * 7, 0.5, 4), V(s * 6, 0.6, -6.5), V(-s * 3.5, 0.8, -8.4), hit + 0.03, 0.28)
		Fiend.lash(character, n + 4, V(s * 5, -1.5, 4), V(s * 5, -1.4, -5), V(-s * 2, -0.6, -7), hit + 0.06, 0.26)
	elseif index == 3 then -- from below, up into the air
		for i = 1, 4 do
			local s = if i % 2 == 1 then 1 else -1
			Fiend.lash(character, i, V(s * 5, -1.6, 4), V(s * (0.8 + i * 0.5), -2.2, -6), V(s * (0.4 + i * 0.3), 5.4, -7.6), hit + (i // 3) * 0.03, 0.32)
		end
	else -- all six high up, then down on one place
		for i = 1, 6 do
			local s, row = if i % 2 == 1 then 1 else -1, (i + 1) // 2
			Fiend.lash(character, i, V(s * (1.5 + row * 1.6), 8.6 - row, 2), V(s * (0.5 + row), 5.5 - row * 0.8, -5.5), V(s * (0.2 + row * 0.8), -2.6, -8.6 + row * 0.5), hit + row * 0.015, 0.4)
		end
	end
	Kit.sound(root, "FiendRake", if index == 4 then 0.8 else 0.5, 1.15 + index * 0.05)
end
function Fiend.strike(root: BasePart, index: number)
	if (root.Parent :: Model):GetAttribute("Fiend") then return end
	local look = flat(root.CFrame.LookVector, -Vector3.zAxis)
	local at = root.Position + look * 6 + up(0.6)
	if index < 4 then
		cut(at, look, 8, if index == 1 then 0.4 elseif index == 2 then -0.4 else 1.4, 0.24)
		splash(at + look * 2, look, 9, floorOf(root))
		ash(at, 6, 0.4, 16, 0.6, { way = look, spread = 40 })
		Kit.sound(root, "FiendHit", if index == 3 then 0.8 else 0.6, 1 + index * 0.05)
	else -- all six into the floor
		local floor = Kit.ground(root.Position + look * 8)
		Kit.crack(floor, 12, 1.3, LIQUID)
		splash(floor + up(0.8), up(0.4), 16, floor.Y)
		ash(floor + up(0.6), 20, 0.7, 26, 1, { up = -30 })
		chips(floor + up(0.6), 5, 0.6, 22, 0.8, floor.Y)
		Kit.shake(floor, 2, 0.3)
		Kit.sound(root, "FiendThrow", 0.8, 1.3)
	end
end

-- R. The huge arm --------------------------------------------------------------------------------------------------------------------------------
function Fiend.cast.wave(c: any)
	local p, root = c.p, c.root :: BasePart
	local target = Kit.rootOf(c.data.target)
	local life = p.fly + p.stay + p.time + 1.6
	local arm = Fiend.tendril("great", life) -- as thick as he himself
	local g = { mode = "fly", since = os.clock(), target = target, tip = root.Position } :: any
	c.grip = g
	Fiend.open(c.character, 0.8, p.fly + 0.5)
	Kit.sound(root, "FiendReach", 1.3, 0.9)
	local way = c.look
	local function set(mode: string) g.mode, g.since, g.from = mode, os.clock(), g.tip end
	g.set = set
	if not target then g.miss = c.at + up(3) end
	ash(root.Position - c.look * 1.5 + up(1.6), 12, 0.6, 16, 0.7)
	during(life - 0.1, function(_, dt)
		if g.over or not root.Parent then return end
		local s = os.clock() - g.since
		local body = root.CFrame
		local base = body * V(1.1, 0.7, 1.3)
		local out = body:VectorToWorldSpace(V(0.7, 0.55, 0.45).Unit)
		local goal = if g.target and g.target.Parent then g.target.Position else g.miss or g.tip
		local grow, bend, coil = 1, 0.8, nil :: any
		if g.mode == "fly" then
			local k = math.min(s / p.fly, 1) ^ 0.8
			way = unit(goal - base, way)
			g.tip = base:Lerp(goal - way * 1.2, k)
			bend = 1.3 - 0.6 * k
			grow = 0.35 + 0.65 * k
			if s > p.fly + 0.08 then set(if g.target and g.held ~= false then "hold" else "home") end
		elseif g.mode == "hold" then
			way = unit(way:Lerp(unit(goal - base, way), math.min(dt * 12, 1)), way)
			g.tip = goal
			local shut = smooth(0, 0.2, s)
			local pull = 1 + 0.07 * math.sin(s * 11) -- it squeezes him again and again
			if g.held then coil = { at = goal - up(0.3), r = (3.6 - 1.75 * shut) * pull, share = 0.98 - 0.5 * shut, turns = 1.7 * shut, rise = 2.6 * shut } end
			if s > 0.35 and not g.held then set("home") end
		elseif g.mode == "throw" then -- it goes along with him and lets go
			local k = math.min(s / 0.16, 1)
			way = unit(way:Lerp(unit(g.look + up(0.2), way), k), way)
			g.tip = g.from:Lerp(g.from + g.look * 7 + up(1.5), 1 - (1 - k) ^ 2)
			if s < 0.1 then coil = { at = g.tip, r = 1.9, share = 0.48, turns = 1.7, rise = 2.6 } end
			if s > 0.24 then set("home") end
		else
			local k = smooth(0, 0.34, s)
			g.tip = g.from:Lerp(base + out * 1.5, k)
			grow = 1 - 0.8 * k
			if s > 0.36 then
				g.over = true
				arm.holder:Destroy()
				return
			end
		end
		arm.set(base, out, g.tip, way, grow, bend, coil)
	end, function() arm.holder:Destroy() end)
	task.delay(p.fly, function()
		local at = if target and target.Parent then target.Position else c.at + up(1)
		if target then
			Kit.sound(at, "FiendGrab", 1.3, 0.9)
			Kit.shake(at, 1.6, 0.25)
			Fiend.spark(at, 10, 26)
			splash(at, c.look, 12, Kit.ground(at).Y)
		end
		ash(at, 12, 0.6, 18, 0.8)
	end)
end
function Fiend.cue.wave(c: any, what: string, goal: Vector3?, look: Vector3?)
	local g, p = c.grip, c.p
	if not g then return end
	if what == "held" then
		g.held = true
	elseif what == "out" then
		g.held = false
		if g.mode ~= "home" then g.set("home") end
	elseif what == "throw" and goal and look then
		g.look = look
		g.set("throw")
		Fiend.open(c.character, 1, 0.6)
		Kit.sound(c.root, "FiendReach", 1.2, 1.2)
		local target = g.target
		if target then
			during(p.time, function(t) if target.Parent and rng:NextNumber() < 0.5 then ash(target.Position, 1, 0.6, 3, 0.7) end end)
		end
		task.delay(p.time, function()
			Kit.sound(goal, "FiendThrow", 1.4, 0.9)
			Kit.shake(goal, 2.8, 0.4)
			Kit.crack(goal, 15, 1.8, LIQUID)
			ash(goal + up(0.8), 26, 0.9, 30, 1.2, { up = -30 })
			chips(goal + up(0.6), 9, 0.8, 26, 1, goal.Y)
			splash(goal + up(0.8), up(0.7), 20, goal.Y)
			Kit.mist(goal + up(1), math.ceil(6 * FX.quality), 6, 16, 0.9, colors(rgb(44, 28, 62), rgb(18, 10, 28)), { LightEmission = 0 })
		end)
	end
end

-- T. The heart -----------------------------------------------------------------------------------------------------------------------------------
function Fiend.cast.rain(c: any)
	local p = c.p
	local target, root = Kit.rootOf(c.data.target), c.root :: BasePart
	if not target then
		ash(c.at + up(3), 8, 0.5, 10, 0.6)
		return
	end
	local life = p.fly + p.stay + 1.4
	local h = { target = target, squeeze = -10, big = 1 } :: any
	c.heart = h
	local hand = Kit.limbs(c.character).left
	local heart = Kit.mesh("FiendHeart", HIDDEN, 0.1, life, { Material = Enum.Material.Neon })
	local claw = Fiend.tendril("coil", p.fly + 0.5) -- it goes into his breast and comes back with it
	local thread = band(life, { { ID.FiendThread, 0.8, { LightEmission = 0.9, LightInfluence = 0, Brightness = 2, Transparency = seq(0.35, 0.75, 0.35), Color = colors(PALE, MAIN, DEEP) } } })
	Kit.sound(root, "FiendReach", 0.9, 1.3)
	local born, bent = os.clock(), nil
	local function seat(): Vector3 return Kit.palm(hand) + root.CFrame.LookVector * 0.9 + up(1.15) end
	h.seat = seat
	during(p.fly + 0.4, function(t)
		local now = t * (p.fly + 0.4)
		if not (root.Parent and target.Parent) then return end
		local base = root.CFrame * V(-0.7, 0.6, 0.9)
		local k = if now < p.fly * 0.7 then (now / (p.fly * 0.7)) ^ 0.7 else 1 - smooth(p.fly * 0.8, p.fly + 0.35, now)
		local way = unit(target.Position - base, c.look)
		claw.set(base, root.CFrame:VectorToWorldSpace(V(-0.8, 0.4, 0.3).Unit), base:Lerp(target.Position + way * 0.7 + up(0.4), k), way, 0.3 + 0.7 * k, 0.8 + 0.5 * (1 - k))
	end, function() claw.holder:Destroy() end)
	task.delay(p.fly * 0.75, function()
		if not target.Parent then return end
		Kit.sound(target, "FiendTear", 1.3, 1)
		h.unmark = Kit.mark(target, 5, p.stay, MAIN, PALE)
		ash(target.Position + up(0.4), 14, 0.5, 20, 0.8, { way = flat(root.Position - target.Position, -c.look), spread = 34 })
		Fiend.spark(target.Position + up(0.4), 12, 26)
		splash(target.Position + up(0.4), flat(root.Position - target.Position, -c.look), 10, Kit.ground(target.Position).Y)
	end)
	local pulse = 0
	during(life - 0.1, function(_, dt)
		if h.over or not root.Parent then return end
		local now = os.clock() - born
		local from = if target.Parent then target.Position + up(0.4) else h.last or seat()
		h.last = from
		local fly = smooth(p.fly * 0.8, p.fly + 0.32, now)
		local at = from:Lerp(seat(), fly) + up(2.4 * math.sin(fly * math.pi))
		local q = os.clock() - h.squeeze
		local crushed = if q < 0.5 then math.sin(math.min(q / 0.5, 1) * math.pi) ^ 0.6 else 0
		local last = pulse
		pulse = (now * (1.1 + 0.5 * (3 - (h.left or 3)))) % 1
		if pulse < last and fly >= 1 then Kit.sound(root, "FiendBeat", 0.5, 1) end
		local beat = math.exp(-pulse * 9) + 0.6 * math.exp(-math.abs(pulse - 0.22) * 16)
		local size = (if now < p.fly * 0.8 then 0 else 1.25) * (1 + 0.16 * beat) * h.big
		h.at = at
		Kit.put(heart, CFrame.lookAlong(at, root.CFrame.LookVector) * A(0, now * 0.9, 0.12), V(size * (1 - 0.45 * crushed), size * (1 + 0.15 * crushed), size * (1 - 0.45 * crushed)) + V(0.01, 0.01, 0.01))
		local way = from - at
		if way.Magnitude > 1.5 and fly >= 1 then thread.set(at, unit(way + up(way.Magnitude * 0.25), up(1)), from, unit(way - up(way.Magnitude * 0.25), up(1)), 1 + 1.4 * crushed, 0.7) else thread.set(HIDDEN.Position, up(1), HIDDEN.Position + up(1), up(1), 0) end
	end)
	h.drop = function()
		h.over = true
		if h.unmark then h.unmark() end
		heart:Destroy()
		thread.holder:Destroy()
	end
end
function Fiend.cue.rain(c: any, what: string, left: number?)
	local h = c.heart
	if not h or h.over then return end
	if what == "squeeze" then
		h.squeeze, h.left = os.clock(), left
		Fiend.open(c.character, 1, 0.5)
		Kit.sound(c.root, "FiendSqueeze", 1.2, 1.15 - 0.1 * (left :: number))
		task.delay(c.p.close, function()
			if h.over then return end
			local at = h.at or c.root.Position
			Fiend.spark(at, 8, 14)
			local target = h.target
			if target.Parent then -- from inside
				ash(target.Position + up(0.4), if left == 0 then 26 else 10, 0.6, if left == 0 then 28 else 16, 0.8)
				Fiend.spark(target.Position + up(0.4), 12, 30)
				Kit.glow(target.Position + up(0.4), 1, 4.4, 0.25, HOT, { Brightness = 2 })
				Kit.shake(target.Position, if left == 0 then 2.4 else 1, 0.25)
			end
			if left == 0 then
				Kit.sound(c.root, "FiendBurst", 1.4, 1)
				if target.Parent then
					Kit.sound(target, "FiendBurst", 1, 0.8)
					chips(target.Position + up(0.4), 7, 0.6, 22, 0.8)
				end
				chips(at, 7, 0.4, 14, 0.7)
				h.drop()
			end
		end)
	else -- nobody has crushed it: it falls to ash
		if h.at then ash(h.at, 14, 0.4, 5, 1, { up = 3 }) end
		h.drop()
	end
end

-- G. The gates --------------------------------------------------------------------------------------------------------------------------------------
local function grasp(cf: CFrame, reach: number, skip: Instance, life: number) -- tendrils out of a gate, after whoever stands near
	local from = cf.Position + up(0.4)
	local prey = Kit.near(cf.Position, reach + 2, skip, 3)
	for i = 1, if FX.quality < 0.6 then 3 else 5 do
		local root = prey[i]
		local side = (i - 3) * 0.55
		local way = if root then unit(root.Position - from, cf.LookVector) else (cf.LookVector + cf.RightVector * side + up(rng:NextNumber(-0.15, 0.4))).Unit
		local goal = if root then root.Position - way * 1.2 else from + way * reach * rng:NextNumber(0.65, 0.95)
		local arm = Fiend.tendril(if i % 2 == 1 then "coil" else "lash", life + 0.3)
		local base = (cf * C(side * 0.9, rng:NextNumber(-1.6, 1.6), 0.1)).Position
		local late, turn = i * 0.025, rng:NextNumber(0, 6)
		during(life + 0.1, function(t)
			local now = t * (life + 0.1) - late
			local k = if now < 0.12 then math.max(now / 0.12, 0) ^ 0.7 else 1 - smooth(life * 0.55, life, now)
			local wag = cf.RightVector * math.sin(now * 13 + turn) * 0.5 * k
			arm.set(base, unit(cf.LookVector + up(0.5 - i * 0.2), up(1)), base:Lerp(goal, k) + wag, way, 0.2 + 0.8 * k, 1.2 - 0.4 * k, if root and root.Parent and now > 0.1 and now < life * 0.6 then { at = root.Position + up(i * 0.5 - 1.2), r = 2.6 - 0.9 * smooth(0.1, 0.24, now), share = 0.6, turns = 1.1, rise = 0.8 } else nil)
		end, function() arm.holder:Destroy() end)
	end
end
function Fiend.cast.skill(c: any)
	local p = c.p
	local life = p.stay + p.time * 2 + 1.6
	local s = { doors = {}, born = os.clock() } :: any
	c.gates = s
	for i, cf in { c.data.first, c.data.second } do
		local floor = Kit.ground(cf.Position)
		local face = CFrame.lookAlong(floor, cf.LookVector)
		local g = gate(life)
		s.doors[i] = { gate = g, face = face, over = nil }
		Kit.sound(floor + up(2), "FiendGate", if i == 1 then 1 else 0.7, if i == 1 then 1.05 else 0.9)
		ash(floor + up(1), 14, 0.7, 16, 0.9, { box = V(4, 1, 1), up = -10 })
		Kit.crack(floor, 7, 1.6, LIQUID)
		local d = s.doors[i]
		during(life - 0.1, function()
			if s.gone then return end
			local now = os.clock() - s.born
			local k = 1 - (1 - math.min(now / 0.16, 1)) ^ 3
			local shut = if s.out then smooth(0, 0.35, os.clock() - s.out) else 0
			g.set(d.face, k * (1 - shut), math.min(now / 0.12, 1) * (1 - smooth(0, 0.6, shut)))
			if shut >= 1 then
				s.gone = true
				for _, x in s.doors do x.gate.gone() end
			end
		end, g.gone)
	end
end
function Fiend.cue.skill(c: any, what: string, from: CFrame?, to: CFrame?, first: boolean?)
	local s, p = c.gates, c.p
	if not s then return end
	if what == "pass" and from and to then
		if FX.quality >= 0.6 then FX.afterimage(c.character, MAIN) end
		Kit.sound(from.Position, "FiendReach", 0.9, 1.1)
		if not first then -- he is somewhere else by now: a hole opens right before him
			local g = gate(1)
			local face = CFrame.lookAlong(Kit.ground(from.Position), from.LookVector)
			during(0.8, function(t) g.set(face, math.min(t / 0.15, 1) * (1 - smooth(0.6, 1, t))) end, g.gone)
		end
		ash(from.Position, 12, 0.5, 12, 0.7)
		task.delay(p.time * 0.42, function()
			Fiend.open(c.character, 1, 0.7)
			ash(to.Position, 16, 0.6, 20, 0.8, { way = to.LookVector, spread = 40 })
			Kit.sound(to.Position, "FiendGrab", 1, 1.1)
			Kit.shake(to.Position, 1.4, 0.25)
			grasp(CFrame.lookAlong(to.Position, to.LookVector), p.radius, c.character, 0.75)
			grasp(CFrame.lookAlong(from.Position, -from.LookVector), p.radius, c.character, 0.75)
		end)
	elseif what == "out" and not s.out then
		s.out = os.clock()
		for _, d in s.doors do ash(d.face.Position + up(3), 10, 0.6, 8, 0.9, { box = V(3, 5, 0.5) }) end
	end
end

-- Z. The contract ----------------------------------------------------------------------------------------------------------------------------------------------
function Fiend.cast.four(c: any)
	local p, root = c.p, c.root :: BasePart
	local target = Kit.rootOf(c.data.target)
	if not target then
		ash(c.at + up(3), 8, 0.5, 10, 0.6)
		return
	end
	local life = p.time + 1.6
	local s = { burn = 0, target = target } :: any
	c.pact = s
	local hand = Kit.limbs(c.character).right
	local rope = band(life, {
		{ ID.FiendThread, 1.9, { LightEmission = 0.85, LightInfluence = 0, Brightness = 2.6, Color = colors(PALE, MAIN, PALE) } },
	})
	local cord = Fiend.tendril("lash", life) -- the cord round which it burns: his point sits in the breast of the other
	local mark = Kit.spot(HIDDEN, 0.2, life)
	local print = Kit.emitter(mark, { Texture = ID.FiendPrint, Color = colors(PALE), LightEmission = 0.5, LightInfluence = 0, Brightness = 2, Rate = 0, Lifetime = range(life), Speed = range(0), Size = seq(2.1), Rotation = range(-12, 12), LockedToPart = true, ZOffset = 1.4 })
	local flame = Kit.emitter(mark, { Texture = ID.FiendAsh, Color = colors(Color3.new(1, 1, 1)), LightEmission = 0.2, LightInfluence = 0, Brightness = 2, Rate = 0, Lifetime = range(0.5, 0.9), Speed = range(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = up(5), Rotation = range(0, 360), Size = seq(0.4, 0.3, 0) })
	Kit.sound(root, "FiendBind", 1.2, 1)
	local born = os.clock()
	-- his arms break out of the ground round the other and close on him: seen from afar it is these that hold him
	local grips = {}
	for i = 1, if FX.quality < 0.6 then 2 else 4 do grips[i] = { arm = Fiend.tendril(if i % 2 == 1 then "coil" else "lash", life), a = i * TAU / 4 + 0.6, far = rng:NextNumber(3.4, 4.4), high = rng:NextNumber(-0.6, 1.6) } end
	task.delay(0.22, function()
		if s.over then return end
		s.unmark = Kit.mark(target, 6, p.time - 0.2, MAIN, PALE)
		print:Emit(1)
		flame.Rate = 9 * FX.quality
		Kit.sound(target, "FiendBurn", 1, 0.9)
		Fiend.spark(target.Position, 12, 22)
	end)
	during(life - 0.1, function(_, dt)
		if s.gone or not (root.Parent and target.Parent) then return end
		local now = os.clock() - born
		s.burn *= math.exp(-dt * 5)
		local a, b = Kit.palm(hand), target.Position + up(0.3)
		local toEye = workspace.CurrentCamera.CFrame.Position - b
		mark.CFrame = C(b + unit(toEye, up(1)) * 1.1)
		local k = math.min(now / 0.2, 1)
		local tip = a:Lerp(b, k)
		local way = unit(tip - a, c.look)
		local sag = math.sin(now * 5) * 0.12 - 0.16
		local fade = if s.over then smooth(0, 0.35, os.clock() - s.over) else 0
		rope.set(a, unit(way + up(sag), way), tip, unit(way - up(sag), way), (0.8 + 0.2 * math.sin(now * 19) + 1.5 * s.burn) * (1 - fade), 0.9)
		cord.set(a, unit(way + up(sag), way), a:Lerp(tip + way * 0.4, 1 - fade), unit(way - up(sag), way), k * (1 - fade), 0.9)
		local floor = Kit.ground(target.Position, Kit.people())
		local hold = 1 - (1 - math.clamp((now - 0.12) / 0.3, 0, 1)) ^ 3
		for i, g in grips do
			local turn = g.a + 0.12 * math.sin(now * 2.4 + i * 2)
			local out = V(math.cos(turn), 0, math.sin(turn))
			local foot = floor + out * g.far - up(0.4)
			local grab = target.Position + out * (0.9 - 0.25 * s.burn) + up(g.high)
			g.arm.set(foot, unit(up(1) + out * 0.7, up(1)), foot:Lerp(grab, math.max(hold * (1 - fade), 0.02)), unit(-out + up(0.2), -out), hold * (1 - fade), 1.1)
		end
		if fade >= 1 then
			s.gone = true
			for _, g in grips do g.arm.holder:Destroy() end
			cord.holder:Destroy()
			rope.holder:Destroy()
		end
	end)
	s.close = function()
		if s.over then return end
		s.over = os.clock()
		if s.unmark then s.unmark() end
		flame.Rate = 0
		print:Clear()
	end
end
function Fiend.cue.four(c: any, what: string, much: number?)
	local s = c.pact
	if not s or s.over then return end
	local target = s.target
	if what == "burn" then -- his pain runs along the thread
		s.burn = math.max(s.burn, 0.35 + 0.65 * (much :: number))
		if s.busy and os.clock() - s.busy < 0.12 then return end
		s.busy = os.clock()
		local a = c.root.Position
		for i = 1, 4 do task.delay(i * 0.03, function() if target.Parent then Fiend.spark(a:Lerp(target.Position, i / 4), 3, 9) end end) end
		task.delay(0.12, function()
			if not target.Parent then return end
			Kit.sound(target, "FiendBurn", 0.9, 1.1)
			ash(target.Position, 8, 0.5, 15, 0.7)
		end)
		return
	end
	s.close()
	if what == "end" and target.Parent then
		Kit.sound(target, "FiendBurst", 1, 1.2)
		ash(target.Position, 20, 0.6, 22, 0.9)
		Kit.glow(target.Position, 1, 5, 0.25, HOT, { Brightness = 2 })
		Kit.shake(target.Position, 1.6, 0.25)
	end
end

-- B. The true form ------------------------------------------------------------------------------------------------------------------------------------------------
local SIZE, SHOULDER = 2.25, 7.4
local FISTS = { V(4.6, -2.6, -2.4), V(4.1, -5.2, -1.4) } -- where the hands hang, from between the shoulders: the upper and the lower pair
function Fiend.cast.five(c: any)
	local p, root = c.p, c.root :: BasePart
	local time = p.time + 1.4
	local g = { parts = {}, over = nil, blow = nil, count = 0 } :: any
	c.form = g
	local edge = Kit.rim(time + 0.4, rgb(50, 12, 100), rgb(176, 92, 255), 0.88)
	local function part(name: string, size: any): any
		local x = { part = edge(Kit.mesh(name, HIDDEN, 0.1, time + 0.4, SKIN)), size = if typeof(size) == "Vector3" then size else V(size, size, size), cf = HIDDEN }
		table.insert(g.parts, x)
		return x
	end
	local torso, head, shroud = part("FiendTorso", SIZE), part("FiendHead", SIZE * 0.86), part("FiendShroud", V(SIZE * 1.5, SIZE * 1.6, SIZE * 1.3))
	local arms = {}
	for i = 1, 4 do -- 1 and 2 above, right and left
		local thick = if i < 3 then SIZE * 1.15 else SIZE * 0.9
		arms[i] = { upper = part("FiendArm", thick), fore = part("FiendFore", thick), hand = part("FiendHand", thick * 1.05), side = if i % 2 == 1 then 1 else -1, row = (i + 1) // 2, thick = thick }
	end
	local limbs = {} -- the tendrils have grown with him
	for i = 1, if FX.quality < 0.6 then 2 else 4 do limbs[i] = Fiend.tendril("great", time + 0.4) end
	local floor = Kit.ground(root.Position)
	Kit.sound(root, "FiendRise", 1.6, 1)
	Kit.shake(floor, 3, 0.6)
	Kit.crack(floor, 16, 2, LIQUID)
	ash(floor + up(2), 34, 1, 34, 1.3, { up = -16 })
	chips(floor + up(1), 9, 0.9, 28, 1, floor.Y)
	veil(c.character, true)
	local smoke = Kit.spot(HIDDEN, V(4, 1, 4), time)
	local ember = Kit.emitter(smoke, { Texture = ID.FiendAsh, Color = colors(Color3.new(1, 1, 1)), LightEmission = 0.1, LightInfluence = 0, Brightness = 1.8, Rate = 22 * FX.quality, Lifetime = range(0.8, 1.5), Speed = range(2, 6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50), Rotation = range(0, 360), RotSpeed = range(-120, 120), Size = seq(0.7, 0.5, 0) })
	local skip, born, lean, turn = Kit.people(), os.clock(), 0, 0
	local yaw = Kit.yaw(flat(root.CFrame.LookVector, c.look))
	during(time, function(_, dt)
		if g.gone or not root.Parent then return end
		local now = os.clock()
		local s = now - born
		local want = flat(root.CFrame.LookVector, c.look)
		yaw += ((Kit.yaw(want) - yaw + math.pi) % TAU - math.pi) * math.min(dt * 14, 1)
		local face = A(0, yaw, 0)
		local ground = Kit.ground(root.Position, skip)
		local seat = V(root.Position.X, math.max(ground.Y, root.Position.Y - 6), root.Position.Z)
		smoke.CFrame = C(seat + up(0.6))
		local rise = 1 - (1 - math.clamp(s / 0.35, 0, 1)) ^ 3
		local gone = if g.over then smooth(0, 0.4, now - g.over) else 0
		local breath = 0.14 * math.sin(s * 3)
		local b = g.blow
		local bent, twist, swipe = 0.1, 0, {}
		if b then
			local t = now - b.born
			local hit = if t < 0.09 then (t / 0.09) ^ 1.5 else 1 - smooth(0.2, 0.46, t)
			for i = 1, 4 do
				if b.index == 4 or b.index == 3 and i < 3 or b.index < 3 and arms[i].side == (if b.index == 1 then 1 else -1) then swipe[i] = hit end
			end
			bent = 0.1 + 0.5 * hit
			twist = if b.index < 3 then (if b.index == 1 then 0.5 else -0.5) * hit else 0
			if t > 0.5 then g.blow = nil end
		end
		lean += (bent - lean) * math.min(dt * 26, 1)
		turn += (twist - turn) * math.min(dt * 26, 1)
		local k = (0.25 + 0.75 * rise) * (1 - gone) + 0.001
		local body = C(seat + up(SHOULDER * k + breath)) * face * A(0, turn, 0) * A(-lean, 0, 0)
		local roar = if s < 0.9 then math.sin(math.clamp(s / 0.9, 0, 1) * math.pi) else 0
		torso.cf, head.cf, shroud.cf = body, body * C(0, 0.28 * SIZE * k, -0.32 * SIZE * k) * A(0.45 * roar + lean * 0.6, -turn * 0.6, 0), body * C(0, -1.15 * SIZE * k, 0.1) * A(lean * 0.8 + 0.06 * math.sin(s * 4), 0, 0.04 * math.sin(s * 3))
		for i, arm in arms do
			local a = body * (V(arm.side * (if arm.row == 1 then 0.98 else 0.72) * SIZE, (if arm.row == 1 then -0.08 else -0.75) * SIZE, 0) * k)
			local rest = FISTS[arm.row]
			local open = V(arm.side * 2.6, 3.4 + arm.row, -1.6) * roar -- he stretches all four
			local e = body * ((V(arm.side * rest.X, rest.Y + 0.3 * math.sin(s * 2.6 + i), rest.Z) + open) * k)
			local grip = 0
			if swipe[i] then
				grip = swipe[i]
				local across = if b and b.index < 3 then -arm.side * 2.4 else arm.side * 1.4
				e = e:Lerp(seat + face * V(across, 1.6 + (2 - arm.row) * 1.6, -p.long * 0.72), grip)
			end
			local way = e - a
			local far = math.max(way.Magnitude, 0.1)
			local one = 1.12 * arm.thick * k
			local stretch = math.max(far / (2 * one) * 1.02, 1)
			one *= stretch
			local bow = math.sqrt(math.max(one * one - far * far / 4, 0))
			local pole = face * V(arm.side * 1, -0.2 + 0.5 * (2 - arm.row), 0.6)
			pole -= way.Unit * pole:Dot(way.Unit)
			local elbow = a + way / 2 + unit(pole, up(-1)) * bow
			arm.upper.cf, arm.upper.size = Kit.upright(a, a - elbow, face * V(0, 0, -1)), V(arm.thick * k, one * 1.04, arm.thick * k)
			arm.fore.cf, arm.fore.size = Kit.upright(elbow, elbow - e, face * V(0, 0, -1)), V(arm.thick * k, one, arm.thick * k)
			local point = unit((e - elbow).Unit + face * V(0, -0.2, -0.4), up(-1))
			arm.hand.cf = Kit.upright(e, point, face * V(-arm.side * 0.8, -0.5, -0.2))
		end
		local clear = if c.own then 0.3 * Kit.covers(seat + up(5), 5) else 0
		for i, limb in limbs do
			local side, row = if i % 2 == 1 then 1 else -1, (i + 1) // 2
			local sway = V(0.7 * math.sin(s * 1.9 + i * 2), 0.6 * math.cos(s * 1.6 + i), 0.5 * math.sin(s * 1.3 + i))
			local a = body * (V(side * 0.35, 0.3 - row * 0.45, 0.42) * SIZE * k)
			local tip = body * ((V(side * (if row == 1 then 5.4 else 8.6), if row == 1 then 6.2 else 0.6, -1 - row) + sway + V(side * 2, 3, 0) * roar) * k)
			local along = body:VectorToWorldSpace(V(side * 0.1, -0.7, -0.75).Unit)
			local straight = 0
			if b and (b.index > 2 or side == (if b.index == 1 then 1 else -1)) then
				local t = now - b.born
				straight = if t < 0.09 then (t / 0.09) ^ 1.5 else 1 - smooth(0.24, 0.55, t)
				local across = smooth(0.05, 0.26, t) * 2 - 1
				tip = tip:Lerp(seat + face * V(if b.index > 2 then side * (2 + row) else -side * across * 7, if b.index > 2 then 1 else 1.5 + row, -p.long * 0.95), straight)
				along = unit(along:Lerp(unit(tip - a, along), straight), along)
			end
			limb.set(a, body:VectorToWorldSpace(V(side * 0.75, 0.9 - row * 0.35, 0.5).Unit), tip, along, smooth(0.05, 0.6, s) * (1 - gone), 1.2 - 0.5 * straight)
			if limb.clear then limb.clear(math.max(clear * 1.6, gone)) end
		end
		for _, x in g.parts do
			local whole = x == torso or x == head or x == shroud
			Kit.put(x.part, x.cf, if whole then x.size * k else x.size)
			x.part.Transparency = math.max(clear, gone)
		end
		if g.over and gone >= 1 then
			g.gone = true
			for _, x in g.parts do x.part:Destroy() end
			for _, limb in limbs do limb.holder:Destroy() end
		end
	end, function()
		for _, x in g.parts do x.part:Destroy() end
		for _, limb in limbs do limb.holder:Destroy() end
		g.finish()
	end)
	function g.finish()
		if g.done then return end
		g.done = true
		ember.Enabled = false
		veil(c.character, false)
	end
end
function Fiend.cue.five(c: any, what: string, index: number?)
	local g, root = c.form, c.root :: BasePart
	if not g or g.over or not root.Parent then return end
	if what == "rake" and index then
		g.blow = { born = os.clock(), index = index }
		local look = flat(root.CFrame.LookVector, c.look)
		Kit.sound(root, "FiendRake", 1.1, if index == 4 then 0.75 else 0.95)
		task.delay(0.07, function()
			if not root.Parent then return end
			local at = root.Position + look * c.p.long * 0.62 + up(0.6)
			cut(at, look, 15, if index == 1 then 0.35 elseif index == 2 then -0.35 else 1.45, 0.32)
			if index == 4 then cut(at + up(0.5), look, 16, 0, 0.36) end
			local floor = Kit.ground(at)
			Kit.crack(floor, if index == 4 then 16 else 9, 1.2, LIQUID)
			ash(floor + up(1), if index == 4 then 26 else 12, 0.8, 26, 0.9, { up = -24 })
			splash(floor + up(1), look, if index == 4 then 18 else 9, floor.Y)
			if index > 2 then chips(floor + up(0.6), 6, 0.8, 24, 0.9, floor.Y) end
			Kit.sound(at, "FiendHit", 1, if index == 4 then 0.7 else 0.9)
			Kit.shake(at, if index == 4 then 2.6 else 1.2, 0.25)
		end)
	elseif what == "out" then
		g.over = os.clock()
		g.finish()
		ash(root.Position + up(3), 34, 1, 16, 1.4, { box = V(6, 8, 5), up = 2 })
		Kit.sound(root, "FiendTear", 0.9, 0.7)
	end
end

Fiend.cast.ult, Fiend.cue.ult = module("DrownFX").bind(Fiend)
return Fiend
