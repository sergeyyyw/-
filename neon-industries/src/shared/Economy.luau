--!strict
-- Чистая экономика: вся математика фабрики в одном месте. Сервер считает по ней доход, клиент — показывает.
local Config = require(script.Parent.Config)
local Items, Resources, Upgrades = Config.Items, Config.Resources, Config.Upgrades

export type Boosts = { speed: number?, income: number? }
export type Input = {
	owned: { [string]: boolean }, up: { [string]: number }, tech: { [string]: boolean }, prestige: number,
	passes: { [string]: boolean }?, boost: Boosts?, event: string?, globalTier: number?, likesBonus: number?,
}
export type LineStat = { id: string, rate: number, travel: number, value: number, built: boolean, bottleneck: string }
export type Stats = {
	supply: number, demand: number, eff: number, capacity: number, autosell: number, autosellMult: number, rp: number,
	valueMult: number, robots: number, lines: { [string]: LineStat }, income: number, price: { [string]: number },
}

local E = {}
E.START_CASH = 250
E.PRESTIGE_COST = 250e6

function E.level(x: Input, id: string): number
	return x.up[id] or 0
end

function E.compute(x: Input): Stats
	local own, tech = x.owned, x.tech
	local passes: { [string]: boolean } = x.passes or {}
	local ev = x.event and Config.Events.byId[x.event] or nil
	local function lvl(id: string): number
		return (x.up[id] or 0) * Upgrades.byId[id].per
	end

	local supply, demand = 0, 0
	for id in own do
		local it = Items.byId[id]
		if it then
			if it.power > 0 then
				supply += it.power
			else
				demand -= it.power
			end
		end
	end
	supply *= ev and ev.power or 1
	demand *= 1 - lvl("energy")
	local eff = demand <= 0 and (supply > 0 and 1 or 0) or math.clamp(supply / demand, 0, 1)

	local valueMult = (1 + lvl("value")) * (own.office and 1.1 or 1) * (tech.analytics and 1.15 or 1) * (1 + 0.5 * x.prestige)
	valueMult *= (passes.vip and 1.2 or 1) * (x.boost and x.boost.income or 1) * (ev and ev.allValue or 1)
	valueMult *= 1 + 0.02 * (x.globalTier or 0) + (x.likesBonus or 0)

	local speed = (1 + lvl("production")) * (tech.singularity and 1.5 or 1) * (x.boost and x.boost.speed or 1) * (ev and ev.speed or 1)
	local belt = (1 + lvl("conveyor")) * (tech.hyperbelt and 1.5 or 1)

	local robots = (own.robot_1 and 1 or 0) + (own.robot_2 and 1 or 0) + (own.robot_3 and 1 or 0)
	if passes.extra_bot and robots > 0 then
		robots += 1
	end
	local autosell = robots * 0.5 * (1 + lvl("automation")) * (1 + lvl("robots")) * (tech.ai and 2 or 1) * (own.cargo and 2 or 1)

	local capacity = (own.warehouse and 300 or 60) * (1 + lvl("storage")) * (tech.warehouse and 2 or 1) * (passes.mega_storage and 2 or 1)

	local rp = ((own.lab_1 and 0.35 or 0) + (own.lab_2 and 2.1 or 0)) * math.max(eff, 0.25) * (ev and ev.rp or 1)

	local lines: { [string]: LineStat }, price = {}, {}
	local income = 0
	for _, r in Resources.list do
		local id = r.id
		local v = r.value * valueMult * (own[id .. "_sorter"] and 1.35 or 1) * (ev and ev.value and ev.value[id] or 1)
		price[id] = v
		local built = own[id .. "_ext"] and own[id .. "_belt"] and own[id .. "_proc"] or false
		local make = r.rate * speed * (own[id .. "_arm"] and 1.5 or 1)
		-- Пропускная способность ленты: запас 60% на старте, дальше её надо прокачивать вместе с производством
		local cap = r.rate * 1.6 * belt
		local rate = math.min(make, cap) * math.max(eff, 0.1)
		lines[id] = {
			id = id, built = built, value = v, rate = built and rate or 0, travel = 9 * (1 + lvl("conveyor")) * (tech.hyperbelt and 1.25 or 1),
			bottleneck = eff < 0.999 and "energy" or make > cap and "conveyor" or "production",
		}
		if built then
			income += rate * v
		end
	end
	return {
		supply = supply, demand = demand, eff = eff, capacity = math.floor(capacity), autosell = autosell, autosellMult = own.cargo and 1.4 or 1,
		rp = rp, valueMult = valueMult, robots = robots, lines = lines, income = income, price = price,
	}
end

-- Сколько единиц ресурса держать в резерве: он нужен действующей линии как сырьё
function E.reserve(owned: { [string]: boolean }, res: string, capacity: number): number
	for _, r in Resources.list do
		if r.inputs and r.inputs[res] and owned[r.id .. "_proc"] then
			return math.floor(capacity * 0.12)
		end
	end
	return 0
end

-- Полный резерв склада: сырьё для линий + товар под принятые контракты + ресурсы с отметкой «Копить»
function E.reserves(owned: { [string]: boolean }, capacity: number, active: { any }?, keep: { [string]: boolean }?): { [string]: number }
	local o: { [string]: number } = {}
	for _, r in Resources.list do
		o[r.id] = keep and keep[r.id] and math.huge or E.reserve(owned, r.id, capacity)
	end
	local list: { any } = active or {}
	for _, c in list do
		o[c.res] = (o[c.res] or 0) + c.n
	end
	return o
end

-- Один шаг производства. Меняет storage, возвращает выпуск, выручку автопродажи и причины простоя.
function E.step(storage: { [string]: number }, owned: { [string]: boolean }, s: Stats, dt: number, hold: { [string]: number }?): ({ [string]: number }, number, number, { [string]: string })
	local made: { [string]: number }, stall: { [string]: string } = {}, {}
	local total = 0
	for _, v in storage do
		total += v
	end
	for _, r in Resources.list do
		local L = s.lines[r.id]
		if L.built then
			local n = L.rate * dt
			if total >= s.capacity - 1e-6 then
				n = 0
				stall[r.id] = "full"
			else
				n = math.min(n, s.capacity - total)
			end
			if r.inputs and n > 0 then
				for need, k in r.inputs do
					n = math.min(n, (storage[need] or 0) / k)
				end
				if n < L.rate * dt * 0.05 then
					stall[r.id] = "input"
				end
				for need, k in r.inputs do
					storage[need] = math.max(0, (storage[need] or 0) - n * k)
					total -= n * k
				end
			end
			if n > 0 then
				storage[r.id] = (storage[r.id] or 0) + n
				total += n
				made[r.id] = n
			end
			if s.eff <= 0 then
				stall[r.id] = "power"
			end
		end
	end
	-- Роботы продают самое дорогое в первую очередь
	local left, cash, sold = s.autosell * dt, 0, 0
	for i = #Resources.list, 1, -1 do
		local id = Resources.list[i].id
		local free = (storage[id] or 0) - (hold and hold[id] or E.reserve(owned, id, s.capacity))
		if left > 0 and free > 0 then
			local n = math.min(left, free)
			storage[id] -= n
			left -= n
			sold += n
			cash += n * s.price[id] * s.autosellMult
		end
	end
	return made, cash, sold, stall
end

-- Причина, по которой предмет пока нельзя купить (nil — можно)
function E.locked(owned: { [string]: boolean }, tech: { [string]: boolean }, id: string): (string?, string?)
	local it = Items.byId[id]
	if not it or owned[id] then
		return "owned", nil
	end
	for _, r in it.req do
		if not owned[r] then
			return "req", r
		end
	end
	if it.tech and not tech[it.tech] then
		return "tech", it.tech
	end
	return nil, nil
end

-- Рейтинг фабрики 0–100 и звёзды 0–5
function E.rating(owned: { [string]: boolean }, up: { [string]: number }, prestige: number, likes: number): (number, number)
	local n, u = 0, 0
	for id in owned do
		if Items.byId[id] then
			n += 1
		end
	end
	for _, l in up do
		u += l
	end
	local score = 60 * n / #Items.list + 25 * u / (#Upgrades.list * Upgrades.MAX) + math.min(10, 2.5 * math.log10(1 + likes) * 2) + math.min(5, prestige)
	return math.floor(score * 10 + 0.5) / 10, math.clamp(math.floor(score / 18 + 0.35), 0, 5)
end

return E
