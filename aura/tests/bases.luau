-- The bases of all ten elements, complete: is every way free for a body, are the things where they belong, how many parts. Run from aura/:
--   lune run tests/bases.luau
local R = require("@lune/roblox")
local Sim = require("./sim")
local V3, CF = R.Vector3, R.CFrame
Sim.shapes()
Sim.modules()
local Data, Heroes, Shapes = Sim.module("server", "TycoonData"), Sim.module("server", "HeroData"), Sim.module("server", "BaseShapes")
local fails = 0
local function check(what: string, ok: any, extra: any?)
	if not ok then
		print("FAIL", what, extra or "")
		fails += 1
	end
end
local spots: { { any } } = {} -- where a body has to have room: name, x, height of the floor, z
for _, item in Data.ITEMS do table.insert(spots, { "pad of " .. item.id, item.pad[1], Data.high(item.pad[3]), item.pad[2], item.id }) end
table.insert(spots, { "vault", Data.COLLECT[1], 0, Data.COLLECT[2] })
local Hill = Sim.module("server", "HillData")
table.insert(spots, { "the pad of the shield", Hill.GUARD[1], 0, Hill.GUARD[2] })
for x = -4, 4, 4 do for z = -135, -28, 1.5 do table.insert(spots, { "road", x, 0, z }) end end
for level, s in Data.STAIRS do
	for k = 0, 10 do
		local t = k / 10
		table.insert(spots, { `stairs {level}`, s.foot[1] + (s.top[1] - s.foot[1]) * t, Data.high(level) + Data.LEVEL * t + 0.3, s.foot[2] + (s.top[2] - s.foot[2]) * t })
	end
end
for level = 1, #Data.STAIRS + 1 do table.insert(spots, { `portal {level}`, Data.PORTAL[1], Data.high(level) + 0.4, Data.PORTAL[2] }) end
table.insert(spots, { "the jump", 0, Data.high(4), -18.2 })
for z = 29.4, 42, 1.5 do table.insert(spots, { "round the house on the roof", -11.2, Data.high(4), z }) end
for _, kind in Heroes.order do
	local folder = Sim.new("Folder")
	local parts, shining, solid = 0, 0, {}
	for _, item in Data.ITEMS do
		local m = Sim.new("Model", folder)
		m.Name = item.id
		Shapes.build(kind, item.id, m, CF.new(item.x, Data.high(item.level), item.z))
		check(`{kind}: {item.id} stands`, #m:GetChildren() > 0)
		for _, p in m:GetChildren() do
			parts += 1
			if p.Material == R.Enum.Material.Neon then shining += 1 end
			local size, at = p.Size, p.CFrame.Position
			check(`{kind}: {item.id} has sound numbers`, size.X == size.X and size.X > 0 and size.X < 240 and at.X == at.X and math.abs(at.X) < 84 and math.abs(at.Z) < 154, `{size} {at}`)
			if p.CanCollide then table.insert(solid, { p = p, x = at.X, y = at.Y, z = at.Z, far = size.Magnitude / 2 + 1.3 }) end
		end
	end
	local told = {}
	for _, spot in spots do
		for _, high in { 1.2, 2.6, 4, 5 } do
			local point = V3.new(spot[2], spot[3] + high, spot[4])
			local x, y, z = point.X, point.Y, point.Z
			for _, body in solid do
				if math.abs(body.x - x) > body.far or math.abs(body.y - y) > body.far or math.abs(body.z - z) > body.far then continue end
				local p = body.p
				if p.Parent.Name == spot[5] then continue end -- the thing itself comes when it is paid
				local at = p.CFrame:PointToObjectSpace(point)
				local round = p.Shape == R.Enum.PartType.Cylinder -- they lie: x is upwards
				local s = p.Size / 2 + (if round then V3.new(0, 0.9, 0.9) else V3.new(0.9, 0, 0.9))
				if math.abs(at.X) > s.X or math.abs(at.Y) > s.Y or math.abs(at.Z) > s.Z then continue end
				if p.Shape == R.Enum.PartType.Ball and at.Magnitude > p.Size.X / 2 + 0.9 then continue end
				if round and math.sqrt(at.Y ^ 2 + at.Z ^ 2) > p.Size.Y / 2 + 0.9 then continue end
				local line = `{kind}: {spot[1]} is blocked by {p.Parent.Name}`
				if not told[line] then check(line, false, `at {point}`) end
				told[line] = true
			end
		end
	end
	check(`{kind} has its own names`, Data.name(Data.byId.pagoda, kind) ~= Data.byId.pagoda.name)
	check(`{kind}: not too many parts`, parts < 3000, parts)
	check(`{kind}: only a few things shine`, shining < 130, shining) -- it was hundreds, and looked cheap
	print(`{kind}: {parts} parts, {shining} shine`)
	folder:Destroy()
end
print(if fails == 0 then "ok   ALL PASSED" else fails .. " FAILED")
