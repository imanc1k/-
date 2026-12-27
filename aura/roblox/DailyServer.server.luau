-- Counts what DailyData promises: the days in a row, the tasks of the day, friends on the server, the tables of the best.
-- The numbers of a player lie in his save of the tycoon (TycoonDaily): coins and the day they were paid for are always written together.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local Data = require(ReplicatedStorage:WaitForChild("DailyData")) :: any
local bank = ServerStorage:WaitForChild("TycoonDaily") :: BindableFunction
local happened = ServerStorage:WaitForChild("TycoonEvent") :: BindableEvent

local remote = Instance.new("RemoteEvent")
remote.Name = "Daily"
remote.Parent = ReplicatedStorage

type Save = { day: number, row: number, date: number, done: { number }, wins: number, hill: number, bosses: number }
type State = { save: Save, friends: { [Player]: boolean }, written: { [string]: number }, asked: number }
local states: { [Player]: State } = {}
local function number(x: any): number return if type(x) == "number" and x == x and x >= 0 and x < 1e12 then math.floor(x) else 0 end
local function clean(old: any): Save -- whatever the save says
	old = if type(old) == "table" then old else {}
	local done = if type(old.done) == "table" then old.done else {}
	return { day = number(old.day), row = math.min(number(old.row), #Data.DAYS), date = number(old.date), done = { number(done[1]), number(done[2]), number(done[3]) }, wins = number(old.wins), hill = number(old.hill), bosses = number(old.bosses) }
end

local function show(player: Player, s: Save)
	local row, ready = Data.turn(s.day, s.row, Data.today(os.time()))
	player:SetAttribute("DayRow", row)
	player:SetAttribute("DayReady", ready)
	for i, done in s.done do player:SetAttribute("Quest" .. i, done) end
	player:SetAttribute("QuestDate", s.date)
	for _, t in Data.TABLES do player:SetAttribute("Best_" .. t.key, s[t.key]) end
end
local function turn(player: Player, s: Save) -- a new day has begun
	local today = Data.today(os.time())
	if s.date < today then
		s.date, s.done = today, { 0, 0, 0 }
		bank:Invoke(player, s)
	end
	show(player, s)
end

local function count(player: Player, what: string, more: number)
	local state = states[player]
	if not state then return end
	local s = state.save
	local list = Data.quests(s.date)
	for i, quest in list do
		if quest.what ~= what or s.done[i] >= quest.count then continue end
		s.done[i] = math.min(s.done[i] + more, quest.count)
		if s.done[i] < quest.count then continue end
		local all = true
		for n, other in list do all = all and s.done[n] >= other.count end
		local mine = bank:Invoke(player)
		if not mine then continue end
		local sum = Data.coins(Data.QUEST, mine.income) + (if all then Data.coins(Data.ALL, mine.income) else 0)
		bank:Invoke(player, s, { coins = sum })
		remote:FireClient(player, "quest", { coins = sum, all = all })
	end
	bank:Invoke(player, s)
	show(player, s)
end

local function claim(player: Player, state: State)
	local s, today = state.save, Data.today(os.time())
	local row, ready = Data.turn(s.day, s.row, today)
	local mine = bank:Invoke(player)
	if not ready or not mine or mine.trial then return end
	s.day, s.row = today, row
	local prize = Data.DAYS[row]
	local sum = Data.coins(prize, mine.income)
	bank:Invoke(player, s, { coins = sum, boosts = prize.boosts })
	show(player, s)
	remote:FireClient(player, "day", { row = row, coins = sum, boosts = prize.boosts })
end

-- Friends ------------------------------------------------------------------------------------------------------------------
local function company(player: Player) -- TycoonServer pays more for it
	local state = states[player]
	if not state then return end
	local sum = 0
	for _ in state.friends do sum += 1 end
	player:SetAttribute("Friends", sum)
end
local function meet(player: Player, other: Player)
	for try = 1, 3 do
		local ok, friends = pcall(function() return player:IsFriendsWithAsync(other.UserId) end)
		local a, b = states[player], states[other]
		if not a or not b then return end -- one of them has left meanwhile
		if ok then
			if not friends then return end
			a.friends[other], b.friends[player] = true, true
			company(player)
			company(other)
			remote:FireClient(player, "friend", other.DisplayName)
			remote:FireClient(other, "friend", player.DisplayName)
			return
		end
		task.wait(try * 5)
	end
end

-- The tables -----------------------------------------------------------------------------------------------------------------
local stores: { [string]: any } = {}
for _, t in Data.TABLES do pcall(function() stores[t.key] = DataStoreService:GetOrderedDataStore("Best_" .. t.key) end) end
local function write(player: Player, state: State)
	local id = tostring(player.UserId)
	for key, store in stores do
		local value = state.save[key]
		if value <= (state.written[key] or 0) then continue end
		local ok = pcall(function()
			store:UpdateAsync(id, function(old: any) return if type(old) == "number" and old >= value then nil else value end) -- a save that could not be read must not make him smaller
		end)
		if ok then state.written[key] = value end
	end
end
type Line = { id: number, name: string, value: number }
local far: { [string]: { Line } } = {} -- what the cloud said last
local names: { [number]: string } = {}
local function read()
	for key, store in stores do
		local ok, page = pcall(function() return store:GetSortedAsync(false, Data.PLACES):GetCurrentPage() end)
		if not ok then continue end
		local list = {}
		for _, entry in page do
			local id = tonumber(entry.key)
			if not id then continue end
			if not names[id] then
				local known, name = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
				if known then names[id] = name end
			end
			table.insert(list, { id = id, name = names[id] or "?", value = entry.value })
		end
		far[key] = list
	end
end
local function tables(): { [string]: { Line } } -- those who are here stand in them with what they have right now
	local out = {}
	for _, t in Data.TABLES do
		local best: { [number]: Line } = {}
		for _, line in far[t.key] or {} do best[line.id] = line end
		for player, state in states do
			local value = state.save[t.key]
			local old = best[player.UserId]
			if value > 0 then best[player.UserId] = { id = player.UserId, name = player.DisplayName, value = math.max(value, if old then old.value else 0) } end
		end
		local list = {}
		for _, line in best do table.insert(list, line) end
		table.sort(list, function(a, b) return if a.value == b.value then a.id < b.id else a.value > b.value end)
		for i = #list, Data.PLACES + 1, -1 do table.remove(list, i) end
		out[t.key] = list
	end
	return out
end

-- Players -----------------------------------------------------------------------------------------------------------------------
local function join(player: Player)
	local mine
	while player.Parent and not mine do -- until his save is read
		mine = bank:Invoke(player)
		if not mine then task.wait(0.3) end
	end
	if not mine or not player.Parent or states[player] then return end
	local state: State = { save = clean(mine.daily), friends = {}, written = {}, asked = -9 }
	states[player] = state
	turn(player, state.save)
	company(player)
	for name, key in { Kills = "wins", BossWins = "bosses" } do -- counted from zero in every visit: by the fight and by whoever pays for a boss
		local before = player:GetAttribute(name) or 0
		player:GetAttributeChangedSignal(name):Connect(function()
			local now = player:GetAttribute(name) or 0
			local more = math.max(now - before, 0)
			before = now
			if more == 0 or states[player] ~= state then return end
			state.save[key] += more
			bank:Invoke(player, state.save)
			show(player, state.save)
		end)
	end
	player:GetAttributeChangedSignal("King"):Connect(function() if player:GetAttribute("King") then count(player, "king", 1) end end)
	for other in states do if other ~= player then task.spawn(meet, player, other) end end
end
happened.Event:Connect(function(player: Player, what: string)
	local state = states[player]
	if not state then return end
	if what == "hill" then state.save.hill += 1 end -- one second as its king
	if what == "hill" or what == "beat" or what == "crate" then count(player, what, 1) end
end)
remote.OnServerEvent:Connect(function(player: Player, what: any)
	local state = states[player]
	if not state then return end
	if what == "claim" then
		claim(player, state)
	elseif what == "tops" and os.clock() - state.asked > 0.4 then
		state.asked = os.clock()
		remote:FireClient(player, "tops", tables())
	end
end)
Players.PlayerRemoving:Connect(function(player: Player)
	local state = states[player]
	if not state then return end
	states[player] = nil
	for other in state.friends do
		if states[other] then
			states[other].friends[player] = nil
			company(other)
		end
	end
	write(player, state)
end)
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do task.spawn(join, player) end
game:BindToClose(function()
	local left = 0
	for player, state in states do
		left += 1
		task.spawn(function()
			write(player, state)
			left -= 1
		end)
	end
	while left > 0 do task.wait(0.1) end
end)

local STEP = 10
task.spawn(function()
	while true do
		task.wait(STEP)
		for player, state in table.clone(states) do
			turn(player, state.save)
			if not player:GetAttribute("Trial") then count(player, "play", STEP) end
		end
	end
end)
task.spawn(function()
	while true do
		task.wait(Data.WRITE)
		for player, state in table.clone(states) do write(player, state) end
	end
end)
while true do
	read()
	task.wait(Data.REFRESH)
end
