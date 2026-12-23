-- Two more powers for each of the first three heroes: fire doubles and the dragon he steers, decay ray and leap through space.
-- Client-side visuals only, called by HeroFX like the newer heroes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage:WaitForChild("HeroKit")) :: any
local Clones = require(ReplicatedStorage:WaitForChild("CloneFX")) :: any
local Ride = require(ReplicatedStorage:WaitForChild("RideFX")) :: any
local Atom = require(ReplicatedStorage:WaitForChild("AtomFX")) :: any
local FX, ID = Kit.FX, Kit.ID
local up, around, smooth, rng, range, seq, colors = Kit.up, Kit.around, Kit.smooth, Kit.rng, Kit.range, Kit.seq, Kit.colors
local C, A, TAU = CFrame.new, CFrame.Angles, 2 * math.pi
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local More = { dragon = { cast = {}, cue = {} } }

-- Fire ------------------------------------------------------------------------------------------------------
More.dragon.cast.four = Clones.cast -- two burning doubles step out of him
function More.dragon.cue.four(c, what: string, data: any) Clones[what](c, data) end

More.dragon.cast.five, More.dragon.cue.five = Ride.cast, Ride.cue -- the dragon the player steers

-- Atom ----------------------------------------------------------------------------------------------------------
local LILAC, VIOLET, INK = rgb(240, 200, 255), rgb(190, 70, 255), rgb(85, 25, 225)
local PLASMA, DECAY = colors(WHITE, LILAC, VIOLET), colors(LILAC, VIOLET, INK)

return More
