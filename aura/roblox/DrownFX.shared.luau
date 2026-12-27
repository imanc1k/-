-- The ultimate of the demon on the screen: his palm on the floor, all light is swallowed and the floor becomes black water. Silence. One hand takes an ankle. Then hundreds come up, seize everybody and lift
-- them, a giant palm rises under them, closes and goes down with them. The water closes, and it is still.
-- Whom it catches is decided by HeroFiend after the same times (Moves.DROWN). The dark room and the forest of arms are built only for the hero and those he has caught; everybody else sees the water and the hands.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Kit, Moves, Scene, Later, Sky = module("HeroKit"), module("CombatMoves"), module("UltScene"), module("Later"), module("SkyFX")
local FX, ID, up, around, smooth, rng, range, seq, colors = Kit.FX, Kit.ID, Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local FLAT, HIDDEN = Kit.FLAT, C(0, -500, 0)
local S = Moves.DROWN
local LIGHT = { Ambient = rgb(74, 62, 98), OutdoorAmbient = rgb(74, 62, 98), Brightness = 0.8, ClockTime = 19.5 }
local function during(time: number, step: (number, number) -> (), done: (() -> ())?) Kit.during(time, step, done or function() end) end

-- The dark room: black water to the horizon, a violet line of light over it, and rows of arms that rise out of it ------------------------------------------------------
local FAR, WALLS, TOP, LOW = 176, 12, 120, 8
local function abyss(ground: Vector3, look: Vector3): any
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "DrownField", workspace
	Later:AddItem(folder, S.rest)
	local face = CFrame.lookAlong(ground, look)
	local fading: { any } = {}
	local wide = 2 * FAR * math.tan(math.pi / WALLS) + 0.1
	for i = 1, WALLS do
		local wall = Sky.plate(V(wide, TOP + LOW, 0.4), face * A(0, (i - 0.5) / WALLS * TAU, 0) * C(0, (TOP - LOW) / 2, -FAR), rgb(6, 4, 11), folder)
		table.insert(fading, { wall, "Transparency", 0 })
		local image = Sky.image(Sky.screen(wall, Enum.NormalId.Back, 320, 320), ID.FiendFar, 1, WHITE, 0, 1)
		image.AnchorPoint, image.Position, image.Size = Vector2.zero, UDim2.fromScale(-(3 - i % 4), 0), UDim2.fromScale(4, 1)
		table.insert(fading, { image, "ImageTransparency", 0 })
	end
	local lid = Sky.plate(V(2 * FAR + 60, 0.4, 2 * FAR + 60), C(ground + up(TOP)), rgb(5, 4, 10), folder)
	table.insert(fading, { lid, "Transparency", 0 })
	local bed = Sky.plate(V(352, 0.1, 352), C(ground + up(0.05)), rgb(7, 5, 12), folder, Enum.Material.SmoothPlastic)
	bed.Reflectance = 0.08
	table.insert(fading, { bed, "Transparency", 0 })
	local water = Instance.new("Texture")
	water.Face, water.Texture, water.StudsPerTileU, water.StudsPerTileV, water.Color3, water.Parent = Enum.NormalId.Top, ID.FiendDeep, 44, 44, Color3.new(1.5, 1.5, 1.5), bed
	table.insert(fading, { water, "Transparency", 0.1 })
	for _, f in fading do f[1][f[2]] = 1 end
	-- the forest: rings of boards with many arms on each, they come up one ring after the other
	local rows = {}
	local RINGS = if FX.quality < 0.6 then { { 34, 12, 8 }, { 74, 24, 8 } } else { { 30, 11, 9 }, { 46, 15, 10 }, { 78, 26, 10 } }
	for n, ring in RINGS do
		local r, high, many = ring[1], ring[2], ring[3]
		local w = 2 * r * math.tan(math.pi / many) * 1.12
		for i = 1, many do
			local a = (i + n * 0.4) / many * TAU
			local board = FX.anchor(HIDDEN, V(w, high, 0.1), S.rest)
			board.Parent = folder
			for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local d = Instance.new("Texture")
				d.Face, d.Texture, d.StudsPerTileU, d.StudsPerTileV, d.OffsetStudsU, d.Color3, d.Parent = side, ID.FiendWood, w, high, 0, WHITE, board
			end
			table.insert(rows, { part = board, cf = face * A(0, a, 0) * C(0, 0, -r), high = high * rng:NextNumber(0.85, 1.15), late = n * 0.16 + rng:NextNumber(0, 0.25), turn = rng:NextNumber(0, 6), front = math.cos(a) < -0.55 and r < 60 })
		end
	end
	local world = { folder = folder, bed = bed, water = water }
	function world.show(on: boolean, time: number) for _, f in fading do Kit.tween(f[1], time, { [f[2]] = if on then f[3] else 1 }) end end
	function world.forest(s: number) -- up with the swarm, down with the great hand
		for _, row in rows do
			local k = smooth(S.swarm + row.late, S.swarm + row.late + 0.7, s) * (1 - smooth(S.shut + 0.2 + row.late, S.down + 0.1, s))
			if row.front then k *= 0.25 end -- not between the camera and what happens
			local sway = 0.06 * math.sin(s * 3.1 + row.turn)
			row.part.CFrame = if k < 0.01 then HIDDEN else row.cf * C(0, row.high * (k - 0.5), 0) * A(sway, 0, sway * 0.6)
		end
		water.OffsetStudsU, water.OffsetStudsV = s * 1.6, s * 0.9
	end
	return world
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
	tone.Name, tone.Parent = "DrownTone", Lighting
	Later:AddItem(tone, S.rest + 1.5)
	Kit.tween(tone, 0.5, { Saturation = -0.35, Contrast = 0.14, TintColor = rgb(218, 208, 240) })
	local world = abyss(ground, look)
	world.show(true, S.dark - 0.4)
	Sky.day(true, 0, LIGHT)
	local lamp = Kit.spot(C(stand + look * 5 + up(6) + side * 3), 0.2, S.rest) -- so that he himself can be seen all the time
	Kit.light(lamp, rgb(206, 178, 255), 24, 1.5, 1000)
	local behind = Kit.spot(C(stand - look * 6 + up(7) - side * 3), 0.2, S.rest)
	Kit.light(behind, rgb(214, 190, 255), 22, 1.3, 1000)
	local over = Kit.spot(C(ground + up(13) - look * 9), 0.2, S.rest) -- and those in the hands
	Kit.light(over, rgb(200, 170, 255), 40, 1.1, 1000)
	during(S.rest - begin, function() world.forest(os.clock() - f.born) end)
	later(S.swarm, function() Kit.tween(tone, 0.4, { Saturation = 0.1, Contrast = 0.18, TintColor = rgb(232, 220, 255) }) end)
	later(S.down, function() Kit.tween(tone, 0.4, { Saturation = -0.4, Contrast = 0.06, Brightness = 0.07, TintColor = rgb(232, 226, 244) }) end)
	later(S.rest, function() world.folder:Destroy() end)
	later(S.rest - 0.55, function()
		Kit.tween(tone, 0.65, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 })
		world.folder:SetAttribute("Leaving", true) -- HillClient brings the island back
		world.show(false, 0.5)
		Sky.day(false, 0.5)
	end)
	local last = S.rest + 0.1
	Scene.play(function(age): (CFrame?, number?, number?)
		local s = begin + age
		if s > last then return nil, nil, nil end
		local ankle = f.ankle or ground
		if s < S.touch - 0.35 then -- low before him: his palm on the floor, the dark runs away from it
			local k = smooth(0, S.touch - 0.35, s)
			local eye = clear(stand + up(3), stand + look * (11 - 1.6 * k) * wide + side * (5.6 - 1.4 * k) + up(1.7 + 1.5 * k))
			return CFrame.lookAt(eye, stand + up(2 + 0.4 * k)), 58, 7
		elseif s < S.swarm - 0.05 then -- silence. One hand comes out of the water
			local k = smooth(S.touch - 0.35, S.swarm, s)
			local eye = clear(ankle + up(3), ankle - look * (7 - 1.4 * k) * wide + side * (4.6 - 1 * k) + up(1.5 + 0.3 * k))
			return CFrame.lookAt(eye, ankle + side * 0.5 + up(1)), 46, 4
		elseif s < S.palm + 0.1 then -- from behind him: hundreds of them, and everybody goes up
			local k = smooth(S.swarm - 0.05, S.palm + 0.1, s)
			local eye = clear(ground + up(6), ground - look * (13.5 + 1.5 * k) * wide + side * (6 - 5 * k) + up((3 + 3 * k) * wide)) -- he kneels behind the camera
			return CFrame.lookAt(eye, ground + up(3.6 + 4.6 * k)), 64, 12
		elseif s < S.down + 0.1 then -- the great hand, from below and then from further away
			local k = smooth(S.palm + 0.1, S.down + 0.1, s)
			local eye = clear(ground + up(6), ground - look * (17 + 1.5 * k) * wide - side * (9 - 3 * k) + up((4 + 4 * k) * wide))
			return CFrame.lookAt(eye, ground + up(9.6 - 6.4 * smooth(S.shut + 0.2, S.down, s))), 66, 12
		end
		local k = smooth(S.down + 0.1, S.rest, s) -- the water is still, he stands alone
		local eye = clear(stand + up(4), stand - look * (9 + 2.4 * k) * wide + side * (4 - 1.4 * k) + up(2.8 + 1.4 * k))
		return CFrame.lookAt(eye, stand + look * 11 + up(3)), 60, 9
	end)
end

-- What everybody sees ----------------------------------------------------------------------------------------------------------------------------------------
local Drown = {}
function Drown.bind(Fiend: any): ((any) -> (), (any, string, { any }) -> ())
	local shows: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function ripple(at: Vector3, size: number, life: number) -- something came through the water
		Kit.floor(at, ID.FiendWater, size * 0.3, size, 0.35, life, WHITE, { bright = 1.6, high = 0.13 + rng:NextNumber(0, 0.03), close = 0.3 })
		Fiend.ash(at + up(0.3), 5, 0.45, 9, 0.6, { up = -20 })
	end
	local function cast(c: any)
		local look, at, stand = c.data.look :: Vector3, c.data.at :: Vector3, c.data.stand :: Vector3
		local f = { c = c, look = look, side = look:Cross(up(1)), ground = at, stand = stand, born = os.clock(), watched = false, arms = 0 } :: any
		shows[c.character] = f
		if c.own then watch(f) end
		local function later(s: number, what: () -> ()) task.delay(s, what) end
		local function sound(name: string, volume: number, speed: number) Kit.sound(if f.watched then SoundService else at, name, volume, speed) end
		sound("DrownHush", 1.4, 1)
		Fiend.open(c.character, 0.3, S.swarm)
		Fiend.stow(c.character, 0.55) -- the camera flies past his back; then they grow out of him before its eyes
		-- the water spreads from his palm
		later(0.3, function()
			Kit.floor(stand + look * 1.4, ID.FiendWater, 2, 26, 0.8, S.touch, WHITE, { bright = 1.5, high = 0.16 })
			Kit.floor(at, ID.FiendWater, 4, c.p.radius * 2.3, 1, S.still - 0.3, WHITE, { bright = 1.4, high = 0.14, close = 0.5 })
			Kit.shake(stand, 1.2, 0.4)
		end)
		later(S.touch - 0.1, function() sound("DrownTouch", 1.5, 1) end)
		later(S.swarm, function()
			sound("DrownSwarm", 1.8, 1)
			Kit.shake(at, 2.4, 1.2)
			Fiend.open(c.character, 0.15, S.shut - S.swarm) -- not before the camera
		end)
		later(S.palm - 0.15, function() sound("DrownPull", 1.9, 1) end)
		later(S.shut, function() Kit.shake(at, 3.2, 0.5) end)
		later(S.down + 0.35, function() sound("DrownStill", 1.2, 1) end)
		-- arms that seize nobody: they come up everywhere round them
		later(S.swarm, function()
			for i = 1, math.ceil(16 * FX.quality) do
				local angle, r = i * 2.4, 5 + 15 * ((i * 0.618) % 1)
				local base = at + around(angle, r)
				if (base - at):Dot(look) < -0.7 * r then base = 2 * at - base end -- there stands the camera
				local late, tall, turn = rng:NextNumber(0, 0.7), rng:NextNumber(5, 9.5), rng:NextNumber(0, 6)
				local time = S.down - S.swarm - late
				task.delay(late, function()
					if i % 4 == 1 then -- between the hands the thick ones wind themselves out of the water
						local limb, around_ = Fiend.tendril("great", time + 0.3), if i % 8 == 1 then 1 else -1
						ripple(base, 8, 1.4)
						local inward = (at - base).Unit
						local across = inward:Cross(up(1)) * around_
						during(time, function(t)
							local now = t * time
							local k = (1 - (1 - math.min(now / 0.7, 1)) ^ 2) * (1 - smooth(0.78, 1, t))
							local s = os.clock() - f.born
							local reach = smooth(S.lift, S.palm, s)
							local tip = base + inward * (2 + reach * math.min(r * 0.45, 6)) + across * (3 * math.cos(now * 1.7 + turn)) + up((tall + 2) * (0.75 + 0.15 * math.sin(now * 2.3 + turn)) * k)
							limb.set(base - up(1), (up(1) - inward * 0.35).Unit, tip, (inward - up(0.7 - 0.5 * reach) + across * math.sin(now * 2 + turn) * 0.5).Unit, k, 1.4)
						end, function() limb.holder:Destroy() end)
						return
					end
					local arm = Fiend.arm({ width = 1, scale = 1.7, life = time + 0.3 })
					if i % 3 == 0 then ripple(base, 5, 1.4) end
					local inward = (at - base).Unit
					during(time, function(t)
						local now = t * time
						local k = (1 - (1 - math.min(now / 0.5, 1)) ^ 2) * (1 - smooth(0.78, 1, t))
						local s = os.clock() - f.born
						local reach = smooth(S.lift, S.palm, s)
						local tip = base + inward * (1 + reach * math.min(r * 0.5, 6)) + up(tall * k - 1.6) + V(math.sin(now * 4 + turn), 0, math.cos(now * 3.4 + turn)) * 0.7
						arm.set(base - up(1.4), up(1), tip, (up(1) + inward * (0.35 + 0.5 * reach) + V(math.sin(now * 5 + turn) * 0.25, 0, 0)).Unit, inward, false, 0.5 + 0.5 * k, 0.9)
					end, arm.gone)
				end)
			end
		end)
		-- the great hand: up through the middle, it closes over them and goes down
		later(S.lift + 0.35, function()
			local begin = S.lift + 0.35
			local time = S.still - begin
			local hand = Fiend.arm({ width = 9, scale = 17, life = time + 0.2 })
			local edge = Kit.rim(time + 0.2, rgb(50, 12, 100), rgb(176, 92, 255), 0.86)
			edge(hand.open)
			edge(hand.fist)
			ripple(at, 26, S.still - S.lift)
			during(time, function(t)
				local s = begin + t * time
				local rise, sink = smooth(begin, S.palm + 0.25, s), smooth(S.shut + 0.25, S.down, s) ^ 1.5
				local shut = s > S.shut - 0.06
				local low = at.Y - 12 + 14 * rise
				local base = at + look * 9 - up(20)
				if not shut then -- the palm looks up, the fingers point away from him and stand up more and more
					local curl = smooth(S.palm + 0.1, S.shut, s)
					local way = (look * (-1 + 0.35 * curl) + up(0.35 + 1.3 * curl)).Unit
					local wrist = V(at.X, low, at.Z) + look * (9 - 3 * curl)
					hand.set(base, up(1), wrist, way, (up(1) - look * curl).Unit, false, 1, 0.8)
				else
					local squeeze = 1 + 0.12 * math.exp(-(s - S.shut + 0.06) * 9)
					local wrist = at + look * 0.8 + up(S.high - 4.5 - (S.high + 13) * sink)
					hand.set(base - up(20 * sink), up(1), wrist, up(1), -look, true, 1.05 * squeeze, 0.8)
				end
			end, hand.gone)
		end)
		later(S.shut, function() Fiend.ash(at + up(S.high), 34, 1.1, 30, 1.2, { up = -20 }) end)
		later(S.down - 0.25, function() -- the water closes
			Kit.floor(at, ID.FiendWater, 34, 4, 0.8, 1.3, WHITE, { bright = 1.7, high = 0.2, close = 0.35 })
			Fiend.ash(at + up(0.5), 40, 0.9, 40, 1.1, { up = -46, way = up(1), spread = 34, box = 6 })
			Kit.shake(at, 2.6, 0.5)
		end)
	end

	local function cue(c: any, _: string, list: { any })
		local f = shows[c.character]
		if not f then return end
		for i, one in list do
			local target, place = one[1] :: Model, one[2] :: Vector3
			local root = Kit.rootOf(target)
			if not root then continue end
			if target == Players.LocalPlayer.Character then watch(f) end
			local function later(s: number, what: () -> ()) task.delay(math.max(s - (os.clock() - f.born), 0), function() if root.Parent then what() end end) end
			local feet = Kit.ground(place)
			local limbs = Kit.limbs(target)
			local foot = limbs.rightFoot
			if i == 1 then f.ankle = feet + f.side * 0.4 end
			-- 1: the first hand, at his ankle; the others at the waist, the arms, the breast; they hold on until the great one has him
			local HOLDS = { { foot, 0, S.touch }, { limbs.waist, 1.9, S.swarm }, { limbs.right, 4.1, S.swarm + 0.2 }, { limbs.chest, 5.4, S.swarm + 0.42 } }
			local many = if #list > 5 or FX.quality < 0.6 then 2 else 4
			for n = 1, many do
				local grip = HOLDS[n]
				if n == 1 and i > 1 then grip = { foot, 0, S.swarm - 0.1 + i * 0.05 } end -- only one hand comes in the silence
				local limb, angle, from = grip[1] :: BasePart, grip[2] :: number + i * 0.7, grip[3] :: number
				local come = if n == 1 and i == 1 then 0.7 else 0.32 -- the first one takes its time
				later(from - come, function()
					local base = feet + (if n == 1 then f.side * 2.6 - f.look * 1.4 else around(angle, 2.2))
					local time = S.down - from + come
					local arm = Fiend.arm({ width = 0.85, scale = 1.6, life = time + 0.2 })
					ripple(base, 3.6, 1.6)
					local born = os.clock()
					during(time, function()
						if not limb.Parent then return end
						local s = os.clock() - born
						local k = math.min(s / come, 1)
						local reach = k * k * (3 - 2 * k)
						local goal = limb.Position + (if limb == foot then up(if foot.Name == "RightFoot" then 0.5 else -0.4) else Vector3.zero)
						local bow = base + up(2.2 + (if n == 1 then 0 else 1.6)) -- it feels its way over the water first
						local tip = (base - up(0.8)):Lerp(bow, reach):Lerp(goal, reach ^ 2)
						local way = goal - tip
						way = if way.Magnitude > 0.6 then way.Unit else (((goal - base) * FLAT).Unit + up(if n == 1 then -0.2 else 0.5)).Unit
						local gone = smooth(time - 0.3, time, s)
						arm.set(base - up(0.9), up(1), tip - way * (if n == 1 then 1.5 else 0.8) * reach, way, up(-1):Lerp(-f.look, 0.4), k >= 1, (0.5 + 0.5 * k) * (1 - gone), if n == 1 then 1.5 else 0.95)
					end, arm.gone)
				end)
			end
			later(S.still, function() -- under the water there is nobody any more
				for _ = 1, 16 do
					local humanoid = target:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health <= 0 then
						for _, item in target:GetDescendants() do if item:IsA("BasePart") or item:IsA("Decal") then (item :: any).LocalTransparencyModifier = 1 end end
						Fiend.ash(feet + up(0.4), 5, 0.5, 4, 1.4, { up = 3 })
						return
					end
					task.wait(0.03)
				end
				ripple(feet, 7, 1) -- an immortal one is spat out again
			end)
		end
	end
	return cast, cue
end

return Drown
