--!strict
-- Участки: выдача, покупка объектов, коллайдеры, площадки покупки и реплицируемое описание фабрики.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)
local Layout = require(Shared.Layout)
local Models = require(Shared.Models)
local Net = require(script.Parent.Net)
local St = require(script.Parent.State)
local Items, World = Config.Items, Config.World

local P = {}
P.onBuilt = {} :: { (St.S, any) -> () }
local MAX_PADS = 6

local root = Instance.new("Folder")
root.Name = "PlotState"
local colRoot = Instance.new("Folder")
colRoot.Name = "PlotColliders"
local padRoot = Instance.new("Folder")
padRoot.Name = "Pads"
type Plot = { i: number, cf: CFrame, state: Configuration, items: Folder, cols: Folder, pads: Folder, owner: Player? }
local plots: { Plot } = {}
P.plots = plots

for i, cf in World.plots do
	local st = Instance.new("Configuration")
	st.Name = "Plot" .. i
	st:SetAttribute("Owner", 0)
	local it = Instance.new("Folder")
	it.Name = "Items"
	it.Parent = st
	st.Parent = root
	local cols = Instance.new("Folder")
	cols.Name = "Plot" .. i
	cols.Parent = colRoot
	local pads = Instance.new("Folder")
	pads.Name = "Plot" .. i
	pads.Parent = padRoot
	plots[i] = { i = i, cf = cf, state = st, items = it, cols = cols, pads = pads, owner = nil }
end

local function collider(pl: Plot, id: string, size: Vector3, cf: CFrame): Part
	local c = Instance.new("Part")
	c.Name = id
	c.Anchored = true
	c.Transparency = 1
	c.CastShadow = false
	c.CanTouch = false
	c.Size = size
	c.CFrame = cf
	c.Parent = pl.cols
	return c
end

local function buildColliders(pl: Plot, it: any)
	if it.kind == "belt" then
		for _, s in Layout.segments(it.line) do
			local mid, d = (s.a + s.b) / 2, s.b - s.a
			local along = math.abs(d.X) > math.abs(d.Z)
			local size = along and Vector3.new(d.Magnitude, 3, 5) or Vector3.new(5, 3, d.Magnitude + 5.4)
			local c = collider(pl, it.id, size, pl.cf * CFrame.new(mid + Vector3.new(0, 1.5, 0)))
			-- Лента действительно везёт того, кто на неё встал
			c.AssemblyLinearVelocity = pl.cf:VectorToWorldSpace(d.Unit) * 9
		end
	elseif it.model and it.kind ~= "robot" then
		local base = Layout.itemCFrame(pl.cf, it)
		for _, c in Models[it.model].cols do
			collider(pl, it.id, c.s, base * CFrame.new(c.o) * CFrame.Angles(0, math.rad(c.ry), 0))
		end
	end
end

-- Выталкивает персонажей из-под новой постройки
local function eject(pl: Plot, it: any)
	if not it.model or it.kind == "robot" then
		return
	end
	local half = Vector3.zero
	for _, c in Models[it.model].cols do
		half = half:Max(Vector3.new(math.abs(c.o.X) + c.s.X / 2, 0, math.abs(c.o.Z) + c.s.Z / 2))
	end
	local base = Layout.itemCFrame(pl.cf, it)
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if ch and hrp then
			local l = base:PointToObjectSpace(hrp.Position)
			if math.abs(l.X) < half.X + 1 and math.abs(l.Z) < half.Z + 1 and l.Y < 20 then
				ch:PivotTo(CFrame.new(base:PointToWorldSpace(Vector3.new(l.X, 3.5, half.Z + 2.6))) * hrp.CFrame.Rotation)
			end
		end
	end
end

local function place(pl: Plot, it: any)
	local c = Instance.new("Configuration")
	c.Name = it.id
	c:SetAttribute("At", Workspace:GetServerTimeNow())
	c.Parent = pl.items
	buildColliders(pl, it)
end

local buyItem: (Player, string) -> (boolean, string?)

function P.refreshPads(s: St.S)
	local pl = plots[s.plot]
	if not pl then
		return
	end
	local want, n = {}, 0
	local avail = {}
	for _, it in Items.list do
		if not Economy.locked(s.p.owned, s.p.tech, it.id) then
			table.insert(avail, it)
		end
	end
	table.sort(avail, function(a, b)
		return a.price < b.price
	end)
	for _, it in avail do
		if n < MAX_PADS then
			n += 1
			want[it.id] = it
		end
	end
	for _, c in pl.pads:GetChildren() do
		if not want[c.Name] then
			c:Destroy()
		end
	end
	for id, it in want do
		if not pl.pads:FindFirstChild(id) then
			local pad = Instance.new("Part")
			pad.Name = id
			pad.Anchored = true
			pad.CanCollide = false
			pad.Transparency = 1
			pad.CastShadow = false
			pad.Size = Vector3.new(5.6, 5, 5.6)
			pad.CFrame = pl.cf * CFrame.new(it.pos + Vector3.new(0, 2.5, 0))
			pad:SetAttribute("Item", id)
			pad:SetAttribute("Plot", pl.i)
			pad:AddTag("NIPad")
			local busy = false
			pad.Touched:Connect(function(hit)
				local owner = pl.owner
				if busy or not owner or not owner.Character or not hit:IsDescendantOf(owner.Character) then
					return
				end
				busy = true
				local ok, why = buyItem(owner, id)
				if not ok and why == "cash" then
					Net.send(owner, "poor", id)
				end
				task.wait(ok and 0.1 or 1)
				busy = false
			end)
			pad.Parent = pl.pads
		end
	end
end

function P.publish(s: St.S)
	local pl = plots[s.plot]
	if not pl then
		return
	end
	local st = pl.state
	local score, stars = Economy.rating(s.p.owned, s.p.up, s.p.prestige, s.p.likes)
	st:SetAttribute("Rating", score)
	st:SetAttribute("Stars", stars)
	st:SetAttribute("Likes", s.p.likes)
	st:SetAttribute("Prestige", s.p.prestige)
	st:SetAttribute("Vip", s.passes.vip == true)
	st:SetAttribute("Eff", math.floor(s.stats.eff * 100) / 100)
	st:SetAttribute("Income", math.floor(s.stats.income))
	st:SetAttribute("Robots", s.stats.robots)
	for slot, id in s.p.cos.eq do
		st:SetAttribute("eq_" .. slot, id)
	end
	for _, u in Config.Upgrades.list do
		st:SetAttribute("up_" .. u.id, s.p.up[u.id] or 0)
	end
	for id, L in s.stats.lines do
		if L.built then
			st:SetAttribute("travel_" .. id, math.floor(L.travel * 10) / 10)
			st:SetAttribute("rate_" .. id, math.floor(L.rate * 1000) / 1000)
		end
	end
	local pl_ = s.player
	pl_:SetAttribute("Stars", stars)
	pl_:SetAttribute("Vip", s.passes.vip == true)
	pl_:SetAttribute("Prestige", s.p.prestige)
end

buyItem = function(p: Player, id: string): (boolean, string?)
	local s = St.get(p)
	if not s or s.plot == 0 then
		return false, "Нет участка"
	end
	local it = Items.byId[id]
	if not it then
		return false, "Нет такого объекта"
	end
	local why, what = Economy.locked(s.p.owned, s.p.tech, id)
	if why == "owned" then
		return false, "Уже построено"
	elseif why == "req" then
		return false, "Сначала постройте: " .. Items.byId[what :: string].name
	elseif why == "tech" then
		return false, "Нужна технология: " .. Config.Tech.byId[what :: string].name
	end
	if not St.spend(s, "cash", it.price) then
		return false, "cash"
	end
	s.p.owned[id] = true
	s.p.stats.built += 1
	local pl = plots[s.plot]
	place(pl, it)
	eject(pl, it)
	St.recompute(s)
	P.refreshPads(s)
	Net.send(p, "built", { id = id })
	for _, f in P.onBuilt do
		task.spawn(f, s, it)
	end
	return true, nil
end
P.buy = buyItem

function P.assign(s: St.S): boolean
	for _, pl in plots do
		if not pl.owner then
			pl.owner = s.player
			s.plot = pl.i
			pl.state:SetAttribute("Owner", s.player.UserId)
			pl.state:SetAttribute("OwnerName", s.player.DisplayName)
			s.player:SetAttribute("Plot", pl.i)
			for _, it in Items.list do
				if s.p.owned[it.id] then
					place(pl, it)
				end
			end
			P.publish(s)
			P.refreshPads(s)
			return true
		end
	end
	return false
end
function P.clear(i: number)
	local pl = plots[i]
	if not pl then
		return
	end
	pl.items:ClearAllChildren()
	pl.cols:ClearAllChildren()
	pl.pads:ClearAllChildren()
	for k in pl.state:GetAttributes() do
		pl.state:SetAttribute(k, nil)
	end
	pl.state:SetAttribute("Owner", 0)
	pl.owner = nil
end
-- Полная перестройка участка (после престижа)
function P.rebuild(s: St.S)
	local pl = plots[s.plot]
	pl.items:ClearAllChildren()
	pl.cols:ClearAllChildren()
	pl.pads:ClearAllChildren()
	for k in pl.state:GetAttributes() do
		if k:match("^rate_") or k:match("^travel_") or k:match("^stall_") then
			pl.state:SetAttribute(k, nil)
		end
	end
	for _, it in Items.list do
		if s.p.owned[it.id] then
			place(pl, it)
		end
	end
	St.recompute(s)
	P.refreshPads(s)
end
function P.entrance(i: number): CFrame
	return World.plots[i] * CFrame.new(World.GATE_X, 3.5, World.PLOT_FRONT - 12)
end

function P.start()
	root.Parent = ReplicatedStorage
	colRoot.Parent = Workspace
	padRoot.Parent = Workspace
	table.insert(St.changed, P.publish)
	Net.on("Buy", { "string" }, 6, function(p, id)
		local ok, why = buyItem(p, id)
		if why == "cash" then
			why = "Не хватает денег"
		end
		return ok, why
	end)
end
return P
