-- Magic circles. Every ability opens its own, and every hero opens it in his own way:
--   fire   two comets race round the rim and burn the picture into the air
--   ice    cracks of light shoot out of the middle, then crystals break out on the rim one after another
--   atom   three rings tumble like a gyroscope until they fall into one plane
--   plain  the circle opens like an eye behind a fan of light blades
-- Circle.open makes one circle; rain, wave, skill, cast and ult arrange them for the abilities. Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local lance = ReplicatedStorage:WaitForChild("IceLance")
local during, emitter, streak = Power.during, Power.emitter, Power.streak

local FIRE, FLAKE, GLOW, RING = "rbxassetid://__DRAGONFIRE__", "rbxassetid://__ICEFLAKE__", "rbxassetid://__GLOWWHITE__", "rbxassetid://__RINGWHITE__"
type Style = { picture: string, tint: Color3, pale: Color3, main: Color3, deep: Color3, time: number, pitch: number }
local STYLES: { [string]: Style } = { -- time: seconds until the circle is open
	dragon = { picture = "rbxassetid://__CIRCLEFIRE__", tint = Color3.new(1, 1, 1), pale = Color3.fromRGB(255, 215, 120), main = Color3.fromRGB(255, 120, 25), deep = Color3.fromRGB(200, 35, 5), time = 0.5, pitch = 0.8 },
	ice = { picture = "rbxassetid://__CIRCLEICE__", tint = Color3.new(1, 1, 1), pale = Color3.fromRGB(205, 242, 255), main = Color3.fromRGB(95, 190, 255), deep = Color3.fromRGB(35, 110, 235), time = 0.45, pitch = 1.5 },
	atom = { picture = "rbxassetid://__CIRCLEATOM__", tint = Color3.new(1, 1, 1), pale = Color3.fromRGB(245, 215, 255), main = Color3.fromRGB(215, 85, 255), deep = Color3.fromRGB(105, 30, 235), time = 0.55, pitch = 0.6 },
	normal = { picture = "rbxassetid://__AIM__", tint = Color3.fromRGB(255, 205, 110), pale = Color3.fromRGB(255, 240, 200), main = Color3.fromRGB(255, 190, 80), deep = Color3.fromRGB(235, 130, 30), time = 0.4, pitch = 1.2 },
}
local LANCE = { Lance_0 = Color3.fromRGB(20, 75, 170), Lance_1 = Color3.fromRGB(45, 130, 205), Lance_2 = Color3.fromRGB(105, 180, 225) } -- neon: brighter ones glow white
local CLOSE = 0.35 -- seconds of the closing
local RICH = 8 -- circles smaller than this do without the second picture, flames and crystals
local LIE = CFrame.Angles(math.pi / 2, 0, 0) -- turns the front of a part to the axis of the circle, the top of the picture to its +Z
local HALF = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.495, 0), NumberSequenceKeypoint.new(0.505, 1), NumberSequenceKeypoint.new(1, 1) })
local FAR = CFrame.new(0, -500, 0) -- parts wait here for their first frame
local Circle = {}

task.spawn(function() -- the first circle must not open empty
	local list: { Instance } = {}
	for _, s in STYLES do
		local d = Instance.new("Decal")
		d.Texture = s.picture
		table.insert(list, d)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

local function rise(t: number): number return 1 - (1 - math.clamp(t, 0, 1)) ^ 3 end
local function glide(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end
local function back(t: number): number -- a little too far, then settles
	local y = math.clamp(t, 0, 1) - 1
	return 1 + 2.4 * y * y * y + 1.4 * y * y
end

-- A picture that is seen from both sides. With `arms` it is uncovered round its middle by two arms, clockwise as seen from the axis:
-- each half of the picture has a gradient that is clear on one side of a line through the middle, and the line turns.
type Plate = { part: Part, images: { ImageLabel }, arms: { { gradient: UIGradient, start: number, sign: number } } }
local function plate(s: Style, life: number, arms: boolean): Plate
	local part, whole = Power.picture(s.picture, 1.8, life)
	for _, image in whole do image.ImageColor3, image.ImageTransparency = s.tint, 1 end
	local new: Plate = { part = part, images = whole, arms = {} }
	if not arms then return new end
	new.images = {}
	for _, image in whole do
		local gui = image.Parent :: SurfaceGui
		for half = 0, 1 do
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency = 1
			holder.ClipsDescendants = true
			holder.Position = UDim2.fromScale(half * 0.5, 0)
			holder.Size = UDim2.fromScale(0.5, 1)
			holder.Parent = gui
			local part = image:Clone()
			part.Position = UDim2.fromScale(-half, 0)
			part.Size = UDim2.fromScale(2, 1)
			part.Parent = holder
			table.insert(new.images, part)
			local gradient = Instance.new("UIGradient")
			gradient.Transparency = HALF
			gradient.Rotation = if half == 1 then 0 else 180
			gradient.Parent = part
			table.insert(new.arms, { gradient = gradient, start = gradient.Rotation, sign = if gui.Face == Enum.NormalId.Front then 1 else -1 })
		end
		image:Destroy()
	end
	return new
end
local function show(p: Plate, cf: CFrame, x: number, z: number, alpha: number)
	p.part.Size = Vector3.new(math.max(x, 0.05), math.max(z, 0.05), 0.05)
	p.part.CFrame = cf * LIE
	for _, image in p.images do image.ImageTransparency = 1 - alpha end
end
local function uncover(p: Plate, k: number)
	for _, arm in p.arms do arm.gradient.Rotation = arm.start + arm.sign * 180 * k end
end

local function bar(color: Color3, life: number): Part
	local p = FX.anchor(FAR, Vector3.one * 0.1, life)
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.1
	return p
end

-- One function per hero. It makes the parts and returns what is called every frame with the place of the circle, its width,
-- the seconds since the start, the seconds the opening takes and how far it is closed again (0..1).
type Draw = (CFrame, number, number, number, number) -> ()
local OPENINGS: { [string]: (Style, number, number) -> Draw } = {}

function OPENINGS.dragon(s, size, life)
	local rich = size >= RICH
	local big, small = plate(s, life, true), if rich then plate(s, life, false) else nil
	local width = math.clamp(size * 0.07, 0.3, 2)
	local comets = {}
	for i = 1, 2 do
		local p = FX.anchor(FAR, Vector3.one * 0.3, life + 0.6)
		table.insert(comets, { part = p, trail = nil :: Trail?, fire = emitter(p, {
			Texture = FIRE, Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), s.main), LightEmission = 0.25, Brightness = 1.8, Rate = 80, Enabled = false,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(20, 28), FlipbookStartRandom = true,
			Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(0.5, 2), Rotation = NumberRange.new(-30, 30), Size = NumberSequence.new(width * 2.4, width * 0.5), Transparency = NumberSequence.new(0, 1),
		}) })
	end
	return function(cf, scale, age, opening, closing)
		local k = glide(age / opening)
		local after = math.max(age - opening, 0)
		uncover(big, k)
		show(big, cf * CFrame.Angles(0, -after * 0.7, 0), scale, scale, 0.95 * (1 - closing)) -- stands still while the comets draw it
		local inner = rise((age - opening * 0.6) / 0.35)
		if small then show(small, cf * CFrame.new(0, size * 0.045, 0) * CFrame.Angles(0, after * 1.5, 0), scale * 0.55 * inner, scale * 0.55 * inner, 0.7 * inner * (1 - closing)) end
		for i, c in comets do
			local angle = math.pi * (k + i) + after * 1.6 -- afterwards they keep running round
			c.part.CFrame = cf * CFrame.new(math.sin(angle) * scale * 0.475, 0, -math.cos(angle) * scale * 0.475)
			if not c.trail then
				c.trail = streak(c.part, width, 0.3, s.pale, s.deep)
				c.fire.Enabled = rich
			end
			c.fire.Rate = if after > 0 then 26 else 80
			if closing > 0 then
				c.fire.Enabled = false
				(c.trail :: Trail).Enabled = false
			end
		end
	end
end

function OPENINGS.ice(s, size, life)
	local rich = size >= RICH
	local big, small = plate(s, life, false), if rich then plate(s, life, false) else nil
	local spokes, crystals = {}, {}
	for i = 1, 6 do table.insert(spokes, bar(if i % 2 == 0 then s.pale else s.main, 1.2)) end
	local COUNT, length = if rich then 9 else 0, math.clamp(size * 0.2, 1.3, 4.6)
	for i = 1, COUNT do
		for _, source in lance:GetChildren() do
			if not source:IsA("BasePart") then continue end
			local p = source:Clone()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.Neon
			p.Color = LANCE[source.Name] or s.main
			p.Transparency = 1
			p.CFrame = FAR
			p.Parent = big.part
			table.insert(crystals, { part = p, offset = source.CFrame, size = source.Size, index = i })
		end
	end
	local snow = emitter(big.part, {
		Enabled = rich, Texture = FLAKE, LightEmission = 0.6, Brightness = 2, Rate = 24, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new(0.9, 0.1), Transparency = NumberSequence.new(0, 1),
	})
	return function(cf, scale, age, opening, closing)
		local k, grown = rise(age / opening), math.max(back((age - opening * 0.2) / (opening * 0.8)), 0.02)
		local turned = cf * CFrame.Angles(0, (1 - k) * 1.5 - age * 0.25, 0)
		show(big, turned, scale * grown, scale * grown, 0.95 * math.clamp(age * 8, 0, 1) * (1 - closing))
		if small then show(small, cf * CFrame.new(0, size * 0.045, 0) * CFrame.Angles(0, age * 0.9, 0), scale * 0.5 * k, scale * 0.5 * k, 0.65 * k * (1 - closing)) end
		local reach, fade = scale * 0.5 * rise(age / (opening * 0.6)), math.clamp((age - opening) / 0.3, 0, 1)
		for i, p in spokes do
			if fade == 1 then p.Transparency = 1 continue end
			p.Size = Vector3.new(math.max(size * 0.012, 0.1), 0.06, math.max(reach, 0.05))
			p.CFrame = turned * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0, -reach / 2)
			p.Transparency = 0.1 + 0.9 * fade
		end
		for _, c in crystals do
			local t = (age - opening * 0.45 - c.index * opening * 0.09) / 0.2 -- one after another, all the way round
			local l = length * math.max(back(t), 0.02) * (1 - closing) + 0.02
			-- the tip of the model points down: lay it into the plane, tip outwards
			local place = turned * CFrame.Angles(0, -c.index / COUNT * 2 * math.pi, 0) * CFrame.new(0, 0, -scale * 0.47) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.15 * l, 0)
			c.part.Size = c.size * l
			c.part.CFrame = place * (c.offset.Rotation + c.offset.Position * l)
			c.part.Transparency = if t <= 0 then 1 else 0.05 + 0.95 * closing
		end
		if closing > 0 then snow.Enabled = false end
	end
end

function OPENINGS.atom(s, size, life)
	local rings, electrons = {}, {}
	for _ = 1, if size >= RICH then 3 else 2 do table.insert(rings, plate(s, life, false)) end
	local dot = math.clamp(size * 0.045, 0.25, 0.9)
	for _ = 1, if size >= RICH then 3 else 1 do
		local p = bar(s.pale, life)
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * dot
		table.insert(electrons, { part = p, trail = nil :: Trail? })
	end
	local OWN = { 1, 0.62, 0.34 } -- width of each ring once they lie in one plane
	return function(cf, scale, age, opening, closing)
		local k = rise(age / opening)
		for i, p in rings do -- they start upright, each turned about another line, all of the same size
			local axis = CFrame.Angles(0, i * math.pi / 3 * 2, 0)
			local tumble = axis * CFrame.Angles((1 - k) * (math.pi / 2 + i * 1.1), 0, 0) * axis:Inverse()
			local width = scale * (OWN[i] + (0.8 - OWN[i]) * (1 - k)) * (0.35 + 0.65 * k)
			show(p, cf * CFrame.new(0, (i - 1) * size * 0.035 * k, 0) * tumble * CFrame.Angles(0, age * (if i % 2 == 0 then 1.5 else -0.8), 0), width, width, (if i == 1 then 0.95 else 0.7) * math.clamp(age * 8, 0, 1) * (1 - closing))
		end
		for i, e in electrons do
			local orbit = CFrame.Angles(0, i * math.pi / 3 * 2, 0) * CFrame.Angles((1 - k) * 1.3 + 0.03, 0, 0)
			local angle = age * 9 + i * 2.1
			e.part.CFrame = cf * orbit * CFrame.new(math.cos(angle) * scale * 0.49, 0, math.sin(angle) * scale * 0.49)
			e.part.Transparency = closing
			if not e.trail then e.trail = streak(e.part, dot * 0.8, 0.2, s.pale, s.main) end
			if closing > 0 then (e.trail :: Trail).Enabled = false end
		end
	end
end

function OPENINGS.normal(s, size, life)
	local big, small = plate(s, life, false), if size >= RICH then plate(s, life, false) else nil
	local blades = {}
	for i = 1, 12 do table.insert(blades, bar(if i % 2 == 0 then s.pale else s.main, 1)) end
	return function(cf, scale, age, opening, closing)
		local k = rise(age / opening)
		show(big, cf * CFrame.Angles(0, -math.max(age - opening, 0) * 0.5, 0), scale, scale * back(age / opening), 0.9 * (1 - closing))
		if small then show(small, cf * CFrame.new(0, size * 0.045, 0) * CFrame.Angles(0, age, 0), scale * 0.55 * k, scale * 0.55 * k, 0.6 * k * (1 - closing)) end
		local turned = cf * CFrame.Angles(0, (1 - k) * 2, 0)
		for i, p in blades do
			if age > opening + 0.3 then p.Transparency = 1 continue end
			p.Size = Vector3.new(size * 0.02 + 0.05, 0.08, scale * 0.24 * math.sin(math.min(k, 0.98) * math.pi) + 0.05)
			p.CFrame = turned * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0, -scale * (0.08 + 0.42 * k))
			p.Transparency = math.clamp((age - opening * 0.8) / 0.25, 0.1, 1)
		end
	end
end

-- One circle. `where` is its middle, the up axis of the frame is the axis of the circle; pass a function if it has to move.
-- `life` includes opening and closing, `speed` makes the opening faster, `swell` is how much it grows while closing (it shrinks without it).
type Place = CFrame | (() -> CFrame)
function Circle.open(where: Place, kind: string?, size: number, life: number, speed: number?, swell: number?)
	local name = if kind and STYLES[kind] then kind else "normal"
	local s = STYLES[name]
	local place: () -> CFrame = if type(where) == "function" then where else function() return where :: CFrame end
	local opening = s.time / (speed or 1)
	life = math.max(life, opening + CLOSE)
	local draw = OPENINGS[name](s, size, life + 0.1)
	local spot = FX.anchor(place(), Vector3.one * 0.2, life + 0.8)
	local complete = false
	during(life, function(t)
		local age = t * life
		local cf = place()
		local closing = math.clamp((age - (life - CLOSE)) / CLOSE, 0, 1)
		draw(cf, size * (1 + (swell or -0.6) * closing * closing), age, opening, closing)
		if complete or age < opening then return end
		complete = true -- open: a ring runs outwards and sparks jump off
		spot.CFrame = cf
		spot.Size = Vector3.new(size * 0.7, 0.1, size * 0.7)
		local middle = Instance.new("Attachment") -- the part is wide for the sparks, the ring has to start in one point
		middle.Parent = spot
		FX.burst(middle, 1, {
			Texture = RING, Color = ColorSequence.new(s.pale, s.main), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(0.35),
			Speed = NumberRange.new(0.05), Size = NumberSequence.new(size * 0.45, size * 0.72), Transparency = NumberSequence.new(0.1, 1), Brightness = 2.5, -- the size of a particle is half its width
		})
		FX.burst(spot, math.floor(math.clamp(size * 0.8, 7, 24)), {
			Texture = GLOW, Color = ColorSequence.new(s.pale, s.main), Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(4, 14), SpreadAngle = Vector2.new(180, 180), Drag = 2,
			Size = NumberSequence.new(0.7, 0), Brightness = 2.5,
		})
	end, function() end)
end

local function chime(at: Vector3, kind: string?, volume: number)
	local s = STYLES[kind or "normal"] or STYLES.normal
	FX.sound(FX.anchor(CFrame.new(at), Vector3.one * 0.2, 4), "Whoosh", volume, s.pitch)
end

-- Rings that run along the axis of a circle, like a hologram.
local function echoes(cf: CFrame, kind: string?, size: number, speed: number, time: number)
	local s = STYLES[kind or "normal"] or STYLES.normal
	local e = emitter(FX.anchor(cf, Vector3.one * 0.2, time + 1.2), {
		Texture = RING, Color = ColorSequence.new(s.pale, s.main), LightEmission = 0.8, Brightness = 1.8, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = if speed > 0 then Enum.NormalId.Top else Enum.NormalId.Bottom, Rate = 7, Lifetime = NumberRange.new(0.8), Speed = NumberRange.new(math.abs(speed)), SpreadAngle = Vector2.zero,
		Size = NumberSequence.new(size * 0.5, size * 0.4), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	})
	task.delay(time, function() e.Enabled = false end)
end

-- Rain: a wide circle in the sky and a smaller one hanging under it, everything falls through them.
function Circle.rain(sky: CFrame, kind: string, life: number)
	Circle.open(sky, kind, Moves.rain.circle, life)
	task.delay(0.22, Circle.open, sky * CFrame.new(0, -3.4, 0), kind, Moves.rain.circle * 0.5, life - 0.4)
	task.delay(0.35, echoes, sky, kind, Moves.rain.circle * 0.9, -13, life - 1.3)
	chime(sky.Position, kind, 1)
end
function Circle.drop(at: Vector3, kind: string, scale: number) -- where something leaves the circle
	local s = STYLES[kind] or STYLES.normal
	FX.burst(FX.anchor(CFrame.new(at), Vector3.one * 0.2, 0.8), 1, {
		Texture = RING, Color = ColorSequence.new(s.pale, s.main), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(0.3), Speed = NumberRange.new(0.05),
		Size = NumberSequence.new(0.5 * scale, 3.5 * scale), Transparency = NumberSequence.new(0.1, 1), Brightness = 2.5,
	})
end

-- Wave: three circles in a row in front of the hands, a barrel. The shot takes them along and blows them apart.
function Circle.wave(root: BasePart, kind: string, impact: number)
	local start = os.clock()
	local last = root.CFrame
	for i = 1, 3 do
		task.delay((i - 1) * 0.08, Circle.open, function(): CFrame
			local age = os.clock() - start
			if age < impact and root.Parent then last = root.CFrame end
			local gone = math.max(age - impact, 0)
			return last * CFrame.new(0, 1.3, -2.4 - i * 2.3 - gone * (10 + i * 14)) * CFrame.Angles(-math.pi / 2, 0, 0)
		end, kind, 10.1 - i * 1.9, impact + 0.45 - (i - 1) * 0.08, 1.7, 0.9)
	end
	chime(root.Position, kind, 0.7)
end

-- Skill: a circle on the floor where the skill comes from. The one of the ice dome walks with its owner.
local SEAL = { dragon = { ahead = 6, size = 15, stay = 1 }, ice = { ahead = 0, size = 20, stay = 3 }, atom = { ahead = 17, size = 30, stay = 2.2 } }
function Circle.skill(root: BasePart, kind: string, impact: number)
	local seal = SEAL[kind]
	if not seal then return end
	local start = os.clock()
	local last = root.CFrame
	local function place(): CFrame
		if (seal.ahead == 0 or os.clock() - start < impact) and root.Parent then last = root.CFrame end
		return last * CFrame.new(0, -2.72, -seal.ahead)
	end
	Circle.open(place, kind, seal.size, impact + seal.stay, 1.3)
	task.delay(impact * 0.8, function() echoes(place(), kind, seal.size * 0.95, 7, 0.45) end)
	chime(place().Position, kind, 0.8)
end

function Circle.cast(root: BasePart, kind: string, time: number) -- under the feet while an ultimate is being prepared
	local height = root.Position.Y - 2.72
	local last = root.Position
	local function place(): CFrame
		if root.Parent then last = root.Position end
		return CFrame.new(last.X, height, last.Z)
	end
	Circle.open(place, kind, 16, time + 0.5, 1.2)
	task.delay(time * 0.4, function() echoes(place(), kind, 15, 8, time * 0.5) end)
	chime(root.Position, kind, 0.8)
end

-- Ultimate: a huge circle on the floor, a second one turning above it and six small ones around.
function Circle.ult(ground: Vector3, kind: string, size: number, life: number, lid: number?) -- lid: the second circle stays at this height
	local start = os.clock()
	Circle.open(CFrame.new(ground + Vector3.new(0, 0.18, 0)), kind, size, life)
	task.delay(0.15, Circle.open, function(): CFrame
		return CFrame.new(ground + Vector3.new(0, lid or 3 + 1.6 * (os.clock() - start), 0)) * CFrame.Angles(0, (os.clock() - start) * 1.6, 0)
	end, kind, size * 0.52, life * 0.85)
	for i = 1, 6 do -- one after another, all the way round
		task.delay(0.12 + i * 0.05, Circle.open, function(): CFrame
			local angle = i / 6 * 2 * math.pi + (os.clock() - start) * 0.5
			return CFrame.new(ground + Vector3.new(math.cos(angle) * size * 0.56, 0.3, math.sin(angle) * size * 0.56))
		end, kind, size * 0.17, life * 0.9 - 0.1 - i * 0.05, 1.5)
	end
	echoes(CFrame.new(ground), kind, size * 0.98, 10, math.min(life * 0.4, 0.9))
	chime(ground, kind, 1)
end

return Circle
