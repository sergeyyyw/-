-- Интеграционный тест клиента поверх живого сервера: интерфейс, рендер фабрики, все окна и кнопки.
-- Аргумент dump сохраняет итоговую сцену и интерфейс для рендера в Blender и браузере.
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local M = require("./mock") :: any
M.epoch = 1_800_000_000 // 86400 * 86400 + 3600
local out = process.args[1] == "dump" and process.args[2] or nil
local stage = process.args[3] or "full"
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
M.sources[s] = "return { Models = require(script.Parent.Models), C = require(script.Parent.Config), Mesh = require(script.Parent.MeshLibrary) }"
local L = M.runServer(s)
local C = L.C
local map = require("../tools/MapBuilder")({ Instance = M.Instance, Models = L.Models, World = C.World, Items = C.Items, Vector3 = M.R.Vector3, CFrame = M.R.CFrame, Color3 = M.R.Color3, Enum = M.R.Enum })
map.Parent = M.workspace
for _, n in { "BloomEffect", "ColorCorrectionEffect", "SunRaysEffect" } do
	M.Instance.new(n).Parent = M.svc("Lighting")
end
if process.args[1] == "nomesh" then
	M.meshDisabled = true
end
M.start(M.mount("src/server", M.svc("ServerScriptService"), "Server")["Main"], "server")
-- сосед с развитой фабрикой и игрок с сохранением нужной стадии
local function seed(id, frac, cash)
	local d = { v = 2, cash = cash, gems = 640, rp = 2400, owned = {}, up = {}, tech = {}, storage = {}, likes = 14, stats = { earned = cash * 3, produced = 0, sold = 0, built = 0, upgrades = 0, mined = 0, contracts = 0, launches = 3, playtime = 0 } }
	for i, it in C.Items.list do
		if i <= #C.Items.list * frac then
			d.owned[it.id] = true
		end
	end
	for i, u in C.Upgrades.list do
		d.up[u.id] = math.floor(15 * frac * (0.55 + 0.45 * (i % 3) / 2))
	end
	for i, t in C.Tech.list do
		if i <= #C.Tech.list * frac then
			d.tech[t.id] = true
		end
	end
	M.stores.NeonIndustries_v1 = M.stores.NeonIndustries_v1 or {}
	M.stores.NeonIndustries_v1["u" .. id] = { data = d }
end
if stage == "full" then
	seed(1, 1, 3.2e9)
elseif stage == "mid" then
	seed(1, 0.55, 184000)
end
seed(2, 0.8, 5e7)
seed(3, 0.35, 5e5)
local me = M.addPlayer("Neon", 1, true)
M.step(2)
local bob = M.addPlayer("Kira", 2)
M.addPlayer("Max", 3)
local cli = M.mount("src/client", me.PlayerScripts, "Client")
M.start(cli["Main"], "client")
M.game._p.Loaded = nil
local cam = M.workspace.CurrentCamera
local plot
local function look(from, to)
	cam.CFrame = M.CFrame.lookAt(from, to)
end
M.step(1)
plot = C.World.plots[me:GetAttribute("Plot")]
look(plot * M.R.Vector3.new(-70, 60, 110), plot.Position)
M.step(20, 1 / 20)
local gui = me.PlayerGui.NeonUI
ok(gui.Root:FindFirstChild("Cover") == nil, "экран загрузки исчез")
local fac = M.workspace:FindFirstChild("Factory" .. me:GetAttribute("Plot"))
ok(fac ~= nil, "фабрика отрисована")
if not fac then
	for i, e in M.errors do
		if i < 4 then
			print(e:sub(1, 1200))
		end
	end
	process.exit(1)
end
print("  деталей на фабрике: " .. (fac and #fac:GetDescendants() or 0), "мешей собрано: " .. (function() local n = 0 for _ in M.meshes do n += 1 end return n end)())
ok(#M.workspace.WorldVisuals:GetChildren() > 20, "мир отрисован: " .. #M.workspace.WorldVisuals:GetChildren())
if stage ~= "new" then
	ok(#M.workspace.Goods:GetChildren() > 10, "товар едет по лентам: " .. #M.workspace.Goods:GetChildren())
end

-- нажать все кнопки во всех окнах
local function buttons(root)
	local o = {}
	for _, x in root:GetDescendants() do
		if x:IsA("TextButton") then
			table.insert(o, x)
		end
	end
	return o
end
local function visible(x)
	while x and x ~= gui do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		end
		x = x.Parent
	end
	return true
end
local dead = {}
if not out then
	local dock
	local names = { "Стройка", "Улучшения", "Технологии", "Задания", "Магазин", "Телепорт", "Фабрики", "Настройки" }
	local function dockButton(n)
		for _, x in gui:GetDescendants() do
			if x:IsA("TextLabel") and x.Text == n and x.Parent:IsA("TextButton") and x.TextSize == 11 then
				return x.Parent
			end
		end
	end
	for _, n in names do
		local b = dockButton(n)
		ok(b, "кнопка " .. n)
		M.sig(b, "Activated"):Fire()
		M.step(1, 0.1)
		local open = 0
		for _, w in gui.Root:GetChildren() do
			if w:IsA("GuiObject") and w.ZIndex == 11 and w.Visible then
				open += 1
				local list = buttons(w)
				for _, x in list do
					if x.Parent and visible(x) and x:IsDescendantOf(gui) then
						ok(#M.sig(x, "Activated").h > 0, "кнопка без функции: " .. (x:FindFirstChildOfClass("TextLabel") and x:FindFirstChildOfClass("TextLabel").Text or x.Name))
						M.sig(x, "MouseEnter"):Fire()
						M.sig(x, "MouseButton1Down"):Fire(0, 0)
						M.sig(x, "Activated"):Fire()
						M.step(0.4, 0.1)
						if not w.Visible then
							M.sig(dockButton(n), "Activated"):Fire()
							M.step(0.4, 0.1)
						end
					end
				end
				ok(#list > (n == "Стройка" and 0 or 1), "в окне " .. n .. " есть кнопки: " .. #list)
			end
		end
		ok(open == 1, "открыто ровно одно окно: " .. n .. " " .. open)
		if open == 1 then
			M.sig(dockButton(n), "Activated"):Fire()
			M.step(0.5, 0.1)
		end
	end
	-- терминалы
	for _, a in M.svc("CollectionService"):GetTagged("NIProp") do
		if a:GetAttribute("Terminal") then
			M.sig(M.svc("ProximityPromptService"), "PromptTriggered"):Fire(a.Prompt, me)
			M.step(0.5, 0.1)
		end
	end
	-- полёт по карте: подгрузка и выгрузка
	for _, z in C.World.zones do
		look(z.pos + M.R.Vector3.new(0, 30, 0), z.pos + z.look * 60)
		M.step(3, 0.1)
	end
	look(plot * M.R.Vector3.new(-70, 60, 110), plot.Position)
	M.step(3, 0.1)
	-- покупки у соседа видны, пока он рядом
	M.invokeAs(bob, M.svc("ReplicatedStorage").Remotes.Action, "Upgrade", "value")
	-- события и ракета
	local live = M.svc("ReplicatedStorage").WorldState
	live:SetAttribute("launchAt", M.epoch + M.now)
	live:SetAttribute("rocket", "flying")
	M.step(4, 0.1)
	live:SetAttribute("rocket", "loading")
	M.step(430, 0.5)
	-- престиж: участок перестраивается
	M.invokeAs(me, M.svc("ReplicatedStorage").Remotes.Action, "Prestige")
	M.step(5, 0.1)
	-- низкое качество
	M.invokeAs(me, M.svc("ReplicatedStorage").Remotes.Action, "Buy", "generator")
	M.step(3, 0.1)
	-- выход соседа
	M.removePlayer(bob)
	M.step(3, 0.1)
end

-- ── выгрузка для рендера ─────────────────────────────────────────────────────
if out then
	local function v3(v)
		return { v.X, v.Y, v.Z }
	end
	local parts = {}
	local cams = {
		factory = { plot * M.R.Vector3.new(-84, 58, 112), plot * M.R.Vector3.new(4, -6, -8) },
		line = { plot * M.R.Vector3.new(-66, 17, 62), plot * M.R.Vector3.new(-14, 3, 22) },
		hub = { M.R.Vector3.new(70, 34, 104), M.R.Vector3.new(-8, 12, -10) },
		space = { M.R.Vector3.new(-104, 30, 296), M.R.Vector3.new(14, 34, 430) },
	}
	local pick = process.args[4]
	if cams[pick] then
		look(cams[pick][1], cams[pick][2])
		M.step(6, 1 / 20)
	end
	if pick == "ui" or pick == "hud" then
		local win = process.args[5]
		M.step(6, 0.1)
		if win then
			for _, x in gui:GetDescendants() do
				if x:IsA("TextLabel") and x.Text == win and x.Parent:IsA("TextButton") and x.TextSize == 11 then
					M.sig(x.Parent, "Activated"):Fire()
				end
			end
		end
		M.step(1, 0.1)
		if process.args[6] then
			for _, x in gui:GetDescendants() do
				if x:IsA("TextLabel") and x.Text == process.args[6] and x.Parent:IsA("TextButton") then
					M.sig(x.Parent, "Activated"):Fire()
				end
			end
			M.step(1, 0.1)
		end
	end
	local function dumpPart(p, rel)
		local x, y, z, a, b, c, d, e, f, g, h, i = p.CFrame:GetComponents()
		return { m = L.Models and p.ClassName == "MeshPart" and p.Name or nil, s = v3(p.Size), cf = { x, y, z, a, b, c, d, e, f, g, h, i }, c = { p.Color.R * 255, p.Color.G * 255, p.Color.B * 255 }, t = p.Transparency, mat = tostring(p.Material):match("([^%.]+)$"), sh = p.ClassName == "Part" and tostring(p.Shape):match("([^%.]+)$") or nil }
	end
	local function walk(x)
		for _, c in x:GetChildren() do
			if c:IsA("BasePart") and c.Transparency < 0.98 and c.Name ~= "HumanoidRootPart" and c.Name ~= "Head" then
				table.insert(parts, dumpPart(c))
			end
			walk(c)
		end
	end
	walk(M.workspace)
	local function ud(u)
		return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
	end
	local function ui(x)
		local o = { k = x.ClassName, n = x.Name, ch = {}, lo = 0 }
		for _, c in x:GetChildren() do
			local k = c.ClassName
			if k == "UICorner" then
				o.r = { c.CornerRadius.Scale, c.CornerRadius.Offset }
			elseif k == "UIStroke" then
				o.st = { c.Color:ToHex(), c.Thickness, c.Transparency }
			elseif k == "UIScale" then
				o.sc = c.Scale
			elseif k == "UIPadding" then
				o.pad = { c.PaddingLeft.Offset, c.PaddingTop.Offset, c.PaddingRight.Offset, c.PaddingBottom.Offset }
			elseif k == "UIListLayout" then
				o.list = { tostring(c.FillDirection):match("([^%.]+)$"), c.Padding.Offset, tostring(c.HorizontalAlignment):match("([^%.]+)$"), tostring(c.VerticalAlignment):match("([^%.]+)$") }
			elseif k == "UIGridLayout" then
				o.grid = { c.CellSize.X.Offset, c.CellSize.Y.Offset, c.CellPadding.X.Offset }
			elseif k == "UIGradient" then
				local g = {}
				for _, kp in c.Color.Keypoints do
					table.insert(g, { kp.Time, kp.Value:ToHex() })
				end
				o.gr = { g, c.Rotation }
			elseif c:IsA("GuiObject") then
				table.insert(o.ch, ui(c))
			elseif c:IsA("BasePart") and x.ClassName == "ViewportFrame" then
				o.parts = o.parts or {}
				table.insert(o.parts, dumpPart(c))
			elseif k == "Folder" and x.ClassName == "ViewportFrame" then
				o.parts = o.parts or {}
				for _, q in c:GetChildren() do
					if q:IsA("BasePart") then
						table.insert(o.parts, dumpPart(q))
					end
				end
			end
		end
		if x:IsA("GuiObject") then
			o.pos, o.size, o.a = ud(x.Position), ud(x.Size), { x.AnchorPoint.X, x.AnchorPoint.Y }
			o.bg, o.bt, o.v, o.z, o.rot, o.lo = x.BackgroundColor3:ToHex(), x.BackgroundTransparency, x.Visible, x.ZIndex, x.Rotation, x.LayoutOrder
			o.clip = x.ClipsDescendants
		end
		if x:IsA("TextLabel") then
			o.t, o.ts, o.tc, o.ta, o.tt = x.Text, x.TextSize, x.TextColor3:ToHex(), tostring(x.TextXAlignment):match("([^%.]+)$"), x.TextTransparency
			o.ty, o.wrap, o.w = tostring(x.TextYAlignment):match("([^%.]+)$"), x.TextWrapped, tostring(x.FontFace.Weight):match("([^%.]+)$")
			o.ff = x.FontFace.Family
		end
		if x:IsA("ViewportFrame") and x.CurrentCamera then
			local cf = x.CurrentCamera.CFrame
			o.cam = { v3(cf.Position), v3(cf.Position + cf.LookVector) }
		end
		return o
	end
	fs.writeFile(out, serde.encode("json", { parts = parts, cam = { v3(cam.CFrame.Position), v3(cam.CFrame.Position + cam.CFrame.LookVector) }, ui = (pick == "ui" or pick == "hud") and ui(gui) or nil }))
	print("сцена:", #parts, "деталей")
end
local seen = {}
for _, e in M.errors do
	local k = e:sub(1, 160)
	if not seen[k] then
		seen[k] = true
		print("ОШИБКА: " .. e:sub(1, 900))
	end
end
for _, w in M.warnings do
	if not seen[w] then
		seen[w] = true
		print("warn: " .. w)
	end
end
local un = {}
for k in M.unimplemented do
	table.insert(un, k)
end
print("не имитируется: " .. table.concat(un, ", "))
print(("клиент: %d проверок пройдено, %d провалено, ошибок выполнения %d"):format(passed, fails, #M.errors))
process.exit((fails > 0 or #M.errors > 0) and 1 or 0)
