-- The names over the heads of the others (NameTags): five shadows in one place, their names never lie on each other. Run from aura/:
--   lune run tests/names.luau
local process, R = require("@lune/process"), require("@lune/roblox")
local Sim = require("./sim")
local V3, CF, Enum = R.Vector3, R.CFrame, R.Enum
local workspace = Sim.workspace
Sim.shapes()
Sim.modules()
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, if extra == nil then "" else extra)
	if not ok then fails += 1 end
end
local player, spawnBody = Sim.join("Me", CF.new(0, 3.5, 0))
local own = spawnBody()
Sim.look = function() return CF.lookAt(V3.new(0, 8, 14), V3.new(0, 3, -10)) end
workspace.CurrentCamera.ViewportSize = R.Vector2.new(874, 402)
Sim.start("client", "NameTags.client.luau")
local all = {}
for i = 1, 5 do
	local _, body = Sim.join("Rival" .. i, CF.new(i * 0.6, 3.5, -10 - i * 1.5), nil, 10 + i)
	table.insert(all, body())
end
Sim.advance(1)
local function tag(body: any): any return body:FindFirstChild("HumanoidRootPart"):FindFirstChild("NameTag") end
check("everybody else has a name, he himself has none", tag(own) == nil and tag(all[1]) ~= nil and tag(all[5]) ~= nil and tag(all[1]):FindFirstChild("Who").Text == "Rival1")
local human = all[1]:FindFirstChildOfClass("Humanoid")
check("Roblox's own is off", human.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None)
local function apart(): (boolean, number)
	local list = {}
	for _, body in all do
		local t = tag(body)
		if t.Enabled and t:FindFirstChild("Who").Visible then
			local at = workspace.CurrentCamera:WorldToViewportPoint(body:FindFirstChild("HumanoidRootPart").Position + V3.new(0, 3.1, 0))
			table.insert(list, { at.X, at.Y - (t.SizeOffset.Y - 0.5) * 26 })
		end
	end
	for i, a in list do for j = i + 1, #list do if math.abs(a[1] - list[j][1]) < 100 and math.abs(a[2] - list[j][2]) < 23 then return false, #list end end end
	return true, #list
end
local good, n = apart()
check("no name lies on another", good and n >= 3, n)
human.Health = 30
check("the life shrinks", math.abs(tag(all[1]):FindFirstChild("Fill", true).Size.X.Scale - 0.3) < 0.01)
workspace:SetAttribute("Cutscene", true)
Sim.advance(0.3)
check("none in a film", not tag(all[1]).Enabled)
workspace:SetAttribute("Cutscene", nil)
local back = Sim.module("client", "UltScene").hush(human)
Sim.advance(0.3)
check("hidden when a power asks for it", not tag(all[1]).Enabled and tag(all[2]).Enabled)
back()
Sim.advance(0.3)
check("and there again", tag(all[1]).Enabled)
human.Health = 0
Sim.advance(0.3)
check("the dead have none", not tag(all[1]).Enabled)
for _, e in Sim.errors do print("ERROR", e) fails += 1 end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
