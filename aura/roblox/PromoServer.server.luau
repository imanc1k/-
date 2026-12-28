-- The promo codes (PromoData): what the cloud knows about them, who may make them, who gets their shards.
-- "enter" from everybody; "list", "make", "drop" only from the owner of the game: AdminServer has given him the attribute Admin, and what a client does to its own copy of it is not seen here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local Promo = require(ReplicatedStorage:WaitForChild("PromoData")) :: any
local pay = ServerStorage:WaitForChild("TycoonPromo") :: BindableFunction

local remote = Instance.new("RemoteEvent")
remote.Name = "Promo"
remote.Parent = ReplicatedStorage

type Code = { shards: number, ends: number }
type Codes = { [string]: Code }
local store: any = nil
pcall(function() store = DataStoreService:GetDataStore("Promo") end)
local function clean(data: any): Codes -- whatever the cloud says
	local out: Codes = {}
	for code, entry in if type(data) == "table" then data else Promo.START do
		if type(entry) == "table" and type(entry.shards) == "number" and type(entry.ends) == "number" then out[code] = { shards = entry.shards, ends = entry.ends } end
	end
	return out
end

local FRESH, AGAIN = 60, 5 -- seconds: what was read stays good that long; an unknown code may be a new one, then it is read again sooner
local known: Codes, read = {}, -math.huge
local function look(oldest: number): boolean -- false: the cloud does not answer
	if os.clock() - read < oldest then return true end
	if not store then return false end
	local ok, data = pcall(function() return store:GetAsync("codes") end)
	if not ok then return false end
	known, read = clean(data), os.clock()
	return true
end
local function change(what: (Codes) -> string?): string? -- gives back what went wrong
	if not store then return "Облако не отвечает, попробуй позже" end
	local wrong: string? = nil
	local ok = pcall(function()
		local new = store:UpdateAsync("codes", function(old: any)
			local codes = clean(old)
			wrong = what(codes)
			return if wrong then nil else codes
		end)
		if not wrong then known, read = clean(new), os.clock() end
	end)
	return if ok then wrong else "Облако не отвечает, попробуй позже"
end

type State = { busy: boolean, wrong: { number } }
local states: { [Player]: State } = {}
local function enter(player: Player, state: State, text: any): (string, number?)
	local now = os.clock()
	while state.wrong[1] and now - state.wrong[1] > Promo.REST do table.remove(state.wrong, 1) end
	if #state.wrong >= Promo.TRIES then return "often" end
	local code = Promo.clean(text)
	if not code then return "letters" end
	if not look(FRESH) then return "cloud" end
	if not known[code] and not look(AGAIN) then return "cloud" end
	local entry = known[code]
	if not entry then
		table.insert(state.wrong, now)
		return "unknown"
	end
	if not Promo.alive(entry, os.time()) then return "over" end
	return pay:Invoke(player, code, entry.shards), entry.shards
end

local function list(owner: Player)
	local lines = {}
	for code, entry in known do table.insert(lines, { code = code, shards = entry.shards, ends = entry.ends }) end
	table.sort(lines, function(a, b) return a.code < b.code end)
	remote:FireClient(owner, "list", lines)
end
local function whole(x: any, least: number, most: number): number? return if type(x) == "number" and x % 1 == 0 and x >= least and x <= most then x else nil end
local DESK: { [string]: (any, any, any) -> (string?, string?) } = { -- what was done, what went wrong
	list = function() return nil, if look(AGAIN) then nil else "Облако не отвечает, попробуй позже" end,
	make = function(text, sum, days)
		local code, shards, long = Promo.clean(text), whole(sum, 1, Promo.MOST), whole(days, 0, Promo.DAYS)
		if not code then return nil, `Код: от {Promo.SHORT} до {Promo.LONG} английских букв и цифр` end
		if not shards then return nil, `Осколков можно от 1 до {Promo.MOST}` end
		if not long then return nil, `Дней можно от 1 до {Promo.DAYS}, пусто: без срока` end
		return `Код {code} работает`, change(function(codes)
			local many = 0
			for _ in codes do many += 1 end
			if not codes[code] and many >= Promo.LIST then return "Кодов слишком много, удали старые" end
			codes[code] = { shards = shards, ends = if long == 0 then 0 else os.time() + long * 86400 }
			return nil
		end)
	end,
	drop = function(text)
		local code = Promo.clean(text)
		if not code then return nil, "Такого кода нет" end
		return `Код {code} удалён`, change(function(codes)
			codes[code] = nil
			return nil
		end)
	end,
}

remote.OnServerEvent:Connect(function(player: Player, what: any, a: any, b: any, c: any)
	local state = states[player]
	if not state or state.busy or type(what) ~= "string" then return end
	local act = if player:GetAttribute("Admin") == true then DESK[what] else nil
	if what ~= "enter" and not act then return end
	state.busy = true -- one after the other: the cloud takes its time
	if act then
		local done, wrong = act(a, b, c)
		if wrong or done then remote:FireClient(player, "note", wrong or done, wrong == nil) end
		list(player)
	else
		remote:FireClient(player, "answer", enter(player, state, a))
	end
	state.busy = false
end)
local function join(player: Player) states[player] = states[player] or { busy = false, wrong = {} } end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player) states[player] = nil end)
for _, player in Players:GetPlayers() do join(player) end
