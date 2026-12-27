-- Every sound the game asks for exists, and every recording is cut sensibly. lune run tests/sounds.luau
local fs, luau = require("@lune/fs"), require("@lune/luau")
local Pack = luau.load(fs.readFile("roblox/SoundPack.shared.luau"))() :: any
local bad, asked = 0, 0
local function fail(text: string) bad += 1; print("BAD", text) end
for name, layers in Pack do
	for _, l in layers do
		if not (l[1] > 1e9 and l[2] >= 0 and l[3] - l[2] > 0.2 and l[4] > 0 and l[4] <= 3) then fail(name) end
	end
end
for _, file in fs.readDir("roblox") do
	if not string.find(file, "%.luau$") then continue end
	for line in string.gmatch(fs.readFile("roblox/" .. file), "[^\n]+") do
		local call = string.match(line, "%.sound%((.*)") -- the first string in the call that begins with a capital letter
		if call then
			for name in string.gmatch(call, '"(%u%l+%u?%a*)"') do
				if name == "Instance" then continue end
				asked += 1
				if not Pack[name] then fail(file .. ": " .. name) end
			end
		end
		for name in string.gmatch(line, '"(%u%l+%u%l+)", %d*%.?%d+, %d*%.?%d+%)') do -- noise(at, "Name", volume, speed) of the films
			if not Pack[name] then fail(file .. ": " .. name) end
		end
	end
end
print(asked, "calls,", bad, "bad")
if bad > 0 then error("sounds") end
