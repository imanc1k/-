-- The shapes of the map that were sculpted in Blender (src/map_meshes.py): trees, clouds, mountains, islands and the great crystal.
-- They lie in ReplicatedStorage.Shapes like those of the heroes. Every line: the middle of the shape and its size, in studs, as it was sculpted.
local shapes = game:GetService("ReplicatedStorage"):WaitForChild("Shapes")
local V, C = Vector3.new, CFrame.new
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns everything half round
local Map = {}
Map.SHAPES = {
	MapBlossomA = { V(0.69, 11.90, 0.13), V(23.87, 25.37, 20.76) },
	MapBlossomB = { V(-0.89, 11.68, -0.04), V(25.41, 24.92, 20.68) },
	MapOak = { V(0.07, 11.44, -0.22), V(22.01, 24.32, 21.49) },
	MapFir = { V(-0.33, 11.75, 0.24), V(13.13, 24.70, 13.68) },
	MapBush = { V(-0.12, 1.05, -0.00), V(6.75, 3.62, 4.74) },
	MapTuft = { V(0.12, 0.77, 0.18), V(1.99, 1.80, 1.69) },
	MapCloudA = { V(-2.34, 8.29, -0.17), V(53.58, 21.57, 23.80) },
	MapCloudB = { V(-0.86, 10.20, -1.34), V(53.44, 25.40, 25.48) },
	MapCloudC = { V(3.86, 4.41, -1.03), V(49.51, 13.84, 20.98) },
	MapIslet = { V(0.01, -0.39, -0.01), V(1.04, 0.82, 1.04) },
	MapCrystal = { V(-0.50, -1.00, -1.07), V(33.04, 78.00, 36.54) },
	MapHoopA = { V(0.00, 0.00, -0.00), V(66.80, 4.56, 66.80) },
	MapHoopB = { V(0.00, 0.00, -0.00), V(84.80, 4.56, 84.80) },
	MapShard = { V(0.00, 0.10, -0.00), V(5.00, 10.60, 4.40) },
	MapCliff1 = { V(154.75, 55.86, -394.50), V(288.53, 128.14, 230.26) },
	MapSlope1 = { V(158.90, 41.74, -394.06), V(296.82, 99.90, 250.41) },
	MapCap1 = { V(178.29, 95.68, -405.83), V(145.28, 91.59, 141.33) },
	MapCliff2 = { V(343.94, 52.42, -260.02), V(280.59, 121.79, 301.31) },
	MapSlope2 = { V(345.00, 43.12, -265.64), V(300.37, 99.76, 312.55) },
	MapCap2 = { V(345.70, 91.54, -238.94), V(176.94, 89.59, 222.74) },
	MapCliff3 = { V(418.19, 54.76, 1.28), V(203.29, 127.52, 318.50) },
	MapSlope3 = { V(418.92, 43.26, -1.07), V(202.21, 101.00, 323.21) },
	MapCap3 = { V(424.78, 116.32, -1.99), V(127.09, 133.74, 280.16) },
	MapCliff4 = { V(340.66, 57.50, 254.93), V(291.72, 127.76, 306.36) },
	MapSlope4 = { V(345.14, 43.68, 262.16), V(296.27, 100.12, 319.47) },
	MapCap4 = { V(343.90, 90.44, 243.95), V(170.45, 81.48, 220.52) },
	MapCliff5 = { V(147.14, 54.30, 391.64), V(298.51, 126.61, 245.25) },
	MapSlope5 = { V(152.61, 41.88, 395.41), V(309.45, 98.12, 249.19) },
	MapCap5 = { V(138.25, 102.51, 397.34), V(220.18, 106.48, 183.50) },
	MapCliff6 = { V(-147.35, 58.90, 391.66), V(298.54, 133.68, 245.67) },
	MapSlope6 = { V(-152.62, 42.33, 394.42), V(309.42, 99.46, 251.19) },
	MapCap6 = { V(-134.03, 109.79, 405.90), V(239.54, 141.97, 147.18) },
	MapCliff7 = { V(-339.66, 61.42, 256.31), V(289.47, 140.85, 299.60) },
	MapSlope7 = { V(-345.63, 42.55, 264.21), V(299.17, 99.68, 315.25) },
	MapCap7 = { V(-340.81, 97.86, 253.79), V(202.28, 93.78, 198.57) },
	MapCliff8 = { V(-418.19, 53.85, -0.66), V(203.26, 125.70, 313.27) },
	MapSlope8 = { V(-420.21, 42.59, -0.00), V(199.53, 98.93, 325.33) },
	MapCap8 = { V(-431.59, 102.16, -5.67), V(132.61, 108.17, 232.98) },
	MapCliff9 = { V(-348.97, 57.35, -255.34), V(277.64, 132.71, 307.23) },
	MapSlope9 = { V(-349.05, 36.74, -262.54), V(292.36, 87.99, 318.74) },
	MapCap9 = { V(-340.57, 105.55, -242.64), V(200.39, 114.39, 203.81) },
	MapCliff10 = { V(-166.62, 58.03, -394.97), V(262.59, 132.40, 242.56) },
	MapSlope10 = { V(-166.60, 41.74, -395.96), V(281.47, 99.75, 244.53) },
	MapCap10 = { V(-191.73, 95.96, -385.93), V(125.71, 116.92, 128.69) },
	LairRock = { V(-0.30, 38.24, 11.58), V(171.59, 79.48, 151.95) },
	LairGate = { V(-0.01, 34.54, -64.69), V(61.26, 72.11, 41.45) },
	LairFloor = { V(-0.05, 0.09, 0.03), V(92.92, 0.11, 93.04) },
	LairWell = { V(-0.04, 0.63, 0.08), V(28.97, 1.65, 29.51) },
	LairSwirl = { V(0.00, 0.05, -0.00), V(25.20, 0.05, 25.20) },
	LairPillar = { V(0.00, 12.20, -0.00), V(7.00, 24.40, 7.00) },
	LairHoard = { V(-0.02, 5.26, -0.27), V(18.27, 11.10, 12.97) },
	LairNest = { V(0.19, 2.05, 0.09), V(13.80, 4.81, 13.62) },
	LairRibs = { V(nan, nan, nan), V(nan, nan, nan) },
	LairPost = { V(0.97, 6.37, -0.00), V(6.31, 12.73, 4.19) },
	LairCrystalsA = { V(-0.12, 4.61, 0.44), V(9.17, 11.93, 9.94) },
	LairCrystalsB = { V(0.13, 4.61, 0.26), V(8.72, 11.93, 11.26) },
	LairRoadA = { V(-0.03, 0.34, -0.01), V(20.55, 1.09, 50.00) },
	LairRoadB = { V(-0.10, 0.34, 0.12), V(20.18, 1.08, 50.24) },
	SquareFloor = { V(0.00, 0.08, -0.00), V(78.00, 0.10, 78.00) },
	SquareRoad = { V(-0.00, 0.18, -0.11), V(15.78, 1.04, 142.32) },
	SquarePier = { V(0.00, 5.80, -0.00), V(4.60, 11.60, 4.60) },
	SquareLamp = { V(0.91, 5.77, -0.00), V(4.03, 11.54, 2.22) },
	RuinArch = { V(0.12, 9.65, -0.22), V(16.01, 19.88, 9.11) },
	RuinWall = { V(-0.15, 4.71, -0.96), V(16.52, 9.77, 13.88) },
	RuinColumns = { V(-0.61, 4.96, -1.50), V(15.22, 11.48, 17.00) },
	SquarePond = { V(0.01, 2.48, -0.11), V(36.09, 5.65, 36.32) },
	FlowersA = { V(0.01, 0.94, 0.03), V(5.05, 2.56, 6.09) },
	FlowersB = { V(0.02, 0.92, 0.06), V(5.21, 2.61, 6.10) },
	FlowersC = { V(-0.02, 0.94, 0.05), V(5.30, 2.54, 6.10) },
	SquareWind = { V(0.00, 0.12, -0.00), V(12.60, 0.09, 12.60) },
	HillStone = { V(0.00, 0.05, -0.00), V(22.00, 0.08, 22.00) },
	HillPost = { V(0.00, 4.10, -0.00), V(3.60, 8.20, 3.60) },
	HillCrown = { V(0.01, 1.70, 0.00), V(6.77, 5.20, 6.43) },
}
-- Stands at `at` as it was sculpted. scale: a number or one for each axis. Nobody bumps into it and no ray finds it.
function Map.put(parent: Instance, name: string, at: CFrame, scale: any, color: Color3?, material: Enum.Material?): Part?
	local shape = shapes:FindFirstChild(name)
	if not shape then return nil end
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * scale
	local p = shape:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame = Map.SHAPES[name][2] * s, at * C(Map.SHAPES[name][1] * s) * TURN
	p.Color, p.Material = color or Color3.new(1, 1, 1), material or if name == "LairGate" then Enum.Material.Plaster else Enum.Material.SmoothPlastic -- the head of the dragon is matt: polished, the sun leaves white triangles on it
	if material then p.TextureID = "" end
	p.Parent = parent
	return p
end
return Map
