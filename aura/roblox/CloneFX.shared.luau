-- The fire doubles: sparks all over the hero, he splits, a burning body slides out of him to each side; how they burn, hit, fly at an enemy and blow up.
-- Client-side visuals only; what they do is decided in HeroClones.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Dragon = require(ReplicatedStorage:WaitForChild("DragonFX")) :: any
local Rain = require(ReplicatedStorage:WaitForChild("RainFX")) :: any
local Circle = require(ReplicatedStorage:WaitForChild("MagicCircle")) :: any
local FX, ID, up, seq, range, colors, during, rng = Kit.FX, Kit.ID, Kit.up, Kit.seq, Kit.range, Kit.colors, Kit.during, Kit.rng
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local PALE, GOLD, MAIN, DEEP = rgb(255, 236, 170), rgb(255, 186, 70), rgb(255, 104, 22), rgb(196, 34, 6)
local HOT, FIRE = colors(PALE, GOLD, MAIN), colors(GOLD, MAIN, DEEP)
local REST = 0.5 -- how clear the glow over a double is once he stands there
local FEET = 2.8
local Clones = {}

-- He begins to spark: discharges run over the body, sparks fly in, a burning line runs over the floor to where each double will stand.
function Clones.charge(character: Model, root: BasePart, time: number, apart: number)
	local strong = FX.quality >= 0.6
	local seed = Kit.spot(root.Position, V(2.4, 4, 2.4), time + 1.2)
	local flames = { Dragon.fire(seed, 0, 2, 0.4, -1.5), Dragon.embers(seed, 0) }
	local pull = Kit.emitter(seed, { Texture = ID.Glow, Color = HOT, LightEmission = 1, LightInfluence = 0, Brightness = 4, Orientation = Enum.ParticleOrientation.VelocityParallel, Rate = if strong then 80 else 36, Lifetime = range(0.25, 0.38), Speed = range(-22, -15),
		SpreadAngle = Vector2.new(180, 180), Size = seq(0.1, 0.5, 0.2), Squash = seq(2.4), Transparency = seq(1, 0.1, 0.2) })
	pull.Shape, pull.ShapeInOut, pull.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeInOut.Outward, Enum.ParticleEmitterShapeStyle.Surface
	local rim = Instance.new("Highlight")
	rim.DepthMode, rim.FillColor, rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = Enum.HighlightDepthMode.Occluded, MAIN, 1, PALE, 1
	rim.Adornee, rim.Parent = character, seed
	local lamp = Kit.light(seed, rgb(255, 120, 34), 20, 0, 1000)
	Kit.sound(root, "FireWhoosh", 0.9, 0.5)
	Kit.shake(root.Position, 0.5, time)

	local floor = Kit.ground(root.Position, Kit.people())
	Kit.crack(floor, 10, time + 1.6, MAIN)
	local lines = {}
	for i = 1, 2 do lines[i] = Kit.rope(4, floor, { texture = ID.Stream, width = function(k) return 1.5 - 0.7 * k end, speed = 3, color = HOT, life = time + 0.5, glow = 0.8, lit = 0, bright = 2.2, clear = 0.05 }) end
	local spark = 0
	during(time, function(t)
		if not root.Parent then return end
		local s, g = t * time, t * t
		seed.CFrame = root.CFrame
		flames[1].Rate, flames[2].Rate = 18 * g * FX.quality, (20 + 90 * g) * FX.quality
		rim.FillTransparency = 1 - (0.15 + 0.6 * g) * (0.75 + 0.25 * math.sin(s * 60)) -- it flickers faster and brighter
		rim.OutlineTransparency = 1 - math.min(t * 4, 1)
		lamp.Brightness = 0.9 * g + 0.2 * math.abs(math.sin(s * 40))
		if s >= spark then
			spark = s + 0.13 - 0.07 * t
			local body = root.Position
			for _ = 1, if strong then 2 else 1 do -- a discharge from the body to the floor beside him
				local angle = rng:NextNumber(0, 6.28)
				local from = body + Kit.around(angle, 0.9, rng:NextNumber(-0.5, 2.2))
				Kit.bolt(from, floor + Kit.around(angle + rng:NextNumber(-0.5, 0.5), rng:NextNumber(3, 5.5), 0.2), 0.5 + 0.5 * t, GOLD, DEEP, 0.12)
			end
			Kit.sparks(body + V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 2), rng:NextNumber(-1, 1)), 5, 22, 0.7, 0.4, HOT)
		end
		for i, line in lines do
			local side = if i == 1 then -1 else 1
			local out = apart * Kit.smooth(0.25, 0.95, t)
			local points = {}
			for n = 0, 4 do points[n + 1] = floor + root.CFrame.RightVector * side * out * n / 4 + root.CFrame.LookVector * math.sin(n * 2.2 + s * 14) * 0.35 * (n / 4) + up(0.25) end
			line.set(points, if t < 0.25 then 0 else 1)
		end
	end, function()
		for _, e in flames do e.Enabled = false end
		pull.Enabled = false
		for _, line in lines do line.fade(0.35) end
		Kit.tween(rim, 0.35, { FillTransparency = 1, OutlineTransparency = 1 })
		Kit.tween(lamp, 0.4, { Brightness = 0 })
	end)
end

-- They step out of him. c.data.doubles: { model, to }
function Clones.cast(c: any)
	local p, from = c.p, c.from
	local body = from.Position
	local foot = Kit.ground(body, Kit.people())
	FX.afterimage(c.character, GOLD)
	Kit.star(body, 4.5, 0.12, colors(GOLD, MAIN))
	for i = 1, 2 do task.delay((i - 1) * 0.08, Kit.ring, foot + up(0.4), 3, 16 + i * 8, 0.42, GOLD, DEEP) end
	Kit.sparks(body, math.floor(40 * FX.quality), 46, 1, 0.6, HOT)
	Kit.mist(foot + up(0.6), math.floor(10 * FX.quality), 5, 22, 0.7, colors(rgb(190, 110, 66), rgb(70, 44, 40)), { box = V(3, 0.4, 3), SpreadAngle = Vector2.new(180, 8) })
	Kit.light(body, rgb(255, 130, 40), 34, 4, 0.5)
	Kit.sound(c.root, "FireBoom", 0.8, 1.25)
	Kit.sound(c.root, "FireWhoosh", 1, 0.8)
	Kit.shake(body, 1.6, 0.35)
	for i, d in c.data.doubles do
		local to = d.to
		local ground = Kit.ground(to.Position, Kit.people())
		Circle.open(C(ground + up(0.2)), "dragon", 9, p.birth + 0.7, 1.5)
		local ribbons = {}
		for n = 1, 3 do -- the fire that still ties him to the hero, at the head, the chest and the knees
			ribbons[n] = Kit.rope(5, body, { texture = ID.Stream, width = 1.3, speed = if i == 1 then 3 else -3, color = if n == 2 then HOT else FIRE, life = p.birth + 0.5, glow = 0.7, lit = 0, bright = 2, clear = 0.1 })
		end
		local flame = Kit.spot(from, V(2.4, 4.6, 2.4), p.birth + 1)
		local burning = { Dragon.fire(flame, 16 * FX.quality, 2.3, 0.4, -1.6), Dragon.embers(flame, 90 * FX.quality) }
		local landed = false
		during(p.birth, function(t)
			local k = 1 - (1 - math.min(t / 0.8, 1)) ^ 3
			local root = d.model and d.model:FindFirstChild("HumanoidRootPart") :: BasePart?
			local at = from:Lerp(to, k) * C(0, 0.7 * math.sin(k * math.pi), 0) * A(0, 0, (if i == 1 then 0.35 else -0.35) * math.sin(k * math.pi)) -- he leans into the step
			if root and root.Anchored then root.CFrame = at end
			flame.CFrame = at
			for n, ribbon in ribbons do
				local points = {}
				for j = 0, 5 do
					local x = j / 5
					points[j + 1] = (from.Position):Lerp(at.Position, x) + up((2 - n) * 1.5 + math.sin(x * 6 + t * 22 + n * 2) * 0.5 - math.sin(x * math.pi) * 0.4) + c.look * math.cos(x * 5 + t * 18 + n) * 0.5
				end
				ribbon.set(points, math.min(t * 8, 1) * (1 - Kit.smooth(0.6, 1, t)))
			end
			if k > 0.97 and not landed then
				landed = true
				Kit.ring(ground + up(0.3), 2, 13, 0.35, GOLD, DEEP)
				Kit.crack(ground, 8, 1.8, MAIN)
				Kit.sparks(ground + up(1), 14, 30, 0.8, 0.5, HOT, { SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Top })
			end
		end, function()
			for _, e in burning do e.Enabled = false end
		end)
	end
end

-- What burns on a double for as long as he lives; it all goes with his body.
local function dress(model: Instance)
	task.spawn(function()
		local root = model:WaitForChild("HumanoidRootPart", 5) :: BasePart?
		if not root or not model.Parent then return end
		local q = FX.quality
		local rim = Instance.new("Highlight")
		rim.DepthMode, rim.FillColor, rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = Enum.HighlightDepthMode.Occluded, rgb(255, 140, 40), 0.05, PALE, 0.05
		rim.Adornee, rim.Parent = model, model
		Kit.tween(rim, 0.9, { FillTransparency = REST, FillColor = MAIN, OutlineColor = GOLD, OutlineTransparency = 0.25 })
		for _, names in { { "RightHand", "Right Arm", 16, 2 }, { "LeftHand", "Left Arm", 16, 2 }, { "Head", "Head", 16, 2.5 }, { "UpperTorso", "Torso", 10, 2.6 } } do
			local part = model:FindFirstChild(names[1] :: string) or model:FindFirstChild(names[2] :: string)
			if part then Dragon.fire(part, (names[3] :: number) * q, names[4] :: number, 0.45, -0.4) end
		end
		Dragon.embers(root, 24 * q)
		-- a burning circle turns under him: in a crowd one sees at once who is a double
		local ring, images = Kit.picture(ID.Ring, 2.4, 60)
		for _, image in images do image.ImageColor3 = MAIN end
		task.spawn(function()
			local start = os.clock()
			while root.Parent and ring.Parent do
				local s = os.clock() - start
				local wide = 6.5 * math.min(s / 0.4, 1) + 0.4 * math.sin(s * 6)
				ring.CFrame, ring.Size = C(root.Position - up(FEET - 0.25)) * A(math.pi / 2, 0, 0), V(wide, wide, 0.05)
				task.wait()
			end
			ring:Destroy()
		end)
		if q >= 0.6 then Kit.light(root, rgb(255, 116, 32), 12, 1.6, 1000) end
	end)
end
CollectionService:GetInstanceAddedSignal("FireClone"):Connect(dress)
for _, model in CollectionService:GetTagged("FireClone") do dress(model) end

function Clones.swing(root: BasePart, index: number)
	Kit.slashes(root, index, MAIN, 0.7)
	FX.sound(root, "FireWhoosh", 0.4, 1.15)
end

function Clones.fade(_, at: Vector3) -- he goes out: only sparks and smoke are left
	Kit.sparks(at, math.floor(30 * FX.quality), 16, 0.9, 0.9, HOT, { Acceleration = V(0, 9, 0) })
	Kit.smoke(at, math.floor(6 * FX.quality), 4, 6, 1, colors(rgb(70, 44, 36), rgb(24, 18, 18)))
	Kit.glow(at, 2, 6, 0.3, colors(GOLD, MAIN), { Transparency = seq(0.4, 1) })
	Kit.sound(at, "FireWhoosh", 0.6, 0.6)
end

local BOOM = "rbxassetid://__BOOMFIRE__"
local function blast(ground: Vector3)
	Kit.crack(ground, 30, 3, MAIN)
	Kit.star(ground + up(3), 12, 0.13, colors(PALE, GOLD))
	Kit.flip(ground + up(5), BOOM, 19, 0.95, colors(Color3.new(1, 1, 1)), { LightEmission = 0.15, Brightness = 1.25 })
	for i = 1, math.floor(4 * FX.quality) do task.delay(0.04 * i, Kit.flip, ground + Kit.around(i * 1.6, 5.5, 2.5), BOOM, 9, 0.75, colors(Color3.new(1, 1, 1)), { LightEmission = 0.12, Brightness = 1.2 }) end
	for i = 1, 2 do task.delay((i - 1) * 0.07, Kit.ring, ground + up(0.4), 4, 24 + i * 9, 0.5, GOLD, DEEP) end
	Kit.debris(ground, 11, 1.5, 40, 1.5, rgb(120, 70, 46), { name = "Boulder", props = { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(236, 140, 84) }, spread = 0.8 }) -- his body flies apart
	Kit.sparks(ground + up(1), math.floor(34 * FX.quality), 52, 1.1, 0.9, HOT, { Acceleration = V(0, -40, 0), SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Top })
	Kit.smoke(ground + up(2), math.floor(7 * FX.quality), 9, 13, 1.5, colors(rgb(70, 38, 30), rgb(20, 14, 16)), { ZOffset = -2 })
	Kit.light(ground + up(5), rgb(255, 120, 34), 44, 4, 0.6)
	Kit.sound(ground, "FireBoom", 1, 0.95)
	Kit.shake(ground, 2.4, 0.5)
end

-- The second press: each double curls up into fire, leaps in an arc and goes off where he lands. told: { model, from, to }
function Clones.burst(c: any, told: { any })
	local time = c.p.fly
	for i, d in told do
		local from, ground = d.from, d.to
		local root = d.model and d.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local start, goal = from.Position, ground + up(FEET * 0.6)
		local way = (goal - start) * Kit.FLAT
		local look = if way.Magnitude > 0.5 then way.Unit else from.LookVector
		Rain.closing(ground, 2.2, time, MAIN)
		Kit.ring(start - up(FEET - 0.3), 2, 12, 0.3, GOLD, DEEP)
		Kit.sound(start, "FireWhoosh", 1, 0.7)
		if root and d.model:FindFirstChildOfClass("Highlight") then Kit.tween(d.model:FindFirstChildOfClass("Highlight"), time * 0.7, { FillTransparency = 0, FillColor = GOLD }) end
		local flame = Kit.spot(start, V(2, 2.6, 2), time + 1)
		local burning = { Dragon.fire(flame, 34 * FX.quality, 3.4, 0.35, -1), Dragon.embers(flame, 90 * FX.quality) }
		local tail = Kit.rope(6, start, { texture = ID.Stream, width = function(k) return 0.3 + 3.6 * k end, speed = -4, color = FIRE, life = time + 0.4, glow = 0.7, lit = 0, bright = 2, clear = 0.1, lean = true })
		local core = Kit.rope(6, start, { texture = ID.Stream, width = function(k) return 0.1 + 1.6 * k end, speed = -5, color = HOT, life = time + 0.4, glow = 0.9, lit = 0, bright = 2.2, clear = 0.05, lean = true })
		local high = 5 + way.Magnitude * 0.14
		local function place(t: number): Vector3
			local k = math.clamp(t, 0, 1) ^ 1.35
			return start:Lerp(goal, k) + up(high * 4 * k * (1 - k))
		end
		during(time, function(t)
			local at = place(t)
			local lean = -0.5 - 1.1 * Kit.smooth(0.1, 0.7, t)
			if root and root.Parent and root.Anchored then root.CFrame = CFrame.lookAlong(at, look) * A(lean, 0, 0) end
			flame.CFrame = C(at)
			local points = {}
			for n = 0, 6 do points[n + 1] = place(t - 0.42 * (1 - n / 6)) end
			tail.set(points, math.min(t * 5, 1))
			core.set(points, math.min(t * 5, 1))
		end, function()
			for _, e in burning do e.Enabled = false end
			tail.fade(0.2)
			core.fade(0.15)
			task.delay((i - 1) * 0.06, blast, ground)
		end)
	end
end

return Clones
