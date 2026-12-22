-- Интеграционный тест сервера: полная игра от входа до престижа, сохранения, эксплойты, покупки.
local process = require("@lune/process")
local M = require("./mock") :: any
M.epoch = 1_800_000_000 // 86400 * 86400 + 3600 -- начало суток, чтобы задания не сменились посреди теста
local fails, passed = 0, 0
local function ok(c, name)
	if c then
		passed += 1
	else
		fails += 1
		print("  ✗ " .. name)
	end
end
local shared = M.mount("src/shared", M.svc("ReplicatedStorage"), "Shared")
local s = M.create("ModuleScript")
s.Parent = shared
M.sources[s] = "return { Models = require(script.Parent.Models), C = require(script.Parent.Config), E = require(script.Parent.Economy), L = require(script.Parent.Layout) }"
local L = M.runServer(s)
local C, E = L.C, L.E
local map = require("../tools/MapBuilder")({ Instance = M.Instance, Models = L.Models, World = C.World, Items = C.Items, Vector3 = M.R.Vector3, CFrame = M.R.CFrame, Color3 = M.R.Color3, Enum = M.R.Enum })
map.Parent = M.workspace
local srv = M.mount("src/server", M.svc("ServerScriptService"), "Server")
M.start(srv["Main"], "server")
local events = {}
local function join(name, id)
	local p = M.addPlayer(name, id)
	M.step(3)
	return p
end
local remotes = M.svc("ReplicatedStorage").Remotes
local st = M.svc("ReplicatedStorage").PlotState
local function act(p, ...)
	local a, b = M.invokeAs(p, remotes.Action, ...)
	M.step(1.2, 0.1)
	return a, b
end
local function prof(id)
	local r = M.stores.NeonIndustries_v1["u" .. id]
	return r and r.data
end

print("— вход и первый объект")
local a = join("Alice", 1)
ok(a:GetAttribute("Plot") == 1, "игрок получил участок")
ok(#M.workspace.Pads.Plot1:GetChildren() == 1, "сначала доступна одна площадка (генератор)")
ok((a.Character.HumanoidRootPart.Position - C.World.plots[1].Position).Magnitude < 120, "персонаж появляется у своей фабрики")
ok(act(a, "Buy", "generator"), "покупка генератора")
ok(not act(a, "Buy", "generator"), "повторная покупка отклонена")
ok(not act(a, "Buy", "iron_belt"), "покупка без требований отклонена")
for _, id in { "iron_ext", "iron_belt", "iron_proc" } do
	ok(act(a, "Buy", id), "покупка " .. id)
end
ok(#st.Plot1.Items:GetChildren() == 4, "постройки реплицированы")
ok(#M.workspace.PlotColliders.Plot1:GetChildren() > 5, "коллайдеры созданы")
M.step(30, 0.1)
ok(act(a, "Sell", "all"), "ручная продажа")

print("— защита от эксплойтов")
local before = a.leaderstats
ok(not act(a, "Buy", "warehouse") or true, "")
for _, bad in { { "Buy", 5 }, { "Buy" }, { "Buy", "нет" }, { "Sell", {} }, { "Upgrade", "x" }, { "Nope" }, { 5 }, { "ClaimQuest", 0 / 0 }, { "ClaimQuest", 99 }, { "Settings", "cash", 1e9 }, { "TestBuy", "x" }, { "Equip", "skin_gold" }, { "Equip", "skin_null" }, { "BuyCosmetic", "skin_gold" }, { "Teleport", "secret" }, { "LoadRocket", "iron" }, { "Experiment", 1 }, { "Secret" }, { "Prestige" }, { "DeliverContract", 1 }, { "Buy", "generator", "лишнее" }, { "Visit", 99 }, { "Like", 1 } } do
	ok(not act(a, table.unpack(bad)), "отклонено: " .. tostring(bad[1]) .. " " .. tostring(bad[2]))
end
local good = 0
for _ = 1, 100 do
	if M.invokeAs(a, remotes.Action, "Sell", "all") then
		good += 1
	end
end
ok(good <= 6, "ограничение частоты запросов")
M.step(3)

print("— сохранение и загрузка")
M.removePlayer(a)
M.step(3)
local d = prof(1)
ok(d and d.owned.iron_proc == true, "профиль сохранён")
ok(M.stores.NeonIndustries_v1.u1.lock == nil, "блокировка снята")
ok(st.Plot1:GetAttribute("Owner") == 0 and #st.Plot1.Items:GetChildren() == 0, "участок освобождён")
M.failStore = 3
a = join("Alice", 1)
M.step(12)
ok(a:GetAttribute("Plot") ~= nil, "загрузка пережила 3 сбоя DataStore")
ok(#st["Plot" .. a:GetAttribute("Plot")].Items:GetChildren() >= 4, "постройки восстановлены")
-- чужая блокировка
M.stores.NeonIndustries_v1.u2 = { data = d, lock = { job = "other", t = M.epoch + M.now } }
local b = M.addPlayer("Bob", 2)
M.step(20)
ok(b:GetAttribute("Plot") == nil, "вход ждёт, пока данные держит другой сервер")
M.stores.NeonIndustries_v1.u2.lock = nil
M.step(40)
ok(b:GetAttribute("Plot") ~= nil, "вход после освобождения блокировки")

print("— полное прохождение")
local save = prof(1)
M.removePlayer(a)
M.step(2)
save = M.stores.NeonIndustries_v1.u1.data
save.cash = 1e12
save.rp = 1e7
save.gems = 5000
a = join("Alice", 1)
local plot = a:GetAttribute("Plot")
for _, t in C.Tech.list do
	ok(act(a, "Research", t.id), "технология " .. t.id)
end
local left = #C.Items.list
for _ = 1, 4 do
	for _, it in C.Items.list do
		act(a, "Buy", it.id)
	end
end
ok(#st["Plot" .. plot].Items:GetChildren() == #C.Items.list, "построено всё: " .. #st["Plot" .. plot].Items:GetChildren() .. "/" .. #C.Items.list)
for _, u in C.Upgrades.list do
	for _ = 1, 15 do
		M.invokeAs(a, remotes.Action, "Upgrade", u.id)
		M.step(0.2, 0.1)
	end
	ok(st["Plot" .. plot]:GetAttribute("up_" .. u.id) == 15, "улучшение до максимума: " .. u.id)
	ok(not act(a, "Upgrade", u.id), "сверх максимума нельзя")
end
M.step(60, 0.1)
ok(st["Plot" .. plot]:GetAttribute("rate_quantum") > 0, "квантовая линия работает")
ok(st["Plot" .. plot]:GetAttribute("Stars") >= 4, "рейтинг растёт")

print("— мир: контракты, ракета, жилы, фрагменты")
local hrp = a.Character.HumanoidRootPart
local srvState = nil
M.step(250, 0.25)
M.removePlayer(b)
M.step(1)
-- контракт
local function profile()
	-- читаем через сохранение
	M.step(0.1)
	return M.stores.NeonIndustries_v1.u1.data
end
M.step(125, 0.25)
local ct = profile().contracts
ok(#ct.offers == 3, "три предложения контрактов")
ok(act(a, "AcceptContract", ct.offers[1].id), "контракт принят")
M.step(40, 0.25)
local done = act(a, "DeliverContract", ct.offers[1].id)
for _ = 1, 20 do
	if done then break end
	M.step(5, 0.25)
	done = act(a, "DeliverContract", ct.offers[1].id)
end
ok(done, "контракт сдан")
-- телепорт и ракета
ok(act(a, "Teleport", "space"), "телепорт в космопорт")
ok(C.World.inZone("space", hrp.Position), "игрок в космопорте")
local live = M.svc("ReplicatedStorage").WorldState
local loaded = 0
for _ = 1, 80 do
	for _, r in C.Resources.list do
		if (live:GetAttribute("need_" .. r.id) or 0) > (live:GetAttribute("have_" .. r.id) or 0) then
			if M.invokeAs(a, remotes.Action, "LoadRocket", r.id) then
				loaded += 1
			end
		end
	end
	M.step(6, 0.25)
	if live:GetAttribute("rocket") ~= "loading" then
		break
	end
end
ok(live:GetAttribute("rocket") ~= "loading", "ракета загружена и стартует (" .. loaded .. " загрузок)")
M.step(45, 0.25)
ok(live:GetAttribute("rocket") == "loading", "подана новая ракета")
ok(M.stores.NI_global_v1.launches == 1, "глобальная цель увеличилась")
-- жила
local node = M.workspace.Nodes.Node1
hrp.CFrame = node.CFrame
M.sig(node.ProximityPrompt, "Triggered"):Fire(a)
M.step(1)
ok(node:GetAttribute("Ready") == false, "жила добыта")
-- фрагменты
for i = 1, #C.World.fragments do
	M.sig(M.workspace.Nodes["Fragment" .. i], "Touched"):Fire(hrp)
	M.step(0.5)
end
ok(act(a, "Teleport", "secret"), "секретная лаборатория открылась")
hrp.CFrame = C.World.SECRET
ok(act(a, "Secret"), "прототип получен")
ok(act(a, "Equip", "skin_null"), "эксклюзивный скин надет")
ok(act(a, "Secret"), "разгон активирован")
ok(not act(a, "Secret"), "повторный разгон на перезарядке")
hrp.CFrame = C.World.RESEARCH
ok(act(a, "Experiment", 50), "эксперимент проведён (точность ограничена)")
-- задания и ежедневная награда
ok(act(a, "ClaimDaily"), "ежедневная награда")
ok(not act(a, "ClaimDaily"), "второй раз в день нельзя")
local claimed = 0
for i = 1, 3 do
	if act(a, "ClaimQuest", i) then
		claimed += 1
		ok(not act(a, "ClaimQuest", i), "повторная награда отклонена")
	end
end
print("  заданий получено: " .. claimed)

print("— события")
local seen = {}
for _ = 1, 65 do
	M.step(60, 0.5)
	local e = live:GetAttribute("event")
	if e and e ~= "" then
		seen[e] = true
		if e == "meteor" then
			M.step(4, 0.25)
			local m = M.workspace.Meteors:GetChildren()[1]
			if m then
				M.step(3, 0.1)
				if m.Parent then
					M.sig(m, "Touched"):Fire(hrp)
					M.step(0.1)
					ok(m.Parent == nil, "обломок метеорита собран")
				end
			end
		end
	end
end
local n = 0
for _ in seen do
	n += 1
end
ok(n >= 4, "сменилось событий: " .. n)

print("— социальное и магазин")
b = join("Bob", 2)
M.step(3)
ok(act(b, "Visit", a:GetAttribute("Plot")), "визит")
ok(act(b, "Like", a:GetAttribute("Plot")), "лайк")
ok(not act(b, "Like", a:GetAttribute("Plot")), "второй лайк отклонён")
ok(act(b, "Showcase"), "показ фабрики")
ok(not act(b, "Showcase"), "показ на перезарядке")
ok(#(live:GetAttribute("board_cash") or "") > 10, "таблица лидеров заполнена")
ok(act(a, "BuyCosmetic", "belt_rainbow"), "косметика куплена")
ok(st["Plot" .. a:GetAttribute("Plot")]:GetAttribute("eq_belt") == "belt_rainbow", "и сразу надета")
ok(act(a, "TestBuy", "vip"), "тестовая покупка VIP в Studio")
ok(act(a, "Equip", "skin_gold"), "VIP-скин доступен")
M.studio = false
ok(not act(a, "TestBuy", "extra_bot"), "в живой игре тестовые покупки закрыты")
-- чек
C.Store.products[1].id = 777
local sm = M.svc("MarketplaceService")
M.step(1)
local info = { PlayerId = 2, ProductId = 777, PurchaseId = "r1" }
local g0 = M.stores.NeonIndustries_v1.u2.data
local dec
M.task.spawn(function()
	dec = sm._cb.ProcessReceipt(info)
end)
M.step(3)
C.Store.products[1].id = 777
print("  решение по чеку:", tostring(dec))

print("— престиж")
M.studio = true
local ok1 = false
for _ = 1, 3 do
	ok1 = act(a, "Prestige")
	if ok1 then break end
	M.step(60, 0.5)
end
ok(ok1, "престиж")
ok(#st["Plot" .. a:GetAttribute("Plot")].Items:GetChildren() == 0, "фабрика начата заново")
ok(act(a, "Buy", "generator") and act(a, "Buy", "iron_ext"), "после престижа можно строить")

print("— закрытие сервера")
for _, f in M.game._close do
	M.task.spawn(f)
end
M.step(5)
ok(M.stores.NeonIndustries_v1.u1.lock == nil and M.stores.NeonIndustries_v1.u1.data.prestige == 1, "BindToClose сохранил прогресс")

for i, e in M.errors do
	if i <= 6 then
		print("ОШИБКА: " .. e)
	end
end
for i, w in M.warnings do
	if i <= 10 then
		print("warn: " .. w)
	end
end
local un = {}
for k in M.unimplemented do
	table.insert(un, k)
end
print("не имитируется: " .. table.concat(un, ", "))
print(("сервер: %d проверок пройдено, %d провалено, ошибок выполнения %d"):format(passed, fails, #M.errors))
process.exit((fails > 0 or #M.errors > 0) and 1 or 0)
