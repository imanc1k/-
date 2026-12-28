-- Pillars on the map that are seen from far away: the light over a crate, the wind that carries up to an island.
-- The height of a beam's picture runs along the beam. The old ones had a picture whose stripes ran across, so they looked torn.
local Pillar = {}
local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local RAY, GLOW, RING, LINES, LEAF = "rbxassetid://__DAWNSHINE__", "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__", "rbxassetid://__WINDLINES__", "rbxassetid://__WINDLEAF__"

local function foot(parent: Instance, at: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Pillar"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size, p.CFrame = 1, size, at
	p.Parent = parent
	return p
end
local function ray(p: BasePart, high: number, wide: number, color: Color3, clear: number, top: number, glow: number?): Beam
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = V(0, high, 0)
	a.Parent, b.Parent = p, p
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.Segments, beam.FaceCamera = a, b, 24, true -- the fading is only reckoned where the pieces meet
	beam.Width0, beam.Width1 = wide, wide * top
	beam.Texture, beam.TextureMode, beam.TextureSpeed = RAY, Enum.TextureMode.Stretch, 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.09, clear), NumberSequenceKeypoint.new(0.35, clear + (1 - clear) * 0.35), NumberSequenceKeypoint.new(1, 1) }) -- soft at both ends, no cut edge
	beam.LightEmission, beam.LightInfluence = glow or 0.75, 0
	beam.Parent = p
	return beam
end
local function dust(p: BasePart, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence, e.LightEmission, e.EmissionDirection, e.SpreadAngle = 0, 0.7, Enum.NormalId.Top, Vector2.zero
	for key, value in props do (e :: any)[key] = value end
	e.Parent = p
	return e
end
local function fade(clear: number): NumberSequence return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, clear), NumberSequenceKeypoint.new(0.6, clear), NumberSequenceKeypoint.new(1, 1) }) end

-- A crate: one smooth ray, a bright thread in it, a ring on the ground and sparks that rise
function Pillar.light(parent: Instance, at: Vector3, color: Color3, great: boolean): Part
	local k = if great then 1.35 else 1
	local p = foot(parent, CFrame.new(at), V(3 * k, 0.2, 3 * k))
	ray(p, 90, 13 * k, color, 0.35, 0.8)
	ray(p, 70, 4 * k, color:Lerp(WHITE, 0.75), 0.15, 0.5)
	dust(p, { Texture = RING, Color = ColorSequence.new(color), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(1.8), Rate = 0.8, Size = NumberSequence.new(1.5 * k, 5 * k), Transparency = fade(0.1), Brightness = 1.6 })
	dust(p, { Texture = GLOW, Color = ColorSequence.new(WHITE, color), Speed = NumberRange.new(5, 10), Lifetime = NumberRange.new(1.4, 2.4), Rate = if great then 11 else 6, Size = NumberSequence.new(0.42 * k, 0), Transparency = fade(0), Brightness = 2 })
	return p
end

-- The wind: rings that rise one after another, thin lines of air and leaves. It says "step in and you fly" without a word
function Pillar.wind(parent: Instance, at: Vector3, color: Color3): Part
	local p = foot(parent, CFrame.new(at), V(5.5, 0.2, 5.5))
	local low = foot(parent, CFrame.new(at), V(0.2, 0.2, 0.2))
	ray(p, 40, 20, color, 0.2, 0.9, 0.25)
	ray(p, 30, 6, WHITE, 0.35, 0.8, 0.4)
	dust(low, { Texture = RING, Color = ColorSequence.new(WHITE, color), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(9), Lifetime = NumberRange.new(2.6), Rate = 2.2, LightEmission = 0.1, ZOffset = 0.5, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4.6), NumberSequenceKeypoint.new(0.5, 3.4), NumberSequenceKeypoint.new(1, 1.6) }), Transparency = fade(0), Brightness = 1.3 })
	dust(p, { Texture = LINES, Color = ColorSequence.new(WHITE, color), Orientation = Enum.ParticleOrientation.VelocityParallel, Speed = NumberRange.new(16, 24), Lifetime = NumberRange.new(0.8, 1.3), Rate = 14, Size = NumberSequence.new(2.4, 3.2), Transparency = fade(0), LightEmission = 0.2 })
	dust(p, { Texture = LEAF, Speed = NumberRange.new(9, 15), Lifetime = NumberRange.new(1.6, 2.4), Rate = 5, SpreadAngle = Vector2.new(8, 8), Size = NumberSequence.new(0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260), Transparency = fade(0), LightEmission = 0, LightInfluence = 0.6 })
	return p
end
function Pillar.stop(p: BasePart) -- what is in the air still fades by itself
	for _, item in p:GetChildren() do
		if item:IsA("Beam") or item:IsA("ParticleEmitter") then item.Enabled = false end
	end
end
return Pillar
