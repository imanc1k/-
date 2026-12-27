-- What the powers of HeroData do to people. Only the server uses this: it finds the victims, deals the damage and holds or moves them.
-- `play` runs at the moment of the release and tells every client "cast" (the effect), later "cue" (something new to draw) and "hold" (who is carried where).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Clones = require(ReplicatedStorage:WaitForChild("HeroClones")) :: any
local Nucleus = require(ReplicatedStorage:WaitForChild("HeroAtom")) :: any
local Frost = require(ReplicatedStorage:WaitForChild("HeroFrost")) :: any
local Gale = require(ReplicatedStorage:WaitForChild("HeroGale")) :: any
local Tide = require(ReplicatedStorage:WaitForChild("HeroTide")) :: any
local Venom = require(ReplicatedStorage:WaitForChild("HeroVenom")) :: any
local Stone = require(ReplicatedStorage:WaitForChild("HeroStone")) :: any
local Storm = require(ReplicatedStorage:WaitForChild("HeroStorm")) :: any
local Dawn = require(ReplicatedStorage:WaitForChild("HeroDawn")) :: any
local Fiend = require(ReplicatedStorage:WaitForChild("HeroFiend")) :: any
local Void = require(ReplicatedStorage:WaitForChild("HeroVoid")) :: any
local Ride = require(ReplicatedStorage:WaitForChild("HeroRide")) :: any

local Powers = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local rng = Random.new()

type Cast = { player: Player?, character: Model, humanoid: Humanoid, root: BasePart, kind: string, slot: string, p: any, hit: number, last: number, origin: CFrame, look: Vector3, at: Vector3 }
type Found = { target: Model, humanoid: Humanoid, root: BasePart, far: number }

-- api: remote, applyHit, eachTarget, thaw, stun, shield, drop (ends a shield), kill, slow, bind (feet), armor, heal, floorAt
-- Gives back: play a power, send the fire doubles of somebody off (false if there are none), his dragon: steer and burst, the ultimate of fire, the ice hero: jump off the wave and throw a spear, the wind hero: dive, and those with second presses of their own.
function Powers.bind(api: any): ((Cast) -> (), (Model) -> boolean, any, (Model, BasePart, CFrame, any) -> (), any, any, any, any, any)
	local remote = api.remote

	local function send(c: Cast, data: { [string]: any }?)
		local d = data or {}
		d.from, d.at, d.seed = c.origin, d.at or c.at, rng:NextInteger(1, 1e6)
		remote:FireAllClients("cast", c.character, c.kind, c.slot, d)
	end
	local function cue(c: Cast, ...) remote:FireAllClients("cue", c.character, c.kind, c.slot, ...) end
	local function alive(c: Cast): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil end
	local function outward(center: Vector3): (Vector3) -> Vector3
		return function(p)
			local way = (p - center) * FLAT
			return if way.Magnitude > 0.1 then way.Unit else Vector3.xAxis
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
	tools.missed = function(c: Cast) api.missed(c.player, c.character, c.kind, c.slot) end
	tools.send, tools.cue, tools.area, tools.near, tools.hit, tools.hold, tools.letGo = send, cue, area, near, hit, hold, letGo
	local doubles, ride, frost, nucleus, gale, tide, venom, stone, storm, dawn, fiend = Clones.bind(tools), Ride.bind(tools), Frost.bind(tools), Nucleus.bind(tools), Gale.bind(tools), Tide.bind(tools), Venom.bind(tools), Stone.bind(tools), Storm.bind(tools), Dawn.bind(tools), Fiend.bind(tools)
	POWERS.dragon = {
		four = doubles.cast,
		five = ride.cast,
	}
	POWERS.ice = frost.cast
	POWERS.atom = nucleus.cast
	POWERS.wind = gale.cast
	POWERS.water = tide.cast
	POWERS.demon = fiend.cast
	POWERS.bolt = storm.cast
	POWERS.earth = stone.cast
	POWERS.light = dawn.cast
	POWERS.poison = venom.cast
	POWERS.void = Void.bind(tools).cast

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
	end, doubles.burst, ride, dive, frost, nucleus, gale, stone, storm, dawn, fiend
end

return Powers
