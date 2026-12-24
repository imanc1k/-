-- What the powers of the lightning hero do to people: the iron rod and the bolt that finds it, the three beats of the storm drums, the crooked dash, plus and minus, the cage, the run down a bolt.
-- Only the server uses this; the pictures are in StormFX and ThunderFX, all numbers in HeroData, the times of the ultimate in Moves.THUNDER.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Storm = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
-- Besides `cast`, the second presses; each says whether there was something to do: call(character), the bolt comes down into the rod; beat(character), the next beat of the drums (its number).
function Storm.bind(api: any)
	local tools = { cast = {} } :: any
	local cast: { [string]: (any, any) -> () } = tools.cast

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function ready(c: any): boolean return alive(c) and api.modeOf(c.character) == c.kind end
	local function lead(c: any, time: number, pose: string, path: any): boolean -- the hero himself goes a way of his own
		if not alive(c) or c.root.Anchored or c.character:GetAttribute("Held") or c.character:GetAttribute("Caged") then return false end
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
	local function can(t: any): boolean return t.humanoid.Health > 0 and t.root.Parent ~= nil and api.free(t.target, t.humanoid, t.root) end

	-- The rod: first it bites, then it waits for the bolt. ------------------------------------------------------------------------------------
	local rods: { [Model]: any } = {}
	function cast.wave(c, p)
		local character = c.character
		local prey = api.near(c, c.at, p.catch, 1)[1]
		local rod = { c = c, t = prey, at = if prey then api.floorAt(prey.root.Position) else c.at, set = false }
		rods[character] = rod
		character:SetAttribute("Rod", true)
		api.send(c, { target = prey and prey.target, at = rod.at })
		task.wait(p.fly)
		rod.set = true
		if prey and prey.humanoid.Health > 0 and prey.root.Parent then api.hit(c, prey, c.hit, flat(prey.root.Position - c.origin.Position, c.look)) end
		local ends = os.clock() + p.stay
		while os.clock() < ends and rods[character] == rod and ready(c) do task.wait(STEP) end
		if rods[character] ~= rod then return end -- the bolt has come, or there is a newer one
		rods[character] = nil
		character:SetAttribute("Rod", nil)
		api.cue(c, "out")
	end
	function tools.call(character: Model): boolean
		local rod = rods[character]
		if not rod or not rod.set or not ready(rod.c) then return false end
		local c, p = rod.c, rod.c.p
		rods[character] = nil
		character:SetAttribute("Rod", nil)
		api.cue(c, "call")
		task.delay(p.call, function()
			local t = rod.t
			local at = if t and t.root.Parent then api.floorAt(t.root.Position) else rod.at
			api.area(c, at, p.radius, c.last)
		end)
		return true
	end

	-- The drums: one pushes, two throws up, three strikes everybody who is in the air or on the floor. --------------------------------------------
	local bands: { [Model]: any } = {}
	local function drop(list: { any }) -- those who hang in the air fall again
		for _, t in list do
			if not t.root.Parent or not t.target:GetAttribute("Held") then continue end
			t.target:SetAttribute("Held", nil)
			api.drop(t.humanoid)
			t.root.Anchored = false
		end
		table.clear(list)
	end
	local function beat(band: any)
		local c, p = band.c, band.c.p
		local n = band.n
		band.n += 1
		band.till = os.clock() + p.stay
		c.character:SetAttribute("Drums", if n < 3 then n + 1 else nil)
		local at = api.floorAt(c.root.Position)
		local list = api.near(c, at, if n == 3 then p.sight else p.radius, if n == 3 then p.most else nil)
		local told = {}
		for _, t in list do table.insert(told, t.target) end
		api.cue(c, "beat", n, told)
		if n == 1 then
			for _, t in list do api.hit(c, t, c.hit, flat(t.root.Position - at, c.look)) end
		elseif n == 2 then
			for _, t in list do
				api.hit(c, t, c.hit, Vector3.zero)
				if can(t) then table.insert(band.up, t) end
			end
			api.hold(c, band.up, p.air, "tossed", function(t, i)
				local cf = t.root.CFrame
				local top = cf * CFrame.Angles(0.5, i, 0.3) + UP * (p.high + i % 3)
				return { { 0.3, top, "out" }, { p.air - 0.3, top + UP * 0.8 }, { p.air, cf, "in" } }
			end)
			local up = band.up
			task.delay(p.air, function() if bands[c.character] == band or #up > 0 then drop(up) end end)
		else
			task.wait(p.strike)
			drop(band.up)
			for _, t in list do
				if t.humanoid.Health > 0 and t.root.Parent then api.hit(c, t, c.last, flat(t.root.Position - at, c.look)) end
			end
		end
	end
	function tools.beat(character: Model): number?
		local band = bands[character]
		if not band or band.n > 3 or not ready(band.c) then return nil end
		local n = band.n
		task.spawn(beat, band)
		return n
	end
	function cast.rain(c, p)
		local band = { c = c, n = 1, till = os.clock() + p.stay, up = {} }
		bands[c.character] = band
		api.send(c)
		beat(band)
		while bands[c.character] == band and band.n <= 3 and os.clock() < band.till and ready(c) do task.wait(STEP) end
		if bands[c.character] ~= band then return end
		if band.n > 3 then task.wait(p.strike + 0.05) end
		bands[c.character] = nil
		c.character:SetAttribute("Drums", nil)
		drop(band.up)
		api.cue(c, "still")
	end

	-- The dash: from one to the next, past each of them. They only feel it when he stands. -------------------------------------------------------------
	function cast.skill(c, p)
		if not alive(c) or c.root.Anchored then return end
		local from = c.root.Position
		local points, list, seen = { from }, {}, {}
		local here, way = from, c.look
		while #list < p.most do
			local best = nil
			for _, t in api.near(c, here, p.jump) do
				if seen[t.target] or math.abs(t.root.Position.Y - from.Y) > 7 then continue end
				local to = (t.root.Position - here) * FLAT
				if #list == 0 and to.Magnitude > 2 and to.Unit:Dot(c.look) < 0.3 then continue end -- the first one stands in front of him
				if to.Magnitude > 0.5 and clear(here, to.Unit, to.Magnitude) < to.Magnitude - 1 then continue end
				best = t
				break
			end
			if not best then break end
			seen[best.target] = true
			table.insert(list, best)
			local to = flat(best.root.Position - here, way)
			local side = to:Cross(UP) * (if #list % 2 == 0 then 2.4 else -2.4) -- past him, not into him
			local spot = Vector3.new(best.root.Position.X, from.Y, best.root.Position.Z)
			spot += side + to * clear(spot, to, 3)
			way, here = to, spot
			table.insert(points, spot)
		end
		local rest = if #list == 0 then p.length else 9 -- alone he still goes a crooked way forward
		for i = 1, if #list == 0 then 3 else 1 do
			local bent = if #list == 0 then CFrame.Angles(0, ({ 0.55, -0.75, 0.3 })[i], 0) * c.look else way
			here += bent * clear(here, bent, if #list == 0 then rest / 2.7 else rest)
			way = bent
			table.insert(points, here)
		end
		local floor = api.floorAt(here)
		if math.abs(floor.Y + 3 - from.Y) < 6 then points[#points] = Vector3.new(here.X, floor.Y + 3, here.Z) end
		local path = {}
		for i = 2, #points do
			local face = flat(points[i] - points[i - 1], way)
			table.insert(path, { (i - 1) * p.leg, CFrame.lookAlong(points[i], face) })
		end
		local time = (#points - 1) * p.leg
		table.insert(path, { time + p.wait, path[#path][2] })
		local told = {}
		for _, t in list do
			table.insert(told, t.target)
			api.bind(t.target, t.humanoid, time + p.wait)
		end
		api.send(c, { points = points, list = told, time = time })
		local led = lead(c, time + p.wait, "streak", path)
		task.wait(time + p.wait)
		if led then release(c) end
		for i, t in list do
			if t.humanoid.Health > 0 and t.root.Parent then api.hit(c, t, c.last, flat(points[i + 2] and points[i + 2] - points[i + 1] or way, way)) end
		end
	end

	-- Plus and minus: whoever is marked flies to the others. ----------------------------------------------------------------------------------------------
	function cast.four(c, p)
		local list = api.near(c, c.at, p.radius, p.most)
		local told = {}
		for _, t in list do
			table.insert(told, t.target)
			api.hit(c, t, c.hit, Vector3.zero)
		end
		local middle = c.at
		if #list > 1 then
			middle = Vector3.zero
			for _, t in list do middle += t.root.Position / #list end
			middle = api.floorAt(middle)
		elseif #list == 1 then -- nobody else is there: an iron rod takes the other side
			local away = flat(list[1].root.Position - c.root.Position, c.look):Cross(UP)
			middle = api.floorAt(list[1].root.Position + away * clear(list[1].root.Position, away, 8))
		end
		api.send(c, { list = told, at = middle })
		task.wait(p.wait)
		local held = {}
		for _, t in list do if can(t) then table.insert(held, t) end end
		api.hold(c, held, p.pull + 0.12, "pinned", function(t, i)
			local out = flat(t.root.Position - middle, c.look)
			t.out = out
			t.place = middle + out * 2.4 + UP * 3
			local at = CFrame.lookAlong(middle + out * (if i % 2 == 0 then 1 else 0.7) + UP * (3.6 + i % 3 * 0.8), -out)
			return { { p.pull, at, "in" }, { p.pull + 0.12, at } }
		end)
		task.wait(p.pull)
		api.cue(c, "clash")
		task.wait(0.1)
		local seen: { [Model]: boolean } = {}
		for _, t in held do
			seen[t.target] = true
			api.letGo(c, t, c.last, t.out, t.place)
		end
		api.area(c, middle, 6, c.last, nil, seen)
	end

	-- The cage: inside one is safe from it, the wall itself hurts, both ways. -------------------------------------------------------------------------------
	function cast.five(c, p)
		local prey = api.near(c, c.at, 9, 1)[1]
		local at = if prey then api.floorAt(prey.root.Position) else c.at
		api.send(c, { at = at })
		task.wait(p.fall)
		local side: { [Model]: number }, rests: { [Model]: number } = {}, {}
		local ends = os.clock() + p.time
		while os.clock() < ends do
			local now = os.clock()
			for _, t in api.near(c, at, p.radius + 7) do
				local far = ((t.root.Position - at) * FLAT).Magnitude
				local was = side[t.target]
				side[t.target] = far
				local through = was and (was < p.radius) ~= (far < p.radius) or math.abs(far - p.radius) < 1.1
				if not through or now < (rests[t.target] or 0) or t.target:GetAttribute("Held") then continue end
				rests[t.target] = now + p.pause
				api.cue(c, "zap", t.target)
				api.hit(c, t, c.hit, Vector3.zero)
				api.slow(t.target, t.humanoid, 7, 1.2)
			end
			task.wait(STEP)
		end
		api.cue(c, "end")
		task.wait(p.shut)
		api.area(c, at, p.radius - 0.5, c.last)
	end

	-- Faster than thunder. ------------------------------------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.THUNDER
		local foot = api.floorAt(c.root.Position)
		local prey = api.near(c, c.at, 12, 1)[1]
		local at = if prey then api.floorAt(prey.root.Position) else c.at
		local look = flat(at - foot, c.look)
		local stand = api.floorAt(at - look * clear(at + UP * 3, -look, s.back) + UP * 3)
		if math.abs(stand.Y - at.Y) > 5 then stand = Vector3.new(stand.X, at.Y, stand.Z) end
		api.shield(c.humanoid, s.rest + 0.3)
		api.send(c, { at = at, look = look, stand = stand })
		task.wait(s.gather)
		local caught, told, giants = {}, {}, {}
		for _, t in api.near(c, at, p.radius) do
			if t.target == c.character then continue end
			if #caught < p.most and can(t) then table.insert(caught, t) elseif t.target:GetAttribute("Radius") then table.insert(giants, t) end
		end
		table.sort(caught, function(a, b) return (a.root.Position - at):Dot(look) > (b.root.Position - at):Dot(look) end) -- he comes from behind them
		for _, t in caught do table.insert(told, t.target) end
		local function after(t: number): number return t - s.gather end
		api.hold(c, caught, after(s.boom) + 0.05, "awed", function(t)
			local cf = CFrame.lookAlong(api.floorAt(t.root.Position) + UP * 3, flat(at + look * 9 - t.root.Position, look)) -- they look at the bolt
			t.place = cf.Position
			return { { 0.15, cf }, { after(s.boom) + 0.05, cf } }
		end)
		api.cue(c, "caught", told)
		-- up with the bolt, down on it, from one to the other, and he stands with his back to them
		local face = CFrame.lookAlong(at, look)
		local start = c.root.CFrame
		local path = { { after(s.rise), start + UP * 1.5, "out" }, { after(s.rise) + 0.1, CFrame.lookAlong((face * CFrame.new(Moves.trunk(0))).Position + UP * 2, -look) }, { after(s.run), CFrame.lookAlong((face * CFrame.new(Moves.trunk(0))).Position + UP * 3, -look) } }
		local STEPS = 16
		for i = 1, STEPS do
			local k = i / STEPS
			local a, b = face * Moves.trunk(k - 0.03), face * Moves.trunk(math.min(k + 0.03, 1))
			local down = (b - a).Unit
			local top = (UP * 0.55 - look).Unit -- his feet are on the side that looks at the camera
			top = (top - down * top:Dot(down)).Unit
			table.insert(path, { after(s.run + (s.touch - s.run) * k ^ 0.75), CFrame.lookAlong(face * Moves.trunk(k) + top * 3.4, down, top) })
		end
		local last = at + look * 5
		for i, t in caught do
			local spot = t.root.Position
			local way = flat(spot - last, -look)
			local by = Vector3.new(spot.X, foot.Y + 3, spot.Z) + way:Cross(UP) * (if i % 2 == 0 then 1.9 else -1.9)
			local when = after(Moves.touches(i, #caught))
			table.insert(path, { when, CFrame.lookAlong(by, way) })
			last = spot
		end
		local rest = CFrame.lookAlong(stand + UP * 3, -look)
		table.insert(path, { after(s.last), rest, "out" })
		table.insert(path, { after(s.rest), rest })
		local led = lead(c, after(s.rest), "thunder", path)
		task.wait(after(s.flash))
		for _, t in giants do api.hit(c, t, c.hit, Vector3.zero) end
		task.wait(s.boom - s.flash)
		for _, t in caught do
			api.letGo(c, t, c.last, Vector3.zero, t.place)
			api.kill(t.target, t.humanoid)
		end
		for _, t in giants do if t.root.Parent then api.hit(c, t, c.last, flat(t.root.Position - at, look)) end end
		task.wait(s.rest - s.boom)
		if led then release(c) end
	end
	return tools
end

return Storm
