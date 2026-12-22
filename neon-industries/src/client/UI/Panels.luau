--!nonstrict
-- Содержимое всех окон.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Client = require(script.Parent.Parent.Client)
local Sfx = require(script.Parent.Parent.Sfx)
local WorldR = require(script.Parent.Parent.WorldRenderer)
local K = require(script.Parent.Kit)
local W = require(script.Parent.Window)
local Config, Economy = Client.Config, Client.Economy
local P = {}
local C, R, L = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right, UDim2.fromOffset
local cash, num = Format.cash, Format.num

local function live(): any
	return ReplicatedStorage:FindFirstChild("WorldState")
end
-- Перерисовка окна не чаще, чем реально изменилось содержимое
local function keyed(draw: () -> (), key: () -> string): () -> ()
	local last = ""
	return function()
		local k = key()
		if k ~= last then
			last = k
			draw()
		end
	end
end

-- ── СТРОЙКА ──────────────────────────────────────────────────────────────────
local function build()
	local w = W.make("build", "Стройка", "Покупайте здесь или прямо на участке, встав на светящуюся площадку", "build", Vector2.new(900, 560))
	local sc = K.scroll({ Size = UDim2.fromScale(1, 1), Parent = w.body })
	K.grid(sc, L(276, 168), 10)
	local cards: { { it: any, btn: K.Button } } = {}
	local function draw()
		K.clear(sc)
		cards = {}
		local s = Client.state
		local open, wait_ = {}, {}
		for _, it in Config.Items.list do
			local why, what = Economy.locked(s.owned, s.tech, it.id)
			if not why then
				table.insert(open, { it = it })
			elseif why ~= "owned" then
				table.insert(wait_, { it = it, why = why, what = what })
			end
		end
		table.sort(open, function(a, b)
			return a.it.price < b.it.price
		end)
		if #open + #wait_ == 0 then
			K.text({ Text = "Построено всё. Время основать новую корпорацию — раздел «Настройки».", TextWrapped = true, Parent = sc })
		end
		local order = 0
		for _, x in open do
			order += 1
			local it = x.it
			local cd = K.card({ LayoutOrder = order, Parent = sc })
			if it.model then
				local vf = K.model(it.model, { Size = L(104, 100), Position = L(4, 6), Parent = cd })
				cd.MouseEnter:Connect(function()
					K.spin(vf, true)
				end)
				cd.MouseLeave:Connect(function()
					K.spin(vf, false)
				end)
			else
				K.icon(it.kind == "belt" and "upgrades" or "star", { Size = L(84, 84), Position = L(12, 12), Parent = cd })
			end
			K.text({ Text = it.name, FontFace = K.font.bold, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(112, 10), Size = UDim2.new(1, -120, 0, 36), Parent = cd })
			K.text({ Text = it.desc, TextSize = 12, FontFace = K.font.reg, TextColor3 = K.col.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(112, 46), Size = UDim2.new(1, -120, 0, 48), Parent = cd })
			if it.power ~= 0 then
				K.text({ Text = (it.power > 0 and "+" or "") .. num(it.power) .. " МВт", TextSize = 12, FontFace = K.font.bold, TextColor3 = it.power > 0 and K.col.mint or K.col.amber, Position = L(112, 96), Size = UDim2.new(1, -120, 0, 16), Parent = cd })
			end
			local b = K.button({ text = "", size = UDim2.new(1, -20, 0, 38), pos = UDim2.new(0, 10, 1, -48), parent = cd, on = function()
				Client.act("Buy", it.id)
			end })
			table.insert(cards, { it = it, btn = b })
		end
		for i, x in wait_ do
			if i <= 12 then
				local cd = K.card({ LayoutOrder = 100 + i, BackgroundColor3 = K.col.panel, Parent = sc })
				K.icon("lock", { Size = L(56, 56), Position = L(14, 14), Parent = cd })
				K.text({ Text = x.it.name, FontFace = K.font.bold, TextSize = 14, TextColor3 = K.col.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(84, 14), Size = UDim2.new(1, -94, 0, 38), Parent = cd })
				K.text({ Text = cash(x.it.price), TextSize = 13, TextColor3 = K.col.dim, Position = L(84, 52), Size = UDim2.new(1, -94, 0, 18), Parent = cd })
				K.text({ Text = x.why == "tech" and "Технология: " .. Config.Tech.byId[x.what].name or "Сначала: " .. Config.Items.byId[x.what].name, TextSize = 12, TextColor3 = K.col.coral, TextWrapped = true, Position = L(14, 84), Size = UDim2.new(1, -28, 0, 34), Parent = cd })
				if x.why == "tech" then
					K.button({ text = "К технологиям", ghost = true, color = K.col.blue, textSize = 13, size = UDim2.new(1, -28, 0, 32), pos = UDim2.new(0, 14, 1, -44), parent = cd, on = function()
						W.show("research")
					end })
				end
			end
		end
	end
	local function tick()
		for _, x in cards do
			local ok = Client.state.cash >= x.it.price
			x.btn.set(x.it.price == 0 and "Построить бесплатно" or "Построить за " .. cash(x.it.price), ok and K.col.mint or K.col.off, ok)
			x.btn.label.TextColor3 = ok and K.col.ink or K.col.dim
		end
	end
	local rd = keyed(draw, function()
		local n = 0
		for _ in Client.state.owned do
			n += 1
		end
		for _ in Client.state.tech do
			n += 1000
		end
		return tostring(n)
	end)
	w.refresh = function()
		rd()
		tick()
	end
	w.tick = tick
end

-- ── УЛУЧШЕНИЯ ────────────────────────────────────────────────────────────────
local function upgrades()
	local w = W.make("upgrades", "Улучшения", "Каждый уровень виден на «Ядре улучшений» и на самих станках", "upgrades", Vector2.new(820, 580))
	local sc = K.scroll({ Size = UDim2.fromScale(1, 1), Parent = w.body }, 8)
	local rows = {}
	local TI = { K.col.mint, K.col.blue, K.col.amber }
	for i, u in Config.Upgrades.list do
		local cd = K.card({ Size = UDim2.new(1, 0, 0, 78), LayoutOrder = i, Parent = sc })
		local ic = K.icon(u.icon, { Size = L(60, 60), Position = L(8, 9), Parent = cd })
		cd.MouseEnter:Connect(function()
			K.spin(ic, true)
		end)
		cd.MouseLeave:Connect(function()
			K.spin(ic, false)
		end)
		K.text({ Text = u.name, FontFace = K.font.bold, TextSize = 16, Position = L(78, 8), Size = UDim2.new(1, -270, 0, 20), Parent = cd })
		local eff = K.text({ Text = "", TextSize = 13, TextColor3 = K.col.dim, Position = L(78, 29), Size = UDim2.new(1, -270, 0, 18), Parent = cd })
		local pips = {}
		for k = 1, Config.Upgrades.MAX do
			pips[k] = K.frame({ Size = L(24, 8), Position = L(78 + (k - 1) * 28, 56), BackgroundColor3 = K.col.off, Parent = cd }, { K.corner(3) })
		end
		local lv = K.text({ Text = "", FontFace = K.font.black, TextSize = 14, TextXAlignment = R, Position = UDim2.new(1, -236, 0, 8), Size = L(60, 20), Parent = cd })
		local b = K.button({ text = "", size = L(150, 48), pos = UDim2.new(1, -164, 0, 15), parent = cd, on = function()
			Client.act("Upgrade", u.id)
		end })
		rows[i] = { u = u, eff = eff, pips = pips, lv = lv, b = b }
	end
	local function tick()
		local s = Client.state
		for _, r in rows do
			local l = s.up[r.u.id] or 0
			local function v(n: number): string
				local x = n * r.u.per * 100
				return (r.u.unit == "-%" and "−" or "+") .. (string.format("%.1f", x):gsub("%.0$", "")) .. "%"
			end
			local max = l >= Config.Upgrades.MAX
			r.eff.Text = r.u.desc .. ": " .. v(l) .. (max and "" or "  →  " .. v(l + 1))
			r.lv.Text = l .. "/" .. Config.Upgrades.MAX
			for k, p in r.pips do
				p.BackgroundColor3 = k <= l and TI[Config.Upgrades.tier(k)] or K.col.off
			end
			if max then
				r.b.set("МАКСИМУМ", K.col.off, false)
				r.b.label.TextColor3 = K.col.amber
			else
				local cost = Config.Upgrades.cost(r.u.id, l)
				local ok = s.cash >= cost and s.owned.iron_proc == true
				r.b.set(cash(cost), ok and K.col.mint or K.col.off, ok)
				r.b.label.TextColor3 = ok and K.col.ink or K.col.dim
			end
		end
	end
	w.refresh, w.tick = tick, tick
	Client.on("upgraded", function(v)
		Sfx.play(v.tier and "reward" or "buy")
		if v.tier then
			Client.fire("rare", { text = "НОВАЯ СТУПЕНЬ", sub = Config.Upgrades.byId[v.id].name .. ": уровень " .. v.level })
		end
	end)
end

-- ── ТЕХНОЛОГИИ ───────────────────────────────────────────────────────────────
local function research()
	local w = W.make("research", "Дерево технологий", "Очки исследований дают лаборатории, задания и эксперименты", "research", Vector2.new(1120, 560))
	local pts = K.text({ Text = "", FontFace = K.font.black, TextSize = 18, TextColor3 = K.col.blue, TextXAlignment = R, Position = UDim2.new(1, -270, 0, -62), Size = L(200, 26), Parent = w.body })
	local sc = K.scroll({ Size = UDim2.fromScale(1, 1), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = w.body })
	local cv = K.box({ Size = L(6 * 180 + 4, 440), Parent = sc })
	local CW, CH, BW, BH = 180, 112, 158, 98
	local nodes = {}
	for _, t in Config.Tech.list do
		for _, q in t.req do
			local a = Config.Tech.byId[q]
			local x1, y1, x2, y2 = a.x * CW + BW, a.y * CH + BH / 2, t.x * CW, t.y * CH + BH / 2
			local d = Vector2.new(x2 - x1, y2 - y1)
			local ln = K.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = L((x1 + x2) / 2, (y1 + y2) / 2), Size = L(d.Magnitude + 2, 3), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = K.col.line, Parent = cv })
			table.insert(nodes, { line = ln, from = q, to = t.id })
		end
	end
	for _, t in Config.Tech.list do
		local b = K.new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = K.col.card, BorderSizePixel = 0, Position = L(t.x * CW, t.y * CH), Size = L(BW, BH), Parent = cv }, { K.corner(11) }) :: TextButton
		local st = K.stroke(K.col.line, 1.5)
		st.Parent = b
		K.icon(t.icon, { Size = L(34, 34), Position = L(5, 5), Parent = b })
		K.text({ Text = t.name, FontFace = K.font.bold, TextSize = #t.name > 28 and 12 or 13, TextWrapped = true, Position = L(42, 4), Size = L(BW - 48, 34), Parent = b })
		K.text({ Text = t.desc, FontFace = K.font.reg, TextSize = 11, TextColor3 = K.col.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(10, 42), Size = L(BW - 20, 28), Parent = b })
		local cost = K.text({ Text = "", FontFace = K.font.bold, TextSize = 13, Position = L(10, BH - 24), Size = L(BW - 20, 18), Parent = b })
		b.Activated:Connect(function()
			Sfx.play("click")
			if not Client.state.tech[t.id] then
				Client.act("Research", t.id)
			end
		end)
		table.insert(nodes, { t = t, b = b, st = st, cost = cost })
	end
	local function tick()
		local s = Client.state
		pts.Text = num(s.rp) .. " ОИ"
		for _, n in nodes do
			if n.line then
				n.line.BackgroundColor3 = s.tech[n.to] and K.col.mint or s.tech[n.from] and K.col.blue or K.col.line
			else
				local has, ready = s.tech[n.t.id], true
				for _, q in n.t.req do
					ready = ready and s.tech[q] == true
				end
				local can = ready and s.rp >= n.t.cost
				n.st.Color = has and K.col.mint or can and K.col.amber or ready and K.col.blue or K.col.line
				n.b.BackgroundColor3 = has and K.col.mintDark or K.col.card
				n.b.BackgroundTransparency = (has or ready) and 0 or 0.45
				n.cost.Text = has and "Изучено" or num(n.t.cost) .. " ОИ"
				n.cost.TextColor3 = has and K.col.mint or can and K.col.amber or K.col.dim
			end
		end
	end
	w.refresh, w.tick = tick, tick
end

-- ── ЗАДАНИЯ И КОНТРАКТЫ ──────────────────────────────────────────────────────
local questTab: (number) -> ()
local function quests()
	local w = W.make("quests", "Задания и контракты", "Новые задания каждый день, контракты обновляются каждые 4 минуты", "quests", Vector2.new(820, 560))
	local page = 1
	local area = K.scroll({ Position = L(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = w.body }, 8)
	local dyn: { () -> () } = {}
	local function rewards(parent: Instance, v: any, x: number, y: number)
		local t = {}
		if v.cash then
			table.insert(t, cash(v.cash))
		end
		table.insert(t, "+" .. v.gems .. " неонитов")
		table.insert(t, "+" .. v.rp .. " ОИ")
		K.text({ Text = table.concat(t, "   "), TextSize = 13, FontFace = K.font.bold, TextColor3 = K.col.amber, Position = L(x, y), Size = UDim2.new(1, -x - 170, 0, 18), Parent = parent })
	end
	local function draw()
		K.clear(area)
		dyn = {}
		local s = Client.state
		if page == 1 then
			-- ежедневная награда
			local today = Config.Quests.day(Client.now())
			local got = s.daily.last == today
			local streak = (s.daily.last >= today - 1) and s.daily.streak or 0
			local dcard = K.card({ Size = UDim2.new(1, 0, 0, 128), LayoutOrder = 0, Parent = area })
			K.text({ Text = "Ежедневная награда", FontFace = K.font.bold, TextSize = 16, Position = L(16, 10), Size = L(300, 20), Parent = dcard })
			for i, r in Config.Quests.streak do
				local cur = (got and (streak - 1) % 7 + 1 or streak % 7 + 1)
				local done = i < cur or (i == cur and got)
				local cell = K.frame({ Size = L(78, 74), Position = L(16 + (i - 1) * 84, 40), BackgroundColor3 = i == cur and not got and K.col.mintDark or K.col.panel, Parent = dcard }, { K.corner(9), K.stroke(i == cur and K.col.mint or K.col.line, 1.3) })
				K.text({ Text = "День " .. i, TextSize = 11, TextColor3 = K.col.dim, TextXAlignment = C, Position = L(0, 4), Size = UDim2.new(1, 0, 0, 14), Parent = cell })
				K.icon(done and "star" or "gem", { Size = L(30, 30), Position = L(24, 18), Parent = cell })
				K.text({ Text = done and "получено" or "+" .. r.gems, FontFace = K.font.bold, TextSize = done and 11 or 14, TextXAlignment = C, Position = L(0, 52), Size = UDim2.new(1, 0, 0, 16), Parent = cell })
			end
			K.button({ text = got and "Завтра" or "Забрать", color = got and K.col.off or K.col.mint, textColor = got and K.col.dim or K.col.ink, size = L(130, 44), pos = UDim2.new(1, -146, 0, 56), parent = dcard, on = function()
				Client.act("ClaimDaily")
			end })
			local q = s.quests
			for i, idx in Config.Quests.pick(q.day) do
				local d = Config.Quests.pool[idx]
				local goal = d.goals[q.stage or 1]
				local cd = K.card({ Size = UDim2.new(1, 0, 0, 84), LayoutOrder = i, Parent = area })
				K.text({ Text = d.text:format(num(goal)), FontFace = K.font.bold, TextSize = 15, Position = L(16, 10), Size = UDim2.new(1, -190, 0, 20), Parent = cd })
				rewards(cd, d, 16, 32)
				local bar = K.bar({ Position = L(16, 60), Size = UDim2.new(1, -290, 0, 8), Parent = cd }, K.col.mint)
				local tx = K.text({ Text = "", TextSize = 12, TextColor3 = K.col.dim, TextXAlignment = R, Position = UDim2.new(1, -266, 0, 55), Size = L(90, 18), Parent = cd })
				local b = K.button({ text = "", size = L(130, 44), pos = UDim2.new(1, -146, 0, 20), parent = cd, on = function()
					Client.act("ClaimQuest", i)
				end })
				table.insert(dyn, function()
					local qq = Client.state.quests
					local n = math.min(goal, qq.prog[d.stat] or 0)
					bar.set(n / goal)
					tx.Text = num(n) .. " / " .. num(goal)
					local cl, ok = qq.claimed[tostring(i)], n >= goal
					b.set(cl and "Получено" or ok and "Забрать" or "В процессе", ok and not cl and K.col.mint or K.col.off, ok and not cl)
					b.label.TextColor3 = ok and not cl and K.col.ink or K.col.dim
				end)
			end
		elseif page == 2 then
			if not s.owned.office then
				K.text({ Text = "Контракты откроются после постройки офиса.", TextColor3 = K.col.dim, Size = UDim2.new(1, 0, 0, 40), Parent = area })
				return
			end
			local function card(c: any, order: number, active: boolean)
				local r = Config.Resources.byId[c.res]
				local cd = K.card({ Size = UDim2.new(1, 0, 0, 90), LayoutOrder = order, Parent = area })
				K.model(r.item, { Size = L(72, 72), Position = L(8, 9), Parent = cd }, { res = r.color }, true)
				K.text({ Text = c.client, FontFace = K.font.bold, TextSize = 15, Position = L(90, 10), Size = UDim2.new(1, -260, 0, 20), Parent = cd })
				local tx = K.text({ Text = "", TextSize = 13, TextColor3 = K.col.dim, Position = L(90, 32), Size = UDim2.new(1, -260, 0, 18), Parent = cd })
				rewards(cd, c, 90, 56)
				local b = K.button({ text = active and "Сдать" or "Взять", size = L(130, 44), pos = UDim2.new(1, -146, 0, 22), parent = cd, color = active and K.col.amber or K.col.mint, on = function()
					Client.act(active and "DeliverContract" or "AcceptContract", c.id)
				end })
				table.insert(dyn, function()
					local have = math.floor(Client.state.storage[c.res] or 0)
					if active then
						tx.Text = ("%s: %s из %s   ·   осталось %s"):format(r.name, num(math.min(have, c.n)), num(c.n), Format.time(c.due - Client.now()))
						b.set("Сдать", have >= c.n and K.col.amber or K.col.off, have >= c.n)
						b.label.TextColor3 = have >= c.n and K.col.ink or K.col.dim
					else
						tx.Text = ("Поставить %s ед. %s за %s"):format(num(c.n), r.noun, Format.time(c.time))
					end
				end)
			end
			for i, c in s.contracts.active do
				card(c, i, true)
			end
			K.text({ Text = "Принятый товар резервируется на складе: роботы его не продадут.", TextSize = 12, TextColor3 = K.col.dim, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 9, Parent = area })
			for i, c in s.contracts.offers do
				card(c, 10 + i, false)
			end
			K.button({ text = "Обновить предложения за 3 неонита", ghost = true, color = K.col.mint, size = UDim2.new(1, 0, 0, 38), order = 50, parent = area, on = function()
				Client.act("RefreshContracts")
			end })
		else
			local lv = live()
			local cd = K.card({ Size = UDim2.new(1, 0, 0, 132), LayoutOrder = 1, Parent = area })
			K.text({ Text = "Общая цель всех серверов", FontFace = K.font.bold, TextSize = 17, Position = L(16, 12), Size = UDim2.new(1, -32, 0, 22), Parent = cd })
			K.text({ Text = "Каждая запущенная ракета приближает бонус к ценам для всех игроков мира.", TextSize = 13, TextColor3 = K.col.dim, TextWrapped = true, Position = L(16, 36), Size = UDim2.new(1, -32, 0, 20), Parent = cd })
			local n, nx = lv and lv:GetAttribute("globalLaunches") or 0, lv and lv:GetAttribute("globalNext") or 10
			local bar = K.bar({ Position = L(16, 68), Size = UDim2.new(1, -32, 0, 12), Parent = cd }, K.col.violet)
			bar.set(n / nx)
			K.text({ Text = ("%s из %s запусков   ·   сейчас +%d%% к ценам, дальше +%d%%"):format(num(n), num(nx), s.globalTier * 2, s.globalTier * 2 + 2), TextSize = 14, Position = L(16, 92), Size = UDim2.new(1, -32, 0, 20), Parent = cd })
			K.text({ Text = "Ракета этого сервера", FontFace = K.font.bold, TextSize = 17, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 30), Parent = area })
			local st = lv and lv:GetAttribute("rocket")
			if st ~= "loading" then
				K.text({ Text = "Идёт запуск. Новая ракета появится через полминуты.", TextColor3 = K.col.dim, LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 24), Parent = area })
			end
			for _, r in Config.Resources.list do
				local need = lv and lv:GetAttribute("need_" .. r.id)
				if need and st == "loading" then
					local x = K.card({ Size = UDim2.new(1, 0, 0, 62), LayoutOrder = 3 + r.order, Parent = area })
					K.model(r.item, { Size = L(50, 50), Position = L(8, 6), Parent = x }, { res = r.color })
					K.text({ Text = r.name, FontFace = K.font.bold, Position = L(68, 8), Size = L(200, 20), Parent = x })
					local bb = K.bar({ Position = L(68, 36), Size = UDim2.new(1, -330, 0, 9), Parent = x }, r.color)
					local tx = K.text({ Text = "", TextSize = 13, TextXAlignment = R, Position = UDim2.new(1, -252, 0, 20), Size = L(96, 20), Parent = x })
					K.button({ text = "Загрузить", size = L(130, 40), pos = UDim2.new(1, -142, 0, 11), parent = x, on = function()
						Client.act("LoadRocket", r.id)
					end })
					table.insert(dyn, function()
						local h = lv and lv:GetAttribute("have_" .. r.id) or 0
						bb.set(h / need)
						tx.Text = num(h) .. " / " .. num(need)
					end)
				end
			end
			K.button({ text = "Лететь в Космопорт", ghost = true, color = K.col.blue, size = UDim2.new(1, 0, 0, 38), order = 50, parent = area, on = function()
				W.close()
				Client.act("Teleport", "space")
			end })
		end
	end
	local function tick()
		for _, f in dyn do
			f()
		end
	end
	local rd = keyed(draw, function()
		local s = Client.state
		local lv = live()
		local a = {}
		for _, c in s.contracts.active do
			table.insert(a, c.id)
		end
		for _, c in s.contracts.offers do
			table.insert(a, c.id)
		end
		return HttpService:JSONEncode({ page, s.daily.last, s.quests.day, s.owned.office == true, a, page == 3 and lv and { lv:GetAttribute("rocket"), lv:GetAttribute("globalLaunches"), lv:GetAttribute("need_iron") or 0 } or 0 })
	end)
	w.refresh = function()
		rd()
		tick()
	end
	w.tick = w.refresh
	questTab = K.tabs(w.body, { "На сегодня", "Контракты", "Совместный запуск" }, function(i)
		page = i
		if Client.state then
			rd()
			tick()
		end
	end)
	questTab(1)
end

-- ── МАГАЗИН ──────────────────────────────────────────────────────────────────
local function shop()
	local w = W.make("shop", "Салон Neon", "Косметика не влияет на прогресс — игру можно пройти без покупок", "shop", Vector2.new(980, 580))
	local page = 1
	local bal = K.text({ Text = "", FontFace = K.font.black, TextSize = 18, TextColor3 = K.col.mint, TextXAlignment = R, Position = UDim2.new(1, -270, 0, -62), Size = L(200, 26), Parent = w.body })
	local area = K.scroll({ Position = L(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = w.body })
	K.grid(area, L(224, 214), 10)
	local Cos, Store = Config.Cosmetics, Config.Store
	local PREVIEW: { [string]: string } = { skin = "smelter", belt = "conveyor", base = "gate" }
	local function owns(c: any): boolean
		local s = Client.state
		if c.special then
			return s.cosOwned[c.id] == true
		elseif c.vip then
			return s.passes.vip == true
		end
		return c.gems == 0 or s.cosOwned[c.id] == true
	end
	local function draw()
		K.clear(area)
		local s = Client.state
		if page <= #Cos.slots then
			local slot = Cos.slots[page].id
			local n = 0
			for _, c in Cos.list do
				if c.slot == slot then
					n += 1
					local on, has = s.eq[slot] == c.id, owns(c)
					local cd = K.card({ LayoutOrder = n, BackgroundColor3 = on and K.col.mintDark or K.col.card, Parent = area })
					K.frame({ Size = UDim2.new(1, -24, 0, 3), Position = L(12, 0), BackgroundColor3 = Cos.rarityColor[c.rarity], Parent = cd }, { K.corner(2) })
					if c.slot == "trail" then
						local t = K.frame({ Size = L(150, 22), Position = L(37, 48), BackgroundColor3 = c.c and c.c.neon or K.col.off, Rotation = -14, Parent = cd }, { K.corner(11), K.new("UIGradient", { Transparency = NumberSequence.new(0.9, 0) }) })
						t.Visible = c.id ~= "trail_none"
					else
						local th: any = table.clone(c.c or {})
						if slot == "base" then
							th = { neon = c.c.line, dark = c.c.floor }
						end
						local vf = K.model(c.model or PREVIEW[slot], { Size = L(180, 108), Position = L(22, 6), Parent = cd }, th, false)
						cd.MouseEnter:Connect(function()
							K.spin(vf, true)
						end)
						cd.MouseLeave:Connect(function()
							K.spin(vf, false)
						end)
					end
					K.text({ Text = c.name, FontFace = K.font.bold, TextSize = 15, Position = L(12, 114), Size = UDim2.new(1, -24, 0, 20), Parent = cd })
					K.text({ Text = c.desc, TextSize = 12, FontFace = K.font.reg, TextColor3 = K.col.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(12, 134), Size = UDim2.new(1, -24, 0, 30), Parent = cd })
					local label = on and "Надето" or has and "Надеть" or c.vip and "Входит в VIP" or c.special and "Секретная награда" or c.gems .. " неонитов"
					local active = not on and (has or (not c.vip and not c.special and s.gems >= c.gems))
					local b = K.button({ text = label, size = UDim2.new(1, -24, 0, 34), pos = UDim2.new(0, 12, 1, -44), textSize = 13, parent = cd, color = active and (has and K.col.blue or K.col.mint) or K.col.off, textColor = active and K.col.ink or on and K.col.mint or K.col.dim, on = function()
						if on then
							return
						elseif has then
							Client.act("Equip", c.id)
						elseif c.vip then
							page = #Cos.slots + 1
							W.show("shop")
							W.show("shop")
						else
							Client.act("BuyCosmetic", c.id)
						end
					end })
					b.root.Name = c.id
				end
			end
		else
			local studio = RunService:IsStudio()
			local n = 0
			local function offer(d: any, pass: boolean)
				if d.id == 0 and not studio then
					return
				end
				n += 1
				local has = pass and s.passes[d.key] == true
				local cd = K.card({ LayoutOrder = n, Parent = area })
				K.icon(d.icon, { Size = L(76, 76), Position = L(74, 8), Parent = cd })
				K.text({ Text = d.name, FontFace = K.font.bold, TextSize = 16, TextXAlignment = C, Position = L(8, 86), Size = UDim2.new(1, -16, 0, 22), Parent = cd })
				K.text({ Text = d.desc, TextSize = 12, FontFace = K.font.reg, TextColor3 = K.col.dim, TextWrapped = true, TextXAlignment = C, TextYAlignment = Enum.TextYAlignment.Top, Position = L(12, 108), Size = UDim2.new(1, -24, 0, 56), Parent = cd })
				K.button({ text = has and "Активно" or d.id == 0 and "Тест в Studio" or d.robux .. " Robux", color = has and K.col.off or K.col.amber, textColor = has and K.col.mint or K.col.ink, size = UDim2.new(1, -24, 0, 36), pos = UDim2.new(0, 12, 1, -46), parent = cd, on = function()
					if has then
						return
					elseif d.id == 0 then
						Client.act("TestBuy", d.key)
					elseif pass then
						MarketplaceService:PromptGamePassPurchase(Client.player, d.id)
					else
						MarketplaceService:PromptProductPurchase(Client.player, d.id)
					end
				end })
			end
			for _, g in Store.passes do
				offer(g, true)
			end
			for _, d in Store.products do
				offer(d, false)
			end
			if n == 0 then
				K.text({ Text = "Премиум-товары скоро появятся.", TextColor3 = K.col.dim, Parent = area })
			end
		end
	end
	local rd = keyed(draw, function()
		local s = Client.state
		local own, eq = {}, {}
		for _, c in Cos.list do
			if s.cosOwned[c.id] then
				table.insert(own, c.id)
			end
		end
		for _, sl in Cos.slots do
			table.insert(eq, s.eq[sl.id])
		end
		return page .. table.concat(own, ",") .. table.concat(eq, ",") .. tostring(s.passes.vip) .. tostring(s.passes.extra_bot) .. tostring(s.passes.mega_storage) .. s.gems
	end)
	w.refresh = function()
		bal.Text = num(Client.state.gems) .. " неонитов"
		rd()
	end
	w.tick = w.refresh
	local names = {}
	for _, s in Cos.slots do
		table.insert(names, s.name)
	end
	table.insert(names, "Премиум")
	K.tabs(w.body, names, function(i)
		page = i
		if Client.state then
			rd()
		end
	end)(1)
end

-- ── ТЕЛЕПОРТ ─────────────────────────────────────────────────────────────────
local function teleport()
	local w = W.make("teleport", "Телепорт", "Мгновенное перемещение между районами", "teleport", Vector2.new(780, 500))
	local sc = K.scroll({ Size = UDim2.fromScale(1, 1), Parent = w.body })
	K.grid(sc, L(236, 118), 10)
	local MODEL: { [string]: string } = { home = "office", hub = "hub_monument", industrial = "factory_block", trade = "trade_center", research = "research_dome", space = "rocket", rare = "crystal_node", secret = "secret_lab" }
	local function draw()
		K.clear(sc)
		local s = Client.state
		local list: { any } = { { id = "home", name = "Моя фабрика", desc = "Вернуться на свой участок", color = K.col.mint } }
		for _, z in Config.World.zones do
			table.insert(list, z)
		end
		for i, z in list do
			local locked = z.hidden and not (s.fragments["1"] and s.fragments["2"] and s.fragments["3"])
			local n = (s.fragments["1"] and 1 or 0) + (s.fragments["2"] and 1 or 0) + (s.fragments["3"] and 1 or 0)
			local cd = K.card({ LayoutOrder = i, Parent = sc })
			if locked then
				K.icon("lock", { Size = L(64, 64), Position = L(6, 6), Parent = cd })
			else
				K.model(MODEL[z.id], { Size = L(76, 72), Position = L(2, 2), Parent = cd }, z.id == "rare" and { res = z.color } or nil)
			end
			K.text({ Text = locked and "Неизвестный сигнал" or z.name, FontFace = K.font.bold, TextSize = 13, TextWrapped = true, Position = L(82, 6), Size = UDim2.new(1, -90, 0, 34), Parent = cd })
			K.text({ Text = locked and ("Фрагментов данных: %d из 3"):format(n) or z.desc, TextSize = 11, FontFace = K.font.reg, TextColor3 = K.col.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(82, 40), Size = UDim2.new(1, -90, 0, 30), Parent = cd })
			K.button({ text = locked and "Закрыто" or "Переместиться", size = UDim2.new(1, -20, 0, 32), pos = UDim2.new(0, 10, 1, -40), textSize = 13, color = locked and K.col.off or z.color, textColor = locked and K.col.dim or K.col.ink, parent = cd, on = function()
				W.close()
				Client.act("Teleport", z.id)
			end })
		end
	end
	w.refresh = keyed(draw, function()
		local f = Client.state.fragments
		return tostring(f["1"]) .. tostring(f["2"]) .. tostring(f["3"])
	end)
end

-- ── ФАБРИКИ ИГРОКОВ ──────────────────────────────────────────────────────────
local socialTab: (number) -> ()
local function social()
	local w = W.make("social", "Фабрики и рейтинги", "Осматривайте чужие империи, ставьте лайки и показывайте свою", "social", Vector2.new(820, 540))
	local page = 1
	local area = K.scroll({ Position = L(0, 46), Size = UDim2.new(1, 0, 1, -100), Parent = w.body }, 8)
	K.button({ text = "Пригласить всех на мою фабрику", size = UDim2.new(1, 0, 0, 44), pos = UDim2.new(0, 0, 1, -44), parent = w.body, color = K.col.violet, textColor = K.col.text, on = function()
		Client.act("Showcase")
	end })
	local function draw()
		K.clear(area)
		if page == 1 then
			local root = ReplicatedStorage:FindFirstChild("PlotState")
			for i = 1, #Config.World.plots do
				local st = root and root:FindFirstChild("Plot" .. i)
				local owner = st and st:GetAttribute("Owner") or 0
				local cd = K.card({ Size = UDim2.new(1, 0, 0, 70), LayoutOrder = i, Parent = area })
				if owner == 0 or not st then
					K.text({ Text = "Участок " .. i .. " свободен", TextColor3 = K.col.dim, Position = L(18, 0), Size = UDim2.new(1, -36, 1, 0), Parent = cd })
				else
					local mine = owner == Client.player.UserId
					local s = st:GetAttribute("Stars") or 0
					K.text({ Text = (st:GetAttribute("OwnerName") or "") .. (mine and "  (вы)" or ""), FontFace = K.font.bold, TextSize = 17, TextColor3 = st:GetAttribute("Vip") and K.col.amber or K.col.text, Position = L(18, 10), Size = L(320, 22), Parent = cd })
					K.text({ Text = string.rep("★", s) .. string.rep("☆", 5 - s) .. ("   рейтинг %.1f   ·   ♥ %d   ·   %s/с"):format(st:GetAttribute("Rating") or 0, st:GetAttribute("Likes") or 0, cash(st:GetAttribute("Income") or 0)), TextSize = 13, TextColor3 = K.col.amber, Position = L(18, 36), Size = L(440, 20), Parent = cd })
					K.button({ text = mine and "Домой" or "Посетить", size = L(120, 42), pos = UDim2.new(1, -134, 0, 14), parent = cd, on = function()
						W.close()
						Client.act("Visit", i)
					end })
					if not mine then
						local liked = Client.state.liked[tostring(owner)]
						K.button({ text = liked and "♥" or "♡", textSize = 22, size = L(48, 42), pos = UDim2.new(1, -190, 0, 14), color = liked and K.col.off or K.col.coral, textColor = liked and K.col.coral or K.col.text, parent = cd, on = function()
							Client.act("Like", i)
						end })
					end
				end
			end
		else
			local kind = ({ "", "cash", "rating", "rocket" })[page]
			local lv = live()
			local ok, rows = pcall(function()
				return HttpService:JSONDecode(lv and lv:GetAttribute("board_" .. kind) or "[]")
			end)
			for i, r in ok and rows or {} do
				local cd = K.card({ Size = UDim2.new(1, 0, 0, 44), LayoutOrder = i, Parent = area })
				K.text({ Text = tostring(i), FontFace = K.font.black, TextSize = 18, TextColor3 = i == 1 and K.col.amber or i <= 3 and K.col.mint or K.col.dim, TextXAlignment = C, Size = L(54, 44), Parent = cd })
				K.text({ Text = r.n, FontFace = K.font.bold, TextSize = 15, Position = L(60, 0), Size = UDim2.new(1, -240, 1, 0), Parent = cd })
				K.text({ Text = kind == "cash" and cash(r.v) or kind == "rating" and string.format("%.1f", r.v / 10) or num(r.v), FontFace = K.font.bold, TextXAlignment = R, Position = UDim2.new(1, -176, 0, 0), Size = L(160, 44), Parent = cd })
			end
		end
	end
	local rd = keyed(draw, function()
		local a = { page }
		local root = ReplicatedStorage:FindFirstChild("PlotState")
		if page == 1 then
			for i = 1, #Config.World.plots do
				local st = root and root:FindFirstChild("Plot" .. i)
				if st then
					table.insert(a, st:GetAttribute("Owner") or 0)
					table.insert(a, st:GetAttribute("Rating") or 0)
					table.insert(a, st:GetAttribute("Likes") or 0)
				end
			end
			for k in Client.state.liked do
				table.insert(a, tonumber(k) or 0)
			end
			return table.concat(a, ",")
		end
		local lv = live()
		return page .. tostring(lv and lv:GetAttribute("board_" .. ({ "", "cash", "rating", "rocket" })[page]))
	end)
	w.refresh, w.tick = rd, rd
	socialTab = K.tabs(w.body, { "На сервере", "Богатейшие", "Лучшие фабрики", "Запуски" }, function(i)
		page = i
		if Client.state then
			rd()
		end
	end)
	socialTab(1)
end

-- ── НАСТРОЙКИ И ПРЕСТИЖ ──────────────────────────────────────────────────────
function P.setQuality(q: string)
	local real = q
	if q == "auto" then
		real = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and "low" or "high"
	end
	if Client.quality ~= real then
		Client.quality = real
		WorldR.applyQuality(real)
	end
end
local function settings()
	local w = W.make("settings", "Настройки", "Звук, графика и престиж", "settings", Vector2.new(640, 520))
	local function slider(y: number, name: string, key: string)
		K.text({ Text = name, FontFace = K.font.bold, Position = L(4, y), Size = L(200, 22), Parent = w.body })
		local tr = K.frame({ Position = L(4, y + 30), Size = UDim2.new(1, -90, 0, 12), BackgroundColor3 = K.col.off, Active = true, Parent = w.body }, { K.corner(6) })
		local f = K.frame({ Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = K.col.mint, Parent = tr }, { K.corner(6) })
		local kn = K.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = L(24, 24), BackgroundColor3 = K.col.text, Parent = tr }, { K.corner(12) })
		local tx = K.text({ Text = "", FontFace = K.font.bold, TextXAlignment = R, Position = UDim2.new(1, -70, 0, y + 24), Size = L(66, 24), Parent = w.body })
		local function set(v: number)
			f.Size = UDim2.fromScale(v, 1)
			kn.Position = UDim2.fromScale(v, 0.5)
			tx.Text = math.floor(v * 100 + 0.5) .. "%"
			Sfx.volume(key, v)
		end
		local drag = false
		local val = 0.5
		local function move(x: number)
			val = math.clamp((x - tr.AbsolutePosition.X) / math.max(1, tr.AbsoluteSize.X), 0, 1)
			set(val)
		end
		tr.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				drag = true
				move(i.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				move(i.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				drag = false
				Client.act("Settings", key, val)
			end
		end)
		Client.on("ready", function()
			set(Client.state.settings[key])
		end)
	end
	slider(0, "Музыка", "music")
	slider(62, "Эффекты", "sfx")
	K.text({ Text = "Графика", FontFace = K.font.bold, Position = L(4, 128), Size = L(200, 22), Parent = w.body })
	local qs = { { "auto", "Авто" }, { "low", "Быстро" }, { "high", "Красиво" } }
	local qb = {}
	local function mark(q: string)
		for k, b in qb do
			b.root.BackgroundColor3 = k == q and K.col.mint or K.col.card
			b.label.TextColor3 = k == q and K.col.ink or K.col.dim
		end
	end
	for i, q in qs do
		qb[q[1]] = K.button({ text = q[2], size = UDim2.new(1 / 3, -8, 0, 40), pos = UDim2.new((i - 1) / 3, 4, 0, 156), parent = w.body, color = K.col.card, textColor = K.col.dim, on = function()
			if Client.act("Quality", q[1]) then
				P.setQuality(q[1])
				mark(q[1])
			end
		end })
	end
	local pr = K.card({ Position = L(4, 218), Size = UDim2.new(1, -8, 0, 176), Parent = w.body })
	K.icon("trophy", { Size = L(84, 84), Position = L(10, 12), Parent = pr })
	local pt = K.text({ Text = "", FontFace = K.font.black, TextSize = 19, Position = L(104, 14), Size = UDim2.new(1, -116, 0, 24), Parent = pr })
	K.text({ Text = "Основать новую корпорацию: деньги, постройки и улучшения сбрасываются, технологии, косметика и неониты остаются. Навсегда +50% к ценам и +150 неонитов.", TextSize = 13, FontFace = K.font.reg, TextColor3 = K.col.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = L(104, 42), Size = UDim2.new(1, -116, 0, 68), Parent = pr })
	local armed = false
	local b: K.Button
	b = K.button({ text = "", size = UDim2.new(1, -24, 0, 42), pos = UDim2.new(0, 12, 1, -54), parent = pr, color = K.col.violet, textColor = K.col.text, on = function()
		if not armed then
			armed = true
			b.set("Точно начать заново? Нажмите ещё раз", K.col.coral)
			task.delay(4, function()
				armed = false
				if w.tick then
					w.tick()
				end
			end)
			return
		end
		armed = false
		Client.act("Prestige")
	end })
	w.tick = function()
		local s = Client.state
		pt.Text = "Престиж " .. s.prestige
		if not armed then
			local cost = Economy.PRESTIGE_COST * (1 + s.prestige)
			b.set(s.owned.quantum_proc and "Престиж — нужно " .. cash(cost) or "Нужна квантовая линия и " .. cash(cost), s.owned.quantum_proc and s.cash >= cost and K.col.violet or K.col.off)
		end
	end
	w.refresh = function()
		mark(Client.state.settings.quality)
		if w.tick then
			w.tick()
		end
	end
end

-- ── ЭКСПЕРИМЕНТ ──────────────────────────────────────────────────────────────
local function experiment()
	local w = W.make("experiment", "Эксперимент", "Остановите луч в центре резонанса: чем точнее, тем больше ОИ", "research", Vector2.new(620, 330))
	local tr = K.frame({ Position = L(10, 30), Size = UDim2.new(1, -20, 0, 54), BackgroundColor3 = K.col.off, Parent = w.body }, {
		K.corner(12), K.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 60, 80)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 194, 75)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 205)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 194, 75)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 60, 80)) }) }),
	})
	tr.BackgroundColor3 = Color3.new(1, 1, 1)
	local nd = K.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 6, 1, 18), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = K.col.text, Parent = tr }, { K.corner(3), K.stroke(K.col.ink, 2) })
	local x = 0
	local b = K.button({ text = "Зафиксировать", size = UDim2.new(1, -20, 0, 50), pos = L(10, 120), parent = w.body, on = function()
		local p = 1 - math.abs(x - 0.5) * 2
		if Client.act("Experiment", p * p) then
			W.close()
		end
	end })
	RunService.RenderStepped:Connect(function()
		if W.isOpen("experiment") then
			x = 0.5 + 0.5 * math.sin(os.clock() * 3.1)
			nd.Position = UDim2.fromScale(x, 0.5)
		end
	end)
	w.tick = function()
		local left = Client.state.experimentAt - Client.now()
		b.set(left > 0 and "Установка остывает: " .. Format.time(left) or "Зафиксировать", left > 0 and K.col.off or K.col.mint, left <= 0)
	end
	w.refresh = w.tick
end

-- Терминалы в мире открывают те же окна
function P.terminal(id: string)
	local map: { [string]: () -> () } = {
		leaderboard = function()
			socialTab(2)
			W.show("social")
		end,
		visit = function()
			socialTab(1)
			W.show("social")
		end,
		daily = function()
			questTab(1)
			W.show("quests")
		end,
		quests = function()
			questTab(1)
			W.show("quests")
		end,
		contracts = function()
			questTab(2)
			W.show("quests")
		end,
		rocket = function()
			questTab(3)
			W.show("quests")
		end,
		upgrades = function()
			W.show("upgrades")
		end,
		shop = function()
			W.show("shop")
		end,
		tech = function()
			W.show("research")
		end,
		experiment = function()
			W.show("experiment")
		end,
		sell = function()
			Client.act("Sell", "all")
		end,
		secret = function()
			Client.act("Secret")
		end,
	}
	local f = map[id]
	if f and Client.state then
		f()
	end
end

function P.init()
	build()
	upgrades()
	research()
	quests()
	shop()
	teleport()
	social()
	settings()
	experiment()
	local function upd()
		local w = W.current()
		if w and w.tick then
			w.tick()
		elseif w and w.refresh then
			w.refresh()
		end
	end
	Client.on("state", function()
		local w = W.current()
		if w and w.refresh then
			w.refresh()
		end
	end)
	Client.on("tick", upd)
	task.spawn(function()
		while true do
			task.wait(1)
			if Client.state then
				upd()
			end
		end
	end)
end
return P
