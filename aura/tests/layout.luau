-- Where things on the screen really are: sizes and places of everything in PlayerGui, for the screens the game is played on.
local R = require("@lune/roblox")
local V2, Enum = R.Vector2, R.Enum
local Layout = {}

-- w, h: the picture in points. left, top, right: what the device keeps for its camera and round corners. bar: height of Roblox's own row at the top, icons: how far its buttons reach.
-- jump: middle (from the lower right corner of the free area) and radius of Roblox's jump button.
local function phone(w: number, h: number, side: number, top: number): any return { w = w, h = h, left = side, right = side, top = top, bar = 58, icons = 164, touch = true, jump = { 60, 55, 35 } } end
Layout.SCREENS = {
	se = phone(667, 375, 0, 0), mini = phone(812, 375, 50, 0), android = phone(800, 360, 0, 0), pro = phone(874, 402, 62, 20), max = phone(956, 440, 62, 20),
	ipad = { w = 1180, h = 820, left = 0, right = 0, top = 24, bar = 58, icons = 164, touch = true, jump = { 110, 150, 60 } },
	pc = { w = 1920, h = 1009, left = 0, right = 0, top = 0, bar = 58, icons = 164, touch = false },
	laptop = { w = 1366, h = 680, left = 0, right = 0, top = 0, bar = 58, icons = 164, touch = false },
	window = { w = 900, h = 560, left = 0, right = 0, top = 0, bar = 58, icons = 164, touch = false },
}

export type Rect = { x: number, y: number, w: number, h: number, k: number } -- k: how much the offsets are magnified
function Layout.install(Sim: any, screen: any)
	local area: { [any]: Rect } = {}
	local function kid(o: any, class: string): any return o:FindFirstChildOfClass(class) end
	local function shown(o: any): { any } -- what a list or a grid puts in order
		local list = {}
		for _, c in o:GetChildren() do if c:IsA("GuiObject") and c.Visible then table.insert(list, c) end end
		local at = {}
		for i, c in list do at[c] = i end
		table.sort(list, function(a, b) return if a.LayoutOrder ~= b.LayoutOrder then a.LayoutOrder < b.LayoutOrder else at[a] < at[b] end)
		return list
	end
	local rect: (any) -> Rect
	local function gui(o: any): Rect
		local insets = o._p.ScreenInsets or (if o.IgnoreGuiInset then Enum.ScreenInsets.DeviceSafeInsets else Enum.ScreenInsets.CoreUISafeInsets)
		local s = screen
		if insets == Enum.ScreenInsets.None then return { x = 0, y = 0, w = s.w, h = s.h, k = 1 } end
		if insets == Enum.ScreenInsets.TopbarSafeInsets then return { x = s.left + s.icons, y = s.top, w = s.w - s.left - s.right - s.icons, h = s.bar, k = 1 } end
		local top = s.top + (if insets == Enum.ScreenInsets.DeviceSafeInsets then 0 else s.bar)
		return { x = s.left, y = top, w = s.w - s.left - s.right, h = s.h - top, k = 1 }
	end
	local function sized(o: any, p: Rect, size: any): (number, number, number)
		local scale = kid(o, "UIScale")
		local k = p.k * (if scale then scale.Scale else 1)
		local own = if scale then scale.Scale else 1
		local w, h = (size.X.Scale * p.w + size.X.Offset * p.k) * own, (size.Y.Scale * p.h + size.Y.Offset * p.k) * own
		local limit, ratio = kid(o, "UISizeConstraint"), kid(o, "UIAspectRatioConstraint")
		if o._p.SizeConstraint == Enum.SizeConstraint.RelativeYY then w = (p.h * size.X.Scale) + size.X.Offset * k end
		if limit then
			local most, least = limit.MaxSize, limit.MinSize
			w, h = math.max(math.min(w, most.X * k), least.X * k), math.max(math.min(h, most.Y * k), least.Y * k)
		end
		if ratio then
			if ratio.AspectType == Enum.AspectType.ScaleWithParentSize then
				if ratio.DominantAxis == Enum.DominantAxis.Width then h = w / ratio.AspectRatio else w = h * ratio.AspectRatio end
			else
				w = math.min(w, h * ratio.AspectRatio)
				h = w / ratio.AspectRatio
			end
		end
		return w, h, k
	end
	function rect(o: any): Rect
		if area[o] then return area[o] end
		local out: Rect
		local parent = o.Parent
		if o:IsA("LayerCollector") then
			out = gui(o)
		elseif not parent or not (parent:IsA("GuiObject") or parent:IsA("LayerCollector")) then
			out = { x = 0, y = 0, w = 0, h = 0, k = 1 }
		else
			local p = rect(parent)
			local grid, list = kid(parent, "UIGridLayout"), kid(parent, "UIListLayout")
			if grid then
				local w, h, k = sized(o, p, grid.CellSize)
				local gapX, gapY = grid.CellPadding.X.Scale * p.w + grid.CellPadding.X.Offset * p.k, grid.CellPadding.Y.Scale * p.h + grid.CellPadding.Y.Offset * p.k
				local row = math.max(math.floor((p.w + gapX + 0.5) / (w + gapX)), 1)
				local i = (table.find(shown(parent), o) or 1) - 1
				out = { x = p.x + i % row * (w + gapX), y = p.y + i // row * (h + gapY), w = w, h = h, k = k }
			else
				local w, h, k = sized(o, p, o.Size)
				local at, anchor = o.Position, o.AnchorPoint
				out = { x = p.x + at.X.Scale * p.w + at.X.Offset * p.k - anchor.X * w, y = p.y + at.Y.Scale * p.h + at.Y.Offset * p.k - anchor.Y * h, w = w, h = h, k = k }
				if list then
					local y = p.y
					for _, other in shown(parent) do
						if other == o then break end
						local _, high = sized(other, p, other.Size)
						y += high + list.Padding.Scale * p.h + list.Padding.Offset * p.k
					end
					out.x, out.y = p.x, y
				end
			end
		end
		area[o] = out
		return out
	end
	local function fresh(o: any): Rect -- nothing is remembered from one question to the next
		table.clear(area)
		return rect(o)
	end
	Sim.getters.AbsoluteSize = function(o) local r = fresh(o) return V2.new(r.w, r.h) end
	Sim.getters.AbsolutePosition = function(o) local r = fresh(o) return V2.new(r.x, r.y - screen.top - screen.bar) end -- as in Roblox: counted from below its row
	Layout.rect = fresh

	local input = Sim.game:GetService("UserInputService")
	input.TouchEnabled, input.MouseEnabled, input.KeyboardEnabled = screen.touch, not screen.touch, not screen.touch
	Sim.workspace.CurrentCamera.ViewportSize = V2.new(screen.w, screen.h)
end
function Layout.changed(home: any) -- tells everybody who waits for a new size
	for _, o in home:GetDescendants() do
		for _, name in { "*AbsoluteSize", "*AbsolutePosition" } do if o._sig[name] then o._sig[name]:Fire() end end
	end
end
function Layout.visible(o: any): boolean
	while o do
		if o:IsA("LayerCollector") then return o.Enabled end
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return false
end
return Layout
