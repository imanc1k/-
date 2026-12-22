-- Input, procedural full-body animation and screen feel for the four-hit combo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any
local Status = require(ReplicatedStorage:WaitForChild("StatusFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Ult = require(ReplicatedStorage:WaitForChild("UltFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any
local Aim = require(ReplicatedStorage:WaitForChild("UltAim")) :: any
local Ice = require(ReplicatedStorage:WaitForChild("IceFX")) :: any


-- Animation ------------------------------------------------------------------
local R15 = {
	Root = "Root", W = "Waist", N = "Neck", RS = "RightShoulder", RE = "RightElbow", LS = "LeftShoulder", LE = "LeftElbow",
	RH = "RightHip", RK = "RightKnee", LH = "LeftHip", LK = "LeftKnee",
}
local R6 = { Root = "RootJoint", N = "Neck", RS = "Right Shoulder", LS = "Left Shoulder", RH = "Right Hip", LH = "Left Hip" }
local LIMBS = { R = { "RightHand", "Right Arm" }, L = { "LeftHand", "Left Arm" }, F = { "RightFoot", "Right Leg" } }

type Pose = { [string]: { number } }
type Rig = { r6: boolean, joints: { [string]: any }, basis: { [string]: CFrame } }
type Playing = { kind: string, index: number, time: number, freeze: number, previous: Pose?, last: Pose?, rig: Rig }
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
	local moving = velocity.Magnitude > 1.5 or humanoid.FloorMaterial == Enum.Material.Air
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

-- PreSimulation runs after the Animator, so this layers stance and attacks over walking/idle.
RunService.PreSimulation:Connect(function(dt)
	for dummy, doll in dolls do stepDoll(dummy, doll, dt) end
	for character, s in stances do stepStance(character, s, dt) end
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
		if t >= 1 or not character.Parent then
			playing[character] = nil
			continue
		end
		local pose = Moves.sample(p.index, t, p.previous, p.kind)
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
end)

-- Modes: fire dragons and ice. Each has a tag set by the server, an effects module and a stance.
local function bindMode(tag: string, kind: string, effects: any, entrance: (Model, BasePart) -> ())
	local length = Moves.stances[kind].time
	local function on(character: Model, instant: boolean)
		local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root or not CollectionService:HasTag(character, tag) then return end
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
bindMode("AtomMode", "atom", Atom, function(character, root)
	FX.sound(root, "Whoosh", 0.8, 0.4)
	task.delay(Moves.ATOM_BURST, function()
		if not Atom.isOn(character) then return end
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

local function modeOf(character: Model?): string
	return if Ice.isOn(character) then "ice" elseif Dragon.isOn(character) then "dragon" elseif Atom.isOn(character) then "atom" else "normal"
end

local GHOST = { dragon = Color3.fromRGB(255, 90, 20), ice = Color3.fromRGB(110, 205, 255), atom = Color3.fromRGB(175, 60, 255) }

local function swing(character: Model, index: number, kind: string) -- GHOST also tells heroes from plain fighters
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

	local names = LIMBS[move.limb]
	local limb = character:FindFirstChild(names[1]) or character:FindFirstChild(names[2])
	local dragon = kind == "dragon"
	if limb and limb:IsA("BasePart") and not dragon then FX.trail(limb, move.duration, GHOST[kind]) end
	if index == Moves.WAVE then -- every ability opens its magic circle; the one of the rain comes with "sky"
		Circle.wave(root, kind, move.impact)
	elseif index == Moves.SKILL then
		Circle.skill(root, kind, move.impact)
	elseif index == Moves.ULT then
		Circle.cast(root, kind, move.impact)
	end
	if index == Moves.ULT and kind == "atom" then
		Ult.charge(character, root, move.impact)
		if character == player.Character then FX.widen(14, move.impact + 0.5) end -- the cube hangs high: show more of the sky
		return
	end
	if index > Moves.COMBO then
		FX.waveCharge(root, move.impact, if index == Moves.WAVE then Vector3.new(1.3, -0.4, 0.6) else Vector3.new(0.9, 4.2, 0), kind)
		return
	end
	for i, moment in move.hits or { move.impact } do
		task.delay(math.max(moment - 0.07, 0), function()
			if not root.Parent then return end
			if dragon then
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
			if kind == "ice" then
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
				if character.Parent then FX.afterimage(character, GHOST[kind]) end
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
		force.VectorVelocity = root.CFrame.LookVector * move.dash
		force.Parent = root
		Debris:AddItem(force, 0.12)
	end)
end

-- Playing the short hop: pose, streaks and, for the own character, the push itself.
local dashing: LinearVelocity? = nil
local function dash(character: Model, kind: string)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rig = getRig(character)
	if not root or not rig then return end
	playing[character] = { kind = kind, index = Moves.DASH, time = 0, freeze = 0, previous = nil, rig = rig }
	Power.dash(character, root, GHOST[kind] or Color3.fromRGB(150, 200, 255))
	if character ~= player.Character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local attachment = root:FindFirstChildOfClass("Attachment")
	if not humanoid or not attachment then return end
	local way = humanoid.MoveDirection * Vector3.new(1, 0, 1) -- where the stick points, else straight ahead
	if way.Magnitude < 0.1 then way = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
	if way.Magnitude < 0.01 then return end
	way = way.Unit
	if not player:GetAttribute("ShiftLock") then root.CFrame = CFrame.lookAlong(root.Position, way) end
	if dashing then dashing:Destroy() end
	local force = Instance.new("LinearVelocity")
	force.Attachment0 = attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	force.MaxAxesForce = Vector3.new(90000, 0, 90000)
	force.VectorVelocity = way * Moves.dash.speed
	force.Parent = root
	dashing = force
	Debris:AddItem(force, Moves.dash.time)
	task.delay(Moves.dash.time, function() -- no sliding afterwards
		if root.Parent and not root.Anchored then root.AssemblyLinearVelocity = root.AssemblyLinearVelocity * Vector3.new(0.3, 1, 0.3) end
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
	local heavy = Moves.get(kind, hit.index).heavy == true
	local attackerCharacter = hit.attacker
	local mine = attackerCharacter ~= nil and attackerCharacter == player.Character
	local victim = hit.target ~= nil and hit.target == player.Character

	local wave = hit.index > Moves.COMBO
	if hit.index == Moves.RAIN then
		-- the ray itself is the effect
	elseif wave then
		FX.goldImpact(hit.position, if heavy then 1 else 0.5, kind)
	elseif GHOST[kind] then
		FX.goldImpact(hit.position, if heavy then 1.2 elseif kind == "atom" then 0.9 elseif hit.index == 3 and kind == "ice" then 0.75 else 0.55, kind)
	else
		FX.impact(hit.position, hit.direction, hit.index, false)
	end
	FX.damageNumber(hit.position, hit.damage, heavy)

	local pause = if kind == "dragon" and not heavy then 0.025 elseif kind == "atom" then (if heavy then 0.18 else 0.1) elseif heavy then 0.13 elseif hit.index == 3 then 0.08 else 0.05 -- hit stop
	local p = attackerCharacter and playing[attackerCharacter]
	if p and not wave then p.freeze = pause end
	if hit.target then
		FX.flash(hit.target)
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
	if mine or victim then
		FX.shake(if heavy then 2.6 else 0.7, if heavy then 0.55 else 0.18)
		FX.punchFov(if heavy then 16 else 4, if heavy then 0.6 else 0.22)
		if heavy and not (kind == "atom" and hit.index == Moves.ULT_END) then FX.screenFlash() end -- that one stays violet
	elseif heavy and camera and (camera.CFrame.Position - hit.position).Magnitude < 70 then
		FX.shake(1, 0.4)
	end
end

remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any)
	if kind == "swing" then
		if a then swing(a, b, c or "normal") end -- nil if that character is not streamed in
	elseif kind == "hit" then
		onHit(a)
	elseif kind == "dash" then
		if a then dash(a, b) end
	elseif kind == "cage" then -- a: caster, b: everyone the glass cube has seized
		if a then Ult.cage(a, b) end
	elseif kind == "power" then -- a: caster, b: character kind, c: "skill" or "ult", d: place
		if c == "ult" then Ult.play(a, b, d.Position) else Power.play(a, b, d) end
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
	elseif kind == "status" then -- a: victim, b: which power, c: value
		if a then Status.set(a, b, c) end
	elseif kind == "tick" then -- burning
		local root = a and a:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then FX.damageNumber(root.Position, b, false, Color3.fromRGB(255, 140, 40)) end
	elseif kind == "sky" then -- the rain opens its magic circle. a: place, b: mode
		local rain = Moves.rain
		local time = rain.open + rain.count * rain.interval * 1.1 + 0.9 -- closes behind the last blow
		Circle.rain(a, b, time)
		if (workspace.CurrentCamera.CFrame.Position - a.Position).Magnitude < 60 then FX.widen(12, time) end
	elseif kind == "ray" then -- a: ground, b: where it leaves the circle, c: scale, d: mode
		local final = c > 2
		local fall = Moves.rainFall[d][if final then 2 else 1]
		Circle.drop(b, d, c)
		if d == "dragon" then
			if final then -- a dragon dives out of the circle
				Dragon.dive(a, b, fall)
				task.delay(fall, Rain.fireLanding, a, c)
			else
				Rain.meteor(a, b, c, fall)
			end
		elseif d == "atom" then
			Atom.bomb(a, b, c, fall)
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
		local mode = modeOf(b)
		FX.wave(a, Moves.wave, if b then { b } else {}, mode)
		if mode == "dragon" then Dragon.wave(a, Moves.wave) end
		if mode == "atom" then Atom.wave(a, Moves.wave) end
		local camera = workspace.CurrentCamera
		if c == player then
			FX.punchFov(-14, 0.9)
			FX.screenFlash()
		end
		if c == player or (camera and (camera.CFrame.Position - a.Position).Magnitude < 110) then
			FX.shake(if c == player then 2.2 else 1.2, 0.8)
		end
	elseif kind == "push" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then return end
		if b then humanoid:ChangeState(Enum.HumanoidStateType.FallingDown) end
		root.AssemblyLinearVelocity = a
	end
end)

-- Input ----------------------------------------------------------------------
local index, last, holding = 0, 0, false
local lastKind = "normal"
local busyUntil = 0
local ready: { [string]: number } = { wave = 0, rain = 0, skill = 0, ult = 0, dash = 0 }

local function attack()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") or Scene.running() then return end
	local now = os.clock()
	if now < busyUntil then return end
	local since = now - last
	if index > 0 and since < Moves.get(lastKind, index).lock then return end
	local kind = modeOf(character)
	if kind ~= lastKind then index = 0 end -- the server does the same
	lastKind = kind
	index = if since > Moves.COMBO_RESET or index == Moves.COMBO then 1 else index + 1
	last = now
	swing(character, index, kind) -- play at once, the server confirms the hit
	remote:FireServer()
	lunge(character, index, kind)
end

local function canUlt(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and player:GetAttribute("Has_ult") == true and modeOf(character) ~= "normal" and (player:GetAttribute("Ult") or 0) >= Moves.ult.need
end

local function cast(name: string, move: number, aim: Vector3?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Stunned") or Scene.running() then return end
	local now = os.clock()
	if not player:GetAttribute("Has_" .. name) then return end -- not bought yet
	if now < busyUntil or now < ready[name] then return end
	local kind = modeOf(character)
	if (name == "skill" or name == "ult") and kind == "normal" then return end
	if name == "ult" and (player:GetAttribute("Ult") or 0) < Moves.ult.need then return end
	busyUntil = now + Moves.get(kind, move).lock
	ready[name] = now + Moves[name].cooldown
	index = 0
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if aim and root and not root.Anchored then -- turn to the place
		local way = (aim - root.Position) * Vector3.new(1, 0, 1)
		if way.Magnitude > 1 then root.CFrame = CFrame.lookAlong(root.Position, way.Unit) end
	end
	if name == "ult" then Ult.title(kind) end
	swing(character, move, kind)
	remote:FireServer(name, aim)
end

local function tryDash()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or humanoid.Sit or character:GetAttribute("Stunned") or Scene.running() then return end
	local now = os.clock()
	if now < busyUntil or now < ready.dash then return end
	ready.dash = now + Moves.dash.cooldown
	dash(character, modeOf(character))
	remote:FireServer("dash")
end

RunService.Heartbeat:Connect(function()
	if holding then attack() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "CombatGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function roundButton(text: string, fill: Color3, edge: Color3): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 1)
	b.Size = UDim2.fromOffset(84, 84)
	b.BackgroundColor3 = fill
	b.BackgroundTransparency = 0.2
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1):Lerp(edge, 0.15)
	b.TextSize = 18
	b.Font = Enum.Font.GothamBold
	b.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.Color = edge
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	return b
end
local hints: { TextLabel } = {} -- keys, only shown to those who play with a keyboard
local function hint(parent: GuiObject, key: string)
	local l = Instance.new("TextLabel")
	l.Name = "Key"
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.new(0.5, 0, 0, 0)
	l.Size = UDim2.fromOffset(if #key > 2 then 40 else 24, 20)
	l.BackgroundColor3 = Color3.fromRGB(235, 238, 248)
	l.TextColor3 = Color3.fromRGB(20, 24, 38)
	l.Font = Enum.Font.GothamBlack
	l.TextSize = 13
	l.Text = key
	l.ZIndex = 3
	l.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = l
	table.insert(hints, l)
end
local button = roundButton("УДАР", Color3.fromRGB(45, 14, 16), Color3.fromRGB(255, 90, 80))
local waveButton = roundButton("ВОЛНА", Color3.fromRGB(50, 32, 5), Color3.fromRGB(255, 200, 40))
local rainButton = roundButton("ДОЖДЬ", Color3.fromRGB(38, 26, 20), Color3.fromRGB(255, 235, 150))
local dashButton = roundButton("РЫВОК", Color3.fromRGB(14, 30, 40), Color3.fromRGB(150, 220, 255))
local skillButton = roundButton("", Color3.fromRGB(30, 20, 45), Color3.fromRGB(200, 150, 255))
local ultButton = roundButton("", Color3.fromRGB(45, 35, 8), Color3.fromRGB(255, 220, 90))
for _, b in { waveButton, rainButton, dashButton, skillButton, ultButton } do -- smaller than the punch, so six buttons fit on a phone
	b.Size = UDim2.fromOffset(72, 72)
	b.TextSize = 14
end
for b, key in { [button] = "ЛКМ", [dashButton] = "Q", [waveButton] = "R", [rainButton] = "T", [skillButton] = "G", [ultButton] = "X" } do hint(b, key) end
local function bindAbility(b: TextButton, name: string, act: () -> ())
	local title = b.Text
	b.Activated:Connect(act)
	RunService.Heartbeat:Connect(function() -- cooldown countdown
		local left = ready[name] - os.clock()
		local locked = name ~= "dash" and not player:GetAttribute("Has_" .. name)
		local text = if locked then "🔒" elseif left > 0 then tostring(math.ceil(left)) else title
		if b.Text ~= text then
			b.Text = text
			b.BackgroundTransparency = if left > 0 or locked then 0.6 else 0.2
		end
	end)
end
bindAbility(waveButton, "wave", function() cast("wave", Moves.WAVE) end)
bindAbility(rainButton, "rain", function() cast("rain", Moves.RAIN) end)
bindAbility(dashButton, "dash", tryDash)

-- Skill and ultimate: named after the character, hidden for the plain fighter. The ultimate shows how full it is.
local NAMES = {
	dragon = { skill = "ВИХРЬ", ult = "ДРАКОН", color = Color3.fromRGB(255, 125, 35) },
	ice = { skill = "КУПОЛ", ult = "ЛЕДНИК", color = Color3.fromRGB(120, 220, 255) },
	atom = { skill = "ДЫРА", ult = "ЯДЕРКА", color = Color3.fromRGB(205, 95, 255) },
}
skillButton.Activated:Connect(function() cast("skill", Moves.SKILL) end)
ultButton.Name = "Ult"
local function aimUlt(input: InputObject?)
	if not canUlt() then return end
	local character = player.Character :: Model
	Aim.start(character, modeOf(character), NAMES[modeOf(character)].color, input, function(target)
		if target then cast("ult", Moves.ULT, target) end
	end)
end
ultButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then aimUlt(input) end
end)
RunService.Heartbeat:Connect(function()
	local names = NAMES[modeOf(player.Character)]
	skillButton.Visible, ultButton.Visible = names ~= nil, names ~= nil
	if not names then return end
	local left = ready.skill - os.clock()
	local hasSkill, hasUlt = player:GetAttribute("Has_skill") == true, player:GetAttribute("Has_ult") == true
	local text = if not hasSkill then "🔒" elseif left > 0 then tostring(math.ceil(left)) else names.skill
	if skillButton.Text ~= text then
		skillButton.Text = text
		skillButton.BackgroundTransparency = if left > 0 or not hasSkill then 0.6 else 0.2
	end
	local full = if hasUlt then (player:GetAttribute("Ult") or 0) / Moves.ult.need else 0
	local stroke = ultButton:FindFirstChildOfClass("UIStroke")
	local aiming = Aim.state()
	ultButton.Text = if aiming == "cancel" then "ОТМЕНА" elseif aiming then "ЦЕЛЬСЯ" elseif not hasUlt then "🔒" elseif full >= 1 then names.ult else `{math.floor(full * 100)}%`
	ultButton.BackgroundTransparency = if full >= 1 then 0.1 else 0.6
	if stroke then
		stroke.Color = if full >= 1 then names.color else Color3.fromRGB(120, 110, 80)
		stroke.Thickness = if full >= 1 then 4.5 + 1.5 * math.sin(os.clock() * 6) else 2
	end
end)

-- Character picker: three portraits at the top of the screen (keys F, C, V). ---------------------------
local CHARACTERS = {
	{ mode = "dragon", key = "F", tag = "DragonArms", name = "ОГОНЬ", icon = "rbxassetid://__ICONFIRE__", color = Color3.fromRGB(255, 125, 35) },
	{ mode = "ice", key = "C", tag = "IceMode", name = "ЛЁД", icon = "rbxassetid://__ICONICE__", color = Color3.fromRGB(120, 220, 255) },
	{ mode = "atom", key = "V", tag = "AtomMode", name = "АТОМ", icon = "rbxassetid://__ICONATOM__", color = Color3.fromRGB(205, 95, 255) },
}
local picker = Instance.new("ScreenGui")
picker.Name = "CharacterGui"
picker.ResetOnSpawn = false
picker.IgnoreGuiInset = true
picker.Parent = player:WaitForChild("PlayerGui")
local refreshers: { () -> () } = {}
local function refresh()
	for _, f in refreshers do f() end
end
for i, info in CHARACTERS do
	local b = Instance.new("ImageButton")
	b.Name = info.mode
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(0.5, (i - 2) * 80, 0, 38)
	b.BackgroundTransparency = 1
	b.Image = info.icon
	b.Parent = picker
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.Color = info.color
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 1, 3)
	label.Size = UDim2.fromOffset(80, 16)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Text = info.name
	label.TextColor3 = info.color
	label.TextStrokeTransparency = 0.4
	label.Parent = b
	b.Activated:Connect(function() remote:FireServer(info.mode) end)
	hint(b, info.key)
	table.insert(refreshers, function()
		local character = player.Character
		local on = character ~= nil and CollectionService:HasTag(character, info.tag)
		stroke.Thickness = if on then 4 else 1.5
		b.ImageTransparency = if on then 0 else 0.35
		label.TextTransparency = if on then 0 else 0.35
		TweenService:Create(b, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = if on then UDim2.fromOffset(62, 62) else UDim2.fromOffset(52, 52) }):Play()
	end)
	CollectionService:GetInstanceAddedSignal(info.tag):Connect(refresh)
	CollectionService:GetInstanceRemovedSignal(info.tag):Connect(refresh)
end
player.CharacterAdded:Connect(refresh)
refresh()

local function byTouch(kind: Enum.UserInputType): boolean? -- nil: says nothing about how the person plays
	if kind == Enum.UserInputType.Touch then return true end
	if kind == Enum.UserInputType.Keyboard or string.find(kind.Name, "Mouse") then return false end
	return nil
end
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local function layout() -- touch: left of the default jump button, which is larger on tablets. Keyboard: a row at the bottom.
	for _, l in hints do l.Visible = not touch end
	local size = gui.AbsoluteSize
	if not touch then
		for i, b in { button, dashButton, waveButton, rainButton, skillButton, ultButton } do
			b.Position = UDim2.new(0.5, (i - 3.5) * 82 + b.Size.X.Offset / 2, 1, -16)
		end
		return
	end
	local small = math.min(size.X, size.Y) <= 500
	button.Position = if small then UDim2.new(1, -115, 1, -18) else UDim2.new(1, -195, 1, -100)
	waveButton.Position = button.Position - UDim2.fromOffset(92, 0)
	dashButton.Position = button.Position - UDim2.fromOffset(172, 0)
	rainButton.Position = button.Position - UDim2.fromOffset(6, 94)
	skillButton.Position = button.Position - UDim2.fromOffset(92, 84)
	ultButton.Position = button.Position - UDim2.fromOffset(172, 84)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService.LastInputTypeChanged:Connect(function(kind)
	local now = byTouch(kind)
	if now == nil or now == touch then return end
	touch = now
	layout()
end)
layout()

button.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
		attack()
		input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then holding = false end
		end)
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Q then tryDash() end
	if not processed and input.KeyCode == Enum.KeyCode.G then cast("skill", Moves.SKILL) end
	if not processed and input.KeyCode == Enum.KeyCode.X then aimUlt(nil) end
	if not processed and input.KeyCode == Enum.KeyCode.R then cast("wave", Moves.WAVE) end
	if not processed and input.KeyCode == Enum.KeyCode.F then remote:FireServer("dragon") end
	if not processed and input.KeyCode == Enum.KeyCode.V then remote:FireServer("atom") end
	if not processed and input.KeyCode == Enum.KeyCode.C then remote:FireServer("ice") end
	if not processed and input.KeyCode == Enum.KeyCode.T then cast("rain", Moves.RAIN) end
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
		attack()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then holding = false end
	if input.KeyCode == Enum.KeyCode.X then Aim.release() end
end)
UserInputService.WindowFocusReleased:Connect(function() holding = false end)
