-- The dragon the fire hero steers, on the screen: his flight along a way that is written while he flies, the camera behind his head, the steering with
-- mouse, keys, finger, stick or gamepad, the jaws that close and the blast. The body is the one of WyrmFX. The server checks every place (HeroRide).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Wyrm = require(ReplicatedStorage:WaitForChild("WyrmFX")) :: any
local Movement = require(ReplicatedStorage:WaitForChild("Movement")) :: any
local FX, up, seq, colors = Kit.FX, Kit.up, Kit.seq, Kit.colors
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PALE, GOLD, MAIN, DEEP = rgb(255, 236, 170), rgb(255, 178, 60), rgb(255, 104, 22), rgb(206, 34, 6)
local BOOM = "rbxassetid://__BOOMFIRE__"

local SIZE = 7 -- of the head
local TOLD = 1 / 15 -- so often the server hears where he is
local MOUSE, FINGER, KEYS = 0.0032, 0.0075, 2.1 -- radians for a pixel, for a pixel, for a second
local STEEP = 1.15
local BACK, HIGH, VIEW = 21, 10, 80 -- the camera: behind his head, above it, how wide it sees
local player = Players.LocalPlayer
local Ride = {}

local function turnTo(from: Vector3, to: Vector3, most: number): Vector3 -- turns a direction, at most so far
	local angle = math.acos(math.clamp(from:Dot(to), -1, 1))
	if angle <= most or angle < 1e-3 then return to end
	local axis = from:Cross(to)
	axis = if axis.Magnitude > 1e-3 then axis.Unit else Vector3.yAxis
	return (CFrame.fromAxisAngle(axis, most) * from).Unit
end
local function lookOf(yaw: number, pitch: number): Vector3 return (A(0, yaw, 0) * A(pitch, 0, 0)).LookVector end

-- Steering ---------------------------------------------------------------------------------
type Helm = { look: Vector3, view: (Vector3, number, boolean) -> (), leave: () -> () }
local function helm(look: Vector3, own: any?): Helm -- `own`: back, high, view and stay (seconds at the place where it ended) of somebody else who flies: the wind hero
	local o = own or { back = BACK, high = HIGH, view = VIEW, stay = 0.55 }
	local camera = workspace.CurrentCamera
	local yaw, pitch = math.atan2(-look.X, -look.Z), 0.12
	local self = { look = look } :: any
	local finger: InputObject? = nil
	local seen: Vector3? = nil
	local begin, wide = camera.CFrame, camera.FieldOfView
	local age, over, aside = 0, false, 0
	local function turn(x: number, y: number, k: number)
		yaw -= x * k
		pitch = math.clamp(pitch - y * k, -STEEP, STEEP)
	end
	local links = {
		UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch and not processed and not finger then finger, seen = input, input.Position end
		end),
		UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then turn(input.Delta.X, input.Delta.Y, MOUSE) end
			elseif input == finger and seen then
				local step = input.Position - seen
				seen = input.Position
				turn(step.X, step.Y, FINGER)
			end
		end),
		UserInputService.InputEnded:Connect(function(input) if input == finger then finger = nil end end),
	}
	camera.CameraType = Enum.CameraType.Scriptable
	player:SetAttribute("Flying", true) -- the mouse belongs to the dragon (ShiftLock)

	function self.view(at: Vector3, dt: number, full: boolean) -- full: he carries somebody, then the camera goes round to his side
		age += dt
		if over then return end
		if UserInputService.MouseEnabled then
			local free = player:GetAttribute("Menu") or UserInputService:GetFocusedTextBox() ~= nil
			UserInputService.MouseBehavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = free and true or false
		end
		local stick = Movement.stick() -- the same stick or keys that move the hero: forward is up
		turn(stick.X, stick.Z, KEYS * dt)
		if UserInputService.GamepadEnabled then
			for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
				if input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.15 then turn(input.Position.X, -input.Position.Y, KEYS * 1.2 * dt) end
			end
		end
		self.look = lookOf(yaw, pitch)
		local seat = CFrame.lookAlong(at, self.look)
		aside += ((if full then 1 else 0) - aside) * (1 - math.exp(-4 * dt))
		local place = seat * V(3.5 + 11.5 * aside, o.high - 2 * aside + 8 * (1 - Kit.smooth(0.5, 1.5, age)), o.back - 5 * aside)
		local params = RaycastParams.new()
		params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()
		local wall = workspace:Raycast(at + up(2), place - at - up(2), params)
		if wall then place = wall.Position + wall.Normal * 0.8 end
		local goal = CFrame.lookAt(place, at + self.look * (14 - 9 * aside) + up(1.5))
		local k = Kit.smooth(0, 0.45, age)
		camera.CFrame = begin:Lerp(goal, k)
		camera.FieldOfView = wide + (o.view - wide) * k
	end
	function self.leave() -- stays a moment at the blast, then back to the hero
		if over then return end
		over = true
		for _, link in links do link:Disconnect() end
		player:SetAttribute("Flying", nil)
		if UserInputService.MouseEnabled then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		local place, from = camera.CFrame, camera.FieldOfView
		task.delay(o.stay, function()
			if camera.CameraType ~= Enum.CameraType.Scriptable or player:GetAttribute("Watching") or player:GetAttribute("Flying") then return end
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then camera.CameraSubject = humanoid end
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = wide
		end)
		camera.CFrame, camera.FieldOfView = place, from
	end
	return self
end

Ride.helm = helm

-- Whoever is close and nearly straight ahead: the dragon bends to him a little, a finger is not a mouse.
local function lure(own: Model, at: Vector3, look: Vector3): Vector3?
	local best, most = nil, 0.8
	for _, root in Kit.near(at, 26, own) do
		local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or root.Parent:GetAttribute("Held") then continue end
		local way = root.Position - at
		local straight = if way.Magnitude > 1 then way.Unit:Dot(look) else 0
		if straight > most then best, most = way.Unit, straight end
	end
	return best
end

-- The flight --------------------------------------------------------------------------------
local flights: { [Model]: any } = {}
function Ride.cast(c: any)
	local p, strong = c.p, FX.quality >= 0.6
	local COUNT = if strong then 15 else 10
	local start = c.data.start :: Vector3
	local pos, look = start, c.look
	local points, far = { start }, { 0 } -- his way, written while he flies
	local long = 0
	local floorAt, wave = 0, 0
	local f = { over = false, pos = pos, goal = pos, look = look, toldAt = os.clock(), snap = 0, prey = nil } :: any
	flights[c.character] = f

	local function trail(d: number): (Vector3, Vector3)
		if d >= long then return pos + look * (d - long), look end
		d = math.max(d, 0)
		local low, high = 1, #points
		if d >= far[high] then
			local step = pos - points[high]
			local size = step.Magnitude
			return if size > 0.01 then points[high]:Lerp(pos, (d - far[high]) / math.max(long - far[high], 0.01)) else pos, if size > 0.01 then step.Unit else look
		end
		while high - low > 1 do
			local mid = (low + high) // 2
			if far[mid] <= d then low = mid else high = mid end
		end
		local step = (points[high] or pos) - points[low]
		if step.Magnitude < 0.01 then return points[low], look end
		return points[low] + step * ((d - far[low]) / (far[high] - far[low])), step.Unit
	end
	local function at(d: number): (Vector3, Vector3) -- behind the head the body swings like a snake
		local place, way = trail(d)
		local swing = Kit.smooth(4, 20, long - d) * Kit.smooth(0, 10, d)
		if swing <= 0 then return place, way end
		local side = way:Cross(Vector3.yAxis)
		side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
		return place + side * math.sin(d * 0.2 - wave) * 2.1 * swing + up(math.cos(d * 0.16 - wave * 0.8) * 1.2 * swing), way
	end
	local function frame(d: number, roll: number): CFrame
		local place = at(d)
		local ahead, behind = at(d + 1.6), at(d - 1.6)
		local way = ahead - behind
		way = if way.Magnitude > 0.05 then way.Unit else look
		return CFrame.lookAlong(place, way, if math.abs(way.Y) > 0.97 then c.look else Vector3.yAxis) * A(0, 0, roll)
	end

	local wyrm = Wyrm.beast(start, p.time + 1.2, SIZE, COUNT, at, frame)
	-- the hands open
	Kit.star(start, 9, 0.14, colors(GOLD, MAIN))
	Kit.glow(start, 3, 9, 0.25, colors(GOLD, MAIN), { Transparency = seq(0.3, 1) })
	Kit.sparks(CFrame.lookAlong(start, look), math.floor(34 * FX.quality), 70, 1.1, 0.7, colors(PALE, GOLD, MAIN), { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(28, 28) })
	Kit.ring(Kit.ground(c.from.Position, Kit.people()) + up(0.4), 3, 26, 0.45, GOLD, DEEP)
	Kit.sound(start, "FireBoom", 1, 0.95)
	Kit.sound(start, "FireWhoosh", 1, 0.45)
	Kit.shake(start, 1.4, 0.35)

	-- a thread of fire from his hands to the tail: everybody sees who steers and has to be hit
	local thread = Kit.rope(12, start, { texture = Kit.ID.Stream, width = function() return 0.7 end, color = colors(PALE, GOLD, MAIN), life = p.time + 1.2, glow = 1, lit = 0, bright = 2, clear = 0.25, speed = 3 })

	local steer = if c.own then helm(look) else nil
	local remote = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent
	local told = 0
	local walls = RaycastParams.new()
	walls.FilterType, walls.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, Kit.people()

	local function finish()
		if f.done then return end
		f.done = true
		if flights[c.character] == f then flights[c.character] = nil end
		Heroes.mouths[c.character] = nil
		if steer then steer.leave() end
		thread.fade(0.2)
	end
	f.finish = finish

	local goneAt = 0
	Kit.during(p.time + 1.1, function(t, dt)
		local s = t * (p.time + 1.1)
		wave += dt * 5
		if f.over then -- the body burns up from the head to the tail
			goneAt += dt
			wyrm.draw(s, long + goneAt * 190, { total = long, gape = 1, breathes = false, out = Kit.smooth(0, 0.35, goneAt) })
			return
		end
		local was = pos
		if steer then
			local want = steer.look
			local goal = if f.prey then nil else lure(c.character, pos, look)
			if goal then want = want:Lerp(goal, 0.6).Unit end
			look = turnTo(look, want, p.turn * dt)
			local step = look * p.speed * dt * Kit.smooth(-0.2, 0.3, s)
			local wall = workspace:Raycast(pos, step + look * 3, walls)
			if wall then step -= wall.Normal * math.min(step:Dot(wall.Normal), 0) end -- slides along walls and floor
			local home = c.from.Position
			local to = pos + step
			local off = (to - home) * Kit.FLAT
			if off.Magnitude > p.leash - 2 then off = off.Unit * (p.leash - 2) end
			pos = V(home.X + off.X, math.min(to.Y, home.Y + p.high - 1), home.Z + off.Z)
			local ground = workspace:Raycast(pos + up(4), up(-6.4), walls)
			if ground then pos = V(pos.X, ground.Position.Y + 2.4, pos.Z) end
			told += dt
			if told >= TOLD then
				told = 0
				remote:FireServer("fly", pos, look)
			end
		else -- somebody else steers: after the places the server tells
			local goal = f.goal + f.look * p.speed * math.min(os.clock() - f.toldAt, 0.25)
			pos = pos:Lerp(goal, 1 - math.exp(-9 * dt))
			local way = pos - was
			look = turnTo(look, if way.Magnitude > 0.05 then way.Unit else f.look, 6 * dt)
		end
		f.pos = pos
		long += (pos - was).Magnitude
		if long - far[#far] > 1.2 then
			table.insert(points, pos)
			table.insert(far, long)
		end
		f.snap = math.max(f.snap - dt * 2.4, 0)
		local chew = if f.prey then 0.18 + 0.2 * math.max(math.sin(s * 11), 0) else 0.45 + f.snap
		wyrm.draw(s, long, { total = math.huge, gape = chew, breathes = not f.prey, out = 0, eye = if steer then workspace.CurrentCamera.CFrame.Position else nil })
		Heroes.mouths[c.character] = frame(long, 0) * C(0, -0.13 * SIZE, -0.34 * SIZE) * A(0, 0, math.rad(90) + 0.25 * math.sin(s * 13)) -- across, between the teeth
		if steer then steer.view(pos, dt, f.prey ~= nil) end

		-- threads and the burning floor under him
		local hands = c.root.CFrame * Wyrm.HAND
		local back = at(math.max(long - wyrm.reach, 0))
		local line = {}
		for i = 0, 12 do
			local k = i / 12
			line[i + 1] = hands:Lerp(back, k) + up(math.sin(k * math.pi) * 2.5 + 0.35 * math.sin(s * 9 + i))
		end
		thread.set(line, if long > wyrm.reach then 1 else 0)
		if long - floorAt > 7 then
			floorAt = long
			local ground = workspace:Raycast(pos, up(-14), walls)
			if ground then
				Kit.floor(ground.Position, Kit.ID.Crack, 3, 10, 0.2, 1.8, rgb(255, 84, 16), { bright = 1.9 })
				if strong then Kit.sparks(ground.Position + up(0.5), 5, 16, 0.6, 0.6, colors(PALE, GOLD, MAIN), { EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(50, 50) }) end
			end
		end
	end, function()
		finish()
		wyrm.stop()
	end)
end

function Ride.cue(c: any, what: string, a: any, b: any)
	local f = flights[c.character]
	if what == "at" then
		if f then f.goal, f.look, f.toldAt = a, b, os.clock() end
	elseif what == "eat" then
		if not f then return end
		f.prey, f.snap = a, 0.6
		local at = f.pos
		Kit.star(at, 8, 0.14, colors(PALE, GOLD))
		Kit.sparks(at, math.floor(26 * FX.quality), 34, 0.9, 0.5, colors(PALE, GOLD, MAIN), { SpreadAngle = Vector2.new(180, 180) })
		Kit.ring(at, 2, 15, 0.3, GOLD, DEEP)
		Kit.sound(at, "FireBurst", 1, 0.55)
		Kit.shake(at, 1.6, 0.25)
	elseif what == "over" then
		if f then
			f.over = true
			f.finish()
		end
		if b == "blast" then
			Ride.blast(if f and c.own and (f.pos - a).Magnitude < 14 then f.pos else a) -- on his own screen the head is a little ahead of the server
		else
			Kit.sparks(a, math.floor(30 * FX.quality), 20, 0.8, 0.8, colors(PALE, GOLD, MAIN), { SpreadAngle = Vector2.new(180, 180) })
			Kit.smoke(a, math.floor(6 * FX.quality), 6, 6, 1, colors(rgb(70, 38, 30), rgb(20, 14, 16)))
		end
	end
end

function Ride.blast(at: Vector3)
	local ground = Kit.ground(at, Kit.people())
	if at.Y - ground.Y < 9 then
		Wyrm.bite(ground)
		return
	end
	Kit.star(at, 16, 0.16, colors(PALE, GOLD))
	Kit.glow(at, 9, 22, 0.35, colors(GOLD, MAIN), { Transparency = seq(0.35, 1) })
	Kit.flip(at, BOOM, 24, 1.05, colors(Color3.new(1, 1, 1)), { LightEmission = 0.15, Brightness = 1.25 })
	for i = 1, math.floor(5 * FX.quality) do
		task.delay(0.04 + i * 0.03, Kit.flip, at + Kit.around(i * 1.257, 7, 3), BOOM, 12, 0.8, colors(Color3.new(1, 1, 1)), { LightEmission = 0.1, Brightness = 1.15 })
	end
	for i = 1, 3 do -- rings in the air, each one tilted
		local hoop = Kit.hoop(0.6, GOLD:Lerp(DEEP, (i - 1) / 2), 2.4)
		Kit.during(0.55, function(t) hoop(C(at) * A(0.5 * i, i * 2.1, 0), 4 + (20 + 6 * i) * (1 - (1 - t) ^ 2), 1 - t) end, function() end)
	end
	Kit.sparks(at, math.floor(54 * FX.quality), 60, 1.3, 1, colors(PALE, GOLD, MAIN), { Acceleration = V(0, -40, 0), SpreadAngle = Vector2.new(180, 180) })
	Kit.smoke(at, math.floor(10 * FX.quality), 12, 14, 1.8, colors(rgb(70, 38, 30), rgb(20, 14, 16)), { ZOffset = -2 })
	Kit.debris(at, 10, 1.6, 40, 1.8, rgb(120, 70, 46), { name = "Boulder", props = { Material = Enum.Material.CrackedLava, TextureID = "", Color = rgb(236, 140, 84) }, spread = 1 })
	Kit.light(at, rgb(255, 120, 34), 60, 5, 0.8)
	Kit.sound(at, "FireBoom", 1, 0.7)
	Kit.shake(at, 3, 0.6)
end

return Ride
