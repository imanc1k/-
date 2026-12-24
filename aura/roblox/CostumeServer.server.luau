-- Puts the costume on whoever has switched it on (player attribute "Costume") and plays a hero that has one; takes it off or changes it with the hero.
local Players = game:GetService("Players")
local Costume = require(game:GetService("ReplicatedStorage"):WaitForChild("Costume")) :: any

local turns: { [Player]: number } = {} -- only the newest change counts
local function dress(player: Player)
	local turn = (turns[player] or 0) + 1
	turns[player] = turn
	local character = player.Character
	if not character then return end
	local kind = if player:GetAttribute("Costume") then player:GetAttribute("Hero") else nil
	if not kind or not Costume.list[kind] then
		Costume.off(character)
		return
	end
	for _ = 1, 40 do -- the limbs get their real size only with the look of the player
		if player:HasAppearanceLoaded() then break end
		task.wait(0.2)
	end
	if turns[player] ~= turn or player.Character ~= character or not character.Parent then return end
	Costume.wear(character, kind)
end
local function meet(player: Player)
	player:GetAttributeChangedSignal("Costume"):Connect(function() dress(player) end)
	player:GetAttributeChangedSignal("Hero"):Connect(function() dress(player) end)
	player.CharacterAdded:Connect(function() task.defer(dress, player) end)
	dress(player)
end
Players.PlayerAdded:Connect(meet)
Players.PlayerRemoving:Connect(function(player) turns[player] = nil end)
for _, player in Players:GetPlayers() do task.spawn(meet, player) end
