-- Dash and skills of the characters (the ultimates are in UltFX). Client-side visuals only; the timing comes from Moves.powers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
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
	e.Rate *= FX.quality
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

-- A ribbon of light behind a part: a wide soft one and a thin bright one inside it, a single one looks like a strip of paper. Switching the wide one off switches off both.
-- The round soft glow is stretched over the whole ribbon: without a picture its edges are as hard as those of a plank.
local function ribbon(part: BasePart, width: number, life: number, a: Color3, b: Color3, clear: number): Trail
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.new(0, width * 0.8, 0), Vector3.new(0, -width * 0.8, 0) -- the outer part of the glow can hardly be seen
	top.Parent, bottom.Parent = part, part
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = top, bottom
	t.Texture, t.TextureMode, t.Brightness = ID.Glow, Enum.TextureMode.Stretch, 1.6
	t.FaceCamera = true
	t.Lifetime = life
	t.Color = ColorSequence.new(a, b)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.4, 1 - (1 - clear) * 0.6), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new(1, 0)
	t.LightEmission = if math.max(a.R, a.G, a.B) < 0.5 then 0.2 else 0.9 -- dark ribbons must stay dark
	t.LightInfluence = 0
	t.Parent = part
	return t
end
local function streak(part: BasePart, width: number, life: number, a: Color3, b: Color3): Trail
	if width < 0.4 or FX.quality < 0.6 then return ribbon(part, width, life, a, b, 0.1) end
	local wide, thin = ribbon(part, width, life, a:Lerp(b, 0.75), b, 0.62), ribbon(part, width * 0.34, life * 0.85, a, a:Lerp(b, 0.6), 0.08)
	wide:GetPropertyChangedSignal("Enabled"):Connect(function() thin.Enabled = wide.Enabled end)
	return wide
end

-- A glowing picture on both sides of an invisible plate. The front of the part shows it, the top of the part is its top.
local function picture(texture: string, bright: number, life: number): (Part, { ImageLabel })
	local part = FX.anchor(CFrame.new(0, -500, 0), Vector3.new(1, 1, 0.05), life)
	local images = {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(512, 512)
		gui.LightInfluence = 0
		gui.Brightness = bright
		gui.Parent = part
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = texture
		image.Parent = gui
		table.insert(images, image)
	end
	return part, images
end

-- also used by MagicCircle and UltFX
Power.tween, Power.during, Power.emitter, Power.sphere, Power.shockRing, Power.streak, Power.picture = tween, during, emitter, sphere, shockRing, streak, picture

-- Dash: a ring of air where it begins, streaks along the way, nothing that hides the hero. `way`: where to. ---------------------------
local function puff(feet: Vector3, count: number, speed: number, size: number)
	FX.burst(FX.anchor(CFrame.new(feet + Vector3.new(0, 0.4, 0)), Vector3.new(1.5, 0.2, 1.5), 1), count, {
		Texture = ID.Dust, LightEmission = 0.1, LightInfluence = 0.4, Color = ColorSequence.new(Color3.fromRGB(190, 195, 210)), Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(speed * 0.4, speed), SpreadAngle = Vector2.new(70, 70), Drag = 4, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(1, size), Transparency = NumberSequence.new(0.5, 1),
	})
end
local function gust(cf: CFrame, to: number, time: number, color: Color3) -- a thin ring that stands across the axis Y of `cf`
	FX.burst(FX.anchor(cf, Vector3.one * 0.2, time + 0.2), 1, {
		Texture = ID.Ring, Color = ColorSequence.new(Color3.new(1, 1, 1), color), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(time),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(1, to), Transparency = NumberSequence.new(0.25, 1), Brightness = 2,
	})
end
function Power.dash(character: Model, root: BasePart, color: Color3, way: Vector3)
	puff(root.Position - FEET, 6, 7, 2.4)
	local along = CFrame.lookAlong(root.Position, way)
	gust(along * CFrame.new(0, 0, 0.8) * CFrame.Angles(-math.pi / 2, 0, 0), 7, 0.28, color)
	local parts = {}
	for i = 1, 4 do
		local p = FX.anchor(root.CFrame, Vector3.one * 0.2, Moves.dash.time + 0.5)
		table.insert(parts, { part = p, trail = streak(p, 0.2 + (i % 2) * 0.08, 0.24, Color3.new(1, 1, 1), color), offset = Vector3.new((i - 2.5) * 0.9, 1.7 - (i * 5 % 4) * 1.1, 0.4) })
	end
	during(Moves.dash.time + 0.05, function()
		local cf = CFrame.lookAlong(root.Position, way)
		for _, s in parts do s.part.CFrame = cf * CFrame.new(s.offset) end
	end, function()
		for _, s in parts do s.trail.Enabled = false end
	end)
	for i = 0, 2 do
		task.delay(i * 0.06, function() if character.Parent then FX.afterimage(character, color) end end)
	end
	FX.sound(root, "Whoosh", 0.7, 1.45)
end
function Power.hop(root: BasePart, color: Color3) -- the second jump
	gust(CFrame.new(root.Position - FEET), 8, 0.35, color)
	FX.sound(root, "Whoosh", 0.45, 1.8)
end
function Power.land(root: BasePart, speed: number) -- a hard landing
	puff(root.Position - FEET, 7, math.clamp(speed * 0.16, 8, 16), 3)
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
	light.Color, light.Range, light.Brightness = FLAME, 26, 0.9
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
	light.Color, light.Range, light.Brightness = PINK, 26, 0.8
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

function Power.play(character: Model?, kind: string, origin: CFrame)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if kind == "dragon" then
		tornado(origin)
	elseif kind == "atom" then
		blackHole(origin)
	elseif kind == "ice" and root then
		dome(root)
	end
end

return Power
