--!strict
-- Дерево технологий. Покупаются за очки исследований; x/y — позиция в интерфейсе.
export type Tech = { id: string, name: string, desc: string, cost: number, req: { string }, x: number, y: number, icon: string }
local list: { Tech } = {
	{ id = "robotics", name = "Робототехника", desc = "Манипуляторы и второй робот", cost = 40, req = {}, x = 0, y = 1, icon = "build" },
	{ id = "gold", name = "Аффинаж", desc = "Золотая линия", cost = 60, req = {}, x = 0, y = 2, icon = "cash" },
	{ id = "turbines", name = "Турбины Mk II", desc = "Вторая турбина", cost = 140, req = { "gold" }, x = 1, y = 3, icon = "energy" },
	{ id = "sorting", name = "Машинное зрение", desc = "Автосортировщики", cost = 220, req = { "robotics" }, x = 1, y = 0, icon = "research" },
	{ id = "analytics", name = "Анализ рынка", desc = "+15% к цене всего товара", cost = 320, req = { "robotics" }, x = 1, y = 1, icon = "contract" },
	{ id = "crystal", name = "Кристаллография", desc = "Кристальная линия", cost = 420, req = { "gold" }, x = 1, y = 2, icon = "gem" },
	{ id = "fusion", name = "Термоядерный синтез", desc = "Реактор на 520 МВт", cost = 700, req = { "turbines", "crystal" }, x = 2, y = 3, icon = "energy" },
	{ id = "hyperbelt", name = "Магнитные ленты", desc = "+50% к пропускной способности лент", cost = 900, req = { "sorting" }, x = 2, y = 0, icon = "upgrades" },
	{ id = "warehouse", name = "Сжатие материи", desc = "Вместимость складов ×2", cost = 1100, req = { "analytics" }, x = 2, y = 1, icon = "storage" },
	{ id = "alloy", name = "Металлургия сплавов", desc = "Линия редких сплавов", cost = 1800, req = { "crystal" }, x = 2, y = 2, icon = "gem" },
	{ id = "ai", name = "Нейросеть цеха", desc = "Скорость автопродажи ×2", cost = 5200, req = { "hyperbelt", "warehouse" }, x = 3, y = 0, icon = "social" },
	{ id = "vacuum", name = "Энергия вакуума", desc = "Квантовый генератор", cost = 7500, req = { "fusion", "alloy" }, x = 3, y = 3, icon = "energy" },
	{ id = "quantum", name = "Квантовая физика", desc = "Линия квантовых ядер", cost = 10500, req = { "alloy" }, x = 3, y = 2, icon = "research" },
	{ id = "logistics", name = "Орбитальная логистика", desc = "Космическая грузовая станция", cost = 16000, req = { "ai", "quantum" }, x = 4, y = 1, icon = "teleport" },
	{ id = "singularity", name = "Сингулярность", desc = "+50% к выпуску всех линий", cost = 42000, req = { "logistics", "vacuum" }, x = 5, y = 2, icon = "star" },
}
local byId: { [string]: Tech } = {}
for _, t in list do
	byId[t.id] = t
end
return { list = list, byId = byId }
