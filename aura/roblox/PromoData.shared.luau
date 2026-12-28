-- Promo codes: words from a video that bring shards of the eclipse, once for everybody who types them in.
-- The owner makes and deletes them in the game (his menu, page КОДЫ), they lie in the cloud and are at once good on every server. START is only what is there before his first change.
-- PromoServer decides, TycoonServer pays and remembers in the save (`codes`) which ones somebody has had, DailyClient (window НАГРАДЫ, page КОД) asks.
local Promo = {}

Promo.SHORT, Promo.LONG = 3, 16 -- letters of a code
Promo.MOST = 1000 -- shards of one code: the special hero costs as much
Promo.DAYS = 365 -- the longest time for a code with an end
Promo.LIST = 50 -- codes at the same time
Promo.TRIES, Promo.REST = 6, 60 -- so many wrong ones within so many seconds, then he has to wait: nobody shall guess

function Promo.clean(text: any): string? -- how a code is kept: capital latin letters and digits. nil: this cannot be one
	if type(text) ~= "string" or #text > 100 then return nil end
	local code = string.upper((string.gsub(text, "%s", "")))
	if #code < Promo.SHORT or #code > Promo.LONG or string.find(code, "[^A-Z0-9]") then return nil end
	return code
end
export type Code = { shards: number, ends: number } -- ends: os.time, 0 is never
Promo.START = { -- a hundred together, as much as a week of coming in
	IMANC1K = { shards = 20, ends = 0 },
	["100VISITS"] = { shards = 30, ends = 0 },
	RELEASE = { shards = 50, ends = 0 },
} :: { [string]: Code }
function Promo.alive(entry: Code, now: number): boolean return entry.ends == 0 or now < entry.ends end

return Promo
