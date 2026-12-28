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
}
function Models.put(m: Instance, o: CFrame, name: string, at: CFrame, scale: any?): Part
	local shape, info = shapes:FindFirstChild(name), Models.SHAPES[name]
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * (scale or 1)
	local p = if shape then shape:Clone() else Instance.new("Part") -- without the import a block shows that something is missing
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, info[2].Y * s.Y > 6
	p.Size, p.CFrame = info[2] * s, o * at * C(info[1] * s) * TURN
	p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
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
