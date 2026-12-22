--!strict
-- Косметика. Меняет только внешний вид. gems — цена в неонитах (валюта из заданий), pass/special — особый источник.
export type Cosmetic = { id: string, slot: string, name: string, desc: string, gems: number, vip: boolean?, special: string?, rarity: number, c: { [string]: Color3 }?, model: string?, fx: string? }
local c = Color3.fromRGB
local list: { Cosmetic } = {
	-- Скины оборудования: перекрашивают роли материалов
	{ id = "skin_std", slot = "skin", name = "Заводской", desc = "Белая керамика и оранжевые акценты", gems = 0, rarity = 1, c = {} },
	{ id = "skin_carbon", slot = "skin", name = "Карбон", desc = "Матовый чёрный с красными акцентами", gems = 60, rarity = 2, c = { hull = c(44, 47, 56), trim = c(232, 52, 62), steel = c(104, 108, 120) } },
	{ id = "skin_arctic", slot = "skin", name = "Арктика", desc = "Ледяной синий корпус", gems = 90, rarity = 2, c = { hull = c(176, 214, 236), trim = c(46, 112, 214), dark = c(34, 52, 82) } },
	{ id = "skin_toxic", slot = "skin", name = "Токсик", desc = "Кислотно-зелёный промышленный", gems = 140, rarity = 3, c = { hull = c(70, 84, 62), trim = c(176, 255, 46), dark = c(26, 34, 24) } },
	{ id = "skin_magma", slot = "skin", name = "Магма", desc = "Обсидиан и раскалённая медь", gems = 200, rarity = 3, c = { hull = c(58, 40, 42), trim = c(255, 92, 30), steel = c(178, 112, 84) } },
	{ id = "skin_gold", slot = "skin", name = "Золотой магнат", desc = "Полированное золото — только для VIP", gems = 0, vip = true, rarity = 4, c = { hull = c(244, 196, 92), trim = c(36, 32, 40), steel = c(255, 224, 150) } },
	{ id = "skin_null", slot = "skin", name = "Прототип «Нуль»", desc = "Награда секретной лаборатории", gems = 0, special = "secret", rarity = 4, c = { hull = c(28, 24, 44), trim = c(255, 70, 172), steel = c(120, 96, 190), dark = c(14, 12, 24) } },
	-- Эффекты конвейеров
	{ id = "belt_std", slot = "belt", name = "Мятный неон", desc = "Стандартная подсветка", gems = 0, rarity = 1, c = { neon = c(55, 245, 197) } },
	{ id = "belt_plasma", slot = "belt", name = "Плазма", desc = "Фиолетовая подсветка", gems = 50, rarity = 2, c = { neon = c(178, 96, 255) } },
	{ id = "belt_ember", slot = "belt", name = "Раскалённая лента", desc = "Искры из-под товара", gems = 110, rarity = 3, c = { neon = c(255, 112, 40) }, fx = "ember" },
	{ id = "belt_ice", slot = "belt", name = "Криолента", desc = "Морозная дымка", gems = 110, rarity = 3, c = { neon = c(130, 215, 255) }, fx = "frost" },
	{ id = "belt_rainbow", slot = "belt", name = "Спектр", desc = "Переливается всеми цветами", gems = 260, rarity = 4, c = { neon = c(255, 90, 160) }, fx = "rainbow" },
	-- Роботы
	{ id = "bot_std", slot = "robot", name = "Болтик", desc = "Надёжный колёсный помощник", gems = 0, rarity = 1, model = "robot" },
	{ id = "bot_drone", slot = "robot", name = "Квадро", desc = "Летающий дрон-курьер", gems = 150, rarity = 3, model = "drone" },
	{ id = "bot_sentinel", slot = "robot", name = "Страж", desc = "Сфера с гироскопом", gems = 320, rarity = 4, model = "sentinel" },
	-- Оформление базы: цвета пола, ограды и ворот
	{ id = "base_std", slot = "base", name = "Промзона", desc = "Тёмный бетон", gems = 0, rarity = 1, c = { floor = c(74, 80, 98), line = c(55, 245, 197) } },
	{ id = "base_night", slot = "base", name = "Ночной клуб", desc = "Лиловый пол, розовый контур", gems = 80, rarity = 2, c = { floor = c(48, 34, 70), line = c(255, 70, 172) } },
	{ id = "base_mars", slot = "base", name = "Марсианская база", desc = "Рыжий реголит", gems = 120, rarity = 3, c = { floor = c(122, 66, 46), line = c(255, 178, 84) } },
	{ id = "base_white", slot = "base", name = "Чистая комната", desc = "Стерильный белый пол", gems = 180, rarity = 3, c = { floor = c(196, 202, 212), line = c(90, 170, 255) } },
	{ id = "base_royal", slot = "base", name = "Чёрное золото", desc = "Оформление для VIP", gems = 0, vip = true, rarity = 4, c = { floor = c(24, 22, 28), line = c(255, 202, 84) } },
	-- Шлейф персонажа
	{ id = "trail_none", slot = "trail", name = "Без шлейфа", desc = "Минимализм", gems = 0, rarity = 1, c = {} },
	{ id = "trail_mint", slot = "trail", name = "Мятный шлейф", desc = "След из неона", gems = 40, rarity = 2, c = { neon = c(55, 245, 197) } },
	{ id = "trail_sun", slot = "trail", name = "Солнечный ветер", desc = "Тёплый золотой след", gems = 70, rarity = 2, c = { neon = c(255, 178, 60) } },
	{ id = "trail_void", slot = "trail", name = "Пустота", desc = "Розово-фиолетовый разлом", gems = 130, rarity = 3, c = { neon = c(214, 64, 255) } },
}
local byId: { [string]: Cosmetic } = {}
for _, x in list do
	byId[x.id] = x
end
return {
	list = list, byId = byId,
	slots = { { id = "skin", name = "Скины" }, { id = "belt", name = "Конвейеры" }, { id = "robot", name = "Роботы" }, { id = "base", name = "База" }, { id = "trail", name = "Шлейфы" } },
	defaults = { skin = "skin_std", belt = "belt_std", robot = "bot_std", base = "base_std", trail = "trail_none" },
	rarityName = { "Обычный", "Необычный", "Редкий", "Легендарный" },
	rarityColor = { c(150, 160, 178), c(90, 170, 255), c(178, 96, 255), c(255, 194, 75) },
}
