-- What the player sees and presses, on phones, a tablet and computers: nothing lies on top of something else, nothing covers the hero, everything can be read. From aura/:
--   lune run tests/screen.luau SCREEN [DUMP.json]      (the names of the screens are in layout.luau, PLACE as in abilities.luau)
-- With DUMP the pictures of five moments are described in a file, for drawing them without Studio.
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim, Layout = require("./sim"), require("./layout")
local V3, CF = R.Vector3, R.CFrame
local screen = Layout.SCREENS[process.args[1] or "pro"]
local place = R.deserializePlace(fs.readFile(process.env.PLACE or "/tmp/place/ready.rbxl"))
local storage = Sim.game:GetService("ReplicatedStorage")
for _, name in { "IceLance", "DragonHead", "Shapes" } do Sim.import(place:GetService("ReplicatedStorage"):FindFirstChild(name), storage) end
for _, name in { "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do
	local mesh = Sim.new("MeshPart")
	mesh.Name = name
	mesh.Parent = storage
end
Sim.modules()
Sim.floor = 0.5
Layout.install(Sim, screen)

local fails = 0
local function check(what: string, ok: any, extra: any?)
	if ok then return end
	print("FAIL", what, extra or "")
	fails += 1
end
if process.args[2] then -- the pictures are drawn elsewhere
	local Icons = Sim.module("client", "HeroIcons")
	Icons.icon = function(frame, kind, slot) frame:SetAttribute("Icon", `{kind}_{slot}`) end
	Icons.other = function(frame, name) frame:SetAttribute("Icon", `other_{name}`) end
	Icons.badge = function(frame, kind) frame:SetAttribute("Icon", `{kind}_ult`) end
	Icons.face = function(frame, kind) frame:SetAttribute("Icon", `face_{kind}`) end
end

local Heroes, Data = Sim.module("server", "HeroData"), Sim.module("server", "TycoonData")
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
Sim.saves.p1 = { coins = 0, items = { "gen1", "gen2" }, settings = { step = 99 }, daily = { day = os.time() // 86400 - 1, row = 3, date = os.time() // 86400, done = { 2, 1, 0 }, wins = 134, hill = 5230, bosses = 12 }, time = 0 }
local player, spawnBody = Sim.join("Hero", CF.new(0, 3.5, 0))
local hero = spawnBody()
local root = hero:FindFirstChild("HumanoidRootPart")
Sim.start("client", "EntryClient.client.luau")
Sim.start("client", "CombatClient.client.luau")
Sim.start("client", "TycoonClient.client.luau")
for _, side in { "server", "client" } do for i, good in Sim.module(side, "ShopData").GOODS do good.id = 100 + i end end -- as if everything were on sale
Sim.start("client", "ShopClient.client.luau")
Sim.boards.Best_wins, Sim.boards.Best_hill, Sim.boards.Best_bosses = {}, {}, {}
for i = 1, 24 do
	Sim.boards.Best_wins[tostring(100 + i)], Sim.boards.Best_hill[tostring(200 + i)], Sim.boards.Best_bosses[tostring(300 + i)] = 12000 // i, 400000 // i, 90 // i
end
Sim.start("server", "DailyServer.server.luau")
Sim.start("server", "PromoServer.server.luau")
Sim.start("client", "DailyClient.client.luau")
Sim.start("client", "PetMenu.client.luau")
Sim.start("client", "RebirthClient.client.luau")
local Lang = Sim.module("client", "Lang")
local english = process.env.LOCALE ~= nil and process.env.LOCALE ~= "ru-ru" -- LOCALE=en-us: everything has to be English
Sim.start("client", "LangClient.client.luau")
Sim.start("client", "ShiftLock.client.luau")
Sim.look = function() return CF.new(root.CFrame.Position + V3.new(0, 1.5, 0)) * CF.Angles(-0.2, 0, 0) * CF.new(0, 0, 12.5) end
local home = player:FindFirstChild("PlayerGui")
local function settle(time: number)
	Sim.advance(time / 2)
	Layout.changed(home)
	Sim.advance(time / 2)
end
settle(3)
for _, text in Sim.errors do check("no errors at the start", false, text) end

-- Everything visible with its place ---------------------------------------------------------------------------------------
local SMALL = math.min(screen.w, screen.h) <= 500
local LETTER = 0.74 -- of the height, on average: nearly everything is written in capitals
local function shown(o: any): string return if o:IsA("TextBox") and o.Text == "" then o.PlaceholderText else o.Text end
local function words(o: any, r: any): (number, number, number, number) -- about where the letters are: Gotham Black, wrapped at the edge of the label
	local size = o.TextSize * r.k
	local wide, lines = 0, 0
	for _, line in string.split(shown(o), "\n") do
		local long = 0
		lines += 1
		for word in string.gmatch(line, "%S+") do
			local more = utf8.len(word) * size * LETTER
			if o.TextWrapped and long > 0 and long + size * 0.3 + more > r.w then
				lines += 1
				long = more
			else
				long += more + (if long > 0 then size * 0.3 else 0)
			end
			wide = math.max(wide, long)
		end
	end
	if o.TextTruncate ~= R.Enum.TextTruncate.None then wide = math.min(wide, r.w) end
	local high = lines * size * 1.05
	local x = if o.TextXAlignment == R.Enum.TextXAlignment.Left then r.x elseif o.TextXAlignment == R.Enum.TextXAlignment.Right then r.x + r.w - wide else r.x + (r.w - wide) / 2
	local y = if o.TextYAlignment == R.Enum.TextYAlignment.Top then r.y elseif o.TextYAlignment == R.Enum.TextYAlignment.Bottom then r.y + r.h - high else r.y + (r.h - high) / 2
	return x, y, wide, high
end
local function over(ax, ay, aw, ah, bx, by, bw, bh): boolean return ax < bx + bw - 0.5 and bx < ax + aw - 0.5 and ay < by + bh - 0.5 and by < ay + ah - 0.5 end
local function look(moment: string, body: boolean)
	local buttons, texts, hidden = {}, {}, 0
	local modal = if home:FindFirstChild("TrialDark") and home:FindFirstChild("TrialDark").Enabled then "TrialDark" elseif home:FindFirstChild("EntryGui") then "EntryGui" elseif home:FindFirstChild("HeroMenu").Enabled then "HeroMenu" elseif home:FindFirstChild("AdminMenu") and home:FindFirstChild("AdminMenu").Enabled then "AdminMenu" elseif home:FindFirstChild("ShopMenu").Enabled then "ShopMenu" elseif home:FindFirstChild("PetMenu").Enabled then "PetMenu" elseif home:FindFirstChild("GiftMenu").Enabled then "GiftMenu" elseif home:FindFirstChild("RebirthMenu").Enabled then "RebirthMenu" else nil
	for _, o in home:GetDescendants() do
		if not o:IsA("GuiObject") or not Layout.visible(o) then continue end
		local g = o:FindFirstAncestorOfClass("ScreenGui")
		if (if modal then g.Name ~= modal else g.Name == "HeroMenu" or g.Name == "AdminMenu" or g.Name == "ShopMenu" or g.Name == "GiftMenu" or g.Name == "PetMenu" or g.Name == "RebirthMenu") then continue end
		local r = Layout.rect(o)
		if o:IsA("GuiButton") and r.w * r.h > 0.4 * screen.w * screen.h then continue end -- the dark curtain behind the menu
		local window = o:FindFirstAncestorOfClass("ScrollingFrame")
		local w = window and Layout.rect(window)
		if w and (r.y + r.h > w.y + w.h + 1 or r.y < w.y - 1) then -- has to be scrolled to
			if o:IsA("GuiButton") or (o:IsA("TextLabel") and o.Text ~= "") then hidden += 1 end
			continue
		end
		if o:IsA("GuiButton") or o:IsA("TextBox") then
			local corner = o:FindFirstChildOfClass("UICorner")
			table.insert(buttons, { o = o, r = r, round = corner ~= nil and corner.CornerRadius.Scale >= 0.5 })
		end
		if (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and shown(o) ~= "" and o.TextTransparency < 0.9 then
			local x, y, w, h = words(o, r)
			if o:IsA("TextButton") then check(`{moment}: "{o.Text}" fits into its button`, w <= r.w - 6 and h <= r.h - 2, `{w // 1}x{h // 1} in {r.w // 1}x{r.h // 1}`) end
			if english then check(`{moment}: "{o.Text}" is English`, modal == "AdminMenu" or not Lang.russian(shown(o))) end
			table.insert(texts, { o = o, x = x, y = y, w = w, h = h, r = r })
		end
	end
	local jump = screen.jump
	local jx, jy = if jump then screen.w - screen.right - jump[1] else 0, if jump then screen.h - jump[2] else 0
	for i, a in buttons do
		local r = a.r
		check(`{moment}: {a.o:GetFullName()} is on the screen`, (r.x >= screen.left - 1 and r.x + r.w <= screen.w - screen.right + 1 and r.y >= screen.top - 1 and r.y + r.h <= screen.h + 1), `{r.x // 1} {r.y // 1} {r.w // 1} {r.h // 1}`)
		if screen.touch then check(`{moment}: {a.o.Name} is big enough for a finger`, math.min(r.w, r.h) >= 32, r.w // 1) end
		if not modal then
			check(`{moment}: {a.o.Name} is clear of Roblox's own buttons`, not over(r.x, r.y, r.w, r.h, screen.left, screen.top, screen.icons, screen.bar - 4))
			if jump then check(`{moment}: {a.o.Name} is clear of the jump button`, math.sqrt((r.x + r.w / 2 - jx) ^ 2 + (r.y + r.h / 2 - jy) ^ 2) >= jump[3] + r.w / 2 + 2) end
			if body then -- the player's own hero, seen from the usual distance
				local x, y, w, h = screen.w / 2 - 0.1 * screen.h, screen.h * 0.44, 0.2 * screen.h, 0.4 * screen.h
				check(`{moment}: {a.o.Name} does not cover the hero`, not over(r.x, r.y, r.w, r.h, x, y, w, h), `{(r.x + r.w - x) // 1} over`)
			end
		end
		for j = i + 1, #buttons do
			local b = buttons[j].r
			local clear = if a.round and buttons[j].round
				then math.sqrt((r.x + r.w / 2 - b.x - b.w / 2) ^ 2 + (r.y + r.h / 2 - b.y - b.h / 2) ^ 2) >= (r.w + b.w) / 2 + 2
				else not over(r.x, r.y, r.w, r.h, b.x, b.y, b.w, b.h)
			check(`{moment}: {a.o.Name} and {buttons[j].o.Name} do not touch`, clear)
		end
	end
	check(`{moment}: everything is there without scrolling`, hidden == 0 or moment == "gifts, best", `{hidden} hidden`)
	for i, a in texts do
		check(`{moment}: "{a.o.Text}" is clear of Roblox's own buttons`, not over(a.x, a.y, a.w, a.h, screen.left + 14, screen.top + 10, screen.icons - 14, screen.bar - 14))
		for j = i + 1, #texts do
			local b = texts[j]
			if b.o:IsDescendantOf(a.o) or a.o:FindFirstAncestorOfClass("ScrollingFrame") ~= b.o:FindFirstAncestorOfClass("ScrollingFrame") then continue end
			check(`{moment}: "{shown(a.o)}" and "{shown(b.o)}" do not cover each other`, not over(a.x, a.y, a.w, a.h, b.x, b.y, b.w, b.h))
		end
		if a.o:IsA("TextLabel") then
			for _, b in buttons do
				if a.o:IsDescendantOf(b.o) then continue end
				check(`{moment}: "{a.o.Text}" does not lie on the button {b.o.Name}`, not over(a.x, a.y, a.w, a.h, b.r.x, b.r.y, b.r.w, b.r.h))
			end
		end
	end
end

-- For drawing -----------------------------------------------------------------------------------------------------------------
local moments = {}
local function hex(c: any): string return string.format("#%02x%02x%02x", c.R * 255 // 1, c.G * 255 // 1, c.B * 255 // 1) end
local function dump(name: string)
	if not process.args[2] then return end
	local list, order = {}, 0
	local function walk(o: any, g: any, clip: any)
		for _, c in o:GetChildren() do
			if not c:IsA("GuiObject") or not c.Visible then continue end
			order += 1
			local r = Layout.rect(c)
			local item: any = { x = r.x, y = r.y, w = r.w, h = r.h, k = r.k, z = c.ZIndex, d = g.DisplayOrder, n = order, back = hex(c.BackgroundColor3), clear = c.BackgroundTransparency, clip = clip, icon = c:GetAttribute("Icon") or (if c:IsA("ViewportFrame") then c.Parent.Name .. (if c.ImageColor3.R < 0.5 then "_off" else "") else nil), turn = c.Rotation, name = c.Name }
			local corner, fill = c:FindFirstChildOfClass("UICorner"), c:FindFirstChildOfClass("UIGradient")
			if corner then item.round = corner.CornerRadius.Scale * math.min(r.w, r.h) + corner.CornerRadius.Offset * r.k end
			if fill then
				local keys = fill.Color.Keypoints
				item.from, item.to, item.angle = hex(keys[1].Value), hex(keys[#keys].Value), fill.Rotation
				local fade = {}
				for _, key in fill.Transparency.Keypoints do table.insert(fade, { key.Time, key.Value }) end
				if #fade > 2 then item.fade = fade end
			end
			local isText = c:IsA("TextLabel") or c:IsA("TextButton") or c:IsA("TextBox")
			for _, line in c:GetChildren() do
				if not line:IsA("UIStroke") then continue end
				local s = { hex(line.Color), line.Thickness * r.k, line.Transparency }
				if isText and line.ApplyStrokeMode == R.Enum.ApplyStrokeMode.Contextual then item.ink = s else item.edge = s end
			end
			if isText then
				item.text, item.size, item.color, item.faint = shown(c), c.TextSize * r.k, hex(if c:IsA("TextBox") and c.Text == "" then c.PlaceholderColor3 else c.TextColor3), c.TextTransparency
				item.ax, item.ay, item.wrap = c.TextXAlignment.Name, c.TextYAlignment.Name, c.TextWrapped
				if c.TextStrokeTransparency < 1 then item.ink = { hex(c.TextStrokeColor3), 1, c.TextStrokeTransparency } end
			end
			if c:IsA("ImageLabel") and c.Image ~= "" then
				local from, size = c.ImageRectOffset, c.ImageRectSize
				item.image, item.tint, item.dim, item.rect = c.Image, hex(c.ImageColor3), c.ImageTransparency, { from.X, from.Y, size.X, size.Y }
				if c.ScaleType == R.Enum.ScaleType.Slice then item.slice, item.sliceK = { c.SliceCenter.Min.X, c.SliceCenter.Min.Y, c.SliceCenter.Max.X, c.SliceCenter.Max.Y }, c.SliceScale end
			end
			table.insert(list, item)
			local inner = clip
			if c.ClipsDescendants then
				inner = { math.max(r.x, if clip then clip[1] else -1e4), math.max(r.y, if clip then clip[2] else -1e4), math.min(r.x + r.w, if clip then clip[3] else 1e4), math.min(r.y + r.h, if clip then clip[4] else 1e4) }
			end
			walk(c, g, inner)
		end
	end
	for _, g in home:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then walk(g, g, nil) end end
	table.insert(moments, { name = name, list = list })
end
local function moment(name: string, body: boolean?)
	Layout.changed(home)
	look(name, body == true)
	dump(name)
end

-- The moments ------------------------------------------------------------------------------------------------------------------
settle(0.5)
moment("parade")
settle(10)
moment("entrance")
home:FindFirstChild("EntryGui"):FindFirstChild("Choice"):FindFirstChild("demon").Activated:Fire()
settle(1.5)
moment("entrance, a dear hero")
player:SetAttribute("Shards", 640)
home:FindFirstChild("EntryGui"):FindFirstChild("Choice"):FindFirstChild("void").Activated:Fire()
settle(1.5)
moment("entrance, the thief")
player:SetAttribute("Hero", "ice")
settle(3)
player:SetAttribute("Hero", nil) -- the owner of the game lets him begin again
settle(1)
moment("beginning again")
local combat, tycoon = storage:FindFirstChild("Combat"), storage:FindFirstChild("Tycoon")
for _, kind in Heroes.order do player:SetAttribute("Own_" .. kind, true) end
player:SetAttribute("Coins", 1234567)
settle(1)
moment("choosing")
player:SetAttribute("Hero", process.env.HERO or "ice")
for _, slot in Heroes.SLOTS do player:SetAttribute("Has_" .. slot, true) end
player:SetAttribute("Ult", 100)
settle(3)
moment("playing", true)
player:SetAttribute("Income", 5200)
home:FindFirstChild("TycoonGui"):FindFirstChild("Purse"):FindFirstChild("ShopButton").Activated:Fire()
settle(1)
moment("shop")
home:FindFirstChild("ShopMenu").Enabled = false
player:SetAttribute("Menu", nil)
settle(0.5)
-- The rewards: the window comes by itself because today's is still there
settle(8)
local gifts = home:FindFirstChild("GiftMenu")
check("the window of the rewards has opened by itself", gifts.Enabled and player:GetAttribute("Menu") == "GiftMenu")
moment("gifts, days")
gifts:FindFirstChild("Claim", true).Activated:Fire()
settle(1)
check("taken with the button", player:GetAttribute("DayReady") == false and player:GetAttribute("DayRow") == 4 and player:GetAttribute("Shards") > 0)
moment("gifts, taken")
gifts:FindFirstChild("quests", true).Activated:Fire()
settle(1)
moment("gifts, quests")
gifts:FindFirstChild("best", true).Activated:Fire()
settle(1)
check("the table is filled", gifts:FindFirstChild("Line1", true) ~= nil)
moment("gifts, best")
gifts:FindFirstChild("code", true).Activated:Fire()
settle(1)
moment("gifts, code")
gifts:FindFirstChild("Code", true).Text = "wrong2026"
gifts:FindFirstChild("Send", true).Activated:Fire()
settle(1)
moment("gifts, wrong code")
Sim.saves.codes = { NEWYEAR2027 = { shards = 50, ends = 0 } }
settle(6)
gifts:FindFirstChild("Code", true).Text = "newyear2027"
gifts:FindFirstChild("Send", true).Activated:Fire()
settle(1)
check("the code has brought shards", string.find(gifts:FindFirstChild("Note", true).Text, "+50", 1, true) ~= nil, gifts:FindFirstChild("Note", true).Text)
moment("gifts, good code")
gifts:FindFirstChild("Close", true).Activated:Fire()
settle(1)
check("closed", not gifts.Enabled and player:GetAttribute("Menu") == nil)
moment("after the gifts", true)
home:FindFirstChild("GiftButtons"):FindFirstChild("GiftButton").Activated:Fire()
settle(1)
check("the button opens it", gifts.Enabled)
gifts:FindFirstChild("Close", true).Activated:Fire()
settle(1)
player:SetAttribute("Pets", "ice:2,wind:5,demon:1")
player:SetAttribute("Pet", "ice")
player:SetAttribute("Shards", 60)
home:FindFirstChild("PetButton"):FindFirstChild("PetButton").Activated:Fire()
settle(1)
moment("pets")
home:FindFirstChild("PetMenu").Enabled = false
player:SetAttribute("Menu", nil)
settle(0.5)
tycoon:FireAllClients("bought", "ult")
settle(1)
moment("message", true)
settle(5)
do -- the thief with a power in his hand, and his card in the menu
	local tags = Sim.game:GetService("CollectionService")
	local before = Heroes.modeOf(hero)
	if before ~= "normal" then tags:RemoveTag(hero, Heroes.list[before].tag) end
	tags:AddTag(hero, Heroes.list.void.tag)
	settle(0.5)
	moment("thief, nothing taken", true)
	hero:SetAttribute("StolenEnds", Sim.workspace:GetServerTimeNow() + 17)
	hero:SetAttribute("Stolen", "dragon_five")
	settle(1)
	moment("thief", true)
	player:SetAttribute("Set_gift", 2) -- reborn: the seventh button, here together with that of the thief
	player:SetAttribute("Rebirths", 3)
	settle(1)
	moment("thief, reborn", true)
	hero:SetAttribute("Stolen", nil)
	tags:RemoveTag(hero, Heroes.list.void.tag)
	if before ~= "normal" then tags:AddTag(hero, Heroes.list[before].tag) end
	player:SetAttribute("Own_void", nil)
	home:FindFirstChild("HeroButtons"):FindFirstChild("HeroButton").Activated:Fire()
	settle(0.5)
	home:FindFirstChild("HeroMenu"):FindFirstChild("void", true).Activated:Fire()
	settle(0.5)
	moment("menu, the thief")
	home:FindFirstChild("HeroButtons"):FindFirstChild("HeroButton").Activated:Fire()
	settle(0.5)
end

-- Rebirth: the window of the altar, the gifts in the settings, the words after it
for _, count in { 0, 3 } do -- the first time, and when no new gift is left
	player:SetAttribute("Rebirths", count)
	tycoon:FireAllClients("altar")
	settle(1)
	moment(`rebirth {count}`)
	home:FindFirstChild("RebirthMenu"):FindFirstChild("Go", true).Activated:Fire()
	settle(0.5)
	moment(`rebirth {count}, sure`)
	home:FindFirstChild("RebirthMenu"):FindFirstChild("Later", true).Activated:Fire()
	settle(0.5)
end
home:FindFirstChild("HeroButtons"):FindFirstChild("SettingsButton").Activated:Fire()
settle(0.5)
dump("settings, reborn") -- a box over the picture, it covers what is behind it
home:FindFirstChild("HeroButtons"):FindFirstChild("SettingsButton").Activated:Fire()
tycoon:FireAllClients("rebirth", { who = player, count = 3 })
settle(1.5)
moment("reborn", true)
settle(5)

-- The first minutes: the trial, the dark moment, the tasks
local trial = Sim.new("RemoteEvent")
trial.Name = "Trial"
trial.Parent = storage
Sim.start("client", "TrialClient.client.luau")
player:SetAttribute("Trial", 1)
settle(0.3)
trial:FireAllClients("begin")
settle(1)
moment("trial", true)
trial:FireAllClients("ult")
settle(1)
moment("trial, ultimate", true)
trial:FireAllClients("over")
settle(1.6)
moment("powers gone")
player:SetAttribute("Trial", nil)
settle(4)
player:SetAttribute("Task", 5)
settle(1)
moment("task", true)
tycoon:FireAllClients("task", { coins = 120 })
settle(2.2)
moment("task done", true)
settle(4)
player:SetAttribute("Task", nil)
local Bar = Sim.module("client", "BossUi")
local set = Bar.bar("ВЛАДЫКА ЗАТМЕНИЯ", R.Color3.new(1, 0.8, 0.9), R.Color3.new(1, 0.2, 0.5), R.Color3.new(1, 0.1, 0.1))
local other = Bar.bar("ГРОЗОВОЙ ДРАКОН", R.Color3.new(0.8, 0.9, 1), R.Color3.new(0.4, 0.6, 1), R.Color3.new(0.7, 0.4, 1))
other(0.4, false)
set(0.7, false)
other(nil)
Bar.say("Небо темнеет… Приближается затмение!", 4, R.Color3.new(1, 0.7, 0.8))
settle(1)
moment("boss", true)
settle(6)

-- The events for everybody (EventClient)
set(nil)
local W = Sim.workspace
local happening = Sim.new("RemoteEvent")
happening.Name = "Event"
happening.Parent = storage
player:SetAttribute("Entering", nil)
Sim.start("client", "EventClient.client.luau")
for _, kind in { "rain", "double", "teams" } do
	W:SetAttribute("EventEnds", W:GetServerTimeNow() + 8)
	W:SetAttribute("Event", kind)
	if kind == "teams" then player:SetAttribute("EventSide", "Blue") end
	settle(1)
	moment(`event {kind}, soon`, true)
	W:SetAttribute("EventEnds", W:GetServerTimeNow() + 79)
	W:SetAttribute("EventLive", true)
	W:SetAttribute("ScoreRed", 35)
	W:SetAttribute("ScoreBlue", 128)
	settle(4)
	moment(`event {kind}`, true)
	W:SetAttribute("EventLive", nil)
	if kind == "teams" then
		W:SetAttribute("EventOver", true)
		happening:FireAllClients("result", "Red", 123456)
		settle(1)
		moment("event teams, result", true)
	end
	W:SetAttribute("Event", nil)
	W:SetAttribute("EventOver", nil)
	settle(5)
end
player:SetAttribute("EventSide", nil)
set(0.7, false)

-- The owner of the game has one more button and one more window
Sim.start("server", "AdminServer.server.luau")
Sim.start("client", "AdminClient.client.luau")
local friend, friendBody = Sim.join("Tvoy_Luchshiy_Drug_1", CF.new(9, 3.5, 0), nil, 2)
friendBody()
settle(2)
friend:SetAttribute("Coins", 987654321012)
moment("owner playing", true)
tycoon:FireAllClients("bought", "ult")
settle(1)
moment("owner message", true)
settle(5)
home:FindFirstChild("AdminButton"):FindFirstChild("AdminButton").Activated:Fire()
settle(1)
moment("owner menu")
local admin = home:FindFirstChild("AdminMenu")
admin:FindFirstChild("give", true).Activated:Fire()
settle(0.5)
moment("owner menu, purchases")
admin:FindFirstChild("rule", true).Activated:Fire()
settle(0.5)
moment("owner menu, rule")
admin:FindFirstChild("restart", true).Activated:Fire()
moment("owner menu, sure?")
Sim.saves.codes = { NEWYEAR2027 = { shards = 50, ends = 0 }, TIKTOK = { shards = 25, ends = os.time() + 6 * 86400 }, WWWWWWWWWWWWWWWW = { shards = 1000, ends = 5 } }
settle(60)
admin:FindFirstChild("codes", true).Activated:Fire()
settle(1)
check("the codes are there", admin:FindFirstChild("Code3", true) ~= nil)
moment("owner menu, codes")
admin:FindFirstChild("rule", true).Activated:Fire()
settle(0.5)
storage:FindFirstChild("Admin"):FireAllClients("Tvoy_Luchshiy_Drug_1: сейчас нет в игре, подожди пару секунд", false)
admin:FindFirstChild("Player", true).Activated:Fire()
settle(0.5)
moment("owner menu for a friend")

if process.args[2] then fs.writeFile(process.args[2], serde.encode("json", { screen = screen, moments = moments })) end
for _, e in Sim.errors do print("ERROR", e) fails += 1 end
print(process.args[1] or "pro", if fails == 0 then "ALL PASSED" else fails .. " FAILED")
