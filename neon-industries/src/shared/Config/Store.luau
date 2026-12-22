--!strict
-- Монетизация. Подставьте свои ID из Creator Dashboard (Monetization → Passes / Developer Products).
-- Пока id = 0, товар виден только в Studio и покупается там в тестовом режиме, а в живой игре скрыт.
export type Pass = { key: string, id: number, name: string, desc: string, robux: number, icon: string }
export type Product = { key: string, id: number, name: string, desc: string, robux: number, icon: string, gems: number?, minutes: number?, boost: string? }
local passes: { Pass } = {
	{ key = "vip", id = 0, name = "VIP-статус", desc = "+20% к доходу, золотой скин, VIP-оформление базы, тег и офлайн-доход до 12 часов", robux = 399, icon = "star" },
	{ key = "extra_bot", id = 0, name = "Элитный робот", desc = "Ещё один робот-продавец навсегда", robux = 249, icon = "social" },
	{ key = "mega_storage", id = 0, name = "Мегасклад", desc = "Вместимость складов ×2 навсегда", robux = 199, icon = "storage" },
}
local products: { Product } = {
	{ key = "gems_s", id = 0, name = "80 неонитов", desc = "На косметику", robux = 79, icon = "gem", gems = 80 },
	{ key = "gems_m", id = 0, name = "240 неонитов", desc = "Выгоднее на 20%", robux = 199, icon = "gem", gems = 240 },
	{ key = "gems_l", id = 0, name = "700 неонитов", desc = "Выгоднее на 40%", robux = 499, icon = "gem", gems = 700 },
	{ key = "boost_income", id = 0, name = "Доход ×2", desc = "30 минут, время суммируется", robux = 99, icon = "cash", minutes = 30, boost = "income" },
	{ key = "boost_speed", id = 0, name = "Выпуск ×2", desc = "30 минут, время суммируется", robux = 99, icon = "upgrades", minutes = 30, boost = "speed" },
}
return { passes = passes, products = products }
