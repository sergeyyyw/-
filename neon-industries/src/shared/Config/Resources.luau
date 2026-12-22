--!strict
-- Ресурсы. value — базовая цена единицы, rate — базовый выпуск линии (ед/с), inputs — сырьё со склада.
export type Resource = {
	id: string, name: string, order: number, value: number, rate: number, color: Color3,
	raw: string, item: string, inputs: { [string]: number }?, noun: string,
}
local c = Color3.fromRGB
local list: { Resource } = {
	{ id = "iron", name = "Железо", noun = "железа", order = 1, value = 14, rate = 0.8, color = c(172, 182, 198), raw = "raw_ore", item = "ingot" },
	{ id = "copper", name = "Медь", noun = "меди", order = 2, value = 40, rate = 0.7, color = c(232, 124, 66), raw = "raw_ore", item = "ingot" },
	{ id = "gold", name = "Золото", noun = "золота", order = 3, value = 130, rate = 0.55, color = c(255, 198, 58), raw = "raw_ore", item = "ingot" },
	{ id = "crystal", name = "Энергокристаллы", noun = "энергокристаллов", order = 4, value = 520, rate = 0.42, color = c(178, 96, 255), raw = "raw_crystal", item = "cut_crystal" },
	{ id = "alloy", name = "Редкие сплавы", noun = "редких сплавов", order = 5, value = 2800, rate = 0.3, color = c(74, 150, 255), raw = "raw_alloy", item = "alloy", inputs = { iron = 2, copper = 2 } },
	{ id = "quantum", name = "Квантовые ядра", noun = "квантовых ядер", order = 6, value = 19000, rate = 0.16, color = c(255, 70, 172), raw = "raw_core", item = "core", inputs = { crystal = 2, alloy = 1 } },
}
local byId: { [string]: Resource } = {}
for _, r in list do
	byId[r.id] = r
end
return { list = list, byId = byId }
