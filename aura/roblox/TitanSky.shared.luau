-- The world of the eclipse: a red dome, a torn sky with a burning ring, black rocks that hang in the air or rise at the horizon, embers. Client-side only.
-- Sky.open(sudden) changes the map at once, Sky.close() gives everything back.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("TitanData")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local FX, ID, tween, rng = Kit.FX, Kit.ID, Kit.tween, Kit.rng
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local BACK, OUT = Enum.EasingStyle.Back, Enum.EasingStyle.Quint
local HOME: Vector3 = Data.HOME
local FAR, TALL, WALLS = 520, 430, 12 -- the dome: how far, how high, how many sides
local AWAY, WIDE = 300, 396 -- the picture of the eclipse, well inside the dome: its walls would cover the edges of the picture; there is room round it for the glow
local Sky = {}

local LOOK = { Ambient = rgb(104, 42, 50), OutdoorAmbient = rgb(132, 50, 58), Brightness = 1.7, ClockTime = 19.5 } :: { [string]: any }
local open: { [string]: any }? = nil
local before: { [string]: any }? = nil

local function block(size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.CFrame = Enum.Material.Neon, color, size, cf
	p.Parent = parent
	return p
end
local function screen(part: Part, face: Enum.NormalId, x: number, y: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.CanvasSize = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(x, y)
	gui.LightInfluence, gui.Brightness, gui.MaxDistance, gui.ResetOnSpawn = 0, 1, 2000, false
	gui.Parent = part
	return gui
end
local function image(parent: Instance, texture: string, size: number, color: Color3, clear: number, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Image, i.ImageColor3, i.ImageTransparency, i.ZIndex = 1, texture, color, clear, z
	i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(size, size)
	i.Parent = parent
	return i
end

local function dome(folder: Folder): { ImageLabel }
	local clouds = {}
	local wide = 2 * FAR * math.tan(math.pi / WALLS) + 2
	for i = 1, WALLS do
		local turn = C(HOME) * A(0, i / WALLS * 2 * math.pi, 0)
		local wall = block(V(wide, TALL, 2), turn * C(0, TALL / 2 - 12, -FAR), rgb(26, 3, 9), folder)
		local gui = screen(wall, Enum.NormalId.Back, 280, 430)
		local shade = Instance.new("Frame")
		shade.Size, shade.BorderSizePixel, shade.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(7, 0, 6)), ColorSequenceKeypoint.new(0.42, rgb(46, 3, 14)), ColorSequenceKeypoint.new(0.74, rgb(128, 12, 24)), ColorSequenceKeypoint.new(0.92, rgb(226, 48, 34)),
			ColorSequenceKeypoint.new(1, rgb(255, 120, 60)),
		})
		g.Parent = shade
		shade.Parent = gui
		for layer, l in { { 0.62, 0.36, rgb(20, 0, 8), 0.35 }, { 0.83, 0.2, rgb(255, 96, 60), 0.72 } } do -- streaks of cloud; the picture goes on from wall to wall
			local c = image(gui, ID.Flow, 1, l[3] :: Color3, l[4] :: number, 1 + layer)
			c.AnchorPoint, c.Position, c.Size = Vector2.new(0, 0.5), UDim2.fromScale(0, l[1] :: number), UDim2.fromScale(2, l[2] :: number)
			c.ScaleType, c.TileSize = Enum.ScaleType.Tile, UDim2.fromScale(0.5, 1)
			gui.ClipsDescendants = true
			table.insert(clouds, c)
		end
	end
	local lid = block(V(2 * FAR + 160, 2, 2 * FAR + 160), C(HOME + V(0, TALL - 14, 0)), rgb(7, 0, 6), folder)
	local gui = screen(lid, Enum.NormalId.Bottom, 1000, 1000)
	table.insert(clouds, image(gui, ID.Swirl, 0.85, rgb(120, 8, 22), 0.25, 1)) -- the last one turns
	return clouds
end

local function eclipse(folder: Folder): { [string]: any }
	local at = HOME + Data.SKY * AWAY
	local plate = block(V(WIDE, WIDE, 0.2), CFrame.lookAt(at, HOME + V(0, 18, 40)), rgb(0, 0, 0), folder)
	plate.Transparency = 1
	local gui = screen(plate, Enum.NormalId.Front, 860, 860)
	return {
		plate = plate,
		glow = image(gui, ID.Glow, 1, rgb(255, 40, 30), 0.35, 1),
		arms = image(gui, ID.Hole, 0.76, rgb(255, 60, 60), 0.45, 2), -- fire that turns round it
		rift = image(gui, ID.Rift, 0.72, Color3.new(1, 1, 1), 0, 3),
		ring = image(gui, ID.Eclipse, 0.45, rgb(255, 214, 190), 0, 5),
		dark = image(gui, ID.Hole, 0.26, rgb(20, 0, 4), 0, 4),
	}
end

type Rock = { part: BasePart, at: Vector3, spin: Vector3, scale: number, slow: number, seed: number }
local BLACK = { TextureID = "", Color = rgb(22, 7, 14) } -- only their outline against the burning sky: with the red picture of the shape they looked like toys
local function rocks(folder: Folder, sudden: boolean): { Rock }
	local list: { Rock } = {}
	for i = 1, math.floor(16 * math.clamp(FX.quality, 0.5, 1.2)) do -- broken towers at the horizon
		local angle = (i + rng:NextNumber(-0.3, 0.3)) / 16 * 2 * math.pi
		local far, scale = rng:NextNumber(200, 330), rng:NextNumber(46, 84)
		local at = HOME + Kit.around(angle, far)
		if math.abs(at.X - HOME.X) < 80 and at.Z < HOME.Z then continue end -- in front of the cave and of the eclipse
		local foot = C(at) * A(rng:NextNumber(-0.22, 0.22), rng:NextNumber(0, 6), rng:NextNumber(-0.22, 0.22))
		local size = V(scale * 1.5, scale, scale * 1.7)
		local part = Kit.mesh("Shard", foot * C(0, -scale * 1.1, 0), size, 1e6, BLACK)
		part.Parent = folder
		task.delay(if sudden then rng:NextNumber(0.4, 1.6) else 0, function()
			if part.Parent then Kit.move(part, if sudden then rng:NextNumber(0.8, 1.5) else 0.1, foot * C(0, scale * 0.36, 0), size, BACK) end
		end)
	end
	for i = 1, math.floor(22 * math.clamp(FX.quality, 0.35, 1.3)) do -- splinters that hang in the air
		local angle, far = i * 2.4 + rng:NextNumber(-0.3, 0.3), rng:NextNumber(46, 112)
		local scale = rng:NextNumber(4, 12) * (if far > 80 then 1.4 else 1)
		local at = HOME + Kit.around(angle, far, rng:NextNumber(20, 82))
		local part = Kit.mesh("Shard", C(at), V(1.4, 1, 1.5) * scale, 1e6, BLACK)
		part.Parent = folder
		table.insert(list, { part = part, at = at, spin = V(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.25, 0.25)), scale = scale, slow = rng:NextNumber(0.4, 0.9), seed = rng:NextNumber(0, 6) })
	end
	return list
end

function Sky.isOpen(): boolean return open ~= nil end
function Sky.open(sudden: boolean)
	if open then return end
	local folder = Instance.new("Folder")
	folder.Name = "EclipseSky"
	folder.Parent = workspace
	if Kit.night then Kit.night() end -- the wind hero may have borrowed the light (SkyFX)
	before = {}
	for key, value in LOOK do
		(before :: any)[key] = (Lighting :: any)[key];
		(Lighting :: any)[key] = value
	end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "EclipseTint"
	tint.Contrast, tint.Saturation, tint.TintColor = 0.08, 0.1, rgb(255, 208, 200)
	tint.Parent = Lighting
	if sudden then
		tint.Brightness = if FX.flashes then 0.45 else 0.06
		tint.TintColor = rgb(255, 60, 60)
		tween(tint, 0.7, { Brightness = 0, TintColor = rgb(255, 208, 200) })
	end
	local s: { [string]: any } = { folder = folder, tint = tint, clouds = dome(folder), sun = eclipse(folder), rocks = rocks(folder, sudden), start = os.clock(), rage = 0, wrath = 0, bolt = os.clock() + 4 }
	open = s

	local sun = s.sun
	s.tear, s.flare = 1, 1
	if sudden then -- the sky tears open, then the ring catches fire
		local clock = os.clock()
		s.tear, s.flare = 0, 0
		Kit.during(1.6, function(t)
			local x = t * 1.6
			s.tear = Kit.Blocks.spring(0, 0.6, x)
			s.flare = Kit.Blocks.ease(0.35, 0.75, x)
		end, function() s.tear, s.flare = 1, 1 end)
		s.start = clock
	end

	local floor = HOME + V(0, 0.16, 0)
	local cracks, picture = Kit.floor(floor, ID.Crack, if sudden then 20 else 104, 104, 0.9, 1e6, rgb(255, 44, 40), { bright = 1.8, high = 0, turn = 0.4 })
	cracks.Parent = folder
	s.cracks = picture

	local air = Kit.spot(C(HOME), V(150, 1, 150), 1e6) -- goes along with the camera
	air.Parent = folder
	s.air = air
	s.embers = Kit.emitter(air, {
		Texture = ID.Glow, Color = Kit.colors(rgb(255, 214, 170), rgb(255, 84, 40), rgb(150, 8, 20)), LightEmission = 1, Brightness = 3, Rate = 34 * FX.quality, Lifetime = Kit.range(3, 6), Speed = Kit.range(4, 11),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 35), Acceleration = V(1.5, 0.5, 0), Size = Kit.seq(0.5, 0.35, 0), Transparency = Kit.seq(1, 0, 0, 1),
	})
	Kit.emitter(air, {
		Texture = ID.Dust, Color = Kit.colors(rgb(70, 10, 18)), LightEmission = 0.1, LightInfluence = 0, Rate = 3 * FX.quality, Lifetime = Kit.range(5, 8), Speed = Kit.range(2, 5), EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(60, 60), Rotation = Kit.range(0, 360), RotSpeed = Kit.range(-12, 12), Size = Kit.seq(18, 34), Transparency = Kit.seq(1, 0.82, 1),
	})

	s.link = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local t = now - s.start
		for i, c in s.clouds do
			if i == #s.clouds then c.Rotation = t * 1.6 else c.Position = UDim2.fromScale(-((t * (if i % 2 == 1 then 0.012 else 0.02)) % 1), c.Position.Y.Scale) end
		end
		s.wrath += (s.rage - s.wrath) * 0.04 -- when he is furious the sky opens wider
		local beat = 0.5 + 0.5 * math.sin(t * (2.1 + s.wrath * 2))
		local big = 1 + 0.32 * s.wrath
		local tear = math.max(s.tear, 0.001)
		sun.rift.Size = UDim2.fromScale(0.72 * big * (0.25 + 0.75 * tear) * (1 + 0.015 * beat), 0.72 * big * tear)
		sun.rift.ImageTransparency = 1 - math.min(tear * 3, 1)
		local ring = (0.45 + 0.009 * beat) * (1 + 0.14 * s.wrath) * (1.7 - 0.7 * s.flare)
		sun.ring.Size, sun.ring.Rotation, sun.ring.ImageTransparency = UDim2.fromScale(ring, ring), t * 5, 1 - s.flare
		sun.dark.Size, sun.dark.ImageTransparency = UDim2.fromScale(ring * 0.58, ring * 0.58), 1 - s.flare
		sun.arms.Size, sun.arms.Rotation, sun.arms.ImageTransparency = UDim2.fromScale(big * 0.76, big * 0.76), -t * 9, 1 - s.flare * (0.45 + 0.15 * beat)
		sun.glow.ImageTransparency = 1 - s.flare * (0.5 + 0.14 * beat + 0.2 * s.wrath)
		s.cracks.Transparency = 0.42 - 0.3 * beat
		for _, r: Rock in s.rocks do
			local k = t * r.slow
			Kit.put(r.part, C(r.at + V(0, 1.8 * math.sin(k + r.seed), 0)) * A(r.spin.X * t + r.seed, r.spin.Y * t, r.spin.Z * t), V(1.4, 1, 1.5) * r.scale)
		end
		local camera = workspace.CurrentCamera
		if camera then
			local eye = camera.CFrame.Position
			air.CFrame = C(eye.X, HOME.Y + 0.5, eye.Z)
		end
		if now > s.bolt then -- far away in the clouds
			s.bolt = now + rng:NextNumber(2.2, 5.5) / (1 + s.wrath)
			local angle = rng:NextNumber(0, 6.28)
			local from = HOME + Kit.around(angle, 430, rng:NextNumber(230, 330))
			Kit.bolt(from, HOME + Kit.around(angle + rng:NextNumber(-0.25, 0.25), 430, rng:NextNumber(10, 90)), 26, rgb(255, 90, 90), rgb(190, 10, 40), 0.45, { length = 220 })
		end
	end)
end
function Sky.rage(on: boolean) if open then open.rage = if on then 1 else 0 end end
function Sky.close(sudden: boolean?)
	local s = open
	if not s then return end
	open = nil
	s.link:Disconnect()
	s.embers.Enabled = false
	for key, value in before :: any do (Lighting :: any)[key] = value end
	before = nil
	s.tint.Brightness = if FX.flashes then 0.5 else 0.08
	tween(s.tint, 0.9, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	task.delay(1, s.tint.Destroy, s.tint)
	s.folder:Destroy()
end
-- Where the ring burns, for what falls out of it.
Sky.PLACE = HOME + Data.SKY * AWAY

return Sky
