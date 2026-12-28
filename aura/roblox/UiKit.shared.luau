-- How the interface looks: one picture with all icons and plates (src/ui_sheet.mjs), dark ink round everything, slanted plates, letters with an edge.
-- CombatHud builds the round buttons and the windows from it, the other scripts take their pieces from CombatHud.parts.
local Kit = {}
local SHEET = "rbxassetid://__UIKIT__"
local rgb = Color3.fromRGB
Kit.INK = rgb(26, 15, 36)
Kit.PLUM, Kit.DEEP, Kit.CARD = rgb(98, 60, 176), rgb(39, 20, 82), rgb(58, 34, 112) -- a window from above to below, and what lies in it
Kit.GREEN, Kit.BLUE, Kit.GOLD, Kit.RED, Kit.VIOLET, Kit.DULL = rgb(58, 206, 82), rgb(66, 150, 255), rgb(255, 184, 40), rgb(240, 58, 92), rgb(128, 78, 214), rgb(74, 50, 116)

local ICONS = { "coin", "gem", "star", "paw", "gift", "gear", "crown", "heal", "dash", "lock", "hammer", "chest", "check", "plus", "cross", "shield", "blink", "padlock", "punch", "trophy", "fire", "heart", "egg", "home" }
local PLATES = { -- where it lies in the picture, its size, the middle that is stretched
	slab = { Vector2.new(256, 384), Vector2.new(256, 104), Rect.new(56, 0, 200, 104) },
	fill = { Vector2.new(512, 384), Vector2.new(256, 104), Rect.new(56, 0, 200, 104) }, -- without the ink: what fills a bar
	tile = { Vector2.new(768, 384), Vector2.new(128, 128), Rect.new(44, 44, 84, 78) }, -- upright, round corners
} :: { [string]: { any } }

local function make(class: string, parent: Instance?, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do (item :: any)[key] = value end
	item.Parent = parent
	return item
end
local function image(parent: Instance?, corner: Vector2, size: Vector2, props: { [string]: any }?): ImageLabel
	local item = make("ImageLabel", nil, { BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = corner, ImageRectSize = size, Size = UDim2.fromScale(1, 1) })
	for key, value in props or {} do item[key] = value end
	item.Parent = parent
	return item
end
function Kit.has(name: string): boolean return table.find(ICONS, name) ~= nil end
function Kit.picture(parent: Instance?, name: string, props: { [string]: any }?): ImageLabel
	local i = (table.find(ICONS, name) :: number) - 1
	local item = image(parent, Vector2.new(i % 8, i // 8) * 128, Vector2.one * 128, props)
	item.ScaleType = Enum.ScaleType.Fit
	return item
end
function Kit.plate(parent: Instance?, shape: string, color: Color3, props: { [string]: any }?): ImageLabel
	local p = PLATES[shape]
	local item = image(parent, p[1], p[2], props)
	item.ScaleType, item.SliceCenter, item.ImageColor3 = Enum.ScaleType.Slice, p[3], color
	local function fit() -- the ends keep their slant at every height
		local high = item.AbsoluteSize.Y
		if high > 0 then item.SliceScale = if shape == "tile" then math.min(high / 128, 0.42) else high / 104 end
	end
	item:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return item
end
function Kit.spikes(parent: Instance?, color: Color3, props: { [string]: any }?): ImageLabel
	local item = image(parent, Vector2.new(0, 384), Vector2.one * 256, props)
	item.ImageColor3 = color
	return item
end
function Kit.stripes(parent: Instance?, props: { [string]: any }?): ImageLabel return image(parent, Vector2.new(514, 770), Vector2.new(508, 252), props) end
function Kit.ink(label: Instance, thickness: number?): UIStroke -- the dark edge of the letters
	return make("UIStroke", label, { Color = Kit.INK, Thickness = thickness or 2 })
end
-- A text button gets a plate. Whoever has made it goes on setting its Text, TextColor3, TextSize and BackgroundColor3: plate and letters follow.
function Kit.button(b: TextButton, shape: string?): ImageLabel
	b.BackgroundTransparency, b.AutoButtonColor = 1, false
	local plate = Kit.plate(b, shape or "slab", b.BackgroundColor3, { Name = "Plate", ZIndex = b.ZIndex })
	local words = make("TextLabel", b, { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(7, 1), Size = UDim2.new(1, -14, 1, -5), Font = b.Font, TextWrapped = b.TextWrapped, TextTruncate = b.TextTruncate, ZIndex = b.ZIndex })
	local ink = Kit.ink(words)
	local function follow()
		words.Text, words.TextColor3, words.TextSize = b.Text, b.TextColor3, b.TextSize
		ink.Thickness = math.clamp(b.TextSize * 0.13, 1.2, 2.6)
		plate.ImageColor3 = b.BackgroundColor3
	end
	for _, key in { "Text", "TextColor3", "TextSize", "BackgroundColor3" } do b:GetPropertyChangedSignal(key):Connect(follow) end
	b.TextTransparency = 1
	follow()
	return plate
end

-- The row at the top beside Roblox's own buttons: `Taken` = how much of it the coins use from the left. What comes there for a while (bosses, events) gets the rest.
function Kit.row(home: Instance): ScreenGui
	local probe = home:FindFirstChild("TopbarProbe") or make("ScreenGui", home, { Name = "TopbarProbe", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets })
	return probe
end
function Kit.lane(gui: ScreenGui, home: Instance, done: (number, number) -> ()) -- done(x of the middle in `gui`, width): the middle of the screen, if it is free there
	local row = Kit.row(home)
	local function fit()
		local from = row.AbsolutePosition.X - gui.AbsolutePosition.X + (row:GetAttribute("Taken") or 0) + 14
		local to = row.AbsolutePosition.X - gui.AbsolutePosition.X + row.AbsoluteSize.X - 6
		local wide, middle = math.clamp(gui.AbsoluteSize.X * 0.34, 150, 520), gui.AbsoluteSize.X / 2
		if middle - wide / 2 < from then
			wide = math.min(to - from, 300)
			middle = to - wide / 2
		end
		done(middle, wide)
	end
	for _, one in { gui, row } do
		one:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		one:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
	end
	row:GetAttributeChangedSignal("Taken"):Connect(fit)
	fit()
end

return Kit
