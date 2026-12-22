--!strict
-- Семь веток улучшений по 15 уровней. Уровень виден на шкалах «Ядра улучшений» и на самих объектах.
export type Upgrade = { id: string, name: string, desc: string, icon: string, base: number, growth: number, per: number, color: Color3, unit: string }
local c = Color3.fromRGB
local list: { Upgrade } = {
	{ id = "conveyor", name = "Скорость конвейеров", desc = "Лента пропускает больше товара", icon = "build", base = 90, growth = 2.55, per = 0.16, color = c(55, 245, 197), unit = "%" },
	{ id = "production", name = "Скорость производства", desc = "Добытчики и станки работают быстрее", icon = "upgrades", base = 130, growth = 2.6, per = 0.14, color = c(255, 138, 48), unit = "%" },
	{ id = "storage", name = "Вместимость складов", desc = "Больше места под товар", icon = "storage", base = 110, growth = 2.35, per = 0.45, color = c(90, 170, 255), unit = "%" },
	{ id = "energy", name = "Энергоэффективность", desc = "Оборудование потребляет меньше", icon = "energy", base = 320, growth = 2.5, per = 0.035, color = c(255, 214, 64), unit = "-%" },
	{ id = "value", name = "Стоимость товара", desc = "Каждая единица продаётся дороже", icon = "cash", base = 210, growth = 2.75, per = 0.13, color = c(255, 92, 122), unit = "%" },
	{ id = "automation", name = "Автоматизация", desc = "Роботы забирают больше товара за раз", icon = "contract", base = 480, growth = 2.6, per = 0.4, color = c(178, 96, 255), unit = "%" },
	{ id = "robots", name = "Скорость роботов", desc = "Роботы двигаются и продают быстрее", icon = "teleport", base = 390, growth = 2.5, per = 0.25, color = c(120, 230, 90), unit = "%" },
}
local byId: { [string]: Upgrade } = {}
for _, u in list do
	byId[u.id] = u
end
local MAX = 15
return {
	list = list, byId = byId, MAX = MAX,
	cost = function(id: string, level: number): number
		local u = byId[id]
		return math.floor(u.base * u.growth ^ level)
	end,
	-- Цвет ступени: 1–5, 6–10, 11–15
	tier = function(level: number): number
		return level >= 11 and 3 or level >= 6 and 2 or level >= 1 and 1 or 0
	end,
}
