--!nonstrict
-- Менеджер окон: одно открытое окно, плавное появление, закрытие по кресту, Esc-кнопке геймпада или повторному нажатию.
local K = require(script.Parent.Kit)
local Sfx = require(script.Parent.Parent.Sfx)
local UserInputService = game:GetService("UserInputService")
local W = {}
export type Win = { id: string, body: Frame, root: Frame, refresh: (() -> ())?, tick: (() -> ())?, title: TextLabel }
local wins: { [string]: Win } = {}
local scales: { [string]: UIScale } = {}
local open: string? = nil
W.gui = nil :: Frame?
W.changed = {} :: { (string?) -> () }
local shade: Frame

function W.init(gui: Frame)
	W.gui = gui
	shade = K.frame({ BackgroundColor3 = K.col.ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 10, Parent = gui })
	UserInputService.InputBegan:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.ButtonB and open then
			W.close()
		end
	end)
end
function W.make(id: string, title: string, sub: string, icon: string, size: Vector2): Win
	local root = K.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = K.col.panel, Visible = false, ZIndex = 11, Parent = W.gui }, { K.corner(16), K.stroke(K.col.line, 1.5) })
	scales[id] = K.new("UIScale", { Parent = root })
	-- шапка: косой блик слева и 3D-иконка
	local head = K.frame({ Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = K.col.card, Parent = root }, { K.corner(16), K.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(150, 255, 230), Color3.fromRGB(210, 215, 240)), Rotation = 18 }) })
	K.frame({ Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = K.col.mint, BackgroundTransparency = 0.5, Parent = head })
	local ic = K.icon(icon, { Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(14, 6), Parent = head })
	K.spin(ic, false)
	local t = K.text({ Text = title, FontFace = K.font.black, TextSize = 24, Position = UDim2.fromOffset(84, 12), Size = UDim2.new(1, -150, 0, 28), Parent = head })
	K.text({ Text = sub, FontFace = K.font.reg, TextSize = 14, TextColor3 = K.col.dim, Position = UDim2.fromOffset(84, 40), Size = UDim2.new(1, -150, 0, 18), Parent = head })
	K.button({ text = "✕", size = UDim2.fromOffset(40, 40), pos = UDim2.new(1, -54, 0, 15), color = K.col.off, textColor = K.col.text, textSize = 18, parent = head, on = function()
		W.close()
	end })
	local body = K.box({ Position = UDim2.fromOffset(20, 86), Size = UDim2.new(1, -40, 1, -104), Parent = root })
	local w: Win = { id = id, body = body, root = root, refresh = nil, tick = nil, title = t }
	wins[id] = w
	return w
end
function W.current(): Win?
	return open and wins[open]
end
function W.isOpen(id: string): boolean
	return open == id
end
function W.close()
	if not open then
		return
	end
	local w = wins[open]
	local id = open
	open = nil
	K.tween(shade, 0.2, { BackgroundTransparency = 1 })
	K.tween(scales[id], 0.16, { Scale = 0.92 })
	task.delay(0.15, function()
		if open ~= id then
			w.root.Visible = false
		end
		if not open then
			shade.Visible = false
		end
	end)
	for _, f in W.changed do
		f(nil)
	end
end
function W.show(id: string)
	if open == id then
		W.close()
		return
	end
	if open then
		wins[open].root.Visible = false
	end
	local w = wins[id]
	if not w then
		return
	end
	open = id
	if w.refresh then
		w.refresh()
	end
	shade.Visible = true
	w.root.Visible = true
	local sc = scales[id]
	sc.Scale = 0.86
	K.tween(shade, 0.25, { BackgroundTransparency = 0.45 })
	K.tween(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	Sfx.play("click")
	for _, f in W.changed do
		f(id)
	end
end
return W
