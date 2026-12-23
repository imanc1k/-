-- Draws what the server tells about the powers of HeroData: "cast" when one is released, "cue" for its next step, "hold" for people it carries.
-- Every hero has a module with `cast` and `cue` for its powers; the newer ones also bring their aura, entrance and blows. Client-side only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function module(name: string): any return require(ReplicatedStorage:WaitForChild(name)) :: any end
local Heroes, Circle, Kit, More = module("HeroData"), module("MagicCircle"), module("HeroKit"), module("HeroMore")
local MODULES: { [string]: any } = {
	dragon = More.dragon, ice = More.ice, atom = More.atom,
	demon = module("HeroDemon"), bolt = module("HeroBolt"), water = module("HeroWater"), earth = module("HeroEarth"), wind = module("HeroWind"), light = module("HeroLight"), poison = module("HeroPoison"),
}
local Fx = { modules = MODULES, warm = Kit.warm }

-- What a cast has to remember until it is over, the newest one for every power.
local casts: { [Model]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any

function Fx.cast(character: Model, kind: string, slot: string, data: { [string]: any })
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local draw = MODULES[kind].cast[slot]
	if not root or not draw then return end
	local p = Heroes.list[kind].powers[slot]
	local look = data.from.LookVector * Kit.FLAT
	local c = {
		character = character, root = root, kind = kind, slot = slot, p = p, data = data, from = data.from, at = data.at, look = if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis,
		own = character == Players.LocalPlayer.Character,
	}
	local mine = casts[character] or {}
	casts[character], mine[slot] = mine, c
	if not c.own and Kit.FX.unseen(data.at) and Kit.FX.unseen(data.from.Position) then
		mine[slot] = nil -- its next steps are left out too
		return
	end
	if p.range > 0 and p.radius then Circle.place(data.at, kind, slot, p) end
	draw(c)
end
function Fx.cue(character: Model, kind: string, slot: string, ...)
	local mine = casts[character]
	local c, draw = mine and mine[slot], MODULES[kind].cue[slot]
	if c and draw then draw(c, ...) end
end

-- Fire and ice have their ultimates in UltFX; the camera is led round them like round the others (see Kit.film).
local FILMS: { [string]: { { number } } } = {
	dragon = { { 0, 22, 38, 6, 8, 72 }, { 1, 44, 34, 4, 13, 68 }, { 2.2, 66, 35, 4, 17, 70 }, { 2.8, 76, 40, 4, 22, 76 }, { 3.3, 82, 46, 6, 13, 76 }, { 4.5, 94, 56, 13, 14, 76 } },
	ice = { { 0, 18, 46, 6, 12, 78 }, { 0.9, 32, 50, 5, 25, 82 }, { 1.7, 42, 50, 5, 12, 80 }, { 3.1, 58, 54, 11, 9, 74 } },
}
function Fx.film(character: Model, kind: string, place: CFrame): boolean
	local look = place.LookVector * Kit.FLAT
	if not FILMS[kind] then return false end
	return Kit.film({ own = character == Players.LocalPlayer.Character, character = character, at = place.Position, look = if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis }, FILMS[kind])
end

-- Life coming back: a green number and a few lights that rise along the body.
function Fx.heal(character: Model, amount: number)
	local root = Kit.rootOf(character)
	if not root then return end
	Kit.FX.damageNumber(root.Position + Vector3.new(0, 1, 0), `+{math.floor(amount + 0.5)}`, false, Color3.fromRGB(120, 255, 150))
	Kit.field(root.CFrame, Vector3.new(3, 4, 3), 26, 0.35, { Color = Kit.colors(Color3.new(1, 1, 1), Color3.fromRGB(110, 255, 150)), Speed = Kit.range(3, 7), Size = Kit.seq(0.6, 0) })
end
-- A blow of the lightning hero jumps on to somebody else.
function Fx.arc(from: Model, to: Model)
	local a, b = Kit.rootOf(from), Kit.rootOf(to)
	local hero = Heroes.list.bolt
	if not a or not b then return end
	Kit.bolt(a.Position, b.Position, 1.8, hero.main, hero.deep, 0.28, { flicker = true })
	Kit.sparks(b.Position, 8, 26, 0.8, 0.4, Kit.colors(Color3.new(1, 1, 1), hero.main))
end

return Fx
