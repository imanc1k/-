-- What the powers of the ice hero do to people: the wave he rides, the spears behind his back, the mirrors, the ball that rolls, the great sword, the finger snap.
-- Only the server uses this; the pictures are in FrostFX and SnapFX, all numbers in HeroData.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Frost = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
function Frost.bind(api: any)
	local tools = { cast = {} }
	local cast: { [string]: (any, any) -> () } = tools.cast :: any

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function lookNow(c: any): Vector3
		local look = c.root.CFrame.LookVector * FLAT
		return if look.Magnitude > 0.01 then look.Unit else c.look
	end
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

	-- The wave: his own client moves him, the server looks whom he runs over. ------------------------------------------------
	local rides: { [Model]: { stop: boolean } } = {}
	function cast.wave(c, p)
		local owner = c.character
		local ride = { stop = false }
		rides[owner] = ride
		owner:SetAttribute("Surfing", true)
		api.armor(c.humanoid, p.guard, p.time)
		api.send(c)
		local ends, seen = os.clock() + p.time, { [owner] = true }
		while os.clock() < ends and not ride.stop and alive(c) and not owner:GetAttribute("Stunned") and not owner:GetAttribute("Held") and api.modeOf(owner) == "ice" do
			local look = lookNow(c)
			api.eachTarget(CFrame.lookAlong(c.root.Position, look) * CFrame.new(0, -1, -2), Vector3.new(p.width, 16, 10), seen, function(target, humanoid, root)
				local side = (root.Position - c.root.Position) * FLAT
				api.hit(c, { target = target, humanoid = humanoid, root = root }, c.hit, if side.Magnitude > 0.5 then (side.Unit + look).Unit else look)
			end)
			task.wait(STEP)
		end
		if rides[owner] == ride then rides[owner] = nil end
		owner:SetAttribute("Surfing", nil)
		if not c.root.Parent then return end
		local look = lookNow(c)
		local place = api.floorAt(c.root.Position + look * 7)
		api.cue(c, "over", place, look)
		if not alive(c) then return end
		task.wait(0.16)
		api.area(c, place, p.radius, c.last)
	end
	function tools.jump(owner: Model) -- the second press: the wave breaks now
		if rides[owner] then rides[owner].stop = true end
	end

	-- The spears wait behind his back. --------------------------------------------------------------------------------------
	local racks: { [Model]: { cast: any, left: number, till: number } } = {}
	local function drop(owner: Model, rack: any)
		if racks[owner] ~= rack then return end
		racks[owner] = nil
		if owner.Parent then owner:SetAttribute("Spears", nil) end
		if rack.left > 0 then api.cue(rack.cast, "drop") end
	end
	function cast.rain(c, p)
		local owner = c.character
		if racks[owner] then drop(owner, racks[owner]) end
		local rack = { cast = c, left = p.count, till = os.clock() + p.stay }
		racks[owner] = rack
		owner:SetAttribute("Spears", p.count)
		api.send(c)
		while racks[owner] == rack do
			task.wait(0.2)
			if os.clock() > rack.till or not alive(c) or api.modeOf(owner) ~= "ice" then drop(owner, rack) end
		end
	end
	-- Sends one off. `aim`: what the client means, it is only a hint. Says no if there is none.
	function tools.throw(owner: Model, aim: any): boolean
		local rack = racks[owner]
		if not rack or not alive(rack.cast) then return false end
		local c, p = rack.cast, rack.cast.p
		local from, look = c.root.Position, lookNow(c)
		local meant = if typeof(aim) == "Vector3" and aim.Magnitude < 1e5 then (aim - from) * FLAT else look * 30
		if meant.Magnitude > p.sight then meant = meant.Unit * p.sight end
		local place = from + meant
		local goal = api.near(c, place, 9, 1)[1]
		if not goal then
			for _, t in api.near(c, from, p.sight) do
				local way = (t.root.Position - from) * FLAT
				if way.Magnitude < 1 or way.Unit:Dot(if meant.Magnitude > 1 then meant.Unit else look) > 0.75 then goal = t break end
			end
		end
		local at = api.floorAt(if goal then goal.root.Position else place)
		rack.left -= 1
		owner:SetAttribute("Spears", if rack.left > 0 then rack.left else nil)
		local last = rack.left == 0
		if last then racks[owner] = nil end
		api.cue(c, "fly", goal and goal.target, at, rack.left)
		task.delay(p.fly, function()
			if not c.root.Parent then return end
			if goal and goal.root.Parent then at = api.floorAt(goal.root.Position) end
			local way = (at - from) * FLAT
			way = if way.Magnitude > 1 then way.Unit else look
			api.area(c, at, if last then p.big else 3.2, if last then c.last else c.hit, function() return way end)
		end)
		return true
	end

	-- The mirrors: he flies from one to the next, always past the middle. -----------------------------------------------------
	function cast.skill(c, p)
		local prey = api.near(c, c.at, 11, 1)[1]
		local middle = if prey then api.floorAt(prey.root.Position) else c.at
		local back = (c.root.Position - middle) * FLAT
		local first = if back.Magnitude > 1 then back.Unit else -c.look
		local spots: { Vector3 } = {}
		for i = 1, p.count do
			local way = CFrame.Angles(0, (i - 1) / p.count * 2 * math.pi, 0) * first
			local far = clear(middle + UP * 3, way, p.ring)
			local foot = api.floorAt(middle + way * far)
			spots[i] = if math.abs(foot.Y - middle.Y) < 5 then foot else Vector3.new(foot.X, middle.Y, foot.Z)
		end
		local order, path, now = { 1 }, {}, p.rise - p.pause
		local function inside(i: number, to: number): CFrame
			local a, b = spots[i] + UP * 3.4, spots[to] + UP * 3.4
			local way = (b - a) * FLAT
			return CFrame.lookAlong(a, if way.Magnitude > 0.5 then way.Unit else -first)
		end
		for i = 1, p.count do order[i + 1] = (order[i] + 1) % p.count + 1 end -- a star: every second one
		table.insert(path, { now * 0.75, inside(1, order[2]), "out" })
		table.insert(path, { now + p.pause, inside(1, order[2]) })
		now += p.pause
		for i = 2, #order do
			local to = order[i]
			local seen = inside(order[i - 1], to)
			table.insert(path, { now + p.dash, seen.Rotation + spots[to] + UP * 3.4 })
			table.insert(path, { now + p.dash + p.pause, inside(to, order[i + 1] or order[2]) })
			now += p.dash + p.pause
		end
		local out = now + 0.2
		table.insert(path, { out, CFrame.lookAlong(spots[1] + UP * 3, -first), "out" })
		if not lead(c, out, "flit", path) then return end
		api.send(c, { at = middle, spots = spots, order = order, over = now })
		local function strike(index: number)
			for _, t in api.near(c, middle, p.radius) do
				if index == c.hit then api.bind(t.target, t.humanoid, p.dash + p.pause + 0.1) end
				api.hit(c, t, index, (t.root.Position - middle) * FLAT * 0.1)
			end
		end
		for _, t in api.near(c, middle, p.radius) do api.bind(t.target, t.humanoid, p.rise + p.dash) end
		task.wait(p.rise)
		for i = 1, p.count do
			task.wait(p.dash * 0.5)
			if i < p.count then strike(c.hit) end
			task.wait(p.dash * 0.5 + p.pause)
		end
		api.area(c, middle, p.radius + 1.5, c.last)
		task.wait(0.2)
		release(c)
	end

	-- The ball rolls straight on and takes along whom it meets. ----------------------------------------------------------------
	function cast.four(c, p)
		local from = c.root.Position
		local length = clear(from, c.look, p.length)
		local time = math.max(p.time * length / p.length, 0.3)
		local born = os.clock()
		api.send(c, { length = length, time = time })
		local caught: { any }, seen = {}, { [c.character] = true }
		local place = from
		repeat
			local k = math.min((os.clock() - born) / time, 1)
			local far = Heroes.roll(k)
			local radius = p.small + (p.big - p.small) * k
			place = api.floorAt(from + c.look * far * length)
			api.eachTarget(CFrame.new(place + UP * radius), Vector3.one * (radius * 2 + 2), seen, function(target, humanoid, root)
				local t = { target = target, humanoid = humanoid, root = root, far = 0 }
				api.hit(c, t, c.hit, c.look)
				if #caught >= p.most or humanoid.Health <= 0 or not root.Parent or not api.free(target, humanoid, root) then return end
				table.insert(caught, t)
				local angle = #caught * 2.4
				api.hold(c, { t }, (1 - k) * time + 0.3, "dangle", function()
					local out = Vector3.new(math.sin(angle) * 0.75, 0.55, math.cos(angle)).Unit
					return { ball = c.character, spot = out, along = out:Cross(UP).Unit }
				end)
			end)
			task.wait(STEP)
		until os.clock() - born >= time
		api.cue(c, "over", place)
		local ground = api.floorAt(place)
		for i, t in caught do
			local out = CFrame.Angles(0, i * 2.4, 0) * c.look
			local far = clear(ground + UP * 3, out, 3 + i % 2 * 2)
			seen[t.target] = true
			api.letGo(c, t, c.last, out, ground + out * far + UP * 3.2)
		end
		local rest: { [Model]: boolean } = { [c.character] = true }
		for _, t in caught do rest[t.target] = true end
		api.area(c, ground, p.radius, c.last, nil, rest)
	end

	-- The great sword: two cuts round him, the third opens the floor. ------------------------------------------------------------
	function cast.five(c, p)
		api.send(c)
		local function cut(way: number)
			if not alive(c) or c.character:GetAttribute("Stunned") then return end
			local look = lookNow(c)
			local side = Vector3.new(look.Z, 0, -look.X) * way -- to the left first
			for _, t in api.near(c, c.root.Position, p.reach) do
				local to = (t.root.Position - c.root.Position) * FLAT
				if to.Magnitude < 4 or to.Unit:Dot(look) > (if way > 0 then 0.1 else -2) then api.hit(c, t, c.hit, (look + side * 0.6).Unit) end
			end
		end
		task.wait(p.first)
		cut(1)
		task.wait(p.second - p.first)
		cut(-1)
		task.wait(p.third - p.second)
		if not alive(c) or c.character:GetAttribute("Stunned") then return end
		local look = lookNow(c)
		local from = c.root.Position
		api.cue(c, "slam", CFrame.lookAlong(from, look))
		local seen = { [c.character] = true }
		api.area(c, from + look * 7, 9, c.last, function() return look end, seen)
		local steps = 8
		for i = 1, steps do
			api.eachTarget(CFrame.lookAlong(from, look) * CFrame.new(0, 3, -6 - (i - 0.5) / steps * p.length), Vector3.new(p.width, 15, p.length / steps + 3), seen, function(target, humanoid, root)
				api.hit(c, { target = target, humanoid = humanoid, root = root }, c.last, look)
			end)
			task.wait(p.time / steps)
		end
	end

	-- The snap: everybody in the frost turns into a statue, he walks through them, and they break. ----------------------------------
	function cast.ult(c, p)
		local snap = Moves.SNAP
		local far = (c.at - c.root.Position) * FLAT
		local look = if far.Magnitude > 3 then far.Unit else c.look
		local enter = c.at - look * math.min(p.radius * 0.62, math.max(far.Magnitude, 0.1))
		local beyond = clear(c.at + UP * 3, look, p.beyond)
		local function stand(at: Vector3): CFrame return CFrame.lookAlong(api.floorAt(at) + UP * 3, look) end
		local goal = stand(c.at + look * beyond)
		if math.abs(goal.Y - c.root.Position.Y) > 6 then goal = stand(c.at) end
		api.shield(c.humanoid, p.time + p.after + 0.3)
		api.send(c, { look = look, goal = goal })
		task.wait(p.frost)
		local side = Vector3.new(-look.Z, 0, look.X)
		local caught, seen = {}, {}
		for _, t in api.near(c, c.at, p.radius, p.most, true) do
			seen[t.target] = true
			table.insert(caught, t)
		end
		api.area(c, c.at, p.radius, c.hit, function() return Vector3.zero end, seen) -- bosses
		api.hold(c, caught, snap.snap + 0.1, "statue", function(t, i) -- out of the way he will walk
			local aside = (t.root.Position - c.at):Dot(side)
			local move = if math.abs(aside) < p.lane then (if aside == 0 and i % 2 == 0 or aside < 0 then -p.lane else p.lane) - aside else 0
			local to = t.root.CFrame + side * move
			t.place = to.Position
			return { { 0.15, to, "out" } }
		end)
		local statues = {}
		for _, t in caught do table.insert(statues, t.target) end
		api.cue(c, "statues", statues)
		local led = lead(c, snap.rest, "snap", { { snap.glide, stand(enter), "out" }, { snap.walk, goal }, { snap.rest, goal } })
		task.wait(snap.snap)
		local gone = {}
		for _, t in caught do
			gone[t.target] = true
			local out = (t.place - c.at) * FLAT
			api.letGo(c, t, c.last, if out.Magnitude > 0.1 then out.Unit else look, t.place)
			api.kill(t.target, t.humanoid)
		end
		for _, t in api.near(c, c.at, p.radius) do -- who has run into the frost since
			if gone[t.target] or t.target == c.character then continue end
			local out = (t.root.Position - c.at) * FLAT
			api.hit(c, t, c.last, if out.Magnitude > 0.1 then out.Unit else look)
			api.kill(t.target, t.humanoid)
		end
		task.wait(p.after)
		if led then release(c) end
	end
	return tools
end

return Frost
