-- What the powers leave on a victim: flames, frost, a block of ice, atom charges, poison. Client-side visuals only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any
local lance = ReplicatedStorage:WaitForChild("IceLance")

local ID = {
	Fire = "rbxassetid://__DRAGONFIRE__",
	Glow = "rbxassetid://__GLOWWHITE__",
	Flake = "rbxassetid://__ICEFLAKE__",
	Shards = "rbxassetid://__RAYSPLASH__",
	Ring = "rbxassetid://__RINGWHITE__",
	Bubble = "rbxassetid://__BUBBLE__",
	Smoke = "rbxassetid://__SMOKE__",
}
local PALE, CYAN, DEEP = Color3.fromRGB(205, 242, 255), Color3.fromRGB(110, 200, 255), Color3.fromRGB(45, 130, 245)
local LANCE = { Lance_0 = Color3.fromRGB(20, 75, 170), Lance_1 = Color3.fromRGB(45, 130, 205), Lance_2 = Color3.fromRGB(105, 180, 225) } -- neon: brighter ones glow white
local rng = Random.new()
local Status = {}

type Worn = { folder: Folder, root: BasePart, holder: Part, burn: { Instance }, cold: { Instance }, venom: { Instance }, ice: { BasePart }, charges: { Part } }
local worn: { [Model]: Worn } = {}

local function part(size: Vector3, color: Color3, transparency: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = color
	p.Transparency = transparency
	p.Size = size
	p.Parent = parent
	return p
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

local function tint(target: Model, parent: Instance, color: Color3, fill: number): Highlight
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.FillTransparency = fill
	h.OutlineColor = color
	h.OutlineTransparency = 0.4
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = target
	h.Parent = parent
	return h
end

local function wear(target: Model): Worn?
	local old = worn[target]
	if old then return old end
	local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return nil end
	local folder = Instance.new("Folder")
	folder.Name = "StatusFX"
	folder.Parent = workspace
	local holder = part(Vector3.new(2, 4.4, 1.6), PALE, 1, folder)
	holder.CFrame = root.CFrame
	local new: Worn = { folder = folder, root = root, holder = holder, burn = {}, cold = {}, venom = {}, ice = {}, charges = {} }
	worn[target] = new
	return new
end

local function clear(list: { any })
	for _, item in list do
		if item:IsA("ParticleEmitter") then
			item.Enabled = false
			task.delay(1.2, function() item:Destroy() end)
		else
			item:Destroy()
		end
	end
	table.clear(list)
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for target, w in worn do
		if not target:IsDescendantOf(workspace) or not w.root:IsDescendantOf(workspace) then
			worn[target] = nil
			w.folder:Destroy()
			continue
		end
		w.holder.CFrame = w.root.CFrame
		local near = (w.root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < if target == Players.LocalPlayer.Character then 9 else 17 -- somebody burning who is thrown at the camera must not fill the whole screen with fire
		for _, list in { w.burn, w.cold, w.venom } :: { { Instance } } do
			for _, item in list do
				if not item:IsA("ParticleEmitter") or item.Enabled ~= near then continue end
				item.Enabled = not near
				if near then item:Clear() end
			end
		end
		for i, ball in w.charges do -- the charges circle the chest
			local angle = now * 5 + i / #w.charges * 2 * math.pi
			ball.CFrame = CFrame.new(w.root.Position + Vector3.new(math.cos(angle) * 2.3, 0.9 + 0.5 * math.sin(angle * 2 + i), math.sin(angle) * 2.3))
		end
	end
end)

local function burn(target: Model, w: Worn, on: boolean)
	if not on then clear(w.burn) return end
	if #w.burn > 0 then return end
	w.burn = {
		emitter(w.holder, {
			Texture = ID.Fire, Color = ColorSequence.new(Color3.fromRGB(255, 165, 65), Color3.fromRGB(255, 85, 30)), LightEmission = 0.15, Brightness = 1.7, Rate = 24,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(20, 28), FlipbookStartRandom = true,
			Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Lifetime = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, 8, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(0.3, 3.4), NumberSequenceKeypoint.new(1, 0.5) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		}),
		emitter(w.holder, {
			Texture = ID.Glow, Color = ColorSequence.new(Color3.fromRGB(255, 190, 70), Color3.fromRGB(255, 80, 15)), LightEmission = 0.8, Brightness = 2, Rate = 12,
			Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(0, 5, 0), Size = NumberSequence.new(0.35, 0),
		}),
		tint(target, w.folder, Color3.fromRGB(255, 95, 20), 0.7),
	}
end

local function cold(target: Model, w: Worn, on: boolean)
	if not on then clear(w.cold) return end
	if #w.cold > 0 then return end
	w.cold = {
		emitter(w.holder, {
			Texture = ID.Flake, LightEmission = 0.6, Brightness = 1.8, Rate = 9, Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -3, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Size = NumberSequence.new(0.7, 0.2), Transparency = NumberSequence.new(0, 1),
		}),
		tint(target, w.folder, CYAN, 0.55),
	}
end

local function venom(target: Model, w: Worn, on: boolean)
	if not on then clear(w.venom) return end
	if #w.venom > 0 then return end
	local green, violet = Color3.fromRGB(150, 235, 45), Color3.fromRGB(110, 30, 160)
	w.venom = {
		emitter(w.holder, { -- bubbles come out of the body
			Texture = ID.Bubble, Color = ColorSequence.new(Color3.fromRGB(220, 255, 140), green), LightEmission = 0.5, Brightness = 1.8, Rate = 11, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, 3, 0), Size = NumberSequence.new(0.2, 0.5), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		}),
		emitter(w.holder, {
			Texture = ID.Smoke, Color = ColorSequence.new(green, violet), LightEmission = 0.25, Rate = 6, Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.5, 2), Acceleration = Vector3.new(0, 2, 0),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(1, 2.2),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) }),
		}),
		tint(target, w.folder, green, 0.72),
	}
end

-- One crystal standing on `base`, pointing along its up axis.
local function crystal(w: Worn, base: CFrame, length: number)
	for _, source in lance:GetChildren() do
		if not source:IsA("BasePart") then continue end
		local p = source:Clone()
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = LANCE[source.Name] or CYAN
		p.Transparency = 0.08
		p.Size = source.Size * length
		p.CFrame = base * CFrame.Angles(math.pi, 0, 0) * CFrame.new(0, -0.3 * length, 0) * (source.CFrame.Rotation + source.CFrame.Position * length)
		p.Parent = w.folder
		table.insert(w.ice, p)
	end
end

local function shards(at: Vector3, big: boolean)
	local p = FX.anchor(CFrame.new(at), Vector3.one * 0.2, 1.6)
	FX.burst(p, if big then 2 else 1, {
		Texture = ID.Shards, Color = ColorSequence.new(CYAN), LightEmission = 0.3, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(0.5), Speed = NumberRange.new(0), Size = NumberSequence.new(if big then 11 else 7), Brightness = 1.5,
	})
	FX.burst(p, if big then 16 else 6, {
		Texture = ID.Flake, LightEmission = 0.6, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(8, 24), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-150, 150), Size = NumberSequence.new(1.2, 0.2), Brightness = 2,
	})
	if not big then return end
	FX.burst(p, 1, {
		Texture = ID.Ring, Color = ColorSequence.new(PALE, DEEP), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NumberRange.new(0.4),
		Speed = NumberRange.new(0.05), Size = NumberSequence.new(3, 18), Transparency = NumberSequence.new(0, 1), Brightness = 2.5,
	})
	for i = 1, 9 do -- pieces of the block fly apart
		local angle, size = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(0.5, 1.1)
		local lump = FX.anchor(CFrame.new(at + Vector3.new(0, rng:NextNumber(-1.5, 2), 0)) * CFrame.Angles(angle, angle * 2, 0), Vector3.new(size * 1.6, size, size * 0.7), 1.1)
		lump.Material = Enum.Material.Neon
		lump.Color = ({ PALE, CYAN, DEEP })[1 + i % 3]
		lump.Transparency = 0.1
		lump.Anchored = false
		lump.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * rng:NextNumber(12, 28), rng:NextNumber(14, 38), math.sin(angle) * rng:NextNumber(12, 28))
		lump.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-18, 18), rng:NextNumber(-18, 18), rng:NextNumber(-18, 18))
	end
end

local function frozen(w: Worn, value: any)
	local at = w.root.Position
	if value ~= true then
		if #w.ice == 0 then return end
		clear(w.ice)
		shards(at, value == "shatter")
		FX.sound(FX.anchor(CFrame.new(at), Vector3.one * 0.2, 2), "HitSound", if value == "shatter" then 1 else 0.5, 1.7)
		return
	end
	clear(w.ice)
	local turn = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local block = part(Vector3.new(3, 1, 3), Color3.fromRGB(125, 205, 255), 0.5, w.folder)
	block.Material = Enum.Material.Ice
	block.CFrame = turn * CFrame.new(0, -2.5, 0)
	TweenService:Create(block, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(4.6, 6.4, 4.2), CFrame = turn * CFrame.new(0, 0.1, 0) * CFrame.Angles(0.04, 0, 0.05) }):Play()
	table.insert(w.ice, block)
	for i = 1, 7 do
		local lean = rng:NextNumber(0.25, 0.6)
		crystal(w, turn * CFrame.Angles(0, i / 7 * 2 * math.pi, 0) * CFrame.new(0, -3, 2) * CFrame.Angles(lean, 0, 0), rng:NextNumber(3, 5.2))
	end
	shards(at - Vector3.new(0, 1, 0), false)
	FX.sound(w.holder, "Thunder", 0.5, 1.8)
end

local function charge(w: Worn, count: number)
	clear(w.charges)
	for i = 1, count do
		local ball = part(Vector3.one * (0.34 + 0.03 * count), if i % 2 == 0 then Color3.fromRGB(200, 60, 245) else Color3.fromRGB(135, 60, 250), 0, w.folder) -- small and deep violet: pale ones melt into one white blot
		ball.Shape = Enum.PartType.Ball
		ball.Material = Enum.Material.Neon
		table.insert(w.charges, ball)
	end
end

function Status.set(target: Model, kind: string, value: any)
	local w = wear(target)
	if not w then return end
	if kind == "burn" then
		burn(target, w, value)
	elseif kind == "cold" then
		cold(target, w, value)
	elseif kind == "poison" then
		venom(target, w, value)
	elseif kind == "frozen" then
		frozen(w, value)
	elseif kind == "charge" then
		charge(w, value)
	elseif kind == "detonate" then
		charge(w, 0)
		Atom.blast(w.root.Position - Vector3.new(0, 2.9, 0), 0.7 + 0.2 * value)
	end
	if #w.burn + #w.cold + #w.venom + #w.ice + #w.charges == 0 then -- nothing left to show
		worn[target] = nil
		task.delay(1.3, function() w.folder:Destroy() end)
	end
end

return Status
