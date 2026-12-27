-- What the player does and how fighting looks: blows, abilities, full-body poses, screen feel. The buttons are in CombatHud, the powers of the heroes in HeroFX.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local GiftFX = require(ReplicatedStorage:WaitForChild("GiftFX")) :: any
local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthData")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Wyrm = require(ReplicatedStorage:WaitForChild("WyrmFX")) :: any
local Dive = require(ReplicatedStorage:WaitForChild("DiveFX")) :: any
local Doubles = require(ReplicatedStorage:WaitForChild("CloneFX")) :: any
local FireRay = require(ReplicatedStorage:WaitForChild("FireRay")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any
local Reactor = require(ReplicatedStorage:WaitForChild("AtomAura")) :: any
local Status = require(ReplicatedStorage:WaitForChild("StatusFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Ult = require(ReplicatedStorage:WaitForChild("UltFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any
local Aim = require(ReplicatedStorage:WaitForChild("UltAim")) :: any
local Ice = require(ReplicatedStorage:WaitForChild("IceFX")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local HeroFX = require(ReplicatedStorage:WaitForChild("HeroFX")) :: any
local Movement = require(ReplicatedStorage:WaitForChild("Movement")) :: any
local Hud = require(ReplicatedStorage:WaitForChild("CombatHud")) :: any

-- Animation ------------------------------------------------------------------
local R15 = {
	Root = "Root", W = "Waist", N = "Neck", RS = "RightShoulder", RE = "RightElbow", LS = "LeftShoulder", LE = "LeftElbow",
	RH = "RightHip", RK = "RightKnee", LH = "LeftHip", LK = "LeftKnee",
}
local R6 = { Root = "RootJoint", N = "Neck", RS = "Right Shoulder", LS = "Left Shoulder", RH = "Right Hip", LH = "Left Hip" }
local LIMBS = { R = { "RightHand", "Right Arm" }, L = { "LeftHand", "Left Arm" }, F = { "RightFoot", "Right Leg" } }

type Pose = { [string]: { number } }
type Rig = { r6: boolean, joints: { [string]: any }, basis: { [string]: CFrame } }
type Playing = { kind: string, index: number, time: number, freeze: number, previous: Pose?, last: Pose?, rig: Rig, keys: any? }
local playing: { [Model]: Playing } = {}
local flinching: { [Model]: { time: number, rig: Rig } } = {}
local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function getRig(character: Model): Rig?
	local cached = rigs[character]
	if cached then return cached end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local r6 = humanoid.RigType == Enum.HumanoidRigType.R6
	local byName: { [string]: any } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then byName[d.Name] = d end
	end
	local rig: Rig = { r6 = r6, joints = {}, basis = {} }
	for key, name in (if r6 then R6 else R15) :: { [string]: string } do
		local joint = byName[name]
		if joint then
			rig.joints[key] = joint
			rig.basis[key] = if joint:IsA("Motor6D") then joint.C0.Rotation else CFrame.identity
		end
	end
	if not rig.joints.Root then return nil end -- still loading
	rigs[character] = rig
	return rig
end

local LOWER = { Root = true, RH = true, RK = true, LH = true, LK = true }
-- `lower` scales the weight of the legs and hips, so a stance can leave running alone.
local function applyPose(rig: Rig, pose: Pose, weight: number, lower: number?)
	for key, joint in rig.joints do
		local d = pose[key]
		if not d then continue end
		local x, y, z = d[1], d[2], d[3]
		if rig.r6 and key == "Root" and pose.W then -- R6 has no waist, give part of its twist to the body
			x, y = x + pose.W[1] * 0.6, y + pose.W[2] * 0.6
		end
		local cf = CFrame.fromOrientation(math.rad(x), math.rad(y), math.rad(z))
		if key == "Root" and pose.P then cf = CFrame.new(pose.P[1], pose.P[2], pose.P[3]) * cf end
		local basis = rig.basis[key] -- express the pose in the joint's own axes
		joint.Transform = joint.Transform:Lerp(basis:Inverse() * cf * basis, if lower and LOWER[key] then weight * lower else weight)
	end
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

type Stance = { kind: string, time: number, weight: number, run: number, on: boolean }
local stances: { [Model]: Stance } = {}

local function stepStance(character: Model, s: Stance, dt: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character:IsDescendantOf(workspace) or not humanoid or not root or (not s.on and s.weight <= 0) then
		stances[character] = nil
		return
	end
	local rig = getRig(character)
	if not rig then return end
	s.time += dt
	local active = s.on and humanoid.Health > 0 and not humanoid.Sit
	s.weight = math.clamp(s.weight + (if active then dt / 0.12 else -dt / 0.25), 0, 1)
	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local moving = velocity.Magnitude > 1.5 or (humanoid.FloorMaterial == Enum.Material.Air and not root.Anchored) -- on the stage of the entrance nobody falls
	s.run = math.clamp(s.run + (if moving then dt / 0.15 else -dt / 0.25), 0, 1)
	local run = smooth(0, 1, s.run)
	applyPose(rig, Moves.stance(s.kind, s.time, run), smooth(0, 1, s.weight), 1 - run)
end

-- Nothing animates the dummies on the server, so their standing and walking is drawn here.
type Doll = { time: number, walk: number, step: number }
local dolls: { [Model]: Doll } = {}
local function stepDoll(dummy: Model, doll: Doll, dt: number)
	local root = dummy:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rig = getRig(dummy)
	if not root or not rig or root.Anchored then return end -- anchored: frozen in ice
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	doll.time += dt
	doll.walk = math.clamp(doll.walk + (if speed > 1.5 then dt / 0.15 else -dt / 0.2), 0, 1)
	doll.step += math.min(speed, 16) * 0.85 * dt
	applyPose(rig, Moves.dummy(doll.time, doll.walk, doll.step, dummy:GetAttribute("Peaceful") == true), 1)
end
CollectionService:GetInstanceAddedSignal("Dummy"):Connect(function(dummy) dolls[dummy] = { time = 0, walk = 0, step = 0 } end)
CollectionService:GetInstanceRemovedSignal("Dummy"):Connect(function(dummy) dolls[dummy] = nil end)
for _, dummy in CollectionService:GetTagged("Dummy") do dolls[dummy] = { time = 0, walk = 0, step = 0 } end
CollectionService:GetInstanceAddedSignal("FireClone"):Connect(function(double) dolls[double] = { time = 0, walk = 0, step = 0 } end) -- the fire doubles walk the same way
CollectionService:GetInstanceRemovedSignal("FireClone"):Connect(function(double) dolls[double] = nil end)

-- People a power has taken hold of: anchored by the server, how they fly along their way is drawn here.
type Held = { root: BasePart, rig: Rig?, from: CFrame, path: any, pose: string, number: number, time: number, length: number, seized: boolean? }
local held: { [Model]: Held } = {}
function Heroes.pull(owner: Model)
	for _, h in held do
		if (h.path.mouth == owner or h.path.crown == owner) and h.root.Parent then h.root.CFrame = Heroes.along(h.path, h.from, h.time) end
	end
end

local RIDE = Heroes.index("five")
local leans: { [Player]: { number } } = setmetatable({}, { __mode = "k" }) :: any
-- PreSimulation runs after the Animator, so this layers stance and attacks over walking/idle.
RunService.PreSimulation:Connect(function(dt)
	for dummy, doll in dolls do stepDoll(dummy, doll, dt) end
	for character, s in stances do stepStance(character, s, dt) end
	for _, someone in Players:GetPlayers() do -- everybody leans into a run
		local character = someone.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local rig = if character and root and not root.Anchored and not playing[character] then getRig(character) else nil
		if not rig or not root then continue end
		local ahead, aside = leans[someone] and leans[someone][1] or 0, leans[someone] and leans[someone][2] or 0
		local x, z = Movement.lean(root)
		local k = 1 - math.exp(-dt * 9)
		ahead, aside = ahead + (x - ahead) * k, aside + (z - aside) * k
		leans[someone] = { ahead, aside }
		if math.abs(ahead) + math.abs(aside) > 0.2 then
			local basis = rig.basis.Root
			rig.joints.Root.Transform = basis:Inverse() * CFrame.fromOrientation(math.rad(ahead), 0, math.rad(aside)) * basis * rig.joints.Root.Transform
		end
	end
	for character, f in flinching do
		f.time += dt
		if f.time > 0.4 or not character.Parent then
			flinching[character] = nil
		elseif not playing[character] then
			applyPose(f.rig, Moves.flinch, smooth(0, 0.05, f.time) * (1 - smooth(0.12, 0.4, f.time)))
		end
	end
	for character, p in playing do
		if p.freeze > 0 then p.freeze -= dt else p.time += dt end
		local t = p.time / Moves.get(p.kind, p.index).duration
		local busy = character:GetAttribute("Riding") and p.index == RIDE or character:GetAttribute("Surfing") and p.kind == "ice" and p.index == Moves.WAVE or character:GetAttribute("Winging") and p.kind == "wind" and Heroes.slot(p.index) == "four"
		if t > 0.66 and busy then -- he keeps his arms out while he steers the dragon or stands on the wave
			t = 0.66
			p.time = t * Moves.get(p.kind, p.index).duration
		end
		if t >= 1 or not character.Parent then
			playing[character] = nil
			continue
		end
		local pose = if p.keys then Moves.along(p.keys, t) else Moves.sample(p.index, t, p.previous, p.kind)
		p.last = pose
		applyPose(p.rig, pose, (if p.previous then 1 else smooth(0, 0.1, t)) * (1 - smooth(0.7, 1, t)))
	end
	for target, c in Ult.captives do -- in the glass cube: anchored by the server, how they float, turn and shrink is drawn here
		local rig = getRig(target)
		if not target.Parent or not rig then
			Ult.captives[target] = nil
			continue
		end
		local cf, size, pose = Ult.hold(c)
		c.time = (c.time or 0) + dt
		if math.abs(size - (c.size or 1)) > 0.015 then -- not every frame, it touches every part of the body
			c.size = size
			target:ScaleTo(c.scale * size)
		end
		c.root.CFrame = cf
		applyPose(rig, pose, smooth(0, 0.2, c.time))
	end
	for target, h in held do
		h.time += dt
		local now = target:GetAttribute("Held") == true
		if not target.Parent or not h.root.Parent or h.time >= h.length or h.seized and not now then -- the server may let go earlier
			held[target] = nil
			continue
		end
		h.seized = h.seized or now
		h.root.CFrame = Heroes.along(h.path, h.from, h.time)
		h.rig = h.rig or getRig(target)
		if h.rig then applyPose(h.rig, Moves.held(h.pose, h.time, h.number), smooth(0, 0.15, h.time)) end
	end
end)

-- Heroes: each has a tag set by the server, an effects module for what he wears and a stance.
local function bindMode(tag: string, kind: string, effects: any, entrance: (Model, BasePart) -> ())
	local length = Moves.stances[kind].time
	local function on(character: Model, instant: boolean)
		local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root or not CollectionService:HasTag(character, tag) then return end
		HeroFX.warm(kind)
		effects.start(character, instant)
		stances[character] = { kind = kind, time = if instant then length else 0, weight = 0, run = 0, on = true }
		if not instant then entrance(character, root) end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(character) on(character, false) end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(character)
		effects.stop(character)
		local s = stances[character]
		if s and s.kind == kind then s.on = false end
	end)
	for _, character in CollectionService:GetTagged(tag) do task.spawn(on, character, true) end
end
bindMode("DragonArms", "dragon", Dragon, function(character, root)
	FX.sound(root, "Whoosh", 0.9, 0.55)
	task.delay(0.8, function() -- the stance locks in: both dragons roar
		if Dragon.isOn(character) then
			Dragon.roar(character)
			FX.sound(root, "Whoosh", 1, 0.4)
		end
	end)
end)
bindMode("AtomMode", "atom", Reactor, function(character, root)
	FX.sound(root, "Whoosh", 0.8, 0.4)
	task.delay(Moves.ATOM_BURST, function()
		if not Reactor.isOn(character) then return end
		Atom.burst(root)
		FX.sound(root, "Thunder", 0.6, 1)
		if character == player.Character then FX.shake(1.6, 0.4) end
	end)
end)
bindMode("IceMode", "ice", Ice, function(character, root)
	task.delay(Moves.ICE_FLARE, function()
		if not Ice.isOn(character) then return end
		Ice.flare(root)
		FX.sound(root, "Whoosh", 1, 0.8)
	end)
	task.delay(Moves.ICE_LAND, function()
		if not Ice.isOn(character) then return end
		Ice.land(character)
		FX.sound(root, "Thunder", 0.6, 1.5)
		if character == player.Character then FX.shake(1.6, 0.4) end
	end)
end)

local GHOST: { [string]: Color3 } = { dragon = Color3.fromRGB(255, 90, 20), ice = Color3.fromRGB(110, 205, 255), atom = Color3.fromRGB(175, 60, 255) } -- afterimages; also tells heroes from plain fighters
for kind, hero in Heroes.list do
	if GHOST[kind] then continue end -- the first three are above
	GHOST[kind] = hero.main
	bindMode(hero.tag, kind, HeroFX.modules[kind].aura, HeroFX.modules[kind].entrance)
end
local modeOf = Heroes.modeOf

local function swing(character: Model, index: number, kind: string)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local move = Moves.get(kind, index)
	local rig = getRig(character)
	if not root or not move or not rig then return end
	local old = playing[character]
	local previous: Pose? = nil
	if old and old.last and old.time / Moves.get(old.kind, old.index).duration < 0.85 then
		previous = table.clone(old.last)
		local r = (previous :: Pose).Root
		if r then (previous :: Pose).Root = { r[1], (r[2] + 180) % 360 - 180, r[3] } end -- unwind the spin kick
	end
	playing[character] = { kind = kind, index = index, time = 0, freeze = 0, previous = previous, rig = rig }

	if kind == "clone" then -- a blow of a fire double, or his owner sends them off
		if index == 3 then
			Circle.power(root, "dragon", { range = 0, impact = move.impact, radius = 5 })
		else
			task.delay(move.impact - 0.06, function() if root.Parent then Doubles.swing(root, index) end end)
		end
		return
	end
	local cold = (kind == "ice" or kind == "atom" or kind == "wind" or kind == "water" or kind == "poison" or kind == "earth" or kind == "bolt" or kind == "light" or kind == "demon" or kind == "void") and Heroes.slot(index) -- these ten gather their powers in a way of their own, without circles
	if cold then
		HeroFX.modules[kind].charge(character, root, cold, move.impact)
		if cold == "four" or cold == "five" then return end
	end
	local names = LIMBS[move.limb]
	local limb = character:FindFirstChild(names[1]) or character:FindFirstChild(names[2])
	local dragon = kind == "dragon"
	if limb and limb:IsA("BasePart") and not dragon then FX.trail(limb, move.duration, GHOST[if kind == "spear" then "ice" elseif kind == "storm" then "bolt" elseif kind == "dawn" then "light" elseif kind == "fiend" then "demon" else kind]) end
	if cold or kind == "spear" or kind == "storm" or kind == "dawn" or kind == "fiend" then return end
	if index == Moves.WAVE then -- every ability opens its magic circle; the one of the rain comes with "sky"
		if dragon then Circle.birth(root, kind, move.impact) else Circle.wave(root, kind, move.impact) end
	elseif index == Moves.SKILL then
		Circle.skill(root, kind, move.impact)
	elseif index == Moves.ULT and not dragon then -- under the dragon the floor breaks, without a circle
		Circle.cast(root, kind, move.impact)
	end
	if index == Moves.ULT and kind == "atom" then
		Ult.charge(character, root, move.impact)
		if character == player.Character then FX.widen(14, move.impact + 0.5) end -- the cube hangs high: show more of the sky
		return
	end
	if index >= Moves.POWERS then
		local slot = Heroes.slot(index) :: string
		if slot == "ult" then
			Circle.cast(root, kind, move.impact)
			if character == player.Character then FX.widen(10, move.impact + 0.6) end
		elseif not (kind == "dragon" and slot == "four") then -- his doubles tear out of the fire, with the same circle as all the rest nobody would tell them apart
			Circle.power(root, kind, Heroes.list[kind].powers[slot])
		end
		if kind == "dragon" and slot == "four" then
			Doubles.charge(character, root, move.impact, Heroes.list.dragon.powers.four.apart)
			return
		end
		if kind == "dragon" and slot == "five" then
			Wyrm.charge(character, root, move.impact)
			return
		end
		FX.waveCharge(root, move.impact, Vector3.new(0.9, 0.4, -1.4), kind)
		return
	elseif index == Moves.WAVE and dragon then
		Wyrm.charge(character, root, move.impact)
		return
	elseif index > Moves.COMBO then
		FX.waveCharge(root, move.impact, if index == Moves.WAVE then Vector3.new(1.3, -0.4, 0.6) else Vector3.new(0.9, 4.2, 0), kind)
		return
	end
	local newer = HeroFX.modules[kind]
	newer = if newer and newer.swing then newer else nil
	for i, moment in move.hits or { move.impact } do
		task.delay(math.max(moment - (if newer and newer.early then newer.early else 0.07), 0), function() -- early: who has to reach back first
			if not root.Parent then return end
			if newer then
				newer.swing(root, index)
			elseif dragon then
				Dragon.strike(character, root, if move.hits then 2 - i % 2 else index) -- a flurry changes hands
				FX.sound(root, "Whoosh", if index == 4 then 1 else 0.6, if index == 4 then 0.55 else 0.9 + i * 0.1)
			elseif kind == "atom" then
				FX.sound(root, "Whoosh", 0.9, if index == 4 then 0.4 else 0.6)
			else
				FX.swing(root, index, GHOST[kind] ~= nil)
			end
		end)
	end
	if GHOST[kind] then -- the blow itself
		task.delay(move.impact, function()
			if not root.Parent then return end
			if newer then
				newer.strike(root, index)
			elseif kind == "ice" then
				Ice.strike(root, index)
			elseif kind == "atom" then
				Atom.strike(root, index)
			elseif index == 4 then
				Rain.uppercut(root)
			end
			if character == player.Character and (index == 4 or kind == "atom") then FX.shake(if index == 4 then 1.8 else 0.8, 0.3) end
		end)
	end
	if index >= 3 then
		for i = 1, if index == 4 then 4 else 2 do
			task.delay(move.impact * 0.45 + i * 0.05, function()
				if character.Parent then FX.afterimage(character, if kind == "void" then HeroFX.modules.void.hue(os.clock() * 1.7) else GHOST[kind]) end
			end)
		end
	end
end

local function lunge(character: Model, index: number, kind: string) -- short step into the target
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local attachment = root and root:FindFirstChildOfClass("Attachment")
	local move = Moves.get(kind, index)
	if not root or not attachment then return end
	task.delay(math.max(move.impact - 0.12, 0), function()
		if not root.Parent then return end
		local force = Instance.new("LinearVelocity")
		force.Attachment0 = attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		force.MaxAxesForce = Vector3.new(60000, 0, 60000)
		local way = root.CFrame.LookVector * Vector3.new(1, 0, 1) * move.dash
		force.VectorVelocity = Movement.beside(root, way, true)
		force.Parent = root
		Power.during(0.12, function() -- stops in front of the target, else he runs through it and the next blow misses
			if force.Parent then force.VectorVelocity = Movement.beside(root, way, true) end
		end, function() force:Destroy() end)
	end)
end

-- The dash: pose, streaks and, for the own character, the push itself: a burst that dies down and flows into a run.
local function dash(character: Model, kind: string, way: Vector3?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rig = getRig(character)
	if not root or not rig then return end
	local mine = character == player.Character
	way = way or root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if (way :: Vector3).Magnitude < 0.01 then return end
	local to = (way :: Vector3).Unit
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if mine and not player:GetAttribute("ShiftLock") then root.CFrame = CFrame.lookAlong(root.Position, to) end
	local seen = if mine then root.CFrame:VectorToObjectSpace(to) else Vector3.new(0, 0, -1)
	if not mine then -- the others hear of it before they see him turn: only a locked view goes sideways or back
		local side = root.CFrame:VectorToObjectSpace(to)
		if character:GetAttribute("Locked") then seen = side end
	end
	playing[character] = { kind = kind, index = Moves.DASH, time = 0, freeze = 0, previous = nil, rig = rig, keys = Moves.dashKeys(seen.X, seen.Z) }
	Power.dash(character, root, GHOST[kind] or Color3.fromRGB(150, 200, 255), to)
	if not mine then return end
	FX.punchFov(-9, 0.45)
	local attachment = root:FindFirstChildOfClass("Attachment")
	if not humanoid or not attachment then return end
	local old = root:FindFirstChild("DashForce")
	if old then old:Destroy() end
	local air = humanoid.FloorMaterial == Enum.Material.Air
	local force = Instance.new("LinearVelocity")
	force.Name = "DashForce"
	force.Attachment0 = attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	force.MaxAxesForce = Vector3.new(90000, if air then 90000 else 0, 90000) -- in the air he flies straight
	force.VectorVelocity = Movement.beside(root, to * Moves.dashSpeed(0))
	force.Parent = root
	Power.during(Moves.dash.time, function(t)
		if not force.Parent then return end
		if character:GetAttribute("Stunned") or root.Anchored then force:Destroy() return end
		force.VectorVelocity = Movement.beside(root, to * Moves.dashSpeed(t))
	end, function()
		if not force.Parent then return end -- hit on the way, or the next dash has begun
		force:Destroy()
		Movement.carry(to)
	end)
end

-- Combo counter ----------------------------------------------------------------
local hitCount, lastHit = 0, 0
local comboGui = Instance.new("ScreenGui")
comboGui.Name = "ComboGui"
comboGui.ResetOnSpawn = false
comboGui.Parent = player:WaitForChild("PlayerGui")
local comboLabel = Instance.new("TextLabel")
comboLabel.BackgroundTransparency = 1
comboLabel.AnchorPoint = Vector2.new(0, 0.5)
comboLabel.Position = UDim2.new(0, 30, 0.38, 0)
comboLabel.Size = UDim2.fromOffset(260, 60)
comboLabel.Font = Enum.Font.GothamBlack
comboLabel.TextSize = 40
comboLabel.TextXAlignment = Enum.TextXAlignment.Left
comboLabel.TextColor3 = Color3.new(1, 1, 1)
comboLabel.TextTransparency = 1
comboLabel.Rotation = -5
comboLabel.Text = ""
comboLabel.Parent = comboGui
local comboStroke = Instance.new("UIStroke")
comboStroke.Color = Color3.fromRGB(40, 110, 255)
comboStroke.Thickness = 3
comboStroke.Transparency = 1
comboStroke.Parent = comboLabel
local comboScale = Instance.new("UIScale")
comboScale.Parent = comboLabel

local function countHit()
	local now = os.clock()
	hitCount = if now - lastHit > 2 then 1 else hitCount + 1
	lastHit = now
	comboLabel.Text = `КОМБО x{hitCount}`
	comboLabel.TextTransparency = 0
	comboStroke.Transparency = 0
	comboScale.Scale = 1.5
	TweenService:Create(comboScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2, function()
		if lastHit ~= now then return end
		TweenService:Create(comboLabel, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(comboStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end)
end

-- Server events ------------------------------------------------------------------
type Hit = { target: Model?, position: Vector3, direction: Vector3, index: number, attacker: Model?, damage: number, kind: string }

local function onHit(hit: Hit)
	local kind = hit.kind
	local move = Moves.get(kind, hit.index)
	local heavy = move.heavy == true
	local attackerCharacter = hit.attacker
	local mine = attackerCharacter ~= nil and attackerCharacter == player.Character
	local victim = hit.target ~= nil and hit.target == player.Character

	local wave = hit.index > Moves.COMBO
	if kind == "boss" then -- the first four blows are the dragon's
		FX.goldImpact(hit.position, if heavy then 1.1 else 0.6, if hit.index > 4 then "titan" else "boss")
	elseif kind == "clone" then
		FX.goldImpact(hit.position, 0.3, "dragon")
	elseif hit.index == Moves.RAIN then
		-- the ray itself is the effect
	elseif wave and (kind == "bolt" or kind == "light" or kind == "demon" or kind == "void") then -- his bolts, his glass, his hands are the effect
		if Heroes.slot(hit.index) ~= "ult" then FX.goldImpact(hit.position, 0.3, kind) end
	elseif move.soft then -- one of many small ones
		FX.goldImpact(hit.position, 0.32, kind)
	elseif wave then
		FX.goldImpact(hit.position, if heavy then 1 else 0.5, kind)
	elseif GHOST[kind] then
		FX.goldImpact(hit.position, if kind == "light" or kind == "demon" or kind == "void" then (if heavy then 0.5 else 0.32) elseif heavy then 1.2 elseif kind == "atom" then 0.9 elseif hit.index == 3 and kind == "ice" then 0.75 else 0.55, kind)
	else
		FX.impact(hit.position, hit.direction, hit.index, false)
	end
	FX.damageNumber(hit.position, hit.damage, heavy)

	local pause = if kind == "dragon" and not heavy then 0.025 elseif kind == "atom" then (if heavy then 0.18 else 0.1) elseif heavy then 0.13 elseif hit.index == 3 then 0.08 else 0.05 -- hit stop
	local p = attackerCharacter and playing[attackerCharacter]
	if p and not wave then p.freeze = pause end
	if hit.target and not (move.soft and held[hit.target]) then
		if not (move.soft and kind == "light") then FX.flash(hit.target) end -- his many small hits would keep them white
		local rig = getRig(hit.target)
		if rig then flinching[hit.target] = { time = -pause, rig = rig } end
	end
	if heavy and not wave and not GHOST[kind] then -- the characters bring their own
		local ignore: { Instance } = {}
		if hit.target then table.insert(ignore, hit.target) end
		if attackerCharacter then table.insert(ignore, attackerCharacter) end
		FX.finisher(hit.position, false, ignore)
	end

	local camera = workspace.CurrentCamera
	if mine then countHit() end
	if move.soft then
		if victim then FX.shake(0.4, 0.12) end
	elseif mine or victim then
		FX.shake(if heavy then 2.6 else 0.7, if heavy then 0.55 else 0.18)
		FX.punchFov(if heavy then 16 else 4, if heavy then 0.6 else 0.22)
		if heavy and kind ~= "bolt" and kind ~= "light" and kind ~= "demon" and kind ~= "void" and not (kind == "atom" and hit.index == Moves.ULT_END) and not (kind == "dragon" and (wave or hit.index == Moves.RAIN_FINAL or hit.index == Moves.SKILL_END)) then FX.screenFlash() end -- these keep their colours
	elseif heavy and camera and (camera.CFrame.Position - hit.position).Magnitude < 70 then
		FX.shake(1, 0.4)
	end
end

local refund: () -> () = function() end
local PLACES: { [string]: (any, any) -> Vector3 } = { -- where the picture of an event is; the others belong to somebody and are always shown
	hit = function(a) return a.position end, power = function(_, d) return d.Position end, cast = function(_, d) return d.at end,
	sky = function(a) return a.Position end, ray = function(a) return a end, wave = function(a) return a.Position end,
}
local function show(kind: string, a: any, b: any, c: any, d: any, ...)
	if kind == "swing" then
		if a then swing(a, b, c or "normal") end -- nil if that character is not streamed in
	elseif kind == "hit" then
		onHit(a)
	elseif kind == "dash" then
		if a then dash(a, b, c) end
	elseif kind == "cage" then -- a: caster, b: everyone the glass cube has seized
		if a then Ult.cage(a, b) end
	elseif kind == "power" then -- a: caster, b: character kind, c: "skill" or "ult", d: place
		if c == "ult" and b == "dragon" then -- shakes the screen and leads the camera by itself
			Dive.play(a, d)
			return
		elseif c == "ult" then
			Ult.play(a, b, d.Position)
		elseif b == "dragon" then -- shakes the screen by itself
			FireRay.play(d.Position, Moves.powers[b][c])
			Circle.place(d.Position, b, c, Moves.powers[b][c])
			return
		else
			Power.play(a, b, d)
		end
		if c == "ult" and b == "atom" then return end -- shakes the screen by itself: when it goes off depends on who is in it
		local p = Moves.powers[b][c]
		local near = (workspace.CurrentCamera.CFrame.Position - d.Position).Magnitude < 150
		if near then
			FX.shake(if c == "ult" then 1.8 else 0.9, 0.4)
			task.delay(p.time, FX.shake, if c == "ult" then 3.4 else 1.8, if c == "ult" then 0.9 else 0.45)
		end
		if c == "ult" and a and a == player.Character then
			FX.widen(14, p.time)
			task.delay(p.time, FX.punchFov, 16, 0.8)
			task.delay(p.time, FX.screenFlash)
		end
	elseif kind == "cast" then -- the powers of HeroData. a: caster, b: hero, c: which button, d: what the server knows about it
		if a then HeroFX.cast(a, b, c, d) end
	elseif kind == "cue" then
		if a then HeroFX.cue(a, b, c, d, ...) end
	elseif kind == "hold" then -- b: everyone it has taken hold of and their way, c: seconds
		for _, h in b do
			local root = h.target and h.target:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then held[h.target] = { root = root, rig = getRig(h.target), from = h.from, path = h.path, pose = h.pose, number = h.number or 1, time = 0, length = c } end
			if h.target == player.Character and h.path.mouth then Dive.watch(h.path.mouth) end
		end
	elseif kind == "gift" then -- of the rebirth. a: who, b: which one, c, d: what belongs to it
		if a then GiftFX.play(a, b, c, d) end
	elseif kind == "heal" then
		if a then HeroFX.heal(a, b) end
	elseif kind == "arc" then
		if a and b then HeroFX.arc(a, b) end
	elseif kind == "status" then -- a: victim, b: which power, c: value
		if a then Status.set(a, b, c) end
	elseif kind == "tick" then -- burning, or c: poison
		local root = a and a:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then FX.damageNumber(root.Position, b, false, if c == "poison" then Color3.fromRGB(196, 132, 255) else Color3.fromRGB(255, 140, 40)) end
	elseif kind == "sky" then -- the rain opens its magic circle. a: place, b: mode
		local rain = Moves.rainOf(b)
		local time = rain.open + rain.count * rain.interval * 1.1 + 0.9 -- closes behind the last blow
		Circle.rain(a, b, time)
		if (workspace.CurrentCamera.CFrame.Position - a.Position).Magnitude < 60 then FX.widen(12, time) end
	elseif kind == "ray" then -- a: ground, b: where it leaves the circle, c: scale, d: mode
		local final = c > 2
		local fall = Moves.rainFall[d][if final then 2 else 1]
		Circle.drop(b, d, c)
		if d == "dragon" then
			Wyrm.meteor(a, b, c, fall, final)
		elseif d == "ice" then
			Rain.lance(a, b, c, fall)
		else
			FX.ray(a, b, c, fall)
		end
		local camera = workspace.CurrentCamera
		if camera and (camera.CFrame.Position - a).Magnitude < 100 then
			task.delay(fall, FX.shake, if final then 2.4 else 0.6, if final then 0.6 else 0.15)
		end
	elseif kind == "wave" then
		local mode = d or modeOf(b)
		if mode == "dragon" then Wyrm.wave(a, b, Moves.waveOf(mode)) else FX.wave(a, Moves.wave, if b then { b } else {}, mode) end
		local camera = workspace.CurrentCamera
		if c == player then
			FX.punchFov(-14, 0.9)
			if mode ~= "dragon" then FX.screenFlash() end -- the dragon has to be seen from his first moment
		end
		if c == player or (camera and (camera.CFrame.Position - a.Position).Magnitude < 110) then
			FX.shake(if c == player then 2.2 else 1.2, 0.8)
		end
	elseif kind == "push" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then return end
		if b then humanoid:ChangeState(Enum.HumanoidStateType.FallingDown) else Movement.push(a) end
		root.AssemblyLinearVelocity = a
	end
end
remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, ...)
	if kind == "giftBack" then -- it did not work: the button does not rest
		refund()
		return
	end
	local where = PLACES[kind]
	local place = if where then where(a, d) else nil
	if place and kind ~= "cast" and FX.unseen(place) then return end -- HeroFX decides about a cast by itself
	FX.at(place, show, kind, a, b, c, d, ...)
end)

-- What the player does --------------------------------------------------------------
local FLAT = Vector3.new(1, 0, 1)
local index, last, holding = 0, 0, false
local lastKind = "normal"
local busyUntil = 0
local touch = false -- plays with fingers: no cursor to aim with
local ready: { [string]: number }, total: { [string]: number } = {}, {} -- when a button works again, how long it rests

local function body(): (Model?, BasePart?) -- the own hero, if he can do anything now
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root or humanoid.Health <= 0 or character:GetAttribute("Stunned") or character:GetAttribute("Riding") or character:GetAttribute("Surfing") or character:GetAttribute("Winging") or character:GetAttribute("Burrowed") or Scene.running() or player:GetAttribute("Menu") or player:GetAttribute("Watching") then return nil, nil end
	return character, root
end

local function attack()
	local character, root = body()
	if not character or not root then return end
	local now = os.clock()
	if now < busyUntil then return end
	local since = now - last
	if index > 0 and since < Moves.get(lastKind, index).lock then return end
	local kind = modeOf(character)
	if kind ~= lastKind then index = 0 end -- the server does the same
	lastKind = kind
	index = if since > Moves.COMBO_RESET or index == Moves.COMBO then 1 else index + 1
	last = now
	local target = if player:GetAttribute("ShiftLock") or root.Anchored then nil else Movement.front(root, 9)
	if target then root.CFrame = CFrame.lookAlong(root.Position, ((target.Position - root.Position) * Vector3.new(1, 0, 1)).Unit) end
	swing(character, index, kind) -- play at once, the server confirms the hit
	remote:FireServer()
	lunge(character, index, kind)
end

local function face(root: BasePart, way: Vector3) -- turn to a place, but not somebody who is held
	way *= FLAT
	if way.Magnitude > 1 and not root.Anchored then root.CFrame = CFrame.lookAlong(root.Position, way.Unit) end
end

local hud: any = nil

-- While a ray or a breath lasts, the hero keeps turning to the cursor or to the nearest enemy.
local TURN = math.rad(200) -- per second
local function steer(character: Model, root: BasePart, range: number, delay: number, time: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	humanoid.AutoRotate = false
	Power.during(delay + time, function(_, dt)
		if not root.Parent or root.Anchored or humanoid.Health <= 0 or player:GetAttribute("ShiftLock") then return end
		local goal = Aim.quick(character, range, touch or hud.over())
		local way = if goal then (goal - root.Position) * FLAT else Vector3.zero
		if way.Magnitude < 2 then return end
		local look = root.CFrame.LookVector * FLAT
		local angle = math.atan2(look.Z * way.X - look.X * way.Z, look:Dot(way))
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.clamp(angle, -TURN * dt, TURN * dt), 0) * root.CFrame.Rotation
	end, function()
		if humanoid.Parent then humanoid.AutoRotate = not player:GetAttribute("ShiftLock") end
	end)
end

local OLD_REACH = { wave = 60, rain = 0, skill = 0 } -- the older powers: how far away an enemy is looked for to turn to him

-- Where the next dash of the light hero goes: where he walks, else to the cursor, else round the corner, so that three presses on the spot close a triangle too.
local function lineWay(character: Model, root: BasePart): Vector3?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local walk = if humanoid then humanoid.MoveDirection * FLAT else Vector3.zero
	if walk.Magnitude > 0.2 then return walk.Unit end
	local spot = if touch or hud.over() then nil else Aim.quick(character, 40, false)
	local to = if spot then (spot - root.Position) * FLAT else Vector3.zero
	if to.Magnitude > 3 then return to.Unit end
	local look = CFrame.Angles(0, math.rad(120), 0) * (root.CFrame.LookVector * FLAT)
	return if look.Magnitude > 0.01 then look.Unit else nil
end

local guided = 0
local told: { [string]: number } = {} -- how often a hint has been shown
local function cast(press: string, aim: Vector3?)
	local slot, loot = press, nil :: string? -- the button for the stolen power: from here on it is the button of the hero it was taken from
	if press == "stolen" then
		local theirs, button = Heroes.stolen(player.Character)
		if not theirs or not button then
			hud.say("Сначала укради способность врага", Color3.fromRGB(255, 215, 120))
			return
		end
		slot, loot = button, theirs
	end
	local whose = loot or modeOf(player.Character) -- the second presses below belong to one hero each
	if slot == "five" and whose == "dragon" and player.Character and player.Character:GetAttribute("Riding") then -- the second press: his dragon blows up
		remote:FireServer(press)
		return
	end
	if slot == "wave" and whose == "ice" and player.Character and player.Character:GetAttribute("Surfing") then -- the wave breaks now
		remote:FireServer(press)
		return
	end
	if slot == "four" and whose == "wind" and player.Character and player.Character:GetAttribute("Winging") then -- he folds his wings and dives
		remote:FireServer(press, aim or Aim.quick(player.Character, Heroes.list.wind.powers.four.sight, touch or hud.over()))
		return
	end
	if slot == "skill" and whose == "earth" and player.Character and player.Character:GetAttribute("Burrowed") then -- out of the ground
		remote:FireServer(press)
		return
	end
	local character, root = body()
	if not character or not root then return end
	local now, kind = os.clock(), loot or modeOf(character)
	if not Heroes.has(kind, slot) then return end
	if not loot and not player:GetAttribute("Has_" .. slot) then -- not bought yet
		hud.say(hud.shortOf(slot), Color3.fromRGB(255, 215, 120))
		return
	end
	if now < busyUntil then return end
	if slot == "four" and kind == "dragon" and character:GetAttribute("Clones") then -- the second press sends the doubles off
		busyUntil = now + Moves.get("clone", 3).lock
		swing(character, 3, "clone")
		remote:FireServer(press)
		return
	end
	if slot == "rain" and kind == "ice" and character:GetAttribute("Spears") then -- every press sends one of the spears off
		busyUntil = now + Moves.get("spear", 1).lock
		aim = aim or Aim.quick(character, Heroes.list.ice.powers.rain.sight, touch or hud.over())
		if aim then face(root, aim - root.Position) end
		swing(character, 1, "spear")
		remote:FireServer(press, aim)
		return
	end
	local next = if kind ~= "bolt" then nil elseif slot == "wave" and character:GetAttribute("Rod") then 1 elseif slot == "rain" then character:GetAttribute("Drums") else nil
	if next then -- the bolt into the rod, or the next beat of the drums
		busyUntil = now + Moves.get("storm", next).lock
		swing(character, next, "storm")
		remote:FireServer(press)
		return
	end
	next = if kind ~= "light" then nil elseif slot == "rain" and character:GetAttribute("Plumes") then 1 elseif slot == "skill" and character:GetAttribute("Lines") then 2 elseif slot == "five" and character:GetAttribute("Glazed") then 3 else nil
	if next then -- the feathers come home, the next dash, the glass flies
		busyUntil = now + Moves.get("dawn", next).lock
		local way: Vector3? = nil
		if next == 2 then
			way = lineWay(character, root)
			if way then face(root, way) end
		end
		swing(character, next, "dawn")
		remote:FireServer(press, way)
		return
	end
	next = if kind ~= "demon" then nil elseif slot == "wave" and character:GetAttribute("Grip") then 1 elseif slot == "rain" and character:GetAttribute("Heart") then (if character:GetAttribute("Heart") == 1 then 3 else 2) elseif slot == "skill" and character:GetAttribute("Gates") then 4 else nil
	if next then -- he throws, squeezes the heart, goes back through the gates
		busyUntil = now + Moves.get("fiend", next).lock
		swing(character, next, "fiend")
		remote:FireServer(press)
		return
	end
	if now < (ready[press] or 0) then return end
	if Heroes.waits(character, kind, slot) then
		hud.say("РАСПАД вернётся, когда погибнет тот враг или ты", Color3.fromRGB(225, 160, 255))
		return
	end
	if slot == "ult" and (player:GetAttribute("Ult") or 0) < Moves.ult.need then return end
	local number, rest = Heroes.move(kind, slot)
	if player:GetAttribute("Rush") then rest = 0 end
	local p = if Heroes.list[kind] then Heroes.list[kind].powers[slot] else {}
	local reach = if p.hit then (if p.range > 0 then p.range else p.length or p.reach or 0) else OLD_REACH[slot] or 0
	if not aim and reach > 0 then aim = Aim.quick(character, reach, touch or hud.over()) end
	local lock = Moves.get(kind, number).lock
	busyUntil = now + lock
	ready[press], total[press] = now + rest, rest
	index = 0
	if aim then face(root, aim - root.Position) end
	if slot == "ult" then Ult.title(kind) end
	swing(character, number, kind)
	remote:FireServer(press, aim)
	if slot == "four" and kind == "wind" and guided < 2 then
		guided += 1
		hud.say(if touch then "Лети: веди пальцем. Ещё нажатие: удар вниз" else `Лети: веди мышью. Ещё раз {Heroes.KEYS[press]}: удар вниз`, Color3.fromRGB(190, 240, 225))
	end
	if kind == "earth" and (slot == "skill" or slot == "four") and (told[slot] or 0) < 2 then
		told[slot] = (told[slot] or 0) + 1
		local key = if touch then "Ещё нажатие" else `Ещё раз {Heroes.KEYS[press]}`
		hud.say(if slot == "skill" then `Иди под врага. {key}: удар снизу` else "Голем бьёт вместе с тобой. Рывка пока нет", Color3.fromRGB(236, 210, 170))
	end
	if slot == "five" and kind == "dragon" and guided < 2 then -- the first times: how the dragon is led
		guided += 1
		hud.say(if touch then "Веди дракона пальцем. Ещё нажатие: взрыв" else `Веди дракона мышью. Ещё раз {Heroes.KEYS[press]}: взрыв`, Color3.fromRGB(255, 190, 90))
	end
	if kind == "ice" and (slot == "wave" or slot == "rain") and (told[slot] or 0) < 2 then
		told[slot] = (told[slot] or 0) + 1
		local key = if touch then "Ещё нажатие" else `Ещё раз {Heroes.KEYS[press]}`
		hud.say(if slot == "wave" then `Поворачивай волну ходьбой. {key}: удар` else `{key}: бросок копья. Их шесть`, Color3.fromRGB(150, 225, 255))
	end
	if kind == "bolt" and (slot == "wave" or slot == "rain") and (told[slot] or 0) < 2 then
		told[slot] = (told[slot] or 0) + 1
		local key = if touch then "Ещё нажатие" else `Ещё раз {Heroes.KEYS[press]}`
		hud.say(if slot == "wave" then `{key}: молния ударит в штырь` else `{key}: следующий удар в барабан. Их три`, Color3.fromRGB(255, 222, 140))
	end
	if kind == "light" and (slot == "rain" or slot == "skill" or slot == "four" or slot == "five") and (told[slot] or 0) < 2 then
		told[slot] = (told[slot] or 0) + 1
		local key = if touch then "Ещё нажатие" else `Ещё раз {Heroes.KEYS[press]}`
		hud.say(if slot == "rain" then `{key}: перья летят назад` elseif slot == "skill" then `{key}: следующий рывок. Их три` elseif slot == "four" then "Бей его: чем больше урона, тем тяжелее чаша" else `Лови удары стеной. {key}: осколки во врагов`, Color3.fromRGB(255, 226, 150))
	end
	if kind == "demon" and (slot == "wave" or slot == "rain" or slot == "skill" or slot == "four" or slot == "five") and (told[slot] or 0) < 2 then
		told[slot] = (told[slot] or 0) + 1
		local key = if touch then "Ещё нажатие" else `Ещё раз {Heroes.KEYS[press]}`
		hud.say(if slot == "wave" then `Повернись куда хочешь. {key}: бросок` elseif slot == "rain" then `{key}: сжать сердце. Три раза` elseif slot == "skill" then `{key}: назад через врата` elseif slot == "four" then "Пока нить горит, часть урона по тебе получает он" else "Бей: лапы достают далеко и лечат тебя", Color3.fromRGB(255, 130, 130))
	end
	if kind == "void" and (slot == "wave" or slot == "five") and (told[slot] or 0) < 2 then
		told[slot] = (told[slot] or 0) + 1
		hud.say(if slot == "five" then "Пока зеркала вокруг тебя, удары летят обратно" elseif touch then "Попал? Его способность на новой кнопке" else `Попал? Его способность на кнопке {Heroes.KEYS.stolen}`, Color3.fromRGB(170, 215, 255))
	end
	if p.length and p.ticks and p.time and p.soft then steer(character, root, p.length, p.impact, p.time) end
end

local function aimUlt(input: InputObject?)
	local character = body()
	if not character then return end
	local kind = modeOf(character)
	if not Heroes.has(kind, "ult") then return end
	if not player:GetAttribute("Has_ult") or (player:GetAttribute("Ult") or 0) < Moves.ult.need then
		hud.say(hud.shortOf("ult") or "Ульта заряжается от твоих ударов", Color3.fromRGB(255, 215, 120))
		return
	end
	Aim.start(character, kind, Heroes.list[kind].main, input, function(target)
		if target then cast("ult", target) end
	end)
end

local function loot() -- a new power in his hand rests from nothing
	ready.stolen = 0
end
remote.OnClientEvent:Connect(function(event: string, press: any)
	if event ~= "missed" then return end -- nobody was there to be caught: the button is free again
	ready[press], total[press] = os.clock() + 0.7, 0.7
	hud.say("Рядом нет врага. Способность не потрачена", Color3.fromRGB(255, 215, 120))
end)
local function hands(character: Model) character:GetAttributeChangedSignal("Stolen"):Connect(loot) end
player.CharacterAdded:Connect(hands)
if player.Character then hands(player.Character) end

local spent: { number } = {} -- when each used dash comes back
local dashedAt = 0
local function dashes(): (number, number) -- how many are left, when the next one comes
	local now = os.clock()
	while spent[1] and spent[1] <= now do table.remove(spent, 1) end
	return Moves.dash.count - #spent, spent[1] or now
end
local function tryDash()
	local character, root = body()
	if not character or not root or root.Anchored then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local now = os.clock()
	if humanoid.Sit or now < busyUntil or now < dashedAt + Moves.dash.gap then return end
	if character:GetAttribute("LostRightLeg") or character:GetAttribute("LostLeftLeg") then
		hud.say("Без ноги рывка нет", Color3.fromRGB(225, 160, 255))
		return
	end
	if character:GetAttribute("Golem") then
		hud.say("С големом рывка нет", Color3.fromRGB(236, 210, 170))
		return
	end
	if not player:GetAttribute("Rush") then
		if dashes() <= 0 then return end
		table.insert(spent, now + Moves.dash.cooldown)
	end
	dashedAt = now
	local way = Movement.wish() -- where the stick points, else straight ahead
	if way.Magnitude < 0.1 then way = root.CFrame.LookVector * FLAT end
	if way.Magnitude < 0.01 then return end
	dash(character, modeOf(character), way.Unit)
	remote:FireServer("dash", way.Unit)
end

-- The gift of the rebirth: the same button for every hero (HeroGifts).
local function gift()
	local character, root = body()
	local own = Rebirth.GIFTS[Rebirth.gift(player:GetAttribute("Rebirths"), player:GetAttribute("Set_gift")) or 0]
	if not character or not root or not own then return end
	local now = os.clock()
	if now < busyUntil or now < (ready.gift or 0) then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	if own.id == "heal" and humanoid.Health >= humanoid.MaxHealth - 0.5 then
		hud.say("Здоровье и так полное", Color3.fromRGB(150, 255, 170))
		return
	end
	local way = Movement.wish()
	if way.Magnitude < 0.1 then way = root.CFrame.LookVector * FLAT end
	if not player:GetAttribute("Rush") then ready.gift, total.gift = now + own.cooldown, own.cooldown end
	remote:FireServer("gift", way)
end
refund = function() ready.gift = 0 end

player:GetAttributeChangedSignal("Rush"):Connect(function()
	table.clear(ready)
	table.clear(spent)
end) -- a present of the owner of the game (AdminServer): nothing has to rest

local function punch(on: boolean)
	holding = on
	if on then attack() end
end
RunService.Heartbeat:Connect(function()
	if holding then attack() end
end)

-- Settings: how rich the effects are and what may shake or flash. "AUTO" steps down when the device cannot keep up.
local LADDER = { "LOW", "MEDIUM", "HIGH", "ULTRA" }
local settings = { quality = "AUTO", shake = true, flash = true, music = true, gift = 1 } -- MusicClient listens to Set_music
local auto = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then 2 else 3
local function apply()
	FX.setQuality(if settings.quality == "AUTO" then LADDER[auto] else settings.quality)
	FX.shakes, FX.flashes = settings.shake, settings.flash
	if hud then hud.settings() end
end
task.spawn(function()
	local slow = 0
	while true do
		local frames, from = 0, os.clock()
		local count = RunService.RenderStepped:Connect(function() frames += 1 end)
		task.wait(2)
		count:Disconnect()
		slow = if frames / (os.clock() - from) < 32 then slow + 1 else 0
		if slow >= 3 and settings.quality == "AUTO" and auto > 1 then
			auto, slow = auto - 1, 0
			apply()
		end
	end
end)

local tycoon = ReplicatedStorage:WaitForChild("Tycoon", 20) :: RemoteEvent? -- sells the heroes and keeps the settings
hud = Hud.build({
	attack = punch, dash = tryDash, dashes = dashes, cast = cast, gift = gift, aim = aimUlt, mode = function() return modeOf(player.Character) end, aiming = Aim.state, ready = ready, total = total, settings = settings,
	pick = function(kind) remote:FireServer(kind) end,
	buy = function(kind) if tycoon then tycoon:FireServer("hero", kind) end end,
	robux = function(key) if tycoon then tycoon:FireServer("shop", key) end end,
	touch = function(on) touch = on end,
	set = function(name, value)
		(settings :: any)[name] = value
		apply()
		if tycoon then tycoon:FireServer("settings", settings) end
	end,
})
local function restore() -- what was chosen the last time
	for name in settings do
		local value = player:GetAttribute("Set_" .. name)
		if value ~= nil then (settings :: any)[name] = value end
	end
	apply()
end
for name in table.clone(settings) do player:GetAttributeChangedSignal("Set_" .. name):Connect(restore) end
restore()

-- After a dash through a crowd somebody may stand right between the camera and the own hero: whoever does is a ghost for as long as he stands there.
-- In the film of an ultimate it is whoever stands much nearer to the lens than what is being filmed.
local GHOST = 0.7
local ghosts: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function haunt(body: Model, on: boolean)
	ghosts[body] = if on then true else nil
	for _, d in body:GetDescendants() do
		if not (d:IsA("BasePart") or d:IsA("Decal")) then continue end
		local now = (d :: any).LocalTransparencyModifier
		if math.abs(now - (if on then 0 else GHOST)) < 0.01 then (d :: any).LocalTransparencyModifier = if on then GHOST else 0 end -- who is hidden for another reason stays hidden
	end
end
task.spawn(function()
	while true do
		task.wait(0.1)
		local own, camera = player.Character, workspace.CurrentCamera
		if not camera then continue end
		local root = own and own:FindFirstChild("HumanoidRootPart") :: BasePart?
		local eye = camera.CFrame.Position
		local way = if root and camera.CameraType ~= Enum.CameraType.Scriptable then root.Position - eye else Vector3.zero
		for _, body in workspace:GetChildren() do
			if body == own or not body:IsA("Model") or not body:FindFirstChildOfClass("Humanoid") then continue end
			local middle = body:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hides = false
			if middle and Scene.far then
				local gap = middle.Position - eye
				hides = gap.Magnitude < Scene.far * 0.45 and gap:Dot(camera.CFrame.LookVector) > 0
			elseif middle and way.Magnitude > 4 then
				local far = (middle.Position - eye):Dot(way.Unit)
				local aside = 3.4 + 4 * (1 - math.clamp(far / way.Magnitude, 0, 1)) -- right before the lens a body fills the picture even from the side
				hides = far > -1 and far < way.Magnitude - 2.5 and (eye + way.Unit * far - middle.Position).Magnitude < aside
			end
			if hides ~= (ghosts[body] == true) then haunt(body, hides) end
		end
	end
end)

-- The first hero is picked at the entrance (EntryClient). Later the owner of the game can let somebody begin again: then the menu asks.
player:GetAttributeChangedSignal("Hero"):Connect(function()
	if not player:GetAttribute("Hero") then hud.open(true) end
end)

local KEYS: { [Enum.KeyCode]: string } = {}
for i, slot in Heroes.SLOTS do
	KEYS[(Enum.KeyCode :: any)[Heroes.KEYS[slot]]] = slot
	KEYS[({ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six })[i]] = slot
end
KEYS[(Enum.KeyCode :: any)[Heroes.KEYS.stolen]] = "stolen"
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local slot = KEYS[input.KeyCode]
	if slot == "ult" then aimUlt(nil) elseif slot then cast(slot) end
	if input.KeyCode == Enum.KeyCode.Q then tryDash() end
	if input.KeyCode == Enum.KeyCode[Rebirth.KEY] then gift() end
	if input.KeyCode == Enum.KeyCode.H then hud.open(not player:GetAttribute("Menu")) end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then punch(true) end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then punch(false) end
	if KEYS[input.KeyCode] == "ult" then Aim.release() end
end)
UserInputService.WindowFocusReleased:Connect(function() holding = false end)

Movement.start(function(character, root) -- the second jump: a flip on a ring of air
	local rig, kind = getRig(character), modeOf(character)
	if rig then playing[character] = { kind = kind, index = Moves.FLIP, time = 0, freeze = 0, previous = nil, rig = rig } end
	Power.hop(root, if Heroes.list[kind] then Heroes.list[kind].main else Color3.fromRGB(150, 200, 255))
end, Power.land)
