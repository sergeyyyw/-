--!strict
-- Мир: вода, телепорты, жилы кристаллов, секретная лаборатория, совместная ракета и глобальные события.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(script.Parent.Net)
local St = require(script.Parent.State)
local Plots = require(script.Parent.PlotService)
local Progress = require(script.Parent.ProgressService)
local World, Events = Config.World, Config.Events

local M = {}
M.onLaunch = {} :: { ({ St.S }) -> () }
local rnd = Random.new()
local live = Instance.new("Configuration") -- состояние мира, видимое всем клиентам
live.Name = "WorldState"
M.live = live

local function hrpOf(p: Player): BasePart?
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function toWorld(p: Player, cf: CFrame)
	local ch = p.Character
	if ch and hrpOf(p) then
		pcall(function()
			p:RequestStreamAroundAsync(cf.Position, 3)
		end)
		if ch.Parent then
			ch:PivotTo(cf)
		end
		Net.send(p, "teleported")
	end
end
M.teleport = toWorld
function M.hasSecret(s: St.S): boolean
	for i = 1, #World.fragments do
		if not s.p.fragments[tostring(i)] then
			return false, nil
		end
	end
	return true, nil
end
local function goZone(p: Player, id: string): (boolean, string?)
	local z = World.zoneById[id]
	local s = St.get(p)
	if not z or not s then
		return false, "Нет такой зоны"
	end
	if z.hidden and not M.hasSecret(s) then
		return false, "Сигнал не найден. Соберите все фрагменты данных."
	end
	local jitter = Vector3.new(rnd:NextNumber(-3, 3), 0, rnd:NextNumber(-3, 3))
	toWorld(p, CFrame.lookAt(z.pos + jitter, z.pos + jitter + z.look))
	if not s.p.quests.visited["z_" .. id] then
		s.p.quests.visited["z_" .. id] = true
		Progress.bump(s, "visits", 1)
	end
	return true, nil
end
function M.home(p: Player)
	local s = St.get(p)
	if s and s.plot > 0 then
		toWorld(p, Plots.entrance(s.plot))
	end
end

-- ── ракета ─────────────────────────────────────────────────────────────────
local need: { [string]: number }, have: { [string]: number }, given: { [Player]: { units: number, value: number } } = {}, {}, {}
local launching = false
local function publishRocket()
	for _, r in Config.Resources.list do
		live:SetAttribute("need_" .. r.id, need[r.id])
		live:SetAttribute("have_" .. r.id, need[r.id] and (have[r.id] or 0) or nil)
	end
end
local function newRocket()
	need, have, given = {}, {}, {}
	launching = false
	-- Заказ по силам текущему серверу: берём то, что производит хотя бы один игрок
	local rate: { [string]: number } = {}
	for _, s in St.all do
		for id, L in s.stats.lines do
			if L.built then
				rate[id] = (rate[id] or 0) + L.rate
			end
		end
	end
	if not next(rate) then
		rate.iron = 0.5
	end
	for id, r in rate do
		need[id] = math.clamp(math.floor(r * 200 / 10) * 10, 50, 5000)
	end
	live:SetAttribute("rocket", "loading")
	publishRocket()
end
local function launch()
	launching = true
	live:SetAttribute("rocket", "countdown")
	live:SetAttribute("launchAt", Workspace:GetServerTimeNow() + 10)
	Net.all("toast", { text = "Ракета загружена! Старт через 10 секунд", style = "event" })
	task.wait(10)
	live:SetAttribute("rocket", "flying")
	local crew = {}
	for p, g in given do
		local s = St.get(p)
		if s then
			table.insert(crew, s)
			local cash = math.floor(math.max(g.value * 1.9, 300))
			local gems = math.clamp(math.floor(5 + g.units / 60), 5, 25)
			local rp = math.clamp(math.floor(20 + g.units / 5), 20, 400)
			St.addCash(s, cash)
			St.addGems(s, gems)
			St.addRP(s, rp)
			s.p.stats.launches += 1
			s.full = true
			Net.send(p, "reward", { title = "Совместный запуск", cash = cash, gems = gems, rp = rp })
		end
	end
	for _, f in M.onLaunch do
		task.spawn(f, crew)
	end
	task.wait(22)
	newRocket()
end

-- ── события ────────────────────────────────────────────────────────────────
local meteors = Instance.new("Folder")
meteors.Name = "Meteors"
local function spawnMeteor(until_: number)
	local a, r = rnd:NextNumber(0, math.pi * 2), rnd:NextNumber(24, 88)
	local m = Instance.new("Part")
	m.Name = "Meteor"
	m.Anchored, m.CanCollide, m.Transparency = true, false, 1
	m.Size = Vector3.new(5, 7, 5)
	m.CFrame = CFrame.new(math.cos(a) * r, 4, math.sin(a) * r)
	m:SetAttribute("Land", Workspace:GetServerTimeNow() + 2.2)
	m:AddTag("NIMeteor")
	local taken = false
	m.Touched:Connect(function(hit)
		local p = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent :: Model)
		local s = p and St.get(p)
		if taken or not s or not p or Workspace:GetServerTimeNow() < m:GetAttribute("Land") then
			return
		end
		taken = true
		local cash = St.worth(s, 12, 80)
		St.addCash(s, cash)
		St.addRP(s, 5)
		if rnd:NextNumber() < 0.15 then
			St.addGems(s, 1)
		end
		Net.send(p, "pickup", { cash = cash, rp = 5, at = m.Position })
		m:Destroy()
	end)
	m.Parent = meteors
	task.delay(math.max(3, until_), function()
		m:Destroy()
	end)
end
function M.runEvent(id: string)
	local e = Events.byId[id]
	St.event = id
	live:SetAttribute("event", id)
	live:SetAttribute("eventEnd", Workspace:GetServerTimeNow() + e.duration)
	Net.all("event", { id = id })
	St.recomputeAll()
	local stop = os.clock() + e.duration
	while os.clock() < stop do
		if e.meteors then
			for _ = 1, math.clamp(#Players:GetPlayers(), 1, 4) do
				spawnMeteor(math.min(25, stop - os.clock()))
			end
		end
		task.wait(3)
	end
	St.event = nil
	live:SetAttribute("event", "")
	St.recomputeAll()
end

-- ── жилы и фрагменты ───────────────────────────────────────────────────────
local function buildNodes()
	local f = Instance.new("Folder")
	f.Name = "Nodes"
	for i, n in World.nodes do
		local a = Instance.new("Part")
		a.Name = "Node" .. i
		a.Anchored, a.CanCollide, a.Transparency = true, true, 1
		a.Size = Vector3.new(5.6, 3, 5.6)
		a.CFrame = CFrame.new(n.pos + Vector3.new(0, 1.5, 0))
		a:SetAttribute("Res", n.res)
		a:SetAttribute("Ready", true)
		a:AddTag("NINode")
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = "Добыть"
		pr.ObjectText = Config.Resources.byId[n.res].name
		pr.HoldDuration = 1.4
		pr.MaxActivationDistance = 11
		pr.RequiresLineOfSight = false
		pr.Parent = a
		pr.Triggered:Connect(function(p)
			local s = St.get(p)
			local h = hrpOf(p)
			if not s or not h or not a:GetAttribute("Ready") or (h.Position - a.Position).Magnitude > 20 then
				return
			end
			a:SetAttribute("Ready", false)
			pr.Enabled = false
			local order = Config.Resources.byId[n.res].order
			local cash = St.worth(s, 6 + order * 3, 60 * order)
			local rp = 6 + order * 3
			St.addCash(s, cash)
			St.addRP(s, rp)
			-- Сам ресурс достаётся тем, у кого уже есть его линия
			if s.stats.lines[n.res].built and St.stored(s) + 2 <= s.stats.capacity then
				s.p.storage[n.res] = (s.p.storage[n.res] or 0) + 2
			end
			s.p.stats.mined += 1
			Progress.bump(s, "mined", 1)
			Net.send(p, "pickup", { cash = cash, rp = rp, at = a.Position })
			Net.all("mined", { i = i })
			task.wait(30 + order * 8)
			a:SetAttribute("Ready", true)
			pr.Enabled = true
		end)
		a.Parent = f
	end
	for i, pos in World.fragments do
		local a = Instance.new("Part")
		a.Name = "Fragment" .. i
		a.Anchored, a.CanCollide, a.Transparency = true, false, 1
		a.Size = Vector3.new(5, 6, 5)
		a.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
		a:SetAttribute("Index", i)
		a:AddTag("NIFragment")
		a.Touched:Connect(function(hit)
			local p = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent :: Model)
			local s = p and St.get(p)
			if s and p and not s.p.fragments[tostring(i)] then
				s.p.fragments[tostring(i)] = true
				St.addRP(s, 50)
				s.full = true
				if M.hasSecret(s) then
					Net.send(p, "rare", { text = "КООРДИНАТЫ РАСШИФРОВАНЫ", sub = "Секретная лаборатория открыта — она появилась в списке телепортов" })
				else
					Net.send(p, "rare", { text = "ФРАГМЕНТ ДАННЫХ", sub = "Найдите остальные: они спрятаны в разных концах мира" })
				end
			end
		end)
		a.Parent = f
	end
	f.Parent = Workspace
	-- Барьер лаборатории: клиент с доступом отключает его у себя, сервер выгоняет тех, кто прошёл без доступа
	local b = Instance.new("Part")
	b.Name = "SecretBarrier"
	b.Anchored, b.Transparency = true, 1
	b.Size = Vector3.new(2, 15, 12)
	b.CFrame = CFrame.new(-396, 8.5, 330)
	b.Parent = Workspace
end

function M.start()
	local ok, err = pcall(function()
		local t = Workspace.Terrain
		t:FillBlock(CFrame.new(0, -22, 0), Vector3.new(2000, 24, 2000), Enum.Material.Water)
		t.WaterColor = Color3.fromRGB(16, 44, 66)
		t.WaterTransparency = 0.25
		t.WaterReflectance = 0.6
		t.WaterWaveSize = 0.12
		t.WaterWaveSpeed = 7
	end)
	if not ok then
		warn("[World] вода: " .. tostring(err))
	end
	live.Parent = ReplicatedStorage
	live:SetAttribute("event", "")
	meteors.Parent = Workspace
	buildNodes()

	-- порталы карты
	local function portal(a: Instance)
		local zone = a:GetAttribute("Zone")
		if a:GetAttribute("Model") ~= "portal" or type(zone) ~= "string" or not a:IsA("BasePart") then
			return
		end
		local t = Instance.new("Part")
		t.Name = "PortalTouch"
		t.Anchored, t.CanCollide, t.Transparency = true, false, 1
		t.Size = Vector3.new(7, 9, 1.6)
		t.CFrame = a.CFrame * CFrame.new(0, 5.4, 0)
		local cool: { [Player]: number } = {}
		t.Touched:Connect(function(hit)
			local p = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent :: Model)
			if p and os.clock() - (cool[p] or -9) > 3 then
				cool[p] = os.clock()
				goZone(p, zone)
			end
		end)
		t.Parent = Workspace
	end
	for _, a in CollectionService:GetTagged("NIProp") do
		portal(a)
	end

	Net.on("Teleport", { "string" }, 2, function(p, id)
		if id == "home" then
			M.home(p)
			return true, nil
		end
		return goZone(p, id)
	end)

	Net.on("LoadRocket", { "string" }, 5, function(p, res)
		local s = St.get(p)
		local h = hrpOf(p)
		if not s or not h then
			return false, nil
		end
		if launching then
			return false, "Идёт запуск, дождитесь новой ракеты"
		end
		if not World.inZone("space", h.Position) then
			return false, "Груз принимают только в Космопорте"
		end
		local left = need[res] and need[res] - (have[res] or 0) or 0
		local n = math.min(left, math.floor(s.p.storage[res] or 0))
		if n <= 0 then
			return false, left <= 0 and "Этот груз уже собран" or "На складе нет этого товара"
		end
		s.p.storage[res] -= n
		have[res] = (have[res] or 0) + n
		local g = given[p] or { units = 0, value = 0 }
		g.units += n
		g.value += n * s.stats.price[res]
		given[p] = g
		s.tick = true
		Progress.bump(s, "rocket", n)
		publishRocket()
		Net.toast(p, ("Загружено: %d ед."):format(n), "good")
		local done = true
		for id, k in need do
			done = done and (have[id] or 0) >= k
		end
		if done then
			task.spawn(launch)
		end
		return true, nil
	end)

	Net.on("Experiment", { "number" }, 1, function(p, precision)
		local s = St.get(p)
		local h = hrpOf(p)
		if not s or not h then
			return false, nil
		end
		if not World.inZone("research", h.Position) then
			return false, "Установка находится в Исследовательском комплексе"
		end
		local wait_ = s.p.experimentAt - os.time()
		if wait_ > 0 then
			return false, "Установка остывает: " .. wait_ .. " с"
		end
		s.p.experimentAt = os.time() + 240
		-- Точность присылает клиент, поэтому она влияет максимум вдвое и только раз в 4 минуты
		local k = 1 + math.clamp(precision, 0, 1)
		local rp = math.floor((20 + s.stats.rp * 60) * k)
		St.addRP(s, rp)
		s.full = true
		Net.send(p, "reward", { title = "Эксперимент завершён", rp = rp })
		return true, nil
	end)

	Net.on("Secret", {}, 1, function(p)
		local s = St.get(p)
		local h = hrpOf(p)
		if not s or not h or not M.hasSecret(s) or not World.inZone("secret", h.Position) then
			return false, "Нет доступа"
		end
		if not s.p.secret then
			s.p.secret = true
			s.p.cos.owned.skin_null = true
			St.addGems(s, 100)
			St.addRP(s, 500)
			s.full = true
			Net.send(p, "rare", { text = "ПРОТОТИП «НУЛЬ»", sub = "Эксклюзивный скин оборудования, 100 неонитов и 500 ОИ" })
			return true, nil
		end
		local w = s.p.secretAt - os.time()
		if w > 0 then
			return false, "Ядро перезаряжается: " .. math.ceil(w / 60) .. " мин"
		end
		s.p.secretAt = os.time() + 1200
		s.p.boosts.speed = math.max(s.p.boosts.speed, os.time()) + 180
		St.recompute(s)
		Net.send(p, "rare", { text = "РАЗГОН", sub = "Выпуск ×2 на 3 минуты" })
		return true, nil
	end)

	-- упавшие в воду и гости без допуска
	task.spawn(function()
		while true do
			task.wait(1)
			for p, s in St.all do
				local h = hrpOf(p)
				if h then
					local pos = h.Position
					if pos.Y < -7 then
						M.home(p)
					elseif World.inZone("secret", pos) and pos.X < -398 and not M.hasSecret(s) then
						goZone(p, "space")
						Net.toast(p, "Система охраны вернула вас в Космопорт", "bad")
					end
				end
			end
		end
	end)
	task.spawn(function()
		task.wait(5)
		newRocket()
	end)
	task.spawn(function()
		local bag: { string } = {}
		while true do
			task.wait(Events.GAP)
			if #bag == 0 then
				for _, e in Events.list do
					table.insert(bag, e.id)
				end
			end
			M.runEvent(table.remove(bag, rnd:NextInteger(1, #bag)) :: string)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		given[p] = nil
	end)
end
return M
