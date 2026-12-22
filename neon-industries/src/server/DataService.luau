--!strict
-- Профили игроков: блокировка сессии, повторы с задержкой, автосохранение, миграции, защита от потери данных.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)

local D = {}
local STORE, VERSION = "NeonIndustries_v1", 2
local LOCK_TTL = 600 -- сервер считается мёртвым, если не обновлял блокировку 10 минут
local AUTOSAVE = 120

local TEMPLATE = {
	v = VERSION,
	cash = Economy.START_CASH, gems = 25, rp = 0, prestige = 0,
	owned = {}, up = {}, tech = {}, storage = {},
	stats = { earned = 0, produced = 0, sold = 0, built = 0, upgrades = 0, mined = 0, contracts = 0, launches = 0, playtime = 0 },
	cos = { owned = {}, eq = table.clone(Config.Cosmetics.defaults) },
	quests = { day = 0, prog = {}, claimed = {}, visited = {}, liked = {} },
	daily = { last = 0, streak = 0 },
	contracts = { active = {}, offers = {}, refresh = 0 },
	boosts = { income = 0, speed = 0 },
	likes = 0, fragments = {}, secret = false, secretAt = 0, experimentAt = 0,
	receipts = {}, testPasses = {},
	settings = { music = 0.6, sfx = 0.8, quality = "auto", keep = {} },
	seen = 0, tutorial = 0,
}
export type Profile = typeof(TEMPLATE)
type Session = { profile: any, dirty: boolean, saving: boolean, temp: boolean, released: boolean }
local sessions: { [Player]: Session } = {}

local store: any
local offline = false
do
	local ok, r = pcall(function()
		return DataStoreService:GetDataStore(STORE)
	end)
	if ok then
		store = r
	else
		offline = true
		warn("[Data] DataStore недоступен (" .. tostring(r) .. "). Прогресс живёт только в этой сессии.")
	end
end

local function deep(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = deep(x)
	end
	return o
end
-- Достраивает недостающие поля и отбрасывает поля неверного типа
local function reconcile(data: any, tpl: any)
	for k, d in tpl do
		if type(data[k]) ~= type(d) then
			data[k] = deep(d)
		elseif type(d) == "table" and next(d) ~= nil and k ~= "offers" then
			reconcile(data[k], d)
		end
	end
	return data
end
local function sane(n: any): boolean
	return type(n) == "number" and n == n and n >= 0 and n < 1e30
end
local MIGRATE: { [number]: (any) -> () } = {
	-- v1 -> v2: уровни улучшений ограничены новым максимумом
	[1] = function(p)
		for k, l in p.up or {} do
			p.up[k] = math.min(l, Config.Upgrades.MAX)
		end
	end,
}
local function clean(p: any): any
	p = type(p) == "table" and p or {}
	for v = p.v or VERSION, VERSION - 1 do
		if MIGRATE[v] then
			MIGRATE[v](p)
		end
	end
	p.v = VERSION
	reconcile(p, TEMPLATE)
	for _, k in { "cash", "gems", "rp", "prestige", "likes" } do
		if not sane(p[k]) then
			p[k] = (TEMPLATE :: any)[k]
		end
	end
	for id: any in table.clone(p.owned) do
		if not Config.Items.byId[id] then
			p.owned[id] = nil
		end
	end
	for id: any, l: any in table.clone(p.up) do
		if not Config.Upgrades.byId[id] or not sane(l) then
			p.up[id] = nil
		else
			p.up[id] = math.clamp(math.floor(l), 0, Config.Upgrades.MAX)
		end
	end
	for id: any, n: any in table.clone(p.storage) do
		if not Config.Resources.byId[id] or not sane(n) then
			p.storage[id] = nil
		end
	end
	for slot, id in p.cos.eq do
		local c = Config.Cosmetics.byId[id]
		if not c or c.slot ~= slot then
			p.cos.eq[slot] = (Config.Cosmetics.defaults :: any)[slot]
		end
	end
	return p
end
D._clean = clean

local function retry(n: number, f: () -> any): (boolean, any)
	local err
	for i = 1, n do
		local ok, r = pcall(f)
		if ok then
			return true, r
		end
		err = r
		if i < n then
			task.wait(math.min(8, 0.5 * 2 ^ i))
		end
	end
	return false, err
end

local function key(p: Player): string
	return "u" .. p.UserId
end

-- Возвращает профиль или nil (игрок кикнут или вышел)
function D.load(p: Player): any?
	if offline then
		local prof = clean(nil)
		sessions[p] = { profile = prof, dirty = false, saving = false, temp = true, released = false }
		return prof
	end
	local got, blocked
	for attempt = 1, 8 do
		blocked = false
		local ok, err = retry(5, function()
			got = nil
			blocked = false
			store:UpdateAsync(key(p), function(old: any): any
				old = type(old) == "table" and old or { data = nil }
				local lock = old.lock
				if lock and lock.job ~= game.JobId and os.time() - lock.t < LOCK_TTL then
					blocked = true
					return nil -- занято другим сервером: ничего не пишем
				end
				old.lock = { job = game.JobId, t = os.time() }
				got = old
				return old
			end)
			return true
		end)
		if not ok then
			if RunService:IsStudio() then
				-- В Studio без опубликованной игры или без доступа к API играем без сохранения
				warn("[Data] Нет доступа к DataStore: " .. tostring(err) .. ". Включите Game Settings → Security → Studio Access to API Services.")
				local prof = clean(nil)
				sessions[p] = { profile = prof, dirty = false, saving = false, temp = true, released = false }
				return prof
			end
			p:Kick("Не удалось загрузить сохранение. Прогресс в безопасности — зайдите ещё раз через минуту.")
			return nil
		end
		if not blocked then
			break
		end
		if p.Parent == nil then
			return nil
		end
		task.wait(4 + attempt)
	end
	if blocked or not got then
		p:Kick("Ваша фабрика ещё сохраняется на другом сервере. Зайдите через пару минут.")
		return nil
	end
	local prof = clean(got.data)
	if p.Parent == nil then
		-- Игрок вышел во время загрузки: снимаем блокировку
		sessions[p] = { profile = prof, dirty = true, saving = false, temp = false, released = false }
		D.release(p)
		return nil
	end
	sessions[p] = { profile = prof, dirty = false, saving = false, temp = false, released = false }
	return prof
end

function D.get(p: Player): any?
	local s = sessions[p]
	return s and s.profile
end
function D.isTemp(p: Player): boolean
	local s = sessions[p]
	return s ~= nil and s.temp
end

-- Запись. release снимает блокировку сессии. true — данные точно в хранилище.
function D.save(p: Player, release: boolean?): boolean
	local s = sessions[p]
	if not s or s.released then
		return false
	end
	if s.temp then
		return true
	end
	while s.saving do
		task.wait(0.1)
	end
	if s.released then
		return false
	end
	s.saving = true
	s.profile.seen = os.time()
	local lost = false
	local ok, err = retry(release and 6 or 4, function()
		local snap = deep(s.profile)
		store:UpdateAsync(key(p), function(old: any): any
			lost = false
			if type(old) == "table" and old.lock and old.lock.job ~= game.JobId and os.time() - old.lock.t < LOCK_TTL then
				lost = true -- сессию забрал другой сервер, его данные новее
				return nil
			end
			return { data = snap, lock = if release then nil else { job = game.JobId, t = os.time() } }
		end)
		return true
	end)
	s.saving = false
	if not ok then
		warn("[Data] Сохранение " .. p.Name .. " не удалось: " .. tostring(err))
		return false
	end
	if lost then
		s.released = true
		if p.Parent then
			p:Kick("Сессия открыта на другом сервере.")
		end
		return false
	end
	if release then
		s.released = true
	end
	return true
end
function D.release(p: Player)
	D.save(p, true)
	sessions[p] = nil
end

function D.start(beforeSave: (Player) -> ())
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for p in table.clone(sessions) do
				if p.Parent then
					task.spawn(D.save, p)
					task.wait(0.4) -- размазываем запросы по времени
				end
			end
		end
	end)
	game:BindToClose(function()
		local left = 0
		for _, p in Players:GetPlayers() do
			if sessions[p] then
				left += 1
				task.spawn(function()
					beforeSave(p)
					D.release(p)
					left -= 1
				end)
			end
		end
		local t = os.clock()
		while left > 0 and os.clock() - t < 25 do
			task.wait(0.1)
		end
	end)
end

-- Общие хранилища (рейтинги, глобальная цель) с той же обработкой ошибок
function D.shared(name: string, ordered: boolean?): any?
	if offline then
		return nil
	end
	local ok, r = pcall(function()
		return ordered and DataStoreService:GetOrderedDataStore(name) or DataStoreService:GetDataStore(name)
	end)
	return ok and r or nil
end
D.retry = retry
return D
