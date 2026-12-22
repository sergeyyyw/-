--!strict
-- Визиты, лайки, показ фабрики, таблицы лидеров и общая для всех серверов цель.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Economy)
local Net = require(script.Parent.Net)
local St = require(script.Parent.State)
local Data = require(script.Parent.DataService)
local Plots = require(script.Parent.PlotService)
local WorldS = require(script.Parent.WorldService)
local Progress = require(script.Parent.ProgressService)

local M = {}
local BOARDS = {
	{ id = "cash", store = "NI_top_earned_v1", get = function(s: St.S): number
		return math.floor(s.p.stats.earned)
	end },
	{ id = "rating", store = "NI_top_rating_v1", get = function(s: St.S): number
		return math.floor((Economy.rating(s.p.owned, s.p.up, s.p.prestige, s.p.likes)) * 10)
	end },
	{ id = "rocket", store = "NI_top_launches_v1", get = function(s: St.S): number
		return s.p.stats.launches
	end },
}
local names: { [string]: string } = {}
local showAt: { [Player]: number } = {}
local pendingLaunches = 0

local function nameOf(id: string): string
	if not names[id] then
		local n = tonumber(id)
		local p = n and Players:GetPlayerByUserId(n)
		if p then
			names[id] = p.DisplayName
		else
			local ok, r = pcall(function()
				return Players:GetNameFromUserIdAsync(n :: number)
			end)
			names[id] = ok and r or "Игрок " .. id
		end
	end
	return names[id]
end

local function refreshBoards()
	for _, b in BOARDS do
		local st = Data.shared(b.store, true)
		local rows = {}
		if st then
			for _, s in St.all do
				local v = b.get(s)
				if v > 0 and not Data.isTemp(s.player) then
					Data.retry(2, function()
						return st:SetAsync(tostring(s.player.UserId), v)
					end)
				end
			end
			local ok, page = Data.retry(3, function()
				return st:GetSortedAsync(false, 10):GetCurrentPage()
			end)
			if ok and page then
				for _, e in page do
					table.insert(rows, { n = nameOf(tostring(e.key)), v = e.value })
				end
			end
		end
		if #rows == 0 then
			-- Хранилище недоступно: показываем игроков этого сервера
			for _, s in St.all do
				table.insert(rows, { n = s.player.DisplayName, v = b.get(s) })
			end
			table.sort(rows, function(x, y)
				return x.v > y.v
			end)
		end
		WorldS.live:SetAttribute("board_" .. b.id, HttpService:JSONEncode(rows))
	end
end

-- Общая цель: все запуски ракет на всех серверах. Каждая ступень — +2% к ценам у всех.
local function setGlobal(total: number)
	local tier = math.clamp(math.floor(math.log(total / 10 + 1, 2)), 0, 10)
	WorldS.live:SetAttribute("globalLaunches", total)
	WorldS.live:SetAttribute("globalNext", 10 * (2 ^ (tier + 1) - 1))
	if tier ~= St.globalTier then
		if tier > St.globalTier and St.globalTier > 0 then
			Net.all("toast", { text = "Глобальная цель выполнена! +" .. tier * 2 .. "% к ценам для всех", style = "rare" })
		end
		St.globalTier = tier
		St.recomputeAll()
	end
end
local function syncGlobal()
	local st = Data.shared("NI_global_v1")
	if not st then
		return
	end
	local n = pendingLaunches
	local ok, total = Data.retry(3, function()
		if n > 0 then
			return st:IncrementAsync("launches", n)
		end
		return st:GetAsync("launches") or 0
	end)
	if ok then
		pendingLaunches -= n
		setGlobal(total)
	end
end

function M.start()
	table.insert(WorldS.onLaunch, function()
		pendingLaunches += 1
		pcall(function()
			MessagingService:PublishAsync("NI_launch", { job = game.JobId })
		end)
		syncGlobal()
	end)
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync("NI_launch", function(m)
				if type(m.Data) == "table" and m.Data.job ~= game.JobId then
					Net.all("toast", { text = "На другом сервере стартовала ракета. Мы ближе к общей цели!", style = "event" })
				end
			end)
		end)
	end)

	Net.on("Visit", { "number" }, 2, function(p, i)
		local s = St.get(p)
		local pl = Plots.plots[i]
		if not s or not pl or not pl.owner then
			return false, "Этот участок пока свободен"
		end
		WorldS.teleport(p, Plots.entrance(i))
		local id = tostring(pl.owner.UserId)
		if pl.owner ~= p and not s.p.quests.visited[id] then
			s.p.quests.visited[id] = true
			Progress.bump(s, "visits", 1)
			Net.toast(pl.owner, p.DisplayName .. " осматривает вашу фабрику", "info")
		end
		return true, nil
	end)
	Net.on("Like", { "number" }, 2, function(p, i)
		local s = St.get(p)
		local pl = Plots.plots[i]
		local owner = pl and pl.owner
		local o = owner and St.get(owner)
		if not s or not owner or not o then
			return false, "Этот участок пока свободен"
		end
		if owner == p then
			return false, "Свою фабрику оценить нельзя"
		end
		local id = tostring(owner.UserId)
		if s.p.quests.liked[id] then
			return false, "Сегодня вы уже оценили эту фабрику"
		end
		s.p.quests.liked[id] = true
		s.full = true
		o.p.likes += 1
		St.recompute(o)
		St.addGems(s, 1)
		Net.toast(owner, p.DisplayName .. " поставил вашей фабрике лайк!", "good")
		return true, nil
	end)
	Net.on("Showcase", {}, 1, function(p)
		local s = St.get(p)
		if not s then
			return false, nil
		end
		local w = 180 - (os.clock() - (showAt[p] or -999))
		if w > 0 then
			return false, "Следующий показ через " .. math.ceil(w) .. " с"
		end
		showAt[p] = os.clock()
		local score, stars = Economy.rating(s.p.owned, s.p.up, s.p.prestige, s.p.likes)
		for _, q in Players:GetPlayers() do
			if q ~= p then
				Net.send(q, "invite", { plot = s.plot, name = p.DisplayName, stars = stars, score = score })
			end
		end
		return true, "Приглашение отправлено всем на сервере"
	end)
	Players.PlayerRemoving:Connect(function(p)
		showAt[p] = nil
	end)
	task.spawn(function()
		task.wait(6)
		while true do
			local ok, e = pcall(function()
				refreshBoards()
				syncGlobal()
			end)
			if not ok then
				warn("[Social] " .. tostring(e))
			end
			task.wait(120)
		end
	end)
end
return M
