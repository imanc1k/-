-- What the powers of the poison hero do to people: the snake that bites and the wound that bursts, the nest that holds their feet, the shed skin, the tail of a scorpion, the plague, the last drop.
-- Only the server uses this; the pictures are in VenomFX and BloomFX, all numbers in HeroData, the times in Moves.STING and Moves.BLOOM.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Venom = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
function Venom.bind(api: any)
	local tools = { cast = {} }
	local cast: { [string]: (any, any) -> () } = tools.cast :: any

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function lives(t: any): boolean return t.humanoid.Health > 0 and t.root.Parent ~= nil end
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

	-- The snake bites; the poison stays in the wound, and a second later it bursts, wherever he has run to. ------------------------------
	function cast.wave(c, p)
		local prey = api.near(c, c.at, p.radius, 1)[1]
		api.send(c, { target = prey and prey.target })
		task.wait(p.fly)
		local spot = c.at
		if prey and lives(prey) then api.hit(c, prey, c.hit, c.look) end
		task.wait(p.wait)
		if prey and prey.root.Parent then spot = api.floorAt(prey.root.Position) end
		api.cue(c, "burst", spot)
		api.area(c, spot, p.big, c.last)
	end

	-- Snakes come out of the floor, take everybody in the circle by the legs, bite, and at last all of them bite at once. ---------------------
	function cast.rain(c, p)
		api.send(c)
		task.wait(p.creep)
		local list, told = api.near(c, c.at, p.radius, p.most), {}
		for _, t in list do
			table.insert(told, t.target)
			if not t.target:GetAttribute("Radius") then api.bind(t.target, t.humanoid, p.time) end
		end
		api.cue(c, "coil", told)
		for _ = 1, p.ticks do
			task.wait(p.time / p.ticks)
			for _, t in list do if lives(t) then api.hit(c, t, c.hit, Vector3.zero) end end
		end
		api.cue(c, "bite")
		api.area(c, c.at, p.radius, c.last)
	end

	-- He slips out of his skin and away. The empty skin stands there until somebody comes too close or strikes at it. ----------------------------
	function cast.skill(c, p)
		local at = c.origin.Position
		local floor = api.floorAt(at)
		api.shield(c.humanoid, p.time + 0.1)
		api.send(c, { length = clear(at, c.look, p.length) })
		task.wait(p.arm)
		local ends, near = os.clock() + p.stay - p.arm, false
		while os.clock() < ends and not near and c.character.Parent do
			near = #api.near(c, floor, p.touch, 1) > 0
			if not near then task.wait(STEP * 2) end
		end
		if not near then
			api.cue(c, "fade")
			return
		end
		api.cue(c, "burst")
		task.wait(0.22) -- it swells: whoever is quick gets away
		api.area(c, floor, p.radius, c.hit)
	end

	-- The tail strikes three times; between the blows one may walk out from under it. ------------------------------------------------------------
	function cast.four(c, p)
		local s = Moves.STING
		local root, look = c.root, c.look
		local foot = api.floorAt(root.Position)
		local prey = api.near(c, c.at, p.radius + 4, 1)[1]
		local led = lead(c, s.rest, "sting", { { s.rest, CFrame.lookAlong(root.Position, look) } })
		api.send(c)
		local was = 0
		for i, moment in { s.one, s.two, s.three } do
			task.wait(moment - was - 0.17)
			local spot = if prey and lives(prey) then prey.root.Position else c.at
			local way = (spot - foot) * FLAT
			local far = math.clamp(way.Magnitude, 5, p.reach)
			spot = api.floorAt(foot + UP * 4 + flat(way, look) * far)
			api.cue(c, "strike", i, spot)
			task.wait(0.17)
			was = moment
			if not alive(c) then break end
			api.area(c, spot, if i == 3 then p.big else p.radius, if i == 3 then c.last else c.hit)
		end
		task.wait(s.rest - s.three)
		if led then release(c) end
	end

	-- One touch. After two seconds the plague bursts out of him and jumps on everybody close by, weaker every time. -------------------------------
	function cast.five(c, p)
		local prey = nil
		for _, t in api.near(c, c.origin.Position + c.look * p.reach * 0.5, p.reach * 0.6) do
			if not prey and math.abs(t.root.Position.Y - c.root.Position.Y) < 8 then prey = t end
		end
		api.send(c, { target = prey and prey.target })
		if not prey then return api.missed(c) end
		task.wait(0.16)
		if not lives(prey) then return end
		api.hit(c, prey, c.hit, Vector3.zero)
		local had: { [Model]: boolean } = { [prey.target] = true }
		local sick, strength = { prey }, 1
		for round = 0, p.times do
			local told = {}
			for _, t in sick do table.insert(told, t.target) end
			api.cue(c, "infect", told, round)
			task.wait(p.time)
			if not c.character.Parent then return end
			local fresh, jumps = {}, {}
			for _, t in sick do
				if not t.root.Parent then continue end
				local at = t.root.Position
				for _, other in if round < p.times then api.near(c, at, p.jump, p.most + 1) else {} do -- it jumps also from somebody who has died of something else
					if had[other.target] then continue end
					had[other.target] = true
					table.insert(fresh, other)
					table.insert(jumps, { t.target, other.target })
				end
				if lives(t) then api.applyHit(c.character, t.target, t.humanoid, t.root, Vector3.zero, c.last, c.kind, strength) end
			end
			api.cue(c, "jump", told, jumps, strength)
			if #fresh == 0 then return end
			sick, strength = fresh, strength * p.weaker
			task.wait(0.25)
		end
	end

	-- The last drop. -----------------------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.BLOOM
		local look = flat(c.at - c.root.Position, c.look)
		local ground = c.at :: Vector3
		api.shield(c.humanoid, s.rest + 0.3)
		local foot = api.floorAt(ground + UP * 4 - look * clear(ground + UP * 4, -look, s.back))
		if math.abs(foot.Y - ground.Y) > 6 then foot = c.root.Position - UP * 3 end
		api.send(c, { look = look, foot = foot })
		task.wait(s.gather)
		local caught, seen, told = {}, {}, {}
		for _, t in api.near(c, ground, p.radius, p.most, true) do
			seen[t.target] = true
			table.insert(caught, t)
			table.insert(told, t.target)
		end
		api.area(c, ground, p.radius, c.hit, function() return Vector3.zero end, table.clone(seen)) -- bosses
		local function after(t: number): number return t - s.gather end
		api.hold(c, caught, after(s.wither) + 0.1, "bloom", function(t)
			local at = t.root.Position
			local floor = api.floorAt(at)
			if ((floor - foot) * FLAT).Magnitude < 5 then floor = api.floorAt(foot + UP * 4 + look * 6) end -- nobody stands in the hero
			local face = CFrame.lookAlong(Vector3.zero, flat(foot - floor, -look))
			local stand = face + floor + UP * 3
			local out = (floor - ground) * FLAT -- the great flower closes and carries them to its heart
			local heart = api.floorAt(ground + UP * 4 + (if out.Magnitude > 4.5 then out.Unit * 4.5 else out))
			local shut = face + heart + UP * (3 + s.high)
			t.place = heart + UP * 3
			return { { 0.12, stand }, { after(s.root), stand }, { after(s.open) - 0.2, stand + UP * s.high, "out" }, { after(s.open) + 0.6, stand + UP * s.high }, { after(s.wither) - 0.15, shut, "in" }, { after(s.wither) + 0.1, shut } }
		end)
		api.cue(c, "caught", told)
		local stand = CFrame.lookAlong(foot + UP * 3, look)
		local led = lead(c, after(s.rest), "drop", { { 0.16, stand, "out" }, { after(s.rest), stand } })
		task.wait(after(s.wither))
		local gone: { [Model]: boolean } = {}
		for _, t in caught do
			gone[t.target] = true
			api.letGo(c, t, c.last, Vector3.zero, t.place + UP * s.high)
			api.kill(t.target, t.humanoid)
		end
		for _, t in api.near(c, ground, p.radius) do -- who has walked into the field
			if gone[t.target] or t.target == c.character then continue end
			api.hit(c, t, c.last, Vector3.zero)
			api.kill(t.target, t.humanoid)
		end
		task.wait(s.rest - s.wither)
		if led then release(c) end
	end
	return tools
end

return Venom
