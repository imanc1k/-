-- The ultimate of the lightning hero on the screen: he raises his hand, a bolt strikes, and in the middle of it time stands still. It hangs in the sky like a tree of light; he runs down it, past everybody,
-- touches each of them and stops with his back to them. Silence. One flash, black figures. Only then the thunder comes: they fall to ash, their shadows stay burnt into the floor.
-- Whom it catches is decided by HeroStorm after the same times (Moves.THUNDER). The storm is built only for the hero and those he has caught; everybody else sees the bolt itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Sky = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("SkyFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE, PALE, GOLD = Color3.new(1, 1, 1), rgb(255, 240, 200), rgb(255, 190, 70)
local HOT = colors(WHITE, PALE, GOLD)
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local S = Moves.THUNDER
local LIGHT = { Ambient = rgb(84, 88, 108), OutdoorAmbient = rgb(100, 104, 128), Brightness = 1.4, ClockTime = 19.5 }
local FROZEN = { Material = Enum.Material.Neon, Color = rgb(255, 232, 178), TextureID = "" }
local LIMBS = { "BoltLimbA", "BoltLimbB", "BoltLimbC" }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- The storm all round -----------------------------------------------------------------------------------------------------------------------
local FAR, WALLS, TOP, LOW = 170, 12, 86, 12
local NIGHT = rgb(15, 17, 26)
local function storm(ground: Vector3, look: Vector3): any
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "StormField", workspace
	Later:AddItem(folder, S.rest)
	local face = CFrame.lookAlong(ground, look)
	local fading: { any }, pictures = {}, {} -- what comes and goes: { instance, property, where it ends }
	local function ring(far: number, clear: number, picture: boolean)
		local own = 2 * far * math.tan(math.pi / WALLS)
		local wide, thick = if picture then own + 2 else own, if picture then 0.4 else 0.05 -- see-through walls must not lie over each other
		for i = 1, WALLS do
			local wall = Sky.plate(V(wide, TOP + LOW, thick), face * A(0, (i - 0.5) / WALLS * TAU, 0) * C(0, (TOP - LOW) / 2, -far), NIGHT, folder)
			if not picture then
				table.insert(fading, { Sky.veil(wall, Enum.NormalId.Back, NIGHT, clear), "BackgroundTransparency", clear })
				continue
			end
			table.insert(fading, { wall, "Transparency", clear })
			local gui = Sky.screen(wall, Enum.NormalId.Back, 320, 320)
			local image = Sky.image(gui, ID.StormFar, 1, WHITE, 0, 1)
			Sky.slice(image, 3 - i % 4, own, 2)
			table.insert(fading, { Sky.fade(gui, NIGHT, 0.4), "BackgroundTransparency", 0 })
			table.insert(fading, { image, "ImageTransparency", 0 })
			table.insert(pictures, image)
		end
	end
	ring(FAR, 0, true)
	local near = if FX.quality < 0.6 then 100 else 92
	ring(near, 0.62, false) -- haze: what stands on the arena sinks into it
	local lid = Sky.plate(V(2 * FAR + 60, 0.4, 2 * FAR + 60), C(ground + up(TOP)), NIGHT, folder)
	table.insert(fading, { lid, "Transparency", 0 })
	local shade = Instance.new("Frame")
	shade.Size, shade.BorderSizePixel, shade.BackgroundColor3 = UDim2.fromScale(1, 1), 0, NIGHT
	shade.Parent = Sky.screen(lid, Enum.NormalId.Bottom, 64, 64)
	table.insert(fading, { shade, "BackgroundTransparency", 0 })
	local belly = Sky.plate(V(near * 2.5, 0.2, near * 2.5), C(ground + up(TOP - 1)), NIGHT, folder) -- dark at the rim before the haze begins, so no corner of the ring stands against it
	belly.Transparency = 1
	local gui = Sky.screen(belly, Enum.NormalId.Bottom, 768, 768)
	for i = 1, 2 do -- the belly of the cloud
		local image = Sky.image(gui, ID.Deck, if i == 1 then 1 else 1.6, if i == 1 then rgb(74, 80, 104) else rgb(46, 50, 70), 0, i)
		table.insert(fading, { image, "ImageTransparency", if i == 1 then 0.1 else 0.45 })
	end
	table.insert(fading, { Sky.image(gui, ID.SeaRim, 1, NIGHT, 0, 5), "ImageTransparency", 0 })
	local bed = Sky.plate(V(320, 0.1, 320), C(ground + up(0.05)), rgb(17, 18, 25), folder, Enum.Material.SmoothPlastic) -- a wet black floor
	bed.Reflectance = 0.16
	table.insert(fading, { bed, "Transparency", 0 })
	for _, f in fading do f[1][f[2]] = 1 end
	local world = { folder = folder, bed = bed }
	function world.show(on: boolean, time: number) for _, f in fading do Kit.tween(f[1], time, { [f[2]] = if on then f[3] else 1 }) end end
	function world.tint(color: Color3) for _, image in pictures do image.ImageColor3 = color end end
	return world
end

-- The bolt that stands still -------------------------------------------------------------------------------------------------------------------
local function tree(f: any): any
	local face = f.face :: CFrame
	local list = {}
	local weak = FX.quality < 0.6
	local function piece(a: Vector3, b: Vector3, thick: number, born: number, n: number)
		local part = Kit.mesh(LIMBS[n % 3 + 1], HIDDEN, 0.1, S.boom, FROZEN)
		local way = b - a
		local turn = CFrame.lookAlong((a + b) / 2, way, if math.abs(way.Unit.Y) > 0.95 then Vector3.xAxis else up(1)) * A(0, 0, n * 2.1)
		table.insert(list, { part = part, cf = turn, size = V(thick, thick, way.Magnitude), born = born })
	end
	local nodes = Moves.TRUNK
	local COUNT = #nodes
	local START = S.freeze - 0.16
	for i = 1, COUNT - 1 do
		local a, b = face * nodes[i], face * nodes[i + 1]
		piece(a, b, 17, START + 0.13 * i / COUNT, i)
		if i == 1 then piece(a, a + V(rng:NextNumber(-3, 3), 24, rng:NextNumber(-3, 3)), 17, START, 5) end
		-- branches: each thinner than the last, they point down and outwards
		for hand = -1, 1, 2 do
			if weak and (i + hand) % 4 ~= 0 or i == COUNT - 1 then continue end
			local from, thick = a, 11
			local out = (f.side * hand * rng:NextNumber(0.8, 1.5) - f.look * rng:NextNumber(-0.7, 0.6) - up(rng:NextNumber(0.45, 0.95))).Unit
			for n = 1, if weak then 2 else 3 do
				local long = rng:NextNumber(9, 14) * (1.1 - 0.22 * n)
				local to = from + (out + V(rng:NextNumber(-0.45, 0.45), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.45, 0.45))) * long
				if to.Y < f.ground.Y + 3 then break end
				piece(from, to, thick, START + 0.13 * i / COUNT + 0.02 * n, i + n + hand + 2)
				from, thick = to, thick * 0.66
			end
		end
	end
	-- a soft light round the trunk
	local halo = {}
	for i = 1, COUNT - 1 do
		local spot = Kit.spot(C(face * nodes[i]:Lerp(nodes[i + 1], 0.5)), 0.2, S.boom)
		Kit.emitter(spot, { Texture = ID.Glow, Color = colors(GOLD), LightEmission = 1, LightInfluence = 0, Rate = 5, Lifetime = range(0.6), Speed = range(0), Size = seq(15), Transparency = seq(1, 0.88, 1), Brightness = 1, LockedToPart = true, ZOffset = -2 })
		halo[i] = spot
	end
	local t = {}
	function t.set(s: number)
		local hot = if s > S.flash then 1 - smooth(S.flash + 0.1, S.flash + 0.34, s) else 1 -- what is left of it goes out right after the light
		for _, x in list do
			local k = smooth(x.born, x.born + 0.045, s)
			if k <= 0 then continue end
			local wide = x.size.X * k * hot * (1 + 1.1 * math.exp(-math.max(s - x.born, 0) * 16) + (if s > S.flash then 0.2 else 0.02 * math.sin(s * 3 + x.size.Z)))
			Kit.put(x.part, x.cf, V(wide + 0.01, wide + 0.01, x.size.Z))
		end
	end
	function t.gone()
		for _, x in list do x.part:Destroy() end
		for _, h in halo do for _, e in h:GetChildren() do (e :: any).Enabled = false end end
	end
	return t
end

-- The film ------------------------------------------------------------------------------------------------------------------------------------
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
	tone.Name, tone.Parent = "ThunderTone", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	Kit.tween(tone, 0.6, { Saturation = -0.15, Contrast = 0.14, TintColor = rgb(236, 238, 255) })
	f.world = storm(ground, look)
	-- The storm comes in one dark blink: half there, the corners of its walls would be seen
	Kit.tween(tone, 0.14, { Brightness = -0.42 })
	task.delay(0.15, function()
		if not f.world.folder.Parent then return end
		f.world.show(true, 0.01)
		Sky.day(true, 0, LIGHT)
		Kit.tween(tone, 0.22, { Brightness = 0 })
	end)
	later(S.freeze, function() -- time stands still: the colours leave, only gold is left
		if FX.flashes then tone.Contrast, tone.Brightness = 0.5, 0.06 end
		f.world.tint(rgb(255, 244, 220))
		Kit.tween(tone, 0.5, { Saturation = -0.4, Contrast = 0.2, Brightness = 0 })
		later(S.freeze + 0.3, function() f.world.tint(rgb(190, 196, 214)) end)
	end)
	later(S.last + 0.1, function() Kit.tween(tone, 0.5, { Saturation = -0.75, Contrast = 0.26, Brightness = -0.03 }) end)
	later(S.flash, function() -- the light: the sky is bright, everybody in front of it is black. The screen itself never turns white
		f.world.tint(rgb(255, 250, 236))
		if FX.flashes then tone.Contrast, tone.Brightness, tone.Saturation = 0.55, 0.02, -1 end
		f.world.bed.Color = rgb(118, 114, 104)
		Kit.tween(f.world.bed, S.boom - S.flash, { Color = rgb(44, 43, 44) })
		Kit.tween(tone, S.boom - S.flash, { Saturation = -0.7, Contrast = 0.24, Brightness = -0.02 })
		task.delay(0.22, function() f.world.tint(rgb(150, 156, 176)) end)
	end)
	later(S.boom, function()
		f.world.bed.Color = rgb(128, 122, 110) -- the clouds light up again and again; in that light one sees what is left
		Kit.tween(f.world.bed, 1.2, { Color = rgb(74, 71, 70) })
		for i, wait in { 0, 0.16, 0.38, 0.9, 1.5 } do
			task.delay(wait, function()
				f.world.tint(rgb(255, 250, 236))
				task.delay(0.09, function() f.world.tint(rgb(176, 180, 198)) end)
				Kit.light(ground + up(16) + side * 6, rgb(255, 238, 206), 60, 5 - i * 0.6, 0.6)
			end)
		end
		Kit.tween(tone, 0.4, { Saturation = -0.05, Contrast = 0.12, Brightness = 0 })
	end)
	later(S.rest, function() f.world.folder:Destroy() end)
	later(S.rest - 0.55, function()
		Kit.tween(tone, 0.65, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 })
		f.world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
		f.world.show(false, 0.5)
		Sky.day(false, 0.5)
	end)
	local last = S.rest + 0.1
	local seen = f.hero() :: Vector3
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		local hero = f.hero() :: Vector3
		if s < S.rise + 0.08 then -- from below: his hand, the sky over it
			local k = smooth(0, S.rise, s)
			local round = smooth(0, S.gather + 0.35, s) -- from behind, sinking low, so that he stays in the picture
			local turn = 2.9 - 0.45 * round
			local eye = clear(hero + up(1), hero + (look * math.cos(turn) + side * math.sin(turn)) * (9.4 - 2.4 * k) * wide + up(2 - 3.9 * round))
			return CFrame.lookAt(eye, hero + up(1.6 + 1.6 * k)), 60 + 6 * k, 8
		elseif s < S.run + 0.12 then -- over their heads: the tree of light
			local k = smooth(S.rise + 0.08, S.run + 0.12, s)
			local eye = clear(ground + up(4), ground - look * (25 - 3 * k) * wide + side * (7 - 3 * k) + up(2.6))
			return CFrame.lookAt(eye, ground + look * 18 + up(29 + 2 * k)), 78, 40
		elseif s < S.touch + 0.02 then -- with him down the trunk
			local k = smooth(S.run + 0.12, S.touch, s)
			seen = seen:Lerp(hero, 0.6)
			local eye = hero - look * (10 - 1.5 * k) * wide + side * (7.5 - 11 * k) + up(3.2 - 3.4 * k)
			eye = V(eye.X, math.max(eye.Y, ground.Y + 1.4), eye.Z)
			return CFrame.lookAt(eye, hero - up(0.6 - 1.2 * k)) * A(0, 0, 0.14 * math.sin(k * 5)), 72, 11
		elseif s < S.last - 0.06 then -- low over the floor: a spark that goes from one to the next
			local k = smooth(S.touch, S.last, s)
			local eye = clear(ground + up(3), ground - look * (17 + 3 * k) * wide + side * (15 - 6 * k) + up(8 - 5 * k))
			return CFrame.lookAt(eye, ground:Lerp(stand, 0.25 * k) + up(3.2)), 62, 20
		elseif s < S.boom + 0.02 then -- his face; they are behind him, and the tree is behind them
			local k = smooth(S.last - 0.06, S.flash, s)
			local eye = clear(stand + up(4), stand + up(3) - look * (8.2 - 1.4 * k) * wide + side * (3.6 - 0.8 * k) - up(1.3))
			return CFrame.lookAt(eye, stand + up(4.4) + look * 5 - side * 1.2), 62, 8
		elseif s < S.boom + 1.05 then -- they fall apart
			local k = smooth(S.boom, S.boom + 1.05, s)
			local eye = clear(ground + up(3), ground + side * (15 - 2 * k) * wide + look * (5 - 3 * k) + up(2.6 + 2.4 * k))
			return CFrame.lookAt(eye, ground + look * 2.5 + up(3.2 - 1.4 * k)), 58, 18
		end
		local k = smooth(S.boom + 1.05, S.rest, s) -- shadows without people, and he goes
		local eye = clear(stand + up(4), stand - look * (6.5 + 2 * k) * wide + side * (6 - 3 * k) + up(11 - 1 * k))
		return CFrame.lookAt(eye, stand + look * 5.5), 62, 13
	end)
end

-- What everybody sees ----------------------------------------------------------------------------------------------------------------------------
local Thunder = {}
function Thunder.bind(Storm: any): ((any) -> (), (any, string, { Model }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function cast(c: any)
		local look, at, stand = c.data.look :: Vector3, c.data.at :: Vector3, c.data.stand :: Vector3
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = at, stand = stand, face = CFrame.lookAlong(at, look), born = os.clock(), prey = {}, watched = false } :: any
		shows[c.character] = f
		f.hero = function(): Vector3 return if c.root.Parent then c.root.Position else stand + up(3) end
		if c.own then watch(f) end
		local function later(s: number, what: () -> ()) task.delay(s, what) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		local start = Kit.ground(c.root.Position)
		local hand = Kit.limbs(c.character).right
		Storm.swell(c.character, 2, S.last)
		sound("ThunderRise", 1.2, 1)
		-- the charge comes to his hand from everywhere
		local flick = 0
		during(S.rise, function(t, dt)
			flick += dt
			if flick < 0.07 or not hand.Parent then return end
			flick = 0
			local palm = Kit.palm(hand)
			Storm.bolt(palm, palm + V(rng:NextNumber(-3, 3), rng:NextNumber(2, 6) * (0.6 + t), rng:NextNumber(-3, 3)), 0.12, { width = 2.4 })
			if rng:NextNumber() < 0.5 then Storm.bolt(start + around(rng:NextNumber(0, TAU), rng:NextNumber(4, 9), 0.2), start + up(0.3), 0.12, { width = 2.4 }) end
		end)
		if not f.watched then Storm.cloud(at + look * 26 + up(60), 40, S.boom) end
		-- he is gone upwards, and the bolt that answers does not finish
		later(S.rise, function()
			Storm.sky(start, 60, 8, 0.24)
			Kit.shake(start, 2, 0.25)
		end)
		later(S.freeze - 0.16, function()
			sound("ThunderFreeze", 1.7, 1)
			local t = tree(f)
			f.tree = t
			local foot = f.face * Moves.trunk(1)
			local clock = os.clock() - (S.freeze - 0.16)
			during(S.flash + 0.36 - S.freeze + 0.16, function() t.set(os.clock() - clock) end, t.gone)
			later(0.13, function()
				Kit.shake(at, 3.4, 0.3)
				Storm.burn(foot, 22, S.rest - S.freeze)
				-- what flies out of the floor stays in the air
				for i = 1, math.ceil(16 * FX.quality) do
					local p = foot + around(i * 2.4, rng:NextNumber(1.5, 9), rng:NextNumber(0.8, 7))
					local size = rng:NextNumber(0.3, 1.1)
					local rock = FX.rock(C(p) * A(i, i * 2, 0), V(size, size * 0.8, size * 0.9), rgb(48, 48, 56), S.boom + 1)
					local from = rock.CFrame
					local left = S.boom - S.freeze
					during(left + 0.5, function(k)
						local s = k * (left + 0.5)
						if s < left then rock.CFrame = from * A(s * 0.08, s * 0.05, 0) + up(s * 0.08) else rock.CFrame = from + up(-60 * (s - left) ^ 2 + 0.2) end
					end, function() rock:Destroy() end)
				end
				Kit.burst(Kit.spot(C(foot + up(4)), V(18, 9, 18), S.boom), math.ceil(70 * FX.quality), { Texture = ID.Glow, Color = HOT, LightEmission = 1, LightInfluence = 0, Brightness = 3, Lifetime = range(S.flash - S.freeze), Speed = range(0, 0.15), SpreadAngle = Vector2.new(180, 180), Size = seq(0.22, 0.2), Orientation = Enum.ParticleOrientation.FacingCamera })
				Kit.light(foot + up(9), PALE, 46, 6, S.flash - S.freeze)
			end)
		end)
		-- down the trunk: every step lights it up
		later(S.run, function()
			sound("ThunderRun", 1.3, 1)
			local step, last, ghost = 0, f.hero(), false
			during(S.touch - S.run, function(t, dt)
				step += dt
				if step < 0.075 then return end
				step = 0
				local now = f.hero()
				Storm.bolt(last, now, 0.4, { width = 5, bright = 3.4 })
				Kit.sparks(now - up(1), 9, 26, 0.45, 0.4, HOT)
				ghost = not ghost
				if ghost and FX.quality >= 0.6 then FX.afterimage(c.character, GOLD) end
				last = now
			end)
		end)
		later(S.last - 0.02, function()
			Storm.burn(stand, 8, S.rest - S.last)
			Kit.sparks(stand + up(0.4), 18, 30, 0.4, 0.4, HOT, { EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(70, 40) })
			Kit.shake(stand, 1.4, 0.2)
		end)
		later(S.boom - 0.02, function()
			sound("ThunderBoom", 2, 1)
			Kit.shake(at, 6.5, 1.2)
			later(0.5, function() Kit.shake(at, 2.4, 1.2) end)
			Storm.smoke(at + up(1), 22, 7, 60, 1.6, { SpreadAngle = Vector2.new(180, 8), EmissionDirection = Enum.NormalId.Front, Drag = 3.4 })
			for i = 1, 7 do Storm.bolt(at + up(0.4), at + around(i / 7 * TAU, 20, 0.4), 0.4, { width = 7 }) end
		end)
	end

	-- Those who are touched: the wire stays between them, their skin tears open with light; a black figure; ash.
	local function cue(c: any, _: string, list: { Model })
		local f = shows[c.character]
		if not f then return end
		local before = f.face * Moves.trunk(1) + up(3)
		for i, target in list do
			local root = Kit.rootOf(target)
			if not root then continue end
			table.insert(f.prey, root)
			if target == Players.LocalPlayer.Character then watch(f) end
			local touched = Moves.touches(i, #list)
			local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
			local from = before
			before = root.Position
			later(touched, function()
				if i % 2 == 1 or #list < 4 then Kit.sound(if f.watched then SoundService else root, "ThunderTouch", 0.5, 0.9 + 0.08 * i) end
				local w = Storm.wire(S.flash - touched + 0.1, { width = math.clamp((root.Position - from).Magnitude * 0.3, 3, 9), bright = 2.6 }) -- it hangs there, nothing moves any more
				w.set(from, root.Position)
				Kit.star(root.Position, 4, 0.14, colors(PALE))
				Kit.sparks(root.Position, 12, 26, 0.4, 0.4, HOT)
				local draw, holders = Storm.scars(target, if FX.quality < 0.6 then { 1, 2, 3 } else { 1, 2, 3, 4, 5 }, S.boom - touched + 0.2)
				during(S.boom - touched, function(t) draw(smooth(0, 0.2, t), 1.4 + 2 * t) end, function() for _, h in holders do h:Destroy() end end)
			end)
			local shade: Highlight? = nil
			local floor = Kit.ground(root.Position)
			later(S.flash, function() -- all bolts at once, without a sound
				Storm.bolt(floor + up(80) + around(i * 2, 8), root.Position, 0.42, { width = 17, bright = 3 })
				Storm.bolt(floor + up(70) + around(i * 3, 12), floor, 0.2, { width = 13, bright = 2 })
				Storm.burn(floor, 11, S.rest - S.flash)
				local h = Instance.new("Highlight")
				h.Name, h.DepthMode, h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = "StormShade", Enum.HighlightDepthMode.Occluded, rgb(6, 6, 9), rgb(255, 236, 190), 0, 0
				h.Adornee, h.Parent = target, workspace
				Later:AddItem(h, S.rest)
				shade = h
			end)
			later(S.flash + 0.06, function() -- his shadow is burnt into the floor, away from the light
				local way = (floor - f.face * Moves.trunk(1)) * FLAT
				way = if way.Magnitude > 1 then way.Unit else -f.look
				local LONG = 11
				local part = FX.anchor(CFrame.lookAlong(floor + way * (LONG * 0.46) + up(0.2 + 0.012 * (i % 5)), -way), V(6, 0.05, LONG), S.rest - S.flash + 0.6)
				local decal = Instance.new("Decal")
				decal.Face, decal.Texture, decal.Color3 = Enum.NormalId.Top, ID.Shade, WHITE
				decal.Parent = part
				task.delay(S.rest - S.flash - 0.2, Kit.tween, decal, 0.6, { Transparency = 1 })
			end)
			later(S.boom, function()
				for _ = 1, 16 do
					local humanoid = target:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health <= 0 then
						local n = 0
						for _, part in target:GetChildren() do -- from the head down they come apart
							if not part:IsA("BasePart") or part.Transparency >= 1 or n > 15 then continue end
							n += 1
							local high = math.clamp((root.Position.Y + 3 - part.Position.Y) / 6, 0, 1)
							task.delay(high * 0.42, function()
								if not part.Parent then return end
								local cf, size = part.CFrame, part.Size
								Kit.burst(Kit.spot(cf, size, 1.9), math.ceil(9 * FX.quality), { Texture = ID.Dust, Color = colors(rgb(40, 40, 46), rgb(14, 14, 18)), LightEmission = 0, LightInfluence = 0, Lifetime = range(0.7, 1.5), Speed = range(0.5, 4), SpreadAngle = Vector2.new(180, 180), Acceleration = up(-7) - f.look * 5, Rotation = range(0, 360), Size = seq(1.1, 1.7, 2.2), Transparency = seq(0.1, 0.4, 1) })
								Kit.burst(Kit.spot(cf, size, 1.9), math.ceil(7 * FX.quality), { Texture = ID.Glow, Color = colors(GOLD, rgb(150, 60, 20)), LightEmission = 1, LightInfluence = 0, Lifetime = range(0.6, 1.4), Speed = range(1, 5), SpreadAngle = Vector2.new(180, 180), Acceleration = up(3) - f.look * 6, Size = seq(0.17, 0.1, 0), Brightness = 3 })
								for k = 1, if FX.quality < 0.6 then 1 else 2 do -- pieces as black as coal
									local s = size * rng:NextNumber(0.28, 0.5)
									local rock = FX.rock(cf * C(rng:NextNumber(-0.4, 0.4) * size.X, rng:NextNumber(-0.4, 0.4) * size.Y, 0), s, rgb(22, 22, 26), 1.7)
									local at0, out = rock.CFrame, V(rng:NextNumber(-3, 3), rng:NextNumber(0, 3), rng:NextNumber(-3, 3)) - f.look * 3
									during(1.6, function(t)
										local q = t * 1.6
										local y = math.max(at0.Y + out.Y * q - 24 * q * q, floor.Y + s.Y * 0.4)
										rock.CFrame = C(at0.X + out.X * math.min(q, 0.7), y, at0.Z + out.Z * math.min(q, 0.7)) * at0.Rotation * A(q * 3 * (if y > floor.Y + s.Y * 0.4 + 0.01 then 1 else 0), k, 0)
										if t > 0.6 then rock.Size = s * (1.01 - (t - 0.6) / 0.4) end
									end, function() rock:Destroy() end)
								end
								(part :: any).LocalTransparencyModifier = 1
								for _, item in part:GetDescendants() do if item:IsA("Decal") then (item :: any).LocalTransparencyModifier = 1 end end
							end)
						end
						task.delay(0.44, function()
							for _, item in target:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = 1 end end
							if shade then (shade :: Highlight):Destroy() end
						end)
						return
					end
					task.wait(0.04)
				end
				if shade then (shade :: Highlight):Destroy() end -- an immortal one shakes it off
			end)
		end
	end
	return cast, cue
end

return Thunder
