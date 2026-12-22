-- Turns the aura on/off per character. Visuals are drawn by AuraClient on every player's device.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local TAG = "ElectricAura"
local COOLDOWN = 0.4

local toggle = Instance.new("RemoteEvent")
toggle.Name = "ToggleElectricAura"
toggle.Parent = ReplicatedStorage

local lastUse: { [Player]: number } = {}

toggle.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastUse[player] or 0) < COOLDOWN then return end
	lastUse[player] = now

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return end

	if CollectionService:HasTag(character, TAG) then
		CollectionService:RemoveTag(character, TAG)
	else
		CollectionService:AddTag(character, TAG)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
end)
