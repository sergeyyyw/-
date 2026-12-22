--!nonstrict
-- Визуал фабрик: станки, ленты с товаром, уровни улучшений, роботы, сектора. Всё строится на клиенте по PlotState,
-- поэтому сервер не тратит сеть и физику на детали, а дальние фабрики просто выгружаются.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Format = require(Shared.Format)
local Client = require(script.Parent.Client)
local Animator = require(script.Parent.Animator)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local Items, World, Up, Cos, Res = Config.Items, Config.World, Config.Upgrades, Config.Cosmetics, Config.Resources

local F = {}
F.near = {} :: { [number]: boolean }
local OFF = Color3.fromRGB(44, 48, 60)
local HIDDEN = CFrame.new(0, -120, 0) -- под водой, но выше FallenPartsDestroyHeight
local TIER = { Color3.fromRGB(55, 245, 197), Color3.fromRGB(90, 170, 255), Color3.fromRGB(255, 194, 75) }

type Flow = { d: number, stage: number, parts: { { p: BasePart, off: CFrame } } }
type Line = { id: string, pts: { Vector3 }, len: number, mid: number, flow: { Flow }, acc: number, marks: { BasePart }, phase: number, loop: Sound?, sign: BillboardGui?, speed: number }
type View = {
	i: number, cf: CFrame, st: Instance, folder: Folder, h: { [string]: { Rig.Handle } }, lines: { [string]: Line }, conns: { RBXScriptConnection }, debris: { [string]: { Instance } },
	bars: { { BasePart } }, pips: { { ps: { BasePart }, up: string } }, gauges: { { p: BasePart, y: number } }, robots: { any }, skin: Rig.Theme, belt: Rig.Theme, fx: string?, live: boolean,
}
local views: { [number]: View } = {}

local function neonPart(parent: Instance, size: Vector3, cf: CFrame, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

function F.themeOf(st: Instance): (Rig.Theme, Rig.Theme, Rig.Theme, string?)
	local function c(slot: string): any
		return Cos.byId[st:GetAttribute("eq_" .. slot) or ""] or Cos.byId[(Cos.defaults :: any)[slot]]
	end
	local skin, belt, base = table.clone(c("skin").c or {}), c("belt"), c("base")
	skin.neon = belt.c.neon
	return skin, { neon = belt.c.neon, hull = skin.hull, dark = skin.dark, steel = skin.steel }, base.c, belt.fx
end
local function resTheme(base: Rig.Theme, line: string?): Rig.Theme
	if not line then
		return base
	end
	local t = table.clone(base)
	t.res = Res.byId[line].color
	t.resA, t.resB = Res.byId.iron.color, Res.byId.copper.color
	if line == "alloy" then
		t.core = Res.byId.alloy.color
	end
	return t
end

-- ── уровни улучшений ───────────────────────────────────────────────────────
local function level(v: View, id: string): any
	return v.st:GetAttribute("up_" .. id) or 0
end
local function refreshLevels(v: View)
	for u, col in v.bars do
		local def = Up.list[u]
		local l = level(v, def.id)
		for k, p in col do
			local on = k <= l
			p.Color = on and def.color or OFF
			p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
	for _, x in v.pips do
		local l = level(v, x.up)
		local tier = Up.tier(l)
		local n = l == 0 and 0 or (l - 1) % 5 + 1
		for k, p in x.ps do
			-- пять огней: заполняются на каждой ступени заново, цвет показывает ступень
			local on = k <= n
			p.Color = on and TIER[math.max(tier, 1)] or tier > 1 and TIER[tier - 1] or OFF
			p.Material = (on or tier > 1) and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
end
local function buildCore(v: View)
	local cf = v.cf * CFrame.new(World.CORE)
	local n = #Up.list
	for u = 1, n do
		local col = {}
		local a = CFrame.Angles(0, math.rad((u - 1) * 360 / n), 0) * CFrame.new(5.4, 0, 0)
		for k = 1, Up.MAX do
			table.insert(col, neonPart(v.folder, Vector3.new(1.1, 0.36, 1.1), cf * a * CFrame.new(0, 1.6 + k * 0.5, 0), OFF))
		end
		v.bars[u] = col :: any
	end
end
local PIP_UP: { [string]: string } = { extractor = "production", processor = "production", arm = "automation", sorter = "value", storage = "storage", lab = "energy" }
local function addPips(v: View, it: any, cf: CFrame, parent: Instance)
	local pt = Models[it.model].pts.pips
	if not pt then
		return
	end
	local ps = {}
	for k = 1, 5 do
		local p = neonPart(parent, Vector3.new(0.36, 0.36, 0.2), cf * CFrame.new(pt + Vector3.new((k - 3) * 0.55, 0, 0.12)), OFF)
		table.insert(ps, p)
	end
	table.insert(v.pips, { ps = ps, up = PIP_UP[it.kind] or "energy" })
end

-- ── лента и товар ──────────────────────────────────────────────────────────
local function newFlow(v: View, L: Line, d: number, stage: number): Flow
	local f: Flow = { d = d, stage = 0, parts = {} }
	F.setStage(v, L, f, stage)
	return f
end
local pool: { [string]: { { { p: BasePart, off: CFrame } } } } = {}
local Mesh = require(Shared.MeshLibrary)
local templates: { [string]: { { p: BasePart, off: CFrame } } } = {}
local function template(line: string, stage: number): { { p: BasePart, off: CFrame } }?
	local r = Res.byId[line]
	local name = stage == 1 and r.raw or r.item
	local key = name .. line
	if templates[key] == nil then
		templates[key] = {} -- пока грузится — пусто
		task.spawn(function()
			local o = {}
			local th = resTheme({}, line)
			for _, d in Models[name].parts do
				local p = Mesh.get(d):Clone()
				Rig.style(p, d.r, name, th)
				if d.r == "res" and line == "crystal" or d.r == "res" and line == "quantum" then
					p.Material = Enum.Material.Neon
				end
				p.CastShadow = false
				table.insert(o, { p = p, off = CFrame.new(d.o) })
			end
			templates[key] = o
		end)
	end
	local t = templates[key]
	return #t > 0 and t or nil
end
local function release(line: string, f: Flow)
	if f.stage == 0 then
		return
	end
	local key = line .. f.stage
	pool[key] = pool[key] or {}
	if #pool[key] < 30 then
		for _, x in f.parts do
			x.p.CFrame = HIDDEN
		end
		table.insert(pool[key], f.parts)
	else
		for _, x in f.parts do
			x.p:Destroy()
		end
	end
	f.parts, f.stage = {}, 0
end
local flowFolder = Instance.new("Folder")
flowFolder.Name = "Goods"
function F.setStage(_v: View, L: Line, f: Flow, stage: number)
	release(L.id, f)
	local key = L.id .. stage
	local free = pool[key]
	if free and #free > 0 then
		f.parts = table.remove(free) :: any
	else
		local t = template(L.id, stage)
		if not t then
			return
		end
		for _, x in t do
			local p = x.p:Clone()
			p.Parent = flowFolder
			table.insert(f.parts, { p = p, off = x.off })
		end
	end
	f.stage = stage
end
local function buildBelt(v: View, line: string)
	local list: { Rig.Handle } = {}
	for _, s in Layout.segments(line) do
		local d = s.b - s.a
		local L = d.Magnitude
		local n = math.max(1, math.floor(L / 8 + 0.5))
		local rot = CFrame.Angles(0, math.atan2(-d.Z, d.X), 0)
		for k = 1, n do
			local at = s.a + d * ((k - 0.5) / n)
			table.insert(list, Rig.build("conveyor", v.cf * CFrame.new(at) * rot, { parent = v.folder, theme = v.belt, scale = Vector3.new(L / n / 8, 1, 1), light = false }))
		end
	end
	local z = Items.lineById[line].z
	table.insert(list, Rig.build("conveyor_joint", v.cf * CFrame.new(Items.TRUNK_X, 0, z), { parent = v.folder, theme = v.belt, light = false }))
	return list
end
local STALL = { full = "СКЛАД ПОЛОН", input = "НЕТ СЫРЬЯ", power = "НЕТ ЭНЕРГИИ" }
local function refreshLine(v: View, id: string)
	local L = v.lines[id]
	if not L then
		return
	end
	local stall = v.st:GetAttribute("stall_" .. id) or ""
	local run = stall == "" and (v.st:GetAttribute("rate_" .. id) or 0) > 0
	local k = run and 1 + level(v, "production") * 0.08 or 0
	for _, suffix in { "_ext", "_proc", "_arm", "_sorter" } do
		local list: { Rig.Handle } = v.h[id .. suffix] or {} :: any
		for _, h in list do
			h.target = k
			for _, e in h.fx do
				e.Enabled = run
			end
		end
	end
	if L.loop then
		L.loop.Playing = run
	end
	if L.sign then
		L.sign.Enabled = stall ~= "";
		(L.sign:FindFirstChild("T") :: TextLabel).Text = STALL[stall] or ""
	end
end
local function startLine(v: View, id: string)
	if v.lines[id] or not v.h[id .. "_proc"] or not v.h[id .. "_belt"] or not v.h[id .. "_ext"] then
		return
	end
	local pts, len, mid = Layout.path(id)
	local L: Line = { id = id, pts = pts, len = len, mid = mid, flow = {}, acc = 0, marks = {}, phase = 0, loop = nil, sign = nil, speed = 0 }
	for _ = 1, math.floor(len / 10) do
		table.insert(L.marks, neonPart(v.folder, Vector3.new(0.3, 0.06, 2.4), HIDDEN, v.belt.neon))
	end
	local proc = v.h[id .. "_proc"][1]
	if v.live then
		L.loop = Sfx.loop("machine", proc.root)
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 28)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 18, 0)
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.AlwaysOnTop = true
	bb.Enabled = false
	local t = Instance.new("TextLabel")
	t.Name = "T"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(255, 92, 122)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	t.TextSize = 14
	t.Text = ""
	local uc = Instance.new("UICorner")
	uc.CornerRadius = UDim.new(0, 8)
	uc.Parent = t
	t.Parent = bb
	bb.Parent = proc.root
	L.sign = bb
	v.lines[id] = L
	refreshLine(v, id)
end

local function updateLines(v: View, dt: number, P: { BasePart }, C: { CFrame }, eye: Vector3)
	local dist = (v.cf.Position - eye).Magnitude
	local low = Client.quality == "low"
	if dist > (low and 170 or 300) then
		return
	end
	local cap = low and 8 or 24
	local hue = os.clock() * 0.15 % 1
	for id, L in v.lines do
		local travel, rate = v.st:GetAttribute("travel_" .. id) or 9, v.st:GetAttribute("rate_" .. id) or 0
		local run = (v.st:GetAttribute("stall_" .. id) or "") == "" and rate > 0
		L.speed += ((run and travel or 0) - L.speed) * math.min(1, dt * 3)
		if L.speed > 0.05 then
			L.phase = (L.phase + L.speed * dt) % 10
			for i, m in L.marks do
				local at, dir = Layout.at(L.pts, ((i - 1) * 10 + L.phase) % L.len)
				local inside = math.abs(at.X - Items.PROC_X) < 5.6 and dir.X > 0.5
				table.insert(P, m)
				table.insert(C, inside and HIDDEN or v.cf * CFrame.new(at + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, math.atan2(-dir.Z, dir.X), 0))
				if v.fx == "rainbow" then
					m.Color = Color3.fromHSV((hue + i * 0.05) % 1, 0.75, 1)
				end
			end
			-- Плотность товара на ленте следует за реальным выпуском, но не чаще раза в 3 студа
			local gap = math.max(3, L.len / cap, travel / math.max(rate, 0.01))
			L.acc += L.speed * dt
			if L.acc >= gap then
				L.acc = L.acc % gap
				local f = newFlow(v, L, 0, 1)
				if f.stage > 0 then
					table.insert(L.flow, f)
				end
			end
			for i = #L.flow, 1, -1 do
				local f = L.flow[i]
				f.d += L.speed * dt
				if f.stage == 1 and f.d >= L.mid then
					F.setStage(v, L, f, 2)
				end
				if f.d >= L.len then
					release(id, f)
					table.remove(L.flow, i)
				else
					local at, dir = Layout.at(L.pts, f.d)
					local cf = v.cf * CFrame.new(at) * CFrame.Angles(0, math.atan2(-dir.Z, dir.X), 0)
					for _, x in f.parts do
						table.insert(P, x.p)
						table.insert(C, cf * x.off)
					end
				end
			end
		end
	end
end

-- ── роботы ─────────────────────────────────────────────────────────────────
local ROUTE = { Vector3.new(-28, 0, 64), Vector3.new(8, 0, 67), Vector3.new(38, 0, 67), Vector3.new(38, 0, 48), Vector3.new(4, 0, 48), Vector3.new(-20, 0, 50) }
local function refreshRobots(v: View)
	local want = v.st:GetAttribute("Robots") or 0
	local c = Cos.byId[v.st:GetAttribute("eq_robot") or ""] or Cos.byId.bot_std
	for i = #v.robots, 1, -1 do
		if i > want or v.robots[i].model ~= c.model then
			Rig.destroy(v.robots[i].h)
			v.robots[i].crate:Destroy()
			table.remove(v.robots, i)
		end
	end
	for i = #v.robots + 1, want do
		local h = Rig.build(c.model, v.cf * CFrame.new(ROUTE[1]), { parent = v.folder, theme = v.skin, light = false })
		h.moving = true
		local crate = neonPart(v.folder, Vector3.new(1.3, 1, 1.3), HIDDEN, Color3.fromRGB(240, 138, 44))
		crate.Material = Enum.Material.SmoothPlastic
		table.insert(v.robots, { h = h, d = (i - 1) * 34, model = c.model, crate = crate })
	end
end
local routeLen = 0
for i, p in ROUTE do
	routeLen += (ROUTE[i % #ROUTE + 1] - p).Magnitude
end
local function routeAt(d: number): (Vector3, Vector3)
	d = d % routeLen
	for i, p in ROUTE do
		local q = ROUTE[i % #ROUTE + 1]
		local m = (q - p).Magnitude
		if d < m then
			return p:Lerp(q, d / m), (q - p).Unit
		end
		d -= m
	end
	return ROUTE[1], Vector3.zAxis
end
local function updateRobots(v: View, dt: number, P: { BasePart }, C: { CFrame })
	local sp = 7 * (1 + level(v, "robots") * 0.12)
	for _, r in v.robots do
		r.d += sp * dt
		local at, dir = routeAt(r.d)
		local ahead, dir2 = routeAt(r.d + 2)
		local face = (dir + dir2)
		local cf = v.cf * CFrame.lookAt(at, at - (face.Magnitude > 0.1 and face or dir)) -- лицо модели смотрит в +Z
		r.h.cf = r.h.cf:Lerp(cf, math.min(1, dt * 8))
		r.h.speed = sp / 4
		table.insert(P, r.crate)
		-- от склада к офису робот несёт ящик, обратно едет налегке
		table.insert(C, ahead.Z > 60 and at.X > 4 and r.h.cf * CFrame.new(0, 2.1, 1.7) or HIDDEN)
	end
end

-- ── загрузка участка ───────────────────────────────────────────────────────
local function rise(v: View, h: Rig.Handle, it: any)
	-- Постройка поднимается из земли, в конце — вспышка
	local final = h.cf
	local depth = 14
	h.moving = true
	h.cf = final * CFrame.new(0, -depth, 0)
	local t = 0
	while t < 1.1 and not h.dead do
		t += task.wait()
		local k = 1 - (1 - math.min(1, t / 1.1)) ^ 3
		h.cf = final * CFrame.new(0, -depth * (1 - k), 0)
	end
	h.cf = final
	task.wait(0.1)
	if h.dead then
		return
	end
	-- у статичных моделей нет узлов, ставим их на место вручную
	local P, C = {}, {}
	Rig.pose(h, P, C, true)
	Workspace:BulkMoveTo(P, C, Enum.BulkMoveMode.FireCFrameChanged)
	h.moving = false
	Fx.ring(final.Position + Vector3.new(0, 0.6, 0), 13, v.belt.neon)
	Fx.burst("dust", final.Position + Vector3.new(0, 1, 0), 24)
	Sfx.play("build", h.root)
	if #h.joints == 0 then
		Rig.live[h] = nil
	end
	addPips(v, it, final, v.folder)
	refreshLevels(v)
end
local function refreshSectors(v: View)
	local _, _, base = F.themeOf(v.st)
	local items = v.st:FindFirstChild("Items") :: Instance
	for id, b in Items.sectors do
		local owned = id == "a" or items:FindFirstChild("sector_" .. id) ~= nil
		for _, f in CollectionService:GetTagged("NIFloor") do
			if f:GetAttribute("Plot") == v.i and f:GetAttribute("Sector") == id and f:IsA("BasePart") then
				f.Color = owned and base.floor or Color3.fromRGB(62, 50, 46)
				f.Material = owned and Enum.Material.Concrete or Enum.Material.CorrodedMetal
			end
		end
		if owned and v.debris[id] then
			for _, x in v.debris[id] do
				x:Destroy()
			end
			v.debris[id] = nil :: any
		elseif not owned and not v.debris[id] then
			local list: { Instance } = {}
			local z = (b[1] + b[2]) / 2
			for k = 1, 4 do
				local h = Rig.build("debris", v.cf * CFrame.new(-66 + k * 27, 0, z + (k % 2 * 12 - 6)) * CFrame.Angles(0, k * 2.1, 0), { parent = v.folder, light = false })
				table.insert(list, h.folder)
			end
			local wall = neonPart(v.folder, Vector3.new(World.PLOT_W, 7, 0.3), v.cf * CFrame.new(0, 3.6, b[2] - 0.5), Color3.fromRGB(255, 92, 122))
			wall.Material = Enum.Material.ForceField
			wall.Transparency = 0.2
			table.insert(list, wall)
			v.debris[id] = list
		end
	end
end
local function addItem(v: View, id: string, fresh: boolean)
	local it = Items.byId[id]
	if not it or v.h[id] then
		return
	end
	if it.kind == "belt" then
		v.h[id] = buildBelt(v, it.line :: string)
		if fresh then
			Sfx.play("build", v.h[id][1].root)
			for _, h in v.h[id] do
				Fx.burst("spark", h.cf.Position + Vector3.new(0, 3, 0), 5)
			end
		end
	elseif it.kind == "sector" then
		if fresh then
			local b = Items.sectors[id:sub(-1)]
			for k = -2, 2 do
				Fx.burst("dust", v.cf * Vector3.new(k * 26, 2, (b[1] + b[2]) / 2), 40)
			end
			Fx.ring(v.cf * Vector3.new(0, 1, (b[1] + b[2]) / 2), 60, v.belt.neon, 1.4)
		end
		refreshSectors(v)
	elseif it.kind ~= "robot" and it.model then
		local cf = Layout.itemCFrame(v.cf, it)
		local h: Rig.Handle
		h = Rig.build(it.model, cf, {
			parent = v.folder, theme = resTheme(v.skin, it.line), light = Client.quality ~= "low", fx = Fx.emitter,
			done = function(h2)
				if fresh then
					rise(v, h2, it)
				end
			end,
		})
		v.h[id] = { h }
		if fresh then
			h.cf = cf * CFrame.new(0, -14, 0)
		else
			addPips(v, it, cf, v.folder)
		end
		if it.kind == "storage" then
			for k = 1, 3 do
				local pt = Models.warehouse.pts["gauge" .. k]
				table.insert(v.gauges, { p = neonPart(v.folder, Vector3.new(0.9, 0.1, 0.16), cf * CFrame.new(pt), v.belt.neon), y = pt.Y })
			end
		elseif id == "reactor" or id == "quantum_gen" then
			if v.live then
				Sfx.loop("reactor", h.root)
			end
		end
	end
	if it.line then
		startLine(v, it.line)
		refreshLine(v, it.line)
	end
	refreshLevels(v)
end
local function refreshFill(v: View)
	local fill = v.st:GetAttribute("Fill") or 0
	local base = v.h.warehouse and v.h.warehouse[1]
	if not base then
		return
	end
	for k, g in v.gauges do
		local x = math.clamp(fill * 3 - (k - 1), 0, 1)
		local hgt = 0.1 + 8.5 * x
		local pt = Models.warehouse.pts["gauge" .. k]
		TweenService:Create(g.p, TweenInfo.new(0.8), {
			Size = Vector3.new(0.9, hgt, 0.16), CFrame = Layout.itemCFrame(v.cf, Items.byId.warehouse) * CFrame.new(pt + Vector3.new(0, hgt / 2, 0.06)),
			Color = fill > 0.97 and Color3.fromRGB(255, 92, 122) or v.belt.neon,
		}):Play()
	end
end
local function unload(v: View)
	views[v.i] = nil
	F.near[v.i] = nil
	for _, c in v.conns do
		c:Disconnect()
	end
	for _, l in v.h do
		for _, h in l do
			Rig.destroy(h)
		end
	end
	for _, r in v.robots do
		Rig.destroy(r.h)
	end
	for id, L in v.lines do
		for _, f in L.flow do
			release(id, f)
		end
	end
	v.folder:Destroy()
end
local function load(i: number)
	local st = ReplicatedStorage.PlotState:FindFirstChild("Plot" .. i)
	if not st or views[i] or (st:GetAttribute("Owner") or 0) == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Factory" .. i
	folder.Parent = Workspace
	local skin, belt, _, fx = F.themeOf(st)
	local v: View = { i = i, cf = World.plots[i], st = st, folder = folder, h = {}, lines = {}, conns = {}, debris = {}, bars = {}, pips = {}, gauges = {}, robots = {}, skin = skin, belt = belt, fx = fx, live = true }
	views[i] = v
	F.near[i] = true
	buildCore(v)
	refreshSectors(v)
	local items = st:WaitForChild("Items")
	for _, c in items:GetChildren() do
		addItem(v, c.Name, false)
	end
	refreshRobots(v)
	refreshFill(v)
	refreshLevels(v)
	table.insert(v.conns, items.ChildAdded:Connect(function(c)
		addItem(v, c.Name, true)
	end))
	table.insert(v.conns, items.ChildRemoved:Connect(function()
		-- Престиж или уход владельца: перестраиваем участок целиком
		if views[i] == v then
			unload(v)
			task.delay(0.5, load, i)
		end
	end))
	table.insert(v.conns, st.AttributeChanged:Connect(function(a)
		if a:match("^up_") then
			refreshLevels(v)
		elseif a:match("^stall_") or a:match("^rate_") then
			refreshLine(v, (a:gsub("^%a+_", "")))
		elseif a == "Fill" then
			refreshFill(v)
		elseif a == "Robots" or a == "eq_robot" then
			refreshRobots(v)
		elseif a == "eq_skin" or a == "eq_belt" then
			local s2, b2, _, fx2 = F.themeOf(st)
			v.skin, v.belt, v.fx = s2, b2, fx2
			for id, l in v.h do
				local it = Items.byId[id]
				for _, h in l do
					Rig.recolor(h, it.kind == "belt" and b2 or resTheme(s2, it.line))
				end
			end
			for _, r in v.robots do
				Rig.recolor(r.h, s2)
			end
			for _, L in v.lines do
				for _, m in L.marks do
					m.Color = b2.neon
				end
			end
		elseif a == "eq_base" then
			refreshSectors(v)
		end
	end))
end

-- ── площадки покупки ───────────────────────────────────────────────────────
local pads: { [Instance]: { h: Rig.Handle, bb: BillboardGui, price: TextLabel, item: any } } = {}
local function addPad(p: Instance)
	if not p:IsA("BasePart") or p:GetAttribute("Plot") ~= Client.player:GetAttribute("Plot") then
		return
	end
	local it = Items.byId[p:GetAttribute("Item") :: string]
	local h = Rig.build("pad", CFrame.new(p.Position - Vector3.new(0, 2.4, 0)), { parent = Workspace, light = false })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(190, 52)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	local function label(y: number, hgt: number, size: number, txt: string, w: Enum.FontWeight): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(0, y)
		t.Size = UDim2.new(1, 0, 0, hgt)
		t.TextSize = size
		t.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", w)
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.4
		t.Text = txt
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.Parent = bb
		return t
	end
	label(0, 24, 15, it.name, Enum.FontWeight.Bold)
	local price = label(24, 26, 20, it.price == 0 and "БЕСПЛАТНО" or Format.cash(it.price), Enum.FontWeight.ExtraBold)
	bb.Adornee = p
	bb.Parent = p
	pads[p] = { h = h, bb = bb, price = price, item = it }
	F.refreshPads()
end
function F.refreshPads()
	if not Client.state then
		return
	end
	for _, x in pads do
		local can = Client.state.cash >= x.item.price
		local col = can and Color3.fromRGB(55, 245, 197) or Color3.fromRGB(255, 92, 122)
		if x.h.theme.neon ~= col then
			x.price.TextColor3 = col
			Rig.recolor(x.h, { neon = col })
		end
	end
end
function F.padOf(id: string): BasePart?
	for p, x in pads do
		if x.item.id == id then
			return p :: BasePart
		end
	end
	return nil
end

function F.start()
	flowFolder.Parent = Workspace
	table.insert(Animator.extra, function(dt, P, C, eye)
		for _, v in views do
			updateLines(v, dt, P, C, eye)
			updateRobots(v, dt, P, C)
		end
	end)
	for _, p in CollectionService:GetTagged("NIPad") do
		addPad(p)
	end
	CollectionService:GetInstanceAddedSignal("NIPad"):Connect(addPad)
	CollectionService:GetInstanceRemovedSignal("NIPad"):Connect(function(p)
		if pads[p] then
			Rig.destroy(pads[p].h)
			pads[p] = nil
		end
	end)
	Client.on("tick", F.refreshPads)
	Client.player:GetAttributeChangedSignal("Plot"):Connect(function()
		for _, p in CollectionService:GetTagged("NIPad") do
			if not pads[p] then
				addPad(p)
			end
		end
	end)
	task.spawn(function()
		local root = ReplicatedStorage:WaitForChild("PlotState")
		while true do
			local eye = Workspace.CurrentCamera.CFrame.Position
			local range = Client.quality == "low" and 230 or 430
			for i, cf in World.plots do
				local st = root:FindFirstChild("Plot" .. i)
				local on = st and (st:GetAttribute("Owner") or 0) ~= 0
				local d = (cf.Position - eye).Magnitude
				local v = views[i]
				if v and (not on or d > range + 60) then
					unload(v)
				elseif not v and on and d < range then
					load(i)
				end
			end
			task.wait(0.5)
		end
	end)
end
F.views = views
return F
