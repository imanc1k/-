-- The music: a calm piece on the island, a fast one while the eclipse is there or for whoever is in the cave of the dragon. In the film of an ultimate it steps back, the settings turn it off.
-- Written and played by src/music.py. The pieces fade into each other; without the numbers of the uploads there is silence and nothing else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Boss = require(ReplicatedStorage:WaitForChild("BossData")) :: any
local Scene = require(ReplicatedStorage:WaitForChild("UltScene")) :: any
local player = Players.LocalPlayer

type Piece = { sound: Sound, loud: number }
local pieces: { [string]: Piece } = {}
for name, own in { calm = { "__MUSICCALM__", 0.2 }, boss = { "__MUSICBOSS__", 0.32 } } do
	local id, loud = own[1] :: string, own[2] :: number
	if not string.match(id, "^%d+$") then continue end
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Looped, sound.Volume = "Music_" .. name, "rbxassetid://" .. id, true, 0
	sound.Parent = SoundService
	pieces[name] = { sound = sound, loud = loud }
end
if not next(pieces) then return end

local NEAR = 120 -- of the middle of the cave
local function wanted(): string
	if workspace:GetAttribute("Event") == "eclipse" then return "boss" end
	local state = workspace:GetAttribute("BossState")
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if (state == "enter" or state == "fight") and body and (body.Position - Boss.CAVE.Position).Magnitude < NEAR then return "boss" end
	return "calm"
end
while true do
	local dt = task.wait(0.1)
	local now = if player:GetAttribute("Set_music") == false then nil else wanted()
	for name, piece in pieces do
		local goal = if name == now then piece.loud * (if Scene.running() then 0.35 else 1) else 0
		local volume = piece.sound.Volume
		volume += math.clamp(goal - volume, -piece.loud * dt / 1.6, piece.loud * dt / 2.4) -- goes faster than it comes
		if goal > 0 and not piece.sound.Playing then piece.sound:Play() end -- each from its beginning
		if volume <= 0.001 and goal == 0 and piece.sound.Playing then piece.sound:Stop() end
		piece.sound.Volume = math.max(volume, 0)
	end
end
