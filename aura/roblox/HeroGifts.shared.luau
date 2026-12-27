-- The gifts of the rebirth (RebirthData) and what they do: one button for every hero. Only the server uses this; the pictures are in GiftFX.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthData")) :: any
local Gifts = {}
local FLAT = Vector3.new(1, 0, 1)
local LEAST = 5 -- studs: a shorter jump is not worth the wait

-- api: remote, heal, solid (as in HeroPowers), wall(humanoid) and setWall(humanoid, wall?): what takes the blows for somebody
-- Gives back: use(player, character, humanoid, root, way) -> seconds until the next time, nil: it did not work now
function Gifts.bind(api: any): (Player, Model, Humanoid, BasePart, any) -> number?
	local act: { [string]: (Model, Humanoid, BasePart, any, any) -> boolean } = {}
	local function show(character: Model, ...) api.remote:FireAllClients("gift", character, ...) end

	function act.shield(character, humanoid, _, gift)
		local other = api.wall(humanoid)
		if other and other.till > os.clock() then return false end -- the sphere or the glass of his hero already stands there
		local wall: any = nil
		wall = { left = gift.hold, till = os.clock() + gift.time, touched = function(left: number) show(character, if left <= 0 then "broken" else "touch", math.max(left, 0) / gift.hold) end }
		api.setWall(humanoid, wall)
		show(character, "shield", gift.time)
		task.delay(gift.time, function()
			if api.wall(humanoid) == wall then api.setWall(humanoid, nil) end
		end)
		return true
	end

	function act.blink(character, humanoid, root, gift, way)
		if root.Anchored or humanoid.Sit or character:GetAttribute("Held") or character:GetAttribute("Caged") then return false end
		local look = if typeof(way) == "Vector3" and way.X == way.X and way.Z == way.Z and way.Magnitude < 3 then way * FLAT else Vector3.zero
		if look.Magnitude < 0.1 then look = root.CFrame.LookVector * FLAT end
		if look.Magnitude < 0.01 then return false end
		look = look.Unit
		local from, solid = root.Position, api.solid()
		local far = gift.range
		for _, high in { -1.4, 0, 1.6 } do -- never through a wall
			local hit = workspace:Raycast(from + Vector3.new(0, high, 0), look * (far + 2), solid)
			if hit and hit.Normal.Y < 0.5 then far = math.min(far, ((hit.Position - from) * FLAT).Magnitude - 2) end -- up a slope he may go
		end
		if far < LEAST then return false end
		local goal = from + look * far
		for d = far, LEAST, -3 do -- the farthest place with a floor; over an abyss without any he flies straight on
			local hit = workspace:Raycast(from + look * d + Vector3.new(0, 5, 0), Vector3.new(0, -17, 0), solid)
			if hit then
				goal = Vector3.new(hit.Position.X, math.max(hit.Position.Y + 3, if d == far then math.min(from.Y, hit.Position.Y + 8) else 0), hit.Position.Z)
				break
			end
		end
		character:PivotTo(CFrame.lookAlong(goal, look))
		root.AssemblyLinearVelocity = Vector3.zero
		show(character, "blink", from, goal)
		return true
	end

	function act.heal(character, humanoid, _, gift)
		if humanoid.Health >= humanoid.MaxHealth - 0.5 then return false end
		api.heal(character, humanoid, humanoid.MaxHealth * gift.part)
		show(character, "heal")
		return true
	end

	return function(player, character, humanoid, root, way)
		local gift = Rebirth.GIFTS[Rebirth.gift(player:GetAttribute("Rebirths"), player:GetAttribute("Set_gift")) or 0]
		if not gift or player:GetAttribute("Trial") then return nil end
		return if act[gift.id](character, humanoid, root, gift, way) then gift.cooldown else nil
	end
end

return Gifts
