--!nonstrict
-- Главный экран: баланс, ресурсы, энергия, цель, событие, панель кнопок.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage:WaitForChild("Shared").Format)
local Client = require(script.Parent.Parent.Client)
local Factory = require(script.Parent.Parent.FactoryRenderer)
local K = require(script.Parent.Kit)
local W = require(script.Parent.Window)
local H = {}
local Config = Client.Config

H.buttons = {
	{ id = "build", name = "Стройка", icon = "build" }, { id = "upgrades", name = "Улучшения", icon = "upgrades" }, { id = "research", name = "Технологии", icon = "research" }, { id = "quests", name = "Задания", icon = "quests" },
	{ id = "shop", name = "Магазин", icon = "shop" }, { id = "teleport", name = "Телепорт", icon = "teleport" }, { id = "social", name = "Фабрики", icon = "social" }, { id = "settings", name = "Настройки", icon = "settings" },
}

function H.init(gui: Frame)
	-- ── баланс ───────────────────────────────────────────────────────────
	local bal = K.frame({ Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(292, 104), BackgroundColor3 = K.col.panel, BackgroundTransparency = 0.12, Parent = gui }, { K.corner(14), K.stroke(K.col.line, 1.2, 0.2) })
	K.icon("cash", { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(10, 6), Parent = bal })
	local cash = K.text({ Text = "$0", FontFace = K.font.black, TextSize = 30, Position = UDim2.fromOffset(70, 8), Size = UDim2.new(1, -76, 0, 32), Parent = bal })
	local cashScale = K.new("UIScale", { Parent = cash })
	local inc = K.text({ Text = "", TextSize = 13, TextColor3 = K.col.mint, Position = UDim2.fromOffset(70, 40), Size = UDim2.new(1, -76, 0, 18), Parent = bal })
	K.frame({ Position = UDim2.fromOffset(12, 66), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = K.col.line, Parent = bal })
	K.icon("gem", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(14, 71), Parent = bal })
	local gems = K.text({ Text = "0", FontFace = K.font.bold, TextSize = 16, Position = UDim2.fromOffset(46, 72), Size = UDim2.fromOffset(80, 26), Parent = bal })
	K.icon("research", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(136, 71), Parent = bal })
	local rp = K.text({ Text = "0", FontFace = K.font.bold, TextSize = 16, Position = UDim2.fromOffset(168, 72), Size = UDim2.fromOffset(116, 26), Parent = bal })

	-- ── цель и прогресс ──────────────────────────────────────────────────
	local goal = K.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(440, 66), BackgroundColor3 = K.col.panel, BackgroundTransparency = 0.12, Parent = gui }, { K.corner(14), K.stroke(K.col.line, 1.2, 0.2) })
	local gname = K.text({ Text = "", FontFace = K.font.bold, TextSize = 15, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -130, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = goal })
	local gcost = K.text({ Text = "", FontFace = K.font.bold, TextSize = 14, TextColor3 = K.col.amber, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -120, 0, 8), Size = UDim2.fromOffset(104, 20), Parent = goal })
	local gbar = K.bar({ Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 8), Parent = goal }, K.col.mint)
	local emp = K.text({ Text = "", TextSize = 12, TextColor3 = K.col.dim, Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 14), Parent = goal })

	local ev = K.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 86), Size = UDim2.fromOffset(330, 32), BackgroundColor3 = K.col.violet, Visible = false, Parent = gui }, { K.corner(16) })
	local evt = K.text({ Text = "", FontFace = K.font.bold, TextSize = 14, TextColor3 = K.col.ink, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = ev })

	-- ── ресурсы ──────────────────────────────────────────────────────────
	local res = K.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(250, 200), BackgroundColor3 = K.col.panel, BackgroundTransparency = 0.12, Parent = gui }, { K.corner(14), K.stroke(K.col.line, 1.2, 0.2) })
	K.text({ Text = "СКЛАД", FontFace = K.font.black, TextSize = 13, TextColor3 = K.col.dim, Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(100, 18), Parent = res })
	local cap = K.text({ Text = "", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -134, 0, 8), Size = UDim2.fromOffset(120, 18), Parent = res })
	local cbar = K.bar({ Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 7), Parent = res }, K.col.mint)
	local rows: { [string]: { f: TextButton, n: TextLabel, k: TextLabel } } = {}
	for i, r in Config.Resources.list do
		local f = K.new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = K.col.card, BackgroundTransparency = 0.4, BorderSizePixel = 0, Size = UDim2.new(1, -28, 0, 26), Visible = false, Parent = res }, { K.corner(7) }) :: TextButton
		K.frame({ Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(9, 8), Rotation = 45, BackgroundColor3 = r.color, Parent = f }, { K.corner(2) })
		K.text({ Text = r.name, TextSize = 13, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -118, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		local k = K.text({ Text = "", TextSize = 10, TextColor3 = K.col.amber, FontFace = K.font.bold, Position = UDim2.new(1, -100, 0, 0), Size = UDim2.fromOffset(44, 26), Parent = f })
		local n = K.text({ Text = "0", FontFace = K.font.bold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -60, 0, 0), Size = UDim2.fromOffset(52, 26), Parent = f })
		f.Activated:Connect(function()
			if Client.act("Keep", r.id) then
				local on = not Client.state.settings.keep[r.id]
				Client.fire("toast", { text = on and r.name .. ": копим, роботы не продают" or r.name .. ": снова продаём", style = "info" })
			end
		end)
		rows[r.id] = { f = f, n = n, k = k }
		f.LayoutOrder = i
	end
	local eIcon = K.icon("energy", { Size = UDim2.fromOffset(24, 24), Parent = res })
	local eText = K.text({ Text = "", TextSize = 13, Size = UDim2.new(1, -56, 0, 18), Parent = res })
	local ebar = K.bar({ Size = UDim2.new(1, -56, 0, 6), Parent = res }, K.col.amber)
	local sell = K.button({ text = "Продать всё", size = UDim2.new(1, -28, 0, 38), color = K.col.mint, textSize = 15, parent = res, on = function()
		Client.act("Sell", "all")
	end })

	-- ── панель кнопок ────────────────────────────────────────────────────
	local dock = K.box({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 40), Size = UDim2.fromOffset(168, 320), Parent = gui })
	K.grid(dock, UDim2.fromOffset(80, 74), 6)
	local badges: { [string]: Frame } = {}
	for i, b in H.buttons do
		local bt = K.button({ size = UDim2.fromOffset(80, 74), color = K.col.panel, parent = dock, order = i, radius = 14, on = function()
			W.show(b.id)
		end })
		bt.root.BackgroundTransparency = 0.1
		local ic = K.icon(b.icon, { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(16, 4), Parent = bt.root })
		K.text({ Text = b.name, TextSize = 11, FontFace = K.font.bold, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 1, -21), Size = UDim2.new(1, 0, 0, 15), Parent = bt.root })
		bt.root.MouseEnter:Connect(function()
			K.spin(ic, true)
		end)
		bt.root.MouseLeave:Connect(function()
			K.spin(ic, false)
		end)
		badges[b.id] = K.frame({ Size = UDim2.fromOffset(12, 12), Position = UDim2.new(1, -18, 0, 6), BackgroundColor3 = K.col.coral, Visible = false, ZIndex = 3, Parent = bt.root }, { K.corner(6) })
	end

	-- ── указатель на ближайшую цель ──────────────────────────────────────
	local beam: Beam? = nil
	local a0: Attachment? = nil
	local function pointer()
		local g = Client.nextGoal()
		local pad = g and Client.state.cash >= g.price and Factory.padOf(g.id)
		local hrp = Client.hrp()
		if not pad or not hrp or #Client.Config.Items.list < 1 then
			if beam then
				beam.Enabled = false
			end
			return
		end
		if not beam or not beam.Parent then
			a0 = K.new("Attachment", { Name = "NIGoal", Parent = hrp })
			beam = K.new("Beam", { Attachment0 = a0, FaceCamera = true, Width0 = 0.7, Width1 = 0.7, LightEmission = 1, Transparency = NumberSequence.new(0.35), Color = ColorSequence.new(K.col.mint), Segments = 2, Parent = hrp })
		end
		local b = beam :: Beam
		local at = pad:FindFirstChild("NIGoalEnd") or K.new("Attachment", { Name = "NIGoalEnd", Parent = pad })
		b.Attachment1 = at
		b.Enabled = true
	end

	local shown, target = 0, 0
	local function refresh()
		local s, st = Client.state, Client.stats
		target = s.cash
		gems.Text = Format.num(s.gems)
		rp.Text = Format.num(s.rp) .. (st.rp > 0 and "  +" .. Format.num(st.rp) .. "/с" or "")
		inc.Text = st.income > 0 and "производство " .. Format.cash(st.income) .. "/с" or "производство остановлено"
		local total = Client.stored()
		cap.Text = Format.num(total) .. " / " .. Format.num(st.capacity)
		cbar.set(total / st.capacity, total >= st.capacity * 0.98 and K.col.coral or K.col.mint)
		local y = 46
		for _, r in Config.Resources.list do
			local row = rows[r.id]
			local on = st.lines[r.id].built or (s.storage[r.id] or 0) >= 1
			row.f.Visible = on
			if on then
				row.f.Position = UDim2.fromOffset(14, y)
				row.n.Text = Format.num(s.storage[r.id] or 0)
				row.k.Text = s.settings.keep[r.id] and "копим" or ""
				y += 30
			end
		end
		eIcon.Position = UDim2.fromOffset(12, y + 4)
		eText.Position = UDim2.fromOffset(42, y + 2)
		ebar.root.Position = UDim2.fromOffset(42, y + 22)
		eText.Text = ("%s / %s МВт"):format(Format.num(st.demand), Format.num(st.supply)) .. (st.eff < 0.999 and st.supply > 0 and "  — дефицит!" or "")
		eText.TextColor3 = st.eff < 0.999 and st.demand > 0 and K.col.coral or K.col.text
		ebar.set(st.supply > 0 and st.demand / st.supply or 0, st.eff < 0.999 and K.col.coral or K.col.amber)
		sell.root.Position = UDim2.fromOffset(14, y + 38)
		res.Size = UDim2.fromOffset(250, y + 88)

		local g = Client.nextGoal()
		local owned = 0
		for _ in s.owned do
			owned += 1
		end
		emp.Text = ("Империя построена на %d%%  ·  объектов %d из %d"):format(owned / #Config.Items.list * 100, owned, #Config.Items.list)
		if g then
			gname.Text = "Цель: " .. g.name
			gcost.Text = g.price == 0 and "бесплатно" or Format.cash(g.price)
			gbar.set(g.price == 0 and 1 or s.cash / g.price)
		elseif owned < #Config.Items.list then
			gname.Text = "Цель: изучите новую технологию"
			gcost.Text = "ОИ"
			gbar.set(1, K.col.blue)
		else
			gname.Text = "Цель: престиж и новая корпорация"
			gcost.Text = Format.cash(Client.Economy.PRESTIGE_COST * (1 + s.prestige))
			gbar.set(s.cash / (Client.Economy.PRESTIGE_COST * (1 + s.prestige)))
		end
		-- метки на кнопках
		local canUp = false
		for _, u in Config.Upgrades.list do
			local l = s.up[u.id] or 0
			canUp = canUp or (l < Config.Upgrades.MAX and Config.Upgrades.cost(u.id, l) <= s.cash)
		end
		badges.upgrades.Visible = canUp and s.owned.iron_proc == true
		badges.build.Visible = g ~= nil and g.price <= s.cash
		local canR = false
		for _, t in Config.Tech.list do
			local ok = not s.tech[t.id] and s.rp >= t.cost
			for _, q in t.req do
				ok = ok and s.tech[q] == true
			end
			canR = canR or ok
		end
		badges.research.Visible = canR
		local q, claim = s.quests, s.daily.last ~= Config.Quests.day(Client.now())
		for i, idx in Config.Quests.pick(q.day) do
			local d = Config.Quests.pool[idx]
			claim = claim or (not q.claimed[tostring(i)] and (q.prog[d.stat] or 0) >= d.goals[q.stage or 1])
		end
		for _, c in s.contracts.active do
			claim = claim or (s.storage[c.res] or 0) >= c.n
		end
		badges.quests.Visible = claim
	end
	Client.on("tick", refresh)
	task.spawn(function()
		while true do
			task.wait(1 / 30)
			if math.abs(target - shown) > 0.5 then
				shown += (target - shown) * 0.22
				if math.abs(target - shown) < math.max(1, target * 0.001) then
					shown = target
				end
				cash.Text = Format.cash(shown)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if Client.state then
				pointer()
				local live = ReplicatedStorage:FindFirstChild("WorldState")
				local e = live and Config.Events.byId[live:GetAttribute("event") or ""]
				ev.Visible = e ~= nil
				if e and live then
					ev.BackgroundColor3 = e.color
					evt.Text = e.name .. "  ·  " .. Format.time((live:GetAttribute("eventEnd") or 0) - Client.serverTime())
				end
			end
		end
	end)
	Client.on("sold", function(v)
		cashScale.Scale = 1.14
		K.tween(cashScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		local t = K.text({ Text = "+" .. Format.cash(v.cash) .. (v.trade and "  биржа +25%" or ""), FontFace = K.font.black, TextSize = 20, TextColor3 = K.col.amber, TextStrokeTransparency = 0.6, Position = UDim2.fromOffset(84, 118), Size = UDim2.fromOffset(300, 24), Parent = gui })
		K.tween(t, 1.3, { Position = UDim2.fromOffset(84, 84), TextTransparency = 1, TextStrokeTransparency = 1 })
		task.delay(1.3, function()
			t:Destroy()
		end)
	end)
end
return H
