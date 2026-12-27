-- The ultimate of the light hero on the screen: all light goes out. Behind his enemies a giant sun rises, and their long shadows run over the floor to his feet. One thin cut across the shadows, and it is
-- quiet. Then the shadows drift apart, and those they belonged to crumble into golden light.
-- Whom it catches is decided by HeroDawn after the same times (Moves.DUSK). Sun and dark are built only for the hero and those he has caught; everybody else sees the shadows and the cut.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Sky = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("SkyFX")
local FX, ID, up, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, GOLD = Color3.new(1, 1, 1), rgb(255, 238, 200), rgb(255, 184, 74)
local HOT = colors(WHITE, PALE, GOLD)
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local S = Moves.DUSK
local LIGHT = { Ambient = rgb(74, 66, 84), OutdoorAmbient = rgb(84, 74, 92), Brightness = 0.7, ClockTime = 19.5 }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- The dark, the horizon and the sun -----------------------------------------------------------------------------------------------------------
local FAR, WALLS, TOP, LOW = 176, 12, 140, 8
local SUN = 190 -- how wide the picture is, the disc has 0.6 of it
local function dusk(ground: Vector3, look: Vector3): any
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "DuskField", workspace
	Later:AddItem(folder, S.rest)
	local face = CFrame.lookAlong(ground, look)
	local fading: { any }, pictures = {}, {} -- what comes and goes: { instance, property, where it ends }
	local wide = 2 * FAR * math.tan(math.pi / WALLS) + 0.1
	for i = 1, WALLS do
		local wall = Sky.plate(V(wide, TOP + LOW, 0.4), face * A(0, (i - 0.5) / WALLS * TAU, 0) * C(0, (TOP - LOW) / 2, -FAR), rgb(10, 9, 16), folder)
		table.insert(fading, { wall, "Transparency", 0 })
		local image = Sky.image(Sky.screen(wall, Enum.NormalId.Back, 320, 320), ID.DawnFar, 1, WHITE, 0, 1)
		image.AnchorPoint, image.Position, image.Size = Vector2.zero, UDim2.fromScale(-(3 - i % 4), 0), UDim2.fromScale(4, 1)
		image.ImageColor3 = rgb(40, 38, 60)
		table.insert(fading, { image, "ImageTransparency", 0 })
		table.insert(pictures, image)
	end
	local lid = Sky.plate(V(2 * FAR + 60, 0.4, 2 * FAR + 60), C(ground + up(TOP)), rgb(12, 11, 20), folder)
	table.insert(fading, { lid, "Transparency", 0 })
	local bed = Sky.plate(V(352, 0.1, 352), C(ground + up(0.05)), rgb(14, 13, 20), folder, Enum.Material.SmoothPlastic)
	bed.Reflectance = 0.06
	table.insert(fading, { bed, "Transparency", 0 })
	-- the sun: a picture on a board, it comes up from behind the edge of the floor
	local board = Sky.plate(V(SUN, SUN, 0.2), HIDDEN, WHITE, folder)
	board.Transparency = 1
	local disc = Sky.image(Sky.screen(board, Enum.NormalId.Back, 1024, 1024), ID.DawnSun, 1, WHITE, 1, 1)
	-- its light on the floor: a path that comes towards the camera
	local path = FX.anchor(face * C(0, 0.12, -70), V(70, 0.05, 200), S.rest)
	path.Parent = folder
	local shine = Instance.new("Decal")
	shine.Face, shine.Texture, shine.Color3, shine.Transparency, shine.Parent = Enum.NormalId.Top, ID.Glow, rgb(255, 150, 66), 1, path
	for _, f in fading do f[1][f[2]] = 1 end
	local world = { folder = folder, bed = bed }
	function world.show(on: boolean, time: number)
		for _, f in fading do Kit.tween(f[1], time, { [f[2]] = if on then f[3] else 1 }) end
		if not on then
			Kit.tween(disc, time, { ImageTransparency = 1 })
			Kit.tween(shine, time, { Transparency = 1 })
		end
	end
	function world.sun(k: number, out: number) -- 0 under the floor, 1 high; out: how clear it is
		board.CFrame = face * C(0, -62 + 86 * k, 28 - FAR) -- before the corner where two walls meet
		disc.ImageTransparency = math.max(1 - k * 8, out)
		shine.Transparency = math.max(1 - 0.75 * k, out)
		bed.Color = rgb(14, 13, 20):Lerp(rgb(128, 84, 52), k)
		for _, image in pictures do image.ImageColor3 = rgb(40, 38, 60):Lerp(rgb(255, 214, 180), k) end
	end
	return world
end

-- The shadow of somebody: from his feet to beyond the line, its neck lies exactly where the cut goes ------------------------------------------------------
local function shadow(f: any, feet: Vector3, n: number): any
	local depth = (feet - f.stand):Dot(f.look) - S.line -- from the line to his feet
	local lateral = feet + -f.look * depth
	local HEAD = math.max(depth / 3, 3.4)
	local parts = {}
	for i, picture in { ID.DawnShadeA, ID.DawnShadeB } do
		local part = FX.anchor(HIDDEN, V(1, 0.05, 1), S.rest)
		local decal = Instance.new("Decal")
		decal.Face, decal.Texture, decal.Color3, decal.Transparency = Enum.NormalId.Top, picture, rgb(5, 4, 10), 1
		decal.Parent = part
		parts[i] = { part = part, decal = decal }
	end
	local high = 0.16 + 0.014 * (n % 6)
	local s = { line = lateral }
	function s.set(k: number, apart: number, clear: number) -- k: how long it is, apart: how far the head has gone
		local wide = 5.2 + 1.6 * k
		local body, head = math.max(depth * k, 0.2), HEAD * k + 0.05
		local neck = feet - f.look * body
		parts[1].part.Size, parts[1].part.CFrame = V(wide, 0.05, body), CFrame.lookAlong(neck + f.look * body / 2 + up(high), f.look) -- the top of a picture on a floor points to the back of the part
		local off = -f.look * (head / 2 + apart * 1.5) + f.side * apart * (if n % 2 == 0 then 1.7 else -1.7)
		parts[2].part.Size, parts[2].part.CFrame = V(wide, 0.05, head), CFrame.lookAlong(neck + off + up(high), f.look) * A(0, apart * (if n % 2 == 0 then 0.16 else -0.16), 0)
		for _, x in parts do x.decal.Transparency = clear end
	end
	return s
end

-- The film --------------------------------------------------------------------------------------------------------------------------------------------
local function watch(f: any)
	if f.watched or Scene.running() then return end
	f.watched = true
	local look, side, ground, stand = f.look :: Vector3, f.side :: Vector3, f.ground :: Vector3, f.stand :: Vector3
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
	tone.Name, tone.Parent = "DuskTone", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	Kit.tween(tone, 0.5, { Saturation = -0.3, Contrast = 0.16, TintColor = rgb(214, 214, 244) })
	local world = dusk(ground, look)
	f.world = world
	world.show(true, S.dark - 0.35)
	world.sun(0, 0)
	Sky.day(true, 0, LIGHT)
	local lamp = Kit.spot(C(stand + look * 5 + up(5) + side * 3), 0.2, S.rest) -- so that he himself can be seen all the time
	Kit.light(lamp, rgb(255, 206, 140), 17, 0.5, 1000)
	later(S.rise, function()
		Kit.tween(tone, 1.2, { Saturation = 0.06, Contrast = 0.12, TintColor = rgb(255, 238, 220) })
		during(S.long - S.rise, function(t) world.sun(1 - (1 - t) ^ 2.2, 0) end)
	end)
	later(S.cut, function() Kit.tween(tone, 0.08, { Saturation = -0.8, Contrast = 0.3 }) end) -- the colours are gone, too
	later(S.fall, function() Kit.tween(tone, 0.5, { Saturation = 0.12, Contrast = 0.1 }) end)
	later(S.rest, function() world.folder:Destroy() end)
	later(S.rest - 0.55, function()
		Kit.tween(tone, 0.65, { TintColor = WHITE, Saturation = 0, Contrast = 0 })
		world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
		world.show(false, 0.5)
		Sky.day(false, 0.5)
	end)
	local last = S.rest + 0.1
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		if s < S.rise + 0.05 then -- behind him: the light goes out
			local k = smooth(0, S.rise, s)
			local hero = f.hero() :: Vector3
			local eye = clear(hero + up(1), hero - look * (10 - 1.5 * k) * wide + side * (4.4 - 1.2 * k) + up(2.4 - 1.4 * k))
			return CFrame.lookAt(eye, hero + look * 12 + up(1.6 + 1.6 * k)), 64, 9
		elseif s < S.draw - 0.05 then -- the sun comes up behind them, their shadows run to him
			local k = smooth(S.rise, S.draw, s)
			local eye = clear(stand + up(4), stand - look * (8.5 + 1.5 * k) * wide + side * (3.4 - 0.6 * k) + up(3 + 2.2 * k))
			return CFrame.lookAt(eye, stand + look * 22 + up(7.4 - 1.2 * k)), 66 + 4 * k, 9
		elseif s < S.cut - 0.12 then -- his face, a hand on the hilt; the sun is on him
			local k = smooth(S.draw - 0.05, S.cut, s)
			local eye = clear(stand + up(4), stand + up(2.5) + look * (6.6 - 1.2 * k) * wide + side * (4 - 0.8 * k))
			return CFrame.lookAt(eye, stand + up(3 - 0.4 * k)), 52, 6
		elseif s < S.cut + 0.62 then -- from above: one line
			local k = smooth(S.cut - 0.12, S.cut + 0.62, s)
			local eye = clear(stand + up(4), stand + look * 5.5 + up((19 + 2.5 * k) * wide))
			return CFrame.lookAt(eye, stand + look * 5.4, look), 62, 18
		elseif s < S.fall + 1 then -- they still stand there against the light. Then they do not
			local k = smooth(S.cut + 0.62, S.fall + 1, s)
			local eye = clear(ground + up(4), ground - look * (17 - 3 * k) * wide + side * (3 - 5 * k) + up(2.2 + 0.8 * k))
			return CFrame.lookAt(eye, ground + look * 6 + up(5.4)), 62, 16
		end
		local k = smooth(S.fall + 1, S.rest, s) -- he gets up in front of an empty horizon
		local eye = clear(stand + up(4), stand - look * (8 + 3 * k) * wide - side * 3.6 + up(2.6 + 1.2 * k))
		return CFrame.lookAt(eye, stand + look * 12 + up(5.4)), 60, 9
	end)
end

-- What everybody sees ----------------------------------------------------------------------------------------------------------------------------------------
local Dusk = {}
function Dusk.bind(Dawn: any): ((any) -> (), (any, string, { any }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function cast(c: any)
		local look, at, stand = c.data.look :: Vector3, c.data.at :: Vector3, c.data.stand :: Vector3
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = at, stand = stand, born = os.clock(), watched = false, reach = 7 } :: any
		shows[c.character] = f
		f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else stand + up(3) end
		if c.own then watch(f) end
		local function later(s: number, what: () -> ()) task.delay(s, what) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		sound("ShadeDark", 1.3, 1)
		later(S.rise, function() sound("ShadeRise", 1.5, 1) end)
		Dawn.wings(c.character, 1, S.rise)
		local arm = Kit.limbs(c.character).right
		local old = arm.Name == "Right Arm"
		-- the light of the arena runs into his hand and becomes a sword
		later(0.25, function()
			for i = 1, math.ceil(12 * FX.quality) do
				task.wait(0.06)
				local palm = Kit.palm(arm)
				Dawn.ray(palm + Kit.around(i * 2.4, rng:NextNumber(7, 13), rng:NextNumber(0, 6)), palm, 0.35, if i % 3 == 0 then Dawn.GLASS[i % 7 + 1] else GOLD, 0.24, { grow = 0.2 })
			end
		end)
		later(S.long - 0.3, function()
			local sword = Kit.mesh("DawnSword", HIDDEN, 0.1, S.rest - S.long + 0.2, { TextureID = "", Color = rgb(255, 222, 156), Material = Enum.Material.Neon })
			local born = S.long - 0.3
			sound("DawnGlint", 0.8, 0.8)
			during(S.fall + 1.4 - born, function(t)
				local s = born + t * (S.fall + 1.4 - born)
				if not arm.Parent then return end
				local grow = smooth(born, S.draw, s) * (1 - smooth(S.fall + 0.9, S.fall + 1.35, s))
				local grip = arm.CFrame * C(0, if old then -0.95 else -0.1, 0) * A(-math.pi / 2, 0, 0) -- the blade goes on where the fist points
				local swing = math.exp(-math.abs(s - S.cut) * 9)
				Kit.put(sword, grip, V(5.4, 5.6 * grow + 0.01, 5.4) * (1 + 0.15 * swing))
			end, function() sword:Destroy() end)
		end)
		later(S.cut, function()
			local line = stand + look * S.line + up(0.3)
			local a, b = line - f.side * f.reach, line + f.side * f.reach
			sound("ShadeCut", 1.8, 1)
			Kit.shake(stand, 1.4, 0.12)
			local r = Dawn.beam(0.75, rgb(255, 214, 130), S.fall - S.cut + 0.5, { bright = 3 })
			during(S.fall - S.cut + 0.45, function(t)
				local s = t * (S.fall - S.cut + 0.45)
				r.set(a, a:Lerp(b, math.min(s / 0.07, 1)), (1 + 2.4 * math.exp(-s * 18)) * (1 - smooth(0.75, 1, t)))
			end)
			local _, decal = Dawn.seam(a, b, 1.3, S.rest - S.cut, GOLD, 1.8, 0.27)
			later(S.fall - S.cut + 0.8, function() Kit.tween(decal, 0.7, { Transparency = 1 }) end)
			Dawn.spark(stand + look * S.line + f.side * 3 + up(0.5), 9, 30)
		end)
		later(S.fall, function()
			sound("ShadeFall", 1.8, 1)
			Kit.shake(at, 2.6, 0.7)
		end)
	end

	local function cue(c: any, _: string, list: { any })
		local f = shows[c.character]
		if not f then return end
		for _, one in list do f.reach = math.max(f.reach, math.abs((one[2] - f.stand):Dot(f.side)) + 5) end
		for i, one in list do
			local target, place = one[1] :: Model, one[2] :: Vector3
			local root = Kit.rootOf(target)
			if not root then continue end
			if target == Players.LocalPlayer.Character then watch(f) end
			local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
			local feet = Kit.ground(place)
			local shade = shadow(f, feet, i)
			local figure: Highlight? = nil
			later(S.rise, function() -- against the sun he is only a black shape with a golden edge
				local h = Instance.new("Highlight")
				h.Name, h.DepthMode, h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = "DuskShade", Enum.HighlightDepthMode.Occluded, rgb(8, 6, 12), rgb(255, 196, 110), 1, 1
				h.Adornee, h.Parent = target, workspace
				Later:AddItem(h, S.rest)
				figure = h
				Kit.tween(h, 0.9, { FillTransparency = 0.06, OutlineTransparency = 0 })
				local born = os.clock()
				during(S.fall + 1.1 - S.rise, function()
					local s = S.rise + os.clock() - born
					local grow = smooth(S.rise + 0.1, S.long, s) ^ 1.4
					local apart = smooth(S.cut + 0.35, S.fall + 0.4, s)
					shade.set(0.06 + 0.94 * grow, apart, math.max(1 - smooth(S.rise, S.rise + 0.4, s) * 0.96, smooth(S.fall + 0.1, S.fall + 1, s)))
				end)
			end)
			later(S.cut + 0.02, function() -- the cut goes through him as well
				local neck = root.Position + up(1.35)
				Dawn.ray(neck - f.side * 2.6, neck + f.side * 2.6, 0.34, PALE, 0.3, { grow = 0.04 })
			end)
			later(S.fall - 0.25, function() if figure then Kit.tween(figure, 0.25, { FillColor = rgb(255, 176, 74), FillTransparency = 0.25 }) end end)
			later(S.fall, function()
				for _ = 1, 16 do
					local humanoid = target:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health <= 0 then
						local n = 0
						for _, part in target:GetChildren() do -- from the head down he turns into light
							if not part:IsA("BasePart") or part.Transparency >= 1 or n > 15 then continue end
							n += 1
							local high = math.clamp((root.Position.Y + 3 - part.Position.Y) / 6, 0, 1)
							task.delay(high * 0.55, function()
								if not part.Parent then return end
								local cf, size = part.CFrame, part.Size
								Kit.burst(Kit.spot(cf, size, 2), math.ceil(8 * FX.quality), {
									Texture = ID.DawnChip, Color = colors(PALE, GOLD), LightEmission = 0.8, LightInfluence = 0, Brightness = 2.2, Lifetime = range(0.8, 1.7), Speed = range(0.4, 3), SpreadAngle = Vector2.new(180, 180),
									Acceleration = up(4) - f.look * 5, Rotation = range(0, 360), RotSpeed = range(-200, 200), Size = seq(0.55, 0.4, 0),
								})
								Kit.burst(Kit.spot(cf, size, 2), math.ceil(6 * FX.quality), { Texture = ID.Glow, Color = HOT, LightEmission = 1, LightInfluence = 0, Lifetime = range(0.7, 1.5), Speed = range(0.5, 4), SpreadAngle = Vector2.new(180, 180), Acceleration = up(5) - f.look * 6, Size = seq(0.26, 0.16, 0), Brightness = 2.4 })
								for _ = 1, if FX.quality < 0.6 then 1 else 2 do -- pieces of him, golden glass
									local chip = Kit.mesh("DawnChip", HIDDEN, 0.1, 1.5, { TextureID = "", Color = if rng:NextNumber() < 0.3 then Dawn.GLASS[rng:NextInteger(1, 7)] else rgb(255, 196, 96), Material = Enum.Material.Neon, Transparency = 0.08 })
									local from, out, turn = cf.Position, V(rng:NextNumber(-2, 2), rng:NextNumber(0.5, 3), rng:NextNumber(-2, 2)) - f.look * 2.4, rng:NextNumber(0, 6)
									local scale = math.max(size.X, size.Y) * rng:NextNumber(0.4, 0.75)
									during(1.35, function(t)
										local q = t * 1.35
										Kit.put(chip, C(from + out * q + up(1.6 * q * q)) * A(q * 2 + turn, q * 3, turn), scale * (1 - t ^ 1.6) + 0.01)
									end, function() chip:Destroy() end)
								end
								(part :: any).LocalTransparencyModifier = 1
								for _, item in part:GetDescendants() do if item:IsA("Decal") then (item :: any).LocalTransparencyModifier = 1 end end
							end)
						end
						task.delay(0.57, function()
							for _, item in target:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = 1 end end
							if figure then (figure :: Highlight):Destroy() end
						end)
						return
					end
					task.wait(0.04)
				end
				if figure then (figure :: Highlight):Destroy() end -- an immortal one only loses his shadow for a moment
			end)
		end
	end
	return cast, cue
end

return Dusk
