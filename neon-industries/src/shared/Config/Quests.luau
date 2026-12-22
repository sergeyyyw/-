--!strict
-- Ежедневные задания: три на день, одинаковы для всех (сид — номер суток UTC).
export type Quest = { id: string, stat: string, text: string, goals: { number }, gems: number, rp: number, need: string? }
local pool: { Quest } = {
	{ id = "produce", stat = "produced", text = "Произвести %s ед. товара", goals = { 150, 500, 1500 }, gems = 12, rp = 40 },
	{ id = "sell", stat = "sold", text = "Продать %s ед. товара", goals = { 120, 450, 1300 }, gems = 12, rp = 40 },
	{ id = "upgrade", stat = "upgrades", text = "Купить улучшений: %s", goals = { 3, 5, 6 }, gems = 14, rp = 60 },
	{ id = "build", stat = "built", text = "Построить объектов: %s", goals = { 3, 3, 2 }, gems = 14, rp = 60 },
	{ id = "mine", stat = "mined", text = "Добыть жил на Кристальном острове: %s", goals = { 5, 8, 12 }, gems = 16, rp = 80 },
	{ id = "visit", stat = "visits", text = "Побывать в районах мира и на чужих фабриках: %s", goals = { 3, 4, 5 }, gems = 10, rp = 30 },
	{ id = "rocket", stat = "rocket", text = "Загрузить в ракету %s ед. груза", goals = { 60, 200, 600 }, gems = 16, rp = 80 },
	{ id = "contract", stat = "contracts", text = "Выполнить контрактов: %s", goals = { 1, 2, 3 }, gems = 16, rp = 80, need = "office" },
	{ id = "trade", stat = "tradeSold", text = "Продать на бирже %s ед. товара", goals = { 80, 250, 700 }, gems = 14, rp = 50 },
}
local streak = { { gems = 10, rp = 20 }, { gems = 15, rp = 40 }, { gems = 20, rp = 80 }, { gems = 25, rp = 120 }, { gems = 30, rp = 200 }, { gems = 40, rp = 300 }, { gems = 80, rp = 500 } }
return {
	pool = pool, streak = streak,
	day = function(now: number): number
		return now // 86400
	end,
	pick = function(day: number): { number }
		local r = Random.new(day * 7919 + 13)
		local idx, out = {}, {}
		for i = 1, #pool do
			idx[i] = i
		end
		for i = 1, 3 do
			out[i] = table.remove(idx, r:NextInteger(1, #idx)) :: number
		end
		return out
	end,
}
