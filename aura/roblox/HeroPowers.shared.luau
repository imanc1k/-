-- What the powers of HeroData do to people. Only the server uses this: it finds the victims, deals the damage and holds or moves them.
-- `play` runs at the moment of the release and tells every client "cast" (the effect), later "cue" (something new to draw) and "hold" (who is carried where).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Clones = require(ReplicatedStorage:WaitForChild("HeroClones")) :: any
local Ride = require(ReplicatedStorage:WaitForChild("HeroRide")) :: any

local Powers = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local rng = Random.new()

type Cast = { player: Player?, character: Model, humanoid: Humanoid, root: BasePart, kind: string, slot: string, p: any, hit: number, last: number, origin: CFrame, look: Vector3, at: Vector3 }
type Found = { target: Model, humanoid: Humanoid, root: BasePart, far: number }

-- api: remote, applyHit, eachTarget, thaw, stun, shield, drop (ends a shield), kill, slow, bind (feet), armor, heal, floorAt
-- Gives back: play a power, send the fire doubles of somebody off (false if there are none), his dragon: steer and burst, and the ultimate of fire.
function Powers.bind(api: any): ((Cast) -> (), (Model) -> boolean, any, (Model, BasePart, CFrame, any) -> ())
	local remote = api.remote

	local function send(c: Cast, data: { [string]: any }?)
		local d = data or {}
		d.from, d.at, d.seed = c.origin, d.at or c.at, rng:NextInteger(1, 1e6)
		remote:FireAllClients("cast", c.character, c.kind, c.slot, d)
	end
	local function cue(c: Cast, ...) remote:FireAllClients("cue", c.character, c.kind, c.slot, ...) end
	local function alive(c: Cast): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil end
	local function lookNow(c: Cast): Vector3
		local look = c.root.CFrame.LookVector * FLAT
		return if look.Magnitude > 0.01 then look.Unit else c.look
	end
	local function outward(center: Vector3): (Vector3) -> Vector3
		return function(p)
			local way = (p - center) * FLAT
			return if way.Magnitude > 0.1 then way.Unit else Vector3.xAxis
		end
	end
	local function inward(center: Vector3, full: number): (Vector3) -> Vector3
		return function(p)
			local way = (center - p) * FLAT
			return if way.Magnitude > 0.1 then way.Unit * math.min(way.Magnitude / full, 1) else Vector3.zero
		end
	end
	local function same(way: Vector3): (Vector3) -> Vector3
		return function() return way end
	end
	local function hit(c: Cast, t: Found, index: number, way: Vector3) api.applyHit(c.character, t.target, t.humanoid, t.root, way, index, c.kind) end
	local function area(c: Cast, center: Vector3, radius: number, index: number, aim: ((Vector3) -> Vector3)?, seen: { [Model]: boolean }?)
		local way, skip = aim or outward(center), seen or {}
		skip[c.character] = true
		api.eachTarget(CFrame.new(center + UP * 4), Vector3.new(radius * 2, 18, radius * 2), skip, function(target, humanoid, root)
			if ((root.Position - center) * FLAT).Magnitude > radius + 1 + (target:GetAttribute("Radius") or 0) then
				skip[target] = nil
				return
			end
			api.applyHit(c.character, target, humanoid, root, way(root.Position), index, c.kind)
		end)
	end
	-- Everybody close to a place, the nearest first. `free`: only those a power may take hold of.
	local function near(c: Cast, center: Vector3, radius: number, most: number?, free: boolean?): { Found }
		local found: { Found } = {}
		api.eachTarget(CFrame.new(center + UP * 4), Vector3.new(radius * 2, 24, radius * 2), { [c.character] = true }, function(target, humanoid, root)
			local far = ((root.Position - center) * FLAT).Magnitude
			if far > radius + (target:GetAttribute("Radius") or 0) then return end
			if free and not api.free(target, humanoid, root) then return end
			table.insert(found, { target = target, humanoid = humanoid, root = root, far = far })
		end)
		table.sort(found, function(a, b) return a.far < b.far end)
		while most and #found > most do table.remove(found) end
		return found
	end
	-- A box that runs along `origin`; everybody is hit once.
	local function run(c: Cast, origin: CFrame, length: number, width: number, time: number, index: number, way: Vector3?, seen: { [Model]: boolean }?)
		local steps = math.max(math.ceil(time / 0.05), 4)
		local step, skip = length / steps, seen or {}
		skip[c.character] = true
		for i = 1, steps do
			api.eachTarget(origin * CFrame.new(0, 3, -(i - 0.5) * step - 1), Vector3.new(width, 15, step + 3), skip, function(target, humanoid, root)
				api.applyHit(c.character, target, humanoid, root, way or origin.LookVector, index, c.kind)
			end)
			task.wait(time / steps)
		end
	end
	local function ahead(origin: CFrame, far: number): Vector3 return origin * Vector3.new(0, 0, -far) end
	local function line(c: Cast, from: Vector3, way: Vector3, length: number, width: number, index: number, push: Vector3?)
		local cf = CFrame.lookAlong(from, way) * CFrame.new(0, 2, -length / 2)
		api.eachTarget(cf, Vector3.new(width, 14, length + 2), { [c.character] = true }, function(target, humanoid, root)
			api.applyHit(c.character, target, humanoid, root, push or way, index, c.kind)
		end)
	end
	local function closest(c: Cast, room: number): Found? return near(c, c.at, room, 1)[1] end -- who was meant

	-- Takes hold of people: nobody else can hurt them, every client carries them along their path until `time` is over.
	local function hold(c: Cast, list: { Found }, time: number, pose: string, pathOf: (Found, number) -> any)
		local told = {}
		for i, t in list :: { any } do
			api.thaw(t.target, t.humanoid, false)
			t.from = t.root.CFrame
			t.root.AssemblyLinearVelocity = Vector3.zero
			t.root.Anchored = true
			t.target:SetAttribute("Held", true)
			api.stun(t.target, t.humanoid, time + 0.15)
			api.shield(t.humanoid, time + 0.15)
			t.path = pathOf(t, i)
			table.insert(told, { target = t.target, from = t.from, path = t.path, pose = pose, number = i })
		end
		if #told > 0 then remote:FireAllClients("hold", c.character, told, time) end
		task.delay(time * 0.6, function() -- the clients draw the way, the server only has to agree in the end
			for _, t in list :: { any } do
				if t.root.Parent and t.target:GetAttribute("Held") then t.root.CFrame = Heroes.along(t.path, t.from, time) end
			end
		end)
	end
	local function letGo(c: Cast, t: any, index: number, way: Vector3, place: Vector3?)
		if not t.root.Parent then return end
		t.target:SetAttribute("Held", nil)
		api.drop(t.humanoid)
		if t.humanoid.Health <= 0 then
			t.root.Anchored = false
			return
		end
		local back = place or t.from.Position
		t.root.CFrame = CFrame.lookAlong(back, -(if way.Magnitude > 0.1 then way.Unit else c.look))
		t.root.Anchored = false
		hit(c, t, index, way)
	end

	local POWERS: { [string]: { [string]: (Cast, any) -> () } } = {}

	local tools = table.clone(api)
	tools.send, tools.cue, tools.area, tools.hit, tools.hold, tools.letGo = send, cue, area, hit, hold, letGo
	local doubles, ride = Clones.bind(tools), Ride.bind(tools)
	POWERS.dragon = {
		four = doubles.cast,
		five = ride.cast,
	}
	POWERS.ice = {
		four = function(c, p)
			send(c)
			for i = 1, 2 do
				task.delay(p.time + (i - 1) * p.gap, area, c, c.at, p.radius, if i == 1 then c.hit else c.last)
			end
		end,
		five = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
	}
	POWERS.atom = {
		four = function(c, p)
			send(c)
			for i = 1, p.ticks do
				task.wait(p.time / p.ticks)
				if not alive(c) then return end
				line(c, c.root.Position, lookNow(c), p.length, p.width, if i == p.ticks then c.last else c.hit)
			end
		end,
		five = function(c, p)
			send(c)
			local from = c.origin.Position
			task.delay(0.34, area, c, from, p.radius, c.hit)
			task.delay(0.12, area, c, c.at, p.radius * 0.8, c.last)
		end,
	}
	POWERS.demon = {
		wave = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
		rain = function(c, p)
			send(c)
			for i = 1, p.ticks do
				area(c, c.at, p.radius * (0.35 + 0.6 * i / p.ticks), c.hit, inward(c.at, 14))
				task.wait(p.time / p.ticks)
			end
			area(c, c.at, p.radius, c.last)
		end,
		skill = function(c, p) -- the chains fly out, bite and tear everybody back
			local list = {}
			for _, t in near(c, c.origin.Position + c.look * p.range * 0.45, p.range * 0.62, nil, true) do
				local way = (t.root.Position - c.origin.Position) * FLAT
				if #list < p.most and way.Magnitude > 1 and way.Unit:Dot(c.look) > 0.2 then table.insert(list, t) end
			end
			local targets = {}
			for _, t in list do table.insert(targets, t.target) end
			send(c, { list = targets })
			task.wait(p.fly)
			for _, t in list do hit(c, t, c.hit, Vector3.zero) end
			local held = {}
			for _, t in list do
				if t.humanoid.Health > 0 and t.root.Parent and api.free(t.target, t.humanoid, t.root) then table.insert(held, t) end
			end
			local seat = CFrame.lookAlong(c.root.Position, lookNow(c))
			hold(c, held, p.time, "dangle", function(t, i)
				local to = (seat * CFrame.new((i - (#held + 1) / 2) * 3.4, 0.6, -6)).Position
				return { { p.time * 0.35, t.root.CFrame + UP * 1.4, "out" }, { p.time, CFrame.lookAt(to, to + (seat.Position - to) * FLAT), "in" } }
			end)
			task.wait(p.time)
			for i, t in held do letGo(c, t, c.last, seat.LookVector, (seat * CFrame.new((i - (#held + 1) / 2) * 3.4, 0.6, -6)).Position) end
		end,
		four = function(c, p) -- out of the shadow behind somebody's back
			local t = closest(c, 12)
			local place = c.at + UP * 3
			local face = c.look
			if t then
				local back = t.root.CFrame.LookVector * FLAT
				back = if back.Magnitude > 0.1 then back.Unit else c.look
				face = back
				place = Vector3.new(t.root.Position.X, math.max(t.root.Position.Y, c.at.Y + 2.9), t.root.Position.Z) - back * (4 + (t.target:GetAttribute("Radius") or 0))
			end
			send(c, { to = CFrame.lookAlong(place, face) })
			task.wait(0.2)
			area(c, place + face * 4 - UP * 3, p.radius, c.hit, same(face))
		end,
		five = function(c, p)
			send(c)
			for i = 1, p.ticks do
				task.wait(p.time / p.ticks)
				if not alive(c) then return end
				local list = near(c, c.root.Position, p.reach, p.most)
				local targets = {}
				for _, t in list do table.insert(targets, t.target) end
				if #targets > 0 then cue(c, targets, i == p.ticks) end
				for _, t in list do hit(c, t, if i == p.ticks then c.last else c.hit, outward(c.root.Position)(t.root.Position)) end
			end
		end,
		ult = function(c, p)
			local list = near(c, c.at, p.radius, p.most, true)
			if list[1] then -- the floor opens right under whoever was meant
				local root = list[1].root
				local floor = api.floorAt(root.Position)
				c.at = if floor.Y < root.Position.Y then floor else root.Position - UP * 2.9 -- not on the roof above them
				list = near(c, c.at, p.radius, p.most, true)
			end
			local targets = {}
			for _, t in list do table.insert(targets, t.target) end
			send(c, { list = targets })
			task.wait(p.grab)
			local caught = {}
			for _, t in list do
				if t.root.Parent and t.humanoid.Health > 0 and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) end
			end
			local rest = p.time - p.grab
			hold(c, caught, rest, "sink", function(t, i)
				local floor = Vector3.new(t.root.Position.X, c.at.Y, t.root.Position.Z)
				local mid = floor:Lerp(c.at, 0.35)
				local high = floor:Lerp(c.at, 0.12) + UP * (if i == 1 then 8.5 else 6 + i % 3 * 1.6)
				local turn = t.root.CFrame.Rotation
				local shake = CFrame.Angles(0, math.rad(if i % 2 == 0 then 30 else -30), math.rad(8))
				local pull = p.drag - p.grab
				return { -- up into the air, held there, one pull, he struggles, and then all the way down
					{ 0.35, CFrame.new(high) * turn, "out" },
					{ pull, CFrame.new(high + UP * 1.2) * turn * shake, "out" },
					{ pull + 0.2, CFrame.new(high - UP * 3) * turn * shake:Inverse(), "in" },
					{ pull + 0.42, CFrame.new(high - UP * 2.4) * turn, "out" },
					{ p.under - p.grab, CFrame.new(mid - UP * 7) * turn * shake, "in" },
					{ rest, CFrame.new(mid - UP * 9) * turn },
				}
			end)
			for _ = 1, 4 do
				area(c, c.at, p.radius, c.hit, inward(c.at, 10))
				task.wait(rest / 4)
			end
			for i, t in caught do
				local angle = i / #caught * 2 * math.pi
				local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
				letGo(c, t, c.last, out, c.at + out * 3 + UP * 4)
			end
			area(c, c.at, p.radius * 0.8, c.last)
		end,
	}
	POWERS.bolt = {
		wave = function(c, p)
			local first = closest(c, 14)
			local list, seen = {}, {}
			local t = first
			while t and #list < p.most do
				table.insert(list, t)
				seen[t.target] = true
				local nextOne = nil
				for _, other in near(c, t.root.Position, p.jump) do
					if not seen[other.target] then
						nextOne = other
						break
					end
				end
				t = nextOne
			end
			local targets = {}
			for _, f in list do table.insert(targets, f.target) end
			send(c, { list = targets })
			local from = c.origin.Position
			for _, f in list do
				local way = (f.root.Position - from) * FLAT
				if f.humanoid.Health > 0 then hit(c, f, c.hit, if way.Magnitude > 0.1 then way.Unit else c.look) end
				from = f.root.Position
				task.wait(p.gap)
			end
		end,
		rain = function(c, p)
			send(c)
			task.wait(0.4)
			for i = 1, p.ticks do
				local spot = c.at + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * p.radius * 0.7
				local list = near(c, c.at, p.radius)
				if i % 3 ~= 0 and #list > 0 then spot = api.floorAt(list[rng:NextInteger(1, #list)].root.Position) end
				cue(c, spot, false)
				area(c, spot, 6, c.hit)
				task.wait(p.time / p.ticks)
			end
			cue(c, c.at, true)
			area(c, c.at, p.radius * 0.8, c.last)
		end,
		skill = function(c, p)
			send(c)
			local start = c.origin.Position + c.look * 4
			for i = 1, p.ticks do
				task.wait(p.time / p.ticks)
				area(c, start + c.look * p.speed * p.time * i / p.ticks - UP * 3, p.radius, c.hit)
			end
			area(c, start + c.look * p.speed * p.time - UP * 3, p.radius, c.last)
		end,
		four = function(c, p)
			send(c)
			line(c, c.origin.Position, c.look, p.length, p.width, c.hit, UP * 0.01)
		end,
		five = function(c, p)
			send(c)
			for i = 1, p.ticks do
				task.wait(p.time / p.ticks)
				if not alive(c) then return end
				area(c, c.root.Position - UP * 3, p.radius, if i == p.ticks then c.last else c.hit)
			end
		end,
		ult = function(c, p)
			send(c)
			task.wait(p.time)
			local seen = {}
			area(c, c.at, p.radius * 0.6, c.last, nil, seen)
			area(c, c.at, p.radius, c.hit, nil, seen)
			for i = 1, p.ticks do -- the charge runs on through the floor
				task.wait(p.after / p.ticks)
				local angle = i * 2.4
				local spot = c.at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * p.radius * 0.62
				cue(c, spot)
				area(c, spot, 8, c.hit)
			end
		end,
	}
	POWERS.water = {
		wave = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
		rain = function(c, p)
			send(c)
			for i = 1, p.ticks do
				local angle, far = i * 2.4, p.radius * (0.25 + 0.65 * ((i * 0.37) % 1))
				local spot = c.at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * far
				local list = near(c, c.at, p.radius)
				if i % 2 == 1 and #list > 0 then spot = api.floorAt(list[(i // 2) % #list + 1].root.Position) end
				cue(c, spot)
				task.delay(0.16, area, c, spot, 5.5, c.hit)
				task.wait(p.time / p.ticks)
			end
		end,
		skill = function(c, p)
			send(c)
			for _ = 1, p.ticks do
				area(c, c.at, p.radius, c.hit, function(at) -- round and round and in
					local way = (c.at - at) * FLAT
					if way.Magnitude < 1 then return Vector3.zero end
					return (way.Unit + Vector3.new(way.Unit.Z, 0, -way.Unit.X)) * math.min(way.Magnitude / 11, 0.8)
				end)
				task.wait(p.time / p.ticks)
			end
			area(c, c.at, p.radius * 0.8, c.last)
		end,
		four = function(c, p)
			local t = closest(c, 14)
			send(c, { target = t and t.target })
			task.wait(p.time)
			local place = if t and t.root.Parent then t.root.Position - UP * 3 else c.at
			if (place - c.at).Magnitude > 22 then place = c.at end -- jumped away
			area(c, place, p.radius, c.hit, same(c.look))
		end,
		five = function(c, p)
			local t = near(c, c.at, 14, 1, true)[1]
			send(c, { target = t and t.target })
			for i = 1, 5 do task.delay(i * p.time / 5, api.heal, c.character, c.humanoid, p.heal / 5) end
			if not t then return end
			task.wait(0.14)
			if not t.root.Parent or not api.free(t.target, t.humanoid, t.root) then return end
			local base = t.root.CFrame
			hold(c, { t }, p.time, "float", function()
				return { { 0.7, base + UP * 5.5, "out" }, { p.time * 0.62, (base + UP * 6.6) * CFrame.Angles(0.3, 1.6, 0.2) }, { p.time, (base + UP * 5.8) * CFrame.Angles(-0.2, 3.1, 0) } }
			end)
			task.wait(p.time)
			letGo(c, t, c.last, c.look, base.Position + UP * 5.8)
		end,
		ult = function(c, p)
			local list = near(c, c.at, p.radius, p.most, true)
			send(c)
			task.wait(0.7)
			local caught = {}
			for _, t in list do
				if t.root.Parent and t.humanoid.Health > 0 and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) end
			end
			local rest = p.time - 0.7
			hold(c, caught, rest, "float", function(t, i)
				local way = (t.root.Position - c.at) * FLAT
				return { orbit = c.at, time = rest, angle = math.atan2(way.Z, way.X) + (i - 1) * 0.3, turns = 2.6, low = 3, high = 16, wide = math.max(way.Magnitude, 8), near = 3, fall = rest * 0.74, wind = 1.15 }
			end)
			for _ = 1, p.ticks do
				area(c, c.at, p.radius, c.hit, inward(c.at, 12))
				task.wait(rest / p.ticks)
			end
			for i, t in caught do
				local angle = i / #caught * 2 * math.pi
				local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
				letGo(c, t, c.last, out, c.at + out * 4 + UP * 4)
			end
			area(c, c.at, p.radius, c.last)
		end,
	}
	POWERS.earth = {
		wave = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
		rain = function(c, p)
			local spots = {}
			local list = near(c, c.at, p.radius * 1.8)
			for i = 1, p.count do
				local t = list[i]
				spots[i] = if t then api.floorAt(t.root.Position) else c.at + Vector3.new(math.cos(i * 2.1), 0, math.sin(i * 2.1)) * (if i == 1 then 0 else 7)
			end
			send(c, { list = spots })
			for i, spot in spots do task.delay(0.35 + (i - 1) * p.gap + p.time, area, c, spot, p.radius, c.hit) end
		end,
		skill = function(c, p)
			send(c)
			for _ = 1, p.ticks do
				area(c, c.at, p.radius, c.hit, function() return Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) end)
				task.wait(p.time / p.ticks)
			end
			area(c, c.at, p.radius, c.last)
		end,
		four = function(c, p)
			send(c)
			area(c, c.root.Position - UP * 3, p.radius * 0.75, c.hit) -- the stones shoot up
			api.armor(c.humanoid, p.armor, p.time)
			task.wait(p.time)
			if alive(c) then area(c, c.root.Position - UP * 3, p.radius, c.hit) end
		end,
		five = function(c, p)
			local t = closest(c, 10)
			if t then c.at = api.floorAt(t.root.Position) end
			send(c)
			task.wait(p.time)
			area(c, c.at, p.radius, c.hit, same(c.look))
		end,
		ult = function(c, p) -- caught between two palms
			local list = near(c, c.at, p.radius, p.most, true)
			send(c)
			task.wait(p.grab)
			local caught = {}
			for _, t in list do
				if t.root.Parent and t.humanoid.Health > 0 and api.free(t.target, t.humanoid, t.root) then table.insert(caught, t) end
			end
			local rest = p.time - p.grab
			hold(c, caught, rest + 0.1, "dangle", function(t, i)
				local seat = c.at + c.look * ((i - (#caught + 1) / 2) * 2.4) + UP * (6.5 + (i % 2) * 2.5)
				return { { rest * 0.75, CFrame.lookAlong(seat, -c.look), "out" }, { rest + 0.1, CFrame.lookAlong(seat, -c.look) } }
			end)
			task.wait(rest)
			for _, t in caught do letGo(c, t, c.last, -c.look, c.at + UP * 6) end
			area(c, c.at, p.radius, c.last)
		end,
	}
	POWERS.wind = {
		wave = function(c, p)
			send(c)
			for i = 1, p.count do
				local cf = c.origin * CFrame.Angles(0, math.rad((i - (p.count + 1) / 2) * 7), 0)
				task.delay((i - 1) * p.gap, run, c, cf, p.length, p.width, p.time, c.hit)
			end
		end,
		rain = function(c, p)
			send(c)
			for _ = 1, p.ticks do
				area(c, c.at, p.radius, c.hit, inward(c.at, 9))
				task.wait(p.time / p.ticks)
			end
			area(c, c.at, p.radius, c.last)
		end,
		skill = function(c, p)
			send(c)
			for i = 1, p.ticks do
				task.wait(p.time / p.ticks)
				if not alive(c) then return end
				area(c, c.root.Position - UP * 3, p.radius, if i == p.ticks then c.last else c.hit)
			end
		end,
		four = function(c, p)
			send(c)
			task.wait(p.time + 0.06)
			if alive(c) then area(c, if (c.root.Position - c.at).Magnitude < 24 then c.root.Position - UP * 3 else c.at, p.radius, c.hit) end
		end,
		five = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
		ult = function(c, p)
			send(c)
			task.wait(0.5)
			local caught = near(c, c.at, p.radius, p.most, true)
			local rest = p.time - 0.5
			hold(c, caught, rest, "dangle", function(t, i)
				local way = (t.root.Position - c.at) * FLAT
				return { orbit = c.at, time = rest, angle = math.atan2(way.Z, way.X), turns = 4.4 + (i % 3) * 0.5, low = 2.5, high = 20 + (i % 3) * 5, wide = math.max(way.Magnitude, 7), near = 11 + (i % 3) * 2 }
			end)
			for _ = 1, p.ticks do
				area(c, c.at, p.radius, c.hit, inward(c.at, 14))
				task.wait(rest / p.ticks)
			end
			for _, t in caught do
				local place = Heroes.along((t :: any).path, (t :: any).from, rest).Position
				letGo(c, t, c.last, outward(c.at)(place), place)
			end
			area(c, c.at, p.radius, c.last)
		end,
	}
	POWERS.light = {
		wave = function(c, p)
			send(c)
			local count: { [Model]: number } = {}
			for i = 1, p.count do
				local origin = c.origin * CFrame.Angles(0, math.rad(p.angle * ((i - 1) / (p.count - 1) - 0.5)), 0)
				task.delay(math.abs(i - (p.count + 1) / 2) * 0.05, function()
					local seen = { [c.character] = true }
					for s = 1, 8 do
						api.eachTarget(origin * CFrame.new(0, 2, -(s - 0.5) * p.length / 8 - 1), Vector3.new(4, 12, p.length / 8 + 3), seen, function(target, humanoid, root)
							count[target] = (count[target] or 0) + 1
							if count[target] <= p.most then api.applyHit(c.character, target, humanoid, root, origin.LookVector, c.hit, c.kind) end
						end)
						task.wait(p.time / 8)
					end
				end)
			end
		end,
		rain = function(c, p)
			send(c)
			local place = c.at
			task.wait(0.4)
			for i = 1, p.ticks do
				local t = near(c, place, 26, 1)[1]
				if t then
					local way = (t.root.Position - place) * FLAT
					place += if way.Magnitude > 0.1 then way.Unit * math.min(way.Magnitude, p.speed * p.time / p.ticks) else Vector3.zero
				end
				cue(c, place, p.time / p.ticks)
				area(c, place, p.radius, if i == p.ticks then c.last else c.hit)
				task.wait(p.time / p.ticks)
			end
		end,
		skill = function(c, p)
			send(c, { at = api.floorAt(c.root.Position) })
			local center = api.floorAt(c.root.Position)
			for i = 1, p.ticks do
				task.wait(p.time / p.ticks)
				area(c, center, p.radius, if i == p.ticks then c.last else c.hit)
				if alive(c) and ((c.root.Position - center) * FLAT).Magnitude < p.radius then api.heal(c.character, c.humanoid, p.heal) end
			end
		end,
		four = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
		five = function(c, p)
			send(c)
			api.shield(c.humanoid, p.time)
			task.wait(p.time)
			if alive(c) then area(c, c.root.Position - UP * 3, p.radius, c.hit) end
		end,
		ult = function(c, p)
			send(c)
			task.wait(p.time)
			local seen = {}
			area(c, c.at, p.radius, c.last, nil, seen)
			for i = 0, 1 do -- a cross of light
				local way = if i == 0 then c.look else Vector3.new(c.look.Z, 0, -c.look.X)
				seen[c.character] = true
				api.eachTarget(CFrame.lookAlong(c.at + UP * 3, way), Vector3.new(8, 14, p.cross * 2), seen, function(target, humanoid, root)
					api.applyHit(c.character, target, humanoid, root, outward(c.at)(root.Position), c.hit, c.kind)
				end)
			end
		end,
	}
	POWERS.poison = {
		wave = function(c, p)
			send(c)
			task.wait(p.time)
			area(c, c.at, p.radius, c.hit)
			for _ = 1, p.ticks do
				task.wait(p.stay / p.ticks)
				area(c, c.at, p.radius * 0.9, c.last, same(Vector3.zero))
			end
		end,
		rain = function(c, p)
			local list = near(c, c.at, p.radius, p.most)
			local targets = {}
			for _, t in list do table.insert(targets, t.target) end
			send(c, { list = targets })
			for _, t in list do api.bind(t.target, t.humanoid, p.time) end
			for _ = 1, p.ticks do
				task.wait(p.time / p.ticks)
				for _, t in list do
					if t.humanoid.Health > 0 and t.root.Parent then hit(c, t, c.hit, Vector3.zero) end
				end
			end
			area(c, c.at, p.radius, c.last)
		end,
		skill = function(c, p)
			send(c)
			for _ = 1, p.ticks do
				area(c, c.at, p.radius, c.hit, same(Vector3.zero))
				for _, t in near(c, c.at, p.radius) do api.slow(t.target, t.humanoid, 8, 1) end
				task.wait(p.time / p.ticks)
			end
		end,
		four = function(c, p)
			send(c)
			run(c, c.origin, p.length, p.width, p.time, c.hit)
		end,
		five = function(c, p)
			send(c)
			local place = c.origin.Position + UP * 2
			local goal = near(c, c.at, 18, 1)[1]
			for _ = 1, p.ticks do
				if not goal or goal.humanoid.Health <= 0 or not goal.root.Parent then goal = near(c, place, 34, 1)[1] end
				local to = if goal then goal.root.Position else c.at + UP * 3
				local way = to - place
				place += if way.Magnitude > 0.1 then way.Unit * math.min(way.Magnitude, p.speed * p.time / p.ticks) else Vector3.zero
				cue(c, place, p.time / p.ticks)
				task.wait(p.time / p.ticks)
				area(c, place - UP * 3, p.radius, c.hit)
			end
		end,
		ult = function(c, p)
			send(c)
			task.wait(0.9)
			for i = 1, p.ticks do -- the heads bite in turn
				local list = near(c, c.at, p.radius)
				local angle = i * 2.1
				local spot = c.at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * p.radius * 0.55
				if #list > 0 then spot = api.floorAt(list[(i - 1) % #list + 1].root.Position) end
				cue(c, (i - 1) % 3 + 1, spot)
				task.wait(0.22)
				area(c, spot, 8, c.hit)
				task.wait(math.max((p.time - 0.9) / p.ticks - 0.22, 0.05))
			end
			cue(c, 0, c.at)
			task.wait(0.3)
			area(c, c.at, p.radius, c.last)
		end,
	}

	-- The ultimate of fire (DiveFX): whoever is still there when the dragon breaks out goes up with him in his jaws, the hero on his head, and down into the ground, which nobody survives.
	local function dive(character: Model, root: BasePart, origin: CFrame, p: any)
		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
		local at = origin.Position
		local c: Cast = { character = character, humanoid = humanoid, root = root, kind = "dragon", slot = "ult", p = p, hit = Moves.ULT, last = Moves.ULT_END, origin = origin, look = origin.LookVector, at = at }
		api.shield(humanoid, p.time + p.land + 0.2)
		task.wait(p.burst)
		local rest = p.time - p.burst
		local caught, bitten = {}, {}
		for _, t in near(c, at, p.radius, p.most, true) do
			bitten[t.target] = true
			table.insert(caught, t)
		end
		area(c, at, p.radius, c.hit, same(Vector3.zero), bitten) -- bosses and whoever has no room in his jaws
		hold(c, caught, rest + 0.1, "dangle", function(_, i)
			local row = (i + 1) // 2
			return { mouth = character, seat = Vector3.new(0, if i == 1 and #caught == 1 then 0 elseif i % 2 == 0 then 2.4 else -2.4, (row - 1) * 2.6) }
		end)
		local rider: Found? = nil
		if alive(c) and not root.Anchored and not character:GetAttribute("Held") and not character:GetAttribute("Caged") then
			local h: Found = { target = character, humanoid = humanoid, root = root, far = 0 }
			rider = h
			hold(c, { h }, rest + p.land, "rider", function() return { crown = character, leap = p.leap, off = rest + p.off, time = rest + p.land } end)
		end
		task.wait(rest)
		local seen = {}
		for i, t in caught do
			seen[t.target] = true
			local out = CFrame.Angles(0, (if i % 2 == 0 then 1 else -1) * (i // 2) * 0.45, 0) * c.look -- away from the hero, who leaps out of the fire to the other side
			letGo(c, t, c.last, out, at + out * 5 + UP * 4)
			api.kill(t.target, t.humanoid)
		end
		for _, t in near(c, at, p.radius) do -- who stood there when he came down
			if seen[t.target] then continue end
			hit(c, t, c.last, outward(at)(t.root.Position))
			api.kill(t.target, t.humanoid)
		end
		task.wait(p.land)
		if rider and root.Parent then
			character:SetAttribute("Held", nil)
			root.Anchored = false
		end
	end

	return function(c)
		c.p = Heroes.list[c.kind].powers[c.slot]
		c.hit = Heroes.index(c.slot)
		c.last = c.hit + 1
		POWERS[c.kind][c.slot](c, c.p)
	end, doubles.burst, ride, dive
end

return Powers
