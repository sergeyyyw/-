--!strict
-- Глобальные события сервера. mult.* читает Economy, tint — цвет неба на клиенте.
export type Event = { id: string, name: string, desc: string, duration: number, color: Color3, value: { [string]: number }?, allValue: number?, speed: number?, power: number?, meteors: boolean?, rp: number? }
local c = Color3.fromRGB
local list: { Event } = {
	{ id = "goldrush", name = "Золотая лихорадка", desc = "Золото стоит втрое дороже", duration = 150, color = c(255, 194, 75), value = { gold = 3 } },
	{ id = "overclock", name = "Разгон сети", desc = "Все линии работают на 60% быстрее", duration = 150, color = c(55, 245, 197), speed = 1.6 },
	{ id = "boom", name = "Рыночный бум", desc = "Весь товар на 50% дороже", duration = 150, color = c(255, 92, 122), allValue = 1.5 },
	{ id = "meteor", name = "Метеоритный дождь", desc = "Собирай обломки на Центральной площади", duration = 120, color = c(178, 96, 255), meteors = true },
	{ id = "storm", name = "Ионная буря", desc = "Генераторы дают +50% энергии, лаборатории ×2 ОИ", duration = 150, color = c(90, 170, 255), power = 1.5, rp = 2 },
}
local byId: { [string]: Event } = {}
for _, e in list do
	byId[e.id] = e
end
return { list = list, byId = byId, GAP = 420 }
