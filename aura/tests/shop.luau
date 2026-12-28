-- What is bought for Robux, with the real server script: passes, coins, a payment reported twice, a cloud that does not answer. Run from aura/:
--   lune run tests/shop.luau
local R = require("@lune/roblox")
local Sim = require("./sim")
Sim.shapes()
Sim.modules()
local Data, Shop = Sim.module("server", "TycoonData"), Sim.module("server", "ShopData")
for i, good in Shop.GOODS do good.id = 100 + i end
local fails = 0
local function check(what: string, ok: any, extra: any?)
	print(if ok then "ok  " else "FAIL", what, extra or "")
	if not ok then fails += 1 end
end
local YES, LATER = R.Enum.ProductPurchaseDecision.PurchaseGranted, R.Enum.ProductPurchaseDecision.NotProcessedYet
Sim.saves.p1 = { coins = 100, items = { "gen1", "gen2" }, time = 0 }
Sim.start("server", "CombatServer.server.luau")
Sim.start("server", "TycoonServer.server.luau")
local remote = Sim.game:GetService("ReplicatedStorage"):FindFirstChild("Tycoon")
local player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
player:SetAttribute("Hero", "dragon")
Sim.advance(3)
local function coins(): number return player:GetAttribute("Coins") end
local function receipt(id: string, product: number): any
	local answer
	Sim.task.spawn(function() answer = Sim.shop.ProcessReceipt({ PlayerId = player.UserId, ProductId = product, PurchaseId = id }) end)
	Sim.advance(1)
	return answer
end
check("nothing for free", player:GetAttribute("Income") == 5 and not player:GetAttribute("Pass_Double"))
remote:FireServer("shop", "Double")
remote:FireServer("shop", "Power")
remote:FireServer("shop", "nonsense")
Sim.advance(0.3)
check("Roblox's window opens", table.concat(Sim.market.prompts, " ") == "101 103", table.concat(Sim.market.prompts, " "))
Sim.shop.PromptGamePassPurchaseFinished:Fire(player, 101, true)
Sim.advance(3)
check("a client that only says it has paid gets nothing", player:GetAttribute("Income") == 5)
Sim.market.owned[101] = true
Sim.advance(3)
check("x2 works at once", player:GetAttribute("Income") == 10 and player:GetAttribute("Pass_Double") == true)

local function left(key: string): number return math.floor((player:GetAttribute("Boost_" .. key) or 0) - Sim.workspace:GetServerTimeNow() + 0.5) end
local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
check("the double blows are granted", receipt("a", 103) == YES and left("Power") >= 898 and left("Power") <= 900, left("Power"))
check("it is in the save", Sim.saves.p1.boosts.Power >= 897 and Sim.saves.p1.receipts[1] == "a")
check("the same payment again brings nothing more", receipt("a", 103) == YES and left("Power") < 900)
check("a second payment adds its time", receipt("a2", 103) == YES and left("Power") > 1790, left("Power"))
check("without it the health is as usual", humanoid.MaxHealth == 100)
Sim.offline = true
check("without the cloud Roblox shall ask again", receipt("b", 104) == LATER)
Sim.offline = false
check("then it is granted once", receipt("b", 104) == YES and left("Life") <= 900 and humanoid.MaxHealth == 200 and humanoid.Health == 200, left("Life"))
check("an unknown thing", receipt("c", 999) == LATER)
check("one that is not here", Sim.shop.ProcessReceipt({ PlayerId = 77, ProductId = 103, PurchaseId = "d" }) == LATER)

Sim.advance(4)
check("without the pass the vault fills", player:GetAttribute("Bank") > 20)
Sim.market.owned[102] = true
Sim.shop.PromptGamePassPurchaseFinished:Fire(player, 102, true)
Sim.advance(2)
local before = coins()
Sim.advance(10)
check("automatic collecting", coins() - before >= 90 and coins() - before <= 110 and player:GetAttribute("Bank") <= 6, coins() - before)

local last, power = coins(), left("Power")
Sim.leave(player)
local gone = Sim.now
Sim.advance(3)
player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
Sim.advance(3)
check("after coming back everything is there", coins() >= last and player:GetAttribute("Pass_Double") == true and player:GetAttribute("Pass_Auto") == true)
check("the paid time has waited", left("Power") <= power and left("Power") >= power - 8 and Sim.now - gone >= 5, power - left("Power"))
humanoid = player.Character:FindFirstChildOfClass("Humanoid")
check("the new body is strong too", humanoid.MaxHealth == 200)
check("an old payment is still known", receipt("a", 103) == YES and left("Power") <= power)
Sim.leave(player)
Sim.advance(3)
Sim.saves.p1.boosts = { Power = 6, Life = 6 }
player, body = Sim.join("Hero", R.CFrame.new(0, 3.5, 0))
body()
Sim.advance(3)
humanoid = player.Character:FindFirstChildOfClass("Humanoid")
check("the rest of the time works", humanoid.MaxHealth == 200 and player:GetAttribute("Boost_Power") ~= nil)
Sim.advance(6)
check("then it is over", humanoid.MaxHealth == 100 and humanoid.Health <= 100 and player:GetAttribute("Boost_Power") == nil and player:GetAttribute("Boost_Life") == nil)
for _, e in Sim.errors do
	if string.find(e, "does not answer", 1, true) then continue end
	print("ERROR", e)
	fails += 1
end
print(if fails == 0 then "ALL PASSED" else fails .. " FAILED")
