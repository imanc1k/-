-- How the gifts of the rebirth look (HeroGifts), and the golden light over a base that begins anew (RebirthClient). Gold, thin and at the feet: the hero stays in sight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local FX = Kit.FX
local ID = Kit.ID
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local GOLD, PALE, GREEN = Color3.fromRGB(255, 196, 60), Color3.fromRGB(255, 240, 190), Color3.fromRGB(110, 255, 150)
local WHITE = Color3.new(1, 1, 1)
local Gift = {}

local shields: { [Model]: { hot: number, over: boolean } } = {}
local act: { [string]: (Model, BasePart, any, any) -> () } = {}

function act.shield(character, root, time)
	local s = { hot = 1, over = false }
	shields[character] = s
	local ball = Kit.sphere(root.Position, 7.6, GOLD, 0.15, time + 1)
	ball.Material, ball.CastShadow = Enum.Material.ForceField, false -- only its edge shines
	local hoops = { Kit.hoop(time + 1, GOLD, 2), Kit.hoop(time + 1, PALE, 2) }
	Kit.sound(root, "Whoosh", 0.7, 1.7)
	Kit.ring(root.Position - V(0, 2.8, 0), 2, 12, 0.45, PALE, GOLD)
	local born = os.clock()
	Kit.during(time, function(t, dt)
		if s.over or not root.Parent then
			ball.Transparency = 1
			for _, hoop in hoops do hoop(C(0, -500, 0), 1, 1) end
			return
		end
		s.hot = math.max(s.hot - dt * 3, 0)
		local age = os.clock() - born
		local grow = 1 - (1 - math.min(age / 0.2, 1)) ^ 3
		local fade = math.clamp((t - 0.85) / 0.15, 0, 1)
		ball.CFrame, ball.Size = C(root.Position), Vector3.one * (7.6 + s.hot * 0.6) * grow
		ball.Transparency = 0.72 - s.hot * 0.4 + fade * 0.28
		for i, hoop in hoops do hoop(C(root.Position) * A(0, age * (if i == 1 then 2.4 else -1.8), 0) * A(if i == 1 then 0.5 else -0.7, 0, 0.3), 8.6 * grow, 0.35 - s.hot * 0.3 + fade * 0.65) end
	end, function()
		if shields[character] == s then shields[character] = nil end
	end)
end
function act.touch(character, root)
	local s = shields[character]
	if s then s.hot = 1 end
	Kit.sparks(root.Position, 8, 20, 0.5, 0.4, Kit.colors(PALE, GOLD))
end
function act.broken(character, root)
	local s = shields[character]
	if s then s.over = true end
	Kit.sparks(root.Position, 26, 34, 0.8, 0.6, Kit.colors(PALE, GOLD))
	Kit.ring(root.Position, 5, 15, 0.35, PALE, GOLD)
	Kit.sound(root, "Thunder", 0.4, 2.1)
end
function act.blink(_, root, from, to)
	Kit.ray(from, to, 1.1, GOLD, 0.35)
	for i, at in { from, to } do
		Kit.ring(at - V(0, 2.7, 0), if i == 1 then 9 else 2, if i == 1 then 1 else 11, 0.4, PALE, GOLD) -- closes where he was, opens where he is
		Kit.sparks(at, 12, 16, 0.6, 0.45, Kit.colors(WHITE, GOLD))
	end
	Kit.star(from, 5, 0.22, Kit.colors(PALE, GOLD))
	Kit.sound(root, "Whoosh", 0.8, 2)
end
function act.heal(_, root)
	local feet = root.Position - V(0, 2.8, 0)
	Kit.floor(feet, ID.Halo, 2, 9, 0.35, 1.1, GREEN, { spin = 0.3 })
	Kit.ring(feet, 2, 12, 0.5, WHITE, GREEN)
	Kit.light(root, GREEN, 12, 2, 0.8)
	Kit.sound(root, "Whoosh", 0.5, 1.4)
end

function Gift.play(character: Model, id: string, a: any, b: any)
	local root = Kit.rootOf(character)
	if root and act[id] then act[id](character, root, a, b) end
end

-- The golden pillar where the house stood, rings over the yard, stars that rise.
function Gift.dawn(origin: CFrame, near: boolean)
	local at = origin * V(0, 0.6, 14)
	Kit.ray(at, at + V(0, 190, 0), 13, GOLD, 2.6, { speed = 7, length = 40 })
	for i = 0, 2 do
		task.delay(i * 0.35, function()
			Kit.ring(at + V(0, 0.4, 0), 8, 130, 1.3, PALE, GOLD)
			local hoop = Kit.hoop(1.7, if i == 1 then PALE else GOLD, 2.4)
			Kit.during(1.6, function(t) hoop(C(at + V(0, 4 + 60 * t ^ 1.3, 0)), 34 - 14 * t, t ^ 2) end, function() end)
		end)
	end
	Kit.floor(at, ID.Halo, 12, 90, 0.6, 2.8, GOLD, { spin = 0.12 })
	Kit.field(at, V(64, 1, 76), 60, 2.2, { Texture = ID.Star, Color = Kit.colors(PALE, GOLD), Speed = Kit.range(14, 30), Lifetime = Kit.range(1, 1.8), Size = Kit.seq(1.3, 0) })
	if not near then return end
	Kit.sound(Kit.spot(at, 1, 4), "Thunder", 0.8, 0.8)
	Kit.sound(Kit.spot(at, 1, 4), "Whoosh", 1, 0.6)
	FX.shake(1.4, 0.8)
end

-- What everybody sees at the feet of somebody reborn: a thin golden ring and a few sparks. Gives back a switch.
function Gift.halo(root: BasePart, count: number): (boolean) -> ()
	local foot = Instance.new("Attachment")
	foot.Name, foot.Position = "RebirthFoot", V(0, -2.8, 0)
	foot.Parent = root
	local size = 2.7 + math.min(count, 10) * 0.08 -- half the width
	local ring = Kit.emitter(foot, { Texture = ID.Ring, Color = Kit.colors(GOLD), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero, LockedToPart = true, Speed = Kit.range(0.02), Lifetime = Kit.range(1.6), Size = Kit.seq(size, size), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }), LightEmission = 0.8, Brightness = 2 })
	ring.Rate = 1.4 -- a few of them, one over the other: it breathes. Not less on a weak phone, or it would blink
	local sparks = Kit.emitter(foot, { Texture = ID.Star, Color = Kit.colors(PALE, GOLD), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(75, 75), Speed = Kit.range(1, 2.4), Acceleration = V(0, 1, 0), Lifetime = Kit.range(0.7, 1.2), Rate = 2 + math.min(count, 10) * 0.5, Size = Kit.seq(0, 0.32, 0), Transparency = Kit.seq(0.1, 0.4), LightEmission = 1, Brightness = 2 })
	return function(on)
		if ring.Enabled == on then return end
		ring.Enabled, sparks.Enabled = on, on
	end
end

return Gift
