-- Бот проходит игру по жадной стратегии. Показывает, когда открывается каждый объект.
local M = require("./mock")
local shared = M.mount("src/shared", M.svc("ReplicatedStorage"), "Shared")
local s = M.create("ModuleScript")
s.Parent = shared
M.sources[s] = "return { E = require(script.Parent.Economy), C = require(script.Parent.Config), F = require(script.Parent.Format) }"
local L = M.runServer(s)
local E, C, F = L.E, L.C, L.F

local active = tonumber(require("@lune/process").args[1]) or 1 -- доля времени, когда игрок активно продаёт вручную
local d = { owned = {}, up = {}, tech = {}, prestige = 0 }
local cash, rp, st, t = E.START_CASH, 0, {}, 0
local log, dt, last = {}, 1, 0
local maxGap = 0
while t < 3600 * 14 do
	t += dt
	local s_ = E.compute(d)
	local _, c = E.step(st, d.owned, s_, dt)
	cash += c
	rp += s_.rp * dt
	if t % 25 == 0 and active > 0 then
		for id, n in st do
			local k = math.max(0, n - E.reserve(d.owned, id, s_.capacity))
			cash += k * s_.price[id]
			st[id] = n - k
		end
	end
	if t % 120 == 0 and d.owned.lab_1 then
		rp += 25 -- эксперименты, квесты, контракты
	end
	-- технологии
	for _, k in C.Tech.list do
		if not d.tech[k.id] and rp >= k.cost then
			local ok = true
			for _, q in k.req do
				ok = ok and d.tech[q]
			end
			if ok then
				rp -= k.cost
				d.tech[k.id] = true
				table.insert(log, ("%s  · технология %s"):format(F.time(t), k.name))
			end
		end
	end
	-- покупки: объект, иначе улучшение с окупаемостью
	local bought = false
	local best, bp
	for _, it in C.Items.list do
		if not E.locked(d.owned, d.tech, it.id) and (not best or it.price < bp) then
			best, bp = it.id, it.price
		end
	end
	if best and cash >= bp then
		cash -= bp
		d.owned[best] = true
		table.insert(log, ("%s  %-20s %-9s доход/с %-8s эфф %.2f"):format(F.time(t), best, F.cash(bp), F.cash(E.compute(d).income), E.compute(d).eff))
		maxGap = math.max(maxGap, t - last)
		last = t
		bought = true
	end
	if not bought and s_.income > 0 then
		local bu, bs
		for _, u in C.Upgrades.list do
			local l = d.up[u.id] or 0
			if l < C.Upgrades.MAX then
				local cost = C.Upgrades.cost(u.id, l)
				if cost < cash and cost < s_.income * 240 and (not bs or cost < bs) then
					bu, bs = u.id, cost
				end
			end
		end
		if bu then
			cash -= bs
			d.up[bu] = (d.up[bu] or 0) + 1
		end
	end
	local all = true
	for _, it in C.Items.list do
		all = all and d.owned[it.id]
	end
	if all then
		break
	end
end
for _, l in log do
	print(l)
end
local ups = {}
for k, v in d.up do
	table.insert(ups, k .. "=" .. v)
end
print("итог", F.time(t), "макс. пауза между покупками", F.time(maxGap), table.concat(ups, " "), "деньги", F.cash(cash), "ОИ", F.num(rp))
print("всё построено:", t < 3600 * 14)
