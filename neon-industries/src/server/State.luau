--!strict
-- Живое состояние игроков в памяти сервера и его отправка клиенту.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Economy)
local Config = require(Shared.Config)
local Net = require(script.Parent.Net)

export type S = {
	player: Player, p: any, stats: Economy.Stats, plot: number, passes: { [string]: boolean }, full: boolean, tick: boolean,
	joined: number, rpCarry: number, spawned: boolean,
}
local St = { all = {} :: { [Player]: S }, event = nil :: string?, globalTier = 0 }
St.changed = {} :: { (S) -> () } -- вызываются после пересчёта экономики

function St.get(p: Player): S?
	return St.all[p]
end
function St.input(s: S): Economy.Input
	local now = os.time()
	return {
		owned = s.p.owned, up = s.p.up, tech = s.p.tech, prestige = s.p.prestige, passes = s.passes,
		boost = { income = s.p.boosts.income > now and 2 or 1, speed = s.p.boosts.speed > now and 2 or 1 },
		event = St.event, globalTier = St.globalTier, likesBonus = math.min(0.1, s.p.likes * 0.002),
	}
end
function St.recompute(s: S)
	s.stats = Economy.compute(St.input(s))
	s.full = true
	for _, f in St.changed do
		f(s)
	end
end
function St.recomputeAll()
	for _, s in St.all do
		St.recompute(s)
	end
end
function St.addCash(s: S, n: number, earned: boolean?)
	if n ~= n or n <= 0 then
		return
	end
	s.p.cash = math.min(s.p.cash + n, 1e18)
	if earned ~= false then
		s.p.stats.earned = math.min(s.p.stats.earned + n, 9e15)
	end
	s.tick = true
end
function St.addGems(s: S, n: number)
	s.p.gems = math.min(s.p.gems + n, 1e9)
	s.tick = true
end
function St.addRP(s: S, n: number)
	s.p.rp = math.min(s.p.rp + n, 1e12)
	s.tick = true
end
function St.spend(s: S, cur: string, n: number): boolean
	if s.p[cur] < n then
		return false
	end
	s.p[cur] -= n
	s.tick = true
	return true
end
function St.stored(s: S): number
	local t = 0
	for _, v in s.p.storage do
		t += v
	end
	return t
end
-- Награда «в секундах дохода»: одинаково заметна на любой стадии игры
function St.worth(s: S, seconds: number, min: number): number
	return math.max(min, math.floor(s.stats.income * seconds))
end

local function list(set: { [string]: boolean }): { string }
	local o = {}
	for k in set do
		table.insert(o, k)
	end
	return o
end
function St.view(s: S): any
	local p = s.p
	local liked = {}
	for k in p.quests.liked do
		table.insert(liked, k)
	end
	return {
		cash = p.cash, gems = p.gems, rp = p.rp, prestige = p.prestige, storage = p.storage, owned = list(p.owned), up = p.up, tech = list(p.tech),
		stats = p.stats, cosOwned = list(p.cos.owned), eq = p.cos.eq, quests = { day = p.quests.day, prog = p.quests.prog, claimed = p.quests.claimed, stage = p.quests.stage or 1 },
		daily = p.daily, contracts = p.contracts, boosts = p.boosts, likes = p.likes, fragments = p.fragments, secret = p.secret, secretAt = p.secretAt, experimentAt = p.experimentAt,
		settings = p.settings, plot = s.plot, passes = list(s.passes), liked = liked, globalTier = St.globalTier, event = St.event, now = os.time(),
	}
end
function St.start()
	Net.on("Sync", {}, 2, function(p)
		local s = St.all[p]
		if s then
			s.full = true
		end
		return s ~= nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			for pl, s in St.all do
				if s.full then
					s.full, s.tick = false, false
					Net.send(pl, "state", St.view(s))
				elseif s.tick then
					s.tick = false
					Net.send(pl, "tick", { c = s.p.cash, g = s.p.gems, r = s.p.rp, s = s.p.storage })
				end
			end
		end
	end)
end
St.Config = Config
return St
