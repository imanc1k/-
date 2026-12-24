-- Writes down what the pretend world looks like, frame by frame, for film.mjs: solid parts, pictures, particles, ribbons and lights.
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF, Enum = R.Vector3, R.CFrame, R.Enum

local function r3(x: number): number return math.round(x * 1000) / 1000 end
local function add(list: { any }, ...) for _, x in { ... } do table.insert(list, if type(x) == "number" then r3(x) else x) end end
local function frameOf(list: { any }, cf: CFrame)
	local p, x, y, z = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
	add(list, p.X, p.Y, p.Z, x.X, x.Y, x.Z, y.X, y.Y, y.Z, z.X, z.Y, z.Z)
end
local function along(sequence: any, t: number): any -- value of a NumberSequence or ColorSequence
	local keys = sequence.Keypoints
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t <= b.Time then
			local k = if b.Time > a.Time then (t - a.Time) / (b.Time - a.Time) else 1
			return if type(a.Value) == "number" then a.Value + (b.Value - a.Value) * k else a.Value:Lerp(b.Value, k)
		end
	end
	return keys[#keys].Value
end
local function asset(id: string): string return string.match(id, "__(%w+)__") or "" end
local FACE = { -- where a picture on a side of a part goes: its middle, right and up
	[Enum.NormalId.Front] = CF.Angles(0, math.pi, 0), [Enum.NormalId.Back] = CF.identity, [Enum.NormalId.Right] = CF.Angles(0, math.pi / 2, 0), [Enum.NormalId.Left] = CF.Angles(0, -math.pi / 2, 0),
	-- measured in Studio: the top of a Decal on a floor or a ceiling points to +Z
	[Enum.NormalId.Top] = CF.Angles(-math.pi / 2, 0, 0) * CF.Angles(0, 0, math.pi), [Enum.NormalId.Bottom] = CF.Angles(math.pi / 2, 0, 0),
}
local SCREEN = { -- a SurfaceGui lies there otherwise: its width runs from +Z to -Z
	[Enum.NormalId.Top] = CF.fromMatrix(V3.zero, V3.new(0, 0, -1), V3.new(-1, 0, 0)), [Enum.NormalId.Bottom] = CF.fromMatrix(V3.zero, V3.new(0, 0, -1), V3.new(1, 0, 0)),
}
local SHAPE = { [Enum.PartType.Block] = "block", [Enum.PartType.Ball] = "ball", [Enum.PartType.Cylinder] = "cylinder" }
local MATERIAL = { [Enum.Material.Neon] = 1, [Enum.Material.ForceField] = 2, [Enum.Material.CrackedLava] = 3, [Enum.Material.Rock] = 4 }
local ORIENT = { [Enum.ParticleOrientation.FacingCamera] = 0, [Enum.ParticleOrientation.FacingCameraWorldUp] = 1, [Enum.ParticleOrientation.VelocityParallel] = 2, [Enum.ParticleOrientation.VelocityPerpendicular] = 3 }

local function side(part: any, face: any, screen: boolean?): (CFrame, number, number)
	local turn, s = screen and SCREEN[face] or FACE[face], part.Size
	local function long(v: Vector3): number return math.abs(v.X * s.X) + math.abs(v.Y * s.Y) + math.abs(v.Z * s.Z) end
	return part.CFrame * turn * CF.new(0, 0, long(turn.LookVector) / 2), long(turn.RightVector), long(turn.UpVector)
end

return function(Sim: any, args: { string }, prepare: () -> (), press: (string) -> (), hero: any, length: number)
	local _, out, kind, name, fps, view = table.unpack(args)
	local rate = tonumber(fps) or 30
	local root = hero:FindFirstChild("HumanoidRootPart")
	local VIEW = { play = { 25, -13, 0, 3 }, side = { 46, -12, 62, 9 }, far = { 60, -20, 25, 8 }, close = { 15, -8, 25, 3 }, show = { 19, -11, 24, 3 } } -- distance, pitch, yaw, height looked at
	local v = VIEW[view or "play"] or VIEW.play
	local own = string.split(view or "", ",") -- or four numbers of your own
	local eye: any = nil -- a fifth word: the hero looks and aims as in the play, only the picture is taken from there
	if #own == 5 then eye = { tonumber(own[1]), tonumber(own[2]), tonumber(own[3]), tonumber(own[4]), tonumber(own[5]) } end -- the fifth: how far ahead of the hero it looks
	if #own == 4 then v = { tonumber(own[1]), tonumber(own[2]), tonumber(own[3]), tonumber(own[4]) } :: any end
	local focus = root.CFrame.Position
	Sim.look = function()
		if view == "side" or view == "far" then focus = V3.new(0, 3, if name == "ult" then -14 else -8) else focus = focus:Lerp(root.CFrame.Position, 0.15) end
		return CF.new(focus + V3.new(0, v[4], 0)) * CF.Angles(0, math.rad(v[3]), 0) * CF.Angles(math.rad(v[2]), 0, 0) * CF.new(0, 0, v[1])
	end

	local function shot(): any
		local camera = Sim.workspace.CurrentCamera
		local f = { c = {}, g = {}, p = {}, q = {}, s = {}, b = {}, l = {}, t = {} }
		frameOf(f.c, if eye then CF.new(V3.new(0, eye[4], -eye[5])) * CF.Angles(0, math.rad(eye[3]), 0) * CF.Angles(math.rad(eye[2]), 0, 0) * CF.new(0, 0, eye[1]) else camera.CFrame)
		add(f.c, camera.FieldOfView)
		local lamp = Sim.game:GetService("Lighting")
		f.a = { r3(lamp.OutdoorAmbient.R / 0.46), r3(lamp.OutdoorAmbient.G / 0.49), r3(lamp.OutdoorAmbient.B / 0.6), r3(lamp.Brightness / 2.98) } -- against the usual light of the place
		for _, e in lamp:GetChildren() do
			if e.ClassName ~= "ColorCorrectionEffect" then continue end
			local g = {}
			add(g, e.Brightness, e.Contrast, e.Saturation, e.TintColor.R, e.TintColor.G, e.TintColor.B)
			table.insert(f.g, g)
		end
		local function picture(cf: CFrame, w: number, h: number, texture: string, color: Color3, alpha: number, lit: number, bright: number, rect: { number }?, grad: any?, round: boolean?)
			if alpha < 0.004 then return end
			local q = { asset(texture) .. (if round then "@" else "") }
			frameOf(q, cf)
			add(q, w, h, color.R, color.G, color.B, alpha, lit, bright)
			local x = rect or { 0, 0, 1, 1, 0, 0, 1, 1 } -- place on the side, then the piece of the picture
			add(q, table.unpack(x))
			if grad then
				local keys = grad.Transparency.Keypoints
				local a, b = keys[math.max(#keys // 2, 1)], keys[math.min(#keys // 2 + 1, #keys)]
				add(q, math.rad(grad.Rotation), a.Time, a.Value, b.Time, b.Value)
			end
			table.insert(f.q, q)
		end
		local function gui(o: any, cf: CFrame, w: number, h: number, box: { number }, clip: { number }, canvas: Vector2, bright: number)
			if not o.Visible then return end
			local x, y = box[1] + o.Position.X.Scale * box[3] + o.Position.X.Offset, box[2] + o.Position.Y.Scale * box[4] + o.Position.Y.Offset
			local sx, sy = o.Size.X.Scale * box[3] + o.Size.X.Offset, o.Size.Y.Scale * box[4] + o.Size.Y.Offset
			x -= o.AnchorPoint.X * sx
			y -= o.AnchorPoint.Y * sy
			if o.ClassName == "Frame" and o.BackgroundTransparency < 0.996 then -- a plain area; one whose colour changes from top to bottom comes in strips
				local grad = o:FindFirstChildOfClass("UIGradient")
				local n = if grad then 12 else 1
				for i = 1, n do
					local color = if grad then along(grad.Color, (i - 0.5) / n) else o.BackgroundColor3
					picture(cf, w, h, "", color, (1 - o.BackgroundTransparency) * (if grad then 1 - along(grad.Transparency, (i - 0.5) / n) else 1), 0, bright, { x / canvas.X, (y + sy * (i - 1) / n) / canvas.Y, (x + sx) / canvas.X, (y + sy * i / n) / canvas.Y, 0, 0, 1, 1 })
				end
			end
			if o.ClassName == "ImageLabel" and o.ImageTransparency < 0.996 then
				local x0, y0, x1, y1 = math.max(x, clip[1]), math.max(y, clip[2]), math.min(x + sx, clip[3]), math.min(y + sy, clip[4])
				if x1 > x0 and y1 > y0 then
					local many = if o.ScaleType == Enum.ScaleType.Tile then 1 / o.TileSize.X.Scale else 1
					local high = if o.ScaleType == Enum.ScaleType.Tile then 1 / o.TileSize.Y.Scale else 1
					local part = { (x0 - x) / sx * many, (y0 - y) / sy * high, (x1 - x) / sx * many, (y1 - y) / sy * high }
					local rect, from = o.ImageRectSize, o.ImageRectOffset
					if rect.X > 0 then -- one step of a film: these pictures have 512 pixels, those of the auras 1024
						local all = if rect.X >= 256 then 1024 else 512
						part = { (from.X + part[1] * rect.X) / all, (from.Y + part[2] * rect.Y) / all, (from.X + part[3] * rect.X) / all, (from.Y + part[4] * rect.Y) / all }
					end
					picture(cf, w, h, o.Image, o.ImageColor3, 1 - o.ImageTransparency, 0, bright, { x0 / canvas.X, y0 / canvas.Y, x1 / canvas.X, y1 / canvas.Y, table.unpack(part) }, o:FindFirstChildOfClass("UIGradient"), o:FindFirstChildOfClass("UICorner") ~= nil)
				end
			end
			local inner = if o.ClipsDescendants then { math.max(x, clip[1]), math.max(y, clip[2]), math.min(x + sx, clip[3]), math.min(y + sy, clip[4]) } else clip
			for _, k in o:GetChildren() do if k:IsA("GuiObject") then gui(k, cf, w, h, { x, y, sx, sy }, inner, canvas, bright) end end
		end
		local edges = {} -- outlines that belong to somebody else than their parent
		for _, o in Sim.workspace:GetChildren() do if o.ClassName == "Highlight" and o.Adornee then edges[o.Adornee] = o end end
		for _, o in Sim.workspace:GetDescendants() do
			local class, parent = o.ClassName, o.Parent
			if o:IsA("BasePart") then
				local clear = 1 - (1 - o.Transparency) * (1 - o.LocalTransparencyModifier)
				if o.Name == "Baseplate" then
					if clear > 0.99 then f.a[5] = 1 end -- the floor is hidden (CanyonFX), its pieces lie there instead
					continue
				end
				if clear > 0.99 then continue end
				local glow = (if parent ~= Sim.workspace then parent:FindFirstChildOfClass("Highlight") else nil) or edges[parent]
				local fill = if glow and glow.Enabled then 1 - glow.FillTransparency else 0
				local color = if fill > 0.5 then o.Color:Lerp(glow.FillColor, fill) else o.Color
				local p = { if class == "MeshPart" then (if parent.ClassName == "Model" and parent:FindFirstChildOfClass("Humanoid") then (if o.Name == "Head" then "ball" else "block") else o.Name) elseif class == "WedgePart" then "wedge" elseif class == "CornerWedgePart" then "corner" else SHAPE[o.Shape] or "block" }
				add(p, o.Size.X, o.Size.Y, o.Size.Z)
				frameOf(p, o.CFrame)
				add(p, color.R, color.G, color.B, 1 - clear, if fill > 0.5 then 1 elseif o.Name == "GroundPiece" then 5 else MATERIAL[o.Material] or 0)
				add(p, if class == "MeshPart" and o.TextureID == "" then 1 else 0) -- its own colour instead of the picture
				if fill > 0 and fill <= 0.5 then add(p, glow.FillColor.R, glow.FillColor.G, glow.FillColor.B, fill) end -- lies over it whatever the light is
				table.insert(f.p, p)
				if o.Name ~= "Head" then continue end
				for x = -1, 1, 2 do -- eyes, to see where somebody looks
					local eye = { "ball" }
					add(eye, o.Size.X * 0.15, o.Size.Y * 0.24, o.Size.Z * 0.1)
					frameOf(eye, o.CFrame * CF.new(o.Size.X * 0.17 * x, o.Size.Y * 0.08, -o.Size.Z * 0.47))
					add(eye, 0.05, 0.04, 0.08, 1 - clear, 0)
					table.insert(f.p, eye)
				end
			elseif class == "Decal" or class == "Texture" then
				if parent:IsA("BasePart") and o.Transparency < 0.996 then
					local cf, w, h = side(parent, o.Face)
					picture(cf, w, h, o.Texture, o.Color3, 1 - o.Transparency, 1, 1)
				end
			elseif class == "SurfaceGui" and o.Enabled and parent:IsA("BasePart") then
				local cf, w, h = side(parent, o.Face, true)
				local canvas = o.CanvasSize
				for _, k in o:GetChildren() do if k:IsA("GuiObject") then gui(k, cf, w, h, { 0, 0, canvas.X, canvas.Y }, { 0, 0, canvas.X, canvas.Y }, canvas, o.Brightness) end end
			elseif class == "ParticleEmitter" then
				local cf = Sim.home(o)
				local grid = Sim.GRID[o.FlipbookLayout] or 1
				for _, p in o._list do
					local age = Sim.now - p.born
					local t = math.clamp(age / p.life, 0, 1)
					local alpha = 1 - along(o.Transparency, t)
					if alpha < 0.004 then continue end
					local at, way = p.at, p.v
					if o.LockedToPart then at, way = cf * at, cf:VectorToWorldSpace(way) end
					local color, cells = along(o.Color, t), grid * grid
					local cell = if grid == 1 then 0 elseif o.FlipbookMode == Enum.ParticleFlipbookMode.OneShot then math.min(math.floor(t * cells), cells - 1) elseif o.FlipbookMode == Enum.ParticleFlipbookMode.Random then math.floor(p.seed * cells) % cells else math.floor(age * p.fps + p.first * cells) % cells
					local s = { asset(o.Texture) }
					add(s, at.X, at.Y, at.Z, along(o.Size, t), along(o.Squash, t), math.rad(p.turn + p.spin * age), color.R, color.G, color.B, alpha, o.LightEmission, o.Brightness, ORIENT[o.Orientation] or 0, way.X, way.Y, way.Z, o.ZOffset, grid, cell)
					table.insert(f.s, s)
				end
			elseif class == "Beam" then
				local a, b = o.Attachment0, o.Attachment1
				if not a or not b or not o.Enabled or (o.Width0 < 0.02 and o.Width1 < 0.02) then continue end
				local p0, p3 = a.WorldPosition, b.WorldPosition
				local p1, p2 = p0 + a.WorldCFrame.RightVector * o.CurveSize0, p3 - b.WorldCFrame.RightVector * o.CurveSize1
				local n, long = math.max(o.Segments, 1), (p3 - p0).Magnitude
				local turns = if o.TextureMode == Enum.TextureMode.Stretch then o.TextureLength else long / math.max(o.TextureLength, 0.01)
				local list = { asset(o.Texture), n + 1, o.LightEmission, o.Brightness, if o.FaceCamera then 1 else 0 }
				for i = 0, n do
					local t = i / n
					local u = 1 - t
					local at, color = p0 * u ^ 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ^ 3, along(o.Color, t)
					add(list, at.X, at.Y, at.Z, o.Width0 + (o.Width1 - o.Width0) * t, color.R, color.G, color.B, 1 - along(o.Transparency, t), t * turns + (o._offset or 0) - (Sim.now * o.TextureSpeed) % 1)
				end
				table.insert(f.b, list)
			elseif class == "Trail" then
				local run, count = nil :: any, #o._list
				local function close() if run and run[2] > 1 then table.insert(f.b, run) end end
				for i, x in o._list do
					if x.cut or not run then
						close()
						run = { asset(o.Texture), 0, o.LightEmission, o.Brightness, 1 }
					end
					local t = math.clamp((Sim.now - x.born) / o.Lifetime, 0, 1)
					local at, color = (x.a + x.b) / 2, along(o.Color, t)
					run[2] += 1
					add(run, at.X, at.Y, at.Z, (x.a - x.b).Magnitude * along(o.WidthScale, t), color.R, color.G, color.B, 1 - along(o.Transparency, t), i / math.max(count, 1))
				end
				close()
			elseif class == "PointLight" and o.Enabled and o.Brightness > 0.02 then
				local at, l = if parent:IsA("Attachment") then parent.WorldPosition else parent.CFrame.Position, {}
				add(l, at.X, at.Y, at.Z, o.Color.R, o.Color.G, o.Color.B, o.Range, o.Brightness)
				table.insert(f.l, l)
			elseif class == "BillboardGui" and o.Enabled then
				local label = o:FindFirstChildOfClass("TextLabel")
				local at = if parent:IsA("BasePart") then parent.CFrame.Position else nil
				local still = o:FindFirstChildOfClass("ImageLabel")
				if still and at then -- a picture that always looks at the camera
					local w, h = o.Size.X.Scale * still.Size.X.Scale, o.Size.Y.Scale * still.Size.Y.Scale
					local eye = Sim.workspace.CurrentCamera.CFrame
					picture(CF.new(at) * eye.Rotation * CF.Angles(0, 0, -math.rad(still.Rotation)), w, h, still.Image, still.ImageColor3, 1 - still.ImageTransparency, 0, o.Brightness)
				end
				if not label or not at then continue end
				local t = { label.Text }
				add(t, at.X, at.Y, at.Z, o.Size.Y.Scale * label.Size.Y.Scale, label.TextColor3.R, label.TextColor3.G, label.TextColor3.B, 1 - label.TextTransparency, label.Rotation)
				table.insert(f.t, t)
			end
		end
		local title = Sim.player:FindFirstChild("PlayerGui"):FindFirstChild("UltTitle")
		local label = title and title:FindFirstChildOfClass("TextLabel")
		if label then
			local bar, c = title:FindFirstChildOfClass("Frame"), label:FindFirstChildOfClass("UIGradient").Color.Keypoints[2].Value
			f.n = { label.Text, r3(label.Position.X.Scale), r3(label.Position.Y.Scale), r3(1 - label.TextTransparency), r3(bar.Size.Y.Scale), r3(c.R), r3(c.G), r3(c.B) }
		end
		return f
	end

	prepare()
	local frames, tick_ = {}, 0
	local every = math.max(math.round(60 / rate), 1)
	local function seen()
		tick_ += 1
		if tick_ % every == 0 then table.insert(frames, shot()) end
	end
	Sim.advance(0.3, seen)
	press(name)
	Sim.advance(tonumber(process.env.SECONDS) or (if kind == "atom" and name == "ult" then 13.8 else length - 2), seen)
	fs.writeFile(out, serde.encode("json", { fps = rate, frames = frames }))
	print(#frames, "frames")
end
