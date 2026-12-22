--!nonstrict
-- Уведомления: тосты, окно награды, полноэкранная вспышка редкого открытия, приглашения, оффлайн-доход.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage:WaitForChild("Shared").Format)
local Client = require(script.Parent.Parent.Client)
local Sfx = require(script.Parent.Parent.Sfx)
local K = require(script.Parent.Kit)
local N = {}
local list: Frame
local gui: Frame
local STYLE = { info = K.col.blue, good = K.col.mint, bad = K.col.coral, event = K.col.amber, rare = K.col.violet }
local order = 0

function N.toast(t: string, style: string?, action: { text: string, on: () -> () }?)
	order += 1
	local col = (STYLE :: any)[style or "info"] or K.col.blue
	-- не копим больше четырёх
	local kids = {}
	for _, i in list:GetChildren() do
		if i:IsA("Frame") then
			table.insert(kids, i)
		end
	end
	if #kids >= 4 then
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		kids[1]:Destroy()
	end
	local wrap = K.box({ Size = UDim2.new(1, 0, 0, action and 86 or 50), LayoutOrder = order, Parent = list })
	local f = K.frame({ Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(1.15, 0), BackgroundColor3 = K.col.panel, BackgroundTransparency = 0.06, Parent = wrap }, { K.corner(11), K.stroke(col, 1.2, 0.35) })
	K.frame({ Size = UDim2.new(0, 4, 1, -20), Position = UDim2.fromOffset(9, 10), BackgroundColor3 = col, Parent = f }, { K.corner(2) })
	K.text({ Text = t, TextWrapped = true, TextSize = 14, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -36, 0, 50), Parent = f })
	if action then
		K.button({ text = action.text, size = UDim2.new(1, -36, 0, 28), pos = UDim2.fromOffset(24, 50), textSize = 13, parent = f, color = col, on = function()
			action.on()
			wrap:Destroy()
		end })
	end
	K.tween(f, 0.4, { Position = UDim2.new() }, Enum.EasingStyle.Back)
	if style == "good" then
		Sfx.play("sell")
	elseif style == "event" or style == "rare" then
		Sfx.play("event")
	end
	task.delay(action and 14 or 4.5, function()
		if wrap.Parent then
			K.tween(f, 0.3, { Position = UDim2.fromScale(1.15, 0) })
			task.wait(0.3)
			wrap:Destroy()
		end
	end)
end

local function chips(parent: Instance, v: any, y: number)
	local row = K.box({ Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, y), Parent = parent }, { K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) }) })
	for _, d in { { "cash", "cash", K.col.amber }, { "gems", "gem", K.col.mint }, { "rp", "research", K.col.blue } } do
		local n = v[d[1]]
		if n and n > 0 then
			local cd = K.card({ Size = UDim2.fromOffset(136, 58), Parent = row })
			K.icon(d[2], { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(6, 7), Parent = cd })
			K.text({ Text = "+" .. (d[1] == "cash" and Format.cash(n) or Format.num(n)), FontFace = K.font.black, TextSize = 18, TextColor3 = d[3], Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -58, 1, 0), Parent = cd })
		end
	end
end
function N.reward(title: string, v: any, sub: string?)
	Sfx.play("reward")
	local f = K.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -170), Size = UDim2.fromOffset(480, 148), BackgroundColor3 = K.col.panel, ZIndex = 30, Parent = gui }, { K.corner(16), K.stroke(K.col.mint, 1.6, 0.2) })
	K.text({ Text = title, FontFace = K.font.black, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 28), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	K.text({ Text = sub or "Награда получена", TextSize = 13, TextColor3 = K.col.dim, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 0, 18), Parent = f })
	chips(f, v, 72)
	K.tween(f, 0.5, { Position = UDim2.new(0.5, 0, 0, 128) }, Enum.EasingStyle.Back)
	task.delay(3.6, function()
		K.tween(f, 0.35, { Position = UDim2.new(0.5, 0, 0, -170) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.wait(0.4)
		f:Destroy()
	end)
end
-- Редкое открытие: вспышка, расходящиеся лучи, крупный заголовок
function N.rare(title: string, sub: string)
	Sfx.play("rare")
	local flash = K.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, ZIndex = 40, Parent = gui })
	K.tween(flash, 0.7, { BackgroundTransparency = 1 })
	local h = K.box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(900, 160), ZIndex = 41, Parent = gui })
	local band = K.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 0, 132), BackgroundColor3 = K.col.ink, ZIndex = 41, Parent = h }, {
		K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	for _, y in { 0, 1 } do
		K.frame({ Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, y, -y * 2), BackgroundColor3 = K.col.violet, ZIndex = 42, Parent = band }, { K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }) })
	end
	local t = K.text({ Text = title, FontFace = K.font.black, TextSize = 44, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 52), TextTransparency = 1, ZIndex = 43, Parent = h })
	local s = K.text({ Text = sub, TextSize = 18, TextColor3 = K.col.mint, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 26), TextTransparency = 1, ZIndex = 43, Parent = h })
	K.tween(band, 0.5, { Size = UDim2.new(1, 0, 0, 132) })
	K.tween(t, 0.4, { TextTransparency = 0 })
	K.tween(s, 0.7, { TextTransparency = 0 })
	task.delay(3.4, function()
		K.tween(t, 0.4, { TextTransparency = 1 })
		K.tween(s, 0.4, { TextTransparency = 1 })
		K.tween(band, 0.4, { Size = UDim2.new(0, 0, 0, 132) })
		task.wait(0.45)
		h:Destroy()
		flash:Destroy()
	end)
end

function N.init(g: Frame)
	gui = g
	list = K.box({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(330, 330), ZIndex = 20, Parent = g }, { K.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	Client.on("toast", function(v)
		N.toast(v.text, v.style)
	end)
	Client.on("sfx", function(v)
		Sfx.play(v)
	end)
	Client.on("reward", function(v)
		N.reward(v.title, v)
	end)
	Client.on("rare", function(v)
		N.rare(v.text, v.sub)
	end)
	Client.on("offline", function(v)
		N.reward("Пока вас не было", { cash = v.cash }, "Роботы трудились " .. Format.time(v.away))
	end)
	Client.on("invite", function(v)
		N.toast(v.name .. " приглашает на экскурсию  " .. string.rep("★", v.stars), "event", { text = "Посетить фабрику", on = function()
			Client.act("Visit", v.plot)
		end })
	end)
	Client.on("event", function(v)
		local e = Client.Config.Events.byId[v.id]
		N.rare(string.upper(e.name), e.desc)
	end)
	local lastPoor = 0
	Client.on("poor", function(id)
		if os.clock() - lastPoor > 2 then
			lastPoor = os.clock()
			local it = Client.Config.Items.byId[id]
			N.toast("Не хватает " .. Format.cash(it.price - Client.state.cash) .. " на «" .. it.name .. "»", "bad")
			Sfx.play("error")
		end
	end)
end
return N
