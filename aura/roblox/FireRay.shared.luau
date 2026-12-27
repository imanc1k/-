-- The fire ray of the skill: the sky opens over the target, a column of fire comes down, hoops of burning cloud run out from it, then the place blows up.
-- Client-side visuals only; the server hits in step with it (Moves.powers.dragon.skill).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Wyrm = require(ReplicatedStorage:WaitForChild("WyrmFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local FX, ID, up, seq, range, colors, during, rng = Kit.FX, Kit.ID, Kit.up, Kit.seq, Kit.range, Kit.colors, Kit.during, Kit.rng
local V, C, rgb = Vector3.new, CFrame.new, Color3.fromRGB

local PALE, GOLD, MAIN, DEEP = rgb(255, 238, 180), rgb(255, 186, 70), rgb(255, 104, 22), rgb(196, 34, 6)
local HOT, FIRE = colors(PALE, GOLD, MAIN), colors(GOLD, MAIN, DEEP)
local HEIGHT, CLOUDS = 95, 40 -- where the column comes from, where it breaks through the clouds
local DROP = 0.13 -- seconds from the sky to the ground
local HOOPS = { -- height, radius, thickness, seconds after the strike
	{ 4, 12, 3.2, 0.02 }, { 9, 8, 2.6, 0.08 }, { 15, 16, 4, 0.14 }, { 21, 11, 4.6, 0.2 },
}

-- A ring of burning cloud that lies in the air. Returns: (radius, thickness, turn)
local function hoop(center: Vector3, life: number, joints: number, bright: number)
	local rope = Kit.rope(joints, center, { texture = ID.Stream, width = 1, repeats = 1, speed = 0.7, color = colors(MAIN, GOLD, MAIN), life = life, glow = 0.55, lit = 0, bright = bright, clear = 0.08, lean = true })
	local phase = rng:NextNumber(0, 6.28)
	return function(radius: number, thick: number, turn: number)
		local points = {}
		for i = 0, joints do
			local angle = phase + turn + i / joints * 2 * math.pi
			points[i + 1] = center + Kit.around(angle, radius * (1 + 0.05 * math.sin(angle * 3)), 0.35 * math.sin(angle * 2 + phase))
		end
		rope.set(points, thick)
	end
end

-- Fire that runs over the ground away from the column, like roots.
local function root(ground: Vector3, angle: number, reach: number, life: number)
	local JOINTS = 5
	local rope = Kit.rope(JOINTS, ground, { texture = ID.Stream, width = function(k) return 2.6 * (1 - k) ^ 0.8 + 0.12 end, speed = 2.5, along = { PALE, GOLD, MAIN, DEEP }, life = life + 0.1, glow = 0.8, lit = 0, bright = 2.2, clear = 0.05 })
	local bends = {}
	for i = 0, JOINTS do bends[i] = rng:NextNumber(-1, 1) * i * 0.075 end
	during(life, function(t)
		local out = reach * (1 - (1 - math.min(t * 3.2, 1)) ^ 3)
		local points = {}
		for i = 0, JOINTS do points[i + 1] = ground + Kit.around(angle + bends[i], 1.5 + out * i / JOINTS, 0.35 + 1.5 * (1 - i / JOINTS) ^ 3) end
		rope.set(points, (1 - Kit.smooth(0.55, 1, t)) * (0.9 + 0.15 * math.sin(t * 40 + angle * 5)))
	end, function() end)
end

local FireRay = {}

function FireRay.play(ground: Vector3, p: { [string]: number })
	local strong = FX.quality >= 0.6
	local burn = p.time - p.fall -- how long the column stands
	local life = p.time + 0.6
	local top = ground + up(HEIGHT)

	-- the warning: embers rise, the clouds over the place begin to glow
	Rain.closing(ground, p.radius / 3.2, p.fall, MAIN)
	Kit.field(ground, V(p.radius * 1.5, 0.5, p.radius * 1.5), 34 * FX.quality, p.fall, { Color = HOT, Speed = range(9, 20), Size = seq(0.45, 0) })
	Kit.glow(ground + up(CLOUDS), 6, 26, p.fall + 0.25, colors(GOLD, MAIN), { Transparency = seq(1, 0.35, 1) })
	Kit.sound(ground, "FireWhoosh", 1, 0.32)

	-- a thin line first, so that the eye knows where the blow comes down
	local column = {}
	for i, layer in { { rgb(255, 78, 12), 17, 0.3, 3, 1.3 }, { rgb(255, 146, 36), 11, 0.08, 4.5, 1.8 }, { rgb(255, 226, 150), 5.6, 0, 6, 2 } } do
		local ray = Kit.rope(3, top, { texture = ID.Stream, width = 1, repeats = 1.1, speed = layer[4], color = colors(layer[1]), life = life, glow = if i == 1 then 0.9 else 0.7, lit = 0, bright = layer[5], clear = layer[3], z = i * 0.6 })
		column[i] = { set = ray.set, wide = layer[2] }
	end
	local lamp = Kit.light(ground + up(9), rgb(255, 122, 36), 62, 0, life)
	local struck = false
	local rings = {}

	local function strike()
		struck = true
		Kit.star(ground + up(3), 15, 0.14, colors(PALE, GOLD))
		Kit.crack(ground, 40, burn + 3, rgb(255, 96, 18))
		local count = math.max(math.floor(11 * FX.quality), 5)
		for i = 1, count do root(ground, (i + rng:NextNumber(-0.3, 0.3)) / count * 2 * math.pi, rng:NextNumber(12, 21), burn + 0.35) end
		for i, h in HOOPS do
			if not strong and i % 2 == 0 then continue end
			table.insert(rings, { draw = hoop(ground + up(h[1]), burn + 0.9, if strong then 14 else 9, 1.7), radius = h[2], thick = h[3], from = p.fall + h[4], turn = if i % 2 == 0 then -1 else 1 })
		end
		table.insert(rings, { draw = hoop(ground + up(CLOUDS), burn + 0.9, if strong then 16 else 10, 1.5), radius = 30, thick = 9, from = p.fall - DROP, turn = 0.4 })
		Kit.smoke(ground + up(CLOUDS + 2), math.floor(16 * FX.quality), 17, 20, burn + 1, colors(rgb(150, 66, 34), rgb(44, 24, 26)), { SpreadAngle = Vector2.new(180, 8), ZOffset = -2 }) -- the clouds are pushed aside
		Kit.mist(ground + up(1), math.floor(16 * FX.quality), 8, 40, 0.9, colors(rgb(190, 110, 66), rgb(70, 44, 40)), { box = V(4, 0.4, 4), SpreadAngle = Vector2.new(180, 6) })
		for i = 1, 2 do task.delay((i - 1) * 0.09, Kit.ring, ground + up(0.4), 6, 34 + i * 12, 0.5, GOLD, DEEP) end
		local seat = Kit.spot(ground + up(1), V(5, 1, 5), burn + 1.2)
		local list = { Dragon.fire(seat, 34 * FX.quality, 5, 0.5, 0), Dragon.embers(seat, 70 * FX.quality) }
		task.delay(burn, function() for _, e in list do e.Enabled = false end end)
		Kit.debris(ground, 10, 1.4, 38, 1.5, rgb(120, 70, 46), { props = { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(236, 140, 84) }, spread = 0.8 })
		Kit.sound(ground, "FireBoom", 1, 0.85)
		Kit.shake(ground, 1.8, burn)
	end

	local blown = false
	during(life, function(t)
		local s = t * life
		if not struck and s >= p.fall then strike() end
		if not blown and s >= p.time then
			blown = true
			Wyrm.bite(ground)
		end
		local tip = HEIGHT * (1 - math.clamp((s - (p.fall - DROP)) / DROP, 0, 1) ^ 1.6) -- how high its lower end still is
		local thick = 0
		if s >= p.fall - DROP then
			local age = s - p.fall
			thick = 0.55 + 0.75 * Kit.smooth(-DROP, 0.07, age) - 0.3 * Kit.smooth(0.07, 0.25, age) -- it swells as it hits, then settles
			thick *= 1 + 0.06 * math.sin(s * 47) + 0.3 * Kit.smooth(p.time - 0.18, p.time, s)
			thick *= 1 - Kit.smooth(p.time, p.time + 0.22, s)
		end
		for i, ray in column do
			local points = {}
			for n = 0, 3 do points[n + 1] = ground + up(tip + (HEIGHT - tip + 1) * (1 - n / 3)) end
			ray.set(points, ray.wide * thick * (1 + 0.05 * math.sin(s * 31 + i * 2)))
		end
		lamp.Brightness = 1.3 * math.min(thick, 1)
		for _, ring in rings do
			local age = s - ring.from
			local open = 1 - (1 - math.clamp(age / 0.5, 0, 1)) ^ 3
			ring.draw(3 + (ring.radius - 3) * open + math.max(age, 0) * 2.5, if age < 0 then 0 else ring.thick * (1 - Kit.smooth(burn * 0.75, burn + 0.45, age)), age * 1.6 * ring.turn)
		end
	end, function() end)
end

return FireRay
