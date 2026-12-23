-- How the own hero moves: he gains speed, breaks into a run, slides a little when he stops or is hit, falls faster than he rises and jumps a second time in the air.
-- Only the client of the player runs this. The server says how fast somebody may go (attributes Pace and Speed of the Humanoid, see setSpeed in CombatServer).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local FLAT = Vector3.new(1, 0, 1)
local State = Enum.HumanoidStateType

local Movement = {}
Movement.RUN = 1.5 -- a run is so many times faster than a walk
local GAIN = 12 -- from walking to running, studs per second each second: about 0.7 s
local GRIP, AIR_GRIP = 190, 95 -- how quickly the direction changes
local STOP, AIR_STOP = 110, 22 -- how quickly he stops without a stick
local LEAD = 14 -- a wall in the way: no more speed than this above the real one
local FALL, FASTEST = 0.45, -130 -- extra gravity on the way down, the fastest fall
local COYOTE, BUFFER, PRESS = 0.12, 0.15, 0.12 -- a jump just too late, just too early, a finger that still holds the button
local SECOND = 0.9 -- height of the second jump, a part of the first

local velocity = Vector3.zero -- what the hero wants to do, flat
local thrown: { till: number, turn: boolean }? = nil
local body: Model? = nil
local left, jumped, second = 0, false, false -- when he left the ground, by a jump, has he used the second one
local pressed, waiting = 0, 0
local onHop: (Model, BasePart) -> () = function() end
local onLand: (BasePart, number) -> () = function() end

local controls: any = nil
task.spawn(function()
	pcall(function() controls = (require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)) :: any):GetControls() end)
end)

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then return nil, nil end
	return humanoid, root
end

local function airborne(humanoid: Humanoid): boolean
	local state = humanoid:GetState()
	return state == State.Freefall or state == State.Jumping
end

-- Where the stick or the keys point in the world, 0 to 1 long. Humanoid.MoveDirection cannot be used: it holds what this module has told the hero.
function Movement.wish(): Vector3
	local humanoid = parts()
	if not humanoid then return Vector3.zero end
	local camera = workspace.CurrentCamera
	local ok, stick = pcall(function()
		local active = controls.activeController
		if active and active.IsMoveVectorCameraRelative and not active:IsMoveVectorCameraRelative() then return nil end -- walks to a clicked place
		return controls:GetMoveVector()
	end)
	if not ok or typeof(stick) ~= "Vector3" or not camera then return humanoid.MoveDirection * FLAT end
	local right = camera.CFrame.RightVector * FLAT
	if right.Magnitude < 0.01 then return Vector3.zero end
	right = right.Unit
	local ahead = Vector3.yAxis:Cross(right)
	local way = right * stick.X - ahead * stick.Z
	return if way.Magnitude > 1 then way.Unit else way
end

local function toward(from: Vector3, to: Vector3, most: number): Vector3
	local way = to - from
	return if way.Magnitude <= most then to else from + way.Unit * most
end

local function release(humanoid: Humanoid)
	if thrown and thrown.turn then humanoid.AutoRotate = not player:GetAttribute("ShiftLock") end
	thrown = nil
end

-- Nobody runs into somebody else: at this speed the hero would climb on him and hop. What leads into a body is taken away, along it he slides on.
local KEEP, SOFT = 2.8, 9 -- studs between the middles, how softly he is stopped before that
local bodies: { BasePart }, looked = {}, 0
local function near() -- everybody who stands about, looked up four times a second
	if os.clock() > looked + 0.25 then
		looked = os.clock()
		table.clear(bodies)
		for _, model in workspace:GetChildren() do
			local other = if model:IsA("Model") and model ~= player.Character and not model:GetAttribute("Radius") then model:FindFirstChildOfClass("Humanoid") else nil -- a boss has a Radius
			local middle = if other and other.Health > 0 then model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			if middle then table.insert(bodies, middle) end
		end
	end
end
-- The same stick as it is held, without the camera: X to the right, Z towards the player. For the dragon somebody steers.
function Movement.stick(): Vector3
	local ok, stick = pcall(function() return controls:GetMoveVector() end)
	return if ok and typeof(stick) == "Vector3" then stick else Vector3.zero
end

-- `straight`: a blow stops in front of him instead of sliding past.
function Movement.beside(root: BasePart, way: Vector3, straight: boolean?): Vector3
	near()
	for _, middle in bodies do
		if not middle.Parent then continue end
		local to = middle.Position - root.Position
		if math.abs(to.Y) > 3.5 then continue end
		to *= FLAT
		local far = to.Magnitude
		if far > 14 or far < 0.05 then continue end
		local into, most = way:Dot(to.Unit), math.max(far - KEEP, 0) * SOFT
		if into > most then way = if straight and into > way.Magnitude * 0.5 then way * (most / into) else way - to.Unit * (into - most) end
	end
	return way
end
-- Who stands close in front of him: a blow turns to him, so that a target a little to the side is not missed.
function Movement.front(root: BasePart, range: number): BasePart?
	near()
	local best, far = nil :: BasePart?, range
	for _, middle in bodies do
		local to = middle.Position - root.Position
		local flat = to * FLAT
		if not middle.Parent or math.abs(to.Y) > 4 or flat.Magnitude < 0.05 or flat.Magnitude >= far then continue end
		if root.CFrame.LookVector:Dot(flat.Unit) > 0.2 then best, far = middle, flat.Magnitude end
	end
	return best
end

function Movement.limits(humanoid: Humanoid): (number, number) -- walking and running speed now
	local base = humanoid:GetAttribute("Speed") or 16
	local pace = humanoid:GetAttribute("Pace") or base
	return pace, if pace >= base then pace * Movement.RUN else pace -- cold, stunned or held: no running
end

local function step(dt: number)
	dt = math.min(dt, 0.1)
	local humanoid, root = parts()
	if not humanoid or not root then
		velocity, thrown = Vector3.zero, nil
		return
	end
	local pace, top = Movement.limits(humanoid)
	local real = root.AssemblyLinearVelocity * FLAT
	local state = humanoid:GetState()
	local free = not root.Anchored and not humanoid.Sit and not humanoid.PlatformStand
		and (state == State.Running or state == State.RunningNoPhysics or state == State.Landed or state == State.Freefall or state == State.Jumping)
	if thrown and (os.clock() > thrown.till or not free) then release(humanoid) end
	if not free then -- knocked down, frozen, climbing: that is not ours
		velocity = if root.Anchored then Vector3.zero else real
		if humanoid.WalkSpeed ~= pace then humanoid.WalkSpeed = pace end
		return
	end
	if root:FindFirstChildOfClass("LinearVelocity") then -- a dash or a blow pushes him: go on with that speed afterwards
		velocity = if real.Magnitude > top then real.Unit * top else real
		return
	end

	local air = airborne(humanoid)
	local wish = Movement.wish()
	if wish.Magnitude < 0.05 or pace <= 0 then
		velocity = toward(velocity, Vector3.zero, (if air then AIR_STOP else STOP) * dt)
	else
		local way = wish.Unit
		if player:GetAttribute("ShiftLock") and root.CFrame.LookVector:Dot(way) < 0.3 then top = pace end -- nobody runs backwards
		local along = velocity:Dot(way)
		local goal = if along < pace * 0.95 then pace else math.min(along + GAIN * dt, top)
		velocity = toward(velocity, way * math.min(goal, top * wish.Magnitude), (if air then AIR_GRIP else GRIP) * dt)
	end
	velocity = Movement.beside(root, velocity)
	local speed = velocity.Magnitude
	if speed > 0.01 then -- into a wall
		local most = math.max(real:Dot(velocity.Unit), 0) + LEAD
		if speed > most then velocity, speed = velocity.Unit * most, most end
	end
	local blocked = speed <= 0.5 and wish.Magnitude >= 0.05 and pace > 0 -- somebody stands there: he only turns to him
	local want = if speed > 0.5 then speed elseif blocked then 0.5 else pace
	if math.abs(humanoid.WalkSpeed - want) > 0.05 then humanoid.WalkSpeed = want end
	if speed > 0.5 then humanoid:Move(velocity.Unit) elseif blocked then humanoid:Move(wish.Unit) end
end

-- A hit throws him: he slides and slows down by himself instead of stopping dead. He keeps looking where he looked.
function Movement.push(push: Vector3)
	local humanoid = parts()
	if not humanoid then return end
	velocity = push * FLAT
	local turn = if thrown then thrown.turn else humanoid.AutoRotate
	thrown = { till = os.clock() + 0.35, turn = turn }
	humanoid.AutoRotate = false
end

-- After a dash: on with a run if the stick is held, else a short slide.
function Movement.carry(way: Vector3)
	local humanoid = parts()
	if not humanoid then return end
	local _, top = Movement.limits(humanoid)
	velocity = way * top
end

-- Jumps ----------------------------------------------------------------------------
local function leap(humanoid: Humanoid, root: BasePart, part: number)
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * humanoid.JumpHeight * part), v.Z)
end

function Movement.jump() -- the button was pressed; from the ground Roblox jumps by itself
	local now = os.clock()
	local fresh = now - pressed > PRESS -- a phone asks again and again while the finger is down
	pressed = now
	local humanoid, root = parts()
	if not fresh or not humanoid or not root or root.Anchored or humanoid.PlatformStand then return end
	if humanoid:GetState() ~= State.Freefall then return end
	local character = root.Parent :: Model
	local base = humanoid:GetAttribute("Speed") or 16
	if character:GetAttribute("Stunned") or (humanoid:GetAttribute("Pace") or base) <= 3 then return end
	if not jumped and now - left < COYOTE then
		jumped = true
		leap(humanoid, root, 1)
	elseif not second then
		second = true
		leap(humanoid, root, SECOND)
		velocity = toward(velocity, Movement.wish() * math.max(velocity.Magnitude, 16), 30) -- a second jump may change the direction
		onHop(character, root)
	else
		waiting = now + BUFFER
	end
end

local fastest = 0
local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then return end
	body, velocity, thrown = character, Vector3.zero, nil
	left, jumped, second, waiting, fastest = 0, false, false, 0, 0
	humanoid.StateChanged:Connect(function(_, new)
		if player.Character ~= character then return end
		if new == State.Jumping then
			jumped = true
		elseif new == State.Freefall then
			left = os.clock()
		elseif new == State.Landed or new == State.Running or new == State.Swimming or new == State.Climbing or new == State.Seated then
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if new == State.Landed and root and fastest < -55 then onLand(root, -fastest) end
			jumped, second, fastest = false, false, 0
			if waiting > os.clock() and new ~= State.Seated then
				waiting = 0
				humanoid:ChangeState(State.Jumping)
			end
		end
	end)
end

RunService.PreSimulation:Connect(function(dt: number)
	local humanoid, root = parts()
	if not humanoid or not root or root.Anchored or humanoid:GetState() ~= State.Freefall or root:FindFirstChildOfClass("LinearVelocity") then return end
	local v = root.AssemblyLinearVelocity
	fastest = math.min(fastest, v.Y)
	if v.Y < 0 and v.Y > FASTEST then root.AssemblyLinearVelocity = v - Vector3.new(0, workspace.Gravity * FALL * math.min(dt, 0.05), 0) end
end)

-- `hop` and `land` show the second jump and a hard landing.
function Movement.start(hop: (Model, BasePart) -> (), land: (BasePart, number) -> ())
	onHop, onLand = hop, land
	RunService:BindToRenderStep("Movement", Enum.RenderPriority.Input.Value + 1, step) -- right after Roblox has read the stick
	UserInputService.JumpRequest:Connect(Movement.jump)
	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
end

-- Everybody leans into a run: degrees forward and to the side for this velocity.
function Movement.lean(root: BasePart): (number, number)
	local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity * FLAT)
	local k = math.clamp((v.Magnitude - 16) / 10, 0, 1)
	if k <= 0 then return 0, 0 end
	return math.clamp(v.Z / v.Magnitude, -1, 1) * 11 * k, -math.clamp(v.X / v.Magnitude, -1, 1) * 9 * k
end

return Movement
