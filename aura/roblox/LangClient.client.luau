-- Puts English words over the Russian ones for everybody whose Roblox speaks another language (the words are in Lang).
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RUSSIAN = { ru = true, be = true, kk = true }
if RUSSIAN[string.lower(string.sub(LocalizationService.RobloxLocaleId, 1, 2))] then return end
local Lang = require(ReplicatedStorage:WaitForChild("Lang")) :: any

local function adopt(item: Instance)
	local key = if item:IsA("TextLabel") or item:IsA("TextButton") then "Text" elseif item:IsA("TextBox") then "PlaceholderText" elseif item:IsA("Humanoid") then "DisplayName" else nil
	if not key then return end
	if key == "DisplayName" and item.Parent and Players:GetPlayerFromCharacter(item.Parent) then return end -- the names of players are their own
	local function turn()
		local now = (item :: any)[key]
		local new = Lang.english(now)
		if new ~= now then (item :: any)[key] = new end
	end
	item:GetPropertyChangedSignal(key):Connect(turn)
	turn()
end
for _, place in { Players.LocalPlayer:WaitForChild("PlayerGui"), workspace } do
	place.DescendantAdded:Connect(adopt)
	for _, item in place:GetDescendants() do adopt(item) end
end
