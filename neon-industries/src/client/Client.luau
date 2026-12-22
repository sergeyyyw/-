--!nonstrict
-- Клиентское состояние: копия профиля, подписки и вызовы сервера.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local action = remotes:WaitForChild("Action") :: RemoteFunction
local event = remotes:WaitForChild("Event") :: RemoteEvent

local C = {}
C.player = Players.LocalPlayer
C.Config, C.Economy = Config, Economy
C.state = nil :: any
C.stats = nil :: any
C.quality = "high"
local subs: { [string]: { (any) -> () } } = {}

function C.on(kind: string, f: (any) -> ())
	subs[kind] = subs[kind] or {}
	table.insert(subs[kind], f)
end
function C.fire(kind: string, v: any?)
	local list = subs[kind]
	if list then
		for _, f in list do
			task.spawn(f, v)
		end
	end
end
local function set(list: { string }): { [string]: boolean }
	local o = {}
	for _, k in list do
		o[k] = true
	end
	return o
end
function C.recompute()
	local s = C.state
	local now = os.time() + s.skew
	C.stats = Economy.compute({
		owned = s.owned, up = s.up, tech = s.tech, prestige = s.prestige, passes = s.passes,
		boost = { income = s.boosts.income > now and 2 or 1, speed = s.boosts.speed > now and 2 or 1 },
		event = s.event, globalTier = s.globalTier, likesBonus = math.min(0.1, s.likes * 0.002),
	})
end
function C.now(): number
	return os.time() + (C.state and C.state.skew or 0)
end
function C.serverTime(): number
	return Workspace:GetServerTimeNow()
end
function C.act(name: string, ...: any): boolean
	local a = table.pack(...)
	local ok, good, msg = pcall(function()
		return action:InvokeServer(name, table.unpack(a, 1, a.n))
	end)
	if not ok then
		C.fire("toast", { text = "Нет связи с сервером", style = "bad" })
		return false
	end
	if msg then
		C.fire("toast", { text = msg, style = good and "good" or "bad" })
	end
	if not good then
		C.fire("sfx", "error")
	end
	return good
end
function C.hrp(): BasePart?
	local ch = C.player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function C.stored(): number
	local t = 0
	for _, v in C.state.storage do
		t += v
	end
	return t
end
-- Следующая цель: самый дешёвый доступный объект
function C.nextGoal(): any?
	local best
	for _, it in Config.Items.list do
		if not Economy.locked(C.state.owned, C.state.tech, it.id) and (not best or it.price < best.price) then
			best = it
		end
	end
	return best
end
function C.start()
	event.OnClientEvent:Connect(function(kind: string, v: any)
		if kind == "state" then
			v.owned, v.tech, v.passes, v.cosOwned, v.liked = set(v.owned), set(v.tech), set(v.passes), set(v.cosOwned), set(v.liked)
			v.skew = v.now - os.time()
			local first = C.state == nil
			C.state = v
			C.recompute()
			if first then
				C.fire("ready")
			end
			C.fire("state")
			C.fire("tick")
		elseif kind == "tick" then
			if C.state then
				C.state.cash, C.state.gems, C.state.rp, C.state.storage = v.c, v.g, v.r, v.s
				C.fire("tick")
			end
		else
			C.fire(kind, v)
		end
	end)
	-- Просим полное состояние, пока сервер не загрузит профиль
	task.spawn(function()
		while not C.state do
			pcall(function()
				action:InvokeServer("Sync")
			end)
			task.wait(1)
		end
	end)
end
return C
