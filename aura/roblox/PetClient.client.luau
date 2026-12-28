-- The pets beside the heroes. Every screen moves them for itself: the server only says who has which one (attribute `Pet`, PetData).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pets = require(ReplicatedStorage:WaitForChild("PetData")) :: any
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local shapes = ReplicatedStorage:WaitForChild("Shapes", 20)
local V, C = Vector3.new, CFrame.new
local SIDE = V(-3.6, 0, 1.4) -- its place: left of the hero and a little behind, there it covers neither him nor what he aims at
local FAR, LOST = 170, 34 -- farther away nobody sees it; so far behind it appears beside him again
local FEET = 3 -- from the middle of a hero down to his soles

local yard = Instance.new("Folder")
yard.Name = "Pets"
yard.Parent = workspace
type Follower = { body: any, kind: string, at: Vector3, yaw: number, high: number, floor: number, lean: number, puff: number, t: number, go: number, spark: ParticleEmitter, shown: boolean }
local followers: { [Player]: Follower } = {}

local function sparkle(part: BasePart, color: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxassetid://__GLOWWHITE__"
	e.Color = ColorSequence.new(color)
	e.LightEmission, e.LightInfluence = 1, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.35)
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.8, 1.4), NumberRange.new(0.3, 0.8), 3
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = V(0, 0.8, 0)
	e.Parent = part
	return e
end
local function gone(player: Player)
	local f = followers[player]
	if f then f.body.model:Destroy() end
	followers[player] = nil
end
local function come(player: Player, kind: string): Follower?
	local body = Pets.build(shapes, kind)
	if not body then return nil end
	local f: Follower = { body = body, kind = kind, at = V(0, -1000, 0), yaw = 0, high = 0, floor = 0, lean = 0, puff = 0, t = math.random() * 10, go = 0, spark = sparkle(body.parts.Body, Pets.list[kind].color), shown = false }
	followers[player] = f
	return f
end
local function hide(f: Follower)
	if not f.shown then return end
	f.shown = false
	f.body.model.Parent = nil
end

local skip: { Instance }, looked = {}, -1
local parts: { BasePart }, places: { CFrame } = {}, {}
local function follow(player: Player, f: Follower, root: BasePart, dt: number, turn: number)
	local own = root.CFrame
	local _, facing = own:ToOrientation()
	local want = own.Position + CFrame.Angles(0, facing, 0) * SIDE
	local feet = own.Position.Y - FEET
	local away = V(want.X - f.at.X, 0, want.Z - f.at.Z).Magnitude
	if not f.shown or away > LOST then -- appears beside him
		f.at, f.yaw, f.high, f.floor = V(want.X, feet, want.Z), facing, feet, feet
		away, f.puff, f.lean = 0, 0, 0 -- and pops up like out of a balloon
	end
	local k = 1 - math.exp(-dt * (if away > 9 then 6.5 else 4))
	local step = V(want.X - f.at.X, 0, want.Z - f.at.Z) * k
	local speed = step.Magnitude / math.max(dt, 0.001)
	f.go += (math.clamp(speed / 9, 0, 1) - f.go) * (1 - math.exp(-dt * 9))
	local flat = f.at + step
	if Pets.list[f.kind].way == "fly" then
		f.floor = feet
	elseif turn % 3 == 0 then -- what it hops on; in the air beside a jumping hero it does not stop
		local floor = Kit.ground(V(flat.X, feet + 1.5, flat.Z), skip).Y
		f.floor = if feet - floor < 7 then floor else feet
	end
	f.high += (f.floor - f.high) * (1 - math.exp(-dt * (if f.floor > f.high then 16 else 9)))
	f.at = V(flat.X, f.high, flat.Z)
	local toward = if speed > 2.5 then math.atan2(-step.X, -step.Z) else facing
	local around = (toward - f.yaw + math.pi) % (2 * math.pi) - math.pi
	f.yaw += around * (1 - math.exp(-dt * 8))
	f.lean += (math.clamp(around, -1, 1) * 0.35 * f.go - f.lean) * (1 - math.exp(-dt * 7)) -- into the bend
	f.t += dt * (0.75 + 0.45 * math.clamp(speed / 16, 0, 1)) -- the faster, the quicker its feet
	f.puff += dt
	local press = if f.puff < 0.7 then 1 - 0.5 * math.exp(-f.puff * 6) * math.cos(f.puff * 18) else 1
	for piece, cf in Pets.pose(f.body, C(f.at) * CFrame.Angles(0, f.yaw, 0) * CFrame.Angles(0, 0, f.lean), f.t, f.go, if f.go < 0.2 then -0.35 else 0, press) do -- when it stands it looks at its hero
		table.insert(parts, f.body.parts[piece])
		table.insert(places, cf)
	end
end

local turn = 0
RunService.RenderStepped:Connect(function(dt: number)
	turn += 1
	table.clear(parts)
	table.clear(places)
	local eye = workspace.CurrentCamera.CFrame.Position
	local film = Scene.running() or workspace:GetAttribute("Cutscene") ~= nil
	if os.clock() - looked > 1 then
		skip, looked = Kit.people(), os.clock()
	end
	for _, player in Players:GetPlayers() do
		local kind = player:GetAttribute("Pet")
		local f: Follower? = followers[player]
		if f and f.kind ~= kind then
			gone(player)
			f = nil
		end
		if not kind or not Pets.list[kind] then continue end
		f = f or come(player, kind)
		if not f then continue end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if film or not character or not humanoid or not root or humanoid.Health <= 0 or player:GetAttribute("Entering") or player:GetAttribute("Trial") or character:GetAttribute("Riding") or character:GetAttribute("Burrowed") or (root.Position - eye).Magnitude > FAR then
			hide(f)
			continue
		end
		follow(player, f, root, math.min(dt, 0.1), turn + player.UserId % 3)
		if not f.shown then
			f.shown = true
			f.spark.Enabled = player == Players.LocalPlayer and FX.quality >= 0.6
			f.body.model.Parent = yard
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
end)
Players.PlayerRemoving:Connect(gone)
