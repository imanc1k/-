-- What the powers of the water hero do to people: the jet that cuts the floor, the rain that stands still, the two whips, the three sharks, the sphere that holds blows, the ocean over the arena.
-- Only the server uses this; the pictures are in TideFX and OceanFX, all numbers in HeroData, the times in Moves.WHIP, Moves.SHARKS and Moves.OCEAN.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Tide = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
function Tide.bind(api: any)
	local tools = { cast = {} }
	local cast: { [string]: (any, any) -> () } = tools.cast :: any

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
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
	local function run(c: any, length: number, width: number, time: number, index: number, push: Vector3)
		local seen = { [c.character] = true }
		local steps = math.max(math.ceil(time / STEP), 3)
		for i = 1, steps do
			api.eachTarget(c.origin * CFrame.new(0, 3, -length * (i - 0.5) / steps - 2), Vector3.new(width, 16, length / steps + 3), seen, function(target, humanoid, root)
				api.hit(c, { target = target, humanoid = humanoid, root = root }, index, push)
			end)
			task.wait(time / steps)
		end
	end
	local function strike(c: any, t: any, index: number, held: number?) -- whoever is held cannot be hurt: only by the one who holds him
		if not t.root.Parent or t.humanoid.Health <= 0 or not t.target:GetAttribute("Held") then return end
		api.drop(t.humanoid)
		api.hit(c, t, index, Vector3.zero)
		if t.humanoid.Health > 0 then api.shield(t.humanoid, held or 0.5) end
	end

	-- The jet cuts the floor, then the water comes out of the cut. ------------------------------------------------------------
	function cast.wave(c, p)
		local length = math.max(clear(c.origin.Position, c.look, p.length), 12)
		api.send(c, { length = length })
		run(c, length, p.width * 0.7, p.cut, c.hit, Vector3.zero)
		task.wait(p.wait)
		run(c, length, p.width, p.time, c.last, c.look * 0.35)
	end

	-- The rain falls, stands still, and flies into everybody in the circle. ------------------------------------------------------
	function cast.rain(c, p)
		api.send(c)
		local steps = math.ceil((p.fall + p.still) / 0.2)
		for _ = 1, steps do
			for _, t in api.near(c, c.at, p.radius) do
				if not t.target:GetAttribute("Radius") then api.slow(t.target, t.humanoid, 7, 0.35) end -- the wet floor holds their feet
			end
			task.wait((p.fall + p.still) / steps)
		end
		for i = 1, p.ticks do
			task.wait(p.shoot / p.ticks)
			api.area(c, c.at, p.radius + 1, if i == p.ticks then c.last else c.hit)
		end
	end

	-- Two whips of water seize up to two enemies, beat them on the floor on the right and on the left, and throw them. --------------
	function cast.skill(c, p)
		local w = Moves.WHIP
		local caught = api.near(c, c.at, p.radius, p.most, true)
		local look = c.look
		local side = look:Cross(UP)
		local foot = api.floorAt(c.root.Position)
		local reach = math.clamp(clear(foot + UP * 5, look, 11), 6, 11)
		local function beat(k: number): Vector3 return api.floorAt(foot + UP * 4 + look * reach * 0.7 + side * k * math.clamp(clear(foot + UP * 5, side * k, 11), 5, 11)) end
		local spots = { beat(1), beat(-1) }
		local told = {}
		for _, t in caught do table.insert(told, t.target) end
		local led = lead(c, w.rest, "whip", { { w.rest, CFrame.lookAlong(c.root.Position, look) } })
		api.send(c, { targets = told, spots = spots, reach = reach })
		task.wait(w.reach)
		local top = foot + UP * 15 + look * reach * 0.8
		if #caught > 0 then
			api.hold(c, caught, w.throw - w.reach + 0.05, "dangle", function(t, i)
				local off = look * ((i - 1) * 4 - (#caught - 1) * 2)
				local face = CFrame.lookAlong(Vector3.zero, -look)
				local low = face * CFrame.Angles(-1.45, 0, 0)
				local function after(s: number): number return s - w.reach end
				t.place = foot + look * (reach + 2) + off * 0.5 + UP * 6
				return {
					{ after(w.up), face + top + off, "out" }, { after(w.one), low + spots[1] + off + UP * 1.5, "in" }, { after(w.one) + 0.08, low + spots[1] + off + UP * 1.5 },
					{ after(w.over), face + top + off, "out" }, { after(w.two), low + spots[2] + off + UP * 1.5, "in" }, { after(w.two) + 0.08, low + spots[2] + off + UP * 1.5 },
					{ after(w.swing), face + foot - look * 3 + off * 0.4 + UP * 13, "out" }, { after(w.throw), face + t.place, "in" }, { after(w.throw) + 0.05, face + t.place },
				}
			end)
		end
		local was = w.reach
		for i, moment in { w.one, w.two } do
			task.wait(moment - was)
			was = moment
			local skip = {}
			for _, t in caught do
				strike(c, t, c.hit, w.throw)
				skip[t.target] = true
			end
			api.area(c, spots[i], p.radius * 0.8, c.hit, nil, skip) -- whoever stands where they come down
		end
		task.wait(w.throw - was)
		local skip = {}
		for _, t in caught do
			skip[t.target] = true
			api.letGo(c, t, c.last, look, t.place)
		end
		api.area(c, foot + look * reach, p.radius, c.last, function() return look end, skip)
		task.wait(w.rest - w.throw)
		if led then release(c) end
	end

	-- Three sharks: two bite in passing, the great one comes up from below with him in its jaws. ------------------------------------
	function cast.four(c, p)
		local s = Moves.SHARKS
		local prey = api.near(c, c.at, p.radius + 3, 1)[1]
		local spot = if prey then api.floorAt(prey.root.Position) else c.at
		if prey and not prey.target:GetAttribute("Radius") then api.bind(prey.target, prey.humanoid, s.third - 0.05) end -- the water holds his feet
		api.send(c, { target = prey and prey.target, at = spot })
		local was = 0
		for i, moment in { s.first, s.second } do
			task.wait(moment - was)
			was = moment
			if prey and prey.root.Parent then spot = api.floorAt(prey.root.Position) end
			api.cue(c, "bite", i, spot)
			api.area(c, spot, p.radius * 0.6, c.hit)
		end
		task.wait(s.third - was)
		if prey and prey.root.Parent and prey.humanoid.Health > 0 then spot = api.floorAt(prey.root.Position) end
		local skip = {}
		local taken = prey and prey.humanoid.Health > 0 and prey.root.Parent and ((prey.root.Position - spot) * FLAT).Magnitude < p.radius and api.free(prey.target, prey.humanoid, prey.root)
		local far = math.min(clear(spot + UP * 4, c.look, p.leap), p.leap)
		api.cue(c, "leap", taken, spot, far)
		if taken then
			skip[prey.target] = true
			local face = CFrame.lookAlong(Vector3.zero, -c.look) * CFrame.Angles(0.5, 0, 0)
			local over = api.floorAt(spot + UP * 4 + c.look * far)
			api.hold(c, { prey }, s.carry + 0.05, "dangle", function(t)
				t.place = over + UP * 3
				local path = {}
				for i = 1, 8 do -- the bow of the leap
					local k = i / 8
					table.insert(path, { k * s.carry, face + spot:Lerp(over, k) + UP * (2 + s.high * 4 * k * (1 - k)) })
				end
				table.insert(path, { s.carry + 0.05, face + t.place })
				return path
			end)
		end
		api.area(c, spot, p.radius, c.last, nil, table.clone(skip))
		if taken then
			task.wait(s.carry)
			api.letGo(c, prey, c.last, c.look, prey.place)
		end
	end

	-- The sphere holds a number of damage. Whole after its time: it bursts and he drinks it. Broken: nothing. -------------------------------
	function cast.five(c, p)
		api.send(c)
		local broken = false
		api.barrier(c.humanoid, p.hold, p.time, function(left: number)
			broken = left <= 0
			api.cue(c, if broken then "broken" else "touch", math.max(left, 0) / p.hold)
		end)
		local ends = os.clock() + p.time
		while os.clock() < ends and not broken and alive(c) and api.modeOf(c.character) == "water" do task.wait(STEP) end
		api.barrier(c.humanoid)
		if broken then return end
		if not alive(c) or os.clock() < ends then
			api.cue(c, "broken", 0)
			return
		end
		local at = api.floorAt(c.root.Position)
		api.cue(c, "burst", at)
		api.area(c, at, p.radius, c.last)
		api.heal(c.character, c.humanoid, p.heal)
	end

	-- The ocean over the arena. -------------------------------------------------------------------------------------------------------------
	function cast.ult(c, p)
		local s = Moves.OCEAN
		local look = flat(c.at - c.root.Position, c.look)
		local side = look:Cross(UP)
		local ground = c.at :: Vector3
		api.shield(c.humanoid, s.rest + 0.3)
		local away = side * s.aside - look * s.back -- beside the way of the whale
		local foot = api.floorAt(ground + UP * 4 + away.Unit * clear(ground + UP * 4, away.Unit, away.Magnitude))
		if math.abs(foot.Y - ground.Y) > 6 then foot = c.root.Position - UP * 3 end
		api.send(c, { look = look, foot = foot })
		task.wait(s.gather)
		local caught, seen, told = {}, {}, {}
		for _, t in api.near(c, ground, p.radius, p.most, true) do
			seen[t.target] = true
			table.insert(caught, t)
			table.insert(told, t.target)
		end
		api.area(c, ground, p.radius, c.hit, function() return Vector3.zero end, table.clone(seen)) -- bosses keep their feet on the floor
		local function after(t: number): number return t - s.gather end
		local mouth = ground + UP * s.mouth
		api.hold(c, caught, after(s.land) + 0.1, "drown", function(t, i)
			local from = t.root.CFrame
			local out = CFrame.Angles(0, i * 2.4, 0) * look -- where he hangs, all of them within the jaws
			local seat = mouth + out * (if #caught == 1 then 0 else 2.2 + i % 3 * 1.3) + UP * ((i * 7 % 5 - 2) * 0.9)
			local back = CFrame.lookAlong(Vector3.zero, -look) * CFrame.Angles(0, (i % 3 - 1) * 0.6, 0)
			local down = api.floorAt(ground + UP * 4 + out * (2 + i % 4 * 2)) + UP * 1.5
			t.place, t.out = down + UP * 1.5, flat(down - ground, look)
			local lying = back * CFrame.Angles(-1.5, 0, 0)
			return {
				{ after(s.flood), from + UP * 1.2, "in" }, { after(s.shade), back + from.Position:Lerp(seat, 0.75), "out" }, { after(s.come), back * CFrame.Angles(0.15, 0.2, 0) + seat }, { after(s.bite), back + seat - look * 1.5 },
				{ after(s.bite) + 0.25, back + mouth - look * 16 + UP * 2 }, { after(s.drain) - 0.2, lying + ground + out * 3 + UP * 44 }, { after(s.land), lying + down, "in" }, { after(s.land) + 0.1, lying + down },
			}
		end)
		api.cue(c, "caught", told)
		local stand = CFrame.lookAlong(foot + UP * 3, look)
		local led = lead(c, after(s.rest), "tidelord", { { after(s.flood), stand, "out" }, { after(s.rest), stand } })
		task.wait(after(s.land))
		local gone: { [Model]: boolean } = {}
		for _, t in caught do
			gone[t.target] = true
			api.letGo(c, t, c.last, t.out, t.place)
			api.kill(t.target, t.humanoid)
		end
		for _, t in api.near(c, ground, p.radius) do -- who has come under the falling sea
			if gone[t.target] or t.target == c.character then continue end
			api.hit(c, t, c.last, flat(t.root.Position - ground, look))
			api.kill(t.target, t.humanoid)
		end
		task.wait(s.rest - s.land)
		if led then release(c) end
	end
	return tools
end

return Tide
