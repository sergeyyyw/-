--!strict
-- Единая точка входа для клиентских запросов: проверка типов, частоты и загрузки профиля.
-- Клиент присылает только намерение («купить X»); суммы, цены и результаты считает сервер.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = {}
type Handler = { args: { string }, fn: (Player, ...any) -> ...any, rate: number }
local handlers: { [string]: Handler } = {}
local buckets: { [Player]: { [string]: { t: number, n: number } } } = {}
local strikes: { [Player]: number } = {}
local ready: (Player) -> boolean = function()
	return false
end

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local action = Instance.new("RemoteFunction")
action.Name = "Action"
action.Parent = folder
local event = Instance.new("RemoteEvent")
event.Name = "Event"
event.Parent = folder

function Net.on(name: string, args: { string }, rate: number, fn: (Player, ...any) -> ...any)
	handlers[name] = { args = args, fn = fn, rate = rate }
end

function Net.send(p: Player, kind: string, payload: any?)
	event:FireClient(p, kind, payload)
end
function Net.all(kind: string, payload: any?)
	event:FireAllClients(kind, payload)
end
function Net.toast(p: Player, text: string, style: string?)
	event:FireClient(p, "toast", { text = text, style = style or "info" })
end

local function allowed(p: Player, name: string, rate: number): boolean
	local b = buckets[p]
	if not b then
		b = {}
		buckets[p] = b
	end
	local now = os.clock()
	local x = b[name]
	if not x then
		x = { t = now, n = rate }
		b[name] = x
	end
	-- ведро токенов: rate запросов в секунду с запасом на 1 с
	x.n = math.min(rate, x.n + (now - x.t) * rate)
	x.t = now
	if x.n < 1 then
		strikes[p] = (strikes[p] or 0) + 1
		if strikes[p] > 600 then
			p:Kick("Слишком много запросов к серверу.")
		end
		return false
	end
	x.n -= 1
	return true
end

function Net.dispatch(p: Player, name: any, ...: any): (boolean, any)
	local h: Handler? = if type(name) == "string" then handlers[name] else nil
	if not h then
		return false, "Неизвестная команда"
	end
	if not ready(p) then
		return false, "Профиль ещё загружается"
	end
	if not allowed(p, name, h.rate) then
		return false, "Слишком часто"
	end
	local a = table.pack(...)
	if a.n > #h.args then
		return false, "Неверные аргументы"
	end
	for i, want in h.args do
		local v = a[i]
		local ok = typeof(v) == want
		if ok and want == "number" then
			ok = v == v and math.abs(v) < 1e15
		elseif ok and want == "string" then
			ok = #v <= 64
		end
		if not ok then
			return false, "Неверные аргументы"
		end
	end
	local ok, good, msg = pcall(h.fn, p, table.unpack(a, 1, a.n))
	if not ok then
		warn("[Net] " .. name .. ": " .. tostring(good))
		return false, "Внутренняя ошибка"
	end
	return good ~= false, msg
end

function Net.start(isReady: (Player) -> boolean)
	ready = isReady
	action.OnServerInvoke = Net.dispatch
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
		strikes[p] = nil
	end)
end
return Net
