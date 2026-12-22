--!strict
-- Всё, что можно построить на участке. Координаты локальные: +Z — въезд, X — вдоль лент.
export type Item = {
	id: string, name: string, desc: string, model: string?, pos: Vector3, ry: number, price: number,
	req: { string }, tech: string?, power: number, kind: string, line: string?, sector: string?, order: number,
	premium: boolean?,
}
local V = Vector3.new

export type Line = {
	id: string, name: string, z: number, joinZ: number, ext: string, proc: string, prices: { number }, power: { number },
	sector: string, req: { string }, tech: string?,
}
-- prices: добытчик, лента, станок, манипулятор, сортировщик
local lines: { Line } = {
	{ id = "iron", name = "Железная линия", z = 40, joinZ = 48, ext = "extractor_drill", proc = "smelter", prices = { 40, 75, 120, 5200, 21000 }, power = { 4, 1, 5, 6, 5 }, sector = "a", req = { "generator" } },
	{ id = "copper", name = "Медная линия", z = 22, joinZ = 40, ext = "extractor_drill", proc = "smelter", prices = { 650, 800, 1150, 9500, 34000 }, power = { 6, 2, 8, 8, 6 }, sector = "a", req = { "office" } },
	{ id = "gold", name = "Золотая линия", z = 2, joinZ = 22, ext = "extractor_drill", proc = "smelter", prices = { 15000, 13000, 24000, 68000, 125000 }, power = { 12, 3, 15, 12, 10 }, sector = "b", req = { "sector_b" }, tech = "gold" },
	{ id = "crystal", name = "Кристальная линия", z = -16, joinZ = 2, ext = "extractor_crystal", proc = "refinery", prices = { 150000, 110000, 210000, 480000, 780000 }, power = { 34, 5, 40, 26, 20 }, sector = "b", req = { "gold_proc" }, tech = "crystal" },
	{ id = "alloy", name = "Линия сплавов", z = -36, joinZ = -16, ext = "mixer", proc = "foundry", prices = { 1700000, 1100000, 2300000, 5200000, 8200000 }, power = { 90, 10, 120, 60, 45 }, sector = "c", req = { "sector_c" }, tech = "alloy" },
	{ id = "quantum", name = "Квантовая линия", z = -54, joinZ = -36, ext = "collider", proc = "assembler", prices = { 26000000, 13000000, 32000000, 75000000, 120000000 }, power = { 320, 25, 380, 160, 120 }, sector = "c", req = { "alloy_proc" }, tech = "quantum" },
}

local list: { Item } = {}
local function add(t: any)
	t.ry = t.ry or 0
	t.req = t.req or {}
	t.power = t.power or 0
	t.kind = t.kind or "building"
	t.order = #list + 1
	table.insert(list, t)
end

local EXT_X, BELT_X, PROC_X, ARM_X, SORT_X = -54, -30, -8, -30, 10
local EXT_NAME = { iron = "Железная буровая", copper = "Медная буровая", gold = "Золотая буровая", crystal = "Кристальный резонатор", alloy = "Смеситель сплавов", quantum = "Квантовый коллайдер" }
local PROC_NAME = { iron = "Плавильня железа", copper = "Плавильня меди", gold = "Аффинажная печь", crystal = "Лазерная огранка", alloy = "Литейный пресс", quantum = "Сборщик ядер" }

local function lineCore(L: Line)
	local z = L.z
	add({ id = L.id .. "_ext", name = EXT_NAME[L.id], desc = "Подаёт сырьё на ленту.", model = L.ext, pos = V(EXT_X, 0, z), price = L.prices[1], power = -L.power[1], req = L.req, tech = L.tech, kind = "extractor", line = L.id, sector = L.sector })
	add({ id = L.id .. "_belt", name = L.name .. ": конвейер", desc = "Везёт сырьё к станку и дальше на склад.", pos = V(BELT_X, 0, z), price = L.prices[2], power = -L.power[2], req = { L.id .. "_ext" }, kind = "belt", line = L.id, sector = L.sector })
	add({ id = L.id .. "_proc", name = PROC_NAME[L.id], desc = "Превращает сырьё в готовый товар.", model = L.proc, pos = V(PROC_X, 0, z), price = L.prices[3], power = -L.power[3], req = { L.id .. "_belt" }, kind = "processor", line = L.id, sector = L.sector })
end
local function lineExtra(L: Line)
	add({ id = L.id .. "_arm", name = L.name .. ": манипулятор", desc = "+50% к выпуску линии.", model = "arm", pos = V(ARM_X, 0, L.z + 5.6), price = L.prices[4], power = -L.power[4], req = { L.id .. "_proc" }, tech = "robotics", kind = "arm", line = L.id, sector = L.sector })
	add({ id = L.id .. "_sorter", name = L.name .. ": автосортировщик", desc = "+35% к цене товара линии.", model = "sorter", pos = V(SORT_X, 0, L.z), price = L.prices[5], power = -L.power[5], req = { L.id .. "_proc" }, tech = "sorting", kind = "sorter", line = L.id, sector = L.sector })
end

-- ── Сектор A: заброшенный цех ────────────────────────────────────────────────
add({ id = "generator", name = "Малый генератор", desc = "Даёт первые 20 МВт. С него начинается всё.", model = "generator_small", pos = V(40, 0, 36), price = 0, power = 20 })
lineCore(lines[1])
add({ id = "warehouse", name = "Склад ресурсов", desc = "Увеличивает вместимость с 60 до 300 единиц.", model = "warehouse", pos = V(22, 0, 57), price = 260, req = { "iron_proc" }, kind = "storage" })
add({ id = "office", name = "Офис", desc = "Открывает контракты и даёт +10% к ценам.", model = "office", pos = V(54, 0, 56), price = 420, power = -2, req = { "warehouse" } })
add({ id = "robot_1", name = "Робот-помощник", desc = "Сам продаёт товар со склада.", model = "robot", pos = V(-28, 0, 58), price = 560, req = { "office" }, kind = "robot" })
lineCore(lines[2])
add({ id = "turbine_1", name = "Вихревая турбина", desc = "+60 МВт.", model = "turbine", pos = V(56, 0, 37), price = 3400, power = 60, req = { "copper_ext" } })
add({ id = "lab_1", name = "Лаборатория", desc = "Производит очки исследований (ОИ) и открывает технологии.", model = "lab", pos = V(54, 0, 19.5), ry = -90, price = 4600, power = -8, req = { "copper_proc" }, kind = "lab" })
lineExtra(lines[1])
lineExtra(lines[2])
-- ── Сектор B ─────────────────────────────────────────────────────────────────
add({ id = "sector_b", name = "Расширение: сектор B", desc = "Расчищает завалы и открывает новую территорию.", pos = V(-4, 0, 11), price = 9000, req = { "lab_1" }, kind = "sector", sector = "a" })
lineCore(lines[3])
add({ id = "robot_2", name = "Второй робот", desc = "Ещё один робот-продавец.", model = "robot", pos = V(-36, 0, 58), price = 42000, req = { "robot_1", "gold_proc" }, tech = "robotics", kind = "robot" })
add({ id = "turbine_2", name = "Турбина Mk II", desc = "+110 МВт.", model = "turbine", pos = V(36, 0, 2), price = 56000, power = 110, req = { "sector_b" }, tech = "turbines", sector = "b" })
lineExtra(lines[3])
add({ id = "reactor", name = "Термоядерный реактор", desc = "+520 МВт. Сердце промышленной империи.", model = "reactor", pos = V(54, 0, -14), price = 420000, power = 520, req = { "crystal_ext" }, tech = "fusion", sector = "b" })
lineCore(lines[4])
lineExtra(lines[4])
-- ── Сектор C ─────────────────────────────────────────────────────────────────
add({ id = "sector_c", name = "Расширение: сектор C", desc = "Открывает территорию под сплавы и квантовые технологии.", pos = V(-4, 0, -25), price = 950000, req = { "crystal_proc" }, kind = "sector", sector = "b" })
add({ id = "lab_2", name = "Квантовая лаборатория", desc = "В 6 раз больше очков исследований.", model = "lab", pos = V(54, 0, -44), ry = -90, price = 1300000, power = -60, req = { "sector_c" }, kind = "lab", sector = "c" })
lineCore(lines[5])
add({ id = "robot_3", name = "Третий робот", desc = "Команда роботов в полном составе.", model = "robot", pos = V(-20, 0, 58), price = 3600000, req = { "robot_2", "alloy_proc" }, kind = "robot" })
lineExtra(lines[5])
-- ── Сектор D ─────────────────────────────────────────────────────────────────
add({ id = "sector_d", name = "Расширение: сектор D", desc = "Площадка под квантовый генератор и космический терминал.", pos = V(-4, 0, -63), price = 11000000, req = { "alloy_proc" }, kind = "sector", sector = "c" })
add({ id = "quantum_gen", name = "Квантовый генератор", desc = "+2600 МВт из вакуума.", model = "quantum_gen", pos = V(46, 0, -87), price = 19000000, power = 2600, req = { "sector_d" }, tech = "vacuum", sector = "d" })
lineCore(lines[6])
add({ id = "cargo", name = "Космическая грузовая станция", desc = "Корабли вывозят товар: +40% к цене автопродажи и вдвое больше её скорость.", model = "cargo_station", pos = V(-22, 0, -88), price = 58000000, power = -200, req = { "sector_d", "quantum_proc" }, tech = "logistics", sector = "d" })
lineExtra(lines[6])

local byId: { [string]: Item } = {}
for _, i in list do
	byId[i.id] = i
end
local lineById: { [string]: Line } = {}
for _, l in lines do
	lineById[l.id] = l
end

-- Границы секторов по Z: {зад, перед}
local sectors = { a = { 10, 70 }, b = { -26, 10 }, c = { -64, -26 }, d = { -110, -64 } }

return { list = list, byId = byId, lines = lines, lineById = lineById, sectors = sectors, EXT_X = EXT_X, PROC_X = PROC_X, TRUNK_X = 22, BELT_FROM = -46, BELT_Y = 3 }
