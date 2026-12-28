-- Ten elements and the thief, eleven bases: their colours and materials. Everything else is modelled (BaseModels, src/base_meshes.py, src/base_looks.py). Places, floors, stairs and pads are the same for all (BaseShapes).
-- Of each style: [1]..[7] colours as in BaseKit, trim the colour of its edges, gem, rough / fine materials, square columns, dim how much its neon is held back
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = require(ReplicatedStorage:WaitForChild("BaseModels")) :: any
local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
local Styles: { [string]: { [any]: any } } = {}

-- FIRE: a warm fortress of the dragons, bent roofs, tongues of gold
Styles.dragon = Models.dress({
	rgb(214, 72, 26), rgb(255, 150, 46), rgb(128, 26, 14), rgb(66, 40, 36), rgb(122, 74, 56), rgb(176, 124, 92), rgb(90, 52, 38),
	trim = rgb(216, 140, 34), rough = M.Basalt, fine = M.Slate, square = true, gem = "splinter", dim = 0.3,
}, "Fire", "dragon")

-- ICE: a palace that grew out of crystals
Styles.ice = Models.dress({
	rgb(40, 116, 216), rgb(120, 210, 255), rgb(24, 70, 160), rgb(52, 96, 156), rgb(100, 148, 200), rgb(164, 200, 232), rgb(110, 150, 190),
	trim = rgb(170, 206, 236), rough = M.Ice, fine = M.Glacier, gem = "splinter", dim = 0.2,
}, "Ice", "ice")

-- ATOM: a laboratory with domes and orbits
Styles.atom = Models.dress({
	rgb(122, 70, 210), rgb(196, 122, 255), rgb(70, 40, 140), rgb(52, 46, 88), rgb(120, 118, 160), rgb(188, 188, 214), rgb(104, 102, 134),
	trim = rgb(140, 90, 220), rough = M.Metal, fine = M.Metal, gem = "ball", dim = 0.3,
}, "Atom", "atom")

-- WIND: a white temple with jade domes and windmills
Styles.wind = Models.dress({
	rgb(24, 150, 126), rgb(140, 245, 205), rgb(14, 92, 84), rgb(60, 108, 112), rgb(128, 152, 152), rgb(196, 204, 194), rgb(150, 116, 84),
	trim = rgb(214, 166, 76), dim = 0.3,
}, "Wind", "wind")

-- WATER: a palace from the bottom of the sea
Styles.water = Models.dress({
	rgb(14, 110, 200), rgb(95, 220, 255), rgb(8, 60, 130), rgb(20, 70, 116), rgb(108, 156, 180), rgb(190, 218, 224), rgb(200, 140, 116),
	trim = rgb(232, 170, 136), gem = "ball", dim = 0.35,
}, "Water", "water")

-- POISON: a swamp of mushrooms, thorns and snakes
Styles.poison = Models.dress({
	rgb(108, 60, 160), rgb(186, 240, 76), rgb(66, 28, 108), rgb(64, 48, 76), rgb(124, 116, 104), rgb(190, 182, 150), rgb(100, 78, 64),
	trim = rgb(110, 170, 40), rough = M.Cobblestone, fine = M.Slate, gem = "ball", dim = 0.4,
}, "Poison", "poison")

-- EARTH: a stepped temple with the faces of the old ones
Styles.earth = Models.dress({
	rgb(88, 140, 44), rgb(255, 196, 84), rgb(48, 84, 24), rgb(92, 56, 36), rgb(168, 108, 64), rgb(220, 168, 112), rgb(124, 82, 48),
	trim = rgb(40, 164, 144), rough = M.Sandstone, fine = M.Sandstone, square = true, gem = "cube", dim = 0.35,
}, "Earth", "earth")

-- LIGHTNING: the forge of the storm, only the bolts are yellow: the cathedral of the light has the gold
Styles.bolt = Models.dress({
	rgb(90, 62, 196), rgb(255, 216, 70), rgb(48, 34, 130), rgb(38, 34, 74), rgb(92, 88, 156), rgb(160, 160, 212), rgb(84, 80, 124),
	trim = rgb(232, 176, 28), rough = M.Metal, fine = M.Metal, square = true, dim = 0.25,
}, "Bolt", "bolt")

-- LIGHT: an ivory cathedral, golden spires and suns
Styles.light = Models.dress({
	rgb(236, 172, 56), rgb(255, 214, 110), rgb(190, 120, 30), rgb(160, 132, 96), rgb(176, 156, 126), rgb(214, 200, 172), rgb(214, 186, 138),
	trim = rgb(224, 160, 40), rough = M.Marble, gem = "splinter", dim = 0.2,
}, "Light", "light")

-- DEMON: a black fortress with bones and bronze, red only where something burns
Styles.demon = Models.dress({
	rgb(222, 20, 34), rgb(255, 98, 50), rgb(98, 10, 28), rgb(38, 30, 49), rgb(58, 47, 68), rgb(88, 75, 98), rgb(66, 40, 40),
	trim = rgb(150, 86, 44), rough = M.Basalt, fine = M.Slate, square = true, gem = "splinter", dim = 0.6,
}, "Demon", "demon")

-- THE THIEF: the cathedral of light in dark blue stone, its windows and suns burn with his blue energy
Styles.void = Models.dress({
	rgb(56, 146, 255), rgb(150, 220, 255), rgb(34, 60, 150), rgb(28, 40, 88), rgb(70, 92, 146), rgb(128, 156, 208), rgb(84, 108, 170),
	trim = rgb(70, 120, 220), rough = M.Marble, gem = "splinter", dim = 0.25,
}, "Void", "void")

return Styles
