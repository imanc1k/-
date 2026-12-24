-- Writes down what the pretend world looks like, frame by frame, for film.mjs (the pictures: film_shot.luau).
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF = R.Vector3, R.CFrame
local picture = require("./film_shot")
local function r3(x: number): number return math.round(x * 1000) / 1000 end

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

	local function shot(): any return picture(Sim, eye) end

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
