-- What the powers of the light hero do to people: the seven rays out of the prism, the glass feathers that come home again, the three dashes that close a figure, the scales, the wall of stained glass,
-- the cut through the shadows.
-- Only the server uses this; the pictures are in DawnFX and DuskFX, all numbers in HeroData, the times of the ultimate in Moves.DUSK.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Dawn = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
-- Besides `cast`, the second presses; each says whether there was something to do: recall(character), the feathers fly home; dash(character, way), the next line; shatter(character), the glass flies.
function Dawn.bind(api: any)
	local tools = { cast = {} } :: any
	local cast: { [string]: (any, any) -> () } = tools.cast

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function ready(c: any): boolean return alive(c) and api.plays(c.character, c.kind) end
	local function free(c: any): boolean return alive(c) and not c.root.Anchored and not c.character:GetAttribute("Held") and not c.character:GetAttribute("Caged") end
	local function lead(c: any, time: number, pose: string, path: any): boolean -- the hero himself goes a way of his own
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
	local function strong(c: any, t: any, index: number, way: Vector3, boost: number) -- a blow with a strength of its own
		if t.humanoid.Health > 0 and t.root.Parent then api.applyHit(c.character, t.target, t.humanoid, t.root, way, index, c.kind, boost) end
	end
	local function off(place: Vector3, a: Vector3, b: Vector3): number -- how far it is from the line between two places, seen from above
		local way, to = (b - a) * FLAT, (place - a) * FLAT
		local k = if way.Magnitude > 0.01 then math.clamp(to:Dot(way) / way:Dot(way), 0, 1) else 0
		return (to - way * k).Magnitude
	end
	local function touching(c: any, a: Vector3, b: Vector3, width: number): { any } -- everybody on the line
		local list = {}
		for _, t in api.near(c, (a + b) / 2, ((b - a) * FLAT).Magnitude / 2 + width) do
			if off(t.root.Position, a, b) <= width + (t.target:GetAttribute("Radius") or 0) then table.insert(list, t) end
		end
		return list
	end

	-- The prism: every ray looks for somebody itself. -------------------------------------------------------------------------------------------
	function cast.wave(c, p)
		local prism = c.origin.Position + c.look * clear(c.origin.Position, c.look, p.out) + UP * 1.2
		local list = api.near(c, c.at, p.radius, p.count)
		local got: { [any]: number }, plan, told = {}, {}, {}
		for i = 1, p.count do
			local t = if #list > 0 then list[(i - 1) % #list + 1] else nil
			if t and (got[t] or 0) >= p.most then t = nil end
			if t then got[t] = (got[t] or 0) + 1 end
			plan[i] = t or false
			told[i] = if t then t.target else c.at + CFrame.Angles(0, (i - (p.count + 1) / 2) * 0.3, 0) * c.look * 8 -- into the floor
		end
		api.send(c, { prism = prism, list = told })
		task.wait(p.split)
		for i = 1, p.count do
			local t = plan[i]
			if t then task.delay(p.fly, strong, c, t, if i <= #list then c.last else c.hit, flat(t.root.Position - prism, c.look), 1) end
			task.wait(p.gap)
		end
	end

	-- The feathers: a fan forward, they stay in the floor, and all come home through whoever stands there. ----------------------------------------------
	local fans: { [Model]: any } = {}
	local function home(fan: any)
		local c, p = fan.c, fan.c.p
		fans[c.character] = nil
		c.character:SetAttribute("Plumes", nil)
		api.cue(c, "home")
		local count: { [Model]: number } = {}
		for _, spot in fan.spots do
			for _, t in touching(c, spot, c.root.Position, p.wide) do
				count[t.target] = (count[t.target] or 0) + 1
				if count[t.target] > p.back then continue end
				local far = ((t.root.Position - spot) * FLAT).Magnitude / math.max(((c.root.Position - spot) * FLAT).Magnitude, 1)
				task.delay(p.fly * math.clamp(far, 0.1, 1), function()
					if t.root.Parent and c.root.Parent then strong(c, t, c.last, flat(c.root.Position - t.root.Position, c.look), 1) end
				end)
			end
		end
	end
	function tools.recall(character: Model): boolean
		local fan = fans[character]
		if not fan or not fan.set or not ready(fan.c) then return false end
		home(fan)
		return true
	end
	function cast.rain(c, p)
		local from = c.root.Position
		local spots = {}
		for i = 1, p.count do
			local way = CFrame.Angles(0, math.rad(p.angle * ((i - 1) / (p.count - 1) - 0.5)), 0) * c.look
			local far = clear(from, way, p.length * (if i % 2 == 0 then 1 else 0.82))
			spots[i] = api.floorAt(from + way * math.max(far, 2))
		end
		local fan = { c = c, spots = spots, set = false }
		fans[c.character] = fan
		c.character:SetAttribute("Plumes", true)
		api.send(c, { spots = spots })
		local count: { [Model]: number } = {}
		for _, spot in spots do
			for _, t in touching(c, from, spot, p.wide) do
				count[t.target] = (count[t.target] or 0) + 1
				if count[t.target] > p.most then continue end
				task.delay(p.time * math.clamp(t.far / p.length + 0.2, 0.1, 1), strong, c, t, c.hit, flat(t.root.Position - from, c.look), 1)
			end
		end
		task.wait(p.time)
		fan.set = true
		local ends = os.clock() + p.stay
		while os.clock() < ends and fans[c.character] == fan and ready(c) do task.wait(STEP) end
		if fans[c.character] ~= fan then return end -- they are home already, or there are newer ones
		fans[c.character] = nil
		c.character:SetAttribute("Plumes", nil)
		api.cue(c, "out")
	end

	-- Three dashes. Every one leaves a line that burns, the last one lights up what lies between them. --------------------------------------------------------
	local drawn: { [Model]: any } = {}
	local function hull(points: { Vector3 }): { Vector3 } -- the outline round some places, seen from above
		local list = table.clone(points)
		table.sort(list, function(a, b) return if a.X == b.X then a.Z < b.Z else a.X < b.X end)
		local function side(a: Vector3, b: Vector3, o: Vector3): number return (b.X - a.X) * (o.Z - a.Z) - (b.Z - a.Z) * (o.X - a.X) end
		local out: { Vector3 } = {}
		for turn = 1, 2 do
			local first = #out
			for i = 1, #list do
				local spot = if turn == 1 then list[i] else list[#list + 1 - i]
				while #out >= first + 2 and side(out[#out - 1], out[#out], spot) <= 0 do table.remove(out) end
				table.insert(out, spot)
			end
			table.remove(out)
		end
		return out
	end
	local function inside(edge: { Vector3 }, place: Vector3): boolean
		if #edge < 3 then return false end
		for i, a in edge do
			local b = edge[i % #edge + 1]
			if (b.X - a.X) * (place.Z - a.Z) - (b.Z - a.Z) * (place.X - a.X) < 0 then return false end
		end
		return true
	end
	local function leg(figure: any, look: Vector3): boolean
		local c, p = figure.c, figure.c.p
		if not free(c) then return false end
		local from = c.root.Position
		local start = figure.points[1]
		local far = clear(from, look, p.length)
		if #figure.points == 3 then -- the last line finds its way back to the first place when he roughly looks there
			local to = (start - from) * FLAT
			if to.Magnitude > 4 and to.Magnitude < p.length * 1.7 and to.Unit:Dot(look) > 0.35 and clear(from, to.Unit, to.Magnitude) > to.Magnitude - 0.5 then look, far = to.Unit, to.Magnitude end
		end
		local floor = api.floorAt(from + look * far)
		local goal = Vector3.new(floor.X, if math.abs(floor.Y + 3 - from.Y) < 6 then floor.Y + 3 else from.Y, floor.Z)
		table.insert(figure.points, goal)
		figure.till = os.clock() + p.stay
		local n = #figure.points - 1
		c.character:SetAttribute("Lines", if n < 3 then n + 1 else nil)
		api.cue(c, "line", from, goal)
		local face = CFrame.lookAlong(goal, look)
		local led = lead(c, p.time + 0.04, "flit", { { p.time, face }, { p.time + 0.04, face } })
		task.delay(p.time + 0.05, function()
			if not led then return end
			release(c)
			api.stun(c.character, c.humanoid, 0) -- the next press may come at once
		end)
		for _, t in touching(c, from, goal, p.wide) do
			figure.rests[t.target] = os.clock() + p.pause
			task.delay(p.time * math.clamp(((t.root.Position - from) * FLAT).Magnitude / math.max(far, 1), 0, 1), strong, c, t, c.hit, look, 1)
		end
		return true
	end
	function tools.dash(character: Model, way: any): boolean
		local figure = drawn[character]
		if not figure or #figure.points > 3 or os.clock() < figure.next or not ready(figure.c) then return false end
		local look = figure.c.root.CFrame.LookVector
		if typeof(way) == "Vector3" and way.X == way.X and way.Z == way.Z and math.abs(way.X) + math.abs(way.Z) < 3 then look = flat(way, look) end
		figure.next = os.clock() + figure.c.p.time + 0.08
		return leg(figure, flat(look, figure.c.look))
	end
	function cast.skill(c, p)
		if not free(c) then return end
		local figure = { c = c, points = { c.root.Position }, rests = {}, till = 0, next = os.clock() + p.time + 0.08 } :: any
		drawn[c.character] = figure
		api.send(c, { at = api.floorAt(c.root.Position) })
		if not leg(figure, c.look) then
			drawn[c.character] = nil
			return
		end
		while drawn[c.character] == figure and #figure.points < 4 and os.clock() < figure.till and ready(c) do -- the lines burn whoever steps on them
			local now = os.clock()
			for i = 1, #figure.points - 1 do
				for _, t in touching(c, figure.points[i], figure.points[i + 1], 1.4) do
					if now < (figure.rests[t.target] or 0) then continue end
					figure.rests[t.target] = now + p.pause
					strong(c, t, c.hit, Vector3.zero, 0.5)
				end
			end
			task.wait(STEP)
		end
		if drawn[c.character] ~= figure then return end
		if #figure.points < 4 then
			drawn[c.character] = nil
			c.character:SetAttribute("Lines", nil)
			api.cue(c, "out")
			return
		end
		task.wait(p.time + p.wait)
		drawn[c.character] = nil
		local edge, middle = hull(figure.points), Vector3.zero
		for _, spot in figure.points do middle += spot / #figure.points end
		middle = api.floorAt(middle)
		api.cue(c, "flare", edge, middle)
		for _, t in api.near(c, middle, p.length * 1.8) do
			local caught = inside(edge, t.root.Position)
			for i = 1, #figure.points - 1 do caught = caught or off(t.root.Position, figure.points[i], figure.points[i + 1]) < p.wide end
			if caught then strong(c, t, c.last, flat(t.root.Position - middle, c.look), 1) end
		end
	end

	-- The scales: whatever he does to that enemy is weighed for a while, then the pan comes down. -----------------------------------------------------------------
	function cast.four(c, p)
		local t = api.near(c, c.at, p.radius, 1)[1]
		api.send(c, { target = t and t.target })
		if not t then return api.missed(c) end
		local sum = 0
		local function count(attacker: Model, damage: number)
			if attacker ~= c.character and api.ownerOf(attacker) ~= c.character then return end
			sum += damage
			api.cue(c, "weight", math.min(sum / p.full, 1))
		end
		task.wait(0.25)
		api.weigh(t.humanoid, count)
		api.hit(c, t, c.hit, Vector3.zero)
		local ends = os.clock() + p.time
		while os.clock() < ends and t.humanoid.Health > 0 and t.root.Parent and alive(c) do task.wait(STEP) end
		api.weigh(t.humanoid, nil, count)
		if t.humanoid.Health <= 0 or not t.root.Parent or not alive(c) then
			api.cue(c, "out")
			return
		end
		api.cue(c, "drop", math.min(sum / p.full, 1))
		task.wait(p.fall)
		strong(c, t, c.last, flat(t.root.Position - c.root.Position, c.look), 1 + math.min(sum / p.full, 1) * p.more)
	end

	-- The stained glass: a wall goes before him, takes what comes from there, and flies apart. ----------------------------------------------------------------------
	local walls: { [Model]: any } = {}
	function tools.shatter(character: Model): boolean
		local wall = walls[character]
		if not wall or not wall.set or wall.stop or not ready(wall.c) then return false end
		wall.stop = true
		return true
	end
	function cast.five(c, p)
		local wall = { c = c, set = false, stop = false }
		walls[c.character] = wall
		c.character:SetAttribute("Glazed", true)
		api.send(c)
		local left = p.left
		local function front(attacker: Model): boolean
			local root = attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
			local way = if root then (root.Position - c.root.Position) * FLAT else Vector3.zero
			return way.Magnitude < 0.5 or way.Unit:Dot(flat(c.root.CFrame.LookVector, c.look)) > 0.15
		end
		api.barrier(c.humanoid, p.left, p.time, function(rest: number)
			left = math.max(rest, 0)
			api.cue(c, "crack", 1 - left / p.left)
			if left <= 0 then wall.stop = true end
		end, front)
		local ends = os.clock() + p.time
		while os.clock() < ends and not wall.stop and ready(c) do
			if os.clock() > ends - p.time + 0.3 then wall.set = true end
			task.wait(STEP)
		end
		if walls[c.character] == wall then
			walls[c.character] = nil
			c.character:SetAttribute("Glazed", nil)
			api.barrier(c.humanoid)
		end
		if not alive(c) then
			api.cue(c, "out")
			return
		end
		local look, from = flat(c.root.CFrame.LookVector, c.look), c.root.Position
		local list, told = {}, {}
		for _, t in api.near(c, from + look * p.reach * 0.45, p.reach * 0.65) do
			local way = (t.root.Position - from) * FLAT
			if #list < p.most and (way.Magnitude < 4 or way.Unit:Dot(look) > 0.45) then
				table.insert(list, t)
				table.insert(told, t.target)
			end
		end
		local power = 1 - left / p.left
		api.cue(c, "shatter", CFrame.lookAlong(from, look), told, power)
		task.wait(p.fly)
		for _, t in list do strong(c, t, c.hit, flat(t.root.Position - from, look), 1 + power * p.more) end
	end

	-- The cut shadow. ----------------------------------------------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.DUSK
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
			if #caught < p.most and t.humanoid.Health > 0 and t.root.Parent and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) elseif t.target:GetAttribute("Radius") then table.insert(giants, t) end
		end
		local function after(t: number): number return t - s.gather end
		api.hold(c, caught, after(s.fall) + 0.05, "dazzled", function(t)
			local spot = t.root.Position
			local short = s.line + 6 - (spot - stand):Dot(look) -- all of them stand behind the line, the shadow has to cross it
			if short > 0 then spot += look * clear(spot, look, short) end
			local cf = CFrame.lookAlong(api.floorAt(spot) + UP * 3, look) -- they look into the sun
			t.place = cf.Position
			return { { 0.5, cf, "out" }, { after(s.fall) + 0.05, cf } }
		end)
		for _, t in caught do table.insert(told, { t.target, t.place }) end
		api.cue(c, "caught", told)
		local rest = CFrame.lookAlong(stand + UP * 3, look)
		local led = lead(c, after(s.rest), "dusk", { { 0.45, rest, "out" }, { after(s.rest), rest } })
		task.wait(after(s.cut))
		for _, t in giants do api.hit(c, t, c.hit, Vector3.zero) end
		task.wait(s.fall - s.cut)
		for _, t in caught do
			api.letGo(c, t, c.last, Vector3.zero, t.place)
			api.kill(t.target, t.humanoid)
		end
		for _, t in giants do if t.root.Parent then api.hit(c, t, c.last, look) end end
		task.wait(s.rest - s.fall)
		if led then release(c) end
	end
	return tools
end

return Dawn
