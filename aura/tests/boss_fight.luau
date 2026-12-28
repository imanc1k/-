-- Virtual-time simulator for BossServer + the real applyHit rules of CombatServer.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local V3, CF, real = R.Vector3, R.CFrame, coroutine
local DIR = "/home/claude/-/aura/roblox/"
local now, queue = 0, {}
local function push(at, co, ...) table.insert(queue, { at = at, co = co, args = { ... }, n = #queue }) end
local function resume(co, ...) local ok, e = coroutine.resume(co, ...) if not ok then print("ERROR", e, debug.traceback(co)) error("stop") end end
local task_ = {
	wait = function(t) local s = now push(now + math.max(t or 0, 1 / 60), coroutine.running()) coroutine.yield() return now - s end,
	spawn = function(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f) resume(co, ...) return co end,
	delay = function(t, f, ...) push(now + math.max(t, 0), coroutine.create(f), ...) end,
	defer = function(f, ...) push(now, coroutine.create(f), ...) end,
}
local function run(till, each)
	while true do
		local best
		for i, q in queue do if q.at <= till and (not best or q.at < queue[best].at) then best = i end end
		if not best then break end
		local q = table.remove(queue, best)
		if each and q.at > now then each(q.at) end
		now = math.max(now, q.at)
		resume(q.co, table.unpack(q.args))
	end
	now = till
end
local function signal() local l = {} return { Connect = function(_, f) table.insert(l, f) return { Disconnect = function() end } end, Once = function(_, f) table.insert(l, f) end, Fire = function(_, ...) for _, f in l do task_.spawn(f, ...) end end } end
local mt = {}
local function new(class, props)
	local o = { ClassName = class, Name = class, _kids = {}, _attr = {}, _sig = {}, AssemblyLinearVelocity = V3.zero }
	for k, v in props or {} do o[k] = v end
	return setmetatable(o, mt)
end
local M = {}
function M:IsA(c) return self.ClassName == c or (c == "BasePart" and self.ClassName == "Part") end
function M:GetChildren() return table.clone(self._kids) end
function M:FindFirstChild(n) for _, k in self._kids do if k.Name == n then return k end end return nil end
M.WaitForChild = function(self, n) return self:FindFirstChild(n) or error("no child " .. n) end
function M:FindFirstChildOfClass(c) for _, k in self._kids do if k.ClassName == c then return k end end return nil end
function M:FindFirstAncestorOfClass(c) local p = self._parent while p and p.ClassName ~= c do p = p._parent end return p end
function M:GetAttribute(n) return self._attr[n] end
function M:SetAttribute(n, v)
	if self._attr[n] == v then return end
	self._attr[n] = v
	if self._sig[n] then self._sig[n]:Fire() end
end
function M:GetAttributeChangedSignal(n)
	self._sig[n] = self._sig[n] or signal()
	return self._sig[n]
end
function M:Destroy() self.Parent = nil end
function M:TakeDamage(d) self.Health = math.max(self.Health - d, 0) if self.Health == 0 then self.Died:Fire() end end
function M:ChangeState() end
function M:RequestStreamAroundAsync() end
function M:FireAllClients(...) table.insert(self.log, { now, ... }) if self.on then self.on(...) end end
function M:FireClient(p, ...) table.insert(self.log, { now, ... }) end
function M:Fire(...) self.Event:Fire(...) end
mt.__index = function(o, k)
	if k == "Parent" then return rawget(o, "_parent") end
	if M[k] then return M[k] end
	if k == "Position" and rawget(o, "CFrame") then return o.CFrame.Position end
	if k == "log" then o._log = rawget(o, "_log") or {} return o._log end
	if k == "Died" or k == "Destroying" or k == "Event" or k == "OnServerEvent" or k == "PlayerAdded" or k == "PlayerRemoving" or k == "CharacterAdded" then o._sig[k] = o._sig[k] or signal() return o._sig[k] end
	return nil
end
mt.__newindex = function(o, k, v)
	if k == "Parent" then
		local p = rawget(o, "_parent")
		if p then table.remove(p._kids, table.find(p._kids, o)) end
		rawset(o, "_parent", v)
		if v then table.insert(v._kids, o) end
	else rawset(o, k, v) end
end
local services = {}
for _, s in { "ReplicatedStorage", "ServerStorage", "Players", "CollectionService" } do services[s] = new(s) end
local workspace_ = new("Workspace")
local players = {}
services.Players.GetPlayers = function() return players end
services.Players.GetPlayerFromCharacter = function(_, c) for _, p in players do if p.Character == c then return p end end return nil end
services.CollectionService.HasTag = function() return false end
services.CollectionService.AddTag = function() end
services.CollectionService.RemoveTag = function() end
services.PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end }
workspace_.DescendantAdded = { Connect = function() end } -- the training yards of the bases are tested in dojo.luau
workspace_.GetServerTimeNow = function() return now end
workspace_.GetPartBoundsInBox = function() return {} end
local function makeInstance(class, parent) local o = new(class) if parent then o.Parent = parent end return o end
local enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, n) return k .. "." .. n end }) end })
local env
env = { game = { GetService = function(_, s) return services[s] end }, workspace = workspace_, Instance = { new = makeInstance }, Enum = enum, task = task_, Vector3 = V3, CFrame = CF, Color3 = R.Color3, Random = { new = function() local r = {} function r:NextNumber(a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end function r:NextInteger(a, b) return math.random(a, b) end return r end },
	os = setmetatable({ clock = function() return now end }, { __index = os }), warn = print, RaycastParams = { new = function() return {} end }, require = function(m) return m.value end, typeof = typeof }
local function load(file) return luau.load(fs.readFile(DIR .. file), { debugName = file, environment = env, injectGlobals = true }) end
for _, m in { "Later", "TycoonData", "CombatMoves", "HeroData", "HeroClones", "HeroRide", "HeroFrost", "HeroGale", "HeroTide", "HeroVenom", "HeroStone", "HeroStorm", "HeroDawn", "HeroFiend", "HeroAtom", "HeroVoid", "HeroPowers", "RebirthData", "HeroGifts", "ShardData", "BossData" } do local o = new("ModuleScript", { Name = m, value = load(m .. ".shared.luau")() }) o.Parent = services.ReplicatedStorage end
local Data = services.ReplicatedStorage:FindFirstChild("BossData").value

local function join(name, at)
	local p = new("Player", { Name = name, UserId = #players + 1 })
	local c = new("Model", { Name = name }) c.Parent = workspace_
	local root = new("Part", { Name = "HumanoidRootPart", CFrame = CF.new(at) }) root.Parent = c
	local h = new("Humanoid", { Health = 100, MaxHealth = 100 }) h.Parent = c
	p.Character = c p.Parent = services.Players table.insert(players, p)
	return p, root, h
end
local paid = {} -- what the tycoon would write down
new("BindableFunction", { Name = "TycoonShards", Invoke = function(_, p, n) paid[p.Name] = (paid[p.Name] or 0) + n return true end }).Parent = services.ServerStorage
-- CombatServer for real, without the dummies
local src = fs.readFile(DIR .. "CombatServer.server.luau"):gsub("for _, info in DUMMIES do task.spawn%(spawnDummy, info%) end", ";(workspace :: any).apply = applyHit")
luau.load(src, { debugName = "CombatServer", environment = env, injectGlobals = true })()
mt.__index = (function(old) return function(o, k)
	if k == "Clone" then return function() return new(o.ClassName, { Name = o.Name }) end end
	if k == "GetDescendants" then return o.GetChildren end
	if k == "PivotTo" then return function() end end
	return old(o, k)
end end)(mt.__index)
for _, n in { "BossCaveMesh", "ThunderDragon" } do new("Model", { Name = n }).Parent = services.ReplicatedStorage end
load("BossServer.server.luau")()
local boss = services.ReplicatedStorage:FindFirstChild("Boss")
local combat = services.ReplicatedStorage:FindFirstChild("Combat")
local function model() return workspace_:FindFirstChild("Грозовой дракон") end
local C = Data.CAVE.Position
local fails = 0
local function check(what, ok, extra) print(if ok then "ok  " else "FAIL", what, extra or "") if not ok then fails += 1 end end

local A, rootA, hA = join("A", C + V3.new(0, 3, 22)) -- stands still in front of the dragon
run(1)
run(Data.FIRST + Data.WARNING + 5)
check("scene is on for everybody", workspace_:GetAttribute("Cutscene") == true and workspace_:GetAttribute("BossState") == "enter")
workspace_.apply(A.Character, A.Character, hA, rootA, V3.xAxis, 1, "normal")
check("nobody is hurt during the scene", hA.Health == 100)
run(Data.FIRST + Data.WARNING + 14)
check("dragon is there after the scene", model() ~= nil and workspace_:GetAttribute("Cutscene") == nil)
local b = model() local bh, br = b:FindFirstChildOfClass("Humanoid"), b:FindFirstChild("HumanoidRootPart")
check("health for one player", bh.MaxHealth == Data.HEALTH, bh.MaxHealth)
local by = {}
hA.TakeDamage = function(_, d) by[d] = (by[d] or 0) + 1 end
local t0 = now run(now + 60)
local total = 0 for d, n in by do total += d * n end
print("standing still 60 s:", total, "damage", by)
check("standing still is deadly", total > 150)
-- dodging: leaves every danger in time (walk speed 16), jumps over the ring
by = {}
local goal, ring = nil, nil
boss.on = function(what, a, yaw)
	if what == "mark" then for _, p in a do if (p - rootA.Position * V3.new(1, 0, 1)).Magnitude < 8 then goal = CF.Angles(0, 0, 0) end end end
	if what == "attack" and a == "ring" then ring = now end
end
local angle, radius = 0, 26
local prev = now
local function dodge(t)
	local dt = t - prev prev = t
	angle += 16 / radius * dt
	local y = 3
	if ring then
		local at = ring + Data.ATTACKS.ring.wind + (radius - Data.ATTACKS.ring.from) / Data.ATTACKS.ring.speed
		local k = (t - at + 0.36) / 0.72 -- jump: 7 studs, 0.72 s
		if k > 0 and k < 1 then y = 3 + 7 * 4 * k * (1 - k) end
	end
	rootA.CFrame = CF.new(C.X + math.sin(angle) * radius, y, C.Z + math.cos(angle) * radius)
	rootA.AssemblyLinearVelocity = V3.new(math.cos(angle), 0, -math.sin(angle)) * 16
end
run(now + 60, dodge)
local moved = 0 for d, n in by do moved += d * n end
print("running round 60 s:", moved, "damage", by)
check("running helps a lot", moved < total * 0.6)
-- player hits the boss
local B, rootB, hB = join("B", C + V3.new(5, 3, 20)) hB.TakeDamage = function() end
bh.Health = 450 run(now + 7)
check("second player: more health, same part", bh.MaxHealth == Data.HEALTH + Data.MORE and math.abs(bh.Health / bh.MaxHealth - 0.5) < 0.02, bh.Health)
br.Anchored = true
for _, kind in { "ice", "dragon", "atom", "normal" } do workspace_.apply(B.Character, b, bh, br, V3.zAxis, 4, kind) end
check("boss cannot be stunned, frozen or thrown", not b:GetAttribute("Stunned") and br.AssemblyLinearVelocity.Magnitude == 0 and not bh.PlatformStand and br.Anchored)
local last = combat.log[#combat.log] for _, l in combat.log do if l[2] == "hit" and l[3].target == b then last = l[3] end end
check("hit is shown on its skin", math.abs(((last.position - C) * V3.new(1, 0, 1)).Magnitude - Data.BODY) < 0.1, tostring(last.position))
bh.Health = 500 run(now + 7) check("rage", b:GetAttribute("Rage") == true)
-- alone: heals
rootA.CFrame, rootB.CFrame = CF.new(0, 3, 0), CF.new(0, 3, 0) run(now + 24)
check("heals when left alone", bh.Health == Data.HEALTH, bh.Health)
rootA.CFrame = CF.new(C + V3.new(0, 3, 22)) run(now + 2)
workspace_.apply(A.Character, b, bh, br, V3.zAxis, 1, "normal") -- one blow against four of the other
local C_ = join("C", C + V3.new(9, 3, 20)) -- only looks on
bh:TakeDamage(5000) run(now + 6)
check("leaves after defeat", model() == nil and workspace_:GetAttribute("BossState") == nil)
check("shards for both who struck it, more for the better one, none for the one who looked on", paid.A == 5 and paid.B == 7 and paid.C == nil, `{paid.A} {paid.B} {paid.C}`)
check("no kills or coins for it", A:GetAttribute("Kills") == nil and B:GetAttribute("Kills") == nil)
local wins = 0 for _, l in boss.log do if l[2] == "leave" and l[3] == true then wins += 1 end end check("players hear that it is beaten", wins == 1)
local when = now rootA.CFrame, rootB.CFrame = CF.new(0, 3, 0), CF.new(0, 3, 0)
run(now + Data.AGAIN + Data.WARNING + 14) check("comes again", model() ~= nil)
run(now + Data.STAY + 10) check("goes away if nobody comes", model() == nil)
check("then nobody gets anything", paid.A == 5 and paid.B == 7)
-- called and sent away by the owner of the game (AdminServer)
run(now + 20)
check("it does not come by itself so soon", workspace_:GetAttribute("Event") == nil and model() == nil)
workspace_:SetAttribute("Call", "dragon")
run(now + Data.WARNING + 14)
check("comes when it is called", model() ~= nil and workspace_:GetAttribute("Call") == nil and workspace_:GetAttribute("Event") == "dragon")
workspace_:SetAttribute("Dismiss", true)
run(now + 12)
check("sent away", model() == nil and workspace_:GetAttribute("Event") == nil and workspace_:GetAttribute("Dismiss") == nil)
workspace_:SetAttribute("Call", "dragon")
run(now + 1)
workspace_:SetAttribute("Dismiss", true)
run(now + Data.WARNING + 14)
check("called off before it is here", model() == nil and workspace_:GetAttribute("Event") == nil)
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
