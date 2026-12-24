-- The living reactor: what the atom hero wears. A core burns in his chest and in his back, glowing cracks run along his arms, electrons fly round him; his face stays free.
-- Client-side visuals only. Shapes: src/atom_meshes.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local ID, up, smooth, range, seq, colors = Kit.ID, Kit.up, Kit.smooth, Kit.range, Kit.seq, Kit.colors
local V, C, A, TAU, rgb = Vector3.new, CFrame.new, CFrame.Angles, 2 * math.pi, Color3.fromRGB
local PALE, PINK, VIOLET = rgb(246, 214, 255), rgb(225, 85, 255), rgb(120, 40, 250)

local hidden: { [Model]: boolean } = {} -- while he is nothing but atoms
local Aura = Kit.aura("atom", function(character: Model, root: BasePart, limbs: { [string]: BasePart }, keep: (any) -> any, instant: boolean)
	local torso = limbs.chest
	local size = torso.Size
	local wide = size.X / 2
	local cores = {}
	for i, scale in { 1.05, 1.45 } do -- on the chest, and the bigger one on his back, where the player sees it all the time
		local side = if i == 1 then C(0, size.Y * 0.12, -size.Z / 2 - 0.06) else C(0, size.Y * 0.1, size.Z / 2 + 0.1) * A(0, math.pi, 0)
		local frame = keep(Kit.mesh("AtomReactor", torso.CFrame, scale * wide, 1e6))
		local core = keep(Kit.sphere(torso.Position, 0.4, PALE, 0, 1e6))
		local halo = Kit.emitter(core, { Texture = ID.Glow, Color = colors(PINK, VIOLET), Rate = 5, Lifetime = range(0.5), Speed = range(0), Size = seq(0.9 * scale, 1.5 * scale), Transparency = seq(0.55, 1), Brightness = 2.4, LockedToPart = true, ZOffset = 0.3 })
		table.insert(cores, { frame = frame, core = core, halo = halo, side = side, scale = scale * wide })
	end
	local arcs = Kit.emitter(cores[2].core, Kit.with(Kit.BOOK, { Texture = ID.Arc, Color = colors(PALE, PINK), Rate = 4 * Kit.FX.quality, Lifetime = range(0.14, 0.26), Speed = range(0, 1), SpreadAngle = Vector2.new(180, 180), Rotation = range(0, 360), Size = seq(1.4, 2.2), Brightness = 4 }))
	arcs.Enabled = true
	local veins = {}
	for _, name in { "RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm", "Right Arm", "Left Arm" } do
		local arm = character:FindFirstChild(name) :: BasePart?
		if not arm then continue end
		local s = arm.Size
		local part = keep(Kit.mesh("AtomVeins", arm.CFrame, V(s.X * 1.95, s.Y * 0.98, s.Z * 1.95), 1e6, Kit.with(Kit.neon(PINK), { TextureID = "" })))
		table.insert(veins, { arm = arm, part = part, size = part.Size, flip = if string.find(name, "Left") then C() else A(0, math.pi, 0), late = #veins * 0.9 })
	end
	local electrons = {}
	for i = 1, 3 do
		local ball = keep(Kit.sphere(root.Position, 0.3, PALE, 0, 1e6))
		Kit.streak(ball, 0.26, 0.42, if i == 2 then PINK else PALE, VIOLET)
		electrons[i] = ball
	end
	local began = if instant then -10 else 0
	return function(_: number, age: number)
		age -= began
		local now = os.clock()
		local gone = hidden[character] == true
		local grow = if gone then 0.01 else smooth(0.1, 0.5, age)
		local beat = 0.5 + 0.5 * math.sin(now * 5.2) ^ 3 -- like a heart
		for i, c in cores do
			local cf = torso.CFrame * c.side
			Kit.put(c.frame, if gone then C(0, -500, 0) else cf * A(0, 0, now * (if i == 1 then 0.5 else -0.7)), c.scale * math.max(grow, 0.02))
			c.core.CFrame = cf
			c.core.Size = Vector3.one * c.scale * (0.36 + 0.08 * beat) * grow
			c.halo.Enabled = not gone
		end
		arcs.Enabled = not gone
		local sleeves = character:FindFirstChild("Costume") ~= nil -- the cracks shine on them, not under them
		for _, v in veins do
			local size = if sleeves then v.size * V(1.17, 1, 1.17) else v.size
			if v.part.Size ~= size then v.part.Size = size end
			local dark = gone or v.arm.Transparency > 0.9 or v.arm.LocalTransparencyModifier > 0.9
			v.part.CFrame = if dark then C(0, -500, 0) else v.arm.CFrame * v.flip
			v.part.Color = VIOLET:Lerp(PALE, 0.25 + 0.6 * (0.5 + 0.5 * math.sin(now * 5.2 - v.late)) ^ 2) -- the light runs from the core into the hands
		end
		local out = smooth(0.4, 0.9, age)
		for i, ball in electrons do
			local turn = now * (4.6 + i * 0.5) * (if i == 2 then -1 else 1) + i * 2.1
			local plane = C(root.Position + up(0.1)) * A(0, i * TAU / 3 + now * 0.25, 0) * A(1.1, 0, 0)
			local far = 1.5 + 1.9 * out
			ball.CFrame = C(plane * V(math.cos(turn) * far, 0, math.sin(turn) * far))
			ball.Transparency = if gone then 1 else 0
		end
	end
end)
function Aura.hide(character: Model, on: boolean) hidden[character] = if on then true else nil end
return Aura
