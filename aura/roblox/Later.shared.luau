-- Throws things away after a while. The service Debris remembers 1000 things at most and destroys the oldest ones at once when there are more:
-- in a big fight that took the aura off a hero and would take a boss off the arena. This one has no limit.
local FOREVER = 1e5
local Later = {}

function Later:AddItem(item: Instance, life: number)
	if life < FOREVER then task.delay(life, item.Destroy, item) end
end

return Later
