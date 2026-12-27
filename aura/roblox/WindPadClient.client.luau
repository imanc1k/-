-- The columns of wind on the meadow (IslandShapes.pads): whoever steps into one flies up to the island above the waterfall. A crate waits there now and then (HillServer).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local FX = require(ReplicatedStorage:WaitForChild("CombatFX")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local Island = require(ReplicatedStorage:WaitForChild("IslandShapes")) :: any
local player = Players.LocalPlayer
local V = Vector3.new

local WIDE = 4.6 -- of the column, half
local OVER = 13 -- so far above the island he flies before he comes down on it
local PALE = Color3.fromRGB(214, 250, 246)
local pads: { { at: Vector3, goal: Vector3 } } = Island.pads()

local function rootOf(): (BasePart?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?, humanoid
end
local function free(root: BasePart, humanoid: Humanoid): boolean
	local body = root.Parent :: Model
	return humanoid.Health > 0 and not root.Anchored and not body:GetAttribute("Stunned") and not body:GetAttribute("Held") and not body:GetAttribute("Caged")
end

local function fly(root: BasePart, humanoid: Humanoid, goal: Vector3) -- straight up first, or he would hit the edge of the island. The LinearVelocity tells Movement to keep its hands off
	local from = root.Position
	local way = goal + V(0, 3, 0) - from
	local g = workspace.Gravity * 0.55
	local rise = math.sqrt(2 * (way.Y + OVER) / g)
	local time = rise + math.sqrt(2 * OVER / g)
	local start = rise * 0.5 -- until then he only rises
	local hold = Instance.new("Attachment")
	hold.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0, push.RelativeTo, push.MaxForce = hold, Enum.ActuatorRelativeTo.World, 1e6
	push.VectorVelocity = V(0, g * rise, 0)
	push.Parent = root
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	FX.shake(0.3, 0.3)
	local puff = FX.anchor(CFrame.new(from - V(0, 2.6, 0)), V(6, 0.2, 6), 2)
	FX.sound(puff, "Whoosh", 0.9, 0.8)
	FX.burst(puff, 18, { Texture = "rbxassetid://__GLOWWHITE__", Color = ColorSequence.new(PALE), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(20, 44), SpreadAngle = Vector2.new(16, 16), Size = NumberSequence.new(0.5, 0), LightEmission = 0.6 })
	local began = os.clock()
	while push.Parent and os.clock() - began < time and free(root, humanoid) do
		local t = os.clock() - began
		local side = if t < start then 0 else 1 / (time - start)
		push.VectorVelocity = V(way.X * side, g * rise - g * t, way.Z * side)
		if t > rise and humanoid.FloorMaterial ~= Enum.Material.Air then break end
		RunService.Heartbeat:Wait()
	end
	push:Destroy()
	hold:Destroy()
end

while true do
	task.wait(0.1)
	local root, humanoid = rootOf()
	if not root or not humanoid or player:GetAttribute("Entering") or Scene.running() or root:FindFirstChildOfClass("LinearVelocity") or not free(root, humanoid) then continue end
	for _, pad in pads do
		local way = root.Position - pad.at
		if way.Y < 8 and way.Y > -2 and V(way.X, 0, way.Z).Magnitude < WIDE then
			fly(root, humanoid, pad.goal)
			task.wait(0.4)
			break
		end
	end
end
