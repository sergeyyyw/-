-- Имитация среды Roblox для Lune. Проверяет каждое обращение к свойствам, методам и событиям
-- по официальному API Dump: опечатка или неверный тип — ошибка, как в Studio.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local R = require("@lune/roblox") :: any
local API = serde.decode("json", fs.readFile("tests/api.json")) :: any

local M: any = { errors = {}, warnings = {}, prints = {}, unimplemented = {}, now = 0, epoch = 1_800_000_000, latency = 0 }

-- ───────────────────────────── планировщик с виртуальным временем
local queue: { any } = {}
local seq = 0
local current: any
local function report(co, err)
	table.insert(M.errors, tostring(err) .. "\n" .. debug.traceback(co))
end
local function resume(co, ...)
	if coroutine.status(co) ~= "suspended" then
		return
	end
	local prev = current
	current = co
	local ok, err = coroutine.resume(co, ...)
	current = prev
	if not ok then
		report(co, err)
	end
end
local function at(t, co, ...)
	seq += 1
	table.insert(queue, { t = t, s = seq, co = co, a = table.pack(...) })
end
local function toco(f)
	return type(f) == "thread" and f or coroutine.create(f)
end
local task_ = {}
function task_.spawn(f, ...)
	local co = toco(f)
	resume(co, ...)
	return co
end
function task_.defer(f, ...)
	local co = toco(f)
	at(M.now, co, ...)
	return co
end
function task_.delay(t, f, ...)
	local co = toco(f)
	at(M.now + (t or 0), co, ...)
	return co
end
function task_.wait(t)
	local s = M.now
	at(M.now + math.max(t or 0, 1 / 60), coroutine.running())
	coroutine.yield()
	return M.now - s
end
function task_.cancel(co)
	for i = #queue, 1, -1 do
		if queue[i].co == co then
			table.remove(queue, i)
		end
	end
	pcall(coroutine.close, co)
end
function task_.synchronize() end
function task_.desynchronize() end

-- ───────────────────────────── сигналы
local Signal = {}
Signal.__index = Signal
local Conn = {}
Conn.__index = Conn
function Conn:Disconnect()
	self.Connected = false
	local i = table.find(self.sig.h, self)
	if i then
		table.remove(self.sig.h, i)
	end
end
function Signal.new(name)
	return setmetatable({ h = {}, w = {}, n = name }, Signal)
end
function Signal:Connect(f)
	assert(type(f) == "function", "Connect: нужна функция (" .. tostring(self.n) .. ")")
	local c = setmetatable({ Connected = true, sig = self, f = f }, Conn)
	table.insert(self.h, c)
	return c
end
function Signal:Once(f)
	local c
	c = self:Connect(function(...)
		c:Disconnect()
		f(...)
	end)
	return c
end
function Signal:Wait()
	table.insert(self.w, coroutine.running())
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, c in table.clone(self.h) do
		if c.Connected then
			task_.spawn(c.f, ...)
		end
	end
	local w = self.w
	self.w = {}
	for _, co in w do
		resume(co, ...)
	end
end
M.Signal = Signal

-- ───────────────────────────── экземпляры
local I: any = {}
local methods: any = {}
local derived: any = {}
local setters: any = {}
local NUM = { int = true, int64 = true, float = true, double = true }
local ALIAS = { string = "string", bool = "boolean", Content = "Content", ContentId = "string", CoordinateFrame = "CFrame", BinaryString = "string", ProtectedString = "string" }

local function classInfo(cn)
	local c = API[cn]
	if not c then
		error(("Класс %s не существует"):format(tostring(cn)), 3)
	end
	return c
end
local lookupCache = {}
local function lookup(cn, k)
	local key = cn .. "|" .. k
	local hit = lookupCache[key]
	if hit ~= nil then
		return hit or nil
	end
	local c = cn
	while c and API[c] do
		local a = API[c]
		local res
		if a.p[k] then
			res = { "p", a.p[k][1], a.p[k][2] == 1 }
		elseif table.find(a.f, k) then
			res = { "f" }
		elseif table.find(a.e, k) then
			res = { "e" }
		elseif table.find(a.e, "=" .. k) then
			res = { "c" }
		end
		if res then
			lookupCache[key] = res
			return res
		end
		c = a.s
	end
	lookupCache[key] = false
	return nil
end
local function isA(cn, base)
	while cn and API[cn] do
		if cn == base then
			return true
		end
		cn = API[cn].s
	end
	return false
end
local DEF: any = {
	string = "", bool = false, Vector3 = R.Vector3.zero, Vector2 = R.Vector2.new(), CFrame = R.CFrame.identity, CoordinateFrame = R.CFrame.identity, Color3 = R.Color3.new(), UDim2 = R.UDim2.new(), UDim = R.UDim.new(), ContentId = "",
	NumberRange = R.NumberRange.new(0), Rect = R.Rect.new(0, 0, 0, 0), Font = R.Font.new("rbxasset://fonts/families/Montserrat.json"),
}
local CLASSDEF: any = {
	BasePart = { Size = R.Vector3.new(4, 1.2, 2), Color = R.Color3.fromRGB(163, 162, 165), CanCollide = true, CanTouch = true, CanQuery = true, CastShadow = true },
	GuiObject = { Visible = true, BackgroundColor3 = R.Color3.fromRGB(163, 162, 165), BorderSizePixel = 1, ZIndex = 1 },
	UIListLayout = { VerticalAlignment = R.Enum.VerticalAlignment.Top, HorizontalAlignment = R.Enum.HorizontalAlignment.Left }, TextLabel = { TextYAlignment = R.Enum.TextYAlignment.Center, TextXAlignment = R.Enum.TextXAlignment.Center }, LayerCollector = { Enabled = true }, UIScale = { Scale = 1 }, Humanoid = { Health = 100, MaxHealth = 100, WalkSpeed = 16 }, Camera = { ViewportSize = R.Vector2.new(1600, 900), FieldOfView = 70 },
	Part = { Shape = R.Enum.PartType.Block }, Sound = { Volume = 0.5, PlaybackSpeed = 1 }, Instance = { Archivable = true }, Model = {}, ParticleEmitter = { Enabled = true }, Light = { Enabled = true }, Beam = { Enabled = true }, Trail = { Enabled = true }, ProximityPrompt = { Enabled = true },
}
local function default(cn, k, ty)
	local c = cn
	while c and API[c] do
		if CLASSDEF[c] and CLASSDEF[c][k] ~= nil then
			return CLASSDEF[c][k]
		end
		c = API[c].s
	end
	if NUM[ty] then
		return 0
	end
	if ty:sub(1, 2) == "E:" then
		local e = R.Enum[ty:sub(3)]
		return e and e:GetEnumItems()[1]
	end
	return DEF[ty]
end

local function typeOf(v)
	local mt = type(v) == "table" and getmetatable(v)
	if mt == I then
		return "Instance"
	elseif mt == Signal then
		return "RBXScriptSignal"
	elseif mt == Conn then
		return "RBXScriptConnection"
	elseif type(mt) == "table" and mt.__rbxtype then
		return mt.__rbxtype
	end
	return typeof(v)
end
M.typeof = typeOf

local function check(self, k, info, v)
	local ty = info[2]
	local tv = typeOf(v)
	local ok
	if NUM[ty] then
		ok = tv == "number" and v == v
	elseif ty:sub(1, 2) == "E:" then
		ok = (tv == "EnumItem" and tostring(v):find("Enum." .. ty:sub(3) .. ".", 1, true) ~= nil) or tv == "number"
	elseif ty:sub(1, 2) == "I:" then
		ok = v == nil or (tv == "Instance" and isA(v.ClassName, ty:sub(3)))
	elseif ty == "Content" then
		ok = tv == "Content"
	else
		ok = tv == (ALIAS[ty] or ty) or (v == nil and ty == "PhysicalProperties")
	end
	if not ok then
		error(("%s.%s: ожидается %s, получено %s (%s)"):format(self.ClassName, k, ty, tv, tostring(v)), 3)
	end
end

local function sig(self, k)
	local s = self._s[k]
	if not s then
		s = Signal.new(self.ClassName .. "." .. k)
		self._s[k] = s
	end
	return s
end

local tags: any = {}
local tagSig: any = {}
local function fireTag(kind, inst, tag)
	local s = tagSig[kind .. tag]
	if s then
		s:Fire(inst)
	end
end
local function inGame(x)
	while x do
		if x == M.game then
			return true
		end
		x = x._p.Parent
	end
	return false
end
local function each(x, f)
	f(x)
	for _, c in table.clone(x._c) do
		each(c, f)
	end
end
local function setParent(self, new)
	local old = self._p.Parent
	if old == new then
		return
	end
	if self._dead then
		error("The Parent property of " .. self.Name .. " is locked (уничтожен)", 3)
	end
	local a = new
	while a do
		assert(a ~= self, "циклический Parent")
		a = a._p.Parent
	end
	local was = inGame(self)
	if old then
		table.remove(old._c, table.find(old._c, self))
	end
	self._p.Parent = new
	if new then
		table.insert(new._c, self)
	end
	local is = inGame(self)
	if old then
		sig(old, "ChildRemoved"):Fire(self)
	end
	if was and not is then
		each(self, function(x)
			for t in x._t do
				fireTag("-", x, t)
			end
		end)
	end
	if new then
		sig(new, "ChildAdded"):Fire(self)
		local p = new
		while p do
			if p._s.DescendantAdded then
				each(self, function(x)
					p._s.DescendantAdded:Fire(x)
				end)
			end
			p = p._p.Parent
		end
	end
	if is and not was then
		each(self, function(x)
			for t in x._t do
				fireTag("+", x, t)
			end
		end)
	end
	if self._s.AncestryChanged then
		self._s.AncestryChanged:Fire(self, new)
	end
end

function I.__index(self, k)
	if type(k) == "string" and k:sub(1, 1) == "_" then
		return nil
	end
	local m = methods[self._cn] and methods[self._cn][k]
	if m then
		return m
	end
	if k == "ClassName" then
		return self._cn
	end
	local v = self._p[k]
	if v ~= nil then
		return v
	end
	local d = derived[k]
	if d and lookup(self._cn, k) and not ((k == "Position" or k == "Orientation") and not lookup(self._cn, "CFrame")) then
		return d(self)
	end
	local info = lookup(self._cn, k)
	if info then
		if info[1] == "p" then
			if info[2]:sub(1, 1) == "!" then
				error(("%s.%s нельзя читать из скрипта"):format(self._cn, k), 2)
			end
			return default(self._cn, k, info[2])
		elseif info[1] == "e" then
			return sig(self, k)
		elseif info[1] == "c" then
			error("callback " .. k .. " только для записи", 2)
		else
			local c = self._cn
			while c and API[c] do
				if methods[c] and methods[c][k] then
					return methods[c][k]
				end
				c = API[c].s
			end
			M.unimplemented[self._cn .. ":" .. k] = true
			return function() end
		end
	end
	for _, c in self._c do
		if c.Name == k then
			return c
		end
	end
	error(("%s is not a valid member of %s \"%s\""):format(tostring(k), self._cn, self:GetFullName()), 2)
end
function I.__newindex(self, k, v)
	if k:sub(1, 1) == "_" then
		rawset(self, k, v)
		return
	end
	if k == "Parent" then
		if v ~= nil then
			assert(typeOf(v) == "Instance", "Parent: ожидается Instance")
		end
		return setParent(self, v)
	end
	local info = lookup(self._cn, k)
	if not info then
		error(("%s is not a valid member of %s"):format(tostring(k), self._cn), 2)
	end
	if info[1] == "c" then
		self._cb[k] = v
		return
	end
	if info[1] ~= "p" then
		error("нельзя присвоить " .. k, 2)
	end
	if not info[3] then
		error(("%s.%s только для чтения"):format(self._cn, k), 2)
	end
	check(self, k, info, v)
	if NUM[info[2]] and info[2]:sub(1, 3) == "int" then
		v = math.floor(v)
	end
	local st = setters[k]
	if st and st(self, v) then
		return
	end
	if self._p[k] == v then
		return
	end
	self._p[k] = v
	if self._s["$" .. k] then
		self._s["$" .. k]:Fire()
	end
	if self._s.Changed then
		self._s.Changed:Fire(isA(self._cn, "ValueBase") and v or k)
	end
end
I.__tostring = function(self)
	return self._p.Name
end

local count = 0
local function create(cn)
	classInfo(cn)
	count += 1
	return setmetatable({ _cn = cn, _p = { Name = cn }, _c = {}, _s = {}, _a = {}, _t = {}, _cb = {}, _id = count }, I)
end
M.create = create
local Instance_ = {
	new = function(cn, parent)
		if table.find(classInfo(cn).t, "NotCreatable") then
			error("Unable to create an Instance of type " .. cn, 2)
		end
		local x = create(cn)
		if parent then
			x.Parent = parent
		end
		return x
	end,
	fromExisting = function(x)
		return x:Clone()
	end,
}

-- свойства-проекции
derived.Position = function(s)
	return s.CFrame.Position
end
derived.Orientation = function(s)
	local x, y, z = s.CFrame:ToOrientation()
	return R.Vector3.new(math.deg(x), math.deg(y), math.deg(z))
end
derived.WorldPosition = function(s)
	return (s.Parent.CFrame * s.CFrame).Position
end
derived.WorldCFrame = function(s)
	return s.Parent.CFrame * s.CFrame
end
derived.AbsoluteSize = function(s)
	local cam = M.workspace.CurrentCamera.ViewportSize
	if isA(s._cn, "LayerCollector") or not s.Parent then
		return cam
	end
	local p = s.Parent.AbsoluteSize
	local z = s.Size
	return R.Vector2.new(p.X * z.X.Scale + z.X.Offset, p.Y * z.Y.Scale + z.Y.Offset)
end
derived.AbsolutePosition = function()
	return R.Vector2.new()
end
derived.AbsoluteContentSize = function()
	return R.Vector2.new(300, 300)
end
derived.TextBounds = function(s)
	return R.Vector2.new(#s.Text * 7, 16)
end
derived.PrimaryPart = function()
	return nil
end
setters.Position = function(s, v)
	if isA(s._cn, "BasePart") or s._cn == "Attachment" then
		s.CFrame = s.CFrame.Rotation + v
		return true
	end
	return false
end
setters.Orientation = function(s, v)
	s.CFrame = R.CFrame.new(s.CFrame.Position) * R.CFrame.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
	return true
end
setters.Playing = function(s, v)
	s._p.Playing = v
	return true
end

-- ───────────────────────────── методы
local In: any = {}
methods.Instance = In
function In:GetFullName()
	local n, p = self.Name, self._p.Parent
	while p do
		n = p.Name .. "." .. n
		p = p._p.Parent
	end
	return n
end
function In:IsA(c)
	classInfo(c)
	return isA(self._cn, c)
end
function In:GetChildren()
	return table.clone(self._c)
end
function In:GetDescendants()
	local o = {}
	for _, c in self._c do
		each(c, function(x)
			table.insert(o, x)
		end)
	end
	return o
end
function In:FindFirstChild(n, rec)
	assert(type(n) == "string", "FindFirstChild: нужно имя")
	for _, c in self._c do
		if c.Name == n then
			return c
		end
	end
	if rec then
		for _, c in self:GetDescendants() do
			if c.Name == n then
				return c
			end
		end
	end
	return nil
end
function In:FindFirstChildOfClass(n)
	classInfo(n)
	for _, c in self._c do
		if c._cn == n then
			return c
		end
	end
	return nil
end
function In:FindFirstChildWhichIsA(n)
	classInfo(n)
	for _, c in self._c do
		if isA(c._cn, n) then
			return c
		end
	end
	return nil
end
function In:FindFirstAncestorWhichIsA(n)
	local p = self._p.Parent
	while p do
		if isA(p._cn, n) then
			return p
		end
		p = p._p.Parent
	end
	return nil
end
In.FindFirstAncestorOfClass = In.FindFirstAncestorWhichIsA
function In:FindFirstAncestor(n)
	local p = self._p.Parent
	while p do
		if p.Name == n then
			return p
		end
		p = p._p.Parent
	end
	return nil
end
function In:WaitForChild(n, t)
	local start = M.now
	while true do
		local c = self:FindFirstChild(n)
		if c then
			return c
		end
		if M.now - start > (t or 30) then
			if not t then
				error("Infinite yield possible on " .. self:GetFullName() .. ":WaitForChild(" .. n .. ")")
			end
			return nil
		end
		task_.wait(0.05)
	end
end
function In:IsDescendantOf(a)
	local p = self._p.Parent
	while p do
		if p == a then
			return true
		end
		p = p._p.Parent
	end
	return false
end
function In:IsAncestorOf(a)
	return a:IsDescendantOf(self)
end
function In:Destroy()
	if self._dead then
		return
	end
	sig(self, "Destroying"):Fire()
	setParent(self, nil)
	each(self, function(x)
		x._dead = true
		for _, s in x._s do
			table.clear(s.h)
		end
	end)
end
function In:ClearAllChildren()
	for _, c in table.clone(self._c) do
		c:Destroy()
	end
end
function In:Clone()
	local map = {}
	local function cp(x)
		local n = create(x._cn)
		map[x] = n
		for k, v in x._p do
			if k ~= "Parent" then
				n._p[k] = v
			end
		end
		n._a, n._t = table.clone(x._a), table.clone(x._t)
		for _, c in x._c do
			local k = cp(c)
			k._p.Parent = n
			table.insert(n._c, k)
		end
		return n
	end
	local r = cp(self)
	for _, n in map do
		for k, v in n._p do
			if type(v) == "table" and map[v] and k ~= "Parent" then
				n._p[k] = map[v]
			end
		end
	end
	return r
end
local ATTR = { string = true, number = true, boolean = true, Vector3 = true, CFrame = true, Color3 = true, UDim2 = true, UDim = true, Vector2 = true, NumberRange = true, BrickColor = true, ["nil"] = true, Font = true, EnumItem = true }
function In:SetAttribute(k, v)
	assert(ATTR[typeOf(v)], "SetAttribute: тип " .. typeOf(v) .. " не поддерживается")
	assert(type(k) == "string" and k:match("^[%w_]+$") and #k <= 100, "SetAttribute: имя " .. tostring(k))
	if self._a[k] == v then
		return
	end
	self._a[k] = v
	if self._s["@" .. k] then
		self._s["@" .. k]:Fire()
	end
	sig(self, "AttributeChanged"):Fire(k)
end
function In:GetAttribute(k)
	return self._a[k]
end
function In:GetAttributes()
	return table.clone(self._a)
end
function In:GetAttributeChangedSignal(k)
	return sig(self, "@" .. k)
end
function In:GetPropertyChangedSignal(k)
	local i = lookup(self._cn, k)
	assert(i and i[1] == "p", k .. " is not a valid property of " .. self._cn)
	return sig(self, "$" .. k)
end
function In:AddTag(t)
	if not self._t[t] then
		self._t[t] = true
		if inGame(self) then
			fireTag("+", self, t)
		end
	end
end
function In:RemoveTag(t)
	self._t[t] = nil
end
function In:HasTag(t)
	return self._t[t] == true
end
function In:GetTags()
	local o = {}
	for t in self._t do
		table.insert(o, t)
	end
	return o
end

methods.PVInstance = {
	GetPivot = function(s)
		if isA(s._cn, "Model") then
			if s._p.PrimaryPart then
				return s._p.PrimaryPart.CFrame
			end
			return s._p.WorldPivot or R.CFrame.identity
		end
		return s.CFrame
	end,
	PivotTo = function(s, cf)
		assert(typeOf(cf) == "CFrame", "PivotTo: CFrame")
		if isA(s._cn, "BasePart") then
			s.CFrame = cf
			return
		end
		local d = cf * s:GetPivot():Inverse()
		for _, x in s:GetDescendants() do
			if isA(x._cn, "BasePart") then
				x.CFrame = d * x.CFrame
			end
		end
		s._p.WorldPivot = cf
	end,
}
methods.BasePart = {
	ApplyImpulse = function() end,
	SetNetworkOwner = function() end,
	GetMass = function()
		return 1
	end,
}
methods.Model = {
	GetExtentsSize = function()
		return R.Vector3.new(4, 5, 2)
	end,
	GetBoundingBox = function(s)
		return s:GetPivot(), R.Vector3.new(4, 5, 2)
	end,
}
methods.WorldRoot = {
	BulkMoveTo = function(_, parts, cfs)
		assert(#parts == #cfs, "BulkMoveTo: длины")
		for i, p in parts do
			p._p.CFrame = cfs[i]
		end
	end,
	Raycast = function() end,
	GetPartBoundsInBox = function()
		return {}
	end,
}
methods.Workspace = {
	GetServerTimeNow = function()
		return M.epoch + M.now
	end,
}
methods.Terrain = {}
for _, k in { "FillBlock", "FillBall", "FillCylinder", "SetMaterialColor", "FillWedge", "Clear" } do
	methods.Terrain[k] = function(s, ...)
		s._ops = rawget(s, "_ops") or {}
		table.insert(s._ops, { k, ... })
	end
end
methods.Camera = {
	WorldToViewportPoint = function(_, p)
		return R.Vector3.new(500, 400, 10), true
	end,
}
methods.RunService = {
	IsServer = function()
		return M.side == "server"
	end,
	IsClient = function()
		return M.side == "client"
	end,
	IsStudio = function()
		return M.studio
	end,
	IsRunning = function()
		return true
	end,
	BindToRenderStep = function(s, n, p, f)
		sig(s, "RenderStepped"):Connect(f)
	end,
}
methods.ServiceProvider = {
	GetService = function(s, n)
		local c = classInfo(n)
		assert(table.find(c.t, "Service") or n == "Workspace" or n == "RunService", n .. " — не сервис")
		local x = s:FindFirstChildOfClass(n)
		if not x then
			x = create(n)
			x._p.Parent = s
			table.insert(s._c, x)
		end
		return x
	end,
}
methods.DataModel = {
	IsLoaded = function()
		return true
	end,
	BindToClose = function(s, f)
		s._close = rawget(s, "_close") or {}
		table.insert(s._close, f)
	end,
}
methods.CollectionService = {
	AddTag = function(_, x, t)
		x:AddTag(t)
	end,
	HasTag = function(_, x, t)
		return x:HasTag(t)
	end,
	GetTagged = function(_, t)
		local o = {}
		each(M.game, function(x)
			if x._t[t] then
				table.insert(o, x)
			end
		end)
		return o
	end,
	GetInstanceAddedSignal = function(_, t)
		tagSig["+" .. t] = tagSig["+" .. t] or Signal.new("tag+" .. t)
		return tagSig["+" .. t]
	end,
	GetInstanceRemovedSignal = function(_, t)
		tagSig["-" .. t] = tagSig["-" .. t] or Signal.new("tag-" .. t)
		return tagSig["-" .. t]
	end,
}
methods.TweenService = {
	Create = function(_, x, info, goal)
		assert(typeOf(x) == "Instance" and typeOf(info) == "TweenInfo", "Tween:Create")
		for k, v in goal do
			local i = lookup(x._cn, k)
			assert(i and i[1] == "p", "Tween: нет свойства " .. k .. " у " .. x._cn)
			check(x, k, i, v)
		end
		local t = create("Tween")
		t._go = nil
		rawset(t, "_play", function()
			if info.RepeatCount ~= 0 then
				return
			end
			task_.delay(info.Time + info.DelayTime, function()
				if not x._dead then
					for k, v in goal do
						x[k] = v
					end
				end
				sig(t, "Completed"):Fire(R.Enum.PlaybackState.Completed)
			end)
		end)
		return t
	end,
	GetValue = function(_, a)
		return a
	end,
}
methods.TweenBase = {
	Play = function(s)
		s._play()
	end,
	Cancel = function() end,
	Pause = function() end,
}
methods.Sound = {
	Play = function(s)
		s._p.Playing = true
		s._p.IsPlaying = true
		M.sounds = (M.sounds or 0) + 1
	end,
	Stop = function(s)
		s._p.Playing = false
		s._p.IsPlaying = false
	end,
	Resume = function(s)
		s._p.Playing = true
	end,
	Pause = function(s)
		s._p.Playing = false
	end,
}
methods.SoundService = {
	PlayLocalSound = function() end,
}
methods.Debris = {
	AddItem = function(_, x, t)
		task_.delay(t or 10, function()
			x:Destroy()
		end)
	end,
}
methods.HttpService = {
	JSONEncode = function(_, v)
		return serde.encode("json", v)
	end,
	JSONDecode = function(_, s)
		return serde.decode("json", s)
	end,
	GenerateGUID = function()
		count += 1
		return ("guid-%d"):format(count)
	end,
}
methods.EncodingService = {
	Base64Decode = function(_, b)
		local s = buffer.tostring(b)
		local map = {}
		for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
			map[c] = i - 1
		end
		local pad = s:sub(-2) == "==" and 2 or s:sub(-1) == "=" and 1 or 0
		local out = buffer.create(#s // 4 * 3 - pad)
		local o = 0
		for i = 0, #s - 1, 4 do
			local n = 0
			for j = 0, 3 do
				n = n * 64 + (map[buffer.readu8(b, i + j)] or 0)
			end
			for j = 2, 0, -1 do
				if o < buffer.len(out) then
					buffer.writeu8(out, o, n // 256 ^ j % 256)
					o += 1
				end
			end
		end
		return out
	end,
	DecompressBuffer = function(_, b, alg)
		assert(tostring(alg):find("Zstd"), "только Zstd")
		return buffer.fromstring(serde.decompress("zstd" :: any, buffer.tostring(b)))
	end,
}
M.meshes = {}
local Content = { __rbxtype = "Content" }
Content.__index = Content
local function mkContent(t)
	return setmetatable(t, Content)
end
DEF.Content = mkContent({ SourceType = "None" })
methods.AssetService = {
	CreateEditableMesh = function()
		if M.meshDisabled then
			error("Mesh API disabled")
		end
		local m = create("EditableMesh")
		rawset(m, "v", {})
		rawset(m, "nn", {})
		rawset(m, "f", {})
		return m
	end,
	CreateMeshPartAsync = function(_, content, opts)
		assert(typeOf(content) == "Content", "CreateMeshPartAsync: Content")
		local m = content.Object
		assert(m, "пустой Content")
		local lo, hi = R.Vector3.new(1e9, 1e9, 1e9), R.Vector3.new(-1e9, -1e9, -1e9)
		for _, p in m.v do
			lo, hi = lo:Min(p), hi:Max(p)
		end
		local part = create("MeshPart")
		part._p.Size = hi - lo
		part._p.MeshContent = content
		M.meshes[content] = m
		return part
	end,
	CreateDataModelContentAsync = function(_, c)
		return M.Enum.CreateContentResult.Success, mkContent({ SourceType = "Opaque", Object = c.Object })
	end,
}
methods.EditableMesh = {
	AddVertex = function(s, p)
		table.insert(s.v, p)
		return #s.v
	end,
	AddNormal = function(s, p)
		table.insert(s.nn, p)
		return 100000 + #s.nn
	end,
	AddTriangle = function(s, a, b, c)
		assert(s.v[a] and s.v[b] and s.v[c], "AddTriangle: вершина")
		table.insert(s.f, { a, b, c })
		return 200000 + #s.f
	end,
	SetFaceNormals = function(s, f, n)
		assert(s.f[f - 200000] and s.nn[n[1] - 100000] and #n == 3)
	end,
	BatchAdd = function(s, attr, data)
		local o = table.create(#data)
		local kind = tostring(attr)
		for i, d in data do
			o[i] = kind:find("Vertex") and s:AddVertex(d) or kind:find("Normal") and s:AddNormal(d) or s:AddTriangle(d[1], d[2], d[3])
		end
		return o
	end,
	BatchSetFaceAttributes = function(s, f, n)
		assert(#f == #n)
		for i = 1, #f do
			s:SetFaceNormals(f[i], n[i])
		end
	end,
}

-- ── сеть: сервер и клиент живут в одном DataModel, аргументы копируются как при репликации
local function net(v, depth)
	depth = depth or 0
	assert(depth < 20, "слишком глубокая таблица в RemoteEvent")
	local t = typeOf(v)
	assert(t ~= "function" and t ~= "thread", "нельзя передать " .. t .. " через Remote")
	if type(v) == "table" and t == "table" then
		assert(getmetatable(v) == nil, "метатаблицы не передаются")
		local o = {}
		local n, s = 0, 0
		for k, x in v do
			if type(k) == "number" then
				n += 1
			else
				assert(type(k) == "string", "ключ " .. typeOf(k) .. " не передаётся через Remote")
				s += 1
			end
			o[k] = net(x, depth + 1)
		end
		assert(n == 0 or s == 0, "смешанная таблица не передаётся через Remote")
		assert(n == #v, "массив с дырами не передаётся через Remote")
		return o
	end
	return v
end
M.traffic = 0
local function pack_(...)
	local a = table.pack(...)
	for i = 1, a.n do
		a[i] = net(a[i])
	end
	return a
end
local RE = {
	FireServer = function(s, ...)
		local a = pack_(...)
		task_.defer(function()
			sig(s, "OnServerEvent"):Fire(M.localPlayer, table.unpack(a, 1, a.n))
		end)
	end,
	FireClient = function(s, plr, ...)
		assert(typeOf(plr) == "Instance" and plr._cn == "Player", "FireClient: Player")
		M.traffic += 1
		local a = pack_(...)
		if plr == M.localPlayer then
			task_.defer(function()
				sig(s, "OnClientEvent"):Fire(table.unpack(a, 1, a.n))
			end)
		end
	end,
	FireAllClients = function(s, ...)
		M.traffic += 1
		local a = pack_(...)
		if M.localPlayer then
			task_.defer(function()
				sig(s, "OnClientEvent"):Fire(table.unpack(a, 1, a.n))
			end)
		end
	end,
}
methods.RemoteEvent = RE
methods.UnreliableRemoteEvent = RE
methods.RemoteFunction = {
	InvokeServer = function(s, ...)
		local a = pack_(...)
		task_.wait(M.latency)
		assert(s._cb.OnServerInvoke, "OnServerInvoke не задан: " .. s.Name)
		local r = table.pack(s._cb.OnServerInvoke(M.localPlayer, table.unpack(a, 1, a.n)))
		for i = 1, r.n do
			r[i] = net(r[i])
		end
		return table.unpack(r, 1, r.n)
	end,
}
-- Вызов от имени другого игрока (для тестов эксплойтов)
function M.invokeAs(plr, rf, ...)
	return rf._cb.OnServerInvoke(plr, ...)
end

-- ── DataStore
M.stores = {}
M.failStore = 0
local function storeCall()
	task_.wait(0.05)
	if M.failStore > 0 then
		M.failStore -= 1
		error("502: API Services rejected request")
	end
end
local function deep(v)
	if type(v) == "table" then
		local o = {}
		for k, x in v do
			o[k] = deep(x)
		end
		return o
	end
	return v
end
local function mkStore(cn, name)
	local st = create(cn)
	st._p.Name = name
	M.stores[name] = M.stores[name] or {}
	rawset(st, "d", M.stores[name])
	return st
end
local function clean(v, path)
	local t = typeOf(v)
	assert(t == "table" or t == "string" or t == "number" or t == "boolean", "DataStore: тип " .. t .. " в " .. path)
	if t == "number" then
		assert(v == v and math.abs(v) < math.huge, "DataStore: nan/inf в " .. path)
	end
	if t == "table" then
		local n, s = 0, 0
		for k, x in v do
			if type(k) == "number" then n += 1 else s += 1 end
			clean(x, path .. "." .. tostring(k))
		end
		assert(n == 0 or (s == 0 and n == #v), "DataStore: смешанная/разреженная таблица " .. path)
	end
end
methods.GlobalDataStore = {
	GetAsync = function(s, k)
		storeCall()
		return deep(s.d[k])
	end,
	SetAsync = function(s, k, v)
		storeCall()
		clean(v, k)
		s.d[k] = deep(v)
	end,
	UpdateAsync = function(s, k, f)
		storeCall()
		local v = f(deep(s.d[k]))
		if v ~= nil then
			clean(v, k)
			s.d[k] = deep(v)
		end
		return deep(v)
	end,
	IncrementAsync = function(s, k, n)
		storeCall()
		s.d[k] = (s.d[k] or 0) + (n or 1)
		return s.d[k]
	end,
}
methods.OrderedDataStore = {
	SetAsync = function(s, k, v)
		storeCall()
		assert(type(v) == "number" and v % 1 == 0 and v >= 0 and v < 2 ^ 63, "OrderedDataStore: нужно целое")
		s.d[k] = v
	end,
	GetSortedAsync = function(s, asc, n)
		storeCall()
		local o = {}
		for k, v in s.d do
			table.insert(o, { key = k, value = v })
		end
		table.sort(o, function(a, b)
			return a.value > b.value
		end)
		local pg = create("DataStorePages")
		rawset(pg, "o", table.move(o, 1, math.min(n, #o), 1, {}))
		return pg
	end,
}
methods.Pages = {
	GetCurrentPage = function(s)
		return s.o
	end,
}
methods.DataStoreService = {
	GetDataStore = function(_, n)
		if M.noStore then
			error("You must publish this place to the web to access DataStore.")
		end
		return mkStore("DataStore", n)
	end,
	GetOrderedDataStore = function(_, n)
		if M.noStore then
			error("You must publish this place to the web to access DataStore.")
		end
		return mkStore("OrderedDataStore", n)
	end,
	GetRequestBudgetForRequestType = function()
		return 100
	end,
}
methods.MessagingService = {
	PublishAsync = function(_, topic, msg)
		for _, f in (M.topics or {})[topic] or {} do
			task_.defer(f, { Data = net(msg), Sent = M.epoch + M.now })
		end
	end,
	SubscribeAsync = function(_, topic, f)
		M.topics = M.topics or {}
		M.topics[topic] = M.topics[topic] or {}
		table.insert(M.topics[topic], f)
		return setmetatable({ sig = { h = {} } }, Conn)
	end,
}
methods.MarketplaceService = {
	UserOwnsGamePassAsync = function(_, uid, id)
		return (M.passes or {})[id] == true
	end,
	PromptGamePassPurchase = function() end,
	PromptProductPurchase = function() end,
}
methods.Players = {
	GetPlayers = function(s)
		local o = {}
		for _, c in s._c do
			if c._cn == "Player" then
				table.insert(o, c)
			end
		end
		return o
	end,
	GetPlayerByUserId = function(s, id)
		for _, p in s:GetPlayers() do
			if p.UserId == id then
				return p
			end
		end
		return nil
	end,
	GetPlayerFromCharacter = function(s, ch)
		for _, p in s:GetPlayers() do
			if p.Character == ch then
				return p
			end
		end
		return nil
	end,
	GetNameFromUserIdAsync = function(_, id)
		return "User" .. id
	end,
	GetUserThumbnailAsync = function()
		return "rbxthumb://x", true
	end,
}
methods.Player = {
	Kick = function(s, msg)
		M.kicked = M.kicked or {}
		M.kicked[s.Name] = msg or ""
		M.removePlayer(s)
	end,
	LoadCharacter = function() end,
	RequestStreamAroundAsync = function() end,
	GetMouse = function() end,
}
methods.Humanoid = {
	MoveTo = function() end,
}
methods.UserInputService = {
	GetLastInputType = function()
		return R.Enum.UserInputType.MouseMovement
	end,
}
methods.GuiService = {
	GetGuiInset = function()
		return R.Vector2.new(0, 36), R.Vector2.new()
	end,
}
methods.TextService = {}
methods.StarterGui = {
	SetCoreGuiEnabled = function() end,
	SetCore = function() end,
}
methods.ParticleEmitter = {
	Emit = function(_, n)
		assert(n == nil or type(n) == "number")
	end,
	Clear = function() end,
}

-- ───────────────────────────── глобальные типы
-- CFrame.lookAt в Lune 0.10 считает поворот неверно, поэтому своя реализация
local function lookAt(at, to, up)
	local back = (at - to).Unit
	local right = (up or R.Vector3.yAxis):Cross(back)
	right = right.Magnitude < 1e-5 and R.Vector3.xAxis or right.Unit
	local u = back:Cross(right)
	return R.CFrame.new(at.X, at.Y, at.Z, right.X, u.X, back.X, right.Y, u.Y, back.Y, right.Z, u.Z, back.Z)
end
M.CFrame = setmetatable({ lookAt = lookAt, lookAlong = function(at, dir, up)
	return lookAt(at, at + dir, up)
end }, { __index = R.CFrame })
-- Enum: берём из Lune, а новые перечисления — из API Dump. Несуществующий элемент — ошибка.
local FakeItem = { __rbxtype = "EnumItem", __tostring = function(s)
	return s.n
end }
local fakes = {}
M.Enum = setmetatable({}, { __index = function(_, k)
	local list = API["$enums"][k]
	assert(list, tostring(k) .. " is not a valid member of Enum")
	local good, e = pcall(function()
		return R.Enum[k]
	end)
	return setmetatable({}, { __index = function(_, i)
		assert(table.find(list, i), ("%s is not a valid member of Enum.%s"):format(tostring(i), k))
		if good then
			local ok2, item = pcall(function()
				return e[i]
			end)
			if ok2 then
				return item
			end
		end
		local n = "Enum." .. k .. "." .. i
		fakes[n] = fakes[n] or setmetatable({ n = n, Name = i }, FakeItem)
		return fakes[n]
	end })
end })
local TI = { __rbxtype = "TweenInfo" }
TI.__index = TI
local TweenInfo_ = {
	new = function(t, style, dir, rep, rev, delay)
		assert(style == nil or tostring(style):find("EasingStyle"), "TweenInfo: EasingStyle")
		assert(dir == nil or tostring(dir):find("EasingDirection"), "TweenInfo: EasingDirection")
		return setmetatable({ Time = t or 1, RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0 }, TI)
	end,
}
local Rnd = { __rbxtype = "Random" }
Rnd.__index = Rnd
function Rnd:next()
	self.s = (self.s * 1103515245 + 12345) % 2147483648
	return self.s / 2147483648
end
function Rnd:NextNumber(a, b)
	return (a or 0) + self:next() * ((b or 1) - (a or 0))
end
function Rnd:NextInteger(a, b)
	assert(a <= b, "NextInteger: пустой диапазон")
	return a + math.floor(self:next() * (b - a + 1))
end
local Random_ = {
	new = function(seed)
		local r = setmetatable({ s = (seed or math.random(1, 1e9)) % 2147483648 }, Rnd)
		for _ = 1, 5 do
			r:next()
		end
		return r
	end,
}
local params = { new = function()
	return {}
end }

M.game = create("DataModel")
M.game._p.Name = "Game"
M.game._p.JobId = "job-1"
M.workspace = methods.ServiceProvider.GetService(M.game, "Workspace")
M.game._p.Workspace = M.workspace
local terr = create("Terrain")
terr._p.Parent = M.workspace
table.insert(M.workspace._c, terr)
M.workspace._p.Terrain = terr
local cam = create("Camera")
cam.Parent = M.workspace
M.workspace._p.CurrentCamera = cam
M.studio = true
M.svc = function(n)
	return M.game:GetService(n)
end
M.R = R
M.task = task_
M.Instance = Instance_

local function mkRequire(side)
	local cache = {}
	local function env(script)
		local e: any = {
			script = script, game = M.game, workspace = M.workspace, Instance = Instance_, typeof = typeOf, task = task_, TweenInfo = TweenInfo_, Random = Random_, RaycastParams = params, OverlapParams = params,
			Content = { fromObject = function(o)
				return mkContent({ SourceType = "Object", Object = o })
			end, fromAssetId = function(id)
				return mkContent({ SourceType = "Uri", Uri = "rbxassetid://" .. id })
			end, fromUri = function(u)
				return mkContent({ SourceType = "Uri", Uri = u })
			end, none = DEF.Content },
			tick = function()
				return M.epoch + M.now
			end,
			time = function()
				return M.now
			end,
			warn = function(...)
				local o = {}
				for _, v in { ... } do
					table.insert(o, tostring(v))
				end
				table.insert(M.warnings, table.concat(o, " "))
			end,
			print = function(...)
				table.insert(M.prints, table.concat({ tostring((...)) }, " "))
			end,
			os = setmetatable({ clock = function()
				return M.now
			end, time = function(t)
				return t and os.time(t) or math.floor(M.epoch + M.now)
			end }, { __index = os }),
		}
		for _, k in { "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "UDim", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "Rect", "Region3", "Font", "BrickColor", "PhysicalProperties", "Ray" } do
			e[k] = R[k]
		end
		e.Enum = M.Enum
		e.CFrame = M.CFrame
		return e
	end
	local function run(script)
		local src = M.sources[script]
		assert(src, "нет исходника: " .. script:GetFullName())
		local e = env(script)
		e.require = function(m)
			assert(typeOf(m) == "Instance" and m._cn == "ModuleScript", "require: нужен ModuleScript")
			local c = cache[m]
			if c == nil then
				cache[m] = "loading"
				local prev = M.side
				M.side = side
				c = table.pack(run(m))
				M.side = prev
				assert(c.n == 1 and c[1] ~= nil, "Module code did not return exactly one value: " .. m:GetFullName())
				cache[m] = c
			end
			assert(c ~= "loading", "циклический require: " .. m:GetFullName())
			return c[1]
		end
		local fn = luau.load(src, { debugName = script:GetFullName(), environment = e, injectGlobals = true, codegenEnabled = false })
		return fn()
	end
	return run
end
M.runServer = mkRequire("server")
M.runClient = mkRequire("client")
M.sources = {}

-- Файлы -> экземпляры по правилам Rojo
function M.mount(path, parent, name)
	local function make(p, n)
		if fs.isDir(p) then
			local x
			for _, k in { { "init.luau", "ModuleScript" }, { "init.server.luau", "Script" }, { "init.client.luau", "LocalScript" } } do
				if fs.isFile(p .. "/" .. k[1]) then
					x = create(k[2])
					M.sources[x] = fs.readFile(p .. "/" .. k[1])
				end
			end
			x = x or create("Folder")
			x._p.Name = n
			for _, f in fs.readDir(p) do
				if not f:find("^init%.") then
					local c = make(p .. "/" .. f, f)
					if c then
						c._p.Parent = x
						table.insert(x._c, c)
					end
				end
			end
			return x
		end
		local base = n:match("^(.*)%.luau$")
		if not base then
			return nil
		end
		local cn = "ModuleScript"
		if base:find("%.server$") then
			cn, base = "Script", base:gsub("%.server$", "")
		elseif base:find("%.client$") then
			cn, base = "LocalScript", base:gsub("%.client$", "")
		end
		local x = create(cn)
		x._p.Name = base
		M.sources[x] = fs.readFile(p)
		return x
	end
	local x = make(path, name)
	x.Parent = parent
	return x
end

-- Игроки
function M.addPlayer(name, id, isLocal)
	local pl = M.svc("Players")
	local p = create("Player")
	p._p.Name, p._p.DisplayName, p._p.UserId = name, name, id
	for _, c in { "PlayerGui", "Backpack", "PlayerScripts" } do
		local g = create(c)
		g._p.Name = c
		g.Parent = p
	end
	if isLocal then
		M.localPlayer = p
		pl._p.LocalPlayer = p
	end
	local ch = create("Model")
	ch._p.Name = name
	local hrp = create("Part")
	hrp._p.Name = "HumanoidRootPart"
	hrp.Parent = ch
	ch._p.PrimaryPart = hrp
	local h = create("Humanoid")
	h.Parent = ch
	local head = create("Part")
	head._p.Name = "Head"
	head.Parent = ch
	p._p.Character = ch
	p.Parent = pl
	sig(pl, "PlayerAdded"):Fire(p)
	ch.Parent = M.workspace
	sig(p, "CharacterAdded"):Fire(ch)
	return p
end
function M.removePlayer(p)
	if p._gone then
		return
	end
	rawset(p, "_gone", true)
	sig(M.svc("Players"), "PlayerRemoving"):Fire(p)
	task_.delay(0.1, function()
		if p._p.Character then
			p._p.Character:Destroy()
		end
		p:Destroy()
	end)
end

-- Прокрутить виртуальное время
function M.step(seconds, dt)
	dt = dt or 1 / 30
	local stop = M.now + seconds
	local rs = M.svc("RunService")
	while M.now < stop - 1e-9 do
		M.now += dt
		local guard = 0
		while true do
			local best
			for i, q in queue do
				if q.t <= M.now + 1e-9 and (not best or q.t < queue[best].t or (q.t == queue[best].t and q.s < queue[best].s)) then
					best = i
				end
			end
			if not best then
				break
			end
			guard += 1
			assert(guard < 200000, "бесконечный цикл планировщика")
			local q = table.remove(queue, best) :: any
			resume(q.co, table.unpack(q.a, 1, q.a.n))
		end
		if M.localPlayer then
			sig(rs, "PreRender"):Fire(dt)
			sig(rs, "RenderStepped"):Fire(dt)
		end
		sig(rs, "Heartbeat"):Fire(dt)
		sig(rs, "PreSimulation"):Fire(dt)
	end
end
function M.start(script, side)
	local prev = M.side
	M.side = side
	task_.spawn(function()
		(side == "server" and M.runServer or M.runClient)(script)
	end)
	M.side = prev
end
M.sig = sig
return M
