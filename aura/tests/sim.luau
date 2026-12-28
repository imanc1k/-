-- A small pretend Roblox for Lune: virtual time, instances checked against the class database, server and client scripts in one world.
-- It finds wrong property names and types, errors in callbacks and things that are never cleaned up, and film.luau draws pictures from it.
-- It knows nothing about latency, streaming or real physics.
local fs, luau, process, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local V3, V2, CF, Color, Enum = R.Vector3, R.Vector2, R.CFrame, R.Color3, R.Enum
local Sim = { now = 0, step = 1 / 60, errors = {} :: { string }, warnings = {} :: { [string]: number }, assets = {} :: { [string]: boolean }, floor = 0, idle = nil :: any }
local DIR = process.cwd .. "roblox/"

local seen: { [string]: boolean } = {}
local function problem(text: string) -- the same one only once
	if seen[text] then return end
	seen[text] = true
	table.insert(Sim.errors, `{string.format("%.2f", Sim.now)} s: {text}`)
end
local function notice(text: string) Sim.warnings[text] = (Sim.warnings[text] or 0) + 1 end

-- Time ---------------------------------------------------------------------------------------------------------------------------
local heap, order, cancelled = {}, 0, setmetatable({}, { __mode = "k" }) :: any
local function less(a, b) return a.at < b.at or (a.at == b.at and a.n < b.n) end
local function push(at: number, co: thread, args: { any })
	order += 1
	local i = #heap + 1
	heap[i] = { at = at, n = order, co = co, args = args }
	while i > 1 and less(heap[i], heap[i // 2]) do
		heap[i], heap[i // 2] = heap[i // 2], heap[i]
		i //= 2
	end
end
local function pop(): any
	local top, last = heap[1], table.remove(heap) :: any
	if #heap == 0 then return top end
	heap[1] = last
	local i = 1
	while true do
		local k = i
		for c = i * 2, i * 2 + 1 do if heap[c] and less(heap[c], heap[k]) then k = c end end
		if k == i then return top end
		heap[i], heap[k] = heap[k], heap[i]
		i = k
	end
end
local function resume(co: thread, ...)
	if cancelled[co] then return end
	local ok, e = coroutine.resume(co, ...)
	if not ok then problem(tostring(e) .. "\n" .. debug.traceback(co)) end
end
local function thread(f: any): thread return if type(f) == "thread" then f else coroutine.create(f) end
local task_ = {
	wait = function(t: number?): number
		local from = Sim.now
		push(from + math.max(t or 0, Sim.step / 2), coroutine.running(), {})
		coroutine.yield()
		return Sim.now - from
	end,
	spawn = function(f, ...) local co = thread(f) resume(co, ...) return co end,
	delay = function(t: number, f, ...) local co = thread(f) push(Sim.now + math.max(t, 0), co, { ... }) return co end,
	defer = function(f, ...) local co = thread(f) push(Sim.now, co, { ... }) return co end,
	cancel = function(co) cancelled[co] = true end,
}
Sim.task = task_

local Signal = {}
Signal.__index = Signal
local function signal() return setmetatable({ list = {} }, Signal) end
function Signal:Connect(f)
	assert(type(f) == "function", "Connect needs a function")
	local c = { Connected = true, f = f, Disconnect = nil :: any }
	c.Disconnect = function()
		c.Connected = false
		local i = table.find(self.list, c)
		if i then table.remove(self.list, i) end
	end
	table.insert(self.list, c)
	return c
end
function Signal:Once(f)
	local c
	c = self:Connect(function(...) c:Disconnect() f(...) end)
	return c
end
function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...) push(Sim.now, co, { ... }) end)
	return coroutine.yield()
end
function Signal:Fire(...) for _, c in table.clone(self.list) do if c.Connected then task_.spawn(c.f, ...) end end end

-- Instances ----------------------------------------------------------------------------------------------------------------------
local db = R.getReflectionDatabase()
type Class = { name: string, props: { [string]: string }, defaults: { [string]: any }, is: { [string]: boolean } }
local classes: { [string]: Class } = {}
local function class(name: string): Class
	if classes[name] then return classes[name] end
	local d = db:FindClass(name)
	if not d then error(`Unable to create an Instance of type "{name}"`, 0) end
	local parent = if d.Superclass then class(d.Superclass) else nil
	local c = { name = name, props = if parent then table.clone(parent.props) else {}, defaults = if parent then table.clone(parent.defaults) else {}, is = if parent then table.clone(parent.is) else {} }
	for k, p in d.Properties do if tostring(p.Scriptability) ~= "None" then c.props[k] = p.Datatype end end
	for k, v in d.DefaultProperties do c.defaults[k] = v end
	c.is[name] = true
	classes[name] = c
	return c
end
local MISSING = { ClockTime = 14.2, -- what the database has no default for
	AssemblyLinearVelocity = V3.zero, AssemblyAngularVelocity = V3.zero, Transform = CF.identity, MoveDirection = V3.zero, FloorMaterial = Enum.Material.Plastic, AbsoluteSize = V2.new(200, 60),
	AbsolutePosition = V2.new(0, 0), ViewportSize = V2.new(1280, 720), LocalTransparencyModifier = 0, CameraOffset = V3.zero, TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, TimeLength = 1, IsLoaded = true, IsPlaying = false,
	GuiState = Enum.GuiState.Idle, TextFits = true, TextBounds = V2.new(100, 20), CurrentCamera = false, LocalPlayer = false, Character = false, UserId = 1, Health = 100, Material = Enum.Material.Plastic, KeyCode = Enum.KeyCode.World0, UserInputState = Enum.UserInputState.Begin,
}
local EVENTS = {}
for name in string.gmatch("Touched TouchEnded Died Destroying ChildAdded ChildRemoved DescendantAdded DescendantRemoving AncestryChanged Changed Activated InputBegan InputEnded InputChanged MouseButton1Click MouseButton1Down MouseButton1Up CharacterAdded CharacterRemoving PlayerAdded PlayerRemoving OnServerEvent OnClientEvent Event HealthChanged StateChanged JumpRequest Ended RenderStepped Heartbeat PreSimulation PreRender PreAnimation PostSimulation Stepped Triggered WindowFocusReleased WindowFocused LastInputTypeChanged MouseEnter MouseLeave MenuOpened MenuClosed FocusLost Focused", "%w+") do EVENTS[name] = true end

local mt, M, get, set = {}, {}, {}, {}
local game_, workspace_
local tagged: { [string]: { [any]: boolean } } = {}
local tagSignals = { added = {}, removed = {} } :: any
local tweens = {} -- running ones, by item and property

local function new(name: string, parent: any?): any
	local o = setmetatable({ _class = class(name), _p = {}, _kids = {}, _attr = {}, _sig = {}, _parent = nil, _dead = false }, mt)
	if name == "ParticleEmitter" then o._list, o._due = {}, 0 end
	if name == "Trail" then o._list = {} end
	if parent then o.Parent = parent end
	return o
end
local function isInstance(x: any): boolean return type(x) == "table" and getmetatable(x) == mt end
local function typeof_(x: any): string
	if isInstance(x) then return "Instance" end
	return if type(x) == "table" and rawget(x, "_type") then x._type else typeof(x)
end
Sim.new, Sim.isInstance = new, isInstance
Sim.getters = get -- layout.luau adds the real sizes of the things on the screen

local NUMBERS = { Float32 = true, Float64 = true, Int32 = true, Int64 = true }
local function bad(v: any): boolean -- not a number, or far too far away
	local t = typeof(v)
	if t == "number" then return v ~= v end
	if t == "Vector3" then return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z or v.Magnitude > 1e6 end
	if t == "CFrame" then
		for _, x in { v:GetComponents() } do if x ~= x then return true end end
	end
	return false
end
local function convert(o: any, k: string, want: string, v: any): any
	local t = typeof_(v)
	local function wrong() error(`Unable to assign property {k} of {o._class.name}. {want} expected, got {t}`, 0) end
	if NUMBERS[want] then
		if t ~= "number" then wrong() end
		if string.sub(want, 1, 3) == "Int" then v = math.round(v) end
	elseif want == "Bool" then
		if t ~= "boolean" then wrong() end
	elseif want == "String" or want == "Content" or want == "ContentId" then
		if t ~= "string" and t ~= "number" then wrong() end
		v = tostring(v)
		local asset = string.match(v, "rbxassetid://__(%w+)__")
		if asset then Sim.assets[asset] = true end
	elseif string.sub(want, 1, 5) == "Enum." then
		if t == "string" then v = (Enum :: any)[string.sub(want, 6)][v] elseif t ~= "EnumItem" or "Enum." .. tostring(v.EnumType) ~= want and tostring(v.EnumType) ~= want then wrong() end
	elseif want == "Ref" then
		if v ~= nil and t ~= "Instance" then wrong() end
	elseif want == "Color3" or want == "Vector3" or want == "Vector2" or want == "CFrame" or want == "UDim2" or want == "UDim" or want == "NumberSequence" or want == "ColorSequence" or want == "NumberRange" or want == "Rect" then
		if t ~= want then wrong() end
	end
	if bad(v) then error(`{o._class.name}.{k} becomes {tostring(v)}`, 0) end
	return v
end
local function isIn(o: any, top: any): boolean
	while o do
		if o == top then return true end
		o = o._parent
	end
	return false
end
local function sig(o: any, name: string): any
	o._sig[name] = o._sig[name] or signal()
	return o._sig[name]
end
local function fire(o: any, name: string, ...) if o._sig[name] then o._sig[name]:Fire(...) end end

function set.Parent(o, v)
	if o._dead then error(`The Parent property of {o.Name} is locked`, 0) end
	if v ~= nil and not isInstance(v) then error(`Unable to assign property Parent. Instance expected, got {typeof_(v)}`, 0) end
	if v and isIn(v, o) then error("circular Parent", 0) end
	local old = o._parent
	if old == v then return end
	local was = isIn(o, game_)
	if was and not isIn(v, game_) then
		for tag, list in tagged do for item in list do if isIn(item, o) and tagSignals.removed[tag] then tagSignals.removed[tag]:Fire(item) end end end
		local p = old
		while p do fire(p, "DescendantRemoving", o) p = p._parent end
	end
	if old then
		table.remove(old._kids, table.find(old._kids, o) :: number)
		fire(old, "ChildRemoved", o)
	end
	o._parent = v
	if not v then return end
	table.insert(v._kids, o)
	fire(v, "ChildAdded", o)
	local p = v
	while p do
		if p._sig.DescendantAdded then
			fire(p, "DescendantAdded", o)
			for _, d in o:GetDescendants() do fire(p, "DescendantAdded", d) end
		end
		p = p._parent
	end
	if not was and isIn(v, game_) then
		for tag, list in tagged do for item in list do if isIn(item, o) and tagSignals.added[tag] then tagSignals.added[tag]:Fire(item) end end end
	end
end
function get.Parent(o) return o._parent end
function get.ClassName(o) return o._class.name end
function get.Name(o) return o._p.Name or o._class.name end
local function part(o) return o._class.is.BasePart end
local function at(o) return o._p.CFrame or o._class.defaults.CFrame or CF.identity end
function get.Position(o)
	if part(o) or o._class.is.Attachment then return at(o).Position end
	return o._p.Position or o._class.defaults.Position
end
function set.Position(o, v)
	if part(o) or o._class.is.Attachment then
		o._p.CFrame = at(o).Rotation + convert(o, "Position", "Vector3", v)
	else
		o._p.Position = convert(o, "Position", o._class.props.Position, v)
	end
end
function get.WorldCFrame(o) return if o._parent and part(o._parent) then at(o._parent) * at(o) else at(o) end
function get.WorldPosition(o) return get.WorldCFrame(o).Position end
function set.WorldPosition(o, v) o._p.CFrame = CF.new(at(o._parent):PointToObjectSpace(v)) end
function set.WorldCFrame(o, v) o._p.CFrame = at(o._parent):Inverse() * v end
function set.Size(o, v)
	v = convert(o, "Size", o._class.props.Size, v)
	if part(o) then
		if math.min(v.X, v.Y, v.Z) < 0 then notice(`a part gets the size {tostring(v)}`) end
		v = V3.new(math.clamp(v.X, 0.001, 2048), math.clamp(v.Y, 0.001, 2048), math.clamp(v.Z, 0.001, 2048))
	end
	o._p.Size = v
end
function set.Health(o, v)
	local old = o.Health
	o._p.Health = math.clamp(convert(o, "Health", "Float32", v), 0, o.MaxHealth)
	if old == o._p.Health then return end
	fire(o, "HealthChanged", o._p.Health)
	if o._p.Health == 0 then fire(o, "Died") end
end

mt.__index = function(o, k)
	if type(k) ~= "string" then error(`bad key {tostring(k)}`, 0) end
	if string.byte(k) == 95 then return nil end -- own fields start with "_"
	if M[k] then return M[k] end
	local c = o._class
	if get[k] and (c.props[k] or k == "Parent" or k == "ClassName" or k == "Name" or (c.is.Attachment and string.sub(k, 1, 5) == "World")) then return get[k](o) end
	if c.props[k] then
		local v = o._p[k]
		if v ~= nil then return v end
		v = c.defaults[k]
		if v ~= nil then return v end
		if c.props[k] == "Ref" then return nil end
		v = MISSING[k]
		if v == nil and c.props[k] == "Bool" then return false end
		if v == nil and (c.props[k] == "String" or string.sub(c.props[k], 1, 7) == "Content") then return "" end
		if v == nil then error(`the simulator has no default for {c.name}.{k}`, 0) end
		return if v == false and c.props[k] ~= "Bool" then nil else v
	end
	if EVENTS[k] then return sig(o, k) end
	for _, kid in o._kids do if kid.Name == k then return kid end end
	error(`{k} is not a valid member of {c.name} "{o.Name}"`, 0)
end
mt.__newindex = function(o, k, v)
	if string.byte(k) == 95 then rawset(o, k, v) return end
	if k == "OnInvoke" and o._class.name == "BindableFunction" then rawset(o, "_invoke", v) return end
	if set[k] and (o._class.props[k] or k == "Parent" or (o._class.is.Attachment and string.sub(k, 1, 5) == "World")) then
		set[k](o, v)
	else
		local want = o._class.props[k]
		if not want then error(`{k} is not a valid member of {o._class.name} "{o.Name}"`, 0) end
		o._p[k] = convert(o, k, want, v)
	end
	if o._sig["*" .. k] then o._sig["*" .. k]:Fire() end
end
mt.__tostring = function(o) return o.Name end

function M:IsA(name) return self._class.is[name] == true end
function M:GetChildren() return table.clone(self._kids) end
function M:GetDescendants()
	local list = {}
	local function walk(o) for _, k in o._kids do table.insert(list, k) walk(k) end end
	walk(self)
	return list
end
function M:FindFirstChild(name, deep)
	for _, k in if deep then self:GetDescendants() else self._kids do if k.Name == name then return k end end
	return nil
end
function M:WaitForChild(name, limit)
	local from = Sim.now
	while true do
		local k = self:FindFirstChild(name)
		if k then return k end
		if limit and Sim.now - from > limit then return nil end
		if Sim.now - from > 8 then error(`waits for "{name}" in {self.Name} for ever`, 0) end
		task_.wait(0.05)
	end
end
function M:FindFirstChildOfClass(name) for _, k in self._kids do if k._class.name == name then return k end end return nil end
function M:FindFirstChildWhichIsA(name) for _, k in self._kids do if k._class.is[name] then return k end end return nil end
function M:FindFirstAncestorOfClass(name)
	local p = self._parent
	while p and p._class.name ~= name do p = p._parent end
	return p
end
function M:FindFirstAncestor(name)
	local p = self._parent
	while p and p.Name ~= name do p = p._parent end
	return p
end
function M:IsDescendantOf(top) return self ~= top and isIn(self, top) end
function M:Destroy()
	if self._dead then return end
	fire(self, "Destroying")
	for _, k in table.clone(self._kids) do k:Destroy() end
	self.Parent = nil
	self._dead = true
end
function M:ClearAllChildren() for _, k in table.clone(self._kids) do k:Destroy() end end
function M:Clone()
	local map = {}
	local function copy(o)
		local c = new(o._class.name)
		for k, v in o._p do c._p[k] = v end
		for k, v in o._attr do c._attr[k] = v end
		map[o] = c
		for _, k in o._kids do copy(k).Parent = c end
		return c
	end
	local top = copy(self)
	for _, c in map do for k, v in c._p do if map[v] then c._p[k] = map[v] end end end
	return top
end
function M:GetAttributes() return table.clone(self._attr) end
function M:GetAttribute(name) return self._attr[name] end
function M:GetAttributes() return table.clone(self._attr) end
function M:HasAppearanceLoaded() return true end
function M:SetAttribute(name, v)
	if v ~= nil and (type(v) == "table" or type(v) == "function") then error("attributes cannot hold a " .. typeof_(v), 0) end
	if self._attr[name] == v then return end
	self._attr[name] = v
	fire(self, "@" .. name)
end
function M:GetAttributeChangedSignal(name) return sig(self, "@" .. name) end
function M:GetPropertyChangedSignal(name)
	if not self._class.props[name] then error(`{name} is not a valid property name.`, 0) end
	return sig(self, "*" .. name)
end
function M:GetPivot() return if part(self) then at(self) else at(self:FindFirstChild("HumanoidRootPart") or self:FindFirstChildWhichIsA("BasePart")) end
function M:PivotTo(cf)
	local offset = cf * self:GetPivot():Inverse()
	for _, d in if part(self) then { self } else self:GetDescendants() do if part(d) then d.CFrame = offset * at(d) end end
end
function M:GetScale() return self._scale or 1 end
function M:ScaleTo(s)
	assert(self._class.is.Model and type(s) == "number" and s > 0, "ScaleTo")
	local k, middle = s / self:GetScale(), self:GetPivot()
	for _, d in self:GetDescendants() do
		if part(d) then
			local offset = middle:Inverse() * at(d)
			d._p.Size, d._p.CFrame = d.Size * k, middle * (offset.Rotation + offset.Position * k)
		elseif d._class.is.Attachment then
			d._p.CFrame = at(d).Rotation + at(d).Position * k
		elseif d._class.name == "Motor6D" then
			d._p.C0, d._p.C1 = d.C0.Rotation + d.C0.Position * k, d.C1.Rotation + d.C1.Position * k
		end
	end
	self._scale = s
end
function M:GetFullName() return if self._parent then self._parent:GetFullName() .. "." .. self.Name else self.Name end
function M:Play() self._p.IsPlaying = nil end
function M:Stop() end
function M:SetTextureOffset(offset) self._offset = offset end
function M:Emit(count) Sim.emit(self, count or 16) end
function M:Clear() if self._list then table.clear(self._list) end end
function M:TakeDamage(d) self.Health -= d end
function M:RegisterCollisionGroup() end
function M:CollisionGroupSetCollidable() end
function M:MoveTo(goal) self._goal = goal end
function M:ChangeState(new)
	local old = self._state or Enum.HumanoidStateType.Running
	if old == new then return end
	self._state = new
	fire(self, "StateChanged", old, new)
end
function M:GetState() return self._state or Enum.HumanoidStateType.Running end
function M:Move(way) self._move = if way.Magnitude > 0 then way.Unit else nil end
function M:GetFocusedTextBox() return nil end
function M:SetNetworkOwner() end
function M:SetPrimaryPartCFrame() error("deprecated", 0) end
function M:BulkMoveTo(list, places) for i, o in list do o.CFrame = places[i] end end
function M:ViewportPointToRay(x, y)
	local cf, size, t = at(self), self.ViewportSize, math.tan(math.rad(self.FieldOfView) / 2)
	return R.Ray.new(cf.Position, cf:VectorToWorldSpace(V3.new((2 * x / size.X - 1) * t * size.X / size.Y, (1 - 2 * y / size.Y) * t, -1).Unit))
end
function M:ScreenPointToRay(x, y) return self:ViewportPointToRay(x, y) end -- the simulator has no row at the top
function M:FireServer(...) -- remotes: a little later, like the real ones
	assert(self._class.name == "RemoteEvent", "FireServer on " .. self._class.name)
	task_.delay(0.04, function(...) fire(self, "OnServerEvent", Sim.player, ...) end, ...)
end
function M:FireAllClients(...)
	table.insert(Sim.sent, { Sim.now, self.Name, ... })
	task_.delay(0.04, function(...) fire(self, "OnClientEvent", ...) end, ...)
end
function M:FireClient(player, ...)
	if player == Sim.player then self:FireAllClients(...) else table.insert(Sim.others, { Sim.now, self.Name, player, ... }) end
end
local function copied(v: any): any -- like the engine: a plain table arrives as a copy
	if type(v) ~= "table" or getmetatable(v) then return v end
	local out = {}
	for k, x in v do out[k] = copied(x) end
	return out
end
function M:Invoke(...)
	local list = table.pack(...)
	for i = 1, list.n do list[i] = copied(list[i]) end
	return copied((self._invoke(table.unpack(list, 1, list.n))))
end
function M:RequestStreamAroundAsync() task_.wait(0.1) end
function M:Fire(...) fire(self, "Event", ...) end
Sim.sent, Sim.others = {}, {} -- what the server says to everybody and to the player of this screen, what it says to others

-- Services -----------------------------------------------------------------------------------------------------------------------
game_ = new("DataModel")
local own = {} -- functions of the services
local function service(name: string): any
	local s = game_:FindFirstChild(name)
	if s then return s end
	s = new(name)
	s.Parent = game_
	return s
end
function M:GetService(name)
	assert(self == game_)
	return if own[name] then own[name] else service(name)
end
workspace_ = service("Workspace")
Sim.game, Sim.workspace = game_, workspace_
local camera = new("Camera", workspace_)
workspace_.CurrentCamera = camera
function M:GetServerTimeNow() return Sim.now end

Sim.rugs = {}
local ground = new("Part", workspace_)
ground.Name, ground.Anchored, ground.Size, ground.CFrame, ground.Color = "Baseplate", true, V3.new(600, 16, 600), CF.new(0, -8, 0), Color.fromRGB(58, 62, 82)
function M:WorldToViewportPoint(point) -- the camera is upright
	local seen, size = self.CFrame:PointToObjectSpace(point), self.ViewportSize
	local far = math.max(-seen.Z, 0.001)
	local k = size.Y / 2 / math.tan(math.rad(self.FieldOfView) / 2) / far
	return R.Vector3.new(size.X / 2 + seen.X * k, size.Y / 2 - seen.Y * k, -seen.Z), seen.Z < 0
end
function M:Raycast(from, way, params) -- the floor is the only thing there is
	if typeof(from) ~= "Vector3" or typeof(way) ~= "Vector3" then error("Raycast needs two Vector3", 0) end
	if params and params._type ~= "RaycastParams" then error("Raycast needs RaycastParams", 0) end
	if way.Y >= 0 or from.Y < Sim.floor or from.Y + way.Y > Sim.floor then return nil end
	for _, part in Sim.rugs do -- thin things on the floor, highest first
		if params and table.find(params.FilterDescendantsInstances or {}, part) then continue end
		return { Position = V3.new(from.X, part.Position.Y, from.Z), Normal = V3.yAxis, Instance = part, Material = part.Material, Distance = from.Y - part.Position.Y }
	end
	local k = (from.Y - Sim.floor) / -way.Y
	return { Position = from + way * k, Normal = V3.yAxis, Instance = ground, Material = ground.Material, Distance = way.Magnitude * k }
end
function M:GetPartBoundsInBox(box, size)
	local found = {}
	for _, model in workspace_._kids do
		if model._class.name ~= "Model" then continue end
		for _, p in model._kids do
			if not part(p) or not p.CanQuery then continue end
			local d, s = box:PointToObjectSpace(at(p).Position), p.Size / 2
			if math.abs(d.X) < size.X / 2 + s.X and math.abs(d.Y) < size.Y / 2 + s.Y and math.abs(d.Z) < size.Z / 2 + s.Z then table.insert(found, p) end
		end
	end
	return found
end

local dying = {}
own.Debris = { AddItem = function(_, item, life)
	if not isInstance(item) then error("AddItem needs an Instance", 0) end
	table.insert(dying, { item = item, at = Sim.now + (life or 10) })
	if #dying > 1000 then table.remove(dying, 1).item:Destroy() end -- like the real one: the oldest thing goes at once
end }
local steps = {}
local function look() -- what the PlayerModule does
	if not Sim.look then return end
	if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CFrame = Sim.look() end -- during a film it keeps its hands off
	local character = Sim.player and Sim.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then camera.Focus = CF.new(root.CFrame.Position + V3.new(0, 1.5, 0)) end
end
table.insert(steps, { name = "PlayerModule", priority = 199.5, f = look })
local run = { RenderStepped = signal(), Heartbeat = signal(), PreSimulation = signal(), PostSimulation = signal(), PreRender = signal(), PreAnimation = signal(), Stepped = signal() }
Sim.run = run
own.RunService = setmetatable({
	BindToRenderStep = function(_, name, priority, f) table.insert(steps, { name = name, priority = priority, f = f }) table.sort(steps, function(a, b) return a.priority < b.priority end) end,
	UnbindFromRenderStep = function(_, name) for i = #steps, 1, -1 do if steps[i].name == name then table.remove(steps, i) end end end,
	IsStudio = function() return false end, IsClient = function() return true end, IsServer = function() return true end,
}, { __index = run })
own.ContentProvider = { PreloadAsync = function(_, list) for _, item in list do assert(isInstance(item) or type(item) == "string", "PreloadAsync") end task_.wait() end }
own.CollectionService = {
	AddTag = function(_, o, tag)
		tagged[tag] = tagged[tag] or {}
		if tagged[tag][o] then return end
		tagged[tag][o] = true
		if tagSignals.added[tag] and isIn(o, game_) then tagSignals.added[tag]:Fire(o) end
	end,
	GetTags = function(_, o)
		local list = {}
		for tag, items in tagged do if items[o] then table.insert(list, tag) end end
		return list
	end,
	RemoveTag = function(_, o, tag)
		if not tagged[tag] or not tagged[tag][o] then return end
		tagged[tag][o] = nil
		if tagSignals.removed[tag] and isIn(o, game_) then tagSignals.removed[tag]:Fire(o) end
	end,
	HasTag = function(_, o, tag) return tagged[tag] ~= nil and tagged[tag][o] == true end,
	GetTags = function(_, o) local list = {} for tag, all in tagged do if all[o] then table.insert(list, tag) end end return list end,
	GetTagged = function(_, tag) local list = {} for o in tagged[tag] or {} do if isIn(o, game_) then table.insert(list, o) end end return list end,
	GetInstanceAddedSignal = function(_, tag) tagSignals.added[tag] = tagSignals.added[tag] or signal() return tagSignals.added[tag] end,
	GetInstanceRemovedSignal = function(_, tag) tagSignals.removed[tag] = tagSignals.removed[tag] or signal() return tagSignals.removed[tag] end,
}
own.LocalizationService = { RobloxLocaleId = process.env.LOCALE or "ru-ru" }
-- Robux: what Roblox says is owned, which windows were opened
Sim.market = { owned = {} :: { [number]: boolean }, prompts = {} :: { number } }
own.MarketplaceService = {
	PromptGamePassPurchaseFinished = signal(),
	UserOwnsGamePassAsync = function(_, _user, id) task_.wait(0.1) return Sim.market.owned[id] == true end,
	PromptGamePassPurchase = function(_, _player, id) table.insert(Sim.market.prompts, id) end,
	PromptProductPurchase = function(_, _player, id) table.insert(Sim.market.prompts, id) end,
	GetProductInfo = function(_, id) task_.wait(0.1) return { PriceInRobux = id } end,
}
Sim.shop = own.MarketplaceService
-- The saves of the players. Sim.saves is what the cloud holds; with Sim.offline every call fails.
Sim.saves, Sim.offline, Sim.closing = {} :: { [string]: any }, false, {} :: { () -> () }
local function plain(v: any): any -- a copy; only what fits into a save
	local t = type(v)
	if t == "nil" or t == "string" or t == "boolean" or (t == "number" and v == v and math.abs(v) < 1e300) then return v end
	if t ~= "table" or v._type or getmetatable(v) then error("this cannot be saved: " .. typeof_(v), 0) end
	local out, list = {}, #v > 0
	for k, x in v do
		if type(k) ~= (if list then "number" else "string") then error("mixed keys cannot be saved: " .. tostring(k), 0) end
		out[k] = plain(x)
	end
	return out
end
Sim.later = 0 -- seconds the calendar is ahead: 86400 is tomorrow
Sim.boards = {} :: { [string]: { [string]: number } } -- the ordered stores
Sim.friends = {} :: { [string]: boolean } -- "1 2": player 1 and player 2 are friends
function M:IsFriendsWithAsync(id) task_.wait(0.1) return Sim.friends[`{self.UserId} {id}`] == true or Sim.friends[`{id} {self.UserId}`] == true end
function M:GetNameFromUserIdAsync(id) task_.wait(0.1) return "Name" .. id end
own.SocialService = {
	CanSendGameInviteAsync = function() task_.wait(0.1) return true end,
	PromptGameInvite = function() table.insert(Sim.market.prompts, 0) end,
}
own.DataStoreService = { GetOrderedDataStore = function(_, name)
	Sim.boards[name] = Sim.boards[name] or {}
	local board = Sim.boards[name]
	return {
		UpdateAsync = function(_, key, change)
			task_.wait(0.1)
			if Sim.offline then error("the cloud does not answer", 0) end
			local new = change(board[key])
			assert(new == nil or type(new) == "number" and new % 1 == 0, "an ordered store takes whole numbers")
			if new then board[key] = new end
			return new
		end,
		GetSortedAsync = function(_, up, size)
			task_.wait(0.1)
			if Sim.offline then error("the cloud does not answer", 0) end
			local list = {}
			for key, value in board do table.insert(list, { key = key, value = value }) end
			table.sort(list, function(a, b) return if up then a.value < b.value else a.value > b.value end)
			for i = #list, size + 1, -1 do table.remove(list, i) end
			return { GetCurrentPage = function() return list end }
		end,
	}
end, GetDataStore = function(_, _name)
	return { GetAsync = function(_, key)
		task_.wait(0.1)
		if Sim.offline then error("the cloud does not answer", 0) end
		return plain(Sim.saves[key])
	end, UpdateAsync = function(_, key, change)
		task_.wait(0.1)
		if Sim.offline then error("the cloud does not answer", 0) end
		local new = change(plain(Sim.saves[key]))
		if new ~= nil then Sim.saves[key] = plain(new) end
		return plain(new)
	end }
end }
function M:BindToClose(f) table.insert(Sim.closing, f) end
game_._p.JobId, game_._p.CreatorId, game_._p.CreatorType = "here", 1, Enum.CreatorType.User -- the game belongs to player 1
local players = service("Players")
function M:GetPlayers() local list = {} for _, p in players._kids do if p._class.name == "Player" then table.insert(list, p) end end return list end
function M:GetPlayerFromCharacter(c) for _, p in players:GetPlayers() do if p.Character == c then return p end end return nil end
function M:GetPlayerByUserId(id) for _, p in players:GetPlayers() do if p.UserId == id then return p end end return nil end
Sim.mouse = V2.new(640, 360)
function M:GetMouseLocation() return Sim.mouse end
function M:GetLastInputType() return Enum.UserInputType.MouseMovement end
function M:SetCore() end
function M:SetCoreGuiEnabled() end
function M:GetCoreGuiEnabled() return true end

-- Tweens
local E = Enum.EasingStyle
local EASE = { -- the "In" shape of every style
	[E.Linear] = function(x) return x end, [E.Quad] = function(x) return x * x end, [E.Cubic] = function(x) return x ^ 3 end, [E.Quart] = function(x) return x ^ 4 end, [E.Quint] = function(x) return x ^ 5 end,
	[E.Sine] = function(x) return 1 - math.cos(x * math.pi / 2) end, [E.Back] = function(x) return x * x * (2.70158 * x - 1.70158) end, [E.Exponential] = function(x) return if x == 0 then 0 else 2 ^ (10 * x - 10) end,
	[E.Circular] = function(x) return 1 - math.sqrt(1 - x * x) end,
	[E.Elastic] = function(x) return if x == 0 or x == 1 then x else -2 ^ (10 * x - 10) * math.sin((x * 10 - 10.75) * 2 * math.pi / 3) end,
	[E.Bounce] = function(x)
		local y = 1 - x
		for _, k in { { 1 / 2.75, 0, 0 }, { 2 / 2.75, 1.5, 0.75 }, { 2.5 / 2.75, 2.25, 0.9375 }, { 9, 2.625, 0.984375 } } do if y < k[1] then return 1 - (7.5625 * (y - k[2] / 2.75) ^ 2 + k[3]) end end
		return 0
	end,
}
local function eased(info, x)
	local f = EASE[info.style]
	if info.way == Enum.EasingDirection.In then return f(x) elseif info.way == Enum.EasingDirection.Out then return 1 - f(1 - x) end
	return if x < 0.5 then f(2 * x) / 2 else 1 - f(2 - 2 * x) / 2
end
local function mix(a: any, b: any, k: number): any
	local t = typeof(a)
	if t == "number" then return a + (b - a) * k elseif t == "UDim" then return R.UDim.new(mix(a.Scale, b.Scale, k), mix(a.Offset, b.Offset, k)) elseif t == "boolean" or t == "EnumItem" then return if k >= 1 then b else a end
	return a:Lerp(b, k)
end
local TWEEN = { number = true, boolean = true, CFrame = true, Rect = true, Color3 = true, UDim = true, UDim2 = true, Vector2 = true, Vector3 = true, EnumItem = true }
local TweenInfo = { new = function(time, style, way, count, back, wait)
	return { _type = "TweenInfo", time = time or 1, style = style or E.Quad, way = way or Enum.EasingDirection.Out, count = count or 0, back = back or false, wait = wait or 0 }
end }
own.TweenService = {
	Create = function(_, item, info, goal)
		if not isInstance(item) then error("Create needs an Instance", 0) end
		if typeof_(info) ~= "TweenInfo" then error("Create needs a TweenInfo", 0) end
		for k, v in goal do
			local want = item._class.props[k]
			if not want then error(`TweenService:Create no property named '{k}' for object '{item.Name}'`, 0) end
			if not TWEEN[typeof(v)] or typeof(item[k]) ~= typeof(v) then error(`TweenService:Create property named '{k}' cannot be tweened due to type mismatch (property is a '{typeof(item[k])}', but given type is '{typeof(v)}')`, 0) end
			if bad(v) then error(`tween of {k} to {tostring(v)}`, 0) end
		end
		local t = { Completed = signal(), PlaybackState = Enum.PlaybackState.Begin }
		function t.Play()
			t.PlaybackState = Enum.PlaybackState.Playing
			t.start, t.from = Sim.now + info.wait, {}
			tweens[item] = tweens[item] or {}
			for k in goal do t.from[k] = item[k] tweens[item][k] = t end -- the newest tween wins
			t.info, t.goal, t.live = info, goal, true
		end
		function t.Cancel() t.live = false end
		return t
	end,
	GetValue = function(_, x, style, way) return eased({ style = style, way = way }, x) end,
}
local function stepTweens()
	for item, list in tweens do
		local any = false
		for k, t in list do
			if not t.live or item._dead then list[k] = nil continue end
			any = true
			if Sim.now < t.start then continue end
			local info = t.info
			local x = if info.time > 0 then (Sim.now - t.start) / info.time else 1
			local turn = math.floor(x)
			local done = info.count >= 0 and x >= (info.count + 1) * (if info.back then 2 else 1)
			local y = if done then (if info.back then 0 else 1) elseif info.back and turn % 2 == 1 then 1 - (x - turn) else x - turn
			item[k] = mix(t.from[k], t.goal[k], eased(info, y))
			if not done then continue end
			list[k] = nil
			local open = false
			for other in t.goal do if list[other] == t then open = true end end
			if not open then t.live = false t.Completed:Fire(Enum.PlaybackState.Completed) end
		end
		if not any then tweens[item] = nil end
	end
end

-- Particles and trails -----------------------------------------------------------------------------------------------------------
local random = { seed = 7 }
local function dice(): number
	random.seed = (random.seed * 16807) % 2147483647
	return random.seed / 2147483647
end
local function between(a: number, b: number): number return a + (b - a) * dice() end
local Random = { new = function()
	return { _type = "Random", NextNumber = function(_, a, b) return between(a or 0, b or 1) end, NextInteger = function(_, a, b) return math.min(a + math.floor(dice() * (b - a + 1)), b) end, Shuffle = function(_, list) for i = #list, 2, -1 do local k = math.min(1 + math.floor(dice() * i), i) list[i], list[k] = list[k], list[i] end end, NextUnitVector = function() return V3.new(dice() - 0.5, dice() - 0.5, dice() - 0.5).Unit end }
end }
local SIDE = { [Enum.NormalId.Top] = V3.yAxis, [Enum.NormalId.Bottom] = -V3.yAxis, [Enum.NormalId.Front] = -V3.zAxis, [Enum.NormalId.Back] = V3.zAxis, [Enum.NormalId.Right] = V3.xAxis, [Enum.NormalId.Left] = -V3.xAxis }
local GRID = { [Enum.ParticleFlipbookLayout.None] = 1, [Enum.ParticleFlipbookLayout.Grid2x2] = 2, [Enum.ParticleFlipbookLayout.Grid4x4] = 4, [Enum.ParticleFlipbookLayout.Grid8x8] = 8 }
Sim.GRID = GRID
local function home(e): (CFrame, Vector3)
	local p = e._parent
	if not p then return CF.identity, V3.zero end
	return if part(p) then at(p) else get.WorldCFrame(p), if part(p) then p.Size else V3.zero
end
function Sim.emit(e, count)
	if not isIn(e, workspace_) then notice(`{e._class.name} emits outside of the world`) return end
	local cf, size = home(e)
	local ball, surface = e.Shape == Enum.ParticleEmitterShape.Sphere, e.ShapeStyle == Enum.ParticleEmitterShapeStyle.Surface
	local spread, side = e.SpreadAngle, SIDE[e.EmissionDirection]
	for _ = 1, count do
		local spot = V3.new(dice() - 0.5, dice() - 0.5, dice() - 0.5)
		local way = side
		if ball and size.Magnitude > 0 then
			local z, a = between(-1, 1), between(0, 2 * math.pi)
			way = V3.new(math.cos(a) * math.sqrt(1 - z * z), z, math.sin(a) * math.sqrt(1 - z * z))
			spot = way * 0.5 * (if surface then 1 else dice() ^ (1 / 3))
			if e.ShapeInOut == Enum.ParticleEmitterShapeInOut.Inward then way = -way end
		elseif surface then
			spot = spot * (V3.one - V3.new(math.abs(side.X), math.abs(side.Y), math.abs(side.Z))) + side / 2
		end
		local basis = CF.lookAlong(V3.zero, way, if math.abs(way.Y) > 0.99 then V3.xAxis else V3.yAxis)
		local turned = basis * CF.Angles(math.rad(between(-spread.X, spread.X)), math.rad(between(-spread.Y, spread.Y)), 0)
		table.insert(e._list, {
			born = Sim.now, life = math.max(between(e.Lifetime.Min, e.Lifetime.Max), 0.001), at = if e.LockedToPart then spot * size else cf * (spot * size),
			v = (if e.LockedToPart then turned else cf.Rotation * turned).LookVector * between(e.Speed.Min, e.Speed.Max), turn = between(e.Rotation.Min, e.Rotation.Max), spin = between(e.RotSpeed.Min, e.RotSpeed.Max),
			fps = between(e.FlipbookFramerate.Min, e.FlipbookFramerate.Max), first = if e.FlipbookStartRandom then dice() else 0, seed = dice(),
		})
	end
end
function Sim.home(e) return home(e) end
local function stepEffects(dt)
	for _, e in Sim.effects() do
		if e._class.name == "ParticleEmitter" then
			local drag, acceleration = 0.5 ^ (e.Drag * dt), e.Acceleration * dt
			local kept = {}
			for _, p in e._list do
				if Sim.now - p.born >= p.life then continue end
				p.v = p.v * drag + acceleration
				p.at += p.v * dt
				table.insert(kept, p)
			end
			e._list = kept
			if e.Enabled then
				e._due += e.Rate * dt
				local count = math.floor(e._due)
				e._due -= count
				if count > 0 then Sim.emit(e, count) end
			end
		else -- a trail
			local a, b = e.Attachment0, e.Attachment1
			while e._list[1] and Sim.now - e._list[1].born > e.Lifetime do table.remove(e._list, 1) end
			if not a or not b or not e.Enabled then e._cut = true continue end
			local p, q, last = get.WorldPosition(a), get.WorldPosition(b), e._list[#e._list]
			if e._cut or not last or (last.a - p).Magnitude > e.MinLength then
				table.insert(e._list, { born = Sim.now, a = p, b = q, cut = e._cut or not last })
				e._cut = false
			end
		end
	end
end
function Sim.effects() -- all emitters and trails of the world
	local list = {}
	local function walk(o)
		for _, k in o._kids do
			local name = k._class.name
			if name == "ParticleEmitter" or name == "Trail" then table.insert(list, k) end
			if #k._kids > 0 then walk(k) end
		end
	end
	walk(workspace_)
	return list
end

-- Bodies -------------------------------------------------------------------------------------------------------------------------
local BODY = { -- R15: name, size, where it hangs, joint name, C0, C1
	{ "LowerTorso", V3.new(2, 0.4, 1), "HumanoidRootPart", "Root", V3.new(0, -1, 0), V3.new(0, -0.2, 0) },
	{ "UpperTorso", V3.new(2, 1.6, 1), "LowerTorso", "Waist", V3.new(0, 0.2, 0), V3.new(0, -0.8, 0) },
	{ "Head", V3.new(1.2, 1.2, 1.2), "UpperTorso", "Neck", V3.new(0, 0.8, 0), V3.new(0, -0.55, 0) },
}
for side, x in { Right = 1, Left = -1 } do
	for _, b in {
		{ side .. "UpperArm", V3.new(1, 1.17, 1), "UpperTorso", side .. "Shoulder", V3.new(x, 0.563, 0), V3.new(-0.5 * x, 0.394, 0) }, { side .. "LowerArm", V3.new(1, 1.05, 1), side .. "UpperArm", side .. "Elbow", V3.new(0, -0.334, 0), V3.new(0, 0.259, 0) },
		{ side .. "Hand", V3.new(1, 0.3, 1), side .. "LowerArm", side .. "Wrist", V3.new(0, -0.501, 0), V3.new(0, 0.125, 0) }, { side .. "UpperLeg", V3.new(1, 1.217, 1), "LowerTorso", side .. "Hip", V3.new(0.5 * x, -0.2, 0), V3.new(0, 0.421, 0) },
		{ side .. "LowerLeg", V3.new(1, 1.193, 1), side .. "UpperLeg", side .. "Knee", V3.new(0, -0.401, 0), V3.new(0, 0.379, 0) }, { side .. "Foot", V3.new(1, 0.3, 1), side .. "LowerLeg", side .. "Ankle", V3.new(0, -0.547, 0), V3.new(0, 0.101, 0) },
	} do table.insert(BODY, b) end
end
local function limbs(model) -- the joints carry the limbs
	for _, b in BODY do
		local p = model:FindFirstChild(b[1])
		local joint = p and p:FindFirstChild(b[4])
		if joint and joint.Part0 and joint.Part0._parent then p._p.CFrame = at(joint.Part0) * joint.C0 * joint.Transform * joint.C1:Inverse() end
	end
	local costume = model:FindFirstChild("Costume")
	for _, item in costume and costume._kids or {} do -- in the order they were made: every piece of the coat after the one it hangs on
		local joint = item:FindFirstChildOfClass("Weld") or item:FindFirstChildOfClass("Motor6D")
		if joint and joint.Part0 then item._p.CFrame = at(joint.Part0) * joint.C0 * (if joint._class.name == "Motor6D" then joint.Transform else CF.identity) * joint.C1:Inverse() end
	end
	for _, item in model._kids do -- what the training dummies wear
		local joint = item.Name == "Gear" and item:FindFirstChildOfClass("Weld")
		if joint and joint.Part0 then item._p.CFrame = at(joint.Part0) * joint.C0 end
	end
	for _, item in model._kids do -- and the head carries the hair
		local handle = item._class.name == "Accessory" and item:FindFirstChild("Handle")
		local rigid = handle and handle:FindFirstChildOfClass("RigidConstraint")
		if rigid and rigid.Attachment0 and rigid.Attachment1 and rigid.Attachment1._parent then rigid.Attachment0._parent._p.CFrame = at(rigid.Attachment1._parent) * rigid.Attachment1.CFrame * rigid.Attachment0.CFrame:Inverse() end
	end
end
function Sim.body(name: string, colors: { [string]: Color3 }?): any
	local model = new("Model")
	model.Name = name
	local root = new("Part", model)
	root.Name, root.Size, root.Transparency, root.CanCollide = "HumanoidRootPart", V3.new(2, 2, 1), 1, false
	new("Attachment", root).Name = "RootAttachment"
	for _, b in BODY do
		local p = new("MeshPart", model)
		p.Name, p.Size, p.CanCollide = b[1], b[2], false
		p.Color = colors and (colors[b[1]] or colors.All) or Color.fromRGB(120, 125, 140)
		local j = new("Motor6D", p)
		j.Name, j.Part0, j.Part1, j.C0, j.C1 = b[4], model:FindFirstChild(b[3]), p, CF.new(b[5]), CF.new(b[6])
	end
	local h = new("Humanoid", model)
	h.RigType = Enum.HumanoidRigType.R15
	limbs(model)
	return model
end
function M:CreateHumanoidModelFromDescription(d)
	local colors = { Head = d.HeadColor, All = d.TorsoColor }
	for _, side in { "Left", "Right" } do for _, x in { "UpperArm", "LowerArm", "Hand" } do colors[side .. x] = d[side .. "ArmColor"] end end
	return Sim.body("Dummy", colors)
end
local spawns = setmetatable({}, { __mode = "k" }) :: any
function M:LoadCharacter()
	if self.Character then self.Character:Destroy() end
	spawns[self]()
end
function Sim.join(name: string, cf: CFrame, colors: any?, id: number?): (any, any)
	local player = new("Player")
	player.Name, player.DisplayName, player.UserId = name, name, id or 1
	new("PlayerGui", player).Name = "PlayerGui"
	new("PlayerScripts", player).Name = "PlayerScripts"
	Sim.player = Sim.player or player
	if Sim.player == player then players.LocalPlayer = player end
	player.Parent = players
	players.PlayerAdded:Fire(player)
	local function spawnBody()
		local model = Sim.body(name, colors)
		model:PivotTo(cf)
		player.Character = model
		model.Parent = workspace_
		local view = workspace_.CurrentCamera -- like the engine (seen in Studio): during a film the camera stays with the old body
		if view.CameraType ~= Enum.CameraType.Scriptable then view.CameraSubject = model:FindFirstChildOfClass("Humanoid") end
		player.CharacterAdded:Fire(model)
		return model
	end
	spawns[player] = spawnBody
	return player, spawnBody
end
function Sim.leave(player: any) -- the player closes the game
	players.PlayerRemoving:Fire(player)
	if player.Character then player.Character:Destroy() end
	player:Destroy()
	if Sim.player == player then Sim.player, players.LocalPlayer = nil, nil end
end
local GRAVITY = 196.2
local function stepBodies(dt)
	for _, o in workspace_._kids do
		if o._class.name == "Model" then
			local root, h = o:FindFirstChild("HumanoidRootPart"), o:FindFirstChildOfClass("Humanoid")
			if not h then for _, kid in o._kids do if kid._class.name == "Model" and kid:FindFirstChildOfClass("Humanoid") then limbs(kid) end end end -- bodies in a group
			if not root or not h then continue end
			if not root.Anchored then
				local v, height = root.AssemblyLinearVelocity, Sim.floor + 3
				local on = at(root).Position.Y <= height + 0.05
				local walks = Enum.HumanoidStateType
				if h._state == walks.Jumping and on and v.Y <= 0 then v = V3.new(v.X, math.sqrt(2 * GRAVITY * h.JumpHeight), v.Z) end
				if h._move and not h.PlatformStand and h.Health > 0 then -- Movement tells him every frame where to go
					v = V3.new(h._move.X * h.WalkSpeed, v.Y, h._move.Z * h.WalkSpeed)
					if h.AutoRotate then root._p.CFrame = CF.lookAlong(at(root).Position, h._move) end
					h._move = nil
				elseif o._goal or h._goal then
					local way = ((h._goal or V3.zero) - at(root).Position) * V3.new(1, 0, 1)
					local want = if way.Magnitude > 0.5 and not h.PlatformStand and h.Health > 0 then way.Unit * h.WalkSpeed else V3.zero
					if on and not h.PlatformStand then
						v = V3.new(want.X, v.Y, want.Z)
						if want.Magnitude > 0.1 then root._p.CFrame = CF.lookAlong(at(root).Position, way.Unit) end
					end
				elseif on then
					v *= V3.new(0.8, 1, 0.8)
				end
				for _, force in root._kids do if force._class.name == "LinearVelocity" then v = V3.new(force.VectorVelocity.X, if force.MaxAxesForce.Y > 0 then force.VectorVelocity.Y + GRAVITY * dt else v.Y, force.VectorVelocity.Z) end end
				v -= V3.new(0, GRAVITY * dt, 0)
				local p = at(root).Position + v * dt
				if p.Y < height then p, v = V3.new(p.X, height, p.Z), V3.new(v.X, 0, v.Z) end
				root._p.CFrame, root._p.AssemblyLinearVelocity = at(root).Rotation + p, v
				local up_ = p.Y > height + 0.05
				h._p.FloorMaterial = if up_ then Enum.Material.Air else Enum.Material.Plastic
				local state = h:GetState()
				if up_ and (state ~= walks.Freefall and (state ~= walks.Jumping or v.Y < 20)) and state ~= walks.FallingDown then h:ChangeState(walks.Freefall)
				elseif not up_ and state == walks.Freefall then h:ChangeState(walks.Landed) h:ChangeState(if h._state == walks.Landed then walks.Running else h._state)
				elseif not up_ and state == walks.FallingDown and v.Magnitude < 3 then h:ChangeState(walks.Running) end
			end
			limbs(o)
		elseif part(o) and not o.Anchored then -- loose stones
			local v = o.AssemblyLinearVelocity - V3.new(0, GRAVITY * dt, 0)
			local p, w = at(o).Position + v * dt, o.AssemblyAngularVelocity * dt
			local low = Sim.floor + o.Size.Y / 2
			if p.Y < low and o.CanCollide then p, v = V3.new(p.X, low, p.Z), V3.new(v.X * 0.6, -v.Y * 0.3, v.Z * 0.6) o._p.AssemblyAngularVelocity = o.AssemblyAngularVelocity * 0.6 end
			o._p.CFrame, o._p.AssemblyLinearVelocity = CF.Angles(w.X, w.Y, w.Z) * at(o).Rotation + p, v
		end
	end
end

-- Scripts ------------------------------------------------------------------------------------------------------------------------
function Sim.import(item: any, parent: any): any -- from a real file into the pretend world
	local o = new(item.ClassName)
	for k in class(item.ClassName).props do
		local ok, v = pcall(function() return item[k] end)
		if ok and v ~= nil and typeof(v) ~= "Instance" and k ~= "Parent" and k ~= "UniqueId" and k ~= "HistoryId" then o._p[k] = v end
	end
	if item.ClassName == "MeshPart" and (o._p.TextureID or "") == "" then -- newer files keep the picture under another name
		local ok, uri = pcall(function() return item.TextureContent.Uri end)
		if ok and uri then o._p.TextureID = uri end
	end
	o._p.Name = item.Name
	for _, kid in item:GetChildren() do Sim.import(kid, o) end
	o.Parent = parent
	return o
end
local caches = { server = {}, client = {} }
local sources: { [any]: string } = {}
local function whole(x: number): number return math.round(x) end -- Lune refuses half pixels, Roblox does not
local UDim = { new = function(scale, offset) return R.UDim.new(scale or 0, whole(offset or 0)) end }
local UDim2 = {
	new = function(a, b, c, d)
		if typeof(a) == "UDim" then return R.UDim2.new(a, b) end
		return R.UDim2.new(a or 0, whole(b or 0), c or 0, whole(d or 0))
	end,
	fromScale = R.UDim2.fromScale, fromOffset = function(x, y) return R.UDim2.fromOffset(whole(x), whole(y)) end,
}
local function environment(side: string, script: any): any
	local env
	env = {
		game = game_, workspace = workspace_, script = script, Enum = Enum, task = task_, typeof = typeof_, Vector3 = V3, Vector2 = V2, CFrame = CF, Color3 = Color, UDim = UDim, UDim2 = UDim2, Rect = R.Rect, Ray = R.Ray,
		NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequence = R.ColorSequence, ColorSequenceKeypoint = R.ColorSequenceKeypoint, BrickColor = R.BrickColor,
		Font = R.Font, PhysicalProperties = R.PhysicalProperties, TweenInfo = TweenInfo, Random = Random, RaycastParams = { new = function() return { _type = "RaycastParams" } end }, OverlapParams = { new = function() return { _type = "OverlapParams" } end },
		Instance = { new = function(name, parent) return new(name, parent) end }, os = setmetatable({ clock = function() return Sim.now end, time = function() return os.time() + Sim.later end }, { __index = os }), tick = function() return Sim.now end, time = function() return Sim.now end,
		warn = function(...) problem("warn: " .. table.concat({ tostring((...)) }, " ")) end,
		require = function(m)
			local cache = caches[side]
			if cache[m] == nil then
				assert(sources[m], "require of something that is no module: " .. tostring(m))
				cache[m] = "loading"
				cache[m] = luau.load(sources[m], { debugName = m.Name, environment = environment(side, m), injectGlobals = true })()
			end
			assert(cache[m] ~= "loading", "modules require each other: " .. m.Name)
			return cache[m]
		end,
	}
	return env
end
function Sim.modules() -- puts every *.shared.luau into ReplicatedStorage
	workspace_:SetAttribute("FreeHeroes", true) -- most tests go from hero to hero; elements.luau takes this away
	for _, file in fs.readDir(DIR) do
		local name = string.match(file, "^(.+)%.shared%.luau$")
		if not name then continue end
		local m = new("ModuleScript")
		m.Name = name
		m.Parent = service("ReplicatedStorage")
		sources[m] = fs.readFile(DIR .. file)
	end
end
function Sim.start(side: string, file: string, change: ((string) -> string)?)
	local source = fs.readFile(DIR .. file)
	if change then source = change(source) end
	local s = new(if side == "server" then "Script" else "LocalScript")
	s.Name = file
	task_.spawn(luau.load(source, { debugName = file, environment = environment(side, s), injectGlobals = true }))
end
function Sim.module(side: string, name: string): any return environment(side, nil).require(service("ReplicatedStorage"):FindFirstChild(name)) end

-- One frame: what is due, tweens, the picture (RenderStepped), then bodies and effects. `seen` is called when the picture would be drawn.
function Sim.advance(time: number, seen: (() -> ())?)
	local till = Sim.now + time
	while Sim.now < till - 1e-6 do
		Sim.now += Sim.step
		while heap[1] and heap[1].at <= Sim.now + 1e-6 do
			local item = pop()
			resume(item.co, table.unpack(item.args))
		end
		for i = #dying, 1, -1 do
			if dying[i].at <= Sim.now then table.remove(dying, i).item:Destroy() end
		end
		if Sim.idle then Sim.idle() end -- the Animator writes the joints first
		run.PreSimulation:Fire(Sim.step)
		stepBodies(Sim.step)
		run.Heartbeat:Fire(Sim.step)
		stepTweens()
		look()
		run.RenderStepped:Fire(Sim.step)
		for _, s in table.clone(steps) do task_.spawn(s.f, Sim.step) end
		stepEffects(Sim.step)
		if seen then seen() end
	end
end

function Sim.shapes() -- the models of the map and the bases by name; film_meshes.py brings the look
	local storage = Sim.game:GetService("ReplicatedStorage")
	local shapes = Sim.new("Folder")
	shapes.Name, shapes.Parent = "Shapes", storage
	for _, file in { "MapShapes", "BaseModels" } do
		for name in string.gmatch(require("@lune/fs").readFile(`roblox/{file}.shared.luau`), "\n\t(%w+) = { V%(") do
			local shape = Sim.new("MeshPart")
			shape.Name, shape.TextureID, shape.Parent = name, "own", shapes
		end
	end
end
return Sim
