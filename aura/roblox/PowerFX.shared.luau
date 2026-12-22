-- Dash, skills and ultimates of the characters. Client-side visuals only; the timing comes from Moves.powers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any

local ID = {
	Fire = "rbxassetid://__DRAGONFIRE__",
	Glow = "rbxassetid://__GLOWWHITE__",
	Ring = "rbxassetid://__RINGWHITE__",
	Flake = "rbxassetid://__ICEFLAKE__",
	Frost = "rbxassetid://__ICEFROST__",
	Dust = "rbxassetid://__DUST__",
}
local EMBER, FLAME, DARK = Color3.fromRGB(255, 190, 70), Color3.fromRGB(255, 95, 20), Color3.fromRGB(190, 26, 3)
local PALE, CYAN, DEEP = Color3.fromRGB(205, 242, 255), Color3.fromRGB(110, 200, 255), Color3.fromRGB(45, 130, 245)
local LILAC, PINK, VIOLET = Color3.fromRGB(240, 215, 255), Color3.fromRGB(225, 85, 255), Color3.fromRGB(110, 35, 245)
local FEET = Vector3.new(0, 2.9, 0)
local rng = Random.new()
local Power = {}

local function tween(item: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- Calls `step(t, dt)` every frame with t from 0 to 1, then `done`.
local function during(time: number, step: (number, number) -> (), done: () -> ())
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		local t = (os.clock() - start) / time
		if t < 1 then step(t, dt) return end
		connection:Disconnect()
		done()
	end)
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

local function sphere(at: Vector3, size: number, color: Color3, transparency: number, life: number): Part
	local p = FX.anchor(CFrame.new(at), Vector3.one * size, life)
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	return p
end

local function shockRing(at: Vector3, from: number, to: number, time: number, a: Color3, b: Color3)
	FX.burst(FX.anchor(CFrame.new(at), Vector3.one * 0.2, time + 0.2), 1, {
		Texture = ID.Ring, Color = ColorSequence.new(a, b), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(time),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(from, to), Transparency = NumberSequence.new(0, 1), Brightness = 3,
	})
end

local function streak(part: BasePart, width: number, life: number, a: Color3, b: Color3): Trail
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.new(0, width / 2, 0), Vector3.new(0, -width / 2, 0)
	top.Parent, bottom.Parent = part, part
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = top, bottom
	t.FaceCamera = true
	t.Lifetime = life
	t.Color = ColorSequence.new(a, b)
	t.Transparency = NumberSequence.new(0.1, 1)
	t.WidthScale = NumberSequence.new(1, 0)
	t.LightEmission = 0.6
	t.LightInfluence = 0
	t.Parent = part
	return t
end

-- Dash: a puff at the feet and a few streaks, nothing big. ---------------------------
function Power.dash(character: Model, root: BasePart, color: Color3)
	local feet = root.Position - FEET
	FX.burst(FX.anchor(CFrame.new(feet + Vector3.new(0, 0.4, 0)), Vector3.new(1.5, 0.2, 1.5), 1), 5, {
		Texture = ID.Dust, LightEmission = 0.1, LightInfluence = 0.4, Color = ColorSequence.new(Color3.fromRGB(190, 195, 210)), Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(70, 70), Drag = 4, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(1, 2.4), Transparency = NumberSequence.new(0.5, 1),
	})
	local parts = {}
	for i = 1, 3 do
		local p = FX.anchor(root.CFrame, Vector3.one * 0.2, Moves.dash.time + 0.5)
		table.insert(parts, { part = p, trail = streak(p, 0.22, 0.2, Color3.new(1, 1, 1), color), offset = Vector3.new((i - 2) * 1.1, 1.6 - (i % 2) * 2.2, 0.4) })
	end
	during(Moves.dash.time + 0.05, function()
		for _, s in parts do s.part.CFrame = root.CFrame * CFrame.new(s.offset) end
	end, function()
		for _, s in parts do s.trail.Enabled = false end
	end)
	for i = 0, 2 do
		task.delay(i * 0.06, function() if character.Parent then FX.afterimage(character, color) end end)
	end
	FX.sound(root, "Whoosh", 0.6, 1.5)
end

-- Fire ---------------------------------------------------------------------------------
local function flameEmitter(parent: Instance, rate: number, size: number): ParticleEmitter
	return emitter(parent, {
		Texture = ID.Fire, Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 80, 25)), LightEmission = 0.15, Brightness = 1.7, Rate = rate,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(20, 28), FlipbookStartRandom = true,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(0.5, 2), Rotation = NumberRange.new(-25, 25),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 0.3) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	})
end

local function tornado(origin: CFrame)
	local data = Moves.powers.dragon.skill
	local LAYERS, HEIGHT = 11, 14
	local layers = {}
	for i = 1, LAYERS do
		local h = (i - 1) / (LAYERS - 1)
		local p = FX.anchor(origin, Vector3.one * (0.8 + 2 * h), data.time + 1.2)
		table.insert(layers, { part = p, h = h, fire = flameEmitter(p, 26, 2.8 + 3.2 * h) })
	end
	local lines = {}
	for i = 1, 4 do
		local p = FX.anchor(origin, Vector3.one * 0.2, data.time + 1.2)
		table.insert(lines, { part = p, trail = streak(p, 0.5, 0.4, EMBER, DARK), phase = i * math.pi / 2, h = i / 4.5 })
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = FLAME, 26, 3
	light.Parent = layers[3].part
	FX.sound(layers[1].part, "Whoosh", 1, 0.4)
	local mark = 0
	during(data.time, function(t)
		local now = os.clock()
		local grow = math.min(t * 6, 1)
		local foot = origin * Vector3.new(math.sin(t * 9) * 1.4, -2.9, -(data.ahead + data.length * t))
		local function at(h: number, angle: number): Vector3
			local radius = (0.8 + 4.6 * h ^ 1.3) * grow
			local sway = math.sin(now * 5 + h * 3) * h * 1.2
			return foot + Vector3.new(math.cos(angle) * radius + sway, 0.8 + h * HEIGHT * grow, math.sin(angle) * radius)
		end
		for i, l in layers do l.part.CFrame = CFrame.new(at(l.h, now * 13 + i * 2.4)) end
		for _, l in lines do l.part.CFrame = CFrame.new(at(l.h, now * 15 + l.phase)) end
		if t > mark then -- scorched trail
			mark = t + 0.17
			Rain.land(foot, 0.75, "rbxassetid://__FIRECRACK__", { EMBER, FLAME, DARK }, 2)
		end
	end, function()
		for _, l in layers do l.fire.Enabled = false end
		for _, l in lines do l.trail.Enabled = false end
		tween(light, 0.3, { Brightness = 0 })
		Rain.fireLanding(origin * Vector3.new(0, -2.9, -(data.ahead + data.length)), 1.9)
	end)
end

local function greatDragon(origin: CFrame)
	local data = Moves.powers.dragon.ult
	local center = origin.Position - FEET
	local phase = rng:NextNumber(0, 2 * math.pi)
	local DIVE = 0.8 -- the last part of the flight goes up and straight down
	Dragon.fly(function(t)
		local angle = phase + t * 11
		if t < DIVE then
			local k = math.min(t / 0.2, 1)
			return center + Vector3.new(math.cos(angle) * 8.5 * k, 2 + 6.5 * k + 1.5 * math.sin(t * 14), math.sin(angle) * 8.5 * k)
		end
		local k = (t - DIVE) / (1 - DIVE)
		return center + Vector3.new(math.cos(angle) * 8.5 * (1 - k), 8.5 + 1.5 * math.sin(t * 14) * (1 - k) + 18 * math.sin(k * math.pi) - 8.5 * k, math.sin(angle) * 8.5 * (1 - k))
	end, data.time, function(t) return 1.7 + 0.8 * math.min(t * 3, 1) end, 13, 0.9)
	Rain.land(center, 2.2, "rbxassetid://__FIRECRACK__", { EMBER, FLAME, DARK }, 6)
	local holders = {}
	for i = 1, 10 do -- wall of fire around the caster
		local p = FX.anchor(CFrame.new(center), Vector3.new(2.5, 0.4, 2.5), data.time + 1)
		table.insert(holders, { part = p, fire = flameEmitter(p, 11, 5.5), angle = i / 10 * 2 * math.pi })
	end
	during(data.time, function(t)
		local radius = data.radius * (1 - (1 - math.min(t * 4, 1)) ^ 2)
		for _, h in holders do
			local a = h.angle + t * 2.5
			h.part.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * radius, 1.6, math.sin(a) * radius))
		end
	end, function()
		for _, h in holders do h.fire.Enabled = false end
		Rain.fireLanding(center, 3)
		for i = 1, 2 do task.delay(i * 0.09, shockRing, center + Vector3.new(0, i * 2, 0), 5, 52 - i * 10, 0.7, EMBER, FLAME) end
	end)
end

-- Ice ----------------------------------------------------------------------------------
local function dome(root: BasePart)
	local data = Moves.powers.ice.skill
	local shell = sphere(root.Position, 2, CYAN, 0.45, data.time + 1)
	shell.Material = Enum.Material.ForceField
	local inner = sphere(root.Position, 2, DEEP, 0.86, data.time + 1)
	local crystals = {}
	for i = 1, 9 do
		local angle = i / 9 * 2 * math.pi
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local folder, place = Rain.spear(root.Position - Vector3.new(0, 9, 0), -(Vector3.yAxis + out * 0.35).Unit, if i % 2 == 0 then 4.2 else 5.6, angle)
		table.insert(crystals, { folder = folder, place = place, out = out, length = if i % 2 == 0 then 4.2 else 5.6 })
	end
	local snow = emitter(shell, {
		Texture = ID.Flake, LightEmission = 0.6, Brightness = 2, Rate = 16, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = NumberSequence.new(0.9, 0.2), Transparency = NumberSequence.new(0, 1),
	})
	FX.sound(shell, "Thunder", 0.7, 1.7)
	shockRing(root.Position - FEET + Vector3.new(0, 0.3, 0), 3, 26, 0.5, PALE, DEEP)
	during(data.time, function(t)
		local age = t * data.time
		local grow = 1 - (1 - math.min(age / 0.25, 1)) ^ 3
		local pulse = if t > 0.8 then 0.5 * math.sin(age * 40) else 0.15 * math.sin(age * 5) -- trembles before it bursts
		local at = root.Position
		shell.CFrame, inner.CFrame = CFrame.new(at) * CFrame.Angles(0, age, 0), CFrame.new(at)
		shell.Size, inner.Size = Vector3.one * (13 * grow + pulse), Vector3.one * (12.6 * grow + pulse)
		for _, c in crystals do
			local up = (Vector3.yAxis + c.out * 0.35).Unit
			c.place(at - FEET + c.out * 5.6 + up * (c.length * (1.05 * grow - 0.2)), 0)
		end
	end, function()
		snow.Enabled = false
		local at = root.Position
		shell:Destroy()
		tween(inner, 0.3, { Size = Vector3.one * data.radius * 2.2, Transparency = 1 })
		for i, c in crystals do -- the crystals shoot outwards
			c.folder:Destroy()
			local axis = -(c.out + Vector3.new(0, 0.12, 0)).Unit
			local folder, place = Rain.spear(at + c.out * 4, -c.out, 5, i)
			place(at + c.out * (data.radius + 2), 0.22)
			task.delay(0.24, Rain.shatter, folder, at - axis * data.radius, 1)
		end
		local base = Rain.land(at - FEET, 2, ID.Frost, { PALE, CYAN, DEEP }, 12)
		FX.sound(base, "HitSound", 1, 1.5)
		FX.sound(base, "Thunder", 0.8, 1.5)
		FX.burst(base, 24, {
			Texture = ID.Flake, LightEmission = 0.6, Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(75, 75), Drag = 2.5,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150), Size = NumberSequence.new(1.6, 0.2), Brightness = 2,
		})
		shockRing(at, 4, 34, 0.5, PALE, DEEP)
	end)
end

local function iceAge(origin: CFrame)
	local data = Moves.powers.ice.ult
	local ground = origin.Position - FEET
	local plate = FX.anchor(CFrame.new(ground + Vector3.new(0, 0.14, 0)), Vector3.new(6, 0.05, 6), data.time + 3)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = ID.Frost
	decal.Color3 = Color3.new(1.6, 1.6, 1.6)
	decal.Parent = plate
	tween(plate, 0.35, { Size = Vector3.new(data.radius * 2.2, 0.05, data.radius * 2.2) })
	FX.sound(plate, "Thunder", 1, 1.2)
	for i = 0, 2 do task.delay(i * 0.08, shockRing, ground + Vector3.new(0, 0.4 + i, 0), 4, data.radius * 2.3 - i * 8, 0.6, PALE, DEEP) end
	local spikes = {}
	for i = 1, 18 do -- three circles of ice break out, one after another
		local circle = 1 + (i - 1) // 6
		local angle = (i + circle * 0.5) / 6 * 2 * math.pi + rng:NextNumber(-0.15, 0.15)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local length = 5 + circle * 2.6 + rng:NextNumber(0, 1.5)
		local up = (Vector3.yAxis + out * 0.3).Unit
		local foot = ground + out * (circle * 8.5)
		task.delay((circle - 1) * 0.1, function()
			local folder, place = Rain.spear(foot - up * length * 0.3, -up, length, angle)
			place(foot + up * length * 0.8, 0.13)
			table.insert(spikes, { folder = folder, at = foot + up * length * 0.5 })
		end)
	end
	local fog = FX.anchor(CFrame.new(ground + Vector3.new(0, 0.8, 0)), Vector3.new(data.radius * 1.5, 0.4, data.radius * 1.5), data.time + 2)
	FX.burst(fog, 22, {
		Texture = ID.Dust, LightEmission = 0.1, Color = ColorSequence.new(Color3.fromRGB(150, 195, 255)), Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(5, 9), Transparency = NumberSequence.new(0.6, 1),
	})
	task.delay(data.time, function() -- everything breaks at once
		for _, s in spikes do Rain.shatter(s.folder, s.at, 1.6) end
		tween(decal, 1.2, { Transparency = 1 })
		local wave = sphere(origin.Position, 6, CYAN, 0.55, 0.7)
		tween(wave, 0.5, { Size = Vector3.one * data.radius * 2.1, Transparency = 1 })
		local base = Rain.land(ground, 2.6, ID.Frost, { PALE, CYAN, DEEP }, 14)
		FX.sound(base, "Thunder", 1, 1.6)
		FX.sound(base, "HitSound", 1, 1.3)
		for i = 0, 2 do shockRing(ground + Vector3.new(0, 1 + i * 4, 0), 6, data.radius * 2.2 - i * 12, 0.7, PALE, DEEP) end
	end)
end

-- Atom ---------------------------------------------------------------------------------
local function blackHole(origin: CFrame)
	local data = Moves.powers.atom.skill
	local center = origin * Vector3.new(0, 2.6, -data.ahead)
	local ground = center - Vector3.new(0, 5.5, 0)
	local core = sphere(center, 0.5, Color3.new(0, 0, 0), 0, data.time + 0.6)
	core.Material = Enum.Material.SmoothPlastic
	core.Reflectance = 0
	local halo = sphere(center, 0.6, VIOLET, 0.78, data.time + 0.6)
	local flat = FX.anchor(CFrame.new(center), Vector3.one * 0.2, data.time + 1)
	local rings = {
		emitter(flat, { -- rings falling into the hole
			Texture = ID.Ring, Color = ColorSequence.new(VIOLET, PINK), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 6, Lifetime = NumberRange.new(0.7),
			Speed = NumberRange.new(0.05), Size = NumberSequence.new(data.radius * 1.7, 3), Transparency = NumberSequence.new(1, 0.1), LightEmission = 0.6, Brightness = 2,
		}),
		emitter(flat, { -- bright edge
			Texture = ID.Ring, Color = ColorSequence.new(LILAC, PINK), Rate = 14, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
			Size = NumberSequence.new(8.4, 7.4), Transparency = NumberSequence.new(0.2, 0.6), LightEmission = 0.8, Brightness = 3, ZOffset = 0.5,
		}),
	}
	local dust = {}
	for i = 1, 9 do -- matter spiralling in
		local p = sphere(center, 0.45, if i % 2 == 0 then PINK else LILAC, 0, data.time + 1)
		table.insert(dust, { part = p, trail = streak(p, 0.4, 0.35, LILAC, VIOLET), phase = i / 9, tilt = CFrame.Angles(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35)), last = 1 })
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = PINK, 26, 2.5
	light.Parent = flat
	FX.sound(flat, "Whoosh", 1, 0.35)
	during(data.time, function(t)
		local age = t * data.time
		local grow = math.min(age / 0.3, 1) * (if t > 0.92 then (1 - t) / 0.08 else 1) -- collapses just before the blast
		core.Size = Vector3.one * math.max(5.4 * grow, 0.1)
		halo.Size = Vector3.one * math.max((7.2 + 0.4 * math.sin(age * 18)) * grow, 0.1)
		for _, d in dust do
			local k = (age * 0.9 + d.phase) % 1
			local fresh = k < d.last -- starts again outside: no streak across the hole
			d.last = k
			d.trail.Enabled = not fresh and k > 0.08
			local radius = 2.5 + 14 * (1 - k) ^ 1.5
			local angle = d.phase * 6.28 + age * 3 + 7 * k * k
			d.part.CFrame = CFrame.new(center) * d.tilt * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			d.part.Transparency = if k < 0.08 then 1 else 0
		end
	end, function()
		core:Destroy()
		halo:Destroy()
		light.Brightness = 0
		for _, e in rings do e.Enabled = false end
		for _, d in dust do
			d.part.Transparency = 1
			d.trail.Enabled = false
		end
		Atom.blast(ground, 1.95)
		shockRing(center, 4, 44, 0.6, LILAC, VIOLET)
	end)
end

type Bomb = { outer: Part, middle: Part, core: Part, light: PointLight, thrown: boolean }
local bombs: { [Model]: Bomb } = {}
local function above(root: BasePart): Vector3 return root.Position + Vector3.new(0, 11.6, 0) end

-- The ball grows over the raised hands from the start of the move until it is thrown.
function Power.charge(character: Model, root: BasePart, time: number)
	local life = time + Moves.powers.atom.ult.time + 0.6
	local at = above(root)
	local bomb: Bomb = { outer = sphere(at, 0.5, VIOLET, 0.6, life), middle = sphere(at, 0.4, PINK, 0.35, life), core = sphere(at, 0.3, LILAC, 0, life), light = Instance.new("PointLight"), thrown = false }
	bomb.light.Color, bomb.light.Range, bomb.light.Brightness = PINK, 40, 2.5
	bomb.light.Parent = bomb.core
	bombs[character] = bomb
	local pull = emitter(bomb.core, {
		Texture = ID.Ring, Color = ColorSequence.new(VIOLET, LILAC), Rate = 9, Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0), Size = NumberSequence.new(17, 2),
		Transparency = NumberSequence.new(1, 0.1), LightEmission = 0.7, Brightness = 3, LockedToPart = true,
	})
	FX.sound(bomb.core, "Whoosh", 1, 0.3)
	during(time, function(t)
		if bomb.thrown then return end
		local size = 7.5 * math.clamp((t - 0.25) / 0.7, 0.03, 1) ^ 0.7
		local beat = 1 + 0.06 * math.sin(os.clock() * 30)
		bomb.outer.Size, bomb.middle.Size, bomb.core.Size = Vector3.one * size * beat, Vector3.one * size * 0.78, Vector3.one * size * 0.5
		for _, p in { bomb.outer, bomb.middle, bomb.core } do p.CFrame = CFrame.new(above(root)) end
	end, function()
		pull.Enabled = false
		task.delay(0.7, function() -- never thrown: the caster went down
			if bombs[character] ~= bomb or bomb.thrown then return end
			bombs[character] = nil
			for _, p in { bomb.outer, bomb.middle, bomb.core } do p:Destroy() end
		end)
	end)
end

local function nuke(character: Model, root: BasePart, target: CFrame)
	local data = Moves.powers.atom.ult
	local ground = target.Position
	local bomb = bombs[character]
	bombs[character] = nil
	Rain.closing(ground, 3, data.time, PINK)
	if bomb then
		bomb.thrown = true
		local from = bomb.core.Position
		during(data.time, function(t)
			local p = from:Lerp(ground, t ^ 1.6)
			for _, b in { bomb.outer, bomb.middle, bomb.core } do b.CFrame = CFrame.new(p) end
		end, function()
			for _, b in { bomb.outer, bomb.middle, bomb.core } do b:Destroy() end
		end)
	end
	task.delay(data.time, function()
		Atom.blast(ground, 3)
		local flash = sphere(ground, 8, LILAC, 0.15, 0.5)
		tween(flash, 0.3, { Size = Vector3.one * data.radius * 1.3, Transparency = 1 })
		for i = 0, 2 do shockRing(ground + Vector3.new(0, 0.6 + i * 6, 0), 8, data.radius * 2.7 - i * 14, 0.9, LILAC, VIOLET) end
	end)
end

function Power.play(character: Model?, kind: string, what: string, origin: CFrame)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if kind == "dragon" then
		if what == "skill" then tornado(origin) else greatDragon(origin) end
	elseif kind == "ice" then
		if what == "ult" then iceAge(origin) elseif root then dome(root) end
	elseif kind == "atom" then
		if what == "skill" then blackHole(origin) elseif character and root then nuke(character, root, origin) end
	end
end

return Power
