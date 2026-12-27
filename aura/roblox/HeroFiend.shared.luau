-- What the powers of the demon do to people: the huge arm that seizes and throws, the heart in his hand, the gates, the contract, his true form, the hands of the abyss.
-- Only the server uses this; the pictures are in FiendFX and DrownFX, all numbers in HeroData, the times of the ultimate in Moves.DROWN.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Fiend = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
-- Besides `cast`, the second presses; each says whether there was something to do: throw(character), squeeze(character), back(character); and rake(character, index), a blow of the true form.
function Fiend.bind(api: any)
	local tools = { cast = {} } :: any
	local cast: { [string]: (any, any) -> () } = tools.cast

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function ready(c: any): boolean return alive(c) and api.plays(c.character, c.kind) end
	local function free(c: any): boolean return alive(c) and not c.root.Anchored and not c.character:GetAttribute("Held") and not c.character:GetAttribute("Caged") end
	local function lives(t: any): boolean return t.humanoid.Health > 0 and t.root.Parent ~= nil end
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
		if lives(t) then api.applyHit(c.character, t.target, t.humanoid, t.root, way, index, c.kind, boost) end
	end
	local function outward(center: Vector3, look: Vector3): (Vector3) -> Vector3
		return function(place) return flat(place - center, look) end
	end

	-- The grip: the arm holds an enemy up until he is thrown where the hero looks. ----------------------------------------------------------------------
	local grips: { [Model]: any } = {}
	function tools.throw(character: Model): boolean
		local grip = grips[character]
		if not grip or not ready(grip.c) then return false end
		grip.thrown = true
		return true
	end
	function cast.wave(c, p)
		local t = api.near(c, c.at, p.catch, 1)[1]
		api.send(c, { target = t and t.target })
		if not t then return api.missed(c) end
		task.wait(p.fly)
		if not lives(t) or not alive(c) then
			api.cue(c, "out")
			return
		end
		api.hit(c, t, c.hit, Vector3.zero)
		if not lives(t) or not api.free(t.target, t.humanoid, t.root) then -- a giant, or somebody else has him: it only strikes
			api.cue(c, "out")
			return
		end
		local grip = { c = c, thrown = false }
		grips[c.character] = grip
		c.character:SetAttribute("Grip", true)
		local seat = t.root.Position
		local way = flat(seat - c.root.Position, c.look)
		local far = ((seat - c.root.Position) * FLAT).Magnitude
		local spot = seat - way * math.max(far - 13, 0) -- a little closer, so that he sees whom he has got
		local up = CFrame.lookAlong(Vector3.new(spot.X, api.floorAt(spot).Y + 3 + p.high, spot.Z), -way)
		local born = os.clock()
		api.hold(c, { t }, p.stay + 0.5, "dangle", function() return { { 0.28, up, "out" }, { p.stay + 0.5, up } } end)
		api.cue(c, "held")
		while os.clock() - born < p.stay and ready(c) and t.root.Parent and not (grip.thrown and os.clock() - born > 0.3) do task.wait(STEP) end
		if grips[c.character] == grip then
			grips[c.character] = nil
			c.character:SetAttribute("Grip", nil)
		end
		if not t.root.Parent then
			api.cue(c, "out")
			return
		end
		local look = if alive(c) then flat(c.root.CFrame.LookVector, c.look) else way
		local from = Heroes.along(t.path, t.from, os.clock() - born)
		t.root.CFrame = from
		local goal = api.floorAt(from.Position + look * clear(from.Position, look, p.throw))
		api.cue(c, "throw", goal, look)
		local land = CFrame.lookAlong(goal + UP * 3, -look)
		api.hold(c, { t }, p.time, "tossed", function()
			return { { 0.1, from - look * 2 + UP * 1.5, "out" }, { p.time * 0.6, CFrame.new(from.Position:Lerp(goal, 0.5) + UP * 4) * land.Rotation }, { p.time, land, "in" } }
		end)
		task.wait(p.time)
		api.letGo(c, t, c.last, look, land.Position)
		api.area(c, goal, p.radius, c.last, outward(goal, look), { [t.target] = true })
	end

	-- The heart: it lies in his hand, every press closes the hand. ----------------------------------------------------------------------------------------------
	local hearts: { [Model]: any } = {}
	function tools.squeeze(character: Model): number? -- how often it can still be done
		local h = hearts[character]
		if not h or not h.set or os.clock() < h.next or not ready(h.c) or not lives(h.t) then return nil end
		local c, p = h.c, h.c.p
		h.next = os.clock() + p.pause
		h.left -= 1
		character:SetAttribute("Heart", if h.left > 0 then h.left else nil)
		api.cue(c, "squeeze", h.left)
		local burst = h.left == 0
		if burst then hearts[character] = nil end
		task.delay(p.close, function()
			if not alive(c) then return end
			strong(c, h.t, if burst then c.last else c.hit, Vector3.zero, if burst then 1 else p.squeeze)
			api.heal(c.character, c.humanoid, p.heal)
		end)
		return h.left
	end
	function cast.rain(c, p)
		local t = api.near(c, c.at, p.catch, 1)[1]
		api.send(c, { target = t and t.target })
		if not t then return api.missed(c) end
		local h = { c = c, t = t, left = p.count, next = 0, set = false }
		hearts[c.character] = h
		task.wait(p.fly)
		if hearts[c.character] ~= h then return end
		if lives(t) and ready(c) then
			strong(c, t, c.hit, Vector3.zero, 1)
			c.character:SetAttribute("Heart", h.left)
			h.set = true
			local ends = os.clock() + p.stay
			while os.clock() < ends and hearts[c.character] == h and ready(c) and lives(t) do task.wait(STEP) end
			if hearts[c.character] ~= h then return end -- it has burst, or there is a newer one
		end
		hearts[c.character] = nil
		c.character:SetAttribute("Heart", nil)
		api.cue(c, "out")
	end

	-- The gates: in here, out there, and back as long as they stand. -----------------------------------------------------------------------------------------------
	local gates: { [Model]: any } = {}
	local function pass(g: any, from: CFrame, to: CFrame, first: boolean): boolean
		local c, p = g.c, g.c.p
		if not free(c) then return false end
		api.cue(c, "pass", from, to, first)
		local out = to + to.LookVector * 4
		out += (api.floorAt(out.Position + UP * 2).Y + 3 - out.Y) * UP
		local led = lead(c, p.time, "flit", { { p.time * 0.36, from }, { p.time * 0.4, to }, { p.time, out, "out" } })
		task.delay(p.time * 0.5, function()
			local seen = { [c.character] = true }
			for _, door in { to, from } do api.area(c, door.Position - UP * 3, p.radius, c.hit, outward(door.Position, c.look), seen) end
		end)
		task.delay(p.time + 0.02, function()
			if not led then return end
			release(c)
			api.stun(c.character, c.humanoid, 0)
		end)
		return led
	end
	function tools.back(character: Model): boolean
		local g = gates[character]
		if not g or not g.set or g.stop or not ready(g.c) or not free(g.c) then return false end
		g.stop = true
		local c = g.c
		local here = CFrame.lookAlong(c.root.Position, flat(c.root.CFrame.LookVector, c.look))
		return pass(g, here, CFrame.lookAlong(g.first.Position, flat(g.second.Position - g.first.Position, c.look)), false)
	end
	function cast.skill(c, p)
		if not free(c) then return end
		local from = c.root.Position
		local look = flat(c.at - from, c.look)
		local far = clear(from, look, math.max(((c.at - from) * FLAT).Magnitude, 10))
		local floor = api.floorAt(from + look * far)
		local first = CFrame.lookAlong(from + look * 2.4, look)
		local second = CFrame.lookAlong(floor + UP * 3, look)
		local g = { c = c, first = first, second = second, set = false, stop = false }
		gates[c.character] = g
		api.send(c, { first = first, second = second })
		if not pass(g, first, second, true) then
			gates[c.character] = nil
			api.cue(c, "out")
			return
		end
		task.wait(p.time + 0.1)
		g.set = true
		c.character:SetAttribute("Gates", true)
		local ends = os.clock() + p.stay
		while os.clock() < ends and not g.stop and gates[c.character] == g and ready(c) do task.wait(STEP) end
		if gates[c.character] == g then
			gates[c.character] = nil
			c.character:SetAttribute("Gates", nil)
		end
		if g.stop then task.wait(p.time + 0.3) end
		api.cue(c, "out")
	end

	-- The contract: whatever hurts him hurts the other one, too. ------------------------------------------------------------------------------------------------------
	function cast.four(c, p)
		local t = api.near(c, c.at, p.catch, 1)[1]
		api.send(c, { target = t and t.target })
		if not t then return api.missed(c) end
		task.wait(0.22)
		if not lives(t) or not alive(c) then
			api.cue(c, "out")
			return
		end
		strong(c, t, c.hit, Vector3.zero, 1)
		local over, paying = false, false
		local function pay(_: Model, damage: number)
			if over or paying or damage <= 0 or not lives(t) then return end
			paying = true -- two demons with a contract on each other would go on for ever
			local part = damage * p.share / (1 - p.share)
			api.cue(c, "burn", math.min(part / 12, 1))
			strong(c, t, c.hit, Vector3.zero, part / p.hit[1])
			paying = false
		end
		api.armor(c.humanoid, 1 - p.share, p.time)
		api.weigh(c.humanoid, pay)
		local ends = os.clock() + p.time
		while os.clock() < ends and lives(t) and ready(c) do task.wait(STEP) end
		over = true
		api.weigh(c.humanoid, nil, pay)
		api.armor(c.humanoid, 1, 0)
		api.cue(c, "end")
		if alive(c) then strong(c, t, c.last, flat(t.root.Position - c.root.Position, c.look), 1) end
	end

	-- His true form: four arms, long blows. ------------------------------------------------------------------------------------------------------------------------------
	local forms: { [Model]: any } = {}
	function tools.rake(character: Model, index: number): boolean -- instead of his plain blow
		local form = forms[character]
		if not form or not ready(form) then return false end
		local c, p = form, form.p
		local look = flat(c.root.CFrame.LookVector, c.look)
		local list = {}
		for _, t in api.near(c, c.root.Position + look * p.long * 0.5, p.long * 0.62) do
			local way = (t.root.Position - c.root.Position) * FLAT
			if #list < p.most and (way.Magnitude < 5 or way.Unit:Dot(look) > 0.35) then table.insert(list, t) end
		end
		api.cue(c, "rake", index)
		for _, t in list do strong(c, t, if index == Moves.COMBO then c.last else c.hit, flat(t.root.Position - c.root.Position, look), 1) end
		if #list > 0 then api.heal(c.character, c.humanoid, p.heal, true) end
		return true
	end
	function cast.five(c, p)
		forms[c.character] = c
		c.character:SetAttribute("Fiend", true)
		api.armor(c.humanoid, p.armor, p.time)
		api.send(c)
		api.area(c, c.root.Position - UP * 3, p.radius, c.hit)
		local ends = os.clock() + p.time
		while os.clock() < ends and forms[c.character] == c and ready(c) do task.wait(STEP) end
		if forms[c.character] == c then
			forms[c.character] = nil
			c.character:SetAttribute("Fiend", nil)
		end
		api.cue(c, "out")
	end

	-- The hands of the abyss. ----------------------------------------------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.DROWN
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
			if #caught < p.most and lives(t) and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) elseif t.target:GetAttribute("Radius") then table.insert(giants, t) end
		end
		local function after(t: number): number return t - s.gather end
		api.hold(c, caught, after(s.still), "seized", function(t, i)
			local home = CFrame.lookAlong(api.floorAt(t.root.Position) + UP * 3, flat(stand - t.root.Position, -look))
			t.place = home.Position
			local a = i * 2.4
			local ring = if i == 1 then 0 else 0.7 + (i % 3) * 0.6
			local fist = at + Vector3.new(math.cos(a) * ring, s.high + (i % 3) * 1.3, math.sin(a) * ring) -- they are gathered in the great hand
			local mid = home.Position:Lerp(fist, 0.35)
			local turn = home.Rotation
			return {
				{ after(s.touch), home },
				{ after(s.touch) + 0.18, home * CFrame.Angles(0.12, 0, 0) - UP * 0.35, "out" }, -- something has taken his ankle
				{ after(s.swarm), home - UP * 0.35 },
				{ after(s.lift), CFrame.new(home.Position - UP * 1.5) * turn * CFrame.Angles(0, 0, if i % 2 == 0 then 0.12 else -0.12), "in" }, -- up to the knees
				{ after(s.palm), CFrame.new(Vector3.new(mid.X, at.Y + s.high * 0.8 + i % 3, mid.Z)) * turn * CFrame.Angles(0.2, 0, if i % 2 == 0 then -0.25 else 0.25), "out" },
				{ after(s.shut), CFrame.new(fist) * turn, "in" },
				{ after(s.shut) + 0.3, CFrame.new(fist) * turn },
				{ after(s.down), CFrame.new(fist - UP * (s.high + 11)) * turn, "in" },
				{ after(s.still), CFrame.new(fist - UP * (s.high + 11)) * turn },
			}
		end)
		for _, t in caught do table.insert(told, { t.target, t.place }) end
		api.cue(c, "caught", told)
		local rest = CFrame.lookAlong(stand + UP * 3, look)
		local led = lead(c, after(s.rest), "drown", { { 0.4, rest, "out" }, { after(s.rest), rest } })
		task.wait(after(s.lift))
		for _, t in giants do api.hit(c, t, c.hit, Vector3.zero) end
		task.wait(s.down - s.lift)
		for _, t in giants do if t.root.Parent then api.hit(c, t, c.last, look) end end
		task.wait(s.still - s.down)
		for _, t in caught do
			api.letGo(c, t, c.last, Vector3.zero, t.place)
			api.kill(t.target, t.humanoid)
		end
		task.wait(s.rest - s.still)
		if led then release(c) end
	end
	return tools
end

return Fiend
