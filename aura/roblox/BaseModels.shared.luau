-- The bases made of modelled pieces (src/base_meshes.py) instead of blocks. `Models.dress` gives a style of BaseStyles everything it needs; BaseShapes asks the style first.
-- Nobody bumps into a model: unseen blocks stand in it (`solid`), so the ways stay what tests/bases.luau knows. Drawn on the small plan like all of BaseShapes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("BaseKit")) :: any
local Icons = require(ReplicatedStorage:WaitForChild("HeroIcons")) :: any
local shapes = ReplicatedStorage:WaitForChild("Shapes")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local TURN = A(0, math.pi, 0) -- the importer turns everything half round
local P, block = Kit.P, Kit.block
local Models = {}
-- Every line: the middle of the model and its size, as it was sculpted.
Models.SHAPES = {
	DemonBooster = { V(0.00, 3.70, -0.00), V(1.90, 7.40, 7.30) },
	DemonRing = { V(0.00, 0.00, -0.00), V(23.80, 0.90, 23.80) },
	DemonColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	DemonArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.30) },
	DemonWall = { V(0.00, 3.78, -0.00), V(10.55, 7.55, 2.09) },
	DemonRail = { V(0.00, 2.17, -0.00), V(9.01, 4.35, 0.85) },
	DemonEave = { V(0.00, -2.07, -0.00), V(9.40, 4.05, 2.00) },
	DemonTowerBody = { V(-0.00, 7.50, 0.00), V(7.45, 15.00, 7.45) },
	DemonTowerTop = { V(-0.00, 11.10, 0.00), V(11.21, 23.80, 11.21) },
	DemonGate = { V(0.00, 14.40, -0.27), V(28.37, 28.80, 8.68) },
	DemonCrystal = { V(0.16, 0.05, 0.00), V(3.08, 5.30, 3.24) },
	DemonMachineA = { V(-0.00, 5.17, -1.22), V(8.85, 10.34, 11.29) },
	DemonMachineB = { V(-0.01, 6.40, -1.22), V(9.20, 12.80, 11.29) },
	DemonMachineC = { V(-0.01, 6.90, -1.15), V(9.20, 13.80, 11.43) },
	DemonRotor = { V(0.00, -0.03, -0.00), V(4.26, 0.78, 4.50) },
	DemonAltar = { V(-0.00, 4.70, -0.00), V(11.09, 9.40, 11.09) },
	DemonLantern = { V(0.00, 5.10, -0.00), V(4.19, 10.20, 2.70) },
	DemonHand = { V(-0.07, 4.36, 0.03), V(7.87, 9.69, 8.09) },
	DemonTree = { V(1.10, 5.80, 0.34), V(10.64, 12.96, 12.29) },
	DemonBones = { V(-0.01, 10.11, 0.01), V(24.92, 21.20, 5.34) },
	DemonGuard = { V(0.00, 6.00, -0.30), V(7.91, 16.80, 6.40) },
	DemonThrone = { V(-0.00, 6.90, -0.00), V(10.39, 13.80, 7.50) },
	DemonVault = { V(0.00, 3.40, -0.26), V(5.60, 6.80, 6.13) },
	DemonChandelier = { V(0.00, 1.10, -0.00), V(7.14, 5.40, 7.14) },
	DemonPlinth = { V(0.00, 3.30, -0.00), V(3.44, 6.60, 3.44) },
	DemonBanner = { V(0.00, -5.53, -0.22), V(7.60, 11.79, 1.60) },
	DemonKeep = { V(0.00, 14.30, -0.00), V(26.00, 28.60, 21.00) },
	FireBooster = { V(0.00, 3.60, -0.00), V(1.90, 7.20, 9.31) },
	FireRing = { V(0.00, 0.83, -0.00), V(22.53, 2.75, 21.10) },
	FireColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	FireArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.58) },
	FireWall = { V(0.00, 3.78, -0.00), V(10.74, 7.55, 1.80) },
	FireRail = { V(0.04, 2.15, -0.00), V(9.09, 4.30, 0.85) },
	FireEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	FireTowerBody = { V(-0.00, 7.50, -0.00), V(7.32, 15.00, 7.32) },
	FireTowerTop = { V(0.00, 10.84, -0.00), V(10.00, 21.68, 10.00) },
	FireGate = { V(-0.00, 17.20, -0.62), V(26.54, 34.40, 15.09) },
	FireCrystal = { V(0.16, 0.05, -0.00), V(2.96, 5.30, 3.11) },
	FireMachineA = { V(0.02, 7.17, -1.28), V(8.63, 14.34, 11.17) },
	FireMachineB = { V(0.00, 7.42, -1.28), V(8.67, 14.84, 11.17) },
	FireMachineC = { V(0.20, 8.53, -1.14), V(9.14, 17.07, 11.44) },
	FireRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	FireAltar = { V(0.00, 4.40, -0.00), V(11.00, 8.80, 11.00) },
	FireLantern = { V(-0.00, 5.26, 0.00), V(3.04, 10.52, 3.04) },
	FireHand = { V(-0.02, 3.85, 0.59), V(7.56, 7.70, 6.91) },
	FireTree = { V(0.10, 5.52, 0.42), V(12.74, 12.41, 10.80) },
	FireBones = { V(0.00, 9.60, -0.00), V(23.40, 19.20, 5.84) },
	FireGuard = { V(0.00, 5.90, -0.30), V(8.57, 16.60, 6.40) },
	FireThrone = { V(0.00, 7.00, -0.00), V(10.61, 13.99, 7.50) },
	FireVault = { V(0.00, 3.40, -0.43), V(5.60, 6.80, 6.46) },
	FireChandelier = { V(0.00, 0.88, -0.02), V(6.22, 5.83, 6.20) },
	FirePlinth = { V(-0.00, 3.20, 0.00), V(3.36, 6.40, 3.36) },
	FireBanner = { V(0.00, -5.14, -0.47), V(6.33, 11.32, 2.32) },
	FireKeep = { V(0.00, 14.45, -0.00), V(26.00, 28.89, 21.00) },
	IceBooster = { V(0.00, 3.47, -0.00), V(1.90, 6.94, 9.53) },
	IceRing = { V(0.00, 0.74, -0.00), V(22.69, 2.57, 21.10) },
	IceColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	IceArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.51) },
	IceWall = { V(0.00, 3.78, -0.00), V(10.65, 7.55, 1.80) },
	IceRail = { V(0.00, 2.15, -0.00), V(9.00, 4.30, 0.85) },
	IceEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	IceTowerBody = { V(0.00, 7.50, -0.00), V(6.50, 15.00, 7.10) },
	IceTowerTop = { V(-0.00, 11.60, 0.04), V(9.13, 23.20, 9.64) },
	IceGate = { V(-0.00, 13.50, -0.00), V(26.74, 27.00, 6.36) },
	IceCrystal = { V(0.14, 0.05, 0.00), V(2.71, 5.30, 2.85) },
	IceMachineA = { V(0.21, 8.13, -1.15), V(8.31, 16.27, 11.42) },
	IceMachineB = { V(0.07, 8.38, -1.15), V(8.59, 16.77, 11.42) },
	IceMachineC = { V(0.02, 9.71, -1.15), V(8.76, 19.43, 11.42) },
	IceRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	IceAltar = { V(-0.00, 4.15, -0.00), V(10.78, 8.30, 11.66) },
	IceLantern = { V(0.02, 5.80, 0.02), V(2.95, 11.60, 3.30) },
	IceHand = { V(-0.03, 3.41, 0.02), V(7.72, 7.18, 7.92) },
	IceTree = { V(-0.00, 7.39, -0.00), V(8.89, 15.22, 8.89) },
	IceBones = { V(0.00, 9.09, -0.01), V(23.40, 18.18, 3.61) },
	IceGuard = { V(0.00, 5.80, -0.30), V(8.57, 16.39, 6.40) },
	IceThrone = { V(0.00, 6.28, -0.00), V(11.06, 12.57, 7.50) },
	IceVault = { V(0.00, 3.40, -0.00), V(5.60, 6.80, 5.60) },
	IceChandelier = { V(0.00, 0.88, -0.02), V(6.22, 5.83, 6.20) },
	IcePlinth = { V(0.00, 3.12, -0.00), V(3.45, 6.24, 3.45) },
	IceBanner = { V(0.00, -5.14, -0.06), V(6.33, 11.32, 0.95) },
	IceKeep = { V(0.00, 15.07, -0.00), V(26.00, 30.14, 21.00) },
	AtomBooster = { V(0.00, 3.66, -0.00), V(1.90, 7.33, 9.74) },
	AtomRing = { V(0.00, 0.87, -0.00), V(22.83, 2.84, 21.10) },
	AtomColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	AtomArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.82) },
	AtomWall = { V(0.00, 3.77, -0.00), V(10.83, 7.55, 2.12) },
	AtomRail = { V(0.00, 2.15, -0.00), V(9.00, 4.30, 0.85) },
	AtomEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	AtomTowerBody = { V(0.00, 7.50, -0.00), V(6.97, 15.00, 6.97) },
	AtomTowerTop = { V(-0.00, 9.67, 0.00), V(9.81, 19.34, 9.81) },
	AtomGate = { V(0.00, 11.56, 0.00), V(27.24, 23.12, 6.84) },
	AtomCrystal = { V(0.00, 0.00, -0.00), V(4.54, 4.46, 4.19) },
	AtomMachineA = { V(0.00, 5.64, -1.20), V(8.94, 11.27, 11.34) },
	AtomMachineB = { V(0.00, 5.97, -1.20), V(8.94, 11.94, 11.34) },
	AtomMachineC = { V(0.00, 6.66, -1.20), V(8.94, 13.32, 11.34) },
	AtomRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	AtomAltar = { V(-0.00, 4.52, 0.00), V(11.56, 9.05, 11.56) },
	AtomLantern = { V(0.00, 4.29, -0.00), V(3.04, 8.59, 3.08) },
	AtomHand = { V(1.22, 3.87, -0.00), V(9.84, 7.75, 10.86) },
	AtomTree = { V(-0.08, 5.18, 0.71), V(12.07, 11.50, 10.19) },
	AtomBones = { V(0.00, 9.59, -0.13), V(23.56, 19.19, 4.04) },
	AtomGuard = { V(0.00, 5.85, -0.30), V(8.57, 16.50, 6.40) },
	AtomThrone = { V(0.00, 6.43, 0.04), V(11.48, 12.86, 7.57) },
	AtomVault = { V(0.00, 3.40, -0.16), V(5.60, 6.80, 5.92) },
	AtomChandelier = { V(0.00, 0.99, -0.02), V(6.22, 5.63, 6.20) },
	AtomPlinth = { V(0.00, 3.24, -0.00), V(3.70, 6.48, 3.70) },
	AtomBanner = { V(0.00, -5.14, -0.27), V(6.33, 11.32, 1.37) },
	AtomKeep = { V(0.00, 15.04, -0.00), V(26.00, 30.08, 21.00) },
	WindBooster = { V(0.00, 3.45, -0.00), V(1.90, 6.91, 9.95) },
	WindRing = { V(0.00, 0.72, -0.00), V(22.98, 2.55, 21.10) },
	WindColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	WindArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.61) },
	WindWall = { V(0.00, 3.78, -0.00), V(10.83, 7.55, 1.80) },
	WindRail = { V(0.00, 2.15, -0.00), V(9.00, 4.30, 0.85) },
	WindEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	WindTowerBody = { V(0.00, 7.50, -0.00), V(6.97, 15.00, 6.97) },
	WindTowerTop = { V(-0.00, 11.09, -0.00), V(9.92, 22.18, 9.92) },
	WindGate = { V(0.00, 12.75, -0.00), V(27.32, 25.50, 6.92) },
	WindCrystal = { V(0.01, 0.06, 0.11), V(4.08, 4.97, 4.01) },
	WindMachineA = { V(0.30, 6.85, -1.20), V(9.55, 13.71, 11.34) },
	WindMachineB = { V(0.00, 7.10, -1.20), V(10.16, 14.21, 11.34) },
	WindMachineC = { V(0.00, 8.15, -1.19), V(10.16, 16.30, 11.35) },
	WindRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	WindAltar = { V(0.00, 4.12, -0.00), V(11.69, 8.23, 11.69) },
	WindLantern = { V(0.00, 5.09, -0.00), V(3.13, 10.18, 3.13) },
	WindHand = { V(0.00, 2.87, -0.00), V(9.85, 5.74, 9.85) },
	WindTree = { V(-1.09, 5.80, 0.26), V(10.89, 13.10, 13.61) },
	WindBones = { V(0.00, 9.35, -0.12), V(24.27, 18.70, 3.85) },
	WindGuard = { V(0.00, 5.46, -0.30), V(8.57, 15.72, 6.40) },
	WindThrone = { V(0.00, 6.01, -0.00), V(11.89, 12.01, 7.50) },
	WindVault = { V(0.00, 3.40, -0.03), V(5.60, 6.80, 5.67) },
	WindChandelier = { V(0.00, 0.93, -0.02), V(6.22, 5.73, 6.20) },
	WindPlinth = { V(-0.00, 3.11, -0.00), V(3.74, 6.22, 3.74) },
	WindBanner = { V(0.00, -5.14, -0.11), V(6.33, 11.32, 1.06) },
	WindKeep = { V(0.00, 14.65, -0.00), V(26.00, 29.31, 21.00) },
	WaterBooster = { V(0.00, 3.57, -0.00), V(2.14, 7.14, 10.45) },
	WaterRing = { V(0.01, 0.81, -0.00), V(23.32, 2.71, 21.10) },
	WaterColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	WaterArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.97) },
	WaterWall = { V(0.00, 3.67, -0.00), V(10.83, 7.34, 2.38) },
	WaterRail = { V(0.00, 2.09, -0.00), V(9.04, 4.18, 0.85) },
	WaterEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	WaterTowerBody = { V(0.00, 7.50, -0.00), V(6.97, 15.00, 6.97) },
	WaterTowerTop = { V(-0.00, 9.62, 0.00), V(10.37, 19.25, 10.37) },
	WaterGate = { V(-0.01, 11.64, -0.00), V(27.67, 23.28, 7.29) },
	WaterCrystal = { V(0.00, 0.25, -0.00), V(3.79, 4.90, 3.36) },
	WaterMachineA = { V(0.00, 6.71, -1.20), V(8.94, 13.41, 11.34) },
	WaterMachineB = { V(0.00, 6.93, -1.20), V(8.94, 13.86, 11.34) },
	WaterMachineC = { V(0.00, 7.94, -1.12), V(9.23, 15.88, 11.48) },
	WaterRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	WaterAltar = { V(-0.01, 4.34, -0.00), V(12.23, 8.69, 12.25) },
	WaterLantern = { V(0.05, 5.02, -0.04), V(3.50, 10.04, 3.25) },
	WaterHand = { V(-0.01, 2.61, -0.05), V(7.47, 5.57, 7.54) },
	WaterTree = { V(-0.12, 4.91, -0.00), V(7.76, 10.98, 7.88) },
	WaterBones = { V(0.01, 9.38, -0.00), V(24.05, 18.75, 4.25) },
	WaterGuard = { V(0.00, 5.60, -0.30), V(8.57, 16.00, 6.40) },
	WaterThrone = { V(0.03, 6.25, -0.00), V(12.88, 12.50, 7.50) },
	WaterVault = { V(0.00, 3.40, -0.22), V(5.60, 6.80, 6.04) },
	WaterChandelier = { V(0.00, 0.99, -0.02), V(6.22, 5.61, 6.20) },
	WaterPlinth = { V(-0.00, 3.18, -0.00), V(3.92, 6.36, 3.93) },
	WaterBanner = { V(0.00, -5.14, -0.34), V(6.33, 11.32, 1.53) },
	WaterKeep = { V(0.00, 13.45, -0.00), V(26.00, 26.90, 21.00) },
	PoisonBooster = { V(0.00, 3.60, -0.00), V(1.90, 7.20, 10.17) },
	PoisonRing = { V(0.00, 0.83, -0.00), V(23.13, 2.75, 21.10) },
	PoisonColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	PoisonArcade = { V(0.00, 7.00, 0.00), V(14.00, 14.00, 1.60) },
	PoisonWall = { V(0.00, 3.78, -0.00), V(10.86, 7.55, 1.80) },
	PoisonRail = { V(0.00, 2.15, -0.00), V(9.08, 4.30, 0.85) },
	PoisonEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	PoisonTowerBody = { V(0.00, 7.50, -0.00), V(6.97, 15.00, 6.97) },
	PoisonTowerTop = { V(0.39, 10.20, -0.11), V(12.14, 20.40, 11.87) },
	PoisonGate = { V(0.00, 13.32, -0.92), V(29.15, 26.65, 9.56) },
	PoisonCrystal = { V(0.03, 0.08, -0.00), V(2.93, 4.17, 2.95) },
	PoisonMachineA = { V(0.00, 6.91, -1.20), V(8.94, 13.82, 11.34) },
	PoisonMachineB = { V(0.00, 7.16, -1.20), V(8.94, 14.32, 11.34) },
	PoisonMachineC = { V(0.00, 8.22, -1.10), V(9.33, 16.44, 11.53) },
	PoisonRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	PoisonAltar = { V(0.00, 4.40, -0.00), V(11.67, 8.80, 11.67) },
	PoisonLantern = { V(0.13, 5.12, -0.04), V(4.15, 10.24, 4.05) },
	PoisonHand = { V(-0.23, 3.16, -0.01), V(7.50, 6.53, 7.13) },
	PoisonTree = { V(0.52, 6.77, 0.21), V(10.30, 13.83, 9.38) },
	PoisonBones = { V(0.00, 9.55, -0.00), V(24.28, 19.10, 5.93) },
	PoisonGuard = { V(0.00, 5.38, -0.30), V(8.57, 15.57, 6.40) },
	PoisonThrone = { V(0.00, 6.30, -0.00), V(12.34, 12.60, 7.50) },
	PoisonVault = { V(0.00, 3.40, -0.44), V(5.60, 6.80, 6.48) },
	PoisonChandelier = { V(0.00, 1.05, -0.02), V(6.22, 5.50, 6.20) },
	PoisonPlinth = { V(0.00, 3.20, -0.00), V(3.74, 6.40, 3.74) },
	PoisonBanner = { V(0.00, -5.14, -0.42), V(6.33, 11.32, 2.49) },
	PoisonKeep = { V(0.00, 13.92, -0.00), V(26.00, 27.85, 21.00) },
	EarthBooster = { V(0.00, 3.60, -0.00), V(1.90, 7.20, 9.30) },
	EarthRing = { V(0.00, 0.83, -0.00), V(22.54, 2.75, 21.10) },
	EarthColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	EarthArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.78) },
	EarthWall = { V(0.00, 3.74, -0.00), V(10.84, 7.47, 2.04) },
	EarthRail = { V(0.00, 2.13, -0.00), V(9.07, 4.26, 0.85) },
	EarthEave = { V(0.00, -2.07, -0.00), V(9.40, 4.04, 2.00) },
	EarthTowerBody = { V(-0.00, 7.51, -0.00), V(7.39, 15.02, 7.44) },
	EarthTowerTop = { V(-0.00, 10.20, -0.00), V(9.04, 20.40, 9.04) },
	EarthGate = { V(-0.00, 13.80, -0.91), V(26.67, 27.60, 8.41) },
	EarthCrystal = { V(0.20, 0.10, -0.00), V(3.76, 4.00, 3.95) },
	EarthMachineA = { V(0.00, 6.80, -1.28), V(8.60, 13.59, 11.17) },
	EarthMachineB = { V(0.00, 7.04, -1.28), V(8.60, 14.07, 11.17) },
	EarthMachineC = { V(0.00, 8.07, -1.11), V(9.30, 16.14, 11.51) },
	EarthRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	EarthAltar = { V(0.00, 4.40, -0.00), V(11.00, 8.80, 11.00) },
	EarthLantern = { V(0.00, 5.06, -0.00), V(2.50, 10.12, 2.50) },
	EarthHand = { V(-0.03, 3.91, 0.02), V(7.72, 8.18, 7.92) },
	EarthTree = { V(0.89, 5.16, -0.01), V(14.46, 11.68, 14.72) },
	EarthBones = { V(0.00, 9.55, -0.14), V(23.40, 19.10, 3.89) },
	EarthGuard = { V(0.00, 5.90, -0.30), V(8.57, 16.60, 6.40) },
	EarthThrone = { V(0.00, 6.30, 0.08), V(10.56, 12.60, 7.67) },
	EarthVault = { V(0.00, 3.40, -0.12), V(5.60, 6.80, 5.84) },
	EarthChandelier = { V(0.00, 1.08, -0.02), V(6.22, 5.45, 6.20) },
	EarthPlinth = { V(0.00, 3.20, -0.00), V(3.44, 6.40, 3.44) },
	EarthBanner = { V(0.00, -5.14, -0.22), V(6.33, 11.32, 1.27) },
	EarthKeep = { V(0.00, 13.92, -0.00), V(26.00, 27.84, 21.00) },
	BoltBooster = { V(0.00, 3.56, -0.00), V(1.90, 7.12, 9.69) },
	BoltRing = { V(0.00, 0.79, -0.00), V(22.60, 2.68, 21.10) },
	BoltColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	BoltArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.79) },
	BoltWall = { V(0.00, 3.77, -0.00), V(10.74, 7.55, 2.06) },
	BoltRail = { V(0.00, 2.15, -0.00), V(9.00, 4.30, 0.85) },
	BoltEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	BoltTowerBody = { V(-0.00, 7.50, -0.00), V(7.42, 15.00, 7.71) },
	BoltTowerTop = { V(-0.00, 11.90, -0.00), V(9.51, 23.80, 9.51) },
	BoltGate = { V(-0.02, 12.83, 0.00), V(26.72, 25.66, 6.62) },
	BoltCrystal = { V(0.00, 0.11, 0.00), V(3.40, 5.42, 3.23) },
	BoltMachineA = { V(0.00, 7.02, -1.28), V(8.60, 14.04, 11.17) },
	BoltMachineB = { V(0.00, 7.27, -1.28), V(8.60, 14.54, 11.17) },
	BoltMachineC = { V(0.00, 8.35, -1.19), V(8.94, 16.70, 11.35) },
	BoltRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	BoltAltar = { V(0.00, 4.29, 0.00), V(11.00, 8.59, 11.22) },
	BoltLantern = { V(0.00, 5.18, -0.00), V(2.41, 10.36, 2.40) },
	BoltHand = { V(0.00, 3.71, -0.00), V(5.60, 7.42, 5.60) },
	BoltTree = { V(-0.38, 4.95, 0.60), V(8.30, 10.93, 9.08) },
	BoltBones = { V(0.00, 9.02, -0.05), V(23.40, 18.04, 3.71) },
	BoltGuard = { V(0.00, 5.83, -0.30), V(8.57, 16.47, 6.40) },
	BoltThrone = { V(0.00, 6.25, -0.00), V(10.80, 12.50, 7.50) },
	BoltVault = { V(0.00, 3.40, -0.12), V(5.60, 6.80, 5.85) },
	BoltChandelier = { V(0.00, 0.88, -0.02), V(6.22, 5.83, 6.20) },
	BoltPlinth = { V(-0.01, 3.17, -0.00), V(3.44, 6.33, 3.59) },
	BoltBanner = { V(0.00, -5.14, -0.22), V(6.33, 11.32, 1.29) },
	BoltKeep = { V(0.00, 15.32, -0.00), V(26.00, 30.63, 21.00) },
	LightBooster = { V(0.00, 3.60, -0.00), V(1.90, 7.20, 10.71) },
	LightRing = { V(0.00, 0.83, -0.00), V(23.50, 2.75, 21.10) },
	LightColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	LightArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.62) },
	LightWall = { V(0.00, 3.79, -0.00), V(10.74, 7.59, 1.80) },
	LightRail = { V(0.00, 2.16, -0.00), V(9.00, 4.32, 0.85) },
	LightEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	LightTowerBody = { V(-0.00, 7.50, -0.00), V(6.97, 15.00, 6.97) },
	LightTowerTop = { V(-0.00, 13.13, 0.00), V(10.56, 26.27, 10.56) },
	LightGate = { V(0.00, 11.89, 0.00), V(36.02, 23.77, 7.40) },
	LightCrystal = { V(0.00, 0.05, -0.00), V(5.80, 5.30, 5.80) },
	LightMachineA = { V(0.12, 8.15, -1.33), V(8.66, 16.29, 11.08) },
	LightMachineB = { V(0.00, 8.40, -1.33), V(8.90, 16.80, 11.08) },
	LightMachineC = { V(0.00, 9.73, -1.19), V(8.90, 19.47, 11.35) },
	LightRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	LightAltar = { V(-0.00, 4.40, 0.00), V(12.43, 8.80, 12.43) },
	LightLantern = { V(0.00, 5.80, -0.00), V(3.04, 11.61, 3.04) },
	LightHand = { V(0.00, 3.10, -0.00), V(12.02, 6.20, 12.02) },
	LightTree = { V(0.11, 5.65, 0.49), V(12.03, 12.40, 11.64) },
	LightBones = { V(0.00, 9.19, -0.37), V(24.10, 18.39, 4.35) },
	LightGuard = { V(0.00, 5.45, -0.30), V(8.57, 15.70, 6.40) },
	LightThrone = { V(0.00, 6.30, -0.00), V(13.43, 12.60, 7.50) },
	LightVault = { V(0.00, 3.40, -0.04), V(5.60, 6.80, 5.68) },
	LightChandelier = { V(0.00, 0.88, -0.02), V(6.22, 5.83, 6.20) },
	LightPlinth = { V(-0.00, 3.20, 0.00), V(3.98, 6.40, 3.98) },
	LightBanner = { V(0.00, -5.14, -0.11), V(6.33, 11.32, 1.07) },
	LightKeep = { V(0.00, 16.33, -0.00), V(26.00, 32.66, 21.00) },
	VoidBooster = { V(0.00, 3.60, -0.00), V(1.90, 7.20, 10.71) },
	VoidRing = { V(0.00, 0.83, -0.00), V(23.50, 2.75, 21.10) },
	VoidColumn = { V(0.00, 7.00, -0.00), V(3.00, 14.00, 3.00) },
	VoidArcade = { V(0.00, 7.00, -0.00), V(14.00, 14.00, 1.62) },
	VoidWall = { V(0.00, 3.79, -0.00), V(10.74, 7.59, 1.80) },
	VoidRail = { V(0.00, 2.16, -0.00), V(9.00, 4.32, 0.85) },
	VoidEave = { V(0.00, -1.98, -0.00), V(9.40, 3.85, 2.00) },
	VoidTowerBody = { V(-0.00, 7.50, -0.00), V(6.97, 15.00, 6.97) },
	VoidTowerTop = { V(-0.00, 13.13, 0.00), V(10.56, 26.27, 10.56) },
	VoidGate = { V(0.00, 11.89, 0.00), V(36.02, 23.77, 7.40) },
	VoidCrystal = { V(0.00, 0.05, -0.00), V(5.80, 5.30, 5.80) },
	VoidMachineA = { V(0.12, 8.15, -1.33), V(8.66, 16.29, 11.08) },
	VoidMachineB = { V(0.00, 8.40, -1.33), V(8.90, 16.80, 11.08) },
	VoidMachineC = { V(0.00, 9.73, -1.19), V(8.90, 19.47, 11.35) },
	VoidRotor = { V(0.00, 0.00, -0.00), V(4.02, 0.60, 3.72) },
	VoidAltar = { V(-0.00, 4.40, 0.00), V(12.43, 8.80, 12.43) },
	VoidLantern = { V(0.00, 5.80, -0.00), V(3.04, 11.61, 3.04) },
	VoidHand = { V(0.00, 3.10, -0.00), V(12.02, 6.20, 12.02) },
	VoidTree = { V(0.11, 5.65, 0.49), V(12.03, 12.40, 11.64) },
	VoidBones = { V(0.00, 9.19, -0.37), V(24.10, 18.39, 4.35) },
	VoidGuard = { V(0.00, 5.45, -0.30), V(8.57, 15.70, 6.40) },
	VoidThrone = { V(0.00, 6.30, -0.00), V(13.43, 12.60, 7.50) },
	VoidVault = { V(0.00, 3.40, -0.04), V(5.60, 6.80, 5.68) },
	VoidChandelier = { V(0.00, 0.88, -0.02), V(6.22, 5.83, 6.20) },
	VoidPlinth = { V(-0.00, 3.20, 0.00), V(3.98, 6.40, 3.98) },
	VoidBanner = { V(0.00, -5.14, -0.11), V(6.33, 11.32, 1.07) },
	VoidKeep = { V(0.00, 16.33, -0.00), V(26.00, 32.66, 21.00) },
}
local MATT = { "Gate", "Guard", "Throne", "Banner" } -- heads and skulls: on polished plastic the sun leaves white triangles on their round cheeks
local function matt(name: string): boolean
	for _, ending in MATT do if string.sub(name, -#ending) == ending then return true end end
	return false
end
function Models.put(m: Instance, o: CFrame, name: string, at: CFrame, scale: any?): Part
	local shape, info = shapes:FindFirstChild(name), Models.SHAPES[name]
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * (scale or 1)
	local p = if shape then shape:Clone() else Instance.new("Part") -- without the import a block shows that something is missing
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, info[2].Y * s.Y > 6
	p.Size, p.CFrame = info[2] * s, o * at * C(info[1] * s) * TURN
	p.Material, p.Color = if matt(name) then Enum.Material.Plaster else Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	p.Parent = m
	return p
end
local put = Models.put
local function solid(m: Instance, o: CFrame, size: Vector3, at: CFrame): Part
	local p = block(m, o, size, at, P[4])
	p.Transparency, p.CastShadow = 1, false
	return p
end
local function smoke(m: Instance, o: CFrame, at: Vector3, size: number) -- sparks and heat over a chimney
	local p = solid(m, o, Vector3.one * 0.4, C(at))
	p.CanCollide = false
	Kit.flames(p, size, 5)
end

function Models.dress(style: { [any]: any }, own: string, element: string): { [any]: any } -- own: how the names of its models begin
	style.bay = nil
	function style.pillar(m: Instance, o: CFrame, at: Vector3, high: number, wide: number)
		put(m, o, own .. "Column", C(at), V(wide / 1.5, high / 14, wide / 1.5))
		solid(m, o, V(wide, high, wide), C(at + V(0, high / 2, 0)))
	end
	function style.row(m: Instance, o: CFrame, name: string, a: Vector3, b: Vector3, long: number, scale: Vector3?) -- the same piece again and again from a to b, `long`: how wide it is
		local count = math.max(math.round((b - a).Magnitude / long), 1)
		local fit = (b - a).Magnitude / count / long
		for i = 1, count do put(m, o, own .. name, C(a:Lerp(b, (i - 0.5) / count)) * CFrame.lookAt(Vector3.zero, b - a).Rotation * A(0, math.pi / 2, 0), V(fit, 1, 1) * (scale or Vector3.one)) end
	end
	function style.machine(m: Instance, o: CFrame, number: number) -- three sizes: ground floor, second storey, under the sky
		local tier = if number <= 4 then 1 elseif number <= 8 then 2 else 3
		put(m, o, own .. "Machine" .. ({ "A", "B", "C" })[tier], CFrame.identity, 0.97)
		solid(m, o, V(8.4, 1.2, 8.4), C(0, 0.6, 0))
		solid(m, o, V(5, 7, 5), C(0, 3.5, 0))
		local crystal = Kit.float(put(m, o, own .. "Crystal", C(0, 5.1, 0), 0.8 + tier * 0.08), 1.2, 0.3)
		crystal:SetAttribute("Tone", 2)
		crystal.Color = P[2] -- the drops on the belt take it from here; the crystal itself wears its picture
		Kit.light(crystal, 14, 0.7)
		Kit.float(put(m, o, own .. "Rotor", C(0, 4.9, 0), 0.95), -1.6, 0)
		smoke(m, o, V(0, if tier == 1 then 10.4 else 10.9, 0), 1.6)
	end
	function style.altar(m: Instance, o: CFrame, power: string) -- over the bowl hangs the picture of the power, the same as on its button
		put(m, o, own .. "Altar", CFrame.identity)
		Kit.drum(m, o, 1, 11, V(0, 0.5, 0), P[4]).Transparency = 1
		for i = 0, 3 do
			local a = i * math.pi / 2 + math.pi / 4
			solid(m, o, V(1.4, 7, 1.4), C(math.cos(a) * 4.7, 4, math.sin(a) * 4.7))
		end
		local bowl = solid(m, o, V(1.6, 3, 1.6), C(0, 2, 0))
		bowl.Color = P[2]
		Kit.light(bowl, 16, 0.8)
		Kit.flames(solid(m, o, V(2, 0.3, 2), C(0, 3.5, 0)), 2.6, 7)
		Kit.float(put(m, o, own .. "Crystal", C(0, 5, 0), 0.6), 1.4, 0.2)
		local image, corner, size = Icons.picture(element, power)
		if not image then return end
		local sign = Instance.new("BillboardGui")
		sign.Size, sign.LightInfluence, sign.MaxDistance = UDim2.fromScale(4.6, 4.6), 0, 110
		sign.StudsOffsetWorldSpace = V(0, 6.4, 0)
		local picture = Instance.new("ImageLabel")
		picture.BackgroundTransparency, picture.Size = 1, UDim2.fromScale(1, 1)
		picture.Image, picture.ImageRectOffset, picture.ImageRectSize = image, corner, size
		picture.Parent, sign.Parent = sign, bowl
	end
	function style.wall(m: Instance, o: CFrame, cf: CFrame, long: number)
		style.row(m, o * cf, "Wall", V(long / 2, 0, 0), V(-long / 2, 0, 0), 10)
		solid(m, o, V(long, 5.4, 1.4), cf * C(0, 2.7, 0))
	end
	function style.tower(m: Instance, t: CFrame, top: number)
		local count = math.max(math.round(top / 15), 1)
		for i = 1, count do put(m, t, own .. "TowerBody", C(0, (i - 1) * top / count, 0), V(1, top / count / 15, 1)) end
		put(m, t, own .. "TowerTop", C(0, top - 0.6, 0), if count > 1 then 0.95 else 0.7)
		solid(m, t, V(6.2, top, 6.2), C(0, top / 2, 0))
	end
	style.beacon = { 17, 25 }
	function style.gate(m: Instance, o: CFrame)
		put(m, o, own .. "Gate", CFrame.identity)
		for i = -1, 1, 2 do solid(m, o, V(4.8, 12, 4.8), C(i * 10.2, 6, 0)) end
		local glow = solid(m, o, Vector3.one, C(0, 14, -5))
		glow.Color, glow.CanCollide = P[2], false
		Kit.light(glow, 22, 0.4)
	end
	function style.tree(m: Instance, t: CFrame, k: number)
		put(m, t, own .. "Tree", CFrame.identity, k)
		solid(m, t, V(1.8, 7, 1.8) * k, C(0, 3.5 * k, 0))
	end
	function style.lantern(m: Instance, t: CFrame): Part
		put(m, t, own .. "Lantern", CFrame.identity)
		solid(m, t, V(1, 7, 1), C(0, 3.5, 0))
		return Kit.ball(m, t, 1.7, V(0, 6.4, 0), 2)
	end
	function style.fire(m: Instance, t: CFrame): Part
		put(m, t, own .. "Hand", CFrame.identity)
		solid(m, t, V(4, 5, 4), C(0, 2.5, 0))
		local ball = Kit.ball(m, t, 1.9, V(0, 6.2, 0), 2)
		Kit.flames(ball, 5, 10)
		return ball
	end
	function style.top(m: Instance, o: CFrame): Part
		put(m, o, own .. "Keep", CFrame.identity)
		solid(m, o, V(18, 10, 14), C(0, 5.5, 0))
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local t = C(x * 9.4, 0.8, z * 7)
				put(m, o, own .. "TowerBody", t, V(0.6, 0.76, 0.6))
				put(m, o, own .. "TowerTop", t * C(0, 11, 0), 0.52)
				solid(m, o, V(4, 11, 4), t * C(0, 5.5, 0))
			end
		end
		return Kit.ball(m, o, 1.6, V(0, 29.6, 0), 2)
	end
	function style.statue(m: Instance, o: CFrame)
		put(m, o, own .. "Guard", CFrame.identity)
		solid(m, o, V(5.6, 14, 5), C(0, 6, 0))
	end
	function style.arch(m: Instance, o: CFrame)
		put(m, o, own .. "Bones", CFrame.identity)
		for i = -1, 1, 2 do solid(m, o, V(2.4, 12, 2.4), C(i * 10.2, 6, 0)) end
	end
	function style.banner(m: Instance, o: CFrame) put(m, o, own .. "Banner", CFrame.identity) end
	function style.throne(m: Instance, o: CFrame)
		put(m, o, own .. "Throne", CFrame.identity)
		solid(m, o, V(8, 1.4, 6), C(0, 0.7, 0.4))
		solid(m, o, V(5, 9, 1.2), C(0, 4.5, 2.5))
	end
	function style.plinth(m: Instance, o: CFrame)
		put(m, o, own .. "Plinth", CFrame.identity)
		solid(m, o, V(2.8, 4.6, 2.8), C(0, 2.3, 0))
	end
	function style.chandelier(m: Instance, o: CFrame): Part return put(m, o, own .. "Chandelier", CFrame.identity) end
	function style.booster(m: Instance, o: CFrame)
		put(m, o, own .. "Booster", CFrame.identity)
		for i = -1, 1, 2 do solid(m, o, V(1.2, 4.6, 1), C(0, 2.3, i * 2.9)) end
		Kit.float(style.jewel(m, o, C(0, 6, 0), 1.3), 2.6, 0.15)
	end
	function style.ring(m: Instance, o: CFrame, at: CFrame, radius: number, spin: number) Kit.float(put(m, o, own .. "Ring", at, radius / 10), spin, 0) end
	function style.vault(m: Instance, o: CFrame) put(m, o, own .. "Vault", CFrame.identity) end
	function style.jewel(m: Instance, o: CFrame, at: CFrame, size: number): Part return put(m, o, own .. "Crystal", at, size / 2.6) end
	return style
end
return Models
