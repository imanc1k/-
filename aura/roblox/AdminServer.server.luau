-- The menu of the owner of the game: who may use it, and what it does for whom. AdminClient only asks; whoever is not the owner gets no answer at all.
-- Coins, buildings and heroes are kept by TycoonServer (TycoonAdmin), the bosses look at the attributes "Call" and "Dismiss" of the workspace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Event = require(ReplicatedStorage:WaitForChild("EventData")) :: any
local Data = require(ReplicatedStorage:WaitForChild("TycoonData")) :: any
local Shards = require(ReplicatedStorage:WaitForChild("ShardData")) :: any
local Shop = require(ReplicatedStorage:WaitForChild("ShopData")) :: any
local Hill = require(ReplicatedStorage:WaitForChild("HillData")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local desk = ServerStorage:WaitForChild("TycoonAdmin") :: BindableFunction
local combat = ReplicatedStorage:WaitForChild("Combat") :: RemoteEvent
local MOST = 1e9 -- coins in one present
local ARENA = 32 -- how far from the middle somebody is put down: outside of the giant

local remote = Instance.new("RemoteEvent")
remote.Name = "Admin"
remote.Parent = ReplicatedStorage

local owners: { [Player]: boolean } = {}
local function isOwner(player: Player): boolean
	if RunService:IsStudio() and game.CreatorId == 0 then return player == Players:GetPlayers()[1] end -- a file that is tried in Studio belongs to nobody yet
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

local function body(player: Player): (Model?, BasePart?, Humanoid?) -- nil: dead or not there yet
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then return nil, nil, nil end
	return character, root, humanoid
end
local GONE = "сейчас нет в игре, подожди пару секунд" -- waits for the new body

local function carry(player: Player, to: (BasePart) -> CFrame): string?
	local character, root, humanoid = body(player)
	if not character or not root or not humanoid then return GONE end
	if root.Anchored or character:GetAttribute("Held") or character:GetAttribute("Caged") then return "сейчас держит чужая способность" end
	local place = to(root)
	task.spawn(function() pcall(function() player:RequestStreamAroundAsync(place.Position, 3) end) end)
	humanoid.Sit = false
	root.AssemblyLinearVelocity = Vector3.zero
	local guest = nil -- the shield of this base lets him be until he leaves it (TycoonServer, HillClient)
	for i = 1, Data.BASES do if Hill.inside(Data.origin(i):PointToObjectSpace(place.Position)) then guest = i end end
	player:SetAttribute("Guest", guest)
	character:PivotTo(place)
	return nil
end
local function beside(root: BasePart): CFrame -- a free place next to somebody, looking at them
	local middle = root.Position
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	local place = middle + root.CFrame.LookVector * Vector3.new(1, 0, 1) * 6
	for _, angle in { 0, 90, -90, 180 } do
		local way = (CFrame.Angles(0, math.rad(angle), 0) * root.CFrame.LookVector) * Vector3.new(1, 0, 1)
		if way.Magnitude < 0.1 then continue end
		if not workspace:Raycast(middle, way.Unit * 7.5, params) then
			place = middle + way.Unit * 6
			break
		end
	end
	return CFrame.lookAt(place + Vector3.new(0, 0.5, 0), middle + Vector3.new(0, 0.5, 0))
end
local function immortal(player: Player) -- the attribute belongs to the body, so every new one gets it again
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid:SetAttribute("Immortal", player:GetAttribute("God")) end
end
local function switch(player: Player, name: string): boolean
	local on = not player:GetAttribute(name)
	player:SetAttribute(name, if on then true else nil)
	return on
end
local function call(boss: string, words: string): (string?, string?)
	if Event.list[workspace:GetAttribute("Event") or ""] then return nil, "Сейчас идёт событие. Сначала «Убрать»" end
	if workspace:GetAttribute("Event") or workspace:GetAttribute("Call") then return nil, "Босс уже здесь. Сначала «Убрать босса»" end
	workspace:SetAttribute("Call", boss)
	return words, nil
end

-- What the buttons do: ACTS[name](owner, target, value) gives back what was done or what went wrong. The name of the target is put in front of both.
type Act = (Player, Player, any) -> (string?, string?)
local ACTS: { [string]: Act } = {
	coins = function(owner, target, value)
		if type(value) ~= "number" or value ~= value or value < 1 then return nil, "напиши сумму цифрами" end
		local sum = math.floor(math.min(value, MOST))
		return `+{Data.text(sum)} монет`, desk:Invoke(target, "coins", sum, owner)
	end,
	shards = function(owner, target, value)
		if type(value) ~= "number" or value ~= value or value < 1 then return nil, "напиши сумму цифрами" end
		local sum = math.floor(math.min(value, Shards.MOST))
		return `+{Data.text(sum)} осколков`, desk:Invoke(target, "shards", sum, owner)
	end,
	boost = function(owner, target, value)
		local good = if type(value) == "string" then Shop.byKey(value) else nil
		if not good or good.pass then return nil, "такого усиления нет" end
		return `{good.name} на {good.minutes} минут`, desk:Invoke(target, "boost", value, owner)
	end,
	pass = function(owner, target, value) -- the same button takes it away
		local good = if type(value) == "string" then Shop.byKey(value) else nil
		if not good or not good.pass then return nil, "такой покупки нет" end
		local wrong = desk:Invoke(target, "pass", value, owner)
		return `{good.name}: {if target:GetAttribute("Pass_" .. value) then "включено" else "выключено"}`, wrong
	end,
	egg = function(owner, target, value)
		if value ~= "coin" and value ~= "shard" then return nil, "такого яйца нет" end
		return "яйцо открыто", desk:Invoke(target, "egg", value, owner)
	end,
	pets = function(owner, target) return "все питомцы высшего уровня", desk:Invoke(target, "pets", nil, owner) end,
	base = function(owner, target) return "вся база построена", desk:Invoke(target, "base", nil, owner) end,
	heroes = function(owner, target) return "все герои открыты", desk:Invoke(target, "heroes", nil, owner) end,
	all = function(owner, target) return "открыто всё", desk:Invoke(target, "all", nil, owner) end,
	restart = function(owner, target)
		if target ~= owner then return nil, "заново можно начать только за себя" end -- nobody loses his progress by a wrong tap
		return "всё с самого начала", desk:Invoke(target, "restart", nil, owner)
	end,
	choose = function(owner, target) -- everybody else keeps his element until he leaves
		if target ~= owner then return nil, "сменить стихию можно только себе" end
		if not target:GetAttribute("Hero") then return nil, "стихия ещё не выбрана" end
		target:SetAttribute("Hero", nil) -- CombatServer takes the powers away, the menu opens
		return "выбери стихию", nil
	end,

	heal = function(_, target)
		local character, _, humanoid = body(target)
		if not character or not humanoid then return nil, GONE end
		local lost = math.ceil(humanoid.MaxHealth - humanoid.Health)
		humanoid.Health = humanoid.MaxHealth
		if lost > 0 then combat:FireAllClients("heal", character, lost) end
		return "здоровье полное", nil
	end,
	ult = function(_, target)
		if not target:GetAttribute("Has_ult") then return nil, "ульта ещё не построена" end
		target:SetAttribute("Ult", Moves.ult.need)
		return "ульта заряжена", nil
	end,
	god = function(_, target)
		local on = switch(target, "God")
		immortal(target)
		return if on then "бессмертие включено" else "бессмертие выключено", nil
	end,
	rush = function(_, target)
		local on = switch(target, "Rush")
		if on then target:SetAttribute("Ult", Moves.ult.need) end
		return if on then "способности без ожидания" else "способности снова отдыхают", nil
	end,

	go = function(owner, target) -- the owner to somebody
		local _, root = body(target)
		if target == owner or not root then return nil, GONE end
		return "ты рядом", carry(owner, function() return beside(root) end)
	end,
	bring = function(owner, target)
		local _, root = body(owner)
		if target == owner or not root then return nil, GONE end
		return "уже рядом с тобой", carry(target, function() return beside(root) end)
	end,
	arena = function(_, target)
		return "на арене", carry(target, function(root)
			local way = root.Position * Vector3.new(1, 0, 1)
			local place = (if way.Magnitude > 1 then way.Unit else Vector3.zAxis) * ARENA + Vector3.new(0, 3.5, 0) -- on the side where they come from
			return CFrame.lookAt(place, place * Vector3.new(0, 1, 0))
		end)
	end,
	home = function(owner, target)
		local character, root = body(target)
		if not character or not root then return nil, GONE end
		if root.Anchored then return nil, "сейчас держит чужая способность" end
		return "на базе", desk:Invoke(target, "home", nil, owner)
	end,

	eclipse = function() return call("eclipse", "Владыка Затмения идёт на арену") end,
	rain = function() return call("rain", "Золотой дождь начинается") end,
	double = function() return call("double", "Двойные монеты начинаются") end,
	teams = function()
		local many = 0
		for _, player in Players:GetPlayers() do if Event.plays(player) then many += 1 end end
		if many < Event.LEAST then return nil, "Для битвы команд нужны два игрока" end
		return call("teams", "Битва команд начинается")
	end,
	dragon = function() return call("dragon", "Грозовой дракон просыпается в пещере") end,
	dismiss = function()
		if not workspace:GetAttribute("Event") then return nil, "Сейчас нет ни босса, ни события" end
		workspace:SetAttribute("Dismiss", true)
		return if Event.list[workspace:GetAttribute("Event")] then "Событие закончено" else "Босс уходит", nil
	end,
}
local WORLD = { rain = true, double = true, teams = true, eclipse = true, dragon = true, dismiss = true } -- concerns everybody: no name in front

remote.OnServerEvent:Connect(function(owner: Player, what: any, target: any, value: any)
	if not owners[owner] or type(what) ~= "string" then return end
	local act = ACTS[what]
	if not act or typeof(target) ~= "Instance" or not target:IsA("Player") or target.Parent ~= Players then return end
	local done, wrong = act(owner, target, value)
	local name = if WORLD[what] then "" elseif target == owner then "Ты: " else `{target.DisplayName}: `
	remote:FireClient(owner, name .. (wrong or done or ""), wrong == nil)
end)

local function join(player: Player)
	player.CharacterAdded:Connect(function(character)
		if character:WaitForChild("Humanoid", 10) then immortal(player) end
	end)
	immortal(player)
	if not isOwner(player) then return end
	owners[player] = true
	player:SetAttribute("Admin", true) -- shows the button; what is allowed is decided by the table above
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player) owners[player] = nil end)
for _, player in Players:GetPlayers() do task.spawn(join, player) end
