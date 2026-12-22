--!strict
-- Точка входа сервера: порядок запуска сервисов и жизненный цикл игрока.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Economy)
local Format = require(Shared.Format)
local Net = require(script.Parent.Net)
local Data = require(script.Parent.DataService)
local St = require(script.Parent.State)
local Plots = require(script.Parent.PlotService)
local Prod = require(script.Parent.ProductionService)
local Progress = require(script.Parent.ProgressService)
local WorldS = require(script.Parent.WorldService)
local Social = require(script.Parent.SocialService)
local Store = require(script.Parent.StoreService)

Players.CharacterAutoLoads = true
Plots.start()
Prod.start()
Progress.start()
WorldS.start()
Social.start()
Store.start()
St.start()
Data.start(function() end)

local function leaderstats(s: St.S)
	local f = Instance.new("Folder")
	f.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Капитал"
	cash.Parent = f
	local stars = Instance.new("IntValue")
	stars.Name = "Звёзды"
	stars.Parent = f
	f.Parent = s.player
	task.spawn(function()
		while s.player.Parent and St.get(s.player) == s do
			cash.Value = Format.cash(s.p.cash)
			stars.Value = (s.player:GetAttribute("Stars") :: number?) or 0
			task.wait(2)
		end
	end)
end

local function onCharacter(s: St.S, ch: Model)
	local hum = ch:WaitForChild("Humanoid", 10) :: Humanoid?
	local hrp = ch:WaitForChild("HumanoidRootPart", 10)
	if not hum or not hrp or St.get(s.player) ~= s then
		return
	end
	hum.WalkSpeed = 22
	Store.applyTrail(s)
	task.wait(0.2)
	WorldS.home(s.player)
end

local function onJoin(p: Player)
	local prof = Data.load(p)
	if not prof or not p.Parent then
		return
	end
	local s: St.S = { player = p, p = prof, stats = nil :: any, plot = 0, passes = {}, full = true, tick = false, joined = os.time(), rpCarry = 0, spawned = false }
	s.stats = Economy.compute(St.input(s))
	Store.loadPasses(s)
	if not p.Parent then
		Data.release(p)
		return
	end
	s.stats = Economy.compute(St.input(s))
	if not Plots.assign(s) then
		p:Kick("Все участки на сервере заняты. Попробуйте другой сервер.")
		Data.release(p)
		return
	end
	St.all[p] = s
	Progress.tick(s)
	leaderstats(s)
	local cash, away = Prod.offline(s)
	if cash > 0 then
		St.addCash(s, cash)
		task.delay(4, function()
			Net.send(p, "offline", { cash = cash, away = away })
		end)
	end
	if Data.isTemp(p) then
		task.delay(6, function()
			Net.toast(p, "Сохранение недоступно в этом запуске Studio", "bad")
		end)
	end
	p.CharacterAdded:Connect(function(ch)
		onCharacter(s, ch)
	end)
	if p.Character then
		task.spawn(onCharacter, s, p.Character)
	end
end
local function onLeave(p: Player)
	local s = St.get(p)
	St.all[p] = nil
	if s then
		Plots.clear(s.plot)
	end
	Data.release(p)
end

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
Net.start(function(p)
	return St.get(p) ~= nil
end)
for _, p in Players:GetPlayers() do
	task.spawn(onJoin, p)
end
