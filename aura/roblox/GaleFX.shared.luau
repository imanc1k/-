-- The powers of the wind hero on the screen: the hawk his cloak turns into, the place without air, the blows in the sky, the flight on wings, the one finger; also his plain blows.
-- What they do to people is decided by HeroGale after the same times; his clothes are in CloakFX, the way above the clouds in SkyFX. Shapes: src/wind_meshes.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Heroes, Cloak, Movement, Scene, Later = module("HeroKit"), module("HeroData"), module("CloakFX"), module("Movement"), module("UltScene"), module("Later")
local Ride, Sky = module("RideFX"), module("SkyFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, JADE, STORM, STONE = Color3.new(1, 1, 1), rgb(236, 242, 242), rgb(166, 204, 204), rgb(60, 92, 104), rgb(96, 104, 104)
local MOSS = rgb(58, 62, 64) -- what glows in the cracks
local AIR, DUST = colors(WHITE, PALE, JADE), colors(rgb(222, 220, 212), rgb(156, 154, 154))
local FLAT, OUT = Kit.FLAT, Enum.EasingStyle.Quint
local rush, wave = Sky.rush, Sky.wave
local Gale = { cast = { ult = Sky.cast }, cue = { ult = Sky.cue }, aura = Cloak.aura, entrance = Cloak.entrance }

local function mine(target: Instance?): boolean return target ~= nil and target == Players.LocalPlayer.Character end
local function tone(name: string, life: number): any -- the colours of the whole picture, only for those it is about
	local e = Instance.new("ColorCorrectionEffect")
	e.Name, e.Parent = name, Lighting
	Later:AddItem(e, life)
	return e
end
local function cut(at: Vector3, face: CFrame, size: number, time: number) -- one cut of air: a sharp white edge and a dark one behind it
	Kit.sweep(face + at, size * 1.12, -150, 20, time * 1.15, STORM)
	Kit.sweep(face + at, size, -140, 25, time, PALE)
end

-- Before the release and the plain blows -----------------------------------------------------------------------------------------
function Gale.charge(character: Model, root: BasePart, slot: string, time: number)
	local floor = Kit.ground(root.Position)
	if slot == "five" then return end -- nobody shall see it coming
	-- the air runs together at him: leaves and dust along the floor
	local part = Kit.spot(C(floor + up(0.6)), V(16, 0.4, 16), time + 1.2)
	local e = Kit.emitter(part, { Texture = ID.Leaf, Color = colors(WHITE), LightInfluence = 0.25, Rate = 40 * FX.quality, Lifetime = range(0.3, 0.6), Speed = range(4, 10), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Rotation = range(0, 360), RotSpeed = range(-300, 300), Size = seq(0.6, 0.3), Brightness = 1.3 })
	task.delay(time, function() e.Enabled = false end)
	Kit.mist(floor + up(0.7), math.ceil(5 * FX.quality), 6, 12, time + 0.4, DUST, { SpreadAngle = Vector2.new(180, 12), EmissionDirection = Enum.NormalId.Front })
	for i = 1, if FX.quality < 0.6 then 3 else 6 do
		local from = around(i / 6 * TAU + rng:NextNumber(0, 0.6), rng:NextNumber(9, 13), rng:NextNumber(0.5, 5))
		task.delay(rng:NextNumber(0, time * 0.4), function()
			if root.Parent then rush(root.Position + from, root.Position + from * 0.16, 1.6, 0.26, { color = PALE, speed = 5 }) end
		end)
	end
	if slot == "four" then
		Kit.sound(root, "WindFlap", 0.9, 0.75)
	elseif slot == "wave" then
		Cloak.spread(character, 1.25)
		task.delay(time + 0.1, Cloak.spread, character, 1)
	end
end
function Gale.swing(root: BasePart, index: number)
	Kit.slashes(root, index, PALE, 1.12)
	Kit.sound(root, "Whoosh", 0.7, 1.1 + index * 0.1)
end
function Gale.strike(root: BasePart, index: number)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude < 0.01 then return end
	local from = CFrame.lookAlong(root.Position + up(0.4), look) * C(0, 0, -2)
	local last = index == 4
	for i = if last then -1 else 0, if last then 1 else 0 do
		local way = from * A(0, i * 0.3, 0)
		local size, far, time = if last then 5 else 3.4, if last then 22 else 15, if last then 0.28 else 0.2
		local roll = if last then i * 0.5 else ({ 0.35, -0.35, 1.45 })[index]
		local blade = Kit.mesh("WindBlade", way, size, time + 0.1, { Transparency = 0.15 })
		Kit.during(time, function(t)
			Kit.put(blade, way * C(0, 0, -far * t) * A(0, 0, roll), size * (0.6 + 0.6 * t))
			blade.Transparency = 0.15 + 0.85 * smooth(0.6, 1, t)
		end, function() blade:Destroy() end)
		rush(way.Position, way * V(0, 0, -far - 3), size * 0.9, 0.3, { color = PALE })
	end
	if last then
		Kit.sound(root, "WindGust", 0.6, 1.5)
		Cloak.leaves(from.Position + look * 6, 10, 26, 0.7)
	end
end

-- The hawk ------------------------------------------------------------------------------------------------------------------------
local HAWK = 4.8
function Gale.cast.wave(c: any)
	local p, root = c.p, c.root
	local length = c.data.length or p.length
	local look, side = c.look, c.look:Cross(up(1))
	local all = p.out + p.turn + p.back + 0.18
	Cloak.take(c.character, all - 0.12)
	local floor = Kit.ground(c.from.Position).Y
	local start = c.from.Position + up(1) - look * 0.5
	local over = V(start.X, floor, start.Z) + look * length
	local round, low = 9, 4.6
	local body = Kit.mesh("HawkBody", C(start), 0.05, all + 0.3)
	local wings = Cloak.pinions(all + 0.2, 3.2)
	local lamp = Kit.spot(start, 0.2, all + 0.2)
	Kit.light(lamp, rgb(210, 240, 230), 24, 1.5, 1000)
	local wake = Kit.emitter(lamp, { Texture = ID.Feather, Color = colors(PALE, JADE, STORM), Rate = 46 * FX.quality, Lifetime = range(0.5, 1), Speed = range(2, 7), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -4, 0), Rotation = range(0, 360), RotSpeed = range(-160, 160), Size = seq(0.9, 0.5), Transparency = seq(0, 0.2, 1), LightInfluence = 0.2, Brightness = 1.3 })
	local vapour = Kit.emitter(lamp, { Texture = ID.Dust, Color = colors(WHITE, rgb(222, 232, 234), rgb(168, 184, 190)), Rate = 42 * FX.quality, Lifetime = range(0.45, 0.8), Speed = range(0, 4), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-60, 60), Size = seq(3, 6, 10), Transparency = seq(0.62, 0.8, 1), LightInfluence = 0, LightEmission = 0.2, Brightness = 1.1 })
	local ribbons = {} -- streams that come off the wings and the tail
	for i, at in { V(-1.15, 0.04, 0.5), V(1.15, 0.04, 0.5), V(-0.5, 0.05, 0.9), V(0.5, 0.05, 0.9) } do
		local part = Kit.spot(start, 0.2, all + 0.8)
		ribbons[i] = { part = part, at = at, streak = Kit.streak(part, if i < 3 then 0.8 else 0.5, 0.42, PALE, STORM) }
	end
	local cone = Kit.hoop(all + 0.1, WHITE, 1.2)
	Cloak.feathers(start, 16, 22, 1)
	Kit.sound(root, "WindHawk", 0.9, 0.85)
	Kit.sound(root, "WindGust", 1, 1)
	Kit.sound(root, "WindFlap", 1, 0.8)
	Kit.shake(start, 1.1, 0.3)
	local function place(s: number): CFrame
		if s < p.out then
			local k = s / p.out
			local far = Heroes.soar(k) * length
			local high = floor + low + (start.Y - floor - low) * (1 - smooth(0, 0.45, k)) + 5.5 * math.sin(math.min(k / 0.42, 1) * math.pi) * (1 - k)
			return CFrame.lookAlong(V(start.X, high, start.Z) + look * far, look) * A(0, 0, 0.22 * math.sin(k * 5))
		elseif s < p.out + p.turn then -- over his back, like a loop
			local k = (s - p.out) / p.turn
			local a = math.pi * (k * 0.6 + 0.4 * smooth(0, 1, k))
			local at = over + up(low + round - round * math.cos(a)) + look * round * math.sin(a)
			local way = look * math.cos(a) + up(math.sin(a))
			return CFrame.lookAlong(at, way, up(math.cos(a)) - look * math.sin(a)) * A(0, 0, math.pi * smooth(0.55, 1, k))
		end
		local k = math.min((s - p.out - p.turn) / p.back, 1)
		local home = if root.Parent then root.Position + up(1.2) - look * 0.6 else start
		local from = over + up(low + round * 2)
		local at = from:Lerp(home, k ^ 1.15)
		at = V(at.X, from.Y + (floor + low - from.Y) * smooth(0, 0.42, k) + (home.Y - floor - low) * smooth(0.72, 1, k), at.Z)
		local dip = (if k < 0.42 then -0.5 * math.sin(k / 0.42 * math.pi) elseif k > 0.72 then 0.25 else 0)
		return CFrame.lookAlong(at, -look) * A(dip, 0, 0.16 * math.sin(k * 6))
	end
	local step, count, press = 0, 0, 0
	local BEAT = 0.4
	local function pressed(cf: CFrame, hard: number) -- a beat: the air strikes the floor on both sides and tears it up
		local foot = V(cf.X, floor, cf.Z)
		Kit.sound(C(cf.Position), "WindFlap", 0.6 * hard, 0.8)
		if cf.Y - floor > 11 then return end
		Kit.ring(foot + up(0.5), 6, 34 * hard, 0.42, WHITE, STORM)
		Kit.shake(foot, 1.3 * hard, 0.18)
		for k = -1, 1, 2 do
			local at = foot + side * k * 6
			Kit.mist(CFrame.lookAlong(at + up(0.8), (side * k + up(0.22)).Unit), math.ceil(6 * FX.quality), 8, 44, 0.9, DUST, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(34, 14), Transparency = seq(0.6, 0.78, 1) })
			Kit.debris(at + up(0.4), 4, 0.8, 34, 0.8, STONE)
			Kit.crack(at, 9, 1.1, MOSS)
		end
	end
	Kit.during(all, function(t)
		local s = t * all
		local cf = place(math.min(s, all - 0.18))
		local size = HAWK * (0.25 + 0.75 * smooth(0, 0.24, s)) * (1 - 0.85 * smooth(all - 0.26, all, s))
		local q = s / BEAT + 0.05
		local arm, folded, hand = Cloak.beat(q % 1)
		local over_ = smooth(p.out * 0.7, p.out, s) * (1 - smooth(p.out + p.turn, p.out + p.turn + 0.1, s)) -- in the loop he only holds the wings
		local on = 0.95 * (1 - 0.75 * over_)
		if q > press + 0.12 and s < all - 0.3 then
			press += 1
			pressed(cf, on)
		end
		Kit.put(body, cf * C(0, -0.05 * size * arm * on, 0) * A(0.06 * arm * on, 0, 0), size)
		wings.set(cf * C(0, 0.1 * size, -0.3 * size), size, 0.12 + (arm - 0.12) * on, 0.1 + folded * on + 0.3 * over_ + 1 * smooth(all - 0.3, all, s), 0.04 + hand * on)
		for _, w in ribbons do
			w.part.CFrame = cf * C(w.at * size)
			w.streak.Enabled = size > HAWK * 0.6
		end
		local shown = smooth(0.12, 0.3, s) * (1 - smooth(all - 0.35, all - 0.15, s))
		cone(cf * C(0, 0, -size * 1.05) * A(math.pi / 2, 0, 0), size * (0.95 + 0.08 * math.sin(s * 60)), 1 - 0.22 * shown)
		lamp.CFrame = cf * C(0, 0, size * 0.5)
		if s > step and s < all - 0.2 then -- what the wings press out of the floor
			step += 0.075
			count += 1
			for k = -1, 1, 2 do -- the air parts at his beak and runs along the wings
				if FX.quality < 0.6 and count % 2 == 0 then break end
				rush(cf * V(k * 0.4, 0.4, -size * 1.1), cf * V(k * size * 1.9, rng:NextNumber(-1, 3), size * 1.2), 1.7, 0.24, { color = if count % 3 == 0 then JADE else WHITE, bow = 0.2, clear = 0.2 })
			end
			local foot = V(cf.X, floor, cf.Z)
			if cf.Y - floor < 9 then
				for k = -1, 1, 2 do Kit.mist(foot + side * k * 7 + up(0.8), math.ceil(2 * FX.quality), 6.5, 16, 0.8, DUST, { SpreadAngle = Vector2.new(60, 20) }) end
				Cloak.leaves(foot + up(1), 3, 20, 0.7, V(12, 1, 2), { Acceleration = V(0, 5, 0) })
				local way = cf.LookVector
				rush(foot + side * rng:NextNumber(-9, 9) + up(rng:NextNumber(1, 6)) - way * 9, foot + up(3) + side * rng:NextNumber(-9, 9) + way * 7, 3.4, 0.32, { color = PALE, clear = 0.35 })
			end
		end
	end, function()
		wake.Enabled, vapour.Enabled = false, false
		for _, w in ribbons do w.streak.Enabled = false end
		body:Destroy()
		wings.destroy()
		if root.Parent then
			Cloak.feathers(root.Position + up(1), 12, 14, 0.9)
			Kit.sound(root, "WindFlap", 0.7, 1.1)
			Kit.ring(root.Position + up(0.5), 2, 12, 0.3, PALE, STORM)
		end
	end)
	task.delay(p.out, function() Kit.sound(C(over + up(8)), "WindFlap", 1, 0.7) end)
end

-- No air --------------------------------------------------------------------------------------------------------------------------
function Gale.cast.rain(c: any)
	local p, at, R = c.p, c.at :: Vector3, c.p.radius
	local own = Players.LocalPlayer.Character
	local me = Kit.rootOf(own)
	local gone, back = p.draw, p.draw + p.time
	Kit.sound(at, "WindVoid", 1, 1)
	-- the air leaves: lines from everywhere up and away, dust drawn off the floor
	for i = 1, math.ceil(16 * FX.quality) do
		task.delay(rng:NextNumber(0, gone), function()
			local out = around(rng:NextNumber(0, TAU), rng:NextNumber(2, R))
			rush(at + out + up(0.5), at + out * 0.35 + up(rng:NextNumber(17, 26)), 2.2, 0.3, { color = PALE, clear = 0.2, speed = 7 })
		end)
	end
	Kit.floor(at, ID.Ring, R * 2.4, R * 2, 0.25, back + 0.1, PALE, { bright = 0.4, clear = 0.7, turn = 0 })
	Kit.floor(at, ID.Glow, R * 2.5, R * 2.7, 0.3, back + 0.05, Color3.new(0, 0, 0), { bright = 1, clear = 0.55, high = 0.07 }) -- the light dies too
	if c.own or me and ((me.Position - at) * FLAT).Magnitude < R + 1 then
		local e = tone("NoAir", back + 1.4)
		task.delay(gone * 0.6, Kit.tween, e, 0.3, { Saturation = -0.9, Contrast = 0.1, Brightness = 0.045, TintColor = rgb(222, 230, 234) })
		task.delay(back, Kit.tween, e, 0.09, { Saturation = 0.2, Contrast = 0.12, Brightness = 0.03, TintColor = WHITE })
		task.delay(back + 0.2, Kit.tween, e, 0.7, { Saturation = 0, Contrast = 0, Brightness = 0 })
	end
	-- stones and leaves come off the floor and hang still
	local things = {}
	for i = 1, math.ceil(20 * FX.quality) do
		local out = around(i * 2.4, R * math.sqrt(i / 21) * 0.98)
		local size = if i % 4 == 0 then rng:NextNumber(1.6, 2.6) else rng:NextNumber(0.5, 1.2)
		local rock = FX.rock(C(at + out - up(1)), V(size, size * 0.8, size * 0.9), STONE, back + 1.2)
		things[i] = { part = rock, out = out, high = rng:NextNumber(1, 7.5), turn = A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), size = rock.Size, far = rng:NextNumber(1.2, 2.2) }
	end
	local motes = Kit.field(C(at + up(4.5)), V(R * 1.7, 8, R * 1.7), 0, back, { Texture = ID.Leaf, Color = colors(rgb(225, 225, 225)), LightEmission = 0, LightInfluence = 0.2, Brightness = 1.2, Lifetime = range(p.time - 0.1), Speed = range(0.05, 0.3), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), RotSpeed = range(-6, 6), Size = seq(0, 0.7, 0.7, 0.7, 0.7) })
	task.delay(gone, function() motes:Emit(math.ceil(26 * FX.quality)) end)
	local rim = Kit.hoop(back + 0.1, PALE, 1)
	for i = 1, math.ceil(14 * FX.quality) do -- the air that was pressed out stands round the empty place like a wall
		local out = around(i / 14 * TAU / math.max(FX.quality, 0.01) * math.min(FX.quality, 1), R * 1.12)
		task.delay(gone * 0.5, Kit.flip, at + out + up(2.4), ID.Smoke, 8, p.time + 0.25, DUST, { Speed = range(0.2, 0.5), LightEmission = 0.12, LightInfluence = 0.3, Transparency = seq(1, 0.62, 0.66, 0.7, 1) })
	end
	local center = at + up(3.6)
	Kit.during(back + 1, function(t)
		local s = t * (back + 1)
		local pull = smooth(back - p.clap, back, s) ^ 2
		for _, x in things do
			local rise = smooth(gone * 0.4, gone + 0.5, s)
			local from = at + x.out + up(x.high * rise + 0.35 * math.max(s - gone, 0) - 0.6 * (1 - rise))
			local spot = from:Lerp(center + x.out * 0.08, pull)
			if s > back then
				local b = s - back
				spot = center + (x.out.Unit * x.far * R * (1 - math.exp(-3 * b))) + up(math.max(9 * b - 24 * b * b, -3.4))
				x.part.Size = x.size * (1 - smooth(0.6, 1, b))
			end
			x.part.CFrame = C(spot) * x.turn * A(s * (if s > back then 6 else 0.25), 0, 0)
		end
		if s < back then
			local r = R * (0.3 + 0.7 * smooth(0, gone, s)) * (1 - 0.96 * pull)
			rim(C(at + up(0.6)), r * 2.02, 0.72)
		end
	end, function() end)
	-- the air falls back in
	task.delay(back - p.clap, function()
		for i = 1, math.ceil(12 * FX.quality) do
			local out = around(i / 12 * TAU + rng:NextNumber(0, 0.4), R * 1.6)
			rush(at + out + up(rng:NextNumber(1, 9)), center + out * 0.05, 3, p.clap + 0.08, { color = WHITE, speed = 9 })
		end
	end)
	task.delay(back, function()
		Kit.sound(at, "WindClap", 1.3, 1)
		Kit.shake(at, 3.4, 0.45)
		Kit.star(center, 11, 0.14, AIR)
		wave(at, R * 1.5, 1)
		Kit.crack(at, R * 1.5, 1.8, MOSS)
		for i = 1, math.ceil(12 * FX.quality) do
			local out = around(i / 12 * TAU, 1)
			rush(center + out * 2, center + out * (R + 7) + up(rng:NextNumber(-1, 7)), 3, 0.34, { color = PALE })
		end
		Cloak.leaves(center, 26, 46, 0.8)
		Kit.debris(at + up(1), 9, 1.3, 44, 1.1, STONE)
		Kit.light(at + up(5), rgb(220, 244, 238), 34, 3, 0.4)
	end)
end

-- The blows in the sky --------------------------------------------------------------------------------------------------------------
local function lift(at: Vector3, high: number, size: number) -- a gust straight up out of the floor
	for i = 1, math.ceil(9 * FX.quality) do
		local out = around(i / 9 * TAU + rng:NextNumber(0, 0.5), rng:NextNumber(0.4, size * 0.4))
		task.delay(i * 0.015, rush, at + out, at + out * 1.5 + up(high * rng:NextNumber(0.7, 1.15)), 2.4, 0.36, { color = if i % 3 == 0 then JADE else WHITE, speed = 8 })
	end
	Kit.ring(at + up(0.4), 2, size * 2.2, 0.4, PALE, STORM)
	Kit.mist(at + up(0.8), math.ceil(7 * FX.quality), size * 0.6, 26, 0.8, DUST, { SpreadAngle = Vector2.new(180, 20), EmissionDirection = Enum.NormalId.Front })
	Cloak.leaves(at + up(1), 14, 30, 0.7, V(4, 1, 4), { EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 35) })
	Kit.crack(at, size * 1.2, 1.4, MOSS)
end
function Gale.cast.skill(c: any)
	local p, d = c.p, c.data
	Kit.sound(c.at, "WindGust", 0.9, 1.4)
	if d.alone then
		lift(c.at, 20, p.radius)
		Kit.shake(c.at, 1.4, 0.3)
		task.delay(p.gap, function()
			wave(c.at, p.radius, 0.8)
			Kit.sound(c.at, "WindClap", 0.8, 1.2)
			Kit.shake(c.at, 2, 0.3)
		end)
		return
	end
	local target = Kit.rootOf(d.target)
	lift(d.at, (d.top - d.at).Magnitude, 8)
	Kit.shake(d.at, 1.6, 0.3)
	if c.own or mine(d.target) then FX.widen(12, p.rise + p.count * p.gap + p.wind + p.drop) end
	Cloak.spread(c.character, 1.2)
	task.delay(p.rise * 0.35, function()
		Kit.sound(c.root, "WindFlap", 1, 0.9)
		rush(c.root.Position, d.spots[1].Position, 4, 0.35, { color = PALE })
	end)
	local fall = p.rise + p.count * p.gap + p.wind
	for i, who in { target or false, c.root } do -- both draw a trail across the sky
		if not who then continue end
		local part = Kit.spot(who.Position, 0.2, fall + p.drop + 0.6)
		local streak = Kit.streak(part, if i == 1 then 2 else 1.4, 0.34, WHITE, if i == 1 then rgb(150, 164, 172) else JADE)
		Kit.during(fall + p.drop, function() if who.Parent then part.CFrame = C(who.Position) end end, function() streak.Enabled = false end)
	end
	for i = 1, p.count do
		task.delay(p.rise + (i - 1) * p.gap, function()
			local here: CFrame = d.spots[i]
			if i > 1 then rush(d.spots[i - 1].Position, here.Position, 3.2, 0.28, { color = if i % 2 == 0 then JADE else PALE, speed = 8 }) end -- from place to place
			task.wait(p.gap * 0.45)
			local at = if target and target.Parent then target.Position else here * V(0, 0, -4)
			cut(at, CFrame.lookAt(V(0, 0, 0), here.LookVector, up(1)) * A(math.rad(rng:NextNumber(50, 90)), 0, i * 1.9), 10, 0.26)
			local way: Vector3 = here.LookVector
			local cone, face = Kit.hoop(0.34, WHITE, 1.4), CFrame.lookAlong(Vector3.zero, way) * A(math.pi / 2, 0, 0)
			Kit.during(0.3, function(t) -- the blow goes through him: pressed air flies on behind his back
				local k = 1 - (1 - t) ^ 2.4
				cone(face + at + way * (1 + 9 * k), 2 + 9 * k, 0.66 + 0.34 * t)
			end, function() end)
			Kit.star(at, 4 + i * 0.5, 0.08, AIR)
			for n = 1, math.ceil(5 * FX.quality) do rush(at, at + (way + around(n * 1.26, 0.55, rng:NextNumber(-0.4, 0.4))).Unit * rng:NextNumber(9, 15), 1.5, 0.24, { color = WHITE, bow = 0.06 }) end
			Kit.mist(CFrame.lookAlong(at, way), math.ceil(4 * FX.quality), 4, 40, 0.5, AIR, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(30, 30) })
			Kit.sparks(at, math.ceil(7 * FX.quality), 34, 0.8, 0.35, colors(WHITE, PALE, JADE), { LightEmission = 0.4 })
			Cloak.leaves(at, 4, 20, 0.6)
			Kit.sound(at, "HitSound", 0.7, 0.85 + i * 0.05)
			Kit.sound(at, "WindSlash", 0.6, 0.9 + i * 0.06)
			Kit.shake(at, 0.8 + i * 0.1, 0.12)
		end)
	end
	task.delay(fall, function() -- the last one: straight down
		local at = d.last
		Kit.star(at + up(2), 10, 0.14, AIR)
		if (c.own or mine(d.target)) and FX.flashes then
			local grey = tone("ComboLight", 0.5)
			grey.Saturation, grey.Contrast = -0.8, 0.3
			Kit.tween(grey, 0.3, { Saturation = 0, Contrast = 0 })
		end
		Kit.mist(at, math.ceil(9 * FX.quality), 7, 46, 0.7, AIR, { SpreadAngle = Vector2.new(180, 14), EmissionDirection = Enum.NormalId.Front })
		Kit.sound(at, "WindCut", 0.9, 1.2)
		Kit.shake(at, 1.8, 0.2)
		for i = 1, 3 do Kit.ring(at - up(i * 3), 2, 13 - i * 2, 0.3, PALE, STORM) end
		for i = 1, 5 do
			local out = around(i / 5 * TAU, 1.6)
			rush(at + out, d.at + out * 0.5, 2.6, p.drop + 0.2, { color = WHITE, speed = 10 })
		end
	end)
	task.delay(fall + p.drop, function()
		Cloak.spread(c.character, 1)
		wave(d.at, p.radius * 1.3, 1)
		task.delay(0.1, wave, d.at + up(1), p.radius * 2, 0.7)
		Kit.crack(d.at, p.radius * 2.4, 2.6, MOSS)
		Kit.debris(d.at + up(0.5), 20, 2, 60, 1.4, STONE)
		for i = 1, 7 do -- the floor stands up round him
			local out = around(i / 7 * TAU + rng:NextNumber(-0.25, 0.25), 1)
			local size = rng:NextNumber(1.6, 3)
			local stand = CFrame.lookAlong(Kit.ground(d.at + out * p.radius * 0.62), out) * A(-0.65, 0, rng:NextNumber(-0.3, 0.3))
			local slab = FX.rock(stand * C(0, -size, 0), V(size * 1.4, size * 1.2, size * 0.6), STONE, 2.6)
			Kit.tween(slab, 0.1, { CFrame = stand }, Enum.EasingStyle.Quint)
			task.delay(1.9, Kit.tween, slab, 0.6, { CFrame = stand * C(0, -size * 1.5, 0) })
		end
		for i = 1, math.ceil(8 * FX.quality) do -- and the air shoots back up
			local out = around(i / 8 * TAU, 2.5)
			rush(d.at + out, d.at + out * 2.4 + up(rng:NextNumber(14, 26)), 2.6, 0.4, { color = WHITE })
		end
		Cloak.leaves(d.at + up(1), 18, 36, 0.8)
		Kit.light(d.at + up(4), rgb(220, 244, 238), 30, 3, 0.4)
		Kit.sound(d.at, "WindBoom", 1.2, 1.15)
		Kit.shake(d.at, 4.2, 0.55)
	end)
end

-- The wings -------------------------------------------------------------------------------------------------------------------------
local flights: { [Model]: any } = {}
function Gale.cast.four(c: any)
	local p, root = c.p, c.root
	local below = 0 -- the floor under him
	local kick = 0
	local fold, close = Cloak.wings(c.character, p.time + 0.9, function(hard: number) -- a beat presses the air down and back
		if not root.Parent then return end
		kick = hard
		local here, back = root.Position, -root.CFrame.LookVector
		Kit.sound(root, "WindFlap", 0.85 * hard, rng:NextNumber(0.88, 1.02))
		for k = -1, 1, 2 do
			local wing = root.CFrame * V(k * 5, 0.6, 1.5)
			Kit.mist(CFrame.lookAlong(wing, (up(-1) + back * 0.9).Unit), math.ceil(6 * FX.quality), 3, 40, 0.42, AIR, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(38, 38), Transparency = seq(0.78, 0.86, 1), box = V(5, 0.5, 1) })
			for i = 1, if FX.quality < 0.6 then 1 else 3 do
				local from = root.CFrame * V(k * (2 + i * 2.4), 1, 0.5)
				rush(from, from + (up(-1) + back * (0.7 + i * 0.2)).Unit * rng:NextNumber(8, 13), 1.5, 0.3, { color = if i == 2 then JADE else WHITE, bow = 0.16, clear = 0.2 })
			end
		end
		local hoop, face = Kit.hoop(0.44, WHITE, 1), CFrame.lookAlong(Vector3.zero, (up(-1) + back * 0.8).Unit) * A(math.pi / 2, 0, 0)
		Kit.during(0.4, function(t) hoop(face + here + (up(-1) + back * 0.8).Unit * (2 + 9 * t), 5 + 15 * (1 - (1 - t) ^ 2), 0.62 + 0.38 * t) end, function() end)
		Cloak.feathers(here + back * 1.5, 5, 16, 0.8)
		if here.Y - below < 14 then
			local foot = V(here.X, below, here.Z)
			Kit.ring(foot + up(0.4), 4, 26 * hard, 0.45, PALE, STORM)
			Kit.mist(foot + up(0.8), math.ceil(8 * FX.quality), 7, 34, 0.9, DUST, { SpreadAngle = Vector2.new(180, 12), EmissionDirection = Enum.NormalId.Front })
			Cloak.leaves(foot + up(0.8), 7, 26, 0.7, V(6, 0.5, 6))
		end
		if c.own then FX.widen(5 * hard, 0.35) end
	end)
	local f = { over = false, dive = false, fold = fold, close = close } :: any
	flights[c.character] = f
	local humanoid = c.character:FindFirstChildOfClass("Humanoid") :: Humanoid?
	local skip = Kit.people()
	local floor = Kit.ground(root.Position, skip).Y
	below = floor
	lift(V(root.Position.X, floor, root.Position.Z), 14, 8)
	Kit.sound(root, "WindGust", 0.9, 1.2)
	Kit.shake(root.Position, 1.2, 0.3)
	local steer = if c.own then Ride.helm(c.look, { back = 15, high = 5, view = 84, stay = 0.45 }) else nil
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, skip
	local home, pos, look, bank, speed = root.Position, root.Position, c.look, 0, 20
	if c.own and humanoid then humanoid.AutoRotate = false end
	local function land()
		if f.over then return end
		f.over = true
		if flights[c.character] == f then flights[c.character] = nil end
		if steer then steer.leave() end
		if not f.dive then close() end
		if c.own and humanoid and humanoid.Parent then humanoid.AutoRotate = not Players.LocalPlayer:GetAttribute("ShiftLock") end
		if c.own and root.Parent and not root.Anchored then
			local way = (look * FLAT)
			way = if way.Magnitude > 0.1 then way.Unit else c.look
			root.CFrame = CFrame.lookAlong(root.Position, way)
			if not f.dive then
				root.AssemblyLinearVelocity = way * 30 + up(8)
				Movement.carry(way)
			end
		end
	end
	f.land = land
	local lines = 0
	Kit.during(p.time + 0.5, function(t, dt)
		if f.over then return end
		local s = t * (p.time + 0.5)
		if not root.Parent or s > p.time + 0.45 then return land() end
		if c.own and not root.Anchored then
			local rise = 1 - smooth(0.1, 0.55, s)
			steer.view(pos, dt, false)
			local want = steer.look
			local turned = math.atan2(look.Z * want.X - look.X * want.Z, (look * FLAT):Dot(want * FLAT))
			look = look:Lerp(want, 1 - math.exp(-9 * dt)).Unit
			bank += (math.clamp(-turned * 3, -0.9, 0.9) - bank) * (1 - math.exp(-7 * dt))
			speed += (p.speed * (1 - 0.25 * look.Y) - speed) * (1 - math.exp(-3 * dt))
			local step = look * speed * dt * (1 - 0.6 * rise) + up(22 * rise * dt)
			local wall = workspace:Raycast(pos, step + look * 3, walls)
			if wall then step -= wall.Normal * math.min(step:Dot(wall.Normal), 0) end -- slides along it
			local goal = pos + step
			local under = workspace:Raycast(goal + up(3), up(-50), walls)
			local bottom = if under then under.Position.Y else goal.Y - 40
			floor = bottom
			local off = (goal - home) * FLAT
			if off.Magnitude > p.leash then off = off.Unit * p.leash end
			pos = V(home.X + off.X, math.clamp(goal.Y, bottom + 3.4, math.max(math.min(goal.Y, bottom + p.high), bottom + 3.4)), home.Z + off.Z)
			kick *= math.exp(-5 * dt)
			root.CFrame = CFrame.lookAlong(pos + up(0.9 * kick), V(look.X, look.Y * 0.85, look.Z)) * A(0.16 * kick, 0, bank) -- every beat lifts him
			root.AssemblyLinearVelocity = Vector3.zero
		elseif not c.own then
			pos, look = root.Position, root.CFrame.LookVector
			floor = Kit.ground(pos, skip).Y
		end
		below = floor
		if s > lines then
			lines += if FX.quality < 0.6 then 0.16 else 0.08
			local out = root.CFrame * V(rng:NextNumber(-11, 11), rng:NextNumber(-4, 5), -14)
			rush(out, out - look * 30, 1.6, 0.24, { color = PALE, clear = 0.4 })
			if math.abs(bank) > 0.25 then -- in a turn the air breaks into cloud over the outer wing
				local k = if bank > 0 then 1 else -1
				local tip = root.CFrame * V(k * rng:NextNumber(3, 8), 1.2, 0.5)
				rush(tip, tip - look * 15 + up(rng:NextNumber(-1, 2)), 2.4, 0.3, { color = WHITE, bow = 0.12, clear = 0.15 })
			end
			if pos.Y - floor < 9 then
				Kit.mist(V(pos.X, floor + 0.8, pos.Z), 1, 6, 12, 0.8, DUST, { SpreadAngle = Vector2.new(60, 20) })
				Cloak.leaves(V(pos.X, floor + 1, pos.Z), 2, 18, 0.7, V(8, 1, 2))
			end
		end
	end, function() land() end)
end
Gale.cue.four = function(c: any, what: string, goal: Vector3?, time: number?)
	local f = flights[c.character]
	local root = c.root
	if what == "over" or not goal or not time then
		if f then f.land() end
		return
	end
	if f then
		f.dive = true
		f.fold(1)
		f.land()
	end
	Kit.sound(root, "WindHawk", 0.9, 1.05)
	local wind = c.p.wind
	task.delay(wind, function()
		if not root.Parent then return end
		local from = root.Position
		for i = 1, 6 do
			local out = around(i / 6 * TAU, 2.4)
			rush(from + out, goal + out * 0.4, 2.8, time + 0.2, { color = if i % 2 == 0 then WHITE else JADE, speed = 10 })
		end
		Kit.ring(from, 2, 14, 0.3, PALE, STORM)
	end)
	task.delay(wind + time, function()
		if f then f.close() end
		wave(goal, c.p.radius * 1.4, 1.1)
		Kit.crack(goal, c.p.radius * 2.2, 2.6, MOSS)
		Kit.debris(goal + up(0.5), 16, 1.8, 56, 1.4, STONE)
		Cloak.feathers(goal + up(2), 16, 30, 1)
		Cloak.leaves(goal + up(1), 16, 40, 0.8)
		Kit.light(goal + up(4), rgb(220, 244, 238), 32, 3, 0.4)
		Kit.sound(goal, "WindBoom", 1.2, 1.1)
		Kit.shake(goal, 4, 0.55)
	end)
end

-- One finger ------------------------------------------------------------------------------------------------------------------------
function Gale.cast.five(c: any)
	local p, d, look = c.p, c.data, c.look
	if d.alone then -- nobody there: a flick of air
		local at = c.from.Position + look * 3 + up(0.6)
		Kit.sound(at, "WindGust", 0.9, 1.5)
		Kit.star(at, 5, 0.12, AIR)
		for i = 1, 7 do rush(at + around(i, 1), at + look * p.range + around(i, 3), 2.6, 0.34, { color = PALE }) end
		return
	end
	local target = Kit.rootOf(d.target)
	local stand, foot, over = d.stand :: CFrame, d.foot :: Vector3, d.over :: Vector3
	look = stand.LookVector
	local side = look:Cross(up(1))
	local touch = foot - look * 0.9 + up(1.1)
	rush(c.from.Position, stand.Position, 3.5, 0.22, { color = PALE, speed = 8 })
	Kit.sound(c.root, "Whoosh", 0.8, 1.7)
	Kit.mist(Kit.ground(c.from.Position) + up(0.8), math.ceil(4 * FX.quality), 4, 14, 0.6, DUST)
	local film = c.own or mine(d.target)
	if film then
		local e = tone("OneFinger", p.still + 1.2)
		task.delay(p.step, Kit.tween, e, 0.12, { Saturation = -0.75, Contrast = 0.2, Brightness = -0.03 })
		task.delay(p.still, Kit.tween, e, 0.06, { Saturation = 0.15, Contrast = 0.2, Brightness = 0.04 })
		task.delay(p.still + 0.15, Kit.tween, e, 0.5, { Saturation = 0, Contrast = 0, Brightness = 0 })
		if not Scene.running() then
			local wide = Scene.fit(1.1)
			local walls = RaycastParams.new()
			walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
			local function clear(at: Vector3, eye: Vector3): Vector3
				local wall = workspace:Raycast(at, eye - at, walls)
				return if wall then at + (eye - at).Unit * math.max(wall.Distance - 1, 3) else eye
			end
			local last = p.still + p.fly + 0.35
			Scene.play(function(age): (CFrame?, number?, number?)
				if age > last then return nil, nil, nil end
				if age < p.still then -- close: the finger and his chest, the two face each other
					local k = smooth(0, p.still, age)
					local at = touch + up(0.25) - look * 0.6 * (1 - k)
					local eye = at + side * (8.2 - 2.2 * k) * wide - look * (1.8 - 1.2 * k) + up(0.7 - 0.5 * k)
					return CFrame.lookAt(clear(at, eye), at), 50 - 8 * k, 3
				end
				local b = age - p.still -- behind the hero's shoulder: how far he flies
				local k = 1 - math.exp(-7 * b)
				local prey = if target and target.Parent then target.Position else over
				local eye = stand.Position - look * (7 + 3 * k) * wide + side * 3.4 + up(2.6 + 1.2 * k)
				local at = (foot + up(1)):Lerp(prey, 0.35 + 0.4 * k)
				return CFrame.lookAt(clear(stand.Position + up(1), eye), at), 58 + 22 * smooth(0, 0.15, b) - 8 * smooth(0.3, 0.8, b), 2
			end)
		end
	end
	task.delay(p.step + 0.02, function() -- the touch
		Kit.sound(touch, "WindVoid", 0.7, 1.45)
		local face = CFrame.lookAlong(touch, look) * A(math.pi / 2, 0, 0)
		for i = 1, 3 do
			task.delay((i - 1) * 0.2, function() -- the air trembles round the finger
				local hoop = Kit.hoop(0.5, PALE, 1.4)
				Kit.during(0.5, function(t) hoop(face, 0.3 + (2.2 + i * 0.7) * (1 - (1 - t) ^ 2), 0.35 + 0.65 * t) end, function() end)
			end)
		end
		Kit.glow(touch, 0.5, 1.1, p.still - 0.2, colors(WHITE), { Transparency = seq(0.35, 0.1), Brightness = 2 })
	end)
	task.delay(p.still, function() -- and then the wind comes
		local far = (over - foot).Magnitude
		Kit.sound(touch, "WindBoom", 1.4, 1)
		Kit.sound(touch, "WindGust", 1, 0.9)
		Kit.shake(touch, 4.4, 0.6)
		Kit.star(touch + look * 2, 3, 0.1, AIR)
		local face = CFrame.lookAlong(touch, look) * A(math.pi / 2, 0, 0)
		local ground = Kit.ground(foot)
		for i = 0, 5 do -- rings of pressed air stand along his way
			task.delay(i * 0.045, function()
				local hoop = Kit.hoop(0.45, if i % 2 == 0 then PALE else JADE, 1)
				local cf = face * C(0, -(i * far / 6 + 2), 0)
				Kit.during(0.45, function(t) hoop(cf, 3 + (13 + i * 1.5) * (1 - (1 - t) ^ 3), 0.3 + 0.7 * t) end, function() end)
			end)
		end
		for i = 1, math.ceil(14 * FX.quality) do
			local out = side * rng:NextNumber(-4, 4) + up(rng:NextNumber(-1.5, 5))
			task.delay(i * 0.018, rush, touch + out * 0.4, touch + look * (far + 6) + out * 1.6, rng:NextNumber(2.4, 4.4), 0.42, { color = if i % 4 == 0 then JADE else WHITE, speed = 11 })
		end
		for i = 1, math.ceil(far / 6) do -- a furrow in the floor, dust to both sides
			task.delay(i * 0.028, function()
				local at = ground + look * i * 6
				for k = -1, 1, 2 do
					Kit.mist(at + side * k * 3 + up(1), math.ceil(2 * FX.quality), 7, 22, 0.9, DUST, { SpreadAngle = Vector2.new(50, 25) })
					if i % 2 == 0 then
						local size = rng:NextNumber(1.2, 2.4)
						local slab = FX.rock(CFrame.lookAlong(at + side * k * 3.6 - up(1.5), look) * A(0, 0, -k * 0.6), V(size, size * 0.6, size * 1.6), STONE, 2.2)
						Kit.tween(slab, 0.12, { CFrame = slab.CFrame + up(1.5) }, OUT)
						task.delay(1.6, Kit.tween, slab, 0.5, { CFrame = slab.CFrame - up(1.5) })
					end
				end
				if i % 2 == 0 then
					Kit.crack(at, 9, 1.8, MOSS)
					Cloak.leaves(at + up(1), 5, 30, 0.7)
				end
			end)
		end
		Kit.ring(ground + up(0.5), 3, 24, 0.4, PALE, STORM)
	end)
end
Gale.cue.five = function(c: any, _: string, at: Vector3)
	local wall = c.data.wall
	local ground = Kit.ground(at)
	wave(ground, 9, 0.8)
	Kit.crack(ground, 13, 2, MOSS)
	Kit.debris(if wall then at else ground + up(1), if wall then 16 else 8, 1.5, 38, 1.2, STONE)
	Kit.sound(at, "WindClap", 0.9, 0.8)
	Kit.shake(at, 2.6, 0.4)
end

return Gale
