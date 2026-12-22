-- Edit mode only: lays the imported shapes out next to each other, so their axes and materials can be looked at.
-- Blue arrow: -Z (forward), red arrow: +X (right). Everything sits in workspace.NightProbe and can be deleted.
local C = CFrame.new
local BASE = Vector3.new(0, 300, 0)
local old = workspace:FindFirstChild("NightProbe")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "NightProbe"
folder.Parent = workspace

local shapes = {}
for _, model in workspace:GetChildren() do
	if model:IsA("Model") and string.sub(model.Name, 1, 5) == "Scene" then
		for _, part in model:GetDescendants() do
			if part:IsA("MeshPart") then shapes[part.Name] = part end
		end
	end
end

local function put(name: string, cf: CFrame, scale: number, props: { [string]: any }?): MeshPart
	local part = shapes[name]:Clone()
	part.Anchored, part.CanCollide = true, false
	part.Size *= scale
	part.CFrame = cf
	for key, value in props or {} do part[key] = value end
	part.Parent = folder
	return part
end
local function arrow(at: Vector3, way: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Material, p.Color = Enum.Material.Neon, color
	p.Size = Vector3.new(0.12, 0.12, 2)
	p.CFrame = CFrame.lookAt(at + way, at + way * 2)
	p.Parent = folder
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide = true, false
	ball.Material, ball.Color = Enum.Material.Neon, color
	ball.Size = Vector3.one * 0.4
	ball.Position = at + way * 2
	ball.Parent = folder
end
local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(80, 1, 60)
floor.Color = Color3.fromRGB(70, 76, 88)
floor.Position = BASE - Vector3.new(0, 3, 0)
floor.Parent = folder

for i, name in { "Shark", "StonePalm", "Wing", "SnakeTop", "Tsunami", "DemonHand", "LightSpear", "Crescent", "StoneFist", "Thorn" } do
	local at = BASE + Vector3.new((i - 5.5) * 4.2, 0, 8)
	put(name, C(at), 2.6)
	arrow(at - Vector3.new(0, 1.6, 0), -Vector3.zAxis, Color3.fromRGB(40, 90, 255))
	arrow(at - Vector3.new(0, 1.6, 0), Vector3.xAxis, Color3.fromRGB(255, 50, 40))
end

local WHITE = Color3.new(1, 1, 1)
local looks = {
	{ "TitanHeadCore", 3, { Material = Enum.Material.SmoothPlastic, Color = WHITE } },
	{ "TitanHeadCore", 3, { Material = Enum.Material.Neon, Color = WHITE } },
	{ "TitanHeadCore", 3, { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 60, 160) } },
	{ "TitanHeadCore", 3, { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 60, 160), TextureID = "" } },
	{ "FrostBall", 3, { Material = Enum.Material.SmoothPlastic, Color = WHITE } },
	{ "FrostBall", 3, { Material = Enum.Material.Ice, Color = WHITE } },
	{ "FrostBall", 3, { Material = Enum.Material.Glass, Color = WHITE, Transparency = 0.25 } },
	{ "FrostBall", 3, { Material = Enum.Material.Neon, Color = Color3.fromRGB(200, 235, 255) } },
	{ "ShieldBall", 3, { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 220, 120), Transparency = 0.3 } },
	{ "ShieldBall", 3, { Material = Enum.Material.ForceField, Color = Color3.fromRGB(255, 220, 120) } },
	{ "AbyssEye", 3, { Material = Enum.Material.SmoothPlastic, Color = WHITE } },
}
for i, look in looks do put(look[1], C(BASE + Vector3.new((i - 6) * 3.9, 5.5, 4)), look[2], look[3]) end

-- The giant, put together twice: the parts as they are, and each of them turned half round.
local CENTRE = {
	TitanTorso = { 0, 0.829, 0.16 }, TitanTorsoCore = { 0.009, 0.694, 0.007 }, TitanHead = { 0, 0.33, -0.151 }, TitanHeadCore = { 0, 0.054, -0.112 },
	TitanArm = { -0.008, -0.392, 0.119 }, TitanArmCore = { -0.006, -0.391, -0.025 }, TitanForearm = { 0, -0.459, 0.167 }, TitanForearmCore = { 0.009, -0.475, -0.003 },
	TitanHand = { 0.007, -0.316, -0.143 }, TitanHandCore = { 0.005, -0.301, -0.11 }, TitanThigh = { -0.014, -0.351, -0.039 }, TitanThighCore = { 0.004, -0.362, -0.044 },
	TitanShin = { 0, -0.465, -0.068 }, TitanShinCore = { -0.005, -0.474, -0.166 },
}
local function giant(ground: CFrame, S: number, turned: boolean)
	local function bone(name: string, cf: CFrame)
		for _, n in { name, name .. "Core" } do
			local c = CENTRE[n]
			local at = if turned then cf * CFrame.Angles(0, math.pi, 0) * C(-c[1] * S, c[2] * S, -c[3] * S) else cf * C(c[1] * S, c[2] * S, c[3] * S)
			local core = n ~= name
			put(n, at, S, if core then { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 70, 170) } else { Material = Enum.Material.SmoothPlastic, Color = WHITE })
		end
	end
	local function j(x: number, y: number, z: number, pitch: number, roll: number): CFrame -- glTF axes: x right, y up, -z forward
		return C(x * S, y * S, z * S) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
	end
	local pelvis = ground * C(0, 1.72 * S, 0) * CFrame.Angles(math.rad(-8), 0, 0)
	bone("TitanTorso", pelvis)
	bone("TitanHead", pelvis * j(0, 1.5, -0.3, -14, 0))
	for side = -1, 1, 2 do
		local arm = pelvis * j(0.92 * side, 1.14, -0.02, 18, 38 * side)
		bone("TitanArm", arm)
		local fore = arm * j(0, -0.84, 0, 48, 22 * -side)
		bone("TitanForearm", fore)
		bone("TitanHand", fore * j(0, -0.9, 0, 10, 0))
		local thigh = pelvis * j(0.27 * side, -0.12, 0, 26, 20 * side)
		bone("TitanThigh", thigh)
		bone("TitanShin", thigh * j(0, -0.8, 0, -34, -12 * side))
	end
end
giant(C(BASE + Vector3.new(-13, -2.5, -14)) * CFrame.Angles(0, math.pi, 0), 6, false)
giant(C(BASE + Vector3.new(13, -2.5, -14)) * CFrame.Angles(0, math.pi, 0), 6, true)

local camera = workspace.CurrentCamera
camera.CFrame = CFrame.lookAt(BASE + Vector3.new(0, 15, 34), BASE + Vector3.new(0, 4, -4))
camera.Focus = C(BASE)
return #folder:GetChildren()
