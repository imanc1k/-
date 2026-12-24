-- What the powers of the earth hero do to people: the slab that scoops them up, the floor that folds, the way under the ground, the golem that repeats his blows, the weight, the canyon.
-- Only the server uses this; the pictures are in StoneFX and CanyonFX, all numbers in HeroData, the times of the ultimate in Moves.CANYON.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Stone = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
-- Besides `cast`: surface(character), the second press under the ground; echo(character, index), the golem strikes after him.
function Stone.bind(api: any)
	local tools = { cast = {} } :: any
	local cast: { [string]: (any, any) -> () } = tools.cast

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function lead(c: any, time: number, pose: string, path: any): boolean -- the hero himself stands or goes a way of his own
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
	-- Another speed for a while; gives back what ends it.
	local function speed(humanoid: Humanoid, value: number): () -> ()
		local was = humanoid:GetAttribute("Speed")
		humanoid:SetAttribute("Speed", value)
		api.pace(humanoid)
		return function()
			if not humanoid.Parent or humanoid:GetAttribute("Speed") ~= value then return end -- he has become another hero meanwhile
			humanoid:SetAttribute("Speed", was)
			api.pace(humanoid)
		end
	end

	-- The slab flies off, takes everybody along whom it meets, and breaks at the end. ------------------------------------------------------
	function cast.wave(c, p)
		local from = c.root.Position
		local length = clear(from, c.look, p.length)
		local time = math.max(p.time * length / p.length, 0.15)
		api.send(c, { length = length, time = time })
		local side = c.look:Cross(UP)
		local caught: { any }, seen: { [Model]: boolean } = {}, { [c.character] = true }
		local born = os.clock()
		repeat
			local k = math.min((os.clock() - born) / time, 1)
			local at = from + c.look * (2 + (length - 2) * k)
			api.eachTarget(CFrame.lookAlong(at + UP, c.look), Vector3.new(p.width, 11, 7), seen, function(target, humanoid, root)
				local t = { target = target, humanoid = humanoid, root = root, far = 0 }
				api.hit(c, t, c.hit, c.look)
				if #caught >= p.most or humanoid.Health <= 0 or not root.Parent or not api.free(target, humanoid, root) then return end
				table.insert(caught, t)
				local aside = math.clamp((root.Position - from):Dot(side), -3.6, 3.6)
				local floor = api.floorAt(from + c.look * length + UP * 2)
				t.place = floor + side * aside + UP * 3.4 + c.look * 1.6
				api.hold(c, { t }, (1 - k) * time + 0.05, "pinned", function()
					local face = CFrame.lookAlong(Vector3.zero, -c.look)
					return { { (1 - k) * time + 0.01, face + t.place } }
				end)
			end)
			task.wait(STEP)
		until k >= 1
		local ground = api.floorAt(from + c.look * length)
		api.cue(c, "break", ground)
		local rest: { [Model]: boolean } = {}
		for _, t in caught do
			rest[t.target] = true
			api.letGo(c, t, c.last, c.look, t.place)
		end
		api.area(c, ground, p.big, c.last, nil, rest)
	end

	-- Both halves of the floor stand up and meet. While it only trembles one can still leave. ------------------------------------------------
	function cast.rain(c, p)
		api.send(c)
		task.wait(p.fold)
		local caught = api.near(c, c.at, p.radius, p.most, true)
		local seen: { [Model]: boolean }, told = {}, {}
		for _, t in caught do
			seen[t.target] = true
			table.insert(told, t.target)
			api.hit(c, t, c.hit, Vector3.zero)
		end
		api.area(c, c.at, p.radius, c.hit, function() return Vector3.zero end, table.clone(seen))
		local held = {}
		for _, t in caught do if t.humanoid.Health > 0 and t.root.Parent and api.free(t.target, t.humanoid, t.root) then table.insert(held, t) end end
		api.hold(c, held, p.shut + p.stay + 0.05, "squeezed", function(t, i)
			local along = (i - (#held + 1) / 2) * 3
			t.place = c.at + c.look * along + UP * 3
			local cf = CFrame.lookAlong(t.place + UP * 0.6, c.look:Cross(UP))
			return { { p.shut, cf, "in" }, { p.shut + p.stay + 0.05, cf } }
		end)
		task.wait(p.shut)
		api.cue(c, "shut", told)
		task.wait(p.stay)
		api.cue(c, "open")
		local side = c.look:Cross(UP)
		for i, t in held do
			local way = if i % 2 == 0 then side else -side
			api.letGo(c, t, c.last, way, t.place + way * 2.4)
		end
		api.area(c, c.at, p.radius, c.last, nil, seen)
	end

	-- Under the ground: nobody can touch him there, but everybody sees the mound. ---------------------------------------------------------------
	local below: { [Model]: boolean } = {} -- true: he wants to come out
	function tools.surface(character: Model)
		if below[character] ~= nil then below[character] = true end
	end
	function cast.skill(c, p)
		if not alive(c) or c.root.Anchored then return end
		local character = c.character
		below[character] = false
		character:SetAttribute("Burrowed", true)
		api.shield(c.humanoid, p.time + p.leap + 0.2)
		local back = speed(c.humanoid, p.speed)
		api.send(c)
		local ends = os.clock() + p.time
		while os.clock() < ends and not below[character] and alive(c) do task.wait(STEP) end
		below[character] = nil
		character:SetAttribute("Burrowed", nil)
		back()
		if not alive(c) then
			api.cue(c, "leap", c.at)
			return
		end
		local floor = api.floorAt(c.root.Position)
		api.cue(c, "leap", floor)
		local stand = CFrame.lookAlong(floor + UP * 3, flat(c.root.CFrame.LookVector, c.look))
		local led = lead(c, p.leap, "erupt", { { 0.01, stand - UP * 2 }, { 0.26, stand + UP * 9, "out" }, { 0.38, stand + UP * 9 }, { p.leap - 0.06, stand, "in" }, { p.leap, stand } })
		api.area(c, floor, p.radius, c.hit)
		task.wait(p.leap)
		if led then release(c) end
	end

	-- The golem takes the blows until it breaks, and strikes where he strikes. --------------------------------------------------------------------
	local golems: { [Model]: any } = {}
	function tools.echo(character: Model, index: number)
		local g = golems[character]
		if not g or not alive(g.c) then return end
		local c, p = g.c, g.p
		local floor = api.floorAt(c.root.Position)
		local spot = floor + flat(c.root.CFrame.LookVector, c.look) * p.reach
		api.cue(c, "punch", index, spot)
		task.wait(p.late)
		if golems[character] ~= g or not alive(c) then return end
		api.area(c, spot, p.radius, if index == Moves.COMBO then c.last else c.hit)
	end
	function cast.four(c, p)
		local g = { c = c, p = p, broken = false }
		golems[c.character] = g
		c.character:SetAttribute("Golem", true)
		local back = speed(c.humanoid, (c.humanoid:GetAttribute("Speed") or 16) * p.slow)
		api.barrier(c.humanoid, p.hold, p.time, function(left)
			if left <= 0 then g.broken = true else api.cue(c, "crack", left / p.hold) end
		end)
		api.send(c)
		local ends = os.clock() + p.time
		while os.clock() < ends and not g.broken and alive(c) and api.modeOf(c.character) == c.kind do task.wait(STEP) end
		golems[c.character] = nil
		c.character:SetAttribute("Golem", nil)
		api.barrier(c.humanoid)
		back()
		api.cue(c, "fall", g.broken)
	end

	-- A weight lies on them; at the end the floor throws them off. ------------------------------------------------------------------------------------
	function cast.five(c, p)
		local caught = api.near(c, c.at, p.radius, p.most, true)
		local seen: { [Model]: boolean }, told, held = {}, {}, {}
		for _, t in caught do
			seen[t.target] = true
			table.insert(told, t.target)
			api.hit(c, t, c.hit, Vector3.zero)
			if t.humanoid.Health > 0 and t.root.Parent and api.free(t.target, t.humanoid, t.root) then table.insert(held, t) end
		end
		api.area(c, c.at, p.radius, c.hit, function() return Vector3.zero end, table.clone(seen))
		api.send(c, { list = told })
		api.hold(c, held, p.time + 0.05, "pressed", function(t)
			local floor = api.floorAt(t.root.Position)
			t.place = floor + UP * 3
			local down = CFrame.lookAlong(floor + UP * 0.75, flat(t.root.CFrame.LookVector, -c.look))
			return { { 0.22, down, "in" }, { p.time + 0.05, down } }
		end)
		task.wait(p.time)
		for _, t in held do api.letGo(c, t, c.last, flat(t.place - c.at, c.look) * 0.4, t.place) end
		api.area(c, c.at, p.radius, c.last, nil, seen)
	end

	-- The canyon. -----------------------------------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.CANYON
		local foot = api.floorAt(c.root.Position)
		local look = flat(c.at - c.root.Position, c.look)
		local side = look:Cross(UP)
		local far = clear(foot + UP * 4, look, s.start + s.length)
		local length = math.clamp(far - s.start, 18, s.length)
		local middle = foot + look * (s.start + length / 2)
		api.shield(c.humanoid, s.rest + 0.3)
		api.send(c, { look = look, foot = foot, length = length })
		task.wait(s.gather)
		local function inside(t: any): (boolean, number, number) -- everybody in front of him
			local way = t.root.Position - foot
			local along, aside = way:Dot(look), way:Dot(side)
			local wide = p.radius + (t.target:GetAttribute("Radius") or 0)
			return along > 1.5 and along < s.start + length + 1 and math.abs(aside) < wide and math.abs(way.Y) < 14, along, aside
		end
		local caught, told, seen, giants = {}, {}, {}, {}
		for _, t in api.near(c, middle, length / 2 + 12, nil, true) do
			local yes, along, aside = inside(t)
			if not yes or #caught >= p.most then continue end
			t.along, t.aside = along, aside
			seen[t.target] = true
			table.insert(caught, t)
		end
		table.sort(caught, function(a, b) return a.along < b.along end)
		for _, t in caught do table.insert(told, t.target) end
		for _, t in api.near(c, middle, length / 2 + 12) do -- bosses do not fall, but the walls hit them
			if not seen[t.target] and inside(t) then table.insert(giants, t) end
		end
		for _, t in giants do api.hit(c, t, c.hit, Vector3.zero) end
		local function after(t: number): number return t - s.gather end
		local stand = CFrame.lookAlong(foot + UP * 3, look)
		local function way(t: any, i: number, clings: boolean): any
			local along = math.clamp(t.along, s.start + 3, s.start + length - 4)
			local k = (along - s.start) / length
			local hand = if t.aside < 0 then -1 else 1
			local edge = Moves.gape(k)
			local line = foot + look * along
			t.place = line + side * hand * 6 + UP * 3 -- where an immortal one finds himself afterwards
			local at = foot + look * t.along + side * t.aside + UP * 3
			local face = t.root.CFrame.Rotation
			if clings then
				local rim = CFrame.lookAlong(line + side * hand * (edge - 1.1) - UP * 2.6, side * hand)
				local low = rim.Rotation * CFrame.Angles(1.1, 0, 0.5) + line + side * hand * 1.5 - UP * (s.deep - 9)
				return { { 0.1, face + at }, { after(s.open), face + at }, { after(s.open) + 0.4, rim, "in" }, { after(s.slip), rim }, { after(s.down) + 0.15, low, "in" }, { after(s.shut) + 0.1, low } }
			end
			local drop = s.open + 0.12 + 0.3 * k
			local lip = line + side * t.aside * 0.6 + UP * 2.4
			local low = line + side * math.clamp(t.aside * 0.4, -3, 3) - UP * (s.deep - 6 - i % 3 * 3)
			local turned = face * CFrame.Angles(0.8 + i % 2 * 0.6, i * 0.7, 0.6 * hand)
			return { { 0.1, face + at }, { after(drop), face + at }, { after(drop) + 0.22, face * CFrame.Angles(0.25, 0, 0) + lip }, { after(s.down), turned + low, "in" }, { after(s.shut) + 0.1, turned + low - UP } }
		end
		local first, others = {}, {}
		for i, t in caught do table.insert(if i == 1 then first else others, t) end
		api.hold(c, first, after(s.shut) + 0.1, "cling", function(t) return way(t, 1, true) end)
		api.hold(c, others, after(s.shut) + 0.1, "abyss", function(t, i) return way(t, i, false) end)
		api.cue(c, "caught", told)
		local led = lead(c, after(s.rest), "canyon", { { 0.12, stand, "out" }, { after(s.rest), stand } })
		task.wait(after(s.shut))
		for _, t in caught do
			api.letGo(c, t, c.last, Vector3.zero, t.place)
			api.kill(t.target, t.humanoid)
		end
		for _, t in api.near(c, middle, length / 2 + 12) do -- who has walked over it meanwhile
			if seen[t.target] or t.target == c.character or not inside(t) then continue end
			api.hit(c, t, c.last, Vector3.zero)
			api.kill(t.target, t.humanoid)
		end
		task.wait(s.rest - s.shut)
		if led then release(c) end
	end
	return tools
end

return Stone
