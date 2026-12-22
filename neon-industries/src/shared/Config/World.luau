--!strict
-- География мира: участки, зоны, точки телепорта. Одни и те же данные используют карта, сервер и клиент.
local V = Vector3.new
local rad = math.rad

export type Zone = { id: string, name: string, desc: string, pos: Vector3, look: Vector3, radius: number, color: Color3, hidden: boolean? }
local zones: { Zone } = {
	{ id = "hub", name = "Центральная площадь", desc = "Рейтинги, порталы и ежедневная награда", pos = V(0, 4, 52), look = V(0, 0, -1), radius = 95, color = Color3.fromRGB(55, 245, 197) },
	{ id = "industrial", name = "Промышленный район", desc = "Биржа контрактов и цеха", pos = V(0, 4, -622), look = V(0, 0, -1), radius = 80, color = Color3.fromRGB(255, 138, 48) },
	{ id = "trade", name = "Торговый центр", desc = "Продажа товара на 25% дороже и магазин", pos = V(272, 4, 0), look = V(1, 0, 0), radius = 80, color = Color3.fromRGB(255, 194, 75) },
	{ id = "research", name = "Исследовательский комплекс", desc = "Эксперименты и технологии", pos = V(-272, 4, 0), look = V(-1, 0, 0), radius = 80, color = Color3.fromRGB(90, 170, 255) },
	{ id = "space", name = "Космический порт", desc = "Совместный запуск ракеты", pos = V(0, 4, 330), look = V(0, 0, 1), radius = 100, color = Color3.fromRGB(255, 92, 122) },
	{ id = "rare", name = "Кристальный остров", desc = "Добывай редкие ресурсы вручную", pos = V(330, 4, 330), look = V(1, 0, 1), radius = 100, color = Color3.fromRGB(178, 96, 255) },
	{ id = "secret", name = "Секретная лаборатория", desc = "Доступ по фрагментам данных", pos = V(-372, 4, 330), look = V(-1, 0, 0), radius = 70, color = Color3.fromRGB(255, 70, 172), hidden = true },
}
local zoneById: { [string]: Zone } = {}
for _, z in zones do
	zoneById[z.id] = z
end

-- Шесть участков 140×180 по обе стороны проспекта. Локальная +Z смотрит на проспект.
local PLOT_W, PLOT_FRONT, PLOT_BACK = 140, 70, -110
local plots: { CFrame } = {}
for i = 0, 5 do
	local side = i % 2 == 0 and -1 or 1
	local z = -190 - (i // 2) * 156
	plots[i + 1] = CFrame.new(side * 104, 1, z) * CFrame.Angles(0, rad(side == -1 and 90 or -90), 0)
end

return {
	zones = zones, zoneById = zoneById, plots = plots,
	PLOT_W = PLOT_W, PLOT_FRONT = PLOT_FRONT, PLOT_BACK = PLOT_BACK,
	GATE_X = -14,
	CORE = V(-50, 0, 59), -- «Ядро улучшений» на участке
	GROUND_Y = 1,
	SPAWN = V(0, 5, 44),
	ROCKET = CFrame.new(0, 1, 420),
	TRADE = CFrame.new(330, 1, 0) * CFrame.Angles(0, rad(90), 0),
	RESEARCH = CFrame.new(-330, 1, 0) * CFrame.Angles(0, rad(90), 0),
	SECRET = CFrame.new(-420, 1, 330) * CFrame.Angles(0, rad(90), 0),
	RARE = V(390, 1, 390),
	-- Терминалы: вид -> место
	terminals = {
		{ id = "leaderboard", name = "Таблица лидеров", at = CFrame.new(-30, 1.2, 20) * CFrame.Angles(0, rad(124), 0) },
		{ id = "daily", name = "Ежедневная награда", at = CFrame.new(30, 1.2, 20) * CFrame.Angles(0, rad(-124), 0) },
		{ id = "visit", name = "Гостевой терминал", at = CFrame.new(-30, 1.2, -24) * CFrame.Angles(0, rad(51), 0) },
		{ id = "quests", name = "Доска заданий", at = CFrame.new(30, 1.2, -24) * CFrame.Angles(0, rad(-51), 0) },
		{ id = "contracts", name = "Биржа контрактов", at = CFrame.new(-12, 1, -640) },
		{ id = "upgrades", name = "Инженерный пост", at = CFrame.new(12, 1, -640) },
		{ id = "sell", name = "Товарная биржа (+25%)", at = CFrame.new(330, 2.6, 10) * CFrame.Angles(0, rad(-90), 0) },
		{ id = "shop", name = "Салон Neon", at = CFrame.new(330, 2.6, -10) * CFrame.Angles(0, rad(-90), 0) },
		{ id = "tech", name = "Дерево технологий", at = CFrame.new(-326, 2.6, 7) * CFrame.Angles(0, rad(90), 0) },
		{ id = "experiment", name = "Эксперимент", at = CFrame.new(-326, 2.6, -7) * CFrame.Angles(0, rad(90), 0) },
		{ id = "rocket", name = "Загрузка ракеты", at = CFrame.new(-16, 1, 372) * CFrame.Angles(0, rad(180), 0) },
		{ id = "rocket", name = "Загрузка ракеты", at = CFrame.new(16, 1, 372) * CFrame.Angles(0, rad(180), 0) },
		{ id = "secret", name = "Прототип «Нуль»", at = CFrame.new(-408, 2.8, 330) * CFrame.Angles(0, rad(90), 0) },
	},
	-- Фрагменты данных, открывающие секретную лабораторию
	fragments = { V(-46, 2, -636), V(384, 2, -46), V(438, 2, 432) },
	-- Жилы Кристального острова: ресурс и место
	nodes = {
		{ res = "crystal", pos = V(362, 1, 372) }, { res = "crystal", pos = V(408, 1, 352) }, { res = "crystal", pos = V(352, 1, 412) },
		{ res = "alloy", pos = V(430, 1, 392) }, { res = "alloy", pos = V(386, 1, 440) }, { res = "quantum", pos = V(440, 1, 446) },
		{ res = "gold", pos = V(340, 1, 384) }, { res = "gold", pos = V(384, 1, 344) },
	},
	inZone = function(id: string, p: Vector3): boolean
		local z = zoneById[id]
		local r = z.radius
		if id == "trade" then
			return (V(330, p.Y, 0) - p).Magnitude < 60
		elseif id == "research" then
			return (V(-330, p.Y, 0) - p).Magnitude < 60
		elseif id == "rare" then
			return (V(390, p.Y, 390) - p).Magnitude < 110
		elseif id == "secret" then
			return (V(-420, p.Y, 330) - p).Magnitude < 45
		elseif id == "space" then
			return (V(0, p.Y, 400) - p).Magnitude < 120
		end
		return (V(z.pos.X, p.Y, z.pos.Z) - p).Magnitude < r
	end,
}
