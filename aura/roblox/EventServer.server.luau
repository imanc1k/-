-- When the events for everybody come, and the fight of the two teams (EventData). HillServer lets the golden crates fall, TycoonServer doubles the coins, EventClient shows it all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Data = require(ReplicatedStorage:WaitForChild("EventData")) :: any
local pay = ServerStorage:WaitForChild("TycoonPay") :: BindableFunction
local world = workspace:WaitForChild("Tycoon")
local remote = Instance.new("RemoteEvent")
remote.Name = "Event"
remote.Parent = ReplicatedStorage
local rng = Random.new()

local function crowd(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do if Data.plays(player) then table.insert(list, player) end end
	return list
end
local function wait(time: number): boolean -- false: the owner of the game has sent it away
	local over = os.clock() + time
	while os.clock() < over do
		if workspace:GetAttribute("Dismiss") then return false end
		task.wait(0.25)
	end
	return true
end
local function stage(time: number, live: boolean)
	workspace:SetAttribute("EventEnds", workspace:GetServerTimeNow() + time)
	workspace:SetAttribute("EventLive", if live then true else nil)
end

-- The two teams ------------------------------------------------------------------------------------------------------------------
local function sizes(): (number, number)
	local red, blue = 0, 0
	for _, player in Players:GetPlayers() do
		local side = player:GetAttribute("EventSide")
		if side == "Red" then red += 1 elseif side == "Blue" then blue += 1 end
	end
	return red, blue
end
local function enlist() -- who comes later goes to the smaller team
	local list = crowd()
	rng:Shuffle(list)
	for _, player in list do
		if player:GetAttribute("EventSide") then continue end
		local red, blue = sizes()
		player:SetAttribute("EventSide", if red < blue or red == blue and rng:NextNumber() < 0.5 then "Red" else "Blue")
	end
end
local function add(side: string?, points: number)
	if side then workspace:SetAttribute("Score" .. side, (workspace:GetAttribute("Score" .. side) or 0) + points) end
end
local function battle(time: number)
	local start = os.clock()
	local before: { [Player]: number } = {} -- victories that are already counted
	local fought: { [Player]: boolean } = {}
	local empty = 0
	while os.clock() - start < time and not workspace:GetAttribute("Dismiss") do
		enlist()
		for _, player in Players:GetPlayers() do
			local side = player:GetAttribute("EventSide")
			if not side then continue end
			local kills = player:GetAttribute("Kills") or 0
			add(side, math.max(kills - (before[player] or kills), 0) * Data.BEAT)
			before[player] = kills
			local king = player:GetAttribute("King") == true
			if king then
				local hill = world:FindFirstChild("Hill")
				if hill and hill:GetAttribute("State") == "held" then add(side, Data.HOLD) end
			end
			if king or (player:GetAttribute("Fought") or 0) > start then fought[player] = true end
		end
		local red, blue = sizes()
		empty = if red == 0 or blue == 0 then empty + 1 else 0
		if empty > 5 then break end -- the others have left
		task.wait(1)
	end
	local red, blue = workspace:GetAttribute("ScoreRed") or 0, workspace:GetAttribute("ScoreBlue") or 0
	local best = if red > blue then "Red" elseif blue > red then "Blue" else nil
	for _, player in Players:GetPlayers() do
		local side = player:GetAttribute("EventSide")
		if not side then continue end
		local how = if not best then "draw" elseif side == best then "win" else "loss"
		remote:FireClient(player, "result", best, fought[player] and pay:Invoke(player, "event", how) or 0)
	end
end

-- One after the other --------------------------------------------------------------------------------------------------------------------------
local function possible(kind: string): boolean return kind ~= "teams" or #crowd() >= Data.LEAST end
local function run(kind: string)
	local info = Data.list[kind]
	workspace:SetAttribute("Dismiss", nil)
	stage(Data.WARNING, false)
	workspace:SetAttribute("Event", kind) -- from here on the bosses wait
	if kind == "teams" then
		workspace:SetAttribute("ScoreRed", 0)
		workspace:SetAttribute("ScoreBlue", 0)
		enlist() -- everybody has a moment to find his own people
	end
	if wait(Data.WARNING) and possible(kind) then
		stage(info.time, true)
		if kind == "teams" then battle(info.time) else wait(info.time) end
		stage(Data.AFTER, false)
		workspace:SetAttribute("EventOver", true)
		task.wait(Data.AFTER)
	end
	for _, player in Players:GetPlayers() do player:SetAttribute("EventSide", nil) end
	for _, name in { "Event", "EventLive", "EventEnds", "EventOver", "ScoreRed", "ScoreBlue", "Dismiss" } do workspace:SetAttribute(name, nil) end
end
local function called(): string? -- the owner of the game wants one now (AdminServer)
	local kind = workspace:GetAttribute("Call")
	return if Data.list[kind or ""] then kind else nil
end

local turn = 0
local function nextOne(): string
	repeat turn = turn % #Data.ORDER + 1 until possible(Data.ORDER[turn])
	return Data.ORDER[turn]
end
while #Players:GetPlayers() == 0 do task.wait(1) end
local due, calm = os.clock() + Data.FIRST, 0
while true do
	task.wait(0.5)
	local now, kind = os.clock(), called()
	if workspace:GetAttribute("Event") then calm = now + Data.CALM end
	if workspace:GetAttribute("Event") or not kind and (now < due or now < calm) then continue end -- one thing at a time
	if not kind and #crowd() == 0 then continue end -- nobody would see it
	due = now + Data.EVERY
	if kind then workspace:SetAttribute("Call", nil) end
	run(kind or nextOne())
end
