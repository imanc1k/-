-- The opening of an egg, and the pets on the move, with the real scripts, as a file for the viewer in the project files (pitomtsy/novye/tools: film.mjs, needs three.js). From aura/:
--   PLACE=... lune run tests/hatch_film.luau OUT.json KIND [coin|shard] [SCREEN]     or     walk OUT.json
local process, R, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Sim, Layout = require("./sim"), require("./layout")
local storage = Sim.game:GetService("ReplicatedStorage")
local shapes = Sim.new("Folder")
shapes.Name, shapes.Parent = "Shapes", storage
local raw = buffer.fromstring(fs.readFile("models/pets.glb"))
local head = serde.decode("json", buffer.readstring(raw, 20, buffer.readu32(raw, 12)))
for _, node in head.nodes do
	local a = head.accessors[head.meshes[node.mesh + 1].primitives[1].attributes.POSITION + 1]
	local m = Sim.new("MeshPart")
	m.Name, m.Size, m.Parent = node.name, R.Vector3.new(a.max[1] - a.min[1], a.max[2] - a.min[2], a.max[3] - a.min[3]), shapes
end
local out, kind, egg = process.args[1], process.args[2], process.args[3] or "coin"
local screen = Layout.SCREENS[process.args[4] or "pro"]
Sim.modules()
Sim.floor = 0.5
Layout.install(Sim, screen)
local Pets = Sim.module("client", "PetData")
local function near(n: number): number return math.round(n * 10000) / 10000 end
local function piece(p: any): any
	local c = {}
	for i, v in { p.CFrame:GetComponents() } do c[i] = near(v) end
	return { n = p.Name, wedge = p.ClassName == "WedgePart" or nil, c = c, s = { near(p.Size.X), near(p.Size.Y), near(p.Size.Z) }, col = { p.Color.R, p.Color.G, p.Color.B }, t = p.Transparency }
end
local frames = {}
if kind == "walk" then -- all in a row: standing, setting off, running
	local bodies = {}
	for i, k in Pets.ORDER do bodies[i] = Pets.build(shapes, k) end
	for f = 0, 179 do
		local t, go = f / 30, math.clamp((f / 30 - 2.2) / 0.5, 0, 1)
		local parts = {}
		for i, b in bodies do
			local col, row = (i - 1) % 5, (i - 1) // 5
			for name, cf in Pets.pose(b, R.CFrame.new((2 - col) * 3.6 + row * -1.8 + 0.9, 0, row * -5.5) * R.CFrame.Angles(0, 0.45 + go * 0.5, 0), t + i * 1.37, go) do
				b.parts[name].CFrame = cf
				table.insert(parts, piece(b.parts[name]))
			end
		end
		table.insert(frames, parts)
	end
	fs.writeFile(out, serde.encode("json", { fps = 30, walk = true, frames = frames }))
	return
end
Sim.start("server", "CombatServer.server.luau")
Sim.saves.p1 = { coins = 90000, items = { "gen1", "gen2" }, pets = { ice = 2, poison = 1 }, pet = "poison", shards = 60, time = 0, settings = { step = 99 } }
for _, name in { "IceLance", "DragonHead", "CubeFrame", "VortexPale", "VortexMain", "VortexDeep" } do
	local m = Sim.new("MeshPart")
	m.Name, m.Parent = name, storage
end
Sim.start("server", "TycoonServer.server.luau")
local player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
player:SetAttribute("Hero", "dragon")
Sim.start("client", "TycoonClient.client.luau")
Sim.start("client", "PetMenu.client.luau")
Sim.look = function() return R.CFrame.new(0, 5, 14) end
Sim.advance(2)
player:SetAttribute("Entering", nil)
local menu = player.PlayerGui.PetMenu
player.PlayerGui.PetButton.PetButton.Activated:Fire()
Sim.advance(0.6)
local function rgb(c: any): any return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
local function frame()
	Layout.changed(player.PlayerGui)
	local list, n = {}, 0
	local function walk(o: any)
		for _, c in o:GetChildren() do
			if not c:IsA("GuiObject") or not c.Visible then continue end
			n += 1
			local r = Layout.rect(c)
			local item: any = { x = near(r.x), y = near(r.y), w = near(r.w), h = near(r.h), z = c.ZIndex, n = n, back = rgb(c.BackgroundColor3), clear = c.BackgroundTransparency, turn = c.Rotation }
			local fill, corner = c:FindFirstChildOfClass("UIGradient"), c:FindFirstChildOfClass("UICorner")
			if fill then
				local keys = fill.Color.Keypoints
				item.from, item.to, item.angle = rgb(keys[1].Value), rgb(keys[#keys].Value), fill.Rotation
			end
			if corner then item.round = corner.CornerRadius.Scale * math.min(r.w, r.h) + corner.CornerRadius.Offset * r.k end
			for _, line in c:GetChildren() do if line:IsA("UIStroke") then item[if line.ApplyStrokeMode == R.Enum.ApplyStrokeMode.Border then "edge" else "ink"] = { rgb(line.Color), line.Thickness * r.k } end end
			if c:IsA("TextLabel") or c:IsA("TextButton") then item.text, item.size, item.color, item.faint, item.ax, item.ay, item.wrap = c.Text, c.TextSize * r.k, rgb(c.TextColor3), c.TextTransparency, c.TextXAlignment.Name, c.TextYAlignment.Name, c.TextWrapped end
			if c:IsA("ImageLabel") then item.image, item.tint, item.faint = c.Image, rgb(c.ImageColor3), c.ImageTransparency end
			if c:IsA("ViewportFrame") then
				local parts, camera = {}, c.CurrentCamera
				for _, p in c:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, piece(p)) end end
				local m = {}
				for i, v in { camera.CFrame:GetComponents() } do m[i] = near(v) end
				item.view = { parts = parts, camera = m, fov = camera.FieldOfView, tint = rgb(c.ImageColor3), ambient = rgb(c.Ambient) }
			end
			table.insert(list, item)
			walk(c)
		end
	end
	walk(menu)
	table.insert(frames, list)
end
if kind == "window" then
	frame()
else
	storage.Tycoon:FireAllClients("hatched", { egg = egg, kind = kind, level = 1 })
	for _ = 1, 165 do
		Sim.advance(1 / 30)
		frame()
	end
end
fs.writeFile(out, serde.encode("json", { fps = 30, w = screen.w, h = screen.h, frames = frames }))
for _, e in Sim.errors do print("ERROR", e) end
