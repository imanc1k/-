-- The dragon the fire hero steers: he flies where the player looks, seizes the first enemy he touches, carries him in his jaws and blows up with him.
-- The hero stands still meanwhile and can be hit: too much damage and the dragon goes out. Only the server uses this; the pictures and the steering are in RideFX.
-- The client says where the dragon is, the server lets him go no faster than he can, not through walls and not too far, and decides who is caught.
local Players = game:GetService("Players")
local Ride = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local STEP = 0.05
local FRESH = 0.4 -- so long the last word of the client counts; after that the dragon flies by himself

type Flight = { cast: any, pos: Vector3, look: Vector3, goal: Vector3?, toldAt: number, room: number, prey: any?, over: boolean, stop: string? }
local flights: { [Model]: Flight } = {} -- by their owner

local function sound(v: any): boolean -- a real place or direction, not something a cheater has made up
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

-- `api` as in HeroPowers. Also gives: send, cue, hit, hold, letGo.
function Ride.bind(api: any)
	local tools = {}

	local function nearest(owner: Model, from: Vector3, sight: number): BasePart?
		local best, far = nil, sight
		api.eachTarget(CFrame.new(from), Vector3.one * sight * 2, { [owner] = true }, function(_, _, root)
			local gap = (root.Position - from).Magnitude
			if gap < far then best, far = root, gap end
		end)
		return best
	end

	local function finish(owner: Model, f: Flight, how: string) -- how: "blast" or "fade"
		if f.over then return end
		f.over = true
		flights[owner] = nil
		local c, p = f.cast, f.cast.p
		if owner.Parent then owner:SetAttribute("Riding", nil) end
		if c.humanoid.Parent then
			c.humanoid:SetAttribute("Riding", nil)
			api.pace(c.humanoid)
		end
		api.cue(c, "over", f.pos, how)
		local way = f.look * FLAT
		way = if way.Magnitude > 0.1 then way.Unit else c.look
		local skip = { [owner] = true }
		if f.prey then
			skip[f.prey.target] = true
			api.letGo(c, f.prey, if how == "blast" then c.last else c.hit, way, f.pos)
		end
		if how ~= "blast" then return end
		api.eachTarget(CFrame.new(f.pos), Vector3.one * p.radius * 2, skip, function(target, humanoid, root)
			local off = root.Position - f.pos
			if off.Magnitude > p.radius + 1 + (target:GetAttribute("Radius") or 0) then
				skip[target] = nil
				return
			end
			off *= FLAT
			api.applyHit(owner, target, humanoid, root, if off.Magnitude > 0.1 then off.Unit else way, c.last, c.kind)
		end)
	end

	local function fly(f: Flight, dt: number, walls: RaycastParams)
		local p = f.cast.p
		local now = os.clock()
		if now - f.toldAt > FRESH then -- nobody steers: straight on, a little towards the next enemy
			local prey = if f.prey then nil else nearest(f.cast.character, f.pos, 40)
			local way = if prey then prey.Position - f.pos else Vector3.zero
			if way.Magnitude > 1 then
				local look = f.look:Lerp(way.Unit, math.min(p.turn * dt, 1))
				if look.Magnitude > 0.1 then f.look = look.Unit end
			end
			f.goal = f.pos + f.look * p.speed * dt
		end
		f.room = math.min(f.room + p.speed * 1.12 * dt, p.speed * 0.35) -- a late message may be caught up with, more is not allowed
		local way = (f.goal or f.pos) - f.pos
		if way.Magnitude < 0.01 then return end
		way = way.Unit * math.min(way.Magnitude, f.room)
		f.room -= way.Magnitude
		local wall = workspace:Raycast(f.pos, way + way.Unit * 1.5, walls)
		local to = if wall then wall.Position + wall.Normal * 1.6 else f.pos + way
		local home = f.cast.origin.Position
		local off = (to - home) * FLAT
		if off.Magnitude > p.leash then off = off.Unit * p.leash end
		f.pos = Vector3.new(home.X + off.X, math.clamp(to.Y, home.Y - 30, home.Y + p.high), home.Z + off.Z)
	end

	function tools.cast(c: any, p: any)
		local owner = c.character :: Model
		if flights[owner] then finish(owner, flights[owner], "fade") end
		local start = c.origin * Vector3.new(0, 0.75, -2.5)
		local f: Flight = { cast = c, pos = start, look = c.look, toldAt = 0, room = 0, over = false }
		flights[owner] = f
		owner:SetAttribute("Riding", true)
		c.humanoid:SetAttribute("Riding", true)
		api.pace(c.humanoid)
		api.send(c, { start = start })
		local born, health = os.clock(), c.humanoid.Health
		local ends = born + p.time
		local walls, looked, told = api.solid(), born, 0
		local touched: { [Model]: number } = {}
		while not f.over do
			local dt = task.wait(STEP)
			if f.over then return end
			local now = os.clock()
			local health_ = c.humanoid.Health
			if health_ > health then health = health_ end
			if not owner.Parent or not c.root.Parent or health_ <= 0 or health - health_ >= p.breaks or not api.plays(owner, "dragon") or owner:GetAttribute("Held") or owner:GetAttribute("Caged")
				or c.player and (not c.player.Parent or c.player:GetAttribute("Watching")) then
				return finish(owner, f, "fade")
			end
			if now >= ends or f.stop then return finish(owner, f, "blast") end
			if now - looked > 0.5 then walls, looked = api.solid(), now end
			fly(f, math.min(dt, 0.2), walls)
			if now - told > 0.09 then
				told = now
				api.cue(c, "at", f.pos, f.look)
			end
			if f.prey then
				if not f.prey.root.Parent or f.prey.humanoid.Health <= 0 or not f.prey.target:GetAttribute("Held") then f.prey = nil end
				continue
			end
			local skip = { [owner] = true }
			for target, till in touched do if till > now then skip[target] = true end end
			api.eachTarget(CFrame.new(f.pos), Vector3.one * p.bite * 2, skip, function(target, humanoid, root)
				if f.prey or f.over then return end
				if (root.Position - f.pos).Magnitude > p.bite + 1 + (target:GetAttribute("Radius") or 0) then return end
				touched[target] = now + 1
				local free = api.free(target, humanoid, root)
				local t = { target = target, humanoid = humanoid, root = root }
				api.hit(c, t, c.hit, f.look * FLAT)
				if not free or humanoid.Health <= 0 or not root.Parent then return end -- bosses are only bitten
				f.prey = t
				ends = math.min(ends, now + p.carry)
				api.hold(c, { t }, ends - now + 0.4, "dangle", function() return { mouth = owner } end)
				api.cue(c, "eat", target)
			end)
		end
	end

	-- Every word of the client about his dragon.
	function tools.steer(owner: Model, pos: any, look: any)
		local f = flights[owner]
		if not f or not sound(pos) or not sound(look) or look.Magnitude < 0.5 then return end
		f.goal, f.look, f.toldAt = pos, look.Unit, os.clock()
	end
	-- The second press. Says no if there is no dragon.
	function tools.burst(owner: Model): boolean
		local f = flights[owner]
		if not f then return false end
		f.stop = "blast"
		return true
	end
	return tools
end

Players.PlayerRemoving:Connect(function(player)
	local f = player.Character and flights[player.Character]
	if f then f.stop = "blast" end
end)

return Ride
