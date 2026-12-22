--!nonstrict
-- Мир: модели карты с подгрузкой по расстоянию, смена дня и ночи, табло, транспорт, ракета, жилы, метеориты.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Format = require(Shared.Format)
local Client = require(script.Parent.Client)
local Animator = require(script.Parent.Animator)
local Factory = require(script.Parent.FactoryRenderer)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local World, Res = Config.World, Config.Resources
local W = {}
local folder = Instance.new("Folder")
folder.Name = "WorldVisuals"

type Prop = { a: BasePart, range: number, h: Rig.Handle?, gui: SurfaceGui? }
local props: { [Instance]: Prop } = {}
local RANGE: { [string]: number } = { fence = 230, bench = 220, lamp = 380, tree = 380, container = 420, upgrade_core = 300, kiosk = 300, gate = 480, bridge = 700 }
local BOLD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)

local function plotState(i: any): any
	local r = ReplicatedStorage:FindFirstChild("PlotState")
	return r and r:FindFirstChild("Plot" .. i)
end
local function themeFor(a: Instance): Rig.Theme
	local t: Rig.Theme = {}
	local res = a:GetAttribute("Res")
	if type(res) == "string" then
		t.res = Res.byId[res].color
	end
	local plot = a:GetAttribute("Plot")
	local st = type(plot) == "number" and plotState(plot)
	if st and (st:GetAttribute("Owner") or 0) ~= 0 then
		local skin, _, base = Factory.themeOf(st)
		t = table.clone(skin)
		t.neon = base.line
	elseif st then
		t.neon = Color3.fromRGB(92, 98, 116) -- участок свободен: неон погашен
	end
	return t
end

-- ── табло ──────────────────────────────────────────────────────────────────
local function text(parent: Instance, pos: UDim2, size: UDim2, px: number, txt: string, color: Color3?, align: Enum.TextXAlignment?, font: Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = pos, size
	t.FontFace = font or BOLD
	t.TextSize = px
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextXAlignment = align or Enum.TextXAlignment.Center
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = txt
	t.Parent = parent
	return t
end
local function surface(h: Rig.Handle, model: string, w: number, ht: number, scale: number): SurfaceGui
	local pt = Models[model].pts.sign
	local p = Instance.new("Part")
	p.Name = "Screen"
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(w, ht, 0.1) * scale
	p.CFrame = h.cf * CFrame.new((pt + Vector3.new(0, 0, 0.1)) * scale)
	p.Parent = h.folder
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back -- +Z
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 32 / scale
	g.LightInfluence = 0
	g.Brightness = 1.6
	g.Parent = p
	return g
end
local TITLES = { cash = "КРУПНЕЙШИЕ КОРПОРАЦИИ", rating = "ЛУЧШИЕ ФАБРИКИ", rocket = "ПОКОРИТЕЛИ ОРБИТЫ", event = "СОБЫТИЯ", cargo = "ЗАГРУЗКА РАКЕТЫ" }
local function boardRows(kind: string): { { string } }
	local live = ReplicatedStorage:FindFirstChild("WorldState")
	local rows = {}
	if not live then
		return rows
	end
	if kind == "event" then
		local e = Config.Events.byId[live:GetAttribute("event") or ""]
		if e then
			table.insert(rows, { e.name, Format.time((live:GetAttribute("eventEnd") or 0) - Client.serverTime()) })
			table.insert(rows, { e.desc, "" })
		else
			table.insert(rows, { "Сейчас спокойно", "" })
			table.insert(rows, { "Следующее событие уже скоро", "" })
		end
		table.insert(rows, { "", "" })
		table.insert(rows, { "Запусков на всех серверах", Format.num(live:GetAttribute("globalLaunches") or 0) })
		table.insert(rows, { "До бонуса +" .. ((Client.state and Client.state.globalTier or 0) + 1) * 2 .. "% всем", Format.num(live:GetAttribute("globalNext") or 10) })
	elseif kind == "cargo" then
		for _, r in Res.list do
			local n = live:GetAttribute("need_" .. r.id)
			if n then
				table.insert(rows, { r.name, Format.num(live:GetAttribute("have_" .. r.id) or 0) .. " / " .. Format.num(n) })
			end
		end
		if live:GetAttribute("rocket") ~= "loading" then
			rows = { { "СТАРТ!", "" } }
		end
	else
		local ok, data = pcall(function()
			return HttpService:JSONDecode(live:GetAttribute("board_" .. kind) or "[]")
		end)
		for i, e in ok and data or {} do
			if i <= 8 then
				table.insert(rows, { i .. ".  " .. e.n, kind == "cash" and Format.cash(e.v) or kind == "rating" and string.format("%.1f", e.v / 10) or Format.num(e.v) })
			end
		end
	end
	return rows
end
local function drawBoard(p: Prop)
	local g, kind = p.gui, p.a:GetAttribute("Board") :: string
	if not g then
		return
	end
	g:ClearAllChildren()
	text(g, UDim2.fromOffset(24, 16), UDim2.new(1, -48, 0, 60), 40, TITLES[kind], Color3.fromRGB(55, 245, 197), Enum.TextXAlignment.Left, HEAVY)
	for i, r in boardRows(kind) do
		local y = 34 + i * 42
		text(g, UDim2.fromOffset(28, y), UDim2.new(0.68, 0, 0, 40), 27, r[1], i <= 3 and Color3.new(1, 1, 1) or Color3.fromRGB(170, 180, 200), Enum.TextXAlignment.Left)
		text(g, UDim2.new(0.68, 0, 0, y), UDim2.new(0.32, -28, 0, 40), 27, r[2], Color3.fromRGB(255, 194, 75), Enum.TextXAlignment.Right)
	end
end
local function drawGate(p: Prop)
	local g = p.gui
	local st = plotState(p.a:GetAttribute("Plot") :: number)
	if not g or not st then
		return
	end
	g:ClearAllChildren()
	if (st:GetAttribute("Owner") or 0) == 0 then
		text(g, UDim2.new(), UDim2.fromScale(1, 1), 44, "УЧАСТОК СВОБОДЕН", Color3.fromRGB(140, 148, 166), nil, HEAVY)
		return
	end
	local stars = st:GetAttribute("Stars") or 0
	text(g, UDim2.fromOffset(10, 6), UDim2.new(1, -20, 0.56, 0), 48, string.upper(st:GetAttribute("OwnerName") or ""), st:GetAttribute("Vip") and Color3.fromRGB(255, 202, 84) or Color3.new(1, 1, 1), nil, HEAVY)
	text(g, UDim2.fromScale(0, 0.55), UDim2.fromScale(1, 0.4), 32, string.rep("★", stars) .. string.rep("☆", 5 - stars) .. "   ♥ " .. (st:GetAttribute("Likes") or 0) .. ((st:GetAttribute("Prestige") or 0) > 0 and "   ПРЕСТИЖ " .. st:GetAttribute("Prestige") or ""), Color3.fromRGB(255, 194, 75))
end

local rocketH: Rig.Handle?
local function show(p: Prop)
	local a = p.a
	local model = a:GetAttribute("Model") :: string
	local sc = (a:GetAttribute("Scale") :: number?) or 1
	local h = Rig.build(model, a.CFrame, {
		parent = folder, theme = themeFor(a), scale = Vector3.one * sc, light = Client.quality ~= "low" and not a:GetAttribute("Far"), fx = not a:GetAttribute("Far") and Fx.emitter or nil,
	})
	p.h = h
	if a:GetAttribute("Board") then
		p.gui = surface(h, model, 24.6, 12.8, sc)
		drawBoard(p)
	elseif model == "gate" then
		p.gui = surface(h, model, 15.4, 3.2, 1)
		drawGate(p)
	elseif a:GetAttribute("Rocket") then
		h.moving = true
		Rig.live[h] = true
		rocketH = h
	elseif model == "kiosk" then
		p.gui = nil
	end
end
local function hide(p: Prop)
	if p.h then
		if rocketH == p.h then
			rocketH = nil
		end
		Rig.destroy(p.h)
		p.h, p.gui = nil, nil
	end
end
local function addProp(a: Instance)
	if a:IsA("BasePart") and not props[a] then
		local m = a:GetAttribute("Model") :: string
		props[a] = { a = a, range = (a:GetAttribute("Far") or a:GetAttribute("Rocket")) and 4000 or RANGE[m] or 620, h = nil, gui = nil }
	end
end

-- ── жилы, метеориты, фрагменты ─────────────────────────────────────────────
local small: { [Instance]: Rig.Handle } = {}
local function addSmall(a: Instance)
	if not a:IsA("BasePart") then
		return
	end
	if a:HasTag("NINode") then
		local col = Res.byId[a:GetAttribute("Res") :: string].color
		local cf = a.CFrame * CFrame.new(0, -1.5, 0)
		local function draw()
			if small[a] then
				Rig.destroy(small[a])
				small[a] = nil
			end
			local ready = a:GetAttribute("Ready")
			small[a] = Rig.build("crystal_node", cf, { parent = folder, theme = { res = ready and col or Color3.fromRGB(70, 70, 82) }, light = ready == true, scale = ready and Vector3.one or Vector3.new(1, 0.35, 1), fx = ready and Fx.emitter or nil })
		end
		draw()
		a:GetAttributeChangedSignal("Ready"):Connect(function()
			if a:GetAttribute("Ready") == false then
				Fx.burst("spark", a.Position, 26, col)
				Sfx.play("mine", a)
			end
			draw()
		end)
	elseif a:HasTag("NIFragment") then
		small[a] = Rig.build("fragment", a.CFrame * CFrame.new(0, -2, 0), { parent = folder, fx = Fx.emitter })
	elseif a:HasTag("NIMeteor") then
		task.spawn(function()
			local land = a:GetAttribute("Land") :: number
			local ground = a.CFrame * CFrame.new(0, -3, 0)
			local h = Rig.build("crystal_node", ground * CFrame.new(-60, 160, 30), { parent = folder, theme = { res = Color3.fromRGB(178, 96, 255) }, scale = Vector3.one * 0.7, fx = Fx.emitter })
			h.moving = true
			Rig.live[h] = true
			small[a] = h
			while not h.dead do
				local left = land - Client.serverTime()
				if left <= 0 then
					break
				end
				local k = math.min(1, left / 2.2)
				h.cf = ground * CFrame.new(-60 * k, 160 * k, 30 * k)
				task.wait()
			end
			if not h.dead then
				h.cf = ground
				task.wait(0.1)
				h.moving = false
				Rig.live[h] = nil
				Fx.ring(ground.Position + Vector3.new(0, 0.5, 0), 10, Color3.fromRGB(178, 96, 255))
				Fx.burst("dust", ground.Position, 20)
				Sfx.play("mine", h.root)
			end
		end)
	end
end

-- ── освещение ──────────────────────────────────────────────────────────────
-- Сутки длятся 24 минуты; ночь и закат идут дольше дня, чтобы неон был виден чаще.
local function clockTime(t: number): number
	local x = t % 1440 / 1440
	return x < 0.3 and 8 + x / 0.3 * 8 or (16 + (x - 0.3) / 0.7 * 16) % 24
end
local cc: ColorCorrectionEffect?
local function lighting()
	cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	task.spawn(function()
		while true do
			Lighting.ClockTime = clockTime(Client.serverTime() + 480)
			task.wait(1)
		end
	end)
end
local function tint(id: string?)
	local e = id and Config.Events.byId[id]
	if cc then
		TweenService:Create(cc, TweenInfo.new(3), { TintColor = e and Color3.new(1, 1, 1):Lerp(e.color, 0.16) or Color3.fromRGB(250, 248, 255) }):Play()
	end
end
function W.applyQuality(q: string)
	local low = q == "low"
	Fx.enabled = not low
	Lighting.GlobalShadows = not low
	for _, e in Lighting:GetChildren() do
		if e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") or e:IsA("BloomEffect") then
			e.Enabled = not low or e:IsA("BloomEffect")
		end
	end
	for _, p in props do
		hide(p)
	end
end

-- ── транспорт ──────────────────────────────────────────────────────────────
local LOOPS = {
	{ Vector3.new(9, 4, -110), Vector3.new(9, 4, -600), Vector3.new(-9, 4, -600), Vector3.new(-9, 4, -110) },
	{ Vector3.new(108, 4, 7), Vector3.new(262, 4, 7), Vector3.new(262, 4, -7), Vector3.new(108, 4, -7) },
	{ Vector3.new(-108, 4, -7), Vector3.new(-262, 4, -7), Vector3.new(-262, 4, 7), Vector3.new(-108, 4, 7) },
	{ Vector3.new(-150, 34, 130), Vector3.new(180, 40, 150), Vector3.new(230, 46, -90), Vector3.new(60, 52, -150), Vector3.new(-210, 44, -120) },
	{ Vector3.new(260, 60, -160), Vector3.new(260, 66, -640), Vector3.new(-260, 60, -640), Vector3.new(-260, 66, -160) },
}
local CARC = { Color3.fromRGB(240, 138, 44), Color3.fromRGB(230, 234, 242), Color3.fromRGB(255, 92, 122), Color3.fromRGB(90, 170, 255), Color3.fromRGB(60, 64, 78) }
local cars: { any } = {}
local function traffic()
	for li, L in LOOPS do
		local len = 0
		for i, p in L do
			len += (L[i % #L + 1] - p).Magnitude
		end
		for k = 1, li == 1 and 4 or 3 do
			local h = Rig.build("hovercar", CFrame.new(L[1]), { parent = folder, theme = { trim = CARC[(li + k) % #CARC + 1] }, light = false })
			h.moving = true
			Rig.live[h] = true
			table.insert(cars, { h = h, L = L, len = len, d = len * k / (li == 1 and 4 or 3), v = li >= 4 and 38 or 22 })
		end
	end
	table.insert(Animator.extra, function(dt)
		for _, c in cars do
			c.d = (c.d + c.v * dt) % c.len
			local d = c.d
			for i, p in c.L do
				local q = c.L[i % #c.L + 1]
				local m = (q - p).Magnitude
				if d < m then
					local at = p:Lerp(q, d / m) + Vector3.new(0, math.sin(os.clock() * 2 + c.len + c.d * 0.05) * 0.3, 0)
					local dir = (q - p).Unit
					local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.rad(90), 0) -- нос модели в +X
					c.h.cf = (c.h.cf.Position - at).Magnitude > 60 and cf or c.h.cf:Lerp(cf, math.min(1, dt * 4))
					break
				end
				d -= m
			end
		end
	end)
end

-- ── грузовой корабль на станциях игроков и ракета ──────────────────────────
local ships: { [number]: Rig.Handle } = {}
local function shipsStep()
	for i, cf in World.plots do
		local st = plotState(i)
		local items = st and st:FindFirstChild("Items")
		local on = Factory.near[i] and items and items:FindFirstChild("cargo")
		if on and not ships[i] then
			local h = Rig.build("cargo_ship", cf, { parent = folder, theme = { res = Res.byId.quantum.color }, light = false, fx = Fx.emitter })
			h.moving = true
			Rig.live[h] = true
			ships[i] = h
		elseif not on and ships[i] then
			Rig.destroy(ships[i])
			ships[i] = nil
		end
	end
end
local function shipPose(i: number): CFrame
	local it = Config.Items.byId.cargo
	local pad = World.plots[i] * CFrame.new(it.pos + Vector3.new(4, 2.4, 0))
	local t = (Client.serverTime() + i * 7) % 40
	local k = t < 8 and 1 - t / 8 or t < 24 and 0 or t < 32 and (t - 24) / 8 or 1
	k = k * k * (3 - 2 * k)
	return pad * CFrame.new(-k * 150, k * 90, -k * 60) * CFrame.Angles(0, t > 24 and 0 or math.pi * k * 0.4, math.rad(k * 14))
end
local function rocketStep()
	local live = ReplicatedStorage:FindFirstChild("WorldState")
	if not live or not rocketH then
		return
	end
	local st = live:GetAttribute("rocket")
	local home = World.ROCKET * CFrame.new(0, 0.3, 0)
	local t = Client.serverTime() - (live:GetAttribute("launchAt") or 0)
	local fire = st == "countdown" and t > -3 or st == "flying"
	for _, e in rocketH.fx do
		e.Enabled = fire
	end
	if st == "flying" then
		rocketH.cf = home * CFrame.new(0, math.max(0, t) ^ 2 * 4.2, 0)
	elseif st == "countdown" and t > -3 then
		rocketH.cf = home * CFrame.new(math.random() * 0.3 - 0.15, 0, math.random() * 0.3 - 0.15)
	else
		rocketH.cf = home
	end
end

-- ── теги игроков ───────────────────────────────────────────────────────────
local function nametag(p: Player)
	local function on(ch: Model)
		local head = ch:WaitForChild("Head", 10)
		if not head then
			return
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "NITag"
		bb.Size = UDim2.fromOffset(170, 22)
		bb.StudsOffset = Vector3.new(0, 2.9, 0)
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		local t = text(bb, UDim2.new(), UDim2.fromScale(1, 1), 15, "")
		t.TextStrokeTransparency = 0.5
		local function draw()
			local s = p:GetAttribute("Stars") or 0
			local pr = p:GetAttribute("Prestige") or 0
			t.Text = (p:GetAttribute("Vip") and "VIP  " or "") .. string.rep("★", s) .. (pr > 0 and "  П" .. pr or "")
			t.TextColor3 = p:GetAttribute("Vip") and Color3.fromRGB(255, 202, 84) or Color3.fromRGB(190, 200, 220)
		end
		draw()
		for _, k in { "Stars", "Vip", "Prestige" } do
			p:GetAttributeChangedSignal(k):Connect(draw)
		end
		bb.Parent = head
	end
	p.CharacterAdded:Connect(on)
	if p.Character then
		task.spawn(on, p.Character)
	end
end

function W.start()
	folder.Parent = Workspace
	lighting()
	for _, a in CollectionService:GetTagged("NIProp") do
		addProp(a)
	end
	CollectionService:GetInstanceAddedSignal("NIProp"):Connect(addProp)
	CollectionService:GetInstanceRemovedSignal("NIProp"):Connect(function(a)
		if props[a] then
			hide(props[a])
			props[a] = nil
		end
	end)
	for _, tag in { "NINode", "NIFragment", "NIMeteor" } do
		for _, a in CollectionService:GetTagged(tag) do
			task.spawn(addSmall, a)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(addSmall)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(a)
			if small[a] then
				Rig.destroy(small[a])
				small[a] = nil
			end
		end)
	end
	traffic()
	for _, p in Players:GetPlayers() do
		nametag(p)
	end
	Players.PlayerAdded:Connect(nametag)

	table.insert(Animator.extra, function()
		for i, h in ships do
			h.cf = shipPose(i)
		end
		rocketStep()
	end)
	-- барьер секретной лаборатории открыт только владельцам всех фрагментов
	local function barrier()
		local b = Workspace:FindFirstChild("SecretBarrier")
		if b and b:IsA("BasePart") and Client.state then
			local f = Client.state.fragments
			b.CanCollide = not (f["1"] and f["2"] and f["3"])
		end
		for a, h in small do
			if a:HasTag("NIFragment") and Client.state and Client.state.fragments[tostring(a:GetAttribute("Index"))] then
				Rig.destroy(h)
				small[a] = nil
			end
		end
	end
	Client.on("state", barrier)
	-- подгрузка, двери, табло
	task.spawn(function()
		local n = 0
		while true do
			n += 1
			local eye = Workspace.CurrentCamera.CFrame.Position
			local hrp = Client.hrp()
			local k = Client.quality == "low" and 0.55 or 1
			for _, p in props do
				local d = (p.a.Position - eye).Magnitude
				local r = p.range * (p.range > 3000 and 1 or k)
				if not p.h and d < r then
					show(p)
				elseif p.h and d > r + 40 then
					hide(p)
				end
				local h = p.h
				if h and hrp and (h.name == "gate" or h.name == "lab_door") then
					local open = (hrp.Position - p.a.Position).Magnitude < 26
					if h.name == "lab_door" then
						open = open and Client.state ~= nil and Client.state.fragments["1"] and Client.state.fragments["2"] and Client.state.fragments["3"] or false
					end
					if open and h.wantOpen == 0 then
						Sfx.play("door", h.root)
					end
					h.wantOpen = open and 1 or 0
				end
				if n % 8 == 0 and p.gui and d < 260 then
					if h and h.name == "gate" then
						drawGate(p)
					elseif p.a:GetAttribute("Board") then
						drawBoard(p)
					end
				end
			end
			-- двери зданий на фабриках
			for _, v in Factory.views do
				for _, id in { "office", "lab_1", "lab_2" } do
					for _, h in v.h[id] or {} do
						h.wantOpen = hrp and (hrp.Position - h.cf.Position).Magnitude < 20 and 1 or 0
					end
				end
			end
			shipsStep()
			if n % 8 == 0 then
				barrier() -- барьер мог только что прийти со стримингом
			end
			task.wait(0.25)
		end
	end)
	-- перекраска ограды и ворот при смене владельца или оформления
	task.spawn(function()
		local root = ReplicatedStorage:WaitForChild("PlotState")
		for i = 1, #World.plots do
			local st = root:WaitForChild("Plot" .. i)
			st.AttributeChanged:Connect(function(a)
				if a == "Owner" or a == "eq_base" or a == "eq_skin" then
					for _, p in props do
						if p.h and p.a:GetAttribute("Plot") == i then
							Rig.recolor(p.h, themeFor(p.a))
							drawGate(p)
						end
					end
				end
			end)
		end
	end)
	local live = ReplicatedStorage:WaitForChild("WorldState")
	live:GetAttributeChangedSignal("event"):Connect(function()
		local id = live:GetAttribute("event")
		tint(id ~= "" and id or nil)
	end)
	live:GetAttributeChangedSignal("rocket"):Connect(function()
		if live:GetAttribute("rocket") == "flying" and rocketH then
			Sfx.play("rocket", rocketH.root)
			Fx.ring(World.ROCKET.Position + Vector3.new(0, 1, 0), 60, Color3.fromRGB(255, 176, 92), 2)
		end
	end)
end
return W
