--!strict
-- Косметика за неониты, Game Passes и Developer Products.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(script.Parent.Net)
local St = require(script.Parent.State)
local Data = require(script.Parent.DataService)
local Cos, Store = Config.Cosmetics, Config.Store

local M = {}

function M.ownsCosmetic(s: St.S, c: any): boolean
	if c.special then
		return s.p.cos.owned[c.id] == true
	end
	if c.vip then
		return s.passes.vip == true
	end
	return c.gems == 0 or s.p.cos.owned[c.id] == true
end

function M.applyTrail(s: St.S)
	local ch = s.player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	for _, n in { "NITrail", "NIA0", "NIA1" } do
		local o = hrp:FindFirstChild(n)
		if o then
			o:Destroy()
		end
	end
	local c = Cos.byId[s.p.cos.eq.trail]
	local col = c and c.c and c.c.neon
	if not col then
		return
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "NIA0", "NIA1"
	a0.Position, a1.Position = Vector3.new(0, 1.2, 0.4), Vector3.new(0, -2, 0.4)
	a0.Parent, a1.Parent = hrp, hrp
	local t = Instance.new("Trail")
	t.Name = "NITrail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = ColorSequence.new(col)
	t.Transparency = NumberSequence.new(0.25, 1)
	t.LightEmission = 1
	t.Lifetime = 0.55
	t.MinLength = 0.1
	t.Parent = hrp
end

function M.loadPasses(s: St.S)
	for _, g in Store.passes do
		if g.id > 0 then
			local ok, has = Data.retry(3, function()
				return MarketplaceService:UserOwnsGamePassAsync(s.player.UserId, g.id)
			end)
			if ok and has then
				s.passes[g.key] = true
			end
		end
	end
end
local function grantPass(s: St.S, key: string)
	if s.passes[key] then
		return
	end
	s.passes[key] = true
	St.recompute(s)
	local def
	for _, g in Store.passes do
		if g.key == key then
			def = g
		end
	end
	Net.send(s.player, "rare", { text = string.upper(def.name), sub = "Спасибо за поддержку! Бонусы уже активны" })
end
local function grantProduct(s: St.S, d: any)
	if d.gems then
		St.addGems(s, d.gems)
	end
	if d.boost then
		s.p.boosts[d.boost] = math.max(s.p.boosts[d.boost], os.time()) + d.minutes * 60
		St.recompute(s)
	end
	s.full = true
	Net.send(s.player, "reward", { title = d.name, gems = d.gems })
end

-- ProcessReceipt: выдаём один раз, подтверждаем только после записи в DataStore
function M.receipt(info: any): Enum.ProductPurchaseDecision
	local no, yes = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
	local p = Players:GetPlayerByUserId(info.PlayerId)
	local s = p and St.get(p)
	if not p or not s or Data.isTemp(p) then
		return no
	end
	local def
	for _, d in Store.products do
		if d.id > 0 and d.id == info.ProductId then
			def = d
		end
	end
	if not def then
		warn("[Store] неизвестный товар " .. tostring(info.ProductId))
		return no
	end
	local rc = s.p.receipts
	if not table.find(rc, info.PurchaseId) then
		table.insert(rc, info.PurchaseId)
		while #rc > 60 do
			table.remove(rc, 1)
		end
		grantProduct(s, def)
	end
	return Data.save(p) and yes or no
end

function M.start()
	MarketplaceService.ProcessReceipt = M.receipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(p, id, bought)
		local s = St.get(p)
		if s and bought then
			for _, g in Store.passes do
				if g.id == id and g.id > 0 then
					grantPass(s, g.key)
				end
			end
		end
	end)
	-- Тестовые покупки: только в Studio и только пока не указан настоящий id
	Net.on("TestBuy", { "string" }, 3, function(p, key)
		local s = St.get(p)
		if not s or not RunService:IsStudio() then
			return false, "Доступно только в Studio"
		end
		for _, g in Store.passes do
			if g.key == key and g.id == 0 then
				grantPass(s, key)
				return true, "Тестовая покупка"
			end
		end
		for _, d in Store.products do
			if d.key == key and d.id == 0 then
				grantProduct(s, d)
				return true, "Тестовая покупка"
			end
		end
		return false, "Нет такого товара"
	end)
	Net.on("BuyCosmetic", { "string" }, 4, function(p, id)
		local s = St.get(p)
		local c = Cos.byId[id]
		if not s or not c then
			return false, "Нет такого предмета"
		end
		if M.ownsCosmetic(s, c) then
			return false, "Уже куплено"
		end
		if c.vip then
			return false, "Входит в VIP-статус"
		elseif c.special then
			return false, "Награда секретной лаборатории"
		end
		if not St.spend(s, "gems", c.gems) then
			return false, "Не хватает неонитов"
		end
		s.p.cos.owned[id] = true
		s.p.cos.eq[c.slot] = id
		St.recompute(s)
		M.applyTrail(s)
		Net.send(p, "cosmetic", { id = id })
		return true, nil
	end)
	Net.on("Equip", { "string" }, 6, function(p, id)
		local s = St.get(p)
		local c = Cos.byId[id]
		if not s or not c or not M.ownsCosmetic(s, c) then
			return false, "Предмет не куплен"
		end
		s.p.cos.eq[c.slot] = id
		St.recompute(s)
		if c.slot == "trail" then
			M.applyTrail(s)
		end
		return true, nil
	end)
end
return M
