-- Is there an English line for every Russian text of the game (the menu of the owner stays Russian)? Run from aura/:  lune run tests/lang.luau
local fs = require("@lune/fs")
local Sim = require("./sim")
Sim.shapes()
Sim.modules()
local Lang = Sim.module("client", "Lang")
local missing, seen = 0, { ["сохранение ещё загружается"] = true, ["Открыта УЛЬТА7! Бей врагов, чтобы её зарядить"] = true } -- for the owner; put together without the gap
for line, right in { ["Ян открывает тебе все стихии!"] = "Ян unlocks all elements for you!", ["Открыта УЛЬТА ДРАКОН! Бей врагов, чтобы её зарядить"] = "ULTIMATE unlocked: DRAGON! Hit enemies to charge it", ["Ян дарит тебе 1 000 монет!"] = "Ян gives you 1 000 coins!", ["Спасибо! УРОН x2: 15 минут"] = "Thank you! DAMAGE x2: 15 minutes" } do
	if Lang.english(line) ~= right then missing += 1 print("WRONG", Lang.english(line)) end
end
local function check(text: string, file: string)
	text = string.gsub(text, "\\n", "\n")
	if seen[text] or not Lang.russian(text) then return end
	seen[text] = true
	if Lang.russian(Lang.english(text)) and Lang.russian(Lang.english("7 " .. text)) then -- some follow the name of a player
		missing += 1
		print("MISSING", file, text)
	end
end
for _, file in fs.readDir("roblox") do
	if not string.find(file, "%.luau$") or string.find(file, "^Admin") or file == "PromoServer.server.luau" or file == "Lang.shared.luau" then continue end -- PromoServer has words only for the owner
	for line in string.gmatch(fs.readFile("roblox/" .. file), "[^\n]+") do
		line = string.gsub(line, "^%s*%-%-.*", "")
		line = string.gsub(line, "%s%-%-.*", "")
		line = string.gsub(line, "`([^`]*)`", function(text)
			for inner in string.gmatch(text, "%b{}") do for word in string.gmatch(inner, '"([^"]*)"') do check(word, file) end end
			check((string.gsub(text, "%b{}", "7")), file)
			return ""
		end)
		for text in string.gmatch(line, '"([^"]*)"') do check(text, file) end
	end
end
print(if missing == 0 then "ALL PASSED" else missing .. " MISSING")
