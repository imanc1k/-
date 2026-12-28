-- Bases, coins, buying and saving. The client only shows things: every coin is counted here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any
local Hill = require(ReplicatedStorage:WaitForChild("HillData")) :: any
local Shop = require(ReplicatedStorage:WaitForChild("ShopData")) :: any
local Trial = require(ReplicatedStorage:WaitForChild("TrialData")) :: any
local Event = require(ReplicatedStorage:WaitForChild("EventData")) :: any
local Daily = require(ReplicatedStorage:WaitForChild("DailyData")) :: any
local Shards = require(ReplicatedStorage:WaitForChild("ShardData")) :: any
local Pets = require(ReplicatedStorage:WaitForChild("PetData")) :: any
local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthData")) :: any
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shapes = require(ReplicatedStorage:WaitForChild("BaseShapes")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local block, drum, glow, float, light, DIAMOND = Kit.block, Kit.drum, Kit.glow, Kit.float, Kit.light, Kit.DIAMOND
local DARK, STONE = Kit.normal[4], Kit.normal[5]
local function tone(p: Part, number: number): Part -- one of the colours of the style (BaseKit)
	p:SetAttribute("Tone", number)
	return p
end
local V, C = Vector3.new, CFrame.new
local H = Data.SIZE / 2
local MOST = 1e12 -- more coins nobody can have
local AUTOSAVE, LOCK = 60, 100 -- seconds; a save younger than LOCK that belongs to another server is still in use

local remote = Instance.new("RemoteEvent")
remote.Name = "Tycoon"
remote.Parent = ReplicatedStorage
local world = Instance.new("Folder")
world.Name = "Tycoon"
world.Parent = workspace

type Base = { index: number, origin: CFrame, model: Model, builds: Folder, pads: Folder, owner: Player?, kind: string? }
type Profile = { player: Player, codes: { [string]: boolean }, new: boolean, trial: boolean, beaten: number, coins: number, shards: number, bank: number, owned: { [string]: boolean }, heroes: { [string]: boolean }, settings: { [string]: any }, income: number, base: Base?, on: string?, collected: number, health: number, struck: number, guard: boolean, canSave: boolean, ready: boolean, passes: { [string]: boolean }, given: { [string]: boolean }, receipts: { string }, boosts: { [string]: number }, daily: any, pets: { [string]: number }, pet: string?, rebirths: number }
local bases: { Base } = {}
local profiles: { [Player]: Profile } = {}

-- Building ----------------------------------------------------------------------------------
local function paint(base: Base) -- the plot itself in the colours of the element, the buildings have theirs from the beginning
	local style = Shapes.styles[base.kind or Heroes.order[(base.index - 1) % Heroes.ELEMENTS + 1]] or Kit.normal -- a free plot goes with the land it lies in (IslandServer)
	for _, p in base.model:GetDescendants() do
		local number = p:IsA("BasePart") and p:GetAttribute("Tone")
		if not number or p:IsDescendantOf(base.builds) then continue end
		p.Color = if number == 1 and style.trim then style.trim else style[number]
		if number > 3 then p.Material = (if number == 5 then style.fine else style.rough) or (if number == 5 then Kit.normal.fine else Kit.normal.rough) end
		local l = p:FindFirstChildOfClass("PointLight")
		if l then l.Color = style[number] end
	end
end

local function build(base: Base, item: any, fresh: boolean)
	if not base.kind or base.builds:FindFirstChild(item.id) then return end -- the owner still chooses his element: `raise` builds everything in its style
	local camp = base.builds:FindFirstChild("camp")
	if item.id == "floor2" and camp then camp:Destroy() end -- now the house itself stands there
	local m = Instance.new("Model")
	m.Name = item.id
	m:SetAttribute("Fresh", fresh)
	Shapes.build(base.kind, item.id, m, base.origin * C(item.x, Data.high(item.level), item.z))
	m.Parent = base.builds
end

local function settleVault(base: Base) -- an element with models has its own vault, the plain one of `furnish` hides
	local plain, old, own = base.model:FindFirstChild("Core") and base.model.Core:FindFirstChild("Vault"), base.builds:FindFirstChild("vault"), base.kind and Shapes.styles[base.kind].vault
	if old then old:Destroy() end
	if not plain then return end
	for _, p in plain:GetChildren() do p.Transparency = if own then 1 else 0 end
	if not own then return end
	local m = Instance.new("Model")
	m.Name = "vault"
	Shapes.build(base.kind, "vault", m, base.origin * C(Data.VAULT[1], 0, Data.VAULT[2]))
	m.Parent = base.builds
end

local function settleCamp(base: Base) -- the building site of a base that has no second storey yet
	if not base.kind or base.builds:FindFirstChild("camp") or base.builds:FindFirstChild("floor2") then return end
	local m = Instance.new("Model")
	m.Name = "camp"
	m:SetAttribute("Fresh", false)
	Shapes.build(base.kind, "camp", m, base.origin)
	m.Parent = base.builds
end

local board: (BasePart, string, string, number, number, boolean) -> ()
local function honour(p: Profile, base: Base) -- the hall of elements: the stones of the heroes he has are alight
	local hall = base.builds:FindFirstChild("hall")
	if not hall then return end
	for _, part in hall:GetChildren() do
		local kind = part:GetAttribute("Element")
		if not kind then continue end
		local hero = Heroes.list[kind]
		local mine = hero.price == 0 or p.heroes[kind] == true
		part.Material = if mine then Enum.Material.SmoothPlastic else Enum.Material.Slate
		part.Color = if mine then hero.main else DARK
		if part.Name ~= "Stone" then continue end
		for _, old in part:GetChildren() do old:Destroy() end
		board(part, hero.name, if mine then "ОТКРЫТО" else Data.text(hero.price), 4.4, 2.4, false)
		local card = part:FindFirstChild("Board") :: BillboardGui
		card.MaxDistance = 38
	end
end

-- A sign that always faces the player. It hangs on an upright attachment: offsets of the gui itself follow the part, and the pads lie on their side.
function board(parent: BasePart, text: string, sub: string, width: number, height: number, coin: boolean)
	local spot = Instance.new("Attachment")
	spot.Name = "BoardSpot"
	spot.Parent = parent
	spot.WorldPosition = parent.Position + V(0, height, 0)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Board"
	gui.Adornee = spot
	gui.Size = UDim2.fromScale(width, width * 0.48)
	gui.MaxDistance = 110
	gui.LightInfluence = 0
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
	card.BackgroundTransparency = 0.12
	card.BorderSizePixel = 0
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.16, 0)
	corner.Parent = card
	local edge = Instance.new("UIStroke")
	edge.Name = "Edge"
	edge.Thickness = 3
	edge.Color = Color3.fromRGB(255, 205, 80)
	edge.Parent = card
	local function label(name: string, line: string, x: number, y: number, w: number, h: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position, l.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled, l.TextWrapped = true, true -- long names take two lines instead of getting tiny
		l.Text = line
		l.TextColor3 = color
		l.Parent = card
		return l
	end
	label("Title", text, 0.05, 0.06, 0.9, 0.42, Color3.new(1, 1, 1))
	label("Price", sub, if coin then 0.25 else 0.05, 0.5, if coin then 0.7 else 0.9, 0.44, Color3.fromRGB(255, 215, 90))
	if coin then
		local disc = Instance.new("Frame")
		disc.Name = "Coin"
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position, disc.Size = UDim2.fromScale(0.15, 0.72), UDim2.fromScale(0.16, 0.333)
		disc.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
		disc.BorderSizePixel = 0
		disc.Parent = card
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = disc
		local rim = Instance.new("UIStroke")
		rim.Thickness = 2
		rim.Color = Color3.fromRGB(170, 105, 10)
		rim.Parent = disc
	end
	gui.Parent = parent
end

local function altar(p: Profile, base: Base) -- on the roof, once nothing is left to build: here he may begin anew (RebirthData)
	local old = base.model:FindFirstChild("Altar")
	local open = base.kind ~= nil and p.rebirths < Rebirth.MOST and Rebirth.whole(p.owned)
	if old and not open then old:Destroy() end
	if old or not open then return end
	local m = Instance.new("Model")
	m.Name = "Altar"
	local o = base.origin * C(Rebirth.ALTAR[1], Data.high(Rebirth.ALTAR[3]), Rebirth.ALTAR[2])
	local GOLD, PALE, NIGHT = Color3.fromRGB(255, 196, 60), Color3.fromRGB(255, 240, 190), Color3.fromRGB(38, 32, 54)
	drum(m, o, 0.4, 12, V(0, 0.2, 0), NIGHT, Enum.Material.Marble)
	drum(m, o, 0.44, 10.4, V(0, 0.24, 0), GOLD, Enum.Material.Metal)
	drum(m, o, 0.5, 9.4, V(0, 0.27, 0), NIGHT, Enum.Material.Marble)
	local plate = drum(m, o, 0.54, 5.4, V(0, 0.29, 0), PALE, Enum.Material.Neon)
	plate.Name, plate.CastShadow = "Plate", false
	for i = 0, 7 do -- a gold line from the middle to every corner, a splinter floats over every other one
		local side = o * CFrame.Angles(0, i * math.pi / 4, 0)
		block(m, side, V(0.3, 0.12, 1.7), C(0, 0.5, 3.7), GOLD, Enum.Material.Metal)
		if i % 2 == 1 then
			block(m, side, V(1.5, 1.1, 1.5), C(0, 0.75, 5.6), NIGHT, Enum.Material.Marble)
			block(m, side, V(1.1, 0.24, 1.1), C(0, 1.4, 5.6), GOLD, Enum.Material.Metal)
			float(block(m, side, V(0.75, 1.9, 0.75), C(0, 3, 5.6), PALE, Enum.Material.Neon), 0.9, 0.25).CanCollide = false
		end
	end
	light(plate, 16)
	board(plate, "ПЕРЕРОЖДЕНИЕ", `ДОХОД x{Rebirth.times(p.rebirths + 1)}`, 9, 6.4, false)
	m.Parent = base.model
end

local function pads(p: Profile, base: Base)
	local owned = p.owned
	altar(p, base)
	for _, item in Data.ITEMS do
		local old = base.pads:FindFirstChild(item.id)
		local open = Data.open(item, owned)
		if old and not open then old:Destroy() end
		if old or not open then continue end
		local pad = drum(base.pads, base.origin, 0.3, 7.4, V(item.pad[1], Data.high(item.pad[3]) + 0.15, item.pad[2]), Color3.fromRGB(200, 60, 60), Enum.Material.Neon)
		pad.CastShadow = false
		pad.Name = item.id
		local price = Rebirth.price(item, p.rebirths)
		pad:SetAttribute("Price", price)
		board(pad, Data.name(item, base.kind), if price == 0 then "БЕСПЛАТНО" else Data.text(price), 9, 4.6, price > 0)
	end
end

local function ground(index: number): Base -- an empty plot
	local origin = Data.origin(index)
	local model = Instance.new("Model")
	model.Name = "Base" .. index
	local long, middle = H + Data.BACK, (Data.BACK - H) / 2
	tone(block(model, origin, V(Data.SIZE, 1, long), C(0, -0.5, middle), DARK), 4)
	tone(block(model, origin, V(Data.SIZE - 5, 0.1, long - 5), C(0, 0.01, middle), STONE, Enum.Material.Marble), 5)
	tone(block(model, origin, V(12.6, 0.1, 47.6), C(0, 0.06, -18.2), DARK), 4) -- carpet from the entrance
	for i = -1, 1, 2 do
		glow(block(model, origin, V(0.4, 0.12, 47.6), C(i * 6.6, 0.06, -18.2), DARK), 1)
		glow(block(model, origin, V(0.4, 0.14, long - 5), C(i * (H - 2.5), 0.05, middle), DARK), 1)
		glow(block(model, origin, V(Data.SIZE - 5, 0.14, 0.4), C(0, 0.05, if i < 0 then 2.5 - H else Data.BACK - 2.5), DARK), 1)
	end
	local builds, spots = Instance.new("Folder"), Instance.new("Folder")
	builds.Name, spots.Name = "Builds", "Pads"
	builds.Parent, spots.Parent = model, model
	model.Parent = world
	return { index = index, origin = origin, model = model, builds = builds, pads = spots, owner = nil }
end

local function furnish(base: Base, player: Player) -- belt, vault and name of a taken plot
	local m = Instance.new("Model")
	m.Name = "Core"
	local o = base.origin
	block(m, o, V(67.2, 0.3, 4.8), C(0, 0.15, Data.BELT), DARK, Enum.Material.Metal)
	for i = -1, 1, 2 do glow(block(m, o, V(67.2, 0.24, 0.4), C(0, 0.22, Data.BELT + i * 2.4), DARK), 1) end
	local v, plain = o * C(Data.VAULT[1], 0, Data.VAULT[2]), Instance.new("Model")
	plain.Name, plain.Parent = "Vault", m
	block(plain, v, V(7, 1.4, 7), C(0, 0.7, 0), DARK)
	block(plain, v, V(6.2, 4.2, 6.2), C(0, 3.4, 0), Color3.fromRGB(196, 138, 38), Enum.Material.Metal)
	block(plain, v, V(6.8, 1, 6.8), C(0, 5.8, 0), DARK)
	light(float(glow(block(plain, v, Vector3.one * 2.1, C(0, 8.7, 0) * DIAMOND, DARK), 2), 1.6, 0.3), 14)
	local pad = drum(m, o, 0.3, 9, V(Data.COLLECT[1], 0.15, Data.COLLECT[2]), Color3.fromRGB(240, 172, 44), Enum.Material.SmoothPlastic)
	pad.Name = "Collect"
	pad.CastShadow = false
	board(pad, "ЗАБРАТЬ", "0", 9, 4.6, true)
	local sign = block(m, o, V(1, 1, 1), C(0, 37, -H), DARK) -- over the gate, above the horns and heads on it
	sign.Name = "Sign"
	sign.Transparency, sign.CanCollide = 1, false
	board(sign, "БАЗА", player.DisplayName, 9.5, 3, false)
	local lock = drum(m, o, 0.3, 4.4, V(Hill.GUARD[1], 0.15, Hill.GUARD[2]), Color3.fromRGB(70, 170, 255), Enum.Material.Neon)
	lock.Name = "Guard"
	lock.CastShadow = false
	board(lock, "ЩИТ БАЗЫ", "ВКЛЮЧЁН", 3.4, 2.2, false) -- small: at the entrance it is close to the camera
	-- The walls of the shield. Here nobody bumps into them: every client makes them solid for itself, except at the own base (HillClient).
	local w, wall = Hill.WALL, Instance.new("Folder")
	wall.Name = "Shield"
	local long, middle, high = w.back - w.front, (w.back + w.front) / 2, w.top + 4
	for name, p in {
		Front = { V(w.x * 2, high, 1), C(0, w.top / 2, w.front) }, Back = { V(w.x * 2, high, 1), C(0, w.top / 2, w.back) },
		Left = { V(1, high, long), C(-w.x, w.top / 2, middle) }, Right = { V(1, high, long), C(w.x, w.top / 2, middle) }, Top = { V(w.x * 2, 1, long), C(0, w.top, middle) },
	} do
		local part = block(wall, o, p[1], p[2], DARK, Enum.Material.SmoothPlastic)
		part.Name = name
		part.Transparency, part.CanCollide, part.CanQuery, part.CastShadow = 1, false, false, false
	end
	wall.Parent = m
	m.Parent = base.model
end

local function guard(p: Profile, base: Base, on: boolean) -- open or close the shield
	p.guard = on
	base.model:SetAttribute("Shut", on)
	local lock = (base.model:FindFirstChild("Core") :: Instance):FindFirstChild("Guard") :: BasePart
	lock.Color = if on then Color3.fromRGB(70, 170, 255) else Color3.fromRGB(110, 114, 130)
	local text = lock:FindFirstChild("Price", true) :: TextLabel
	text.Text = if on then "ВКЛЮЧЁН" else "ВЫКЛЮЧЕН"
end

-- Economy --------------------------------------------------------------------------------------
local function show(p: Profile)
	local player = p.player
	player:SetAttribute("Coins", p.coins)
	player:SetAttribute("Shards", p.shards)
	player:SetAttribute("Bank", math.floor(p.bank))
	player:SetAttribute("Income", p.income)
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	if coins then (coins :: IntValue).Value = p.coins end
end

local function unlock(p: Profile)
	p.income = Data.income(p.owned) * Rebirth.times(p.rebirths) * (if p.passes.Double then 2 else 1) * Daily.company(p.player:GetAttribute("Friends") or 0) * (1 + Pets.bonus(p.pet, p.pets[p.pet or ""]) / 100) -- the rewards of the fight, the hill and the crates follow the income
	for _, item in Data.ITEMS do
		if item.unlock then p.player:SetAttribute("Has_" .. item.unlock, p.owned[item.id] == true or p.rebirths > 0 or p.trial) end
	end
	p.player:SetAttribute("Pets", Pets.write(p.pets))
	p.player:SetAttribute("Pet", p.pet)
	p.player:SetAttribute("Rebirths", p.rebirths)
	p.player:SetAttribute("Costume", if (p.owned.suit or p.rebirths > 0) and p.settings.costume ~= false then true else nil) -- CostumeServer dresses him
end

-- The tasks of the first minutes (TrialData). The number of the running one is in the save as `step`; without it there are none.
local foe: BindableFunction? = nil
local function lead(p: Profile) -- shows the running task, and sends the shadows if it is about them
	local job = Trial.TASKS[p.settings.step or 0]
	p.beaten = 0
	p.player:SetAttribute("Task", if job then p.settings.step else nil)
	p.player:SetAttribute("Beaten", 0)
	local base = p.base
	if not job or job.what ~= "beat" or not base then return end
	foe = foe or ServerStorage:FindFirstChild("Foe") :: BindableFunction?
	for _, at in if foe then Trial.GATE else {} do
		local shadow = (foe :: BindableFunction):Invoke({ name = "Тень", home = base.origin * at, color = Trial.SHADOW, health = Trial.HEALTH, sight = 26 })
		if not shadow then continue end
		task.spawn(function() -- it goes with the task
			while shadow.Parent and profiles[p.player] == p and Trial.TASKS[p.settings.step or 0] == job do task.wait(1) end
			task.wait(3)
			shadow:Destroy()
		end)
	end
end
local happened = Instance.new("BindableEvent") -- DailyServer: the tasks of the day
happened.Name = "TycoonEvent"
happened.Parent = ServerStorage
local function step(p: Profile, what: string, id: string?) -- something has happened: was it the task
	if not p.trial then happened:Fire(p.player, what) end
	local job = Trial.TASKS[p.settings.step or 0]
	if not job or job.what ~= what or job.item ~= id or p.trial then return end
	if job.count then
		p.beaten += 1
		p.player:SetAttribute("Beaten", p.beaten)
		if p.beaten < job.count then return end
	end
	local done = p.settings.step
	p.settings.step = done + 1
	while Trial.TASKS[p.settings.step] and p.owned[Trial.TASKS[p.settings.step].item or ""] do p.settings.step += 1 end -- built before he was asked
	p.coins = math.min(p.coins + job.coins, MOST)
	show(p)
	lead(p)
	remote:FireClient(p.player, "task", { coins = job.coins, last = Trial.TASKS[p.settings.step] == nil })
end

local function buy(p: Profile, base: Base, item: any)
	p.coins -= Rebirth.price(item, p.rebirths)
	p.owned[item.id] = true
	unlock(p)
	build(base, item, true)
	pads(p, base)
	if item.id == "hall" then honour(p, base) end
	show(p)
	remote:FireClient(p.player, "bought", item.id)
	step(p, "buy", item.id)
end

local function own(p: Profile, kind: string)
	p.heroes[kind] = true
	p.player:SetAttribute("Own_" .. kind, true)
	if p.base then honour(p, p.base) end
end

local function under(at: Vector3, spot: { number }): boolean -- spot: x, z, storey
	local high = at.Y - Data.high(spot[3])
	return high > 0 and high < 7 and math.abs(at.X - spot[1]) < 4 and math.abs(at.Z - spot[2]) < 4
end

local HEAL, CALM = 0.08, 5 -- part of the health for each second in the pool; not so soon after a blow, or nobody could be beaten there
local RINGS = #Data.STAIRS + 1
local function serve(p: Profile, base: Base, humanoid: Humanoid, at: Vector3, dt: number): string? -- the things that do something for whoever stands on them
	if humanoid.Health < p.health - 0.01 then p.struck = os.clock() end
	if p.owned.heal and under(at, Data.byId.heal.pad) and humanoid.Health < humanoid.MaxHealth and os.clock() - p.struck > CALM then
		humanoid.Health = math.min(humanoid.Health + humanoid.MaxHealth * HEAL * dt, humanoid.MaxHealth)
	end
	p.health = humanoid.Health
	if p.owned.launch and under(at, Data.byId.launch.pad) then
		if p.on ~= "launch" and p.on ~= "launch bought" then remote:FireClient(p.player, "launch", base.index) end
		return if p.on == "launch bought" then p.on else "launch"
	end
	if p.owned.suit and under(at, Data.byId.suit.pad) then -- the arch: puts the costume on and takes it off
		if p.on ~= "suit" then
			p.settings.costume = p.settings.costume == false
			unlock(p)
			remote:FireClient(p.player, "suit", p.settings.costume)
		end
		return "suit"
	end
	if not p.owned.portal then return nil end
	for level = 1, RINGS do
		if not under(at, { Data.PORTAL[1], Data.PORTAL[2], level }) then continue end
		if p.on ~= "portal" then
			local next = level % RINGS + 1
			local character = p.player.Character :: Model
			if character:GetAttribute("Stunned") or character:GetAttribute("Held") or (character.PrimaryPart and character.PrimaryPart.Anchored) then return p.on end
			character:PivotTo(base.origin * C(Data.PORTAL[1], Data.high(next) + 3.5, Data.PORTAL[2]) * character:GetPivot().Rotation)
			remote:FireClient(p.player, "portal", next)
		end
		return "portal" -- he has to step out of the ring before it takes him again
	end
	return nil
end

local function covered(p: Profile, on: boolean) -- CombatServer spares him
	if (p.player:GetAttribute("Sheltered") == true) ~= on then p.player:SetAttribute("Sheltered", if on then true else nil) end
end
local function watchGate(p: Profile, base: Base) -- no stranger stays behind a closed shield, however he came in
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if other == p.player or not character or not root or root.Anchored or character:GetAttribute("Held") or character:GetAttribute("Caged") then continue end
		local guest = other:GetAttribute("Guest") == base.index -- brought here by the owner of the game (AdminServer)
		if not Hill.inside(base.origin:PointToObjectSpace(root.Position)) then
			if guest then other:SetAttribute("Guest", nil) end
			continue
		end
		if guest or not p.guard then continue end
		character:PivotTo(base.origin * C(Hill.OUT))
		root.AssemblyLinearVelocity = Vector3.zero
		remote:FireClient(other, "shut", p.player.DisplayName)
	end
end

local function walk(p: Profile, base: Base, dt: number) -- which pad is the player standing on
	local character = p.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		p.on, p.health = nil, 0
		covered(p, false)
		return
	end
	if p.trial then -- far away on his island: nothing hurts him there
		covered(p, true)
		return
	end
	local at = base.origin:Inverse() * root.Position
	local used = serve(p, base, humanoid, at, dt)
	covered(p, p.guard and Hill.inside(at) and os.clock() - math.max(p.struck, p.player:GetAttribute("Fought") or 0) > Hill.CALM)
	if at.Y < 7 and at.Y > 0 and math.abs(at.X - Hill.GUARD[1]) < 2.2 and math.abs(at.Z - Hill.GUARD[2]) < 2.2 then
		if p.on ~= "guard" then
			guard(p, base, not p.guard)
			remote:FireClient(p.player, "guard", p.guard)
		end
		p.on = "guard"
		return
	end
	if used then p.on = used return end
	if under(at, Data.COLLECT) then
		if p.bank >= 1 and (p.on ~= "collect" or os.clock() - p.collected > 1) then
			local sum = math.floor(p.bank)
			p.bank -= sum
			p.coins += sum
			p.collected = os.clock()
			show(p)
			remote:FireClient(p.player, "collect", sum)
			step(p, "collect")
		end
		p.on = "collect"
		return
	end
	for _, item in Data.ITEMS do
		if not Data.open(item, p.owned) or not under(at, item.pad) then continue end
		local spot = table.concat(item.pad, " ")
		if p.on == spot then return end -- the next thing may have its pad in the same place: first step off
		local price = Rebirth.price(item, p.rebirths)
		if p.coins >= price then
			buy(p, base, item)
			p.on = if item.id == "portal" or item.id == "suit" then item.id elseif item.id == "launch" then "launch bought" else spot -- not at once: he has only paid
		elseif p.on ~= item.id then
			p.on = item.id
			remote:FireClient(p.player, "poor", price - p.coins)
		end
		return
	end
	if base.model:FindFirstChild("Altar") and under(at, Rebirth.ALTAR) then
		if p.on == table.concat(Rebirth.ALTAR, " ") then return end -- has just built the last thing in the same place: first step off
		if p.on ~= "altar" then remote:FireClient(p.player, "altar") end -- RebirthClient asks him
		p.on = "altar"
		return
	end
	p.on = nil
end

-- Saving: one server owns a save at a time, so a quick rejoin cannot double or lose coins. ------------------------
local store: any = nil
pcall(function() store = DataStoreService:GetDataStore("Tycoon1") end)

local function load(player: Player): (any, boolean) -- data, may be saved later
	if not store then return nil, false end
	for try = 1, 9 do
		local busy = false
		local ok, data = pcall(function()
			return store:UpdateAsync("p" .. player.UserId, function(old: any)
				local d = if type(old) == "table" then old else {}
				busy = d.session ~= nil and d.session ~= game.JobId and os.time() - (d.time or 0) < LOCK and try < 9
				if busy then return nil end
				d.session, d.time = game.JobId, os.time()
				return d
			end)
		end)
		if ok and not busy then return data, true end
		if not ok then warn("Tycoon load: " .. tostring(data)) end
		if not player.Parent then return nil, false end
		if try == 1 then remote:FireClient(player, "loading") end
		if try < 9 then task.wait(4) end
	end
	return nil, false
end

local function save(p: Profile, leaving: boolean): boolean -- is it in the cloud
	if not p.canSave then return false end
	local list, heroes = {}, {}
	for id in p.owned do table.insert(list, id) end
	for kind in p.heroes do table.insert(heroes, kind) end
	local coins, shards, receipts = p.coins + math.floor(p.bank), p.shards, table.clone(p.receipts)
	local pets, pet, rebirths = table.clone(p.pets), p.pet, p.rebirths
	local given = {} -- passes that the owner of the game has given: Roblox does not know about them
	for key in p.given do table.insert(given, key) end
	local daily = p.daily -- never changed, only replaced (TycoonDaily)
	local codes = {}
	for code in p.codes do table.insert(codes, code) end
	local boosts = {} -- seconds left
	for key, ends in p.boosts do boosts[key] = math.max(math.floor(ends - os.clock()), 0) end
	for _ = 1, if leaving then 3 else 1 do
		local mine = false
		local ok, why = pcall(function()
			store:UpdateAsync("p" .. p.player.UserId, function(old: any)
				mine = type(old) == "table" and old.session == game.JobId
				if not mine then return nil end -- another server has taken over
				old.coins, old.items, old.heroes, old.settings, old.time = coins, list, heroes, p.settings, os.time()
				old.receipts, old.boosts, old.shards, old.daily = receipts, boosts, shards, daily
				old.pets, old.pet, old.rebirths, old.given = pets, pet, rebirths, given
				old.codes = codes
				old.session = if leaving then nil else game.JobId
				return old
			end)
		end)
		if ok then return mine end
		warn("Tycoon save: " .. tostring(why))
		if leaving then task.wait(1) end
	end
	return false
end

-- Players -----------------------------------------------------------------------------------------
local function home(p: Profile, character: Model)
	local base = p.base
	if not base then return end
	character:PivotTo(base.origin * C(0, 3.5, -31) * CFrame.Angles(0, math.pi, 0))
	remote:FireClient(p.player, "home", base.index)
end

local function raise(p: Profile, base: Base) -- everything he has, in the style of his element
	base.kind = p.player:GetAttribute("Hero")
	base.model:SetAttribute("Kind", base.kind)
	base.builds:ClearAllChildren()
	base.pads:ClearAllChildren() -- the names on them belong to the element too
	for _, item in Data.ITEMS do
		if p.owned[item.id] then build(base, item, false) end
	end
	settleCamp(base)
	pads(p, base)
	paint(base)
	settleVault(base)
	honour(p, base)
end

local function settle(p: Profile) -- give the player a free plot
	if p.base or not p.ready then return end
	for _, base in bases do
		if base.owner then continue end
		base.owner = p.player
		p.base = base
		furnish(base, p.player)
		guard(p, base, true)
		raise(p, base)
		base.model:SetAttribute("Owner", p.player.UserId)
		p.player:SetAttribute("Base", base.index)
		if p.player.Character then home(p, p.player.Character) end
		return
	end
	remote:FireClient(p.player, "full")
end

local QUALITY = { AUTO = true, LOW = true, MEDIUM = true, HIGH = true, ULTRA = true }
local function configure(p: Profile, wanted: any) -- how rich the effects are, what may shake and flash
	if type(wanted) ~= "table" then return end
	if type(wanted.quality) == "string" and QUALITY[wanted.quality] then p.settings.quality = wanted.quality end
	for _, name in { "shake", "flash", "music" } do
		if type(wanted[name]) == "boolean" then p.settings[name] = wanted[name] end
	end
	if type(wanted.gift) == "number" and Rebirth.gift(p.rebirths, wanted.gift) == wanted.gift then p.settings.gift = wanted.gift end
	for name, value in p.settings do p.player:SetAttribute("Set_" .. name, value) end
end

local function sell(p: Profile, kind: any) -- a hero
	local hero = type(kind) == "string" and Heroes.list[kind]
	if not hero or p.heroes[kind] then return end
	if hero.shards then -- the thief: only the bosses pay for him (or Robux, see `pass`)
		if p.shards < hero.shards then remote:FireClient(p.player, "poorShards", hero.shards - p.shards) return end
		p.shards -= hero.shards
		own(p, kind)
		show(p)
		remote:FireClient(p.player, "hero", kind)
		task.spawn(save, p, false)
		return
	end
	if hero.price <= 0 then return end
	if p.coins < hero.price then remote:FireClient(p.player, "poor", hero.price - p.coins) return end
	p.coins -= hero.price
	own(p, kind)
	show(p)
	remote:FireClient(p.player, "hero", kind)
	task.spawn(save, p, false) -- a big one: do not wait for the next round
end

local function rebirth(p: Profile) -- his whole base for more income and a gift. The window of the altar has asked him, here everything is looked at again
	local base, character = p.base, p.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not base or not character or not humanoid or not root or humanoid.Health <= 0 or p.trial or p.rebirths >= Rebirth.MOST or not Rebirth.whole(p.owned) then return end
	if not under(base.origin:Inverse() * root.Position, Rebirth.ALTAR) or root.Anchored or character:GetAttribute("Held") or character:GetAttribute("Caged") then return end
	if not p.canSave and not RunService:IsStudio() then remote:FireClient(p.player, "nosave") return end
	p.rebirths += 1
	p.coins, p.bank = 0, 0
	table.clear(p.owned)
	p.settings.gift = Rebirth.gift(p.rebirths) -- the newest one lies on the button
	p.player:SetAttribute("Set_gift", p.settings.gift)
	p.on = nil
	unlock(p)
	show(p)
	base.builds:ClearAllChildren()
	base.pads:ClearAllChildren()
	settleCamp(base)
	pads(p, base)
	if not p.guard then guard(p, base, true) end
	home(p, character)
	remote:FireAllClients("rebirth", { who = p.player, count = p.rebirths })
	task.spawn(save, p, false)
end

-- Pets (PetData) --------------------------------------------------------------------------------------------------------
local luck = Random.new()
local function hatch(p: Profile, egg: string): string? -- somebody comes out of an egg that is already paid for
	local list = Pets.inside(egg, p.pets)
	if #list == 0 then return nil end
	local kind = list[luck:NextInteger(1, #list)]
	p.pets[kind] = (p.pets[kind] or 0) + 1
	if not p.pet then p.pet = kind end -- the first one comes along at once
	unlock(p)
	show(p)
	remote:FireClient(p.player, "hatched", { egg = egg, kind = kind, level = p.pets[kind] })
	task.spawn(save, p, false)
	return kind
end
local function buyEgg(p: Profile, egg: any)
	if type(egg) ~= "string" or not Pets.EGGS[egg] or p.trial or #Pets.inside(egg, p.pets) == 0 then return end
	local purse, price = if egg == "shard" then "shards" else "coins", Pets.price(egg, p.pets)
	local mine: number = (p :: any)[purse]
	if mine < price then
		if purse == "coins" then remote:FireClient(p.player, "poor", price - mine) end
		return
	end
	(p :: any)[purse] = mine - price
	hatch(p, egg)
end
local function walkPet(p: Profile, kind: any) -- takes one along; the one that is already there goes home
	if type(kind) ~= "string" or not p.pets[kind] then return end
	p.pet = if p.pet == kind then nil else kind
	unlock(p)
	show(p)
end
local nest = Instance.new("BindableFunction") -- an egg as a present, from another server script
nest.Name = "TycoonEgg"
nest.OnInvoke = function(player: Player, egg: string): string?
	local p = profiles[player]
	return if p and p.ready then hatch(p, egg) else nil
end
nest.Parent = ServerStorage

-- Robux -------------------------------------------------------------------------------------------------------------
local RECEIPTS = 60 -- so many payments are remembered in the save: Roblox may report the same one again
local function owns(player: Player, good: any): boolean
	local ok, mine = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, good.id) end)
	return ok and mine == true
end
local function pass(p: Profile, good: any)
	if p.passes[good.key] then return end
	p.passes[good.key] = true
	p.player:SetAttribute("Pass_" .. good.key, true)
	if good.hero then own(p, good.hero) end
	unlock(p)
	show(p)
end
local function life(p: Profile) -- twice as much health while it lasts
	local character = p.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local most = if p.boosts.Life then 200 else 100
	if humanoid.MaxHealth == most then return end
	local part = humanoid.Health / humanoid.MaxHealth
	humanoid.MaxHealth = most
	humanoid.Health = most * part
end
local function boost(p: Profile, key: string, seconds: number)
	local now = os.clock()
	local ends = math.max(p.boosts[key] or 0, now) + seconds
	p.boosts[key] = ends
	p.player:SetAttribute("Boost_" .. key, workspace:GetServerTimeNow() + ends - now) -- CombatServer doubles the blows, the shop shows the time
end
local function boosts(p: Profile) -- twice a second
	for key, ends in table.clone(p.boosts) do
		if ends > os.clock() then continue end
		p.boosts[key] = nil
		p.player:SetAttribute("Boost_" .. key, nil)
		remote:FireClient(p.player, "faded", key)
	end
	life(p)
end
local function passes(p: Profile) -- what he has bought before
	for _, good in Shop.GOODS do
		if not good.pass or good.id == 0 then continue end
		task.spawn(function()
			for try = 1, 4 do
				if owns(p.player, good) then pass(p, good) return end
				task.wait(try * 5) -- Roblox may not have answered
				if profiles[p.player] ~= p or p.passes[good.key] then return end
			end
		end)
	end
end
local function offer(p: Profile, key: any)
	local good = Shop.byKey(key)
	if not good or p.passes[good.key] or good.hero and p.heroes[good.hero] then return end
	if not good.pass and not p.canSave then remote:FireClient(p.player, "nosave") return end -- what he pays for would be lost
	if good.pass then MarketplaceService:PromptGamePassPurchase(p.player, good.id) else MarketplaceService:PromptProductPurchase(p.player, good.id) end
end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
	local p, good = profiles[player], Shop.byId(id, true)
	if not bought or not p or not good or p.passes[good.key] then return end
	for _ = 1, 6 do -- the message comes from the client: only Roblox's own list counts
		if owns(player, good) then
			if profiles[player] ~= p or p.passes[good.key] then return end
			pass(p, good)
			remote:FireClient(player, "paid", { name = good.name })
			return
		end
		task.wait(2)
	end
	remote:FireClient(player, "paidLater")
end)
MarketplaceService.ProcessReceipt = function(receipt: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox asks again at the next visit
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local p, good = player and profiles[player], Shop.byId(receipt.ProductId, false)
	if not player or not p or not good then return later end
	local waited = 0
	while not p.ready and waited < 60 do waited += task.wait(0.5) end
	if not p.ready or not p.canSave or profiles[player] ~= p then return later end
	local id = tostring(receipt.PurchaseId)
	if not table.find(p.receipts, id) then
		boost(p, good.key, (good.minutes or 0) * 60)
		table.insert(p.receipts, id)
		if #p.receipts > RECEIPTS then table.remove(p.receipts, 1) end
		boosts(p)
		remote:FireClient(player, "paid", { name = good.name, minutes = good.minutes })
	end
	return if save(p, false) then Enum.ProductPurchaseDecision.PurchaseGranted else later -- the time and the receipt lie in the same save
end

remote.OnServerEvent:Connect(function(player: Player, what: any, value: any)
	local p = profiles[player]
	if not p or not p.ready then return end
	if what == "hero" then sell(p, value) elseif what == "settings" then configure(p, value) elseif what == "shop" then offer(p, value) elseif what == "egg" then buyEgg(p, value) elseif what == "pet" then walkPet(p, value) elseif what == "rebirth" then rebirth(p) end
end)

-- What the owner of the game can do for somebody (AdminServer asks). -------------------------------------------------
local function complete(p: Profile) -- everything that can be built
	local new = {}
	for _, item in Data.ITEMS do
		if p.owned[item.id] then continue end
		p.owned[item.id] = true
		table.insert(new, item)
	end
	unlock(p)
	show(p)
	local base = p.base
	if not base then return end -- still waits for a plot: settle builds it
	pads(p, base)
	task.spawn(function() -- one thing jumps out of the ground after the other
		for _, item in new do
			if p.base ~= base or not p.owned[item.id] then return end
			build(base, item, true)
			if item.id == "hall" then honour(p, base) end
			task.wait(math.min(0.15, 2.2 / #new))
		end
	end)
end
local function restart(p: Profile) -- everything from the beginning, as for somebody who has never been here
	p.coins, p.bank, p.shards = 0, 0, 0
	table.clear(p.owned)
	table.clear(p.pets)
	table.clear(p.codes)
	p.pet, p.rebirths = nil, 0
	for key in p.given do -- presents go, what was paid for stays
		p.passes[key] = nil
		p.player:SetAttribute("Pass_" .. key, nil)
	end
	table.clear(p.given)
	passes(p)
	p.settings.costume, p.settings.step, p.settings.gift, p.new = nil, nil, nil, true
	p.player:SetAttribute("Set_gift", nil)
	lead(p)
	for kind in p.heroes do p.player:SetAttribute("Own_" .. kind, nil) end
	table.clear(p.heroes)
	for _, good in Shop.GOODS do if good.hero and p.passes[good.key] then own(p, good.hero) end end -- what was paid for with Robux stays
	unlock(p)
	show(p)
	p.player:SetAttribute("Hero", nil) -- CombatServer takes the powers away
	local base = p.base
	if not base then return end
	base.builds:ClearAllChildren()
	base.pads:ClearAllChildren()
	pads(p, base)
	if p.player.Character then home(p, p.player.Character) end
end
local function lend(p: Profile, key: string): string? -- a pass for nothing, and the same button takes it away again. Gives back what went wrong
	local good = Shop.byKey(key)
	if not good or not good.pass or good.hero then return "такой покупки нет" end
	if not p.passes[key] then
		p.given[key] = true
		pass(p, good)
		return nil
	end
	if not p.given[key] or owns(p.player, good) then return "это куплено за робуксы, забрать нельзя" end
	p.given[key], p.passes[key] = nil, nil
	p.player:SetAttribute("Pass_" .. key, nil)
	unlock(p)
	show(p)
	return nil
end
local GRANTS: { [string]: (Profile, any) -> string? } = {
	shards = function(p, sum)
		p.shards = math.min(p.shards + sum, Shards.MOST)
		show(p)
		return nil
	end,
	boost = function(p, key)
		local good = Shop.byKey(key)
		if not good or good.pass then return "такого усиления нет" end
		boost(p, key, (good.minutes or 15) * 60)
		boosts(p)
		return nil
	end,
	pass = lend,
	egg = function(p, egg) return if hatch(p, egg) then nil else "из этого яйца всё уже собрано" end,
	pets = function(p)
		for kind in Pets.list do p.pets[kind] = Pets.TOP end
		unlock(p)
		show(p)
		return nil
	end,
	coins = function(p, sum)
		p.coins = math.min(p.coins + sum, MOST)
		show(p)
		return nil
	end,
	base = function(p)
		complete(p)
		return nil
	end,
	heroes = function(p) for _, kind in Heroes.order do if Heroes.list[kind].price > 0 or Heroes.list[kind].shards then own(p, kind) end end return nil end,
	all = function(p)
		complete(p)
		for _, kind in Heroes.order do if Heroes.list[kind].price > 0 or Heroes.list[kind].shards then own(p, kind) end end
		return nil
	end,
	restart = function(p)
		restart(p)
		return nil
	end,
	home = function(p)
		if p.player.Character then home(p, p.player.Character) end
		return nil
	end,
}
local desk = Instance.new("BindableFunction")
desk.Name = "TycoonAdmin"
desk.OnInvoke = function(player: Player, what: string, value: any, from: Player): string? -- gives back what went wrong
	local p = profiles[player]
	if not p or not p.ready then return "сохранение ещё загружается" end
	local wrong = GRANTS[what](p, value)
	if what == "home" or wrong then return wrong end
	if from ~= player and what ~= "egg" and (what ~= "pass" or p.passes[value]) then -- the egg shows itself, and what is taken away is no present
		remote:FireClient(player, "gift", { what = what, sum = value, from = from.DisplayName })
	end
	if what ~= "coins" and what ~= "shards" and what ~= "egg" then task.spawn(save, p, false) end -- coins may come ten times in a row, they wait for the next round
	return nil
end
desk.Parent = ServerStorage

local till = Instance.new("BindableFunction") -- HillServer and EventServer: what the hill, the crates and a fight of the teams bring. Gives back how much it was
till.Name = "TycoonPay"
till.OnInvoke = function(player: Player, what: string, value: any): number?
	local p = profiles[player]
	if not p or not p.ready then return nil end
	local sum = if what == "event" then Event.prize(p.income, value) else (if what == "hill" then Hill.hill(p.income, value) else Hill.crate(p.income, value)) * Event.fold()
	p.coins = math.min(p.coins + sum, MOST)
	show(p)
	step(p, what)
	return sum
end
till.Parent = ServerStorage

local diary = Instance.new("BindableFunction") -- DailyServer: its numbers lie in this save. With a gift both are written together
diary.Name = "TycoonDaily"
diary.OnInvoke = function(player: Player, daily: any, gift: any): any
	local p = profiles[player]
	if not p or not p.ready then return nil end
	if daily then p.daily = daily end -- a copy: a table does not go through a BindableFunction as itself
	if gift then
		p.coins = math.min(p.coins + (gift.coins or 0), MOST)
		p.shards = math.min(p.shards + (gift.shards or 0), Shards.MOST)
		for key, seconds in gift.boosts or {} do boost(p, key, seconds) end
		show(p)
		task.spawn(save, p, false)
	end
	return { daily = p.daily, income = p.income, trial = p.trial }
end
diary.Parent = ServerStorage

local vault = Instance.new("BindableFunction") -- shards (ShardData) come and go: the bosses (CombatServer) and whoever sells something for them
vault.Name = "TycoonShards"
vault.OnInvoke = function(player: Player, change: number): boolean
	local p = profiles[player]
	if not p or not p.ready or change ~= change or p.shards + change < 0 then return false end
	p.shards = math.min(p.shards + math.floor(change), Shards.MOST)
	show(p)
	if change > 0 then remote:FireClient(player, "shards", change) end
	task.spawn(save, p, false) -- they are rare: do not wait for the next round
	return true
end
vault.Parent = ServerStorage

local coupon = Instance.new("BindableFunction") -- PromoServer: the shards of a code, once. That he has had it and what it brought are written together
coupon.Name = "TycoonPromo"
coupon.OnInvoke = function(player: Player, code: string, sum: number): string
	local p = profiles[player]
	if not p or not p.ready or p.trial then return "wait" end
	if not p.canSave then return "nosave" end -- it would be gone after this visit, and the code could be used again
	if p.codes[code] then return "used" end
	p.codes[code] = true
	p.shards = math.min(p.shards + sum, Shards.MOST)
	show(p)
	task.spawn(save, p, false)
	return "ok"
end
coupon.Parent = ServerStorage

local function begin(p: Profile) -- the trial is over, or there was none: his base and the first task
	p.trial = false
	p.settings.step = 1
	p.player:SetAttribute("Trial", nil)
	p.player:SetAttribute("Ult", 0)
	unlock(p)
	lead(p)
	if p.player.Character then home(p, p.player.Character) end
	task.spawn(save, p, false)
end
local over = Instance.new("BindableEvent") -- TrialServer: his trial is over
over.Name = "TrialOver"
over.Event:Connect(function(player: Player)
	local p = profiles[player]
	if not p then return end
	begin(p)
	player:LoadCharacter() -- a fresh body: nothing of his powers clings to it any more, whatever he was just doing
end)
over.Parent = ServerStorage

local function join(player: Player)
	if profiles[player] then return end
	local p: Profile = { player = player, codes = {}, coins = 0, shards = 0, bank = 0, owned = {}, heroes = {}, settings = {}, income = 0, base = nil, on = nil, collected = 0, health = 0, struck = 0, guard = true, canSave = false, ready = false, new = false, trial = false, beaten = 0, passes = {}, given = {}, receipts = {}, boosts = {}, daily = nil, pets = {}, pet = nil, rebirths = 0 }
	profiles[player] = p
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	stats.Parent = player
	player.CharacterAdded:Connect(function(character)
		task.wait(0.2) -- after the engine has put it on the common spawn
		if player.Character == character and not p.trial then home(p, character) end
	end)
	local entered = false
	player:GetAttributeChangedSignal("Hero"):Connect(function()
		if not player:GetAttribute("Hero") then return end -- he chooses anew: until then the old house stands
		if p.base and p.base.kind ~= player:GetAttribute("Hero") then raise(p, p.base) end
		if p.new then -- the first time in this game: first he may try out everything (TrialServer)
			p.new = false
			entered = true
			local go = ServerStorage:FindFirstChild("TrialGo") :: BindableFunction?
			p.trial = go ~= nil
			unlock(p)
			if go and go:Invoke(player) then return end
			begin(p)
		end
		if entered then return end
		entered = true -- the first hero is picked at the entrance: from there everybody comes to the own base
		if p.base and player.Character then home(p, player.Character) end
	end)
	player:GetAttributeChangedSignal("Friends"):Connect(function() -- DailyServer has counted
		if not p.ready then return end
		unlock(p)
		show(p)
	end)
	for name, dummy in { Kills = false, Trained = true, Crowns = false } do -- counted by the fight: players, training dummies and the king of the hill, who brings more
		local before = 0
		player:GetAttributeChangedSignal(name):Connect(function()
			local now = player:GetAttribute(name) or 0
			local sum = math.max(now - before, 0) * Data.reward(p.income, dummy) * (if name == "Crowns" then Hill.CROWN else 1) * Event.fold()
			before = now
			if sum == 0 or not p.ready or p.trial then return end
			p.coins += sum
			show(p)
			remote:FireClient(player, if name == "Crowns" then "crown" else "reward", sum)
			step(p, "beat")
		end)
	end

	local data, canSave = load(player)
	p.canSave = canSave
	if type(data) == "table" then
		if type(data.coins) == "number" and data.coins >= 0 then p.coins = math.floor(data.coins) end
		if type(data.shards) == "number" and data.shards >= 0 then p.shards = math.floor(data.shards) end
		for _, id in if type(data.items) == "table" then data.items else {} do
			if Data.byId[id] then p.owned[id] = true end
		end
		Data.whole(p.owned)
		for _, kind in if type(data.heroes) == "table" then data.heroes else {} do
			if Heroes.list[kind] then own(p, kind) end
		end
		for kind, level in if type(data.pets) == "table" then data.pets else {} do
			if Pets.list[kind] and type(level) == "number" and level >= 1 then p.pets[kind] = math.min(math.floor(level), Pets.TOP) end
		end
		if type(data.pet) == "string" and p.pets[data.pet] then p.pet = data.pet end
		for _, id in if type(data.receipts) == "table" then data.receipts else {} do table.insert(p.receipts, id) end
		for key, left in if type(data.boosts) == "table" then data.boosts else {} do
			if type(left) == "number" and left > 0 then boost(p, key, left) end
		end
		for _, key in if type(data.given) == "table" then data.given else {} do
			local good = Shop.byKey(key)
			if good and good.pass and not good.hero then
				p.given[key], p.passes[key] = true, true
				player:SetAttribute("Pass_" .. key, true)
			end
		end
		p.daily = data.daily
		for _, code in if type(data.codes) == "table" then data.codes else {} do if type(code) == "string" then p.codes[code] = true end end
		if type(data.rebirths) == "number" and data.rebirths >= 1 then p.rebirths = math.min(math.floor(data.rebirths), Rebirth.MOST) end
		configure(p, data.settings)
		if type(data.settings) == "table" and data.settings.costume == false then p.settings.costume = false end
		if type(data.settings) == "table" and type(data.settings.step) == "number" then p.settings.step = data.settings.step end
	end
	p.new = next(p.owned) == nil and p.rebirths == 0 and p.settings.step == nil and (canSave or RunService:IsStudio()) -- a save that could not be read says nothing about him
	if p.new and player:GetAttribute("Hero") then -- was quicker than his save: straight on to the tasks
		p.new = false
		p.settings.step = 1
	end
	p.ready = true
	if profiles[player] ~= p then save(p, true) return end -- left while loading: free the save again
	unlock(p)
	show(p)
	settle(p)
	lead(p)
	passes(p)
	if not canSave then remote:FireClient(player, "nosave") end
end

local function leave(player: Player)
	local p = profiles[player]
	profiles[player] = nil
	if not p then return end
	local base = p.base
	if base then
		p.base = nil
		base.owner, base.kind = nil, nil
		base.model:SetAttribute("Owner", nil)
		base.model:SetAttribute("Shut", nil)
		base.builds:ClearAllChildren()
		base.pads:ClearAllChildren()
		local stand = base.model:FindFirstChild("Altar")
		if stand then stand:Destroy() end
		local core = base.model:FindFirstChild("Core")
		if core then core:Destroy() end
		paint(base)
	settleVault(base)
		for _, other in profiles do -- someone may be waiting for a plot
			if not other.base and other.ready then settle(other) break end
		end
	end
	if p.ready then save(p, true) end
end

for i = 1, Data.BASES do
	table.insert(bases, ground(i))
end
-- the roads and the square in the middle: IslandShapes

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do task.spawn(join, player) end

task.spawn(function()
	local last, shown = os.clock(), 0
	while true do
		task.wait(0.15)
		local now = os.clock()
		local dt = now - last
		last = now
		local refresh = now - shown > 0.5
		if refresh then shown = now end
		for _, p in profiles do
			local base = p.base
			if not base then continue end
			p.bank += p.income * dt * Event.fold()
			walk(p, base, dt)
			watchGate(p, base)
			if refresh then boosts(p) end
			if refresh and p.passes.Auto and p.bank >= 1 then
				local sum = math.floor(p.bank)
				p.bank -= sum
				p.coins += sum
				show(p)
			end
			if refresh then p.player:SetAttribute("Bank", math.floor(p.bank)) end
		end
	end
end)
task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, p in profiles do
			if p.ready then task.spawn(save, p, false) end
		end
	end
end)
game:BindToClose(function()
	local left = 0
	for player, p in profiles do
		profiles[player] = nil
		if not p.ready then continue end
		left += 1
		task.spawn(function()
			save(p, true)
			left -= 1
		end)
	end
	while left > 0 do task.wait(0.1) end
end)
