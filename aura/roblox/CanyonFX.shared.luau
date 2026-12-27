-- The ultimate of the earth hero on the screen: he stamps, a crack runs away from him, he tears the ground apart with both arms. Everybody in front of him falls into a canyon, one still hangs on its edge;
-- then he claps his hands and the walls meet. Whom it catches is decided by HeroStone after the same times (Moves.CANYON).
-- The hole is real: while it is open, the floor of the place is hidden on this screen (only there) and plates with a gap lie in its place. On the server nothing changes, so nobody else can fall in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later")
local FX, ID, up, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, AMBER = Color3.new(1, 1, 1), rgb(255, 168, 76)
local SAND = colors(rgb(176, 154, 128), rgb(112, 96, 80))
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local STONE = { Material = Enum.Material.Rock }
local S = Moves.CANYON
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- How far the ground is open at a moment: 0 shut, 1 wide.
local function opened(s: number): number
	if s < S.open then return 0.05 * smooth(S.crack - 0.1, S.crack + 0.1, s) end
	if s < S.clench then
		local k = math.clamp((s - S.open) / (S.wide - S.open), 0, 1)
		return 0.05 + 0.95 * (1 - (1 - k) ^ 2.6) + 0.012 * math.sin(s * 31) * (1 - k)
	end
	local k = math.clamp((s - S.clench) / (S.shut - S.clench), 0, 1)
	return 1 - 0.1 * smooth(0, 0.3, k) - 0.9 * k ^ 3
end

-- The hole in the floor ---------------------------------------------------------------------------------------------------------------------
local cut: BasePart? = nil -- the floor that is hidden right now
local rugs: { BasePart } = {} -- thin discs and roads that lay on it, hidden with it
local ROOM, REACH = 80, 125 -- half of the square that is taken out of the floor; how far the moving plates go under what is left of it
local function thin(part: BasePart): boolean -- a disc or a road of the tycoon that only lies on the real floor
	local f, s = part.CFrame, part.Size
	return part.Parent ~= nil and (part.Parent.Name == "Tycoon" or part.Parent.Name == "BossCave" or part:FindFirstAncestor("Island") ~= nil) and math.abs(f.RightVector.Y) * s.X + math.abs(f.UpVector.Y) * s.Y + math.abs(f.LookVector.Y) * s.Z < 0.3
end
local function fits(ground: Vector3, look: Vector3, length: number): BasePart? -- one great flat part, and the same height all the way
	if cut then return nil end
	local params = RaycastParams.new()
	local skip = Kit.people() :: { Instance }
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, skip
	local found: BasePart? = nil
	for _, far in { 1, S.start + length / 2, S.start + length } do
		local hit = workspace:Raycast(ground + look * far + up(4), V(0, -12, 0), params)
		for _ = 1, 6 do
			if not hit or not (thin(hit.Instance) or hit.Instance.Transparency > 0.95) then break end
			table.insert(skip, hit.Instance)
			params.FilterDescendantsInstances = skip
			hit = workspace:Raycast(ground + look * far + up(4), V(0, -12, 0), params)
		end
		local part = if hit then hit.Instance else nil
		if not hit or not part or not part:IsA("Part") or math.abs(hit.Position.Y - ground.Y) > 0.4 or found and part ~= found then return nil end
		found = part
	end
	local base = found :: BasePart
	if base.CFrame.UpVector.Y < 0.999 or math.min(base.Size.X, base.Size.Z) < 60 or base.Transparency > 0.1 then return nil end
	table.clear(rugs)
	local marks = {} -- places in the gap and under its edges: what lies on none of them may stay
	for z = S.start - 4, S.start + length + 4, 2 do
		for x = -14, 14, 4 do table.insert(marks, ground + look * z + look:Cross(up(1)) * x) end
	end
	local homes = { workspace:FindFirstChild("Tycoon"), workspace:FindFirstChild("BossCave") }
	local island = workspace:FindFirstChild("Island")
	for _, land in if island then island:GetChildren() else {} do table.insert(homes, land) end
	for _, home in homes do -- also those that lie beside the rays, or they would hang over the gap
		for _, item in home:GetChildren() do
			if item:IsA("BasePart") and math.abs(item.Position.Y - ground.Y) < 0.5 and item.Transparency < 1 and thin(item) then
				local half, round = item.Size / 2, item:IsA("Part") and item.Shape == Enum.PartType.Cylinder
				for _, mark in marks do
					local off = item.CFrame:PointToObjectSpace(V(mark.X, item.Position.Y, mark.Z))
					if math.abs(off.X) > half.X + 0.1 or (if round then V(0, off.Y, off.Z).Magnitude > half.Y else math.abs(off.Y) > half.Y + 0.1 or math.abs(off.Z) > half.Z) then continue end
					table.insert(rugs, item)
					break
				end
			end
		end
	end
	return base
end
local function skin(base: BasePart, veil: number) -- the part and the pictures on it
	base.LocalTransparencyModifier = veil
	for _, item in base:GetChildren() do if item:IsA("Decal") then (item :: any).LocalTransparencyModifier = veil end end
end
local function piece(base: BasePart, size: Vector3, cf: CFrame, folder: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "GroundPiece"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Reflectance = base.Material, base.Color, base.Reflectance
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Size, part.CFrame = size, cf
	for _, item in base:GetChildren() do if item:IsA("Texture") then item:Clone().Parent = part end end
	part.Parent = folder
	return part
end
-- The sea of the island goes on under its ground, and only a little below it: without this the canyon would be full of blue water. Until it shuts there is sea round the ground only.
local function dry(base: BasePart, folder: Instance)
	local island = workspace:FindFirstChild("Island")
	local sea = island and island:FindFirstChild("Sea", true)
	if not sea or not sea:IsA("BasePart") or sea.Transparency > 0.5 then return end -- not to be seen from the island of the trial
	table.insert(rugs, sea)
	local w, d, from = sea.Size.X / 2, sea.Size.Z / 2, base.Position - sea.Position
	local x0, x1, z0, z1 = from.X - base.Size.X / 2 + 1, from.X + base.Size.X / 2 - 1, from.Z - base.Size.Z / 2 + 1, from.Z + base.Size.Z / 2 - 1
	for _, r in { { -w, x0, -d, d }, { x1, w, -d, d }, { x0, x1, -d, z0 }, { x0, x1, z1, d } } do
		if r[2] - r[1] > 0.05 and r[4] - r[3] > 0.05 then piece(sea, V(r[2] - r[1], sea.Size.Y, r[4] - r[3]), C(sea.Position) * C((r[1] + r[2]) / 2, 0, (r[3] + r[4]) / 2), folder) end
	end
end
-- A great round floor, such as the arena, is laid again out of strips across the canyon; those beside the gap are cut in two and go apart with it.
type Strip = { part: BasePart, at: Vector3, hand: number, k: number, near: number, far: number }
local function lay(rug: BasePart, ground: Vector3, look: Vector3, side: Vector3, length: number, folder: Instance, strips: { Strip })
	local radius, off = rug.Size.Y / 2, (rug.Position - ground) * FLAT
	local z0, x0 = off:Dot(look), off:Dot(side)
	local count = if FX.quality < 0.6 then 14 else 24
	for i = 1, count do -- by equal angles, so that the edge is as round everywhere; wedges fill what is left between two lengths
		local a1, a2 = (i - 1) / count * math.pi, i / count * math.pi
		local from, to = z0 - radius * math.cos(a1), z0 - radius * math.cos(a2)
		local c1, c2 = radius * math.sin(a1), radius * math.sin(a2)
		local chord, more, wide = math.min(c1, c2), math.abs(c1 - c2), to - from
		local at = V(ground.X, rug.Position.Y, ground.Z) + look * ((from + to) / 2)
		local a, b, k = x0 - chord, x0 + chord, ((from + to) / 2 - S.start) / length
		local whole = k <= 0 or k >= 1
		for hand = -1, 1, 2 do
			if more > 0.02 then
				local wedge = Instance.new("WedgePart")
				wedge.Name = "GroundPiece"
				wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch, wedge.CastShadow = true, false, false, false, false
				wedge.Material, wedge.Color, wedge.Size = rug.Material, rug.Color, V(rug.Size.X, more, wide)
				local out, back = side * hand, look * (if c2 > c1 then 1 else -1) -- the right angle lies at the strip, where the disc is wider
				wedge.CFrame = CFrame.fromMatrix(at + side * (x0 + hand * (chord + more / 2)), out:Cross(back), out, back)
				wedge.Parent = folder
			end
			if whole and hand > 0 then break end
			local near, far = if whole then a else math.max(if hand > 0 then a else -b, 0), if whole then b else (if hand > 0 then b else -a)
			if far - near < 0.1 then continue end
			local part = piece(rug, V(far - near, rug.Size.X, wide + 0.02), CFrame.lookAlong(at + side * (if whole then (a + b) / 2 else hand * (near + far) / 2), look), folder)
			if not whole then table.insert(strips, { part = part, at = at, hand = hand, k = k, far = far, near = near }) end
		end
	end
end
-- Everything that moves apart. `real`: the floor is really open.
local function land(f: any): any
	local ground, look, side, length = f.ground :: Vector3, f.look :: Vector3, f.side :: Vector3, f.length :: number
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Canyon", workspace
	Later:AddItem(folder, S.rest + 1)
	local base = fits(ground, look, length)
	local weak = FX.quality < 0.6
	local N = if weak then 6 else 9
	local long = length / N
	local middle = ground + look * (S.start + length / 2)
	local strips: { Strip } = {}
	local w = { folder = folder, real = base ~= nil, segments = {} }
	if base then
		cut = base
		skin(base, 1)
		for _, rug in table.clone(rugs) do
			if rug:IsA("Part") and rug.Shape == Enum.PartType.Cylinder and rug.Size.Y > 30 and rug.Transparency < 0.1 then lay(rug, ground, look, side, length, folder, strips) end
		end
		dry(base, folder)
		for _, rug in rugs do skin(rug, 1) end
		-- what is left of the floor: four pieces round a square, they lie as the floor itself lies
		local half, own = base.Size / 2, base.CFrame:PointToObjectSpace(middle)
		local x0, x1, z0, z1 = math.max(own.X - ROOM, -half.X), math.min(own.X + ROOM, half.X), math.max(own.Z - ROOM, -half.Z), math.min(own.Z + ROOM, half.Z)
		for _, r in { { -half.X, x0, -half.Z, half.Z }, { x1, half.X, -half.Z, half.Z }, { x0, x1, -half.Z, z0 }, { x0, x1, z1, half.Z } } do
			if r[2] - r[1] < 0.05 or r[4] - r[3] < 0.05 then continue end
			local part = piece(base, V(r[2] - r[1], base.Size.Y, r[4] - r[3]), base.CFrame * C((r[1] + r[2]) / 2, 0, (r[3] + r[4]) / 2), folder)
			for _, t in part:GetChildren() do -- the pattern goes on where it was
				if t:IsA("Texture") then t.OffsetStudsU, t.OffsetStudsV = (t.OffsetStudsU + r[1] + half.X) % t.StudsPerTileU, (t.OffsetStudsV + r[3] + half.Z) % t.StudsPerTileV end
			end
		end
		local face = CFrame.lookAlong(ground, look)
		for _, z in { S.start - REACH / 2, S.start + length + REACH / 2 } do piece(base, V(REACH * 2, 2, REACH), face * C(0, -1.05, -z), folder) end
		-- the ends of the canyon and its bottom
		for i, z in { S.start - 0.6, S.start + length + 0.6 } do
			local at = ground + look * z
			local wall = Kit.mesh(if i == 1 then "CanyonA" else "CanyonB", HIDDEN, 1, S.rest, STONE)
			Kit.put(wall, CFrame.lookAlong(at - up(0.6) + look * (if i == 1 then -1.6 else 1.6), if i == 1 then look else -look), V(26, S.deep * 1.15, 7))
			wall.Parent = folder
		end
		local bed = Instance.new("Part")
		bed.Anchored, bed.CanCollide, bed.CanQuery, bed.CanTouch, bed.CastShadow = true, false, false, false, false
		bed.Material, bed.Color, bed.Size, bed.CFrame = Enum.Material.SmoothPlastic, rgb(4, 3, 3), V(40, 1, length + 12), CFrame.lookAlong(middle - up(S.deep + 3), look)
		bed.Parent = folder
	end
	for i = 1, N do
		for hand = -1, 1, 2 do
			local k = (i - 0.5) / N
			local g = { hand = hand, at = ground + look * (S.start + long * (i - 0.5)), wide = Moves.gape(k), high = rng:NextNumber(0.7, 1.35), size = V(long * rng:NextNumber(1.2, 1.42), rng:NextNumber(5.4, 7.4), 6), turn = rng:NextNumber(-0.12, 0.12), late = 0.16 * k } :: any
			if base then
				g.plate = piece(base, V(REACH, 0.3, long + 0.04), HIDDEN, folder) -- only a skin: below it the edge is rock
				g.wall = Kit.mesh(if (i + hand) % 2 == 0 then "CanyonA" else "CanyonB", HIDDEN, 1, S.rest, STONE)
				g.deep = S.deep * rng:NextNumber(1.08, 1.2)
				g.wall.Parent = folder
				g.back = Instance.new("Part") -- solid rock behind the wall: no sky between two pieces
				g.back.Anchored, g.back.CanCollide, g.back.CanQuery, g.back.CanTouch, g.back.CastShadow = true, false, false, false, false
				g.back.Material, g.back.Color, g.back.Size = Enum.Material.Rock, rgb(30, 24, 20), V(24, S.deep * 1.1, long + 0.04)
				g.back.Parent = folder
			end
			g.rim = Kit.mesh("RockSlab", HIDDEN, 1, S.rest, STONE)
			g.rim.Parent = folder
			table.insert(w.segments, g)
		end
	end
	local glow = Kit.spot(CFrame.lookAlong(middle - up(S.deep - 6), look), V(5, 1, length * 0.8), S.rest)
	glow.Parent = folder
	local lights = {}
	if base then -- far below there is still a little light
		lights[1] = Kit.emitter(glow, { Texture = ID.Glow, Color = colors(rgb(255, 150, 60), rgb(170, 70, 20)), LightEmission = 0.8, LightInfluence = 0, Brightness = 0.8, Rate = 16, Lifetime = range(0.9, 1.4), Speed = range(0.5, 2), Size = seq(9, 14), Transparency = seq(1, 0.82, 1) })
		lights[2] = Kit.emitter(glow, { Texture = ID.Glow, Color = colors(rgb(255, 200, 120)), LightEmission = 1, LightInfluence = 0, Brightness = 2, Rate = 22 * FX.quality, Lifetime = range(1.6, 2.6), Speed = range(5, 15), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Size = seq(0.1, 0.3, 0) })
	end
	function w.set(s: number)
		for _, t in strips do
			local x = Moves.gape(t.k) * opened(if s < S.clench then math.max(s - 0.16 * t.k, 0) else s)
			local near = math.max(t.near, x) -- the outer end stays: the arena keeps its round edge
			local wide = math.max(t.far - near, 0.05)
			t.part.Size = V(wide, t.part.Size.Y, t.part.Size.Z)
			t.part.CFrame = CFrame.lookAlong(t.at + side * t.hand * (near + wide / 2), look)
		end
		for _, g in w.segments do
			local o = opened(if s < S.clench then math.max(s - g.late, 0) else s)
			local x = g.wide * o
			local out = side * g.hand
			local edge = g.at + out * x
			if g.plate then
				g.plate.CFrame = CFrame.lookAlong(g.at + out * (x + REACH / 2) - up(0.2), look)
				Kit.put(g.wall, CFrame.lookAlong(edge + out * 1.7 - up(0.5), -out), V(long * 1.16, g.deep, 7.5))
				g.back.CFrame = CFrame.lookAlong(g.at + out * (x + 1.4 + 12) - up(S.deep * 0.55 + 0.36), look)
			end
			-- the edge breaks and stands up a little
			local tilt = 0.42 * smooth(0.06, 0.7, o) * g.high
			local rise = smooth(0.02, 0.2, o)
			local top = -out * math.cos(tilt) + up(math.sin(tilt)) -- points to the gap
			Kit.put(g.rim, Kit.upright(edge + out * 1.9 + top * 0.4 + up(-0.75 + 0.75 * rise), top, up(math.cos(tilt)) + out * math.sin(tilt)) * A(0, 0, g.turn), g.size)
		end
	end
	function w.close()
		if cut and cut == base then
			skin(cut :: BasePart, 0)
			for _, rug in rugs do skin(rug, 0) end
			cut = nil
		end
		for _, e in lights do e.Enabled = false end
		folder:Destroy()
	end
	return w
end

-- The film ------------------------------------------------------------------------------------------------------------------------------------
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local look, side, ground, length = f.look :: Vector3, f.side :: Vector3, f.ground :: Vector3, f.length :: number
	local wide = Scene.fit(1.1)
	local begin = os.clock() - f.born
	local function later(s: number, what: () -> ()) task.delay(math.max(s - begin, 0), what) end
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
	local function clear(at: Vector3, eye: Vector3): Vector3
		local wall = workspace:Raycast(at, eye - at, walls)
		return if wall then at + (eye - at).Unit * math.max(wall.Distance - 1.2, 3) else eye
	end
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "CanyonTone", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	Kit.tween(tone, 0.5, { Saturation = -0.3, Contrast = 0.12, TintColor = rgb(255, 238, 214) })
	later(S.wide + 0.3, function() tone.Brightness = 0.07 end) -- down there it is dark
	later(S.down - 0.05, function() tone.Brightness = 0 end)
	later(S.shut, function()
		if FX.flashes then tone.Brightness, tone.Contrast = 0.14, 0.45 end
		Kit.tween(tone, 0.7, { Brightness = 0, Contrast = 0.12 })
	end)
	later(S.rest - 0.6, function() Kit.tween(tone, 0.6, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 }) end)
	local mid, last = ground + look * (S.start + length * 0.45), S.rest + 0.1
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		local hero = f.hero() :: Vector3
		if s < S.crack + 0.2 then -- over his shoulder: the crack runs away from him
			local k = smooth(0, S.crack + 0.2, s)
			local eye = clear(hero + up(2), hero - look * (9.5 - 1.5 * k) * wide + side * (5.5 - 1.5 * k) + up(4.6 - 1.2 * k))
			return CFrame.lookAt(eye, hero + look * (9 + 9 * k) - up(1.5)), 62 + 6 * k, 9
		elseif s < S.wide + 0.3 then -- from the far end: it tears open between us and him
			local k = smooth(S.crack + 0.2, S.wide + 0.3, s)
			local eye = clear(mid + up(8), ground + look * (S.start + length * (0.86 + 0.1 * k)) + side * (10 - 7 * k) + up(17 + 7 * k))
			return CFrame.lookAt(eye, ground + look * (12 + 4 * k) - up(1 + 5 * k)), 66, 40
		elseif s < S.down - 0.05 then -- down there with them: the edge, and he above it
			local k = smooth(S.wide + 0.3, S.down, s)
			local prey = f.prey[1]
			local at = if prey and prey.Parent then prey.Position else mid - up(8 + 25 * k)
			if not f.world or not f.world.real then
				local eye = clear(mid + up(8), mid + look * 20 + side * 9 + up(14))
				return CFrame.lookAt(eye, at), 62, 16
			end
			local along = (at - ground):Dot(look)
			local line = ground + look * along
			local deep = math.min(at.Y - ground.Y, -2)
			local eye = V(line.X, ground.Y + deep - 6.5 + 2 * k, line.Z) + look * 12.5 - side * (1.6 * (if f.hand and f.hand < 0 then -1 else 1))
			local limit = ground + look * (S.start + length - 3)
			if (eye - ground):Dot(look) > (limit - ground):Dot(look) then eye = V(limit.X, eye.Y, limit.Z) end
			return CFrame.lookAt(eye, at + up(1.5)) * A(0, 0, 0.1 * math.sin(s * 1.7)), 74, 11
		elseif s < S.clench + 0.24 then -- his hands
			local k = smooth(S.down - 0.05, S.clench + 0.24, s)
			local eye = clear(hero + up(1), hero + look * (8.6 - 1.2 * k) * wide + side * (3.6 - 1.2 * k) - up(1.2))
			return CFrame.lookAt(eye, hero + up(1.4)), 60, 7
		elseif s < S.shut + 1.15 then -- along the canyon, from above: the walls meet
			local k = smooth(S.clench + 0.24, S.shut + 1.15, s)
			local eye = clear(mid + up(9), ground + look * (S.start + length + 7 - 5 * k) * 1 + side * (9 + 3 * k) + up(23 - 3 * k))
			return CFrame.lookAt(eye, ground + look * (15 - 3 * k) - up(3 - 5 * smooth(S.shut - 0.05, S.shut + 0.4, s))), 64, 26
		end
		local k = smooth(S.shut + 1.15, S.rest, s) -- he straightens up behind the scar
		local eye = clear(hero + up(1), hero + look * (13 - 2 * k) * wide + side * (7.5 - 4 * k) + up(2.2 + 0.6 * k))
		return CFrame.lookAt(eye, hero + up(0.9)), 58, 9
	end)
end

-- What everybody sees ----------------------------------------------------------------------------------------------------------------------------
local Canyon = {}
function Canyon.bind(Stone: any): ((any) -> (), (any, string, { Model }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function cast(c: any)
		local look, foot, length = c.data.look :: Vector3, c.data.foot :: Vector3, c.data.length :: number
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = foot, length = length, born = os.clock(), prey = {}, watched = false } :: any
		shows[c.character] = f
		local side = f.side :: Vector3
		local mid = foot + look * (S.start + length / 2)
		f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else foot + up(3) end
		if c.own then watch(f) end
		local function later(s: number, what: () -> ()) task.delay(s, what) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else mid, name, volume, speed) end
		-- the stamp
		sound("CanyonStamp", 1.5, 1)
		Stone.slam(foot + look * 1.6, 12, S.rest - 1)
		Kit.shake(foot, 2.6, 0.4)
		-- the crack runs, a little light in it
		local STEPS = math.ceil(length / 9)
		later(0.14, function() sound("CanyonCrack", 1.3, 1) end)
		for i = 1, STEPS do
			local when = 0.12 + (S.crack - 0.2) * (i / STEPS) ^ 1.2
			later(when, function()
				local at = foot + look * (S.start - 4 + (i - 0.5) * (length + 4) / STEPS)
				local long = (length + 4) / STEPS
				local line = Stone.strip(at, look, 9, long, ID.Riven, S.open + 0.32 - when, WHITE, 1, 0.14)
				local seam, light = Stone.strip(at, look, 9, long, ID.Seam, S.open + 0.32 - when, AMBER, 1.5, 0.17)
				light.Transparency = 0.35
				if i % 2 == 0 then line.CFrame *= A(0, math.pi, 0) seam.CFrame *= A(0, math.pi, 0) end
				Stone.lumps(at, 4, 0.6, 26, 0.8, { spread = 0.5 })
				Stone.sand(at + up(0.6), 4, 3, 11, 0.8)
				Kit.shake(at, 0.8, 0.12)
			end)
		end
		-- the ground goes apart
		later(S.crack - 0.05, function()
			local world = land(f)
			f.world = world
			local clock = os.clock() - (S.crack - 0.05)
			during(S.shut + 0.16 - S.crack + 0.05, function() world.set(os.clock() - clock) end, world.close)
		end)
		later(S.open - 0.02, function()
			sound("CanyonOpen", 1.6, 1)
			Kit.shake(mid, 4.2, 1)
			for i = 1, 6 do
				local at = foot + look * (S.start + (i - 0.5) / 6 * length)
				later(0.05 * i, function()
					Stone.sand(at + up(1), 7, 6, 26, 1.3, { SpreadAngle = Vector2.new(24, 24), EmissionDirection = Enum.NormalId.Top, box = V(4, 1, 4) })
					Stone.lumps(at, 8, 1.4, 46, 1.4, { spread = 0.45 })
				end)
			end
			if FX.quality < 0.6 then return end
			local time = S.clench - S.open
			for i = 1, 6 do -- sand and stones run over the edges
				local hand = i % 2 * 2 - 1
				local k = (i - 0.4) / 6
				local fall = Kit.spot(C(foot + look * (S.start + k * length) + side * hand * (Moves.gape(k) - 0.6)), V(3, 0.4, 3), time + 1.4)
				local e = Kit.emitter(fall, { Texture = ID.CloudB, Color = SAND, LightEmission = 0, LightInfluence = 0.2, Rate = 16, Lifetime = range(1, 1.5), Speed = range(0, 2), Acceleration = up(-30), Rotation = range(0, 360), Size = seq(2.4, 6.5), Transparency = seq(0.78, 0.86, 1) })
				task.delay(time, function() e.Enabled = false end)
			end
			for _ = 1, 10 do
				later(rng:NextNumber(0.3, time - 0.6), function()
					local k = rng:NextNumber(0.15, 0.9)
					local from = foot + look * (S.start + k * length) + side * (rng:NextInteger(0, 1) * 2 - 1) * Moves.gape(k) * 0.8
					local size, spin = rng:NextNumber(0.8, 2.2), rng:NextNumber(2, 6)
					local rock = Kit.mesh("RockLump", C(from), size, 2, STONE)
					during(1.5, function(t)
						local q = t * 1.5
						rock.CFrame = C(from - up(24 * q * q)) * A(q * spin, q * 2, q * spin * 0.6)
					end, function() rock:Destroy() end)
				end)
			end
		end)
		later(S.wide, function() sound("CanyonFall", 1.2, 1) end)
		later(S.clench, function() Kit.shake(mid, 2.2, S.shut - S.clench) end)
		later(S.shut - 0.6, function() sound("CanyonShut", 1.8, 1) end)
		-- the walls meet: everything that was in the gap comes out of it, and a scar of pressed stone stays
		later(S.shut - 0.03, function()
			Kit.shake(mid, 6, 0.9)
			local N = if FX.quality < 0.6 then 5 else 8
			for i = 1, N do
				local at = foot + look * (S.start + (i - 0.5) / N * length)
				local size = V(length / N * rng:NextNumber(1.1, 1.3), rng:NextNumber(6, 10) * (0.55 + 0.45 * math.sin(math.pi * i / (N + 1))), rng:NextNumber(7, 9))
				local part = Kit.mesh("RockRidge", HIDDEN, 1, S.rest - S.shut + 0.6, STONE)
				local cf = CFrame.lookAlong(at, side * (if i % 2 == 0 then 1 else -1))
				during(S.rest - S.shut + 0.3, function(t)
					local s = t * (S.rest - S.shut + 0.3)
					local k = 1 - (1 - math.min(s / 0.14, 1)) ^ 3
					local sink = smooth(S.rest - S.shut - 0.5, S.rest - S.shut + 0.25, s)
					Kit.put(part, cf * C(0, -size.Y * 0.62 * (1 - k + sink) - 0.15, 0), size)
				end, function() part:Destroy() end)
				if i % 2 == 1 or i == N then Stone.crater(at, 19, S.rest - S.shut + 0.3) end
				Stone.sand(at + up(1.5), 10, 7, 62, 1.5, { SpreadAngle = Vector2.new(9, 9), EmissionDirection = Enum.NormalId.Top, Drag = 3.4, box = V(3, 1, 3) })
				Stone.gust(at, 15, 1.3)
				Stone.lumps(at + up(1), 9, 1.1, 62, 1.6, { spread = 0.4 })
			end
			Kit.sparks(C(mid + up(1)) * CFrame.lookAlong(Vector3.zero, look), 40, 60, 0.6, 0.7, colors(rgb(255, 226, 170), AMBER), { box = V(1, 1, length), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30) })
		end)
		later(S.shut + 0.55, function()
			sound("CanyonRest", 1, 1)
			Kit.field(C(mid + up(9)), V(24, 8, length), 26 * FX.quality, S.rest - S.shut - 1, { Texture = ID.CloudC, Color = SAND, LightEmission = 0, LightInfluence = 0.3, Brightness = 1, Size = seq(3, 6), Transparency = seq(1, 0.82, 1), Speed = range(0.5, 2), Lifetime = range(1, 1.6), Rotation = range(0, 360) })
		end)
	end

	-- Those who fall. The one nearest to him clings to the edge first; nobody is left when it shuts.
	local function cue(c: any, _: string, list: { Model })
		local f = shows[c.character]
		if not f then return end
		for i, target in list do
			local root = Kit.rootOf(target)
			if not root then continue end
			table.insert(f.prey, root)
			if i == 1 then f.hand = (root.Position - f.ground):Dot(f.side) end
			if target == Players.LocalPlayer.Character then watch(f) end
			local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
			if i == 1 then
				later(S.open + 0.55, function() -- the edge crumbles under his hands
					for n = 0, 3 do task.delay(n * 0.24, function() if root.Parent then Stone.lumps(root.Position + up(2.6), 3, 0.4, 7, 0.9) end end) end
				end)
				later(S.slip, function() Stone.lumps(root.Position + up(2.4), 6, 0.8, 9, 1) end)
			end
			local tail = Kit.spot(root.CFrame, 1.5, S.shut + 0.5)
			local e = Kit.emitter(tail, { Texture = ID.Lines, Color = colors(rgb(226, 206, 178)), LightEmission = 0.2, LightInfluence = 0, Enabled = false, Rate = 26 * FX.quality, Lifetime = range(0.2, 0.35), Speed = range(14, 24), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(4, 4), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = seq(1.4, 0.8), Squash = seq(1.6), Transparency = seq(1, 0.6, 1) })
			during(S.shut - S.gather, function()
				if not root.Parent then return end
				tail.CFrame = C(root.Position)
				local s = os.clock() - f.born
				e.Enabled = s > (if i == 1 then S.slip + 0.2 else S.open + 0.6) and s < S.down
			end, function() e.Enabled = false end)
			later(S.clench + 0.3, function() -- the walls have him
				local function hide(clear: number)
					for _, item in target:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = clear end end
				end
				hide(1)
				task.delay(S.shut - S.clench + 0.3, function()
					local humanoid = target:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then hide(0) end -- an immortal one climbs out of the dust
				end)
			end)
		end
	end
	return cast, cue
end

return Canyon
