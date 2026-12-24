-- Aiming. The ultimate: on touch hold the button and drag, a tap picks the nearest enemy; on a keyboard hold the key and point with the mouse.
-- Everything else goes at once (Aim.quick): to what lies under the cursor, on touch to the nearest enemy.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Heroes = require(ReplicatedStorage:WaitForChild("HeroData")) :: any

local AIM, RING, FLOW = "rbxassetid://__AIM__", "rbxassetid://__RINGWHITE__", "rbxassetid://__FLOW__"
local REACH = 95 -- pixels of dragging for the full range
local DEAD = 16 -- closer than this to the start means "not dragging"
local FLAT = Vector3.new(1, 0, 1)
local Aim = {}

type Session = {
	character: Model, root: BasePart, range: number, input: InputObject?, from: Vector3, now: Vector3, moved: boolean, cancelled: boolean, target: Vector3,
	items: { Instance }, marker: Part, ring: Part, done: (Vector3?) -> (), connections: { RBXScriptConnection },
}
local session: Session? = nil

local function floorAt(at: Vector3, character: Model): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { character }
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then table.insert(ignore, item) end
	end
	params.FilterDescendantsInstances = ignore
	local roof = workspace:Raycast(at, Vector3.new(0, 30, 0), params) -- as on the server: under a ceiling the floor below it counts
	local hit = workspace:Raycast(if roof then roof.Position - Vector3.new(0, 0.2, 0) else at + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), params)
	return if hit then hit.Position else at - Vector3.new(0, 2.9, 0)
end

type Seeker = { character: Model, root: BasePart, range: number } -- what is needed to look for somebody
local function nearest(s: Seeker): (Vector3, BasePart?) -- closest enemy, those in front of the camera first
	local look = workspace.CurrentCamera.CFrame.LookVector * FLAT
	local best, score = nil :: BasePart?, math.huge
	for _, item in workspace:GetChildren() do
		local humanoid = item:IsA("Model") and item ~= s.character and item:FindFirstChildOfClass("Humanoid")
		local root = humanoid and item:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not humanoid or not root or humanoid.Health <= 0 then continue end
		local way = (root.Position - s.root.Position) * FLAT
		if way.Magnitude > s.range then continue end
		local value = way.Magnitude * (if way:Dot(look) >= 0 then 1 else 2.5)
		if value < score then best, score = root, value end
	end
	if best then return best.Position, best end
	local ahead = if look.Magnitude > 0.05 then look.Unit else s.root.CFrame.LookVector * FLAT
	return s.root.Position + ahead * math.min(22, s.range), nil
end

-- The cursor lies on somebody's body: they are meant, not the floor far behind them.
local function under(s: Seeker, ray: Ray): Vector3?
	local best, score = nil :: Vector3?, 1
	for _, item in workspace:GetChildren() do
		local humanoid = item:IsA("Model") and item ~= s.character and item:FindFirstChildOfClass("Humanoid")
		local root = humanoid and item:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not humanoid or not root or humanoid.Health <= 0 or ((root.Position - s.root.Position) * FLAT).Magnitude > s.range then continue end
		local way = root.Position - ray.Origin
		local depth = way:Dot(ray.Direction)
		if depth <= 0 then continue end
		local miss = (way - ray.Direction * depth).Magnitude / (3 + depth * 0.03) -- a little more room far away
		if miss < score then best, score = root.Position, miss end
	end
	return best
end

local function cursor(s: Seeker): Vector3 -- where the mouse points: a body or the floor
	local mouse = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
	local body = under(s, ray)
	if body then return body end
	local down = s.root.Position.Y - 2.9 - ray.Origin.Y
	local offset = if ray.Direction.Y > -0.02 or down > 0 then ray.Direction * FLAT * 1000 else (ray.Origin + ray.Direction * (down / ray.Direction.Y) - s.root.Position) * FLAT
	return s.root.Position + (if offset.Magnitude > s.range then offset.Unit * s.range else offset)
end

local function pointed(s: Session): Vector3
	if not s.input then return cursor(s) end
	local camera = workspace.CurrentCamera
	local drag = s.now - s.from
	local pixels = math.sqrt(drag.X ^ 2 + drag.Y ^ 2)
	if pixels > DEAD then s.moved = true end
	s.cancelled = s.moved and pixels <= DEAD -- dragged out and back again
	if not s.moved or s.cancelled then return (nearest(s)) end
	local look, right = camera.CFrame.LookVector * FLAT, camera.CFrame.RightVector * FLAT
	if look.Magnitude < 0.05 then look = camera.CFrame.UpVector * FLAT end
	return s.root.Position + (right.Unit * (drag.X / pixels) - look.Unit * (drag.Y / pixels)) * s.range * math.min((pixels - DEAD) / (REACH - DEAD), 1)
end

-- For everything that is cast at once: a place on the floor within `range`. `touch`: there is no cursor (fingers), or it lies on a button and points at nothing.
function Aim.quick(character: Model, range: number, touch: boolean): Vector3?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return nil end
	local s: Seeker = { character = character, root = root, range = range }
	local place = if touch then nearest(s) else cursor(s)
	return floorAt(place, character)
end

local function finish(s: Session, target: Vector3?)
	if session ~= s then return end
	session = nil
	for _, c in s.connections do c:Disconnect() end
	for _, item in s.items do item:Destroy() end
	s.done(target)
end

local function plate(texture: string, color: Color3, size: number, transparency: number): (Part, Decal)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(size, 0.05, size)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = texture
	d.Color3 = Color3.new(color.R * 1.8, color.G * 1.8, color.B * 1.8)
	d.Transparency = transparency
	d.Parent = p
	p.Parent = workspace
	return p, d
end

function Aim.state(): string? -- what the button should say
	return if not session then nil elseif session.cancelled then "cancel" else "aim"
end

function Aim.cancel()
	if session then finish(session, nil) end
end

-- `input`: the finger or mouse button holding the on-screen button; nil when a key is held, then call Aim.release().
function Aim.start(character: Model, kind: string, color: Color3, input: InputObject?, done: (Vector3?) -> ())
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if session or not root then return end
	local power = (Moves.powers[kind] or Heroes.list[kind].powers).ult
	local radius, range = power.radius, Moves.ult.range
	local marker = plate(AIM, color, radius * 2.15, 0)
	local ring = plate(RING, color, range * 2.3, 0.6)
	local lane: { Part } = {} -- `path`: it does not strike a place but everything in front of him, so the whole strip is shown
	if power.path then
		marker.Transparency = 1;
		(marker:FindFirstChildOfClass("Decal") :: Decal).Transparency = 1
		local strip, flow = plate(FLOW, color, 1, 0.55)
		flow.Face = Enum.NormalId.Top
		lane[1] = strip
		for i = 2, 3 do
			local edge = plate(FLOW, color, 1, 1)
			edge.Material, edge.Color, edge.Transparency = Enum.Material.Neon, color, 0.35
			lane[i] = edge
		end
	end
	local hand, spot = Instance.new("Attachment"), Instance.new("Attachment")
	hand.Position = Vector3.new(0, 1, 0)
	hand.Parent = ring
	spot.Parent = marker
	local arc = Instance.new("Beam") -- shows the way from the character to the place
	arc.Attachment0, arc.Attachment1 = hand, spot
	arc.Texture = FLOW
	arc.TextureMode = Enum.TextureMode.Static
	arc.TextureLength, arc.TextureSpeed = 10, 2
	arc.Width0, arc.Width1 = 0.6, 1.8
	arc.Segments = 20
	arc.FaceCamera = true
	arc.LightEmission, arc.LightInfluence = 0.6, 0
	arc.Color = ColorSequence.new(color)
	arc.Transparency = NumberSequence.new(0.6, 0.1)
	arc.Parent = marker
	local start = if input then input.Position else Vector3.zero
	local s: Session = {
		character = character, root = root, range = range, input = input, from = start, now = start, moved = false, cancelled = false, target = root.Position,
		items = { marker, ring, table.unpack(lane) }, marker = marker, ring = ring, done = done, connections = {},
	}
	session = s
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local shown: Vector3? = nil
	local function step(dt: number)
		if not character.Parent or not root.Parent or not humanoid or humanoid.Health <= 0 then finish(s, nil) return end
		s.target = floorAt(pointed(s), character)
		shown = if shown then shown:Lerp(s.target, 1 - math.exp(-dt * 22)) else s.target
		local at = shown :: Vector3
		marker.CFrame = CFrame.new(at + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, os.clock() * 0.8, 0)
		ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.7, 0))
		local high = math.clamp((at - root.Position).Magnitude * 0.45, 4, 26)
		-- both ends of the arc leave straight up
		hand.WorldCFrame = CFrame.new(root.Position + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		spot.WorldCFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
		arc.CurveSize0, arc.CurveSize1 = high, -high
		arc.Enabled = not s.cancelled and #lane == 0
		local way = (at - root.Position) * FLAT
		if #lane > 0 and way.Magnitude > 0.5 then
			local middle = CFrame.lookAlong(root.Position - Vector3.new(0, 2.65, 0), way.Unit) * CFrame.new(0, 0, -power.path / 2 - 1.5)
			lane[1].Size, lane[1].CFrame = Vector3.new(radius * 2, 0.05, power.path), middle
			for i = 2, 3 do lane[i].Size, lane[i].CFrame = Vector3.new(0.35, 0.08, power.path), middle * CFrame.new((i * 2 - 5) * radius, 0, 0) end
		end
	end
	step(0)
	if session ~= s then return end
	table.insert(s.connections, RunService.RenderStepped:Connect(step))
	if input then
		table.insert(s.connections, UserInputService.InputChanged:Connect(function(changed: InputObject)
			if changed == input or (input.UserInputType == Enum.UserInputType.MouseButton1 and changed.UserInputType == Enum.UserInputType.MouseMovement) then s.now = changed.Position end
		end))
		table.insert(s.connections, UserInputService.InputEnded:Connect(function(ended: InputObject)
			if ended ~= input then return end
			if input.UserInputType == Enum.UserInputType.Touch then s.now = ended.Position end
			local place = pointed(s)
			finish(s, if s.cancelled then nil else floorAt(place, character))
		end))
	end
	table.insert(s.connections, UserInputService.WindowFocusReleased:Connect(function() finish(s, nil) end))
end

function Aim.release() -- the key was let go
	local s = session
	if s and not s.input then finish(s, floorAt(pointed(s), s.character)) end
end

return Aim
