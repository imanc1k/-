-- The coats of the costumes swing: they fly up behind a runner, swing out in a turn, lift in a fall and never go through the legs. Far away they hang still.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Costume = require(ReplicatedStorage:WaitForChild("Costume")) :: any
local NEAR = 110

type Coat = { folder: Instance, root: BasePart, joints: { Motor6D }, lift: { number }, sway: { number }, look: Vector3 }
-- How far the coat has to stand off so that a leg that swings back stays under it: the angle at the hip to the knee and to the heel.
local LEGS = { "RightLowerLeg", "LeftLowerLeg", "RightFoot", "LeftFoot", "Right Leg", "Left Leg" }
local function room(character: Instance, waist: BasePart): number
	local most = 0
	for i, name in LEGS do
		local limb = character:FindFirstChild(name)
		if not limb or not limb:IsA("BasePart") then continue end
		local at = waist.CFrame:PointToObjectSpace(if i > 4 then limb.CFrame * Vector3.new(0, -limb.Size.Y / 2, 0) else limb.Position)
		if at.Z > 0 then most = math.max(most, math.atan2(at.Z + 0.1, math.max(-at.Y, 0.3))) end
	end
	return math.min(most, 1.35)
end
local coats: { [Player]: Coat } = {}
local function coatOf(player: Player): Coat?
	local character = player.Character
	local folder = character and character:FindFirstChild(Costume.FOLDER)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local old = coats[player]
	if not folder or not root then
		coats[player] = nil
		return nil
	end
	if old and old.folder == folder and #old.joints == (folder:GetAttribute("Tails") or 0) then return old end
	local coat: Coat = { folder = folder, root = root, joints = {}, lift = {}, sway = {}, look = root.CFrame.LookVector }
	for i = 1, folder:GetAttribute("Tails") or 0 do
		local joint = folder:FindFirstChild("CoatTail" .. i, true) :: Motor6D?
		if not joint then break end -- it comes over the network piece by piece
		coat.joints[i], coat.lift[i], coat.sway[i] = joint, 0.1, 0
	end
	coats[player] = coat
	return coat
end
Players.PlayerRemoving:Connect(function(player) coats[player] = nil end)

RunService.PreSimulation:Connect(function(dt: number) -- after the animations of the engine, before the picture
	local camera, now = workspace.CurrentCamera, os.clock()
	for _, player in Players:GetPlayers() do
		local coat = coatOf(player)
		if not coat or not camera or (camera.CFrame.Position - coat.root.Position).Magnitude > NEAR then continue end
		local cf, speed = coat.root.CFrame, coat.root.AssemblyLinearVelocity
		local own = cf:VectorToObjectSpace(speed)
		local turn = cf.RightVector:Dot(coat.look) / math.max(dt, 1 / 240) -- how fast he turns
		coat.look = cf.LookVector
		local run, fall = math.clamp(-own.Z / 24, -0.3, 1.6), math.clamp(-speed.Y / 50, -0.25, 1.3)
		local waist = coat.joints[1] and coat.joints[1].Part0
		local free = if waist then room(player.Character :: Model, waist) else 0
		local side = math.clamp(own.X / 60 + turn * 0.05, -0.6, 0.6)
		for i, joint in coat.joints do
			local gust = math.sin(now * (2.1 + 5 * math.max(run, 0)) - i * 0.95) * (0.035 + 0.07 * math.max(run, 0)) * (0.6 + 0.3 * i)
			local lift = math.max((if i == 1 then 0.12 + 0.5 * run + 0.55 * fall else 0.02 + 0.16 * run + 0.3 * fall) + gust, if i == 1 then 0.08 else -0.12)
			coat.lift[i] += (lift - coat.lift[i]) * (1 - math.exp(-(13 - 2.5 * i) * dt))
			coat.sway[i] += (side * (0.35 + 0.15 * i) + gust * 0.35 - coat.sway[i]) * (1 - math.exp(-(11 - 2 * i) * dt))
			if i == 1 then coat.lift[1] = math.max(coat.lift[1], free) end
			joint.Transform = CFrame.Angles(-coat.lift[i], 0, coat.sway[i])
		end
	end
end)
