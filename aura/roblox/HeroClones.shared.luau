-- The fire doubles of the fire hero: two bodies of burning rock step out of him, run after the nearest enemy and hit him with simple blows.
-- Pressing the button again sends them flying at the enemy, where they blow up. Only the server uses this; the pictures are in CloneFX.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any

local FLAT = Vector3.new(1, 0, 1)
local LAVA = Color3.fromRGB(236, 140, 84)
local Clones = {}

type Double = { model: Model, humanoid: Humanoid, root: BasePart, side: number, bursting: boolean? }
type Pair = { cast: any, born: number, list: { Double }, spent: boolean? }
local pairs_: { [Model]: Pair } = {} -- by their owner

-- The body of the hero, burnt to glowing rock and without anything that thinks.
local function copyOf(character: Model, health: number, speed: number, side: number): Double?
	local was = character.Archivable
	character.Archivable = true
	local model = character:Clone() :: Model?
	character.Archivable = was
	if not model then return nil end
	for _, tag in CollectionService:GetTags(model) do CollectionService:RemoveTag(model, tag) end
	for name in model:GetAttributes() do model:SetAttribute(name, nil) end
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") or d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("Tool") or d:IsA("ForceField")
			or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail") or d:IsA("Beam") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Material, d.Color = Enum.Material.CrackedLava, LAVA
			d.CollisionGroup = "Bots" -- CombatServer: air to each other, or two in one place rise into the sky
			if d:IsA("MeshPart") then d.TextureID = "" end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		end
	end
	local humanoid, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		model:Destroy()
		return nil
	end
	for name in humanoid:GetAttributes() do humanoid:SetAttribute(name, nil) end
	model.Name = "Огненный клон"
	humanoid.DisplayName = "Клон"
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid.PlatformStand, humanoid.Sit, humanoid.AutoRotate = false, false, true
	humanoid.MaxHealth, humanoid.Health = health, health
	humanoid:SetAttribute("Speed", speed)
	humanoid.WalkSpeed = speed
	return { model = model, humanoid = humanoid, root = root, side = side }
end

-- `api` as in HeroPowers. Also gives: cue(cast, ...), area(cast, place, radius, index).
function Clones.bind(api: any)
	local tools = {}

	local function count(owner: Model)
		local pair = pairs_[owner]
		local n = 0
		if pair and not pair.spent then for _, d in pair.list do if not d.bursting then n += 1 end end end
		if owner.Parent then owner:SetAttribute("Clones", if n > 0 then n else nil) end
	end
	local function remove(owner: Model, d: Double, how: string?) -- how: "fade" if he goes out without a blast
		local pair = pairs_[owner]
		local i = pair and table.find(pair.list, d)
		if not pair or not i then return end
		table.remove(pair.list, i)
		if how then api.cue(pair.cast, how, d.root.Position) end
		api.forget(d.model)
		d.model:Destroy()
		count(owner)
		if #pair.list == 0 then pairs_[owner] = nil end
	end

	-- Real people before dummies and bosses, the nearest first; never the owner or his doubles.
	local function enemy(owner: Model, from: Vector3, sight: number): BasePart?
		local best, nearest = nil, sight
		for _, model in workspace:GetChildren() do
			if not model:IsA("Model") or model == owner or api.ownerOf(model) == owner then continue end
			local humanoid, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
			if not humanoid or not root or humanoid.Health <= 0 then continue end
			local far = ((root.Position - from) * FLAT).Magnitude
			if far > sight then continue end
			local player = Players:GetPlayerFromCharacter(model)
			if player and (player:GetAttribute("Watching") or player:GetAttribute("Entering") or player:GetAttribute("Sheltered")) then continue end -- he cannot be hurt now
			if not player then far += sight end
			if not best or far < nearest then best, nearest = root, far end
		end
		return best
	end

	local function live(owner: Model, d: Double, p: any, late: number)
		task.wait(late)
		local index, nextHit, look, goal, stuck = 0, 0, 0, nil :: BasePart?, 0
		local ownerBody = owner:FindFirstChildOfClass("Humanoid")
		while d.model.Parent and d.humanoid.Health > 0 and not d.bursting do
			if not owner.Parent or not ownerBody or ownerBody.Health <= 0 or not api.plays(owner, "dragon") then return remove(owner, d, "fade") end
			local now = os.clock()
			if now >= look or goal and not goal.Parent then goal, look = enemy(owner, d.root.Position, p.sight), now + 0.4 end
			if d.root.Anchored or d.humanoid.PlatformStand or d.model:GetAttribute("Stunned") then
				nextHit = math.max(nextHit, now + 0.3)
				task.wait(0.1)
				continue
			end
			local home = owner:FindFirstChild("HumanoidRootPart") :: BasePart?
			local to = goal or home
			if to and to.Parent then
				local way = (to.Position - d.root.Position) * FLAT
				local wide = if goal and goal.Parent then (goal.Parent:GetAttribute("Radius") or 0) else 0
				local reach = if goal then 4.4 + wide else 8
				if way.Magnitude > reach then
					d.humanoid:MoveTo(to.Position + (if way.Magnitude > 9 then Vector3.zero else Vector3.yAxis:Cross(way.Unit) * d.side * 2.6)) -- one from each side
					stuck = if (d.root.AssemblyLinearVelocity * FLAT).Magnitude < 2 then stuck + 1 else 0
					if stuck > 4 then d.humanoid.Jump, stuck = true, 0 end
				else
					d.humanoid:MoveTo(d.root.Position)
				end
				if goal and way.Magnitude < reach + 1 and way.Magnitude > 0.1 and now >= nextHit then
					d.root.CFrame = CFrame.lookAlong(d.root.Position, way.Unit)
					index = index % 2 + 1
					local move = Moves.get("clone", index)
					nextHit = now + move.lock
					api.remote:FireAllClients("swing", d.model, index, "clone")
					task.delay(move.impact, function() if not d.bursting then api.strike(d.model, index, "clone", { [owner] = true }) end end)
				end
			end
			task.wait(0.1)
		end
	end

	function tools.cast(c: any, p: any)
		local owner = c.character :: Model
		local old = pairs_[owner]
		if old then for _, d in table.clone(old.list) do remove(owner, d, "fade") end end
		local pair: Pair = { cast = c, born = os.clock(), list = {} }
		pairs_[owner] = pair
		local health = math.max(math.floor(c.humanoid.Health * p.share + 0.5), 1)
		local right = c.origin.RightVector
		local told = {}
		for side = -1, 1, 2 do
			local d = copyOf(owner, health, p.speed, side)
			if not d then continue end
			local wall = workspace:Raycast(c.origin.Position, right * side * (p.apart + 1.5), api.solid()) -- not into a wall
			local place = c.origin.Position + right * side * (if wall then math.max(wall.Distance - 1.5, 0) else p.apart)
			local to = CFrame.lookAlong(place, c.look)
			api.adopt(d.model, owner)
			api.shield(d.humanoid, p.birth)
			d.root.Anchored = true
			d.model:PivotTo(to - Vector3.new(0, 60, 0)) -- out of sight until the clients draw him stepping out
			d.root.AssemblyLinearVelocity = Vector3.zero
			table.insert(pair.list, d)
			table.insert(told, { model = d.model, to = to })
			d.model.Parent = workspace
			CollectionService:AddTag(d.model, "FireClone")
			d.humanoid.Died:Once(function() remove(owner, d, "fade") end)
			task.delay(p.birth, function()
				if not d.root.Parent or d.bursting then return end
				d.root.CFrame = to
				d.root.Anchored = false
				d.root:SetNetworkOwner(nil)
			end)
			task.spawn(live, owner, d, p, p.birth)
		end
		count(owner)
		api.send(c, { doubles = told })
		task.delay(p.birth + p.time, function()
			if pair.spent then return end
			for _, d in table.clone(pair.list) do remove(owner, d, "fade") end
		end)
	end

	-- The second press. Says no if there is nobody to send.
	function tools.burst(owner: Model): boolean
		local pair = pairs_[owner]
		if not pair or pair.spent then return false end
		local c, p = pair.cast, pair.cast.p
		if os.clock() - pair.born < p.birth then return true end
		pair.spent = true
		count(owner)
		local told = {}
		for _, d in pair.list do
			d.bursting = true
			local from = d.root.Position
			local free = not d.root.Anchored and not d.model:GetAttribute("Held") and not d.model:GetAttribute("Caged") -- who is frozen or held goes off where he is
			local to = if free then enemy(owner, from, p.leap) else nil
			local place = if to then to.Position + d.root.CFrame.RightVector * d.side * 2.5 else from
			if free and not to then place = from + d.root.CFrame.LookVector * FLAT * 10 end
			local ground = api.floorAt(place)
			api.shield(d.humanoid, p.fly + 0.1)
			d.root.Anchored = true
			table.insert(told, { model = d.model, from = d.root.CFrame, to = ground })
			task.delay(p.fly, function()
				api.area(c, ground, p.radius, c.last)
				remove(owner, d)
			end)
		end
		api.cue(c, "burst", told)
		return true
	end
	return tools
end

Players.PlayerRemoving:Connect(function(player)
	local pair = player.Character and pairs_[player.Character]
	if pair then for _, d in pair.list do d.model:Destroy() end end
end)

return Clones
