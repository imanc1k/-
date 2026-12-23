-- What the powers of the atom hero share on the screen: one atom with its electrons, its blast, sparks that are drawn in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local FX, ID, up, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, PINK, VIOLET = Color3.new(1, 1, 1), rgb(246, 214, 255), rgb(225, 85, 255), rgb(120, 40, 250)
local PLASMA, DECAY = colors(WHITE, PALE, PINK), colors(PALE, PINK, VIOLET)
local Spark = {}

-- place(cf, how big the nucleus is, how far away the electrons fly, how far they have turned)
function Spark.atom(life: number, count: number, thick: number): any
	local nucleus = Kit.mesh("AtomCluster", C(0, -500, 0), 1, life + 0.6)
	local shine = Kit.emitter(Kit.spot(V(0, -500, 0), 0.2, life + 0.6), { -- soft light round it, not a shell
		Texture = ID.Glow, Color = DECAY, Rate = 26, Lifetime = range(0.14), Speed = range(0), LockedToPart = true, Size = seq(0.1), Transparency = seq(0.55, 0.8), LightEmission = 1, Brightness = 1.6, ZOffset = -0.6,
	})
	local lit = shine.Parent
	local electrons = {}
	for i = 1, count do
		local ball = Kit.sphere(V(0, -500, 0), thick * 2, WHITE, 0, life + 0.6)
		electrons[i] = { ball = ball }
	end
	local flying = false
	local self = {}
	function self.place(cf: CFrame, size: number, far: number, turn: number)
		size = math.max(size, 0.03)
		Kit.put(nucleus, cf * A(turn * 0.35, turn * 0.5, 0), size)
		lit.CFrame, shine.Size = C(cf.Position), seq(size * 2.6, size * 3)
		for i, e in electrons do
			local a = turn * (if i % 2 == 0 then -1 else 1) + i * 2.1
			e.ball.CFrame = C((cf * A(0, i * TAU / count, 0) * A(1.05, 0, 0)) * V(math.cos(a) * far, 0, math.sin(a) * far))
		end
		if not flying then -- not from where they were born
			flying = true
			for i, e in electrons do Kit.streak(e.ball, thick * 1.1, 0.24, if i % 2 == 0 then PINK else PALE, VIOLET) end
		end
	end
	function self.gone()
		nucleus.Transparency, shine.Enabled = 1, false
		for _, e in electrons do e.ball.Transparency = 1 end
	end
	return self
end

-- An atom goes off. `full`: with a ring on the floor and lightning.
function Spark.boom(at: Vector3, scale: number, full: boolean)
	Kit.glow(at, 1.6 * scale, 3.6 * scale, 0.16, PLASMA) -- one white moment, then fire that turns into dark smoke
	local wall = Kit.sphere(at, scale, PALE, 0.35, 0.4)
	wall.Material = Enum.Material.ForceField
	Kit.tween(wall, 0.36, { Size = Vector3.one * 7.5 * scale, Transparency = 1 })
	Kit.billow(at, math.ceil((3 + 1.3 * scale) * FX.quality), 2.7 * scale, 9 * scale, 0.75 + 0.12 * scale)
	Kit.star(at, 6.5 * scale, 0.2, PLASMA)
	Kit.glow(at, 2 * scale, 5 * scale, 0.28, DECAY)
	Kit.sparks(at, math.ceil((9 + 5 * scale) * FX.quality), 22 + 13 * scale, 0.75 + 0.1 * scale, 0.55, PLASMA)
	Kit.light(at, PINK, 14 + 6 * scale, 5, 0.35)
	for i = 1, math.ceil(2 * scale * FX.quality) do -- its pieces
		local piece = Kit.sphere(at, 0.3 + 0.1 * scale, if i % 2 == 0 then PINK else PALE, 0, 0.6)
		Kit.streak(piece, 0.3, 0.14, PALE, VIOLET)
		local to = at + rng:NextUnitVector() * scale * rng:NextNumber(4, 7)
		Kit.tween(piece, 0.45, { Position = to, Size = Vector3.one * 0.05 })
	end
	if not full then return end
	Kit.arcs(at, math.ceil(3 * FX.quality), 4 * scale, 0.35, DECAY)
	local ground = Kit.ground(at)
	if at.Y - ground.Y > 9 then return end
	Kit.ring(ground + up(0.4), 2, 8 * scale, 0.4, PALE, VIOLET)
	Kit.floor(ground, ID.Crack, 2 * scale, 6 * scale, 0.12, 1.3, PINK, { bright = 2 })
end

function Spark.gather(at: any, wide: number, time: number, count: number)
	Kit.burst(Kit.spot(if typeof(at) == "Instance" then at.Position else at, wide, time + 0.3), math.ceil(count * FX.quality), {
		Texture = ID.Glow, Color = DECAY, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(1.8), Lifetime = range(time * 0.7, time), Speed = range(wide * 0.45 / time), Size = seq(0.8, 0.25), Transparency = seq(0.6, 0), Brightness = 4, LightEmission = 1,
	})
end
return Spark
