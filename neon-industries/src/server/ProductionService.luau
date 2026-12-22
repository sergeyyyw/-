--!strict
-- Такт производства раз в секунду: сырьё -> товар -> склад -> автопродажа. Клиент видит только результат.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)
local Net = require(script.Parent.Net)
local St = require(script.Parent.State)
local Plots = require(script.Parent.PlotService)

local M = {}
M.onSold = {} :: { (St.S, number, boolean) -> () }
M.onMade = {} :: { (St.S, number) -> () }
M.TRADE_BONUS = 1.25

function M.hold(s: St.S): { [string]: number }
	return Economy.reserves(s.p.owned, s.stats.capacity, s.p.contracts.active, s.p.settings.keep)
end
-- Продажа вручную. На бирже (зона trade) — дороже.
function M.sell(s: St.S, res: string, atTrade: boolean): (boolean, string?)
	local total, units = 0, 0
	local hold = M.hold(s)
	for _, r in Config.Resources.list do
		if res == "all" or res == r.id then
			local have = s.p.storage[r.id] or 0
			local keep = res == "all" and hold[r.id] or 0
			local n = math.floor(math.max(0, have - keep))
			if n > 0 then
				s.p.storage[r.id] = have - n
				units += n
				total += n * s.stats.price[r.id]
			end
		end
	end
	if units == 0 then
		return false, "Продавать пока нечего"
	end
	total *= atTrade and M.TRADE_BONUS or 1
	St.addCash(s, total)
	s.p.stats.sold += units
	for _, f in M.onSold do
		f(s, units, atTrade)
	end
	Net.send(s.player, "sold", { cash = total, units = units, trade = atTrade })
	return true, nil
end

function M.tick(s: St.S, dt: number)
	local made, cash, sold, stall = Economy.step(s.p.storage, s.p.owned, s.stats, dt, M.hold(s))
	local n = 0
	for _, k in made do
		n += k
	end
	if n > 0 then
		s.p.stats.produced += n
		s.tick = true
		for _, f in M.onMade do
			f(s, n)
		end
	end
	if cash > 0 then
		St.addCash(s, cash)
		s.p.stats.sold += sold
		for _, f in M.onSold do
			f(s, sold, false)
		end
	end
	if s.stats.rp > 0 then
		St.addRP(s, s.stats.rp * dt)
	end
	s.p.stats.playtime += dt
	local pl = Plots.plots[s.plot]
	if pl then
		local fill = math.floor(St.stored(s) / s.stats.capacity * 50 + 0.5) / 50
		pl.state:SetAttribute("Fill", fill)
		for id, L in s.stats.lines do
			if L.built then
				pl.state:SetAttribute("stall_" .. id, stall[id] or "")
			end
		end
	end
	-- окончание бустов
	for _, k in { "income", "speed" } do
		local left = s.p.boosts[k] - os.time()
		if s.p.boosts[k] > 0 and left <= 0 then
			s.p.boosts[k] = 0
			St.recompute(s)
			Net.toast(s.player, "Ускорение закончилось", "info")
		end
	end
end

-- Доход за время отсутствия: роботы продолжают работать вполсилы
function M.offline(s: St.S): (number, number)
	local seen = s.p.seen
	if seen <= 0 or s.stats.robots == 0 then
		return 0, 0
	end
	local cap = s.passes.vip and 12 * 3600 or 6 * 3600
	local away = math.clamp(os.time() - seen, 0, cap)
	if away < 120 then
		return 0, away
	end
	-- Продажи ограничены и выпуском, и скоростью роботов
	local units, value = 0, 0
	for i = #Config.Resources.list, 1, -1 do
		local id = Config.Resources.list[i].id
		local n = math.min(s.stats.lines[id].rate, s.stats.autosell - units)
		if n > 0 then
			units += n
			value += n * s.stats.price[id] * s.stats.autosellMult
		end
	end
	return math.floor(value * away * 0.5), away
end

function M.start()
	Net.on("Sell", { "string" }, 5, function(p, res)
		local s = St.get(p)
		if not s or (res ~= "all" and not Config.Resources.byId[res]) then
			return false, "Неизвестный ресурс"
		end
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local ok, why = M.sell(s, res, hrp ~= nil and Config.World.inZone("trade", hrp.Position))
		return ok, why
	end)
	-- «Копить»: ресурс не уходит в автопродажу и в кнопку «Продать всё»
	Net.on("Keep", { "string" }, 5, function(p, res)
		local s = St.get(p)
		if not s or not Config.Resources.byId[res] then
			return false, "Неизвестный ресурс"
		end
		local k = s.p.settings.keep
		k[res] = if k[res] then nil else true
		s.full = true
		return true, nil
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			local dt = math.min(now - last, 5)
			last = now
			for _, s in St.all do
				local ok, err = pcall(M.tick :: any, s, dt)
				if not ok then
					warn("[Production] " .. s.player.Name .. ": " .. tostring(err))
				end
			end
		end
	end)
end
return M
