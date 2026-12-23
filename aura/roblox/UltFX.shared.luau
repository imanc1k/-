-- The ultimate of atom (the one of fire is in DiveFX, the one of ice in SnapFX). Client-side visuals only; the damage follows the same times from Moves.powers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Later = require(game:GetService("ReplicatedStorage"):WaitForChild("Later")) :: any
local Moves = require(ReplicatedStorage:WaitForChild("CombatMoves")) :: any
local Power = require(ReplicatedStorage:WaitForChild("PowerFX")) :: any
local Blocks = require(ReplicatedStorage:WaitForChild("UltBlocks")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomUlt")) :: any
local tween, during, emitter, shockRing = Power.tween, Power.during, Power.emitter, Power.shockRing
local STYLES, up, around, flat, pillar, booms = Blocks.STYLES, Blocks.up, Blocks.around, Blocks.flat, Blocks.pillar, Blocks.booms
local crater, embers, mist, lamp, dusk = Blocks.crater, Blocks.embers, Blocks.mist, Blocks.lamp, Blocks.dusk

local Ult = {}

task.spawn(function() -- the big pictures must be there before the first ultimate
	local list: { Instance } = {}
	local ids = {}
	for _, s in STYLES do
		table.insert(ids, s.boom)
		table.insert(ids, s.ground)
	end
	for _, id in ids do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)

function Ult.title(kind: string)
	local s = STYLES[kind]
	local home = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not s or not home then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltTitle"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 5
	gui.Parent = home
	local bars = {}
	for i = 0, 1 do -- film bars slide in from the edges
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0, i)
		bar.Position = UDim2.fromScale(0, i)
		bar.Size = UDim2.fromScale(1, 0)
		bar.Parent = gui
		tween(bar, 0.2, { Size = UDim2.fromScale(1, 0.075) })
		table.insert(bars, bar)
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.2, 0.27)
	label.Size = UDim2.fromScale(0.8, 0.13)
	label.Rotation = -4
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = s.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = gui
	local paint = Instance.new("UIGradient")
	paint.Color = ColorSequence.new(Color3.new(1, 1, 1), s.main)
	paint.Rotation = 90
	paint.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = s.deep:Lerp(Color3.new(0, 0, 0), 0.45)
	stroke.Thickness = 4
	stroke.Parent = label
	tween(label, 0.28, { Position = UDim2.fromScale(0.5, 0.27) }, Enum.EasingStyle.Back)
	task.delay(1.05, function()
		tween(label, 0.3, { Position = UDim2.fromScale(0.85, 0.27), TextTransparency = 1 })
		tween(stroke, 0.3, { Transparency = 1 })
		for _, bar in bars do tween(bar, 0.3, { Size = UDim2.fromScale(1, 0) }) end
	end)
	Later:AddItem(gui, 1.45)
end

Ult.charge, Ult.cage, Ult.captives, Ult.hold = Atom.charge, Atom.cage, Atom.captives, Atom.hold -- the glass cube

function Ult.play(character: Model?, kind: string, ground: Vector3)
	if kind == "atom" then
		Atom.play(character, ground)
	end
end

return Ult
