-- The three ultimates. Client-side visuals only; the damage follows the same times from Moves.powers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any
local Blocks = require(ReplicatedStorage:WaitForChild("UltBlocks")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomUlt")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local tween, during, emitter, shockRing = Power.tween, Power.during, Power.emitter, Power.shockRing
local STYLES, up, around, flat, pillar, booms = Blocks.STYLES, Blocks.up, Blocks.around, Blocks.flat, Blocks.pillar, Blocks.booms
local crater, embers, mist, lamp, dusk = Blocks.crater, Blocks.embers, Blocks.mist, Blocks.lamp, Blocks.dusk

local FLAKE, GLOW = "rbxassetid://__ICEFLAKE__", "rbxassetid://__GLOWWHITE__"
local rng = Random.new()
local Ult = {}

task.spawn(function() -- the big pictures must be there before the first ultimate
	local list: { Instance } = {}
	local ids = {}
	for _, s in STYLES do
		table.insert(ids, s.boom)
		table.insert(ids, s.ground)
	end
	for _, id in ids do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

function Ult.title(kind: string)
	local s = STYLES[kind]
	local home = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not s or not home then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltTitle"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 5
	gui.Parent = home
	local bars = {}
	for i = 0, 1 do -- film bars slide in from the edges
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0, i)
		bar.Position = UDim2.fromScale(0, i)
		bar.Size = UDim2.fromScale(1, 0)
		bar.Parent = gui
		tween(bar, 0.2, { Size = UDim2.fromScale(1, 0.075) })
		table.insert(bars, bar)
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.2, 0.27)
	label.Size = UDim2.fromScale(0.8, 0.13)
	label.Rotation = -4
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = s.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = gui
	local paint = Instance.new("UIGradient")
	paint.Color = ColorSequence.new(Color3.new(1, 1, 1), s.main)
	paint.Rotation = 90
	paint.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = s.deep:Lerp(Color3.new(0, 0, 0), 0.45)
	stroke.Thickness = 4
	stroke.Parent = label
	tween(label, 0.28, { Position = UDim2.fromScale(0.5, 0.27) }, Enum.EasingStyle.Back)
	task.delay(1.05, function()
		tween(label, 0.3, { Position = UDim2.fromScale(0.85, 0.27), TextTransparency = 1 })
		tween(stroke, 0.3, { Transparency = 1 })
		for _, bar in bars do tween(bar, 0.3, { Size = UDim2.fromScale(1, 0) }) end
	end)
	Later:AddItem(gui, 1.45)
end

-- Fire: a dragon climbs out of the burning circle, coils above it and dives back in. -------------------------------
local function greatDragon(ground: Vector3)
	local data, s = Moves.powers.dragon.ult, STYLES.dragon
	local time, R = data.time, data.radius
	dusk(ground, s, time + 0.8)
	Circle.ult(ground, "dragon", R * 2.2, time + 0.3)
	mist(ground, s, R, 40, time)
	pillar(ground, s, 60, 11, 0.7)
	crater(ground, s, 8, 12, time + 0.2)
	booms(ground + up(1.5), s, 5, 8, 34, 0.2, 0.55)
	lamp(ground + up(8), s.main, 7, time)
	local RISE, CLIMB, WIDE, TOP, SPIN = 0.5, time - 0.75, 12.5, 42, 3.6
	local behind: number? = nil -- the side that looks at the viewer from behind the middle: there the dragon breathes, so its face can be seen
	local function far(): number
		if not behind then
			local eye = Kit.eye(ground, 1.7) - ground
			behind = math.atan2(-eye.Z, -eye.X)
		end
		return behind :: number
	end
	Dragon.great(function(s) -- out of the ground, round and round and higher, up over the middle and down on it
		local phase = if s > 0 then far() - 1.7 * SPIN else behind or 0
		local angle = phase + s * SPIN
		if s < 0 then return ground + around(phase, 2, -9 + s * 45) end
		local lean = 6 * math.cos(angle - (behind or 0)) -- the ring leans to the viewer, or its near side would hide the head
		if s < RISE then
			local k = s / RISE
			return ground + around(angle, 2 + (WIDE - 2) * k ^ 1.4, -9 + 19 * k * (2 - k) + lean * k * k)
		elseif s < CLIMB then
			local k = (s - RISE) / (CLIMB - RISE)
			return ground + around(angle, WIDE - 4 * k, 10 + 11 * k + lean)
		end
		local k = (s - CLIMB) / (time - CLIMB)
		local high = 21 + 6 * math.cos(phase + CLIMB * SPIN - (behind or 0))
		return ground + around(angle, math.max((WIDE - 4) * (1 - k * 1.2), 0), if k < 0.45 then high + (TOP - high) * math.sin(k / 0.45 * math.pi / 2) else TOP * (1 - ((k - 0.45) / 0.55) ^ 1.7))
	end, time, ground + up(2), { 1.15, CLIMB - 0.1 })
	for i = 1, data.ticks - 2 do -- geysers inside the circle, in step with the damage
		task.delay(i * time / data.ticks, function()
			local at = ground + around(far() + ((i * 5) % 7 - 3) * 0.55, R * (0.62 + 0.3 * ((i * 0.37) % 1)), 0) -- behind the dragon, not in front of it
			pillar(at, s, 20, 3.6, 0.45)
			booms(at + up(1), s, 2, 5.5, 14, 1.2, 0.6)
		end)
	end
	task.delay(time, function() -- the dragon hits the ground
		flat(ground + up(0.2), s.ground, 10, R * 2.7, 0.2, 4.2, 1.35)
		pillar(ground, s, 110, 24, 0.75)
		crater(ground, s, R * 0.72, 20, 3.4)
		booms(ground + up(3), s, 12, 14, 36, 0.14, 1.25)
		booms(ground + up(6), s, 5, 21, 26, 1.1, 1.5)
		for i = 0, 3 do task.delay(i * 0.07, booms, ground + up(9 + i * 8), s, 2, 20 - i * 2, 7, 0.8, 1.5) end
		for i = 0, 2 do task.delay(i * 0.09, shockRing, ground + up(0.6 + i * 6), 6, R * 3.4 - i * 16, 0.75, s.pale, s.deep) end
		embers(ground + up(2), s, 70, 78, 1.5)
		mist(ground, s, R, 26, 2.6)
		local base = Rain.land(ground, 2.6, s.ground, { s.pale, s.main, s.deep }, 12)
		FX.sound(base, "Thunder", 1, 0.6)
		FX.sound(base, "HitSound", 1, 0.5)
		lamp(ground + up(10), s.main, 12, 1.1)
	end)
end

-- Ice: the field freezes, crystals grow around it, then a lance as tall as a tower falls from the sky. ----------------------
local function iceAge(ground: Vector3)
	local data, s = Moves.powers.ice.ult, STYLES.ice
	local time, R = data.time, data.radius
	dusk(ground, s, time + 0.9)
	Circle.ult(ground, "ice", R * 2.1, time + 0.2)
	flat(ground + up(0.1), s.ground, 8, R * 2.35, 0.4, time + 3.6, 1.15)
	booms(ground + up(1.5), s, 9, 9, 34, 0.08, 0.9)
	lamp(ground + up(8), s.main, 6, time)
	local start = FX.anchor(CFrame.new(ground), Vector3.one * 0.2, 4)
	FX.sound(start, "Thunder", 0.9, 1.5)
	FX.sound(start, "Whoosh", 1, 0.5)
	for i = 0, 1 do task.delay(i * 0.1, shockRing, ground + up(0.5 + i), 4, R * 2.4 - i * 9, 0.6, s.pale, s.deep) end

	local spikes: { { folder: Folder, at: Vector3 } } = {}
	local function grow(foot: Vector3, lean: Vector3, length: number, turn: number)
		local tip = (Vector3.yAxis + lean).Unit
		local folder, place = Rain.spear(foot - tip * length * 0.3, -tip, length, turn)
		place(foot + tip * length * 0.86, 0.13)
		table.insert(spikes, { folder = folder, at = foot + tip * length * 0.5 })
	end
	for ring = 1, 3 do -- crystals break out in waves, taller towards the edge
		local count = 4 + ring * 2
		task.delay(0.08 + ring * 0.1, function()
			for i = 1, count do
				local angle = (i + ring * 0.5 + rng:NextNumber(-0.2, 0.2)) / count * 2 * math.pi
				grow(ground + around(angle, ring * R * 0.28, 0), around(angle, 0.32, 0), 5.5 + ring * 2.6 + rng:NextNumber(0, 2), angle)
			end
			FX.sound(start, "HitSound", 0.5, 1.6 + ring * 0.2)
		end)
	end
	local flakes = {} -- blizzard: snow carried round the field
	for i = 1, 6 do
		local p = FX.anchor(CFrame.new(ground), Vector3.new(4, 9, 4), time + 2.4)
		table.insert(flakes, { part = p, angle = i / 6 * 2 * math.pi, snow = emitter(p, {
			Texture = FLAKE, LightEmission = 0.5, Brightness = 1.7, Rate = 15, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), Size = NumberSequence.new(1.5, 0.3), Transparency = NumberSequence.new(0, 1),
		}) })
	end
	during(time, function(t)
		for i, f in flakes do
			local a = f.angle + t * time * 5
			f.part.CFrame = CFrame.new(ground + around(a, R * (0.45 + 0.4 * (i % 2)), 5 + 4 * math.sin(a * 2)))
		end
	end, function()
		for _, f in flakes do f.snow.Enabled = false end
	end)

	local LENGTH, SKY, HANG, WAIT = 50, 90, 17, 0.35 -- the lance comes down from the sky, hangs over the field for a moment and falls
	task.delay(WAIT, function()
		local fall = time - WAIT
		pillar(ground, s, 95, 2.4, fall + 0.1)
		Rain.closing(ground + up(0.3), 3.4, fall, s.pale)
		Circle.open(CFrame.new(ground + up(HANG + 27)), "ice", 46, fall + 0.4) -- the lance comes through a second circle in the sky
		local folder, place = Rain.spear(ground + up(SKY), Vector3.yAxis, LENGTH, 0.4)
		during(fall, function(t)
			local height: number
			if t < 0.35 then
				height = HANG + (SKY - HANG) * (1 - t / 0.35) ^ 2
			else
				local k = math.max((t - 0.72) / 0.28, 0)
				height = HANG * (1 - k ^ 2) + (if k == 0 then 0.25 * math.sin(os.clock() * 45) else 0)
			end
			place(ground + up(height), 0)
		end, function()
			place(ground + up(-3), 0)
			task.delay(0.05, Rain.shatter, folder, ground + up(10), 3)
		end)
	end)
	task.delay(time, function() -- everything breaks at once
		for _, k in spikes do Rain.shatter(k.folder, k.at, 1.3) end
		pillar(ground, s, 110, 20, 0.7)
		crater(ground, s, R * 0.45, 14, 3)
		booms(ground + up(3), s, 11, 13, 36, 0.12, 1.2)
		booms(ground + up(7), s, 5, 18, 24, 1.1, 1.5)
		for i = 0, 2 do task.delay(i * 0.09, shockRing, ground + up(0.6 + i * 6), 6, R * 3 - i * 15, 0.75, s.pale, s.deep) end
		for i = 1, 12 do -- splinters fly in all directions
			local out = around((i + rng:NextNumber(-0.2, 0.2)) / 12 * 2 * math.pi, 1, 0.16 + 0.3 * (i % 2)).Unit
			local folder, place = Rain.spear(ground + up(4) + out * 5, -out, rng:NextNumber(5, 8), i)
			place(ground + up(4) + out * (R + 8), 0.42)
			task.delay(0.44, Rain.shatter, folder, ground + up(4) + out * (R + 6), 0.9)
		end
		local dust = FX.anchor(CFrame.new(ground + up(18)), Vector3.new(R * 1.7, 14, R * 1.7), 5)
		FX.burst(dust, 60, { -- diamond dust settles for a long time
			Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), LightEmission = 0.8, Lifetime = NumberRange.new(1.8, 3.6), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(30, 30), Size = NumberSequence.new(0.7, 0.1), Transparency = NumberSequence.new(0, 0.6), Brightness = 3,
		})
		FX.burst(dust, 26, {
			Texture = FLAKE, LightEmission = 0.5, Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(4, 9), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(35, 35),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = NumberSequence.new(1.7, 0.4), Transparency = NumberSequence.new(0, 1), Brightness = 1.8,
		})
		local base = Rain.land(ground, 2.4, s.ground, { s.pale, s.main, s.deep }, 12)
		FX.sound(base, "Thunder", 1, 1.1)
		FX.sound(base, "HitSound", 1, 0.9)
		lamp(ground + up(10), s.main, 11, 1)
	end)
end

Ult.charge, Ult.cage, Ult.captives, Ult.hold = Atom.charge, Atom.cage, Atom.captives, Atom.hold -- the glass cube

function Ult.play(character: Model?, kind: string, ground: Vector3)
	if kind == "dragon" then
		greatDragon(ground)
	elseif kind == "ice" then
		iceAge(ground)
	elseif kind == "atom" then
		Atom.play(character, ground)
	end
end

return Ult
