-- The ultimate of the fire hero on the screen: the floor cracks, the great dragon breaks out jaws first and seizes everybody who is still there, the hero leaps on to his head,
-- they wind up into the sky, turn over and dive back into the ground with full force. A crater with lava and columns of fire stays for a moment.
-- The body is the one of WyrmFX; whom he seizes and when it hurts is decided by HeroPowers after the same times (Moves.powers.dragon.ult).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Moves, Heroes, Kit, Blocks, Scene = module("CombatMoves"), module("HeroData"), module("HeroKit"), module("UltBlocks"), module("UltScene")
local Wyrm, Dragon = module("WyrmFX"), module("DragonFX")
local FX, up, around, seq, range, colors, smooth = Kit.FX, Kit.up, Kit.around, Kit.seq, Kit.range, Kit.colors, Kit.smooth
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PALE, GOLD, MAIN, DEEP = rgb(255, 236, 170), rgb(255, 178, 60), rgb(255, 104, 22), rgb(206, 34, 6)
local LAVA = { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(236, 140, 84) }
local BOOM = "rbxassetid://__BOOMFIRE__"

local P = Moves.powers.dragon.ult
local SIZE = 18 -- of the head; the dragon of the wave has 7
local WIDE, TURNS = 25, 1.9 -- the spiral
local BELOW = 24 -- so deep under the floor he begins, and there he is gone again
local SAMPLES = 260
local LAST = P.time + 2.3 -- the end of the film
local Dive = {}

type Flight = { born: number, ground: Vector3, look: Vector3, side: Vector3, place: (number) -> Vector3, watched: boolean }
local flights: { [Model]: Flight } = {}

-- Where his head is `s` seconds after the cast.
local function way(ground: Vector3, look: Vector3): (number) -> Vector3
	local first = math.atan2(-look.Z, -look.X) -- he leaves the middle towards the hero
	return function(s)
		if s >= P.time then return ground - up((s - P.time) * 520) end
		local rise = math.clamp((s - P.burst) / (P.apex - P.burst), 0, 1)
		local fall = math.max((s - P.apex) / (P.time - P.apex), 0)
		local y = if s < P.burst then -BELOW * (P.burst - s) / 0.15 elseif fall > 0 then P.high * (1 - fall ^ 2.3) else P.high * (1 - (1 - rise) ^ 1.9)
		local far = WIDE * smooth(P.burst + 0.25, P.burst + 1.1, s) * (1 - 0.35 * smooth(P.apex - 0.8, P.apex, s)) * (1 - smooth(P.apex - 0.1, P.apex + 0.7, s))
		return ground + around(first + TURNS * 2 * math.pi * (s - P.burst) / (P.apex - P.burst), far, y)
	end
end

local function crackOpen(from: Vector3, ground: Vector3, s: any) -- before he comes: this is the time to run away
	for i = 1, 6 do -- a crack runs from the hero to the place
		task.delay(i * 0.04, Kit.crack, from:Lerp(ground, i / 7), 11, 2.2, MAIN)
	end
	for i, size in { 20, 34, P.radius * 2 } do
		task.delay(0.12 + i * 0.2, function()
			Kit.crack(ground, size, P.time - 0.3 * i, if i == 3 then GOLD else MAIN)
			Kit.debris(ground, 5 + i * 3, 0.7 + 0.25 * i, 16 + 8 * i, 1, rgb(120, 70, 46), { props = LAVA, spread = 1.1 })
			Kit.shake(ground, 0.5 * i, 0.3)
			Kit.sound(ground, "HitSound", 0.5 + 0.15 * i, 0.5 - 0.06 * i)
		end)
	end
	for i = 1, math.floor(8 * FX.quality) do -- fire presses out of the cracks
		local at = Kit.spot(ground + around(i * 2.4, P.radius * (0.3 + 0.6 * (i * 0.37 % 1)), 0.4), 0.4, P.burst + 1.4)
		task.delay(0.25 + i * 0.05, function()
			local e = Dragon.fire(at, 10, 1.7, 0.45, 0)
			task.delay(P.burst - 0.1, function() e.Enabled = false end)
		end)
	end
	Kit.light(ground + up(3), MAIN, 50, 2.4, P.burst + 0.4)
	Blocks.mist(ground, s, P.radius, 34 * FX.quality, P.burst + 0.6)
end

local function burstOut(ground: Vector3, s: any)
	Blocks.crater(ground, s, 13, 14, P.time - P.burst)
	Kit.star(ground + up(4), 20, 0.16, colors(PALE, GOLD))
	for i = 1, 3 do task.delay((i - 1) * 0.07, Kit.ring, ground + up(0.5), 8, 40 + i * 14, 0.55, GOLD, DEEP) end
	for i = 1, math.floor(6 * FX.quality) do Kit.flip(ground + around(i * 1.05, 14, 4), BOOM, 13, 0.8, colors(Color3.new(1, 1, 1)), { LightEmission = 0.12, Brightness = 1.15 }) end
	Kit.debris(ground, 16, 2.6, 70, 2, rgb(120, 70, 46), { name = "Boulder", props = LAVA, spread = 0.6 })
	Kit.sparks(ground + up(1), math.floor(60 * FX.quality), 80, 1.5, 1.1, colors(PALE, GOLD, MAIN), { Acceleration = V(0, -50, 0), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top })
	Kit.light(ground + up(8), MAIN, 60, 5, 0.9)
	Kit.sound(ground, "Thunder", 1, 0.55)
	Kit.sound(ground, "Whoosh", 1, 0.35)
	Kit.shake(ground, 3.2, 0.7)
end

local function strike(ground: Vector3, s: any)
	Wyrm.bite(ground)
	Blocks.pillar(ground, s, 130, 22, 0.6)
	Blocks.booms(ground + up(6), s, math.max(math.floor(6 * FX.quality), 3), 22, 28, 1.1, 1.4)
	Blocks.crater(ground, s, P.radius * 0.85, 20, 3.2)
	Kit.crack(ground, 84, 4.6, MAIN)
	for i = 1, 3 do task.delay(i * 0.08, Kit.ring, ground + up(0.6 + i * 3), 12, 90 + i * 22, 0.8, PALE, DEEP) end
	for i = 1, math.floor(9 * FX.quality) do -- a wall of fire runs outwards
		local out = around(i / 9 * 6.28, 1, 0.12)
		Kit.flip(CFrame.lookAlong(ground + up(4) + out * 8, out), BOOM, 17, 1.1, colors(Color3.new(1, 1, 1)), { LightEmission = 0.12, Brightness = 1.2, Speed = range(34, 44), Drag = 2.4, EmissionDirection = Enum.NormalId.Front })
	end
	Kit.debris(ground, 16, 3.4, 95, 2.4, rgb(120, 70, 46), { name = "Boulder", props = LAVA, spread = 0.9 })
	Kit.shake(ground, 5, 0.9)
	-- what stays: a lake of lava, and columns of fire that break out of it one after another
	local lake = Kit.mesh("Boulder", C(ground - up(1)), V(1, 1.4, 1), 3.2, LAVA)
	Kit.move(lake, 0.2, C(ground - up(0.1)), V(P.radius * 1.35, 1.6, P.radius * 1.35))
	task.delay(2.5, Kit.move, lake, 0.6, C(ground - up(2.5)), V(P.radius * 1.2, 1, P.radius * 1.2))
	for i = 1, 7 do
		task.delay(0.35 + i * 0.22, function()
			local at = ground + around(i * 2.4, if i % 2 == 0 then 8 else 16, 0.3)
			Blocks.pillar(at, s, 40, 7, 1.1)
			Kit.sparks(at, math.floor(12 * FX.quality), 34, 1, 0.7, colors(PALE, GOLD, MAIN), { Acceleration = V(0, -40, 0), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30) })
			local e = Dragon.fire(Kit.spot(at, 0.4, 1.8), 14, 3, 0.6, 0)
			task.delay(0.7, function() e.Enabled = false end)
		end)
	end
end

-- The film: for the hero and for whoever hangs in the jaws. `owner`: whose dragon.
function Dive.watch(owner: Model)
	local f = flights[owner]
	if not f or f.watched or Scene.running() then return end
	f.watched = true
	local wide = Scene.fit(1.2)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
	local ground, look = f.ground, f.look
	local function room(side: Vector3): number
		local wall = workspace:Raycast(ground + up(8), side * 70 - look * 20, params)
		return if wall then wall.Distance else 80
	end
	local side = if room(f.side) >= room(-f.side) then f.side else -f.side
	local function low(far: number, back: number, high: number): Vector3 -- a camera near the floor, not behind a building
		local off = (side * far - look * back) * wide + up(high - 8)
		local wall = workspace:Raycast(ground + up(8), off, params)
		return ground + up(8) + (if wall then off.Unit * math.max(wall.Distance - 1.5, 8) else off)
	end
	local begin = os.clock() - f.born
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > LAST then return nil, nil, nil end
		local head = f.place(math.min(s, P.time))
		local tall = head.Y - ground.Y
		local eye, at, view
		if s < P.apex + 0.24 then
			local a = smooth(P.burst - 0.2, P.burst + 0.5, s) -- he breaks out
			eye, at, view = low(34 + 24 * a, 22, 10 - 3 * a), ground + up(3 + math.max(tall, 0) * 0.75 * a), 68 + 10 * a
			local b = smooth(P.burst + 0.55, P.burst + 1.5, s) -- up beside him, the arena gets small
			local mid = ground + up(tall)
			eye, at = eye:Lerp(mid + side * 56 * wide - look * 16 + up(20), b), at:Lerp(mid - up(5), b)
			view -= 14 * b
			local c = smooth(P.apex - 0.75, P.apex - 0.1, s) -- close to the hero on his head
			eye = eye:Lerp(head + side * 46 * wide - look * 8 + up(27), c)
			view -= 14 * c
			at = at:Lerp(head + up(2), c)
		else -- from below: he comes down
			local after = math.max(s - P.time, 0)
			eye, view = low(66 + after * 5, 26, 9 + 20 * smooth(0.3, 1.6, after)), 28 + 50 * smooth(P.apex + 0.3, P.time - 0.05, s)
			at = ground + up(9 + math.max(tall, 0) * 0.86)
		end
		return CFrame.lookAt(eye, at), view, (eye - at).Magnitude
	end)
end

function Dive.play(character: Model?, origin: CFrame)
	if not character then return end
	local s = Blocks.STYLES.dragon
	local strong = FX.quality >= 0.6
	local ground = origin.Position
	local look = origin.LookVector * Kit.FLAT
	look = if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis
	local place = way(ground, look)
	local f: Flight = { born = os.clock(), ground = ground, look = look, side = V(-look.Z, 0, look.X), place = place, watched = false }
	flights[character] = f

	-- his way as points at known distances, and what is up for him there: carried along, so that he never flips over, and slowly turned to the sky
	local START = P.burst - 0.15
	local points, far, ups = table.create(SAMPLES + 2), table.create(SAMPLES + 2), table.create(SAMPLES + 2)
	for i = 0, SAMPLES do
		points[i + 1] = place(START + (P.time - START) * i / SAMPLES)
		far[i + 1] = if i == 0 then 0 else far[i] + (points[i + 1] - points[i]).Magnitude
	end
	points[SAMPLES + 2], far[SAMPLES + 2] = points[SAMPLES + 1] - up(400), far[SAMPLES + 1] + 400
	local top = -look
	for i = 1, SAMPLES + 2 do
		local step = (points[math.min(i + 1, SAMPLES + 2)] - points[math.min(i, SAMPLES + 1)]).Unit
		top = (top - step * top:Dot(step)).Unit
		top = (top + (Vector3.yAxis - step * step.Y) * 0.06).Unit
		ups[i] = top
	end
	local function find(d: number): (number, number)
		local a, b = 1, SAMPLES + 2
		while b - a > 1 do
			local mid = (a + b) // 2
			if far[mid] <= d then a = mid else b = mid end
		end
		return a, math.clamp((d - far[a]) / (far[b] - far[a]), 0, 1)
	end
	local function at(d: number): (Vector3, Vector3)
		local i, k = find(math.max(d, 0))
		return points[i]:Lerp(points[i + 1], k), (points[i + 1] - points[i]).Unit
	end
	local function frame(d: number, roll: number): CFrame
		local p = at(d)
		local step = at(d + 3) - at(d - 3)
		local i, k = find(math.max(d, 0))
		return CFrame.lookAlong(p, if step.Magnitude > 0.05 then step.Unit else Vector3.yAxis, ups[i]:Lerp(ups[i + 1], k)) * A(0, 0, roll)
	end
	local total = far[SAMPLES + 1]
	local function flown(t: number): number
		if t >= P.time then return total + (t - P.time) * 520 end
		local x = math.clamp((t - START) / (P.time - START), 0, 1) * SAMPLES
		local i = math.min(math.floor(x), SAMPLES - 1)
		return far[i + 1] + (far[i + 2] - far[i + 1]) * (x - i)
	end

	local here = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	Blocks.dusk(ground, s, P.time + 1)
	crackOpen(Kit.ground(if here then here.Position else ground - look * 20, Kit.people()), ground, s)
	if character == Players.LocalPlayer.Character then Dive.watch(character) end
	task.delay(P.burst, burstOut, ground, s)
	task.delay(P.time, strike, ground, s)
	task.delay(P.apex - 0.15, function() Kit.sound(place(P.apex), "Thunder", 1, 0.42) end) -- the roar
	for i, moment in { 0.42, 0.62, 0.8 } do -- he breaks through the air
		task.delay(P.apex + (P.time - P.apex) * moment, function()
			local spot = place(P.apex + (P.time - P.apex) * moment)
			local hoop = Kit.hoop(0.5, GOLD:Lerp(MAIN, i / 3), 2.2)
			Kit.during(0.5, function(t) hoop(C(spot) * A(0, i, 0), 16 + 44 * (1 - (1 - t) ^ 2), 1 - t) end, function() end)
			Kit.sound(spot, "Whoosh", 1, 0.5 + 0.1 * i)
		end)
	end

	task.delay(START, function()
		local life = P.time - START + 0.75
		local wyrm = Wyrm.beast(ground - up(BELOW), life, SIZE, if strong then 16 else 10, at, frame, true)
		Kit.during(life - 0.05, function()
			local now = os.clock() - f.born
			local d = flown(now)
			local dive = smooth(P.apex + 0.05, P.apex + 0.3, now)
			local roar = smooth(P.apex - 0.5, P.apex - 0.2, now) * (1 - dive)
			wyrm.draw(now, d, { total = total + BELOW, gape = math.max(1 - smooth(P.burst + 0.1, P.burst + 0.4, now), roar) * 0.9, breathes = now > P.apex - 0.4, out = smooth(P.time, P.time + 0.4, now), full = true })
			local seat = frame(d, 0)
			Heroes.mouths[character] = seat * C(0, -0.13 * SIZE, -0.34 * SIZE) * A(0, 0, math.rad(90) + 0.15 * math.sin(now * 13))
			if now < P.time - P.off then Heroes.crowns[character] = seat * C(0, 0.24 * SIZE + 4.2, 0.16 * SIZE) end
			Heroes.pull(character) -- he is so fast that everybody he carries has to move in the same frame
		end, function() wyrm.stop() end)
	end)
	task.delay(P.time + P.land + 0.3, function()
		if flights[character] ~= f then return end
		flights[character], Heroes.mouths[character], Heroes.crowns[character] = nil, nil, nil
	end)
end

return Dive
