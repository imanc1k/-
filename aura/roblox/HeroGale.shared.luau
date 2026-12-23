-- What the powers of the wind hero do to people: the hawk his cloak turns into, the place without air, the blows in the sky, the flight on wings, the one finger, the way above the clouds.
-- Only the server uses this; the pictures are in GaleFX and SkyFX, all numbers in HeroData, the times of the ultimate in Moves.SKY.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Gale = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
function Gale.bind(api: any)
	local tools = { cast = {} }
	local cast: { [string]: (any, any) -> () } = tools.cast :: any

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function free(c: any): boolean -- may he be led along a way of his own?
		return alive(c) and not c.root.Anchored and not c.character:GetAttribute("Held") and not c.character:GetAttribute("Caged")
	end
	local function lead(c: any, time: number, pose: string, path: any): boolean
		if not free(c) then return false end
		api.hold(c, { { target = c.character, humanoid = c.humanoid, root = c.root, far = 0 } }, time, pose, function() return path end)
		return true
	end
	local function release(c: any)
		if not c.root.Parent then return end
		c.character:SetAttribute("Held", nil)
		c.root.Anchored = false
	end
	local function clear(from: Vector3, way: Vector3, far: number): number -- how far one gets before a wall
		local wall = workspace:Raycast(from, way * (far + 2), api.solid())
		return if wall then math.max((wall.Position - from).Magnitude - 2, 0) else far
	end
	local function flat(way: Vector3, other: Vector3): Vector3
		way *= FLAT
		return if way.Magnitude > 0.1 then way.Unit else other
	end
	local function facing(at: Vector3, goal: Vector3, other: Vector3): CFrame return CFrame.lookAlong(at, flat(goal - at, other)) end
	local function run(c: any, from: Vector3, way: Vector3, length: number, width: number, time: number, index: number, push: Vector3, ease: ((number) -> number)?, stop: (() -> boolean)?)
		local seen = { [c.character] = true }
		local steps = math.max(math.ceil(time / STEP), 3)
		local was = 0
		for i = 1, steps do
			if stop and stop() then return end
			local now = length * (if ease then ease(i / steps) else i / steps)
			api.eachTarget(CFrame.lookAlong(from, way) * CFrame.new(0, 2, -(was + now) / 2 - 1), Vector3.new(width, 15, now - was + 5), seen, function(target, humanoid, root)
				local side = way:Cross(UP)
				local off = (root.Position - from):Dot(side) -- the wings throw to both sides
				api.hit(c, { target = target, humanoid = humanoid, root = root }, index, (push + side * math.clamp(off / width * 2, -1, 1) * 0.8).Unit)
			end)
			was = now
			task.wait(time / steps)
		end
	end

	-- The hawk: out over the floor, turns over at the end, comes back over the same way. -------------------------------------
	function cast.wave(c, p)
		local from = c.origin.Position
		local length = math.max(clear(from, c.look, p.length), 14)
		api.send(c, { length = length })
		run(c, from, c.look, length, p.width, p.out, c.hit, c.look, Heroes.soar)
		task.wait(p.turn)
		local over = from + c.look * length
		run(c, over, -c.look, length, p.width, p.back, c.last, c.look * 0.4 + c.look:Cross(UP) * 0.1)
	end

	-- No air: everybody in the circle hangs still, then it comes back and knocks them together. ---------------------------------
	function cast.rain(c, p)
		api.send(c)
		task.wait(p.draw)
		local caught, seen = {}, {}
		for _, t in api.near(c, c.at, p.radius, p.most, true) do
			api.hit(c, t, c.hit, Vector3.zero)
			seen[t.target] = true
			if t.humanoid.Health > 0 and t.root.Parent and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) end
		end
		api.area(c, c.at, p.radius, c.hit, function() return Vector3.zero end, table.clone(seen)) -- bosses
		local still = p.time - p.clap
		api.hold(c, caught, p.time + 0.05, "float", function(t, i)
			local from = t.root.CFrame
			local out = CFrame.Angles(0, i / math.max(#caught, 1) * 2 * math.pi, 0) * c.look
			local up = from + UP * (2 + i % 3 * 0.5)
			t.out = out
			t.place = c.at + out * (if #caught > 1 then 1.6 else 0) + UP * 3.6
			return { { 0.35, up, "out" }, { still, up + UP * 0.7 }, { p.time, up.Rotation + t.place, "in" }, { p.time + 0.05, up.Rotation + t.place } }
		end)
		task.wait(p.time)
		for _, t in caught do
			api.letGo(c, t, c.last, t.out, t.place)
			seen[t.target] = true
		end
		local rest = { [c.character] = true }
		for _, t in caught do rest[t.target] = true end
		api.area(c, c.at, p.radius, c.last, nil, rest)
	end

	-- The blows in the sky. ----------------------------------------------------------------------------------------------------
	function cast.skill(c, p)
		local prey = nil
		for _, t in api.near(c, c.at, p.radius, 4, true) do prey = t break end
		if not prey or not free(c) then -- a boss, or nobody: one column of wind out of the floor
			api.send(c, { alone = true })
			api.area(c, c.at, p.radius, c.hit)
			task.wait(p.gap)
			api.area(c, c.at, p.radius, c.last)
			return
		end
		local ground = api.floorAt(prey.root.Position)
		local roof = workspace:Raycast(ground + UP * 4, UP * (p.high + 5), api.solid())
		local high = if roof then math.max(roof.Distance - 3, 5) else p.high
		local top = ground + UP * high
		api.hit(c, prey, c.hit, Vector3.zero)
		if prey.humanoid.Health <= 0 or not prey.root.Parent then
			api.send(c, { alone = true })
			return
		end
		local time = p.rise + p.count * p.gap + p.wind -- when he is driven down
		local all = time + p.drop
		local look = flat(ground - c.root.Position, c.look)
		local side = look:Cross(UP)
		local spots: { CFrame } = {}
		for i = 1, p.count do -- from behind, from the left, from the right, from below ...
			local angle = i * 2.51
			local out = CFrame.Angles(0, angle, 0) * -look
			local at = top + UP * (i - 1) * 0.8
			spots[i] = CFrame.lookAt(at + out * 4.2 + UP * (if i % 2 == 0 then 1.6 else -1.2), at)
		end
		local last = top + UP * (p.count * 0.8)
		local mine = { { p.rise * 0.35, c.root.CFrame }, { p.rise, spots[1], "out" } }
		for i = 1, p.count do
			local start = p.rise + (i - 1) * p.gap
			if i > 1 then table.insert(mine, { start + p.gap * 0.45, spots[i], "out" }) end
			table.insert(mine, { start + p.gap, spots[i] + spots[i].LookVector * 0.9 })
		end
		table.insert(mine, { time - 0.06, CFrame.lookAlong(last + UP * 5 - look * 1.5, look), "out" })
		table.insert(mine, { time, CFrame.lookAlong(last + UP * 4 - look, look) })
		table.insert(mine, { all, CFrame.lookAlong(ground + UP * 3.2 - look * 5, look), "in" })
		table.insert(mine, { all + 0.25, CFrame.lookAlong(ground + UP * 3 - look * 5, look) })
		local face = CFrame.lookAlong(Vector3.zero, -look)
		api.hold(c, { prey }, all + 0.05, "dangle", function(t)
			local his = { { p.rise, face + top, "out" } }
			for i = 1, p.count do table.insert(his, { p.rise + i * p.gap, face * CFrame.Angles(0, i * 1.3, 0) + top + UP * i * 0.8 + side * (if i % 2 == 0 then 0.7 else -0.7), "out" }) end
			table.insert(his, { time, face + last, "out" })
			table.insert(his, { all, face * CFrame.Angles(-1.4, 0, 0) + ground + UP * 1.6, "in" })
			table.insert(his, { all + 0.05, face * CFrame.Angles(-1.4, 0, 0) + ground + UP * 1.6 })
			t.place = ground + UP * 3
			return his
		end)
		local led = lead(c, all + 0.25, "skydance", mine)
		api.send(c, { target = prey.target, at = ground, top = top, spots = spots, last = last })
		task.wait(p.rise)
		for i = 1, p.count do
			task.wait(p.gap * 0.5)
			if prey.root.Parent and prey.target:GetAttribute("Held") and prey.humanoid.Health > 0 then
				api.drop(prey.humanoid) -- whoever is held cannot be hurt: only by this blow
				api.hit(c, prey, c.hit, Vector3.zero)
				if prey.humanoid.Health > 0 then api.shield(prey.humanoid, all) end
			end
			task.wait(p.gap * 0.5)
		end
		task.wait(p.wind + p.drop)
		api.letGo(c, prey, c.last, look, prey.place)
		api.area(c, ground, p.radius, c.last, nil, { [prey.target] = true })
		task.wait(0.22)
		if led then release(c) end
	end

	-- The wings: his own client moves him, the server looks whom he brushes and where he dives. ---------------------------------------
	local flights: { [Model]: any } = {}
	function cast.four(c, p)
		local owner = c.character
		local flight = { stop = false } :: any
		flights[owner] = flight
		owner:SetAttribute("Winging", true)
		api.send(c)
		local home, floor = c.origin.Position, api.floorAt(c.origin.Position).Y
		local ends, touched = os.clock() + p.time, {}
		while os.clock() < ends and not flight.stop and alive(c) and not owner:GetAttribute("Stunned") and not owner:GetAttribute("Held") and api.modeOf(owner) == "wind" do
			local at = c.root.Position
			if ((at - home) * FLAT).Magnitude > p.leash + 20 or at.Y > floor + p.high + 25 then break end -- nobody gets that far
			local skip = { [owner] = true }
			for target, till in touched do if till > os.clock() then skip[target] = true end end
			api.eachTarget(c.root.CFrame, Vector3.new(p.width, 6, 6), skip, function(target, humanoid, root)
				touched[target] = os.clock() + 1.2
				api.hit(c, { target = target, humanoid = humanoid, root = root }, c.hit, flat(root.Position - at, c.look))
			end)
			task.wait(STEP)
		end
		if flights[owner] == flight then flights[owner] = nil end
		local dive = flight.stop and free(c) and not owner:GetAttribute("Stunned")
		if not dive then
			owner:SetAttribute("Winging", nil)
			api.cue(c, "over")
			return
		end
		local at, look = c.root.Position, flat(c.root.CFrame.LookVector, c.look)
		local ground = api.floorAt(at)
		local meant = ground + look * math.clamp((at.Y - ground.Y) * 0.9, 8, 26)
		if typeof(flight.aim) == "Vector3" and flight.aim.Magnitude < 1e5 and ((flight.aim - at) * FLAT).Magnitude < p.sight then meant = flight.aim end
		local best, close = nil, 14
		for _, t in api.near(c, at, p.sight) do -- whoever is nearest to where he looks
			local far = ((t.root.Position - meant) * FLAT).Magnitude
			if far < close then best, close = t, far end
		end
		local goal = api.floorAt(if best then best.root.Position else Vector3.new(meant.X, at.Y, meant.Z))
		local way = goal + UP * 3 - at
		local wall = workspace:Raycast(at, way, api.solid())
		if wall and wall.Distance < way.Magnitude - 5 then goal = api.floorAt(wall.Position + wall.Normal * 2.5) end
		local time = math.clamp((goal - at).Magnitude / p.fall, 0.22, 0.5)
		local ahead = flat(goal - at, look)
		local stand = CFrame.lookAlong(goal + UP * 3, ahead)
		local steep = CFrame.lookAt(at, goal + UP * 2)
		local led = lead(c, time + p.wind + 0.35, "dive", { { p.wind, steep + UP * 3 - ahead * 1.5, "out" }, { p.wind + time, steep.Rotation:Lerp(stand.Rotation, 0.4) + stand.Position, "in" }, { p.wind + time + 0.06, stand }, { p.wind + time + 0.35, stand } })
		owner:SetAttribute("Winging", nil)
		if not led then
			api.cue(c, "over")
			return
		end
		api.cue(c, "dive", goal, time)
		task.wait(p.wind + time)
		api.area(c, goal, p.radius, c.last)
		task.wait(0.3)
		release(c)
	end
	function tools.dive(owner: Model, aim: any) -- the second press
		local flight = flights[owner]
		if flight then flight.stop, flight.aim = true, aim end
	end

	-- One finger. --------------------------------------------------------------------------------------------------------------------
	function cast.five(c, p)
		local prey = api.near(c, c.at, p.radius, 1)[1]
		if not prey or not free(c) then
			api.send(c, { alone = true })
			run(c, c.origin.Position, c.look, p.range, 10, 0.3, c.hit, c.look)
			return
		end
		local held = api.free(prey.target, prey.humanoid, prey.root)
		local at = prey.root.Position
		local look = flat(at - c.root.Position, c.look)
		local reach = p.arm + (prey.target:GetAttribute("Radius") or 0)
		local floor = api.floorAt(at)
		local foot = floor + UP * 3
		if math.abs(foot.Y - at.Y) > 3 then foot = at end
		local stand = CFrame.lookAlong(foot - look * reach, look)
		local far = clear(foot, look, p.far)
		local wall = far < p.far
		local over = foot + look * math.max(far - 0.5, 0)
		if held then
			api.hold(c, { prey }, p.still + p.fly + 0.05, "struck", function(t)
				local back = CFrame.lookAlong(foot, -look)
				t.place = over
				return {
					{ 0.08, back, "out" }, { p.still, back }, { p.still + p.fly * 0.55, back * CFrame.Angles(0.5, 0, 0) + look * math.max(far - 0.5, 0) * 0.62 + UP * 2.4 },
					{ p.still + p.fly, back * CFrame.Angles(1.2, 0, 0) + look * math.max(far - 0.5, 0), "out" }, { p.still + p.fly + 0.05, back + look * math.max(far - 0.5, 0) },
				}
			end)
		else
			api.bind(prey.target, prey.humanoid, p.still)
		end
		local led = lead(c, p.still + 0.55, "finger", { { p.step, stand, "out" }, { p.still + 0.55, stand } })
		api.send(c, { target = prey.target, stand = stand, foot = foot, over = over, wall = wall, held = held })
		task.wait(p.still)
		if held then
			local seen = { [c.character] = true, [prey.target] = true }
			local steps = math.ceil(p.fly / STEP)
			for i = 1, steps do -- whoever stands in his way is thrown over
				api.eachTarget(CFrame.lookAlong(foot, look) * CFrame.new(0, 1, -far * i / steps), Vector3.new(8, 11, far / steps + 5), seen, function(target, humanoid, root)
					api.hit(c, { target = target, humanoid = humanoid, root = root }, c.hit, look)
				end)
				task.wait(p.fly / steps)
			end
			api.letGo(c, prey, c.last, if wall then -look * 0.4 else look, over)
			api.cue(c, "crash", over)
		else
			api.hit(c, prey, c.last, look)
			run(c, foot, look, far, 9, p.fly, c.hit, look)
		end
		if led then release(c) end
	end

	-- Above the clouds. ---------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.SKY
		local look = flat(c.at - c.root.Position, c.look)
		local side = look:Cross(UP)
		local home = c.root.CFrame
		local ground = c.at :: Vector3
		api.shield(c.humanoid, s.rest + 0.3)
		api.send(c, { look = look })
		task.wait(s.gather)
		local caught, seen, told = {}, {}, {}
		for _, t in api.near(c, ground, p.radius, p.most, true) do
			seen[t.target] = true
			table.insert(caught, t)
			table.insert(told, t.target)
		end
		api.area(c, ground, p.radius, c.hit, function() return Vector3.zero end, table.clone(seen)) -- bosses stay on the floor
		local cloud = ground + UP * s.high
		local function after(t: number): number return t - s.gather end
		api.hold(c, caught, after(s.land) + 0.1, "skyfall", function(t, i)
			local from = t.root.CFrame
			local row = (i + 1) // 2
			local seat = cloud + look * (9 + row * 2.5 + i % 3) + side * ((if i % 2 == 0 then 1 else -1) * (row * 3.6 - (if #caught == 1 then 3.6 else 1.4))) + UP * (6 + i * 7 % 5 * 0.8)
			local back = CFrame.lookAlong(Vector3.zero, -look)
			local foot = api.floorAt(ground + CFrame.Angles(0, i * 2.4, 0) * look * (2 + i % 4 * 2)) + UP * 1.6
			t.place = foot + UP * 1.4
			t.out = flat(foot - ground, look)
			return {
				{ 0.3, from + UP * 3, "out" }, { after(s.pierce), back + ground:Lerp(seat, 0.8), "in" }, { after(s.calm), back + seat, "out" }, { after(s.fall), back * CFrame.Angles(0, 0.3 * (i % 3 - 1), 0) + seat + UP * 0.8 },
				{ after(s.land), back * CFrame.Angles(-1.3, 0, 0) + foot, "in" }, { after(s.land) + 0.1, back * CFrame.Angles(-1.3, 0, 0) + foot },
			}
		end)
		api.cue(c, "caught", told)
		local place = cloud - look * 9 + UP * 7
		local foot = api.floorAt(ground - look * math.min(p.radius * 0.7, math.max(((home.Position - ground) * FLAT).Magnitude, 8)))
		if math.abs(foot.Y - home.Position.Y) > 8 then foot = home.Position - UP * 3 end
		local stand = CFrame.lookAlong(foot + UP * 3, look)
		local face = CFrame.lookAlong(Vector3.zero, look)
		local led = lead(c, after(s.rest), "skylord", {
			{ 0.2, home, "out" }, { after(s.pierce), face + home.Position:Lerp(place, 0.85), "in" }, { after(s.calm), face + place + UP * 1.5, "out" }, { after(s.cut), face + place + UP * 2.2 }, { after(s.fall) + 0.1, face + place },
			{ after(s.land) + 0.12, face + stand.Position + UP * 26, "in" }, { after(s.rest) - 0.15, stand, "out" }, { after(s.rest), stand },
		})
		task.wait(after(s.land))
		local gone: { [Model]: boolean } = {}
		for _, t in caught do
			gone[t.target] = true
			api.letGo(c, t, c.last, t.out, t.place)
			api.kill(t.target, t.humanoid)
		end
		for _, t in api.near(c, ground, p.radius) do -- who stands where they come down
			if gone[t.target] or t.target == c.character then continue end
			api.hit(c, t, c.last, flat(t.root.Position - ground, look))
			api.kill(t.target, t.humanoid)
		end
		task.wait(s.rest - s.land)
		if led then release(c) end
	end
	return tools
end

return Gale
