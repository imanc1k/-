-- What the powers of the thief do to people: the theft, the feathers, the blade, the tear in space, the mirror, the black hole.
-- Only the server uses this; the pictures are in VoidFX and TenFX, all numbers in HeroData, the times of the ultimate in Moves.TEN.
-- The theft leaves the attribute Stolen ("hero_button") on his body for a while; CombatServer plays that power when he presses the button for it, with the rules of the hero it comes from.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Void = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local BOSSES = { dragon = { "dragon_five", "dragon_skill", "dragon_wave" }, eclipse = { "demon_wave", "atom_skill", "light_wave" } } -- what a boss has to offer, by its attribute Worth
local rng = Random.new()

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
function Void.bind(api: any)
	local tools = { cast = {} } :: any
	local cast: { [string]: (any, any) -> () } = tools.cast

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function flat(way: Vector3, other: Vector3): Vector3
		way *= FLAT
		return if way.Magnitude > 0.1 then way.Unit else other
	end
	local function strong(c: any, t: any, index: number, way: Vector3, boost: number)
		if t.humanoid.Health > 0 and t.root.Parent then api.applyHit(c.character, t.target, t.humanoid, t.root, way, index, c.kind, boost) end
	end
	local function clear(from: Vector3, way: Vector3, far: number): number -- how far one gets before a wall
		local wall = workspace:Raycast(from, way * (far + 2), api.solid())
		return if wall then math.max((wall.Position - from).Magnitude - 2, 0) else far
	end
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

	-- The theft --------------------------------------------------------------------------------------------------------------------------------
	local function lootOf(t: any): string -- what he has used last; who has used nothing yet gives one of his own, a dummy one of anybody
		local last = t.target:GetAttribute("LastPower")
		if type(last) == "string" then return last end
		local boss = BOSSES[t.target:GetAttribute("Worth") or ""]
		if boss then return boss[rng:NextInteger(1, #boss)] end
		local kind = Heroes.modeOf(t.target)
		local all = {}
		for _, one in if Heroes.list[kind] and kind ~= "void" then { kind } else Heroes.order do
			for _, slot in Heroes.SLOTS do if Heroes.stealable(one, slot) then table.insert(all, `{one}_{slot}`) end end
		end
		return all[rng:NextInteger(1, #all)]
	end
	local marks: { [Model]: number } = {}
	local KEEP = Heroes.list.void.powers.wave.time
	local function keep(c: any, loot: string)
		local body, mark = c.character :: Model, os.clock()
		marks[body] = mark
		body:SetAttribute("Stolen", nil) -- the same one again is a new one
		body:SetAttribute("StolenEnds", workspace:GetServerTimeNow() + KEEP) -- the button counts it down
		body:SetAttribute("Stolen", loot)
		api.fresh(c.player)
		task.delay(KEEP, function()
			while marks[body] == mark and alive(c) do -- what is still going on may come to its end
				local kind, slot = Heroes.stolen(body)
				if not kind or not Heroes.again(body, kind, slot) then break end
				task.wait(0.2)
			end
			if marks[body] ~= mark then return end
			marks[body] = nil
			body:SetAttribute("Stolen", nil)
		end)
	end
	function cast.wave(c, p)
		local t = api.near(c, c.at, p.catch, 1)[1]
		api.send(c, { target = t and t.target })
		if not t then return api.missed(c) end
		task.wait(p.fly)
		if not alive(c) or t.humanoid.Health <= 0 or not t.root.Parent then return end
		local loot = lootOf(t)
		local before = t.humanoid.Health
		api.hit(c, t, c.hit, flat(t.root.Position - c.root.Position, c.look))
		if t.humanoid.Health == before and not t.target:GetAttribute("Radius") then -- a shield, a sphere, a mirror: nothing to take hold of
			api.cue(c, "out")
			return
		end
		local kind = string.match(loot, "^%a+")
		api.cue(c, "loot", t.target, kind)
		task.wait(p.home)
		if alive(c) then keep(c, loot) end
	end

	-- The feathers: a fan, then every one of them turns to somebody by itself. -----------------------------------------------------------------------
	function cast.rain(c, p)
		local from = c.root.Position
		local list = api.near(c, c.at, p.radius, p.count)
		local got: { [any]: number }, plan, told = {}, {}, {}
		for i = 1, p.count do
			local t = if #list > 0 then list[(i - 1) % #list + 1] else nil
			if t and (got[t] or 0) >= p.most then t = nil end
			if t then got[t] = (got[t] or 0) + 1 end
			plan[i] = t or false
			told[i] = if t then t.target else api.floorAt(c.at + CFrame.Angles(0, (i - (p.count + 1) / 2) * 0.24, 0) * c.look * 9)
		end
		api.send(c, { list = told })
		local left = table.clone(got)
		task.wait(p.fan + p.fly)
		for i = 1, p.count do
			local t = plan[i]
			if t then
				left[t] -= 1
				strong(c, t, if left[t] == 0 then c.last else c.hit, flat(t.root.Position - from, c.look), 1)
			end
			task.wait(p.gap)
		end
	end

	-- The blade: it grows out of his hand and comes down on the whole line before him. ------------------------------------------------------------------
	function cast.skill(c, p)
		local from = c.root.Position
		local far = math.max(clear(from, c.look, p.length), 8)
		api.send(c, { far = far })
		task.wait(p.fall)
		local side = c.look:Cross(UP)
		for _, t in api.near(c, from + c.look * far / 2, far / 2 + 3) do
			local way = (t.root.Position - from) * FLAT
			local along, wide = way:Dot(c.look), t.target:GetAttribute("Radius") or 0
			if along > -2 - wide and along < far + 3 + wide and math.abs(way:Dot(side)) < p.width / 2 + 1 + wide then strong(c, t, c.hit, c.look, 1) end
		end
	end

	-- The tear: he is gone, cuts come out of the air from all sides, he stands behind the enemy, and only then everything bursts. -------------------------
	function cast.four(c, p)
		local prey = api.near(c, c.at, 8, 1)[1]
		local from = c.root.Position
		local goal = if prey then api.floorAt(prey.root.Position) else c.at
		local look = flat(goal - from, c.look)
		local way = ((goal - from) * FLAT).Magnitude
		local free = clear(from + UP, look, way + p.beyond)
		local at = api.floorAt(from + look * math.min(way, free))
		local out = api.floorAt(from + look * free + UP * 2)
		if math.abs(out.Y - at.Y) > 6 then out = at end -- behind him the island ends
		local inside, stand = CFrame.lookAlong(at + UP * 3, look), CFrame.lookAlong(out + UP * 3, look)
		if not lead(c, p.time + 0.06, "flit", { { p.enter, CFrame.lookAlong(from + look * 2.5, look), "in" }, { p.first + 0.1, inside, "out" }, { p.out, inside }, { p.time, stand, "out" }, { p.time + 0.06, stand } }) then return end
		api.shield(c.humanoid, p.out) -- where he is now nobody can strike him
		api.send(c, { at = at, out = out, look = look })
		task.wait(p.first)
		for _ = 1, p.cuts do
			if not alive(c) then break end
			for _, t in api.near(c, at, p.radius) do strong(c, t, c.hit, look, 1) end
			task.wait(p.gap)
		end
		task.wait(p.time - p.first - p.cuts * p.gap)
		if alive(c) then
			api.cue(c, "burst", at)
			api.area(c, at, p.radius, c.last)
		end
		task.wait(0.06)
		release(c)
		if alive(c) then api.stun(c.character, c.humanoid, 0) end -- he may go on at once
	end

	local bouncing = false
	-- The mirror: whoever strikes it is struck by his own blow. ------------------------------------------------------------------------------------------------
	function cast.five(c, p)
		api.send(c)
		local least = Moves.get(c.kind, c.hit).damage
		local striker: Model? = nil
		local left = 1e6
		local function front(attacker: Model): boolean -- the mirror hears who it was just before it hears how hard
			if bouncing then return false end -- two mirrors before each other: the blow comes back only once
			striker = attacker
			return true
		end
		api.barrier(c.humanoid, left, p.time, function(rest: number)
			local damage, attacker = left - rest, striker
			left = rest
			if not attacker or not alive(c) then return end
			local owner = api.ownerOf(attacker) or attacker
			local humanoid, root = attacker:FindFirstChildOfClass("Humanoid"), attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
			api.cue(c, "back", owner)
			if not humanoid or not root or humanoid.Health <= 0 then return end
			bouncing = true
			strong(c, { target = attacker, humanoid = humanoid, root = root }, c.hit, flat(root.Position - c.root.Position, c.look), math.clamp(damage * p.more / least, p.least, p.top))
			bouncing = false
		end, front)
		task.wait(p.time)
		api.barrier(c.humanoid)
		api.cue(c, "out")
	end

	-- All for one. -----------------------------------------------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.TEN
		local from = c.root.Position
		local prey = api.near(c, c.at, 12, 1)[1]
		local at = if prey then api.floorAt(prey.root.Position) else c.at
		local look = flat(at - from, c.look)
		local stand = at - look * clear(at + UP * 6, -look, s.back)
		api.shield(c.humanoid, s.rest + 0.3)
		api.send(c, { at = at, look = look, stand = stand })
		task.wait(s.gather)
		local caught, told, giants = {}, {}, {}
		for _, t in api.near(c, at, p.radius) do
			if #caught < p.most and t.humanoid.Health > 0 and t.root.Parent and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) elseif t.target:GetAttribute("Radius") then table.insert(giants, t) end
		end
		local function after(t: number): number return t - s.gather end
		local side = look:Cross(UP)
		local hole = CFrame.lookAlong(stand - look * 17 + UP * (s.top + 12), look)
		api.hold(c, caught, after(s.cut) + 0.08, "dangle", function(t, i)
			local wide = if #caught == 1 then 0 elseif #caught < 6 then 4.6 else 6.4
			local angle = i / #caught * 2 * math.pi
			local cf = CFrame.lookAlong(at + UP * (s.high + 1.6 * math.sin(i * 2.4)) + Vector3.new(math.cos(angle), 0, math.sin(angle)) * wide, -look)
			t.back = api.floorAt(t.root.Position) + UP * 3
			local leaves = after(s.lift) + 0.45 + 0.7 * i / #caught -- one after the other they fly past him into the hole
			local round = CFrame.lookAlong(stand + UP * (s.top + 4) + side * (if i % 2 == 0 then 20 else -20), look)
			return { { after(s.lift) + 0.25, cf, "out" }, { leaves, cf + UP * 0.8 }, { leaves + 0.42, round, "in" }, { leaves + 0.72, hole, "out" }, { after(s.cut) + 0.08, hole } }
		end)
		for _, t in caught do table.insert(told, t.target) end
		api.cue(c, "caught", told)
		local up = CFrame.lookAlong(stand + UP * s.top, look)
		local hover = CFrame.lookAlong(stand + UP * s.hover, look)
		local down = CFrame.lookAlong(api.floorAt(stand) + UP * 3, look)
		local led = lead(c, after(s.rest), "ten", { { after(s.lift), up, "out" }, { after(s.squeeze), up + UP * 1.5 }, { after(s.cut), up }, { after(s.cut) + 0.6, hover, "out" }, { after(s.rest) - 0.35, hover + UP }, { after(s.rest), down } })
		task.wait(after(s.last))
		for _, t in giants do if t.root.Parent then api.hit(c, t, c.hit, look) end end
		task.wait(s.cut - s.last + 0.04)
		for _, t in caught do
			api.letGo(c, t, c.last, look, if t.humanoid:GetAttribute("Immortal") then t.back else t.root.Position)
			api.kill(t.target, t.humanoid)
		end
		for _, t in giants do if t.root.Parent then api.hit(c, t, c.last, look) end end
		task.wait(s.rest - s.cut - 0.04)
		if led then release(c) end
	end

	Players.PlayerRemoving:Connect(function(player) if player.Character then marks[player.Character] = nil end end)
	return tools
end

return Void
