--!nonstrict
-- Набор компонентов интерфейса: тема, текст, кнопки с откликом, шкалы, окна, 3D-превью.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Models = require(Shared.Models)
local Sfx = require(script.Parent.Parent.Sfx)
local c = Color3.fromRGB

local K = {}
K.col = {
	ink = c(11, 14, 23), panel = c(19, 24, 38), card = c(28, 35, 54), line = c(50, 60, 88), text = c(238, 243, 252), dim = c(146, 157, 184),
	mint = c(55, 245, 197), mintDark = c(12, 62, 54), amber = c(255, 194, 75), coral = c(255, 92, 122), blue = c(90, 170, 255), violet = c(178, 96, 255), off = c(44, 51, 72),
}
local FAM = "rbxasset://fonts/families/Montserrat.json"
K.font = {
	reg = Font.new(FAM, Enum.FontWeight.Medium), semi = Font.new(FAM, Enum.FontWeight.SemiBold), bold = Font.new(FAM, Enum.FontWeight.Bold), black = Font.new(FAM, Enum.FontWeight.ExtraBold),
}
type Props = { [string]: any }

function K.new(class: string, props: Props, kids: any): any
	local x = Instance.new(class) :: any
	for k, v in props do
		if k ~= "Parent" then
			x[k] = v
		end
	end
	for _, i in kids or {} do
		i.Parent = x
	end
	if props.Parent then
		x.Parent = props.Parent
	end
	return x
end
function K.corner(r: number): UICorner
	return K.new("UICorner", { CornerRadius = UDim.new(0, r) })
end
function K.stroke(color: Color3, t: number?, tr: number?): UIStroke
	return K.new("UIStroke", { Color = color, Thickness = t or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
function K.pad(l: number, t: number?, r: number?, b: number?): UIPadding
	return K.new("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t or l), PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t or l) })
end
function K.frame(p: Props, kids: any): Frame
	p.BorderSizePixel = 0
	p.BackgroundColor3 = p.BackgroundColor3 or K.col.panel
	return K.new("Frame", p, kids)
end
function K.box(p: Props, kids: any): Frame
	p.BackgroundTransparency = 1
	return K.frame(p, kids)
end
function K.text(p: Props): TextLabel
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	p.FontFace = p.FontFace or K.font.semi
	p.TextColor3 = p.TextColor3 or K.col.text
	p.TextSize = p.TextSize or 15
	p.TextXAlignment = p.TextXAlignment or Enum.TextXAlignment.Left
	p.BorderSizePixel = 0
	return K.new("TextLabel", p)
end
function K.tween(x: Instance, t: number, goal: Props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(x, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

-- Кнопка: подсветка при наведении, пружинный отклик и волна при нажатии
export type ButtonOpts = { text: string?, color: Color3?, textColor: Color3?, size: UDim2, pos: UDim2?, parent: Instance?, textSize: number?, on: (() -> ())?, radius: number?, order: number?, anchor: Vector2?, z: number?, ghost: boolean? }
export type Button = { root: TextButton, label: TextLabel, set: (string, Color3?, boolean?) -> () }
function K.button(o: ButtonOpts): Button
	local col = o.color or K.col.mint
	local b = K.new("TextButton", {
		Text = "", AutoButtonColor = false, BackgroundColor3 = col, BorderSizePixel = 0, Size = o.size, Position = o.pos or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero,
		ClipsDescendants = true, LayoutOrder = o.order or 0, ZIndex = o.z or 1, BackgroundTransparency = o.ghost and 0.88 or 0,
	}, { K.corner(o.radius or 9) }) :: TextButton
	local sc = K.new("UIScale", { Scale = 1, Parent = b })
	local st = K.stroke(col:Lerp(Color3.new(1, 1, 1), 0.45), 1.4, o.ghost and 0.5 or 1)
	st.Parent = b
	local label = K.text({ Text = o.text or "", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, FontFace = K.font.bold, TextSize = o.textSize or 15, TextColor3 = o.textColor or (o.ghost and col or K.col.ink), Parent = b })
	local enabled = true
	b.MouseEnter:Connect(function()
		if enabled then
			K.tween(st, 0.15, { Transparency = 0 })
			K.tween(sc, 0.15, { Scale = 1.03 })
			Sfx.play("hover")
		end
	end)
	b.MouseLeave:Connect(function()
		K.tween(st, 0.2, { Transparency = o.ghost and 0.5 or 1 })
		K.tween(sc, 0.2, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		K.tween(sc, 0.08, { Scale = 0.95 })
		local r = K.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), Parent = b }, { K.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		K.tween(r, 0.45, { Size = UDim2.fromOffset(260, 260), BackgroundTransparency = 1 })
		task.delay(0.5, function()
			r:Destroy()
		end)
	end)
	b.MouseButton1Up:Connect(function()
		K.tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	local busy = false
	b.Activated:Connect(function()
		if o.on and not busy then
			busy = true
			Sfx.play("click")
			local ok, e = pcall(o.on)
			if not ok then
				warn("[UI] " .. tostring(e))
			end
			busy = false
		end
	end)
	b.Parent = o.parent
	return {
		root = b, label = label,
		set = function(t: string, color: Color3?, on: boolean?)
			label.Text = t
			if color then
				b.BackgroundColor3 = color
				if o.ghost then
					label.TextColor3 = color
				end
			end
			if on ~= nil then
				enabled = on
				label.TextTransparency = on and 0 or 0.35
			end
		end,
	}
end

export type Bar = { root: Frame, set: (number, Color3?) -> () }
function K.bar(p: Props, color: Color3): Bar
	p.BackgroundColor3 = K.col.off
	p.ClipsDescendants = true
	local r = K.frame(p, { K.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local f = K.frame({ BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), Parent = r }, {
		K.new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		K.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(190, 200, 215), Color3.new(1, 1, 1)) }),
	})
	local last = -1
	return { root = r, set = function(v: number, col: Color3?)
		v = math.clamp(v, 0, 1)
		if math.abs(v - last) > 0.002 then
			last = v
			K.tween(f, 0.35, { Size = UDim2.fromScale(v, 1) })
		end
		if col then
			f.BackgroundColor3 = col
		end
	end }
end

-- 3D-превью модели во ViewportFrame. spin — вращать постоянно.
local spinning: { [ViewportFrame]: { cam: Camera, r: number, cy: number, a: number, hover: boolean, always: boolean } } = {}
function K.model(name: string, p: Props, theme: Rig.Theme?, always: boolean?, face: number?): ViewportFrame
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	p.Ambient = c(150, 156, 180)
	p.LightColor = c(255, 246, 232)
	p.LightDirection = Vector3.new(-0.5, -1, -0.8)
	local vf = K.new("ViewportFrame", p) :: ViewportFrame
	local cam = K.new("Camera", { FieldOfView = 28, Parent = vf })
	vf.CurrentCamera = cam
	local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
	for _, d in Models[name].parts do
		lo, hi = lo:Min(d.o - d.s / 2), hi:Max(d.o + d.s / 2)
	end
	local mid, size = (lo + hi) / 2, hi - lo
	local h = Rig.build(name, CFrame.new(-mid), { parent = vf, theme = theme, light = false, still = true })
	h.root:Destroy()
	local r = size.Magnitude / 2 / math.sin(math.rad(14)) * (name:sub(1, 5) == "icon_" and 0.86 or 0.92)
	local s = { cam = cam, r = r, cy = name:sub(1, 5) == "icon_" and 0.12 or 0.42, a = face or (name:sub(1, 5) == "icon_" and 0.35 or 0.75), hover = false, always = always == true }
	spinning[vf] = s
	local function aim()
		local dir = Vector3.new(math.sin(s.a), s.cy, math.cos(s.a)).Unit
		cam.CFrame = CFrame.lookAt(dir * s.r, Vector3.zero)
	end
	aim()
	vf.Destroying:Connect(function()
		h.dead = true
		spinning[vf] = nil
	end)
	return vf
end
function K.spin(vf: ViewportFrame, on: boolean)
	local s = spinning[vf]
	if s then
		s.hover = on
	end
end
function K.start()
	game:GetService("RunService").RenderStepped:Connect(function(dt)
		for vf, s in spinning do
			if (s.hover or s.always) and vf.Visible then
				s.a += dt * (s.hover and 2.6 or 0.6)
				local dir = Vector3.new(math.sin(s.a), s.cy, math.cos(s.a)).Unit
				s.cam.CFrame = CFrame.lookAt(dir * s.r, Vector3.zero)
			end
		end
	end)
end
function K.icon(name: string, p: Props): ViewportFrame
	return K.model("icon_" .. name, p)
end

function K.scroll(p: Props, gap: number?, kids: any): ScrollingFrame
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 5
	p.ScrollBarImageColor3 = K.col.line
	p.CanvasSize = UDim2.new()
	p.AutomaticCanvasSize = p.AutomaticCanvasSize or Enum.AutomaticSize.Y
	local s = K.new("ScrollingFrame", p, kids)
	if gap then
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	end
	K.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = s })
	return s
end
function K.grid(parent: Instance, cell: UDim2, gap: number)
	K.new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
end
function K.card(p: Props, kids: any): Frame
	p.BackgroundColor3 = p.BackgroundColor3 or K.col.card
	local f = K.frame(p, kids)
	K.corner(12).Parent = f
	K.stroke(K.col.line, 1, 0.35).Parent = f
	return f
end
function K.clear(x: Instance)
	for _, i in x:GetChildren() do
		if i:IsA("GuiObject") then
			i:Destroy()
		end
	end
end
-- Вкладки: возвращает контейнер и переключатель
function K.tabs(parent: Instance, names: { string }, on: (number) -> ()): (number) -> ()
	local row = K.box({ Size = UDim2.new(1, 0, 0, 36), Parent = parent }, { K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local btns: { Button } = {}
	local function pick(i: number)
		for k, b in btns do
			b.root.BackgroundColor3 = k == i and K.col.mint or K.col.card
			b.label.TextColor3 = k == i and K.col.ink or K.col.dim
		end
		on(i)
	end
	for i, n in names do
		btns[i] = K.button({ text = n, size = UDim2.new(1 / #names, -6, 1, 0), parent = row, color = K.col.card, textColor = K.col.dim, textSize = 14, order = i, on = function()
			pick(i)
		end })
	end
	return pick
end
K.workspace = Workspace
return K
