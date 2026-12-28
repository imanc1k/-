-- The tools to put a base together out of parts, and the colours it is being built in just now. Only the server builds (BaseShapes, BaseStyles).
-- Colours are numbers: 1 glow, 2 bright glow, 3 roofs, 4 dark, 5 stone, 6 light, 7 wood. What each of them is, says the style of the element (`use`).
local Kit = {}
local P: any = { -- the palette in use; always the same table, so everybody may keep it
	Color3.fromRGB(225, 145, 35), Color3.fromRGB(245, 180, 70), Color3.fromRGB(30, 98, 104),
	Color3.fromRGB(54, 58, 76), Color3.fromRGB(122, 126, 146), Color3.fromRGB(205, 205, 214), Color3.fromRGB(96, 68, 54),
	rough = Enum.Material.Slate, fine = Enum.Material.Marble, square = false,
}
Kit.normal = table.clone(P)
Kit.P = P
function Kit.use(style: { [any]: any }?)
	table.clear(P)
	for key, value in Kit.normal do P[key] = value end
	for key, value in style or {} do P[key] = value end
end

local V, C = Vector3.new, CFrame.new
Kit.DIAMOND = CFrame.Angles(math.rad(45), 0, math.rad(35.3)) -- a cube standing on its corner

function Kit.block(parent: Instance, origin: CFrame, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = origin * at
	p.Color = color
	p.Material = material or P.rough
	p.CanTouch = false -- the pads are watched by TycoonServer: no work for the engine
	p.CastShadow = size.X * size.Y * size.Z > 12 -- eight bases with small shadows are too much for a phone
	p.Parent = parent
	return p
end
local block = Kit.block
function Kit.drum(parent: Instance, origin: CFrame, height: number, width: number, at: Vector3, color: Color3, material: Enum.Material?): Part -- standing cylinder
	local p = block(parent, origin, V(height, width, width), C(at) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	if not (P.square and height > width * 1.5) then p.Shape = Enum.PartType.Cylinder end -- some elements have square columns
	return p
end
Kit.live = false -- while a fire is being drawn: its flames shine as well
function Kit.shine(p: Part, tone: number): Part -- real light. Few things may: what the eye has to find (sources, the fires at the gate, the lamps)
	p.Material = Enum.Material.Neon
	p.Color = P[tone]
	p.CastShadow = false
	p:SetAttribute("Tone", tone)
	return p
end
function Kit.glow(p: Part, tone: number): Part -- trimmings in the two bright colours of the element: painted, not shining
	Kit.shine(p, tone)
	if P.trim and tone == 1 and not Kit.live and not Kit.loud then -- edges of bronze: the bright colour stays for what matters
		p.Material, p.Color = Enum.Material.Metal, P.trim
		p:SetAttribute("Tone", nil)
		return p
	end
	if not Kit.live then p.Material = Enum.Material.SmoothPlastic end
	return p
end
function Kit.jewel(p: Part): Part -- the crystals: polished stone in the deep colour. As Neon they burn out to a flat yellow spot in the real game
	p.Material, p.Reflectance, p.CastShadow = Enum.Material.SmoothPlastic, 0.18, false
	p.Color = P[1]:Lerp(P[2], 0.35)
	p:SetAttribute("Tone", 2)
	return p
end
local FLAME = "rbxassetid://__FLAME__"
function Kit.flames(p: BasePart, size: number, rate: number?) -- a real fire on a part, in the two bright colours; far bases go without (TycoonClient)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Flames"
	e.Texture, e.FlipbookLayout, e.FlipbookMode = FLAME, Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Color = ColorSequence.new(P[2], P[1])
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.7), NumberSequenceKeypoint.new(0.4, size), NumberSequenceKeypoint.new(1, size * 0.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.6, 0.9), NumberRange.new(size * 0.7, size * 1.1), rate or 8
	e.EmissionDirection, e.SpreadAngle, e.LightEmission = Enum.NormalId.Top, Vector2.new(8, 8), 0.25 -- more burns out to a white spot in the real game
	e.Parent = p
end
function Kit.float(p: Part, spin: number, bob: number): Part -- turned by the clients
	p.CanCollide = false
	p:SetAttribute("Spin", spin)
	p:SetAttribute("Bob", bob)
	return p
end
function Kit.light(p: BasePart, range: number, strong: number?) -- many weak ones add up
	local l = Instance.new("PointLight")
	l.Range, l.Brightness = range, (strong or 0.6) * (P.dim or 1) -- white walls need less
	l.Color = p.Color
	l.Parent = p
end

-- The same with numbers for colours ------------------------------------------------------------------------------------
function Kit.put(m: Instance, o: CFrame, size: Vector3, at: CFrame, c: number, material: Enum.Material?): Part
	local p = block(m, o, size, at, P[c], material or (if c == 6 then P.fine else nil))
	return if c < 3 and not material then Kit.glow(p, c) else p -- with a material it has only the colour
end
local put = Kit.put
function Kit.rod(m: Instance, o: CFrame, height: number, width: number, at: Vector3, c: number, material: Enum.Material?): Part -- always round
	local p = put(m, o, V(height, width, width), C(at) * CFrame.Angles(0, 0, math.pi / 2), c, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Kit.ball(m: Instance, o: CFrame, width: number, at: Vector3, c: number, material: Enum.Material?): Part
	local p = put(m, o, Vector3.one * width, C(at), c, material)
	p.Shape = Enum.PartType.Ball
	return p
end
function Kit.around(p: Part, middle: Vector3, spin: number): Part -- circles round an upright line
	Kit.float(p, spin, 0):SetAttribute("Around", middle)
	return p
end
function Kit.horn(m: Instance, o: CFrame, a: Vector3, b: Vector3, c: Vector3, count: number, from: number, to: number, color: number, material: Enum.Material?) -- bent from a over b to c, thinner towards the end
	local function at(t: number): Vector3 return a:Lerp(b, t):Lerp(b:Lerp(c, t), t) end
	for i = 1, count do
		local p, q = at((i - 1) / count), at(i / count)
		local way = q - p
		local w = from + (to - from) * (i - 0.5) / count
		put(m, o, V(w, w, way.Magnitude + w * 0.35), CFrame.lookAt((p + q) / 2, q, if math.abs(way.Unit.Z) > 0.9 then Vector3.yAxis else Vector3.zAxis), color, material)
	end
end
function Kit.cone(m: Instance, o: CFrame, at: Vector3, height: number, from: number, to: number, count: number, color: number, round: boolean?, turn: number?, material: Enum.Material?) -- a tower of slices
	for i = 1, count do
		local w, y, h = from + (to - from) * (i - 1) / math.max(count - 1, 1), height * (i - 0.5) / count, height / count
		if round then
			Kit.rod(m, o, h, w, at + V(0, y, 0), color, material)
		else
			put(m, o, V(w, h, w), C(at + V(0, y, 0)) * CFrame.Angles(0, (turn or 0) * i, 0), color, material)
		end
	end
end
function Kit.gem(m: Instance, o: CFrame, size: number, at: CFrame, tone: number): Part -- the crystal of the element: a cube on its corner, a splinter or a ball
	local shape = P.gem
	if shape == "ball" then
		local p = put(m, o, Vector3.one * size * 1.15, at, tone)
		p.Shape = Enum.PartType.Ball
		return p
	end
	if shape == "splinter" then return put(m, o, V(size * 0.62, size * 1.9, size * 0.62), at * CFrame.Angles(0, math.pi / 4, 0), tone) end
	if shape == "cube" then return put(m, o, Vector3.one * size * 0.95, at * CFrame.Angles(0, math.pi / 4, 0), tone) end
	return put(m, o, Vector3.one * size, at * Kit.DIAMOND, tone)
end
function Kit.each(count: number, act: (CFrame, number) -> ()) -- `count` directions round the middle
	for i = 1, count do act(CFrame.Angles(0, i * 2 * math.pi / count, 0), i) end
end

return Kit
