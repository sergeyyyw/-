--!strict
-- Улучшения, технологии, престиж, ежедневные задания и награды, контракты.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)
local Format = require(Shared.Format)
local Net = require(script.Parent.Net)
local St = require(script.Parent.State)
local Plots = require(script.Parent.PlotService)
local Prod = require(script.Parent.ProductionService)
local Up, Tech, Quests = Config.Upgrades, Config.Tech, Config.Quests

local M = {}
local rnd = Random.new()

-- ── задания ────────────────────────────────────────────────────────────────
-- Стадия игрока определяет объём задания
function M.stage(s: St.S): number
	return s.p.owned.sector_c and 3 or s.p.owned.lab_1 and 2 or 1
end
local function rollDay(s: St.S)
	local d = Quests.day(os.time())
	if s.p.quests.day ~= d then
		s.p.quests = { day = d, prog = {}, claimed = {}, visited = {}, liked = {}, stage = M.stage(s) }
		s.full = true
	end
end
function M.bump(s: St.S, stat: string, n: number)
	rollDay(s)
	local q = s.p.quests
	local before = q.prog[stat] or 0
	q.prog[stat] = before + n
	for i, idx in Quests.pick(q.day) do
		local def = Quests.pool[idx]
		local goal = def.goals[q.stage or 1]
		if def.stat == stat and before < goal and before + n >= goal and not q.claimed[tostring(i)] then
			Net.toast(s.player, "Задание выполнено — заберите награду!", "good")
			s.full = true
		end
	end
end

-- ── контракты ──────────────────────────────────────────────────────────────
local CLIENTS = { "Верфь «Полярис»", "Корпорация «Гелиос»", "Орбитальный дом", "Депо «Магистраль»", "Фонд «Аврора»", "Лаборатория «Квант»", "Метрострой-7", "Завод «Титан»" }
local function rollOffers(s: St.S)
	local avail = {}
	for _, r in Config.Resources.list do
		if s.stats.lines[r.id].built then
			table.insert(avail, r)
		end
	end
	local offers = {}
	if #avail > 0 then
		for i = 1, 3 do
			-- Чаще предлагаем самые дорогие из доступных ресурсов
			local r = avail[math.max(rnd:NextInteger(1, #avail), rnd:NextInteger(1, #avail))]
			local secs = ({ 75, 150, 270 })[i]
			local units = math.clamp(math.floor(s.stats.lines[r.id].rate * secs), 10, math.floor(s.stats.capacity * 0.85))
			table.insert(offers, {
				id = rnd:NextInteger(1, 1e9), res = r.id, n = units, client = CLIENTS[rnd:NextInteger(1, #CLIENTS)],
				cash = math.floor(units * s.stats.price[r.id] * (1.35 + 0.15 * i)), rp = 8 * i * M.stage(s), gems = i + 1, time = secs * 3 + 60,
			})
		end
	end
	s.p.contracts.offers = offers
	s.p.contracts.refresh = os.time() + 240
	s.full = true
end

function M.tick(s: St.S)
	rollDay(s)
	local c = s.p.contracts
	if s.p.owned.office and os.time() >= c.refresh then
		rollOffers(s)
	end
	for i = #c.active, 1, -1 do
		if os.time() > c.active[i].due then
			Net.toast(s.player, "Контракт просрочен: " .. c.active[i].client, "bad")
			table.remove(c.active, i)
			s.full = true
		end
	end
end

function M.prestige(s: St.S): (boolean, string?)
	if not s.p.owned.quantum_proc then
		return false, "Сначала запустите квантовую линию"
	end
	if s.p.cash < Economy.PRESTIGE_COST * (1 + s.p.prestige) then
		return false, "Нужно " .. Format.cash(Economy.PRESTIGE_COST * (1 + s.p.prestige))
	end
	local p = s.p
	p.prestige += 1
	p.cash = Economy.START_CASH
	p.owned, p.up, p.storage = {}, {}, {}
	p.contracts = { active = {}, offers = {}, refresh = 0 }
	St.addGems(s, 150)
	Plots.rebuild(s)
	Net.all("toast", { text = s.player.DisplayName .. " основал новую корпорацию! Престиж " .. p.prestige, style = "rare" })
	Net.send(s.player, "rare", { text = "ПРЕСТИЖ " .. p.prestige, sub = "+50% к цене всего товара навсегда" })
	return true, nil
end

function M.start()
	table.insert(Prod.onSold, function(s, n, trade)
		M.bump(s, "sold", n)
		if trade then
			M.bump(s, "tradeSold", n)
		end
	end)
	table.insert(Prod.onMade, function(s, n)
		M.bump(s, "produced", n)
	end)
	table.insert(Plots.onBuilt, function(s, it)
		M.bump(s, "built", 1)
		if it.id == "office" then
			rollOffers(s)
		end
	end)

	Net.on("Upgrade", { "string" }, 10, function(p, id)
		local s = St.get(p)
		local u = Up.byId[id]
		if not s or not u then
			return false, "Нет такого улучшения"
		end
		if not s.p.owned.iron_proc then
			return false, "Сначала запустите железную линию"
		end
		local l = s.p.up[id] or 0
		if l >= Up.MAX then
			return false, "Максимальный уровень"
		end
		if not St.spend(s, "cash", Up.cost(id, l)) then
			return false, "Не хватает денег"
		end
		s.p.up[id] = l + 1
		s.p.stats.upgrades += 1
		St.recompute(s)
		M.bump(s, "upgrades", 1)
		Net.send(p, "upgraded", { id = id, level = l + 1, tier = Up.tier(l + 1) > Up.tier(l) })
		return true, nil
	end)

	Net.on("Research", { "string" }, 5, function(p, id)
		local s = St.get(p)
		local t = Tech.byId[id]
		if not s or not t then
			return false, "Нет такой технологии"
		end
		if s.p.tech[id] then
			return false, "Уже изучено"
		end
		for _, r in t.req do
			if not s.p.tech[r] then
				return false, "Сначала изучите: " .. Tech.byId[r].name
			end
		end
		if not St.spend(s, "rp", t.cost) then
			return false, "Не хватает очков исследований"
		end
		s.p.tech[id] = true
		St.recompute(s)
		Plots.refreshPads(s)
		Net.send(p, "rare", { text = "НОВАЯ ТЕХНОЛОГИЯ", sub = t.name .. ": " .. t.desc })
		return true, nil
	end)

	Net.on("Prestige", {}, 1, function(p)
		local s = St.get(p)
		if not s then
			return false, nil
		end
		local ok, why = M.prestige(s)
		return ok, why
	end)

	Net.on("ClaimQuest", { "number" }, 4, function(p, i)
		local s = St.get(p)
		if not s then
			return false, nil
		end
		rollDay(s)
		local q = s.p.quests
		local idx = Quests.pick(q.day)[i]
		if not idx then
			return false, "Нет такого задания"
		end
		local def = Quests.pool[idx]
		if q.claimed[tostring(i)] then
			return false, "Награда уже получена"
		end
		if (q.prog[def.stat] or 0) < def.goals[q.stage or 1] then
			return false, "Задание ещё не выполнено"
		end
		q.claimed[tostring(i)] = true
		local cash = St.worth(s, 60, 200)
		St.addGems(s, def.gems)
		St.addRP(s, def.rp)
		St.addCash(s, cash)
		s.full = true
		Net.send(p, "reward", { title = "Задание выполнено", cash = cash, gems = def.gems, rp = def.rp })
		return true, nil
	end)

	Net.on("ClaimDaily", {}, 2, function(p)
		local s = St.get(p)
		if not s then
			return false, nil
		end
		local today, d = Quests.day(os.time()), s.p.daily
		if d.last == today then
			return false, "Сегодня награда уже получена. Возвращайтесь завтра!"
		end
		d.streak = d.last == today - 1 and d.streak + 1 or 1
		d.last = today
		local r = Quests.streak[(d.streak - 1) % #Quests.streak + 1]
		local cash = St.worth(s, 90, 300)
		St.addGems(s, r.gems)
		St.addRP(s, r.rp)
		St.addCash(s, cash)
		s.full = true
		Net.send(p, "reward", { title = "День " .. d.streak .. " подряд", cash = cash, gems = r.gems, rp = r.rp })
		return true, nil
	end)

	Net.on("AcceptContract", { "number" }, 4, function(p, id)
		local s = St.get(p)
		if not s then
			return false, nil
		end
		if not s.p.owned.office then
			return false, "Постройте офис, чтобы брать контракты"
		end
		local c = s.p.contracts
		if #c.active >= 3 then
			return false, "Не больше трёх контрактов одновременно"
		end
		for i, o in c.offers do
			if o.id == id then
				table.remove(c.offers, i)
				o.due = os.time() + o.time
				table.insert(c.active, o)
				s.full = true
				return true, nil
			end
		end
		return false, "Предложение устарело"
	end)
	Net.on("DeliverContract", { "number" }, 4, function(p, id)
		local s = St.get(p)
		if not s then
			return false, nil
		end
		local c = s.p.contracts
		for i, o in c.active do
			if o.id == id then
				if os.time() > o.due then
					return false, "Срок истёк"
				end
				if (s.p.storage[o.res] or 0) < o.n then
					return false, "На складе не хватает товара"
				end
				s.p.storage[o.res] -= o.n
				table.remove(c.active, i)
				St.addCash(s, o.cash)
				St.addRP(s, o.rp)
				St.addGems(s, o.gems)
				s.p.stats.contracts += 1
				M.bump(s, "contracts", 1)
				s.full = true
				Net.send(p, "reward", { title = o.client, cash = o.cash, gems = o.gems, rp = o.rp })
				return true, nil
			end
		end
		return false, "Контракт не найден"
	end)
	Net.on("RefreshContracts", {}, 1, function(p)
		local s = St.get(p)
		if not s or not s.p.owned.office then
			return false, "Постройте офис"
		end
		if not St.spend(s, "gems", 3) then
			return false, "Нужно 3 неонита"
		end
		rollOffers(s)
		return true, nil
	end)

	Net.on("Settings", { "string", "number" }, 8, function(p, k, v)
		local s = St.get(p)
		if not s or (k ~= "music" and k ~= "sfx") then
			return false, nil
		end
		s.p.settings[k] = math.clamp(v, 0, 1)
		return true, nil
	end)
	Net.on("Quality", { "string" }, 3, function(p, v)
		local s = St.get(p)
		if not s or not table.find({ "auto", "low", "high" }, v) then
			return false, nil
		end
		s.p.settings.quality = v
		return true, nil
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for _, s in St.all do
				local ok, e = pcall(M.tick :: any, s)
				if not ok then
					warn("[Progress] " .. tostring(e))
				end
			end
		end
	end)
end
return M
