-- What the powers of the atom hero do to people: the chain reaction, the decay of an arm or a leg, the black hole, the accelerator, the quantum copies, and his own part in the glass cube.
-- Only the server uses this; the pictures are in NucleusFX and DecayFX, all numbers in HeroData.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Nucleus = {}
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local rng = Random.new()

-- Which parts of the body belong to an arm or a leg, for both kinds of bodies.
local LIMBS: { [string]: { string } } = {
	RightArm = { "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" }, LeftArm = { "LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm" },
	RightLeg = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }, LeftLeg = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg" },
}

-- `api` as in HeroPowers. Also gives: send, cue, area, near, hit, hold, letGo.
function Nucleus.bind(api: any)
	local tools = { cast = {} }
	local cast: { [string]: (any, any) -> () } = tools.cast :: any

	local function alive(c: any): boolean return c.humanoid.Health > 0 and c.root.Parent ~= nil and c.character.Parent ~= nil end
	local function lookNow(c: any): Vector3
		local look = c.root.CFrame.LookVector * FLAT
		return if look.Magnitude > 0.01 then look.Unit else c.look
	end
	local function free(c: any): boolean -- may he be led along a way of his own?
		return alive(c) and not c.root.Anchored and not c.character:GetAttribute("Held") and not c.character:GetAttribute("Caged")
	end
	local function own(c: any): any return { target = c.character, humanoid = c.humanoid, root = c.root, far = 0 } end
	local function release(c: any)
		if not c.root.Parent then return end
		c.character:SetAttribute("Held", nil)
		c.root.Anchored = false
	end
	local function outward(way: Vector3, otherwise: Vector3): Vector3
		local flat = way * FLAT
		return if flat.Magnitude > 0.3 then flat.Unit else otherwise
	end

	-- The chain reaction: one atom, then two, then four, every generation hits harder. ----------------------------------------
	type Shot = { from: Vector3, target: any?, to: Vector3 }
	function cast.wave(c, p)
		local start = c.root.Position + c.look * 2 + UP
		local first = api.near(c, c.at, p.catch, 1)[1]
		if not first then -- or whoever stands in the way
			local walls = api.solid()
			for _, t in api.near(c, c.root.Position, p.range) do
				local way = (t.root.Position - c.root.Position) * FLAT
				if way.Magnitude > 1 and way.Unit:Dot(c.look) > 0.96 and not workspace:Raycast(start, t.root.Position - start, walls) then first = t break end
			end
		end
		local shots: { Shot } = { { from = start, target = first, to = if first then first.root.Position else c.at + UP * 1.5 } }
		local seen: { [Model]: number } = {}
		for generation = 1, p.generations do
			local told = {}
			local time = if generation == 1 then math.clamp((shots[1].to - start).Magnitude / p.speed, 0.08, 0.6) else p.fly
			for _, s in shots do table.insert(told, { from = s.from, to = s.to, target = s.target and s.target.target }) end
			if generation == 1 then api.send(c, { shots = told, time = time }) else api.cue(c, "split", told, time, generation) end
			task.wait(time)
			local next: { Shot } = {}
			for _, s in shots do
				local t = s.target
				local place = if t and t.root.Parent then t.root.Position else s.to
				if t and t.root.Parent and t.humanoid.Health > 0 then
					seen[t.target] = (seen[t.target] or 0) + 1
					api.applyHit(c.character, t.target, t.humanoid, t.root, outward(place - s.from, c.look), if generation == p.generations then c.last else c.hit, c.kind, 1 + (generation - 1) * p.grow)
				elseif not t then
					api.area(c, place, p.radius, c.hit)
				end
				if generation == p.generations or not t then continue end
				local found = 0
				for _, other in api.near(c, place, p.jump) do -- those who have had least of it come first
					if found == 2 then break end
					if (seen[other.target] or 0) == 0 and other.target ~= t.target then
						seen[other.target] = 0.5
						found += 1
						table.insert(next, { from = place, target = other, to = other.root.Position })
					end
				end
				if found < 2 and (seen[t.target] or 0) < 2 and t.humanoid.Health > 0 then -- nobody else: it flies a loop and comes back
					table.insert(next, { from = place, target = t, to = place })
				end
			end
			if #next == 0 then break end
			shots = next
			task.wait(p.gap)
		end
	end

	-- The decay: the camera goes into an arm or a leg, down to its atoms, and they go off. It comes back when that enemy or the hero himself has died. ----
	local function mend(target: Model, limb: string)
		target:SetAttribute("Lost" .. limb, nil)
		for _, part in target:GetDescendants() do
			local was = part:GetAttribute("Decayed")
			if was and part:GetAttribute("Limb") == limb then
				(part :: BasePart).Transparency = was
				part:SetAttribute("Decayed", nil)
				local glow = part:FindFirstChild("DecayGlow")
				if glow then glow:Destroy() end
			end
		end
	end
	local function lose(target: Model, limb: string) -- nothing but a faint shape of light is left of it
		target:SetAttribute("Lost" .. limb, true)
		local gone: { [Instance]: boolean } = {}
		for _, name in LIMBS[limb] do
			local part = target:FindFirstChild(name)
			if part and part:IsA("BasePart") then gone[part] = true end
		end
		for _, item in target:GetChildren() do -- what he wears there goes too
			local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
			local weld = handle and handle:FindFirstChildWhichIsA("Weld")
			if handle and weld and weld.Part1 and gone[weld.Part1] then gone[handle] = false end
		end
		local costume = target:FindFirstChild("Costume")
		for _, item in if costume then costume:GetChildren() else {} do
			local weld = item:FindFirstChildWhichIsA("Weld")
			if weld and weld.Part0 and gone[weld.Part0] then gone[item] = false end
		end
		for part, body in gone do
			part:SetAttribute("Decayed", (part :: BasePart).Transparency)
			part:SetAttribute("Limb", limb);
			(part :: BasePart).Transparency = 1
			if not body then continue end
			local glow = Instance.new("ParticleEmitter")
			glow.Name = "DecayGlow"
			glow.Texture = "rbxassetid://__GLOWWHITE__"
			glow.Color = ColorSequence.new(Color3.fromRGB(240, 200, 255), Color3.fromRGB(150, 50, 255))
			glow.LightEmission, glow.LightInfluence, glow.Brightness = 1, 0, 2
			glow.Rate, glow.Lifetime, glow.Speed, glow.SpreadAngle = 12, NumberRange.new(0.5, 0.9), NumberRange.new(0.1, 0.5), Vector2.new(180, 180)
			glow.Size, glow.Transparency = NumberSequence.new(0.34, 0.1), NumberSequence.new(0.25, 1)
			glow.LockedToPart = true
			glow.Parent = part
		end
	end
	function cast.rain(c, p)
		local prey = api.near(c, c.at, p.catch, 1)[1]
		if not prey then
			api.send(c, { miss = true })
			return api.missed(c)
		end
		local target, humanoid = prey.target, prey.humanoid
		local owner = c.character
		local choice = {}
		for _, sort in { "Arm", "Leg" } do
			if not target:GetAttribute("LostRight" .. sort) and not target:GetAttribute("LostLeft" .. sort) then table.insert(choice, (if rng:NextNumber() < 0.5 then "Right" else "Left") .. sort) end
		end
		local limb: string? = if #choice > 0 then choice[rng:NextInteger(1, #choice)] else nil
		if limb and not target:FindFirstChild(LIMBS[limb][1]) and not target:FindFirstChild(LIMBS[limb][4]) then limb = nil end -- no body like that
		owner:SetAttribute("Decay", true)
		local lasting = not humanoid:GetAttribute("Immortal") and not target:GetAttribute("Radius")
		if not limb or not api.free(target, humanoid, prey.root) or not free(c) then -- the boss is too big: only the blast
			api.send(c, { target = target, brief = true })
			task.wait(0.35)
			if prey.root.Parent and humanoid.Health > 0 then api.hit(c, prey, c.hit, outward(prey.root.Position - c.root.Position, c.look)) end
			task.wait(p.rest)
			if owner.Parent then owner:SetAttribute("Decay", nil) end
			return
		end
		local over = false
		local links: { RBXScriptConnection } = {}
		local function again() -- it may be used once more
			if over then return end
			over = true
			for _, link in links do link:Disconnect() end
			if owner.Parent then owner:SetAttribute("Decay", nil) end
		end
		table.insert(links, humanoid.Died:Connect(again))
		table.insert(links, target.Destroying:Connect(again))
		table.insert(links, target.AncestryChanged:Connect(function() if not target:IsDescendantOf(workspace) then again() end end))

		local way = outward(c.root.Position - prey.root.Position, -c.look)
		local seat = CFrame.lookAlong(prey.root.Position + UP * 1.6, way)
		api.hold(c, { prey }, p.time, "float", function(t) return { { 0.5, seat, "out" }, { p.time - 0.3, seat }, { p.time, CFrame.lookAlong(t.from.Position, way), "in" } } end)
		api.hold(c, { own(c) }, p.time, "reach", function(t) return { { 0.25, CFrame.lookAlong(t.from.Position, -way), "out" } } end)
		api.send(c, { target = target, limb = limb, seat = seat })
		task.wait(p.burst)
		if target.Parent and humanoid.Health > 0 then lose(target, limb) end
		task.wait(p.time - p.burst)
		release(c)
		api.letGo(c, prey, c.hit, -way)
		if humanoid.Health > 0 then
			api.pace(humanoid)
			if not lasting then
				task.wait(p.rest)
				if target.Parent then
					mend(target, limb)
					api.pace(humanoid)
				end
				again()
			end
		end
	end

	-- The black hole: everybody close by circles into it, then it falls in on itself. ----------------------------------------
	function cast.skill(c, p)
		local middle = api.floorAt(c.at) + UP * p.high
		api.send(c, { at = middle })
		task.wait(p.open)
		local held = api.near(c, middle, p.radius, p.most, true)
		local spin = p.time - p.open
		api.hold(c, held, spin, "curl", function(t, i)
			local off = (t.root.Position - middle) * FLAT
			return { orbit = middle, time = spin, angle = math.atan2(off.Z, off.X), turns = 2.1 + 0.15 * (i % 3), wind = 1.5, low = -0.6, high = 0.4 * (i % 3) - 0.4, wide = math.max(off.Magnitude, 5), near = 2.2 }
		end)
		for _ = 1, p.ticks do -- the boss, and whoever comes too close later
			api.area(c, middle - UP * p.high, p.radius, c.hit, function(at)
				local way = (middle - at) * FLAT
				return if way.Magnitude > 0.1 then way.Unit * math.min(way.Magnitude / 11, 1) else Vector3.zero
			end)
			task.wait(spin / p.ticks)
		end
		local seen = {}
		for i, t in held do
			local angle = i / #held * 2 * math.pi
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			seen[t.target] = true
			api.letGo(c, t, c.last, out, middle + UP * 0.5 + out * 2.4)
		end
		api.area(c, middle - UP * p.high, p.radius * 0.75, c.last, nil, seen)
	end

	-- The accelerator: the ring has spun up behind his back, the ray comes by itself. -----------------------------------------
	function cast.four(c, p)
		api.send(c)
		for i = 1, p.ticks do
			task.wait(p.time / p.ticks)
			if not alive(c) then return end
			local look = lookNow(c)
			local from = c.root.Position
			local wall = workspace:Raycast(from, look * p.length, api.solid())
			local far = if wall then wall.Distance + 2 else p.length
			api.eachTarget(CFrame.lookAlong(from, look) * CFrame.new(0, 2, -far / 2), Vector3.new(p.width, 14, far + 2), { [c.character] = true }, function(target, humanoid, root)
				api.hit(c, { target = target, humanoid = humanoid, root = root }, if i == p.ticks then c.last else c.hit, look)
			end)
		end
	end

	-- The quantum copies: he falls into atoms, five of him strike, he comes together behind the enemy. ------------------------
	function cast.five(c, p)
		if not free(c) then return end
		local prey = api.near(c, c.at, p.catch, 1)[1]
		local middle = if prey then prey.root.Position else c.at + UP * 3
		local look = outward(middle - c.root.Position, c.look)
		local wall = workspace:Raycast(middle, look * 6.5, api.solid())
		local behind = middle + look * (if wall then math.max(wall.Distance - 2, 0) else 5)
		local floor = api.floorAt(behind)
		if math.abs(floor.Y + 3 - behind.Y) < 6 then behind = Vector3.new(behind.X, floor.Y + 3, behind.Z) end
		local total = p.start + p.count * p.gap + p.back
		local turned = if prey then -look else look
		api.hold(c, { own(c) }, total, "flit", function(t)
			return { { p.start * 0.5, CFrame.lookAlong(t.from.Position, look) }, { total - p.back, CFrame.lookAlong(behind, turned), "out" } }
		end)
		if prey and not prey.target:GetAttribute("Radius") then api.bind(prey.target, prey.humanoid, total) end
		api.send(c, { at = middle, target = prey and prey.target, behind = behind, look = look, total = total })
		task.wait(p.start)
		for i = 1, p.count do
			task.wait(p.gap)
			if not prey or not prey.root.Parent or prey.humanoid.Health <= 0 then continue end
			local angle = i * 2.4
			if i < p.count then api.hit(c, prey, c.hit, Vector3.new(math.cos(angle), 0, math.sin(angle)) * 0.1) end
		end
		task.wait(p.back * 0.5)
		if alive(c) then api.area(c, middle, p.radius, c.last, function() return -look end) end -- towards where he came from
		task.wait(p.back * 0.5)
		release(c)
	end

	-- The ultimate: he rises in front of the cube and presses his hands together; two great hands beside the glass do the same (AtomUlt). `u`: its times (Moves.powers.atom.ult), counted from now on without `u.grip`. ----
	function tools.crush(character: Model, humanoid: Humanoid, root: BasePart, middle: Vector3, facing: Vector3, size: number, u: any)
		local c = { character = character, humanoid = humanoid, root = root, kind = "atom", slot = "ult", look = -facing }
		if not free(c) then return end
		local press, blast = u.press - u.grip, u.time - u.grip
		local total = blast + u.stay
		local home = root.CFrame
		local before = CFrame.lookAlong(Vector3.new(middle.X, home.Y + 2.5, middle.Z) + facing * (size / 2 + 10), -facing)
		api.hold(c, { own(c) }, total, "crush", function()
			return { { u.lift - u.grip, home }, { press - 1.1, before, "out" }, { blast + 0.3, before }, { total, home, "in" } }
		end)
		task.delay(total, release, c)
	end
	return tools
end

return Nucleus
