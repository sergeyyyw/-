--!nonstrict
-- Точка входа клиента.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Client = require(script.Parent.Client)
local Animator = require(script.Parent.Animator)
local Factory = require(script.Parent.FactoryRenderer)
local WorldR = require(script.Parent.WorldRenderer)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local K = require(script.Parent.UI.Kit)
local W = require(script.Parent.UI.Window)
local Notify = require(script.Parent.UI.Notify)
local Hud = require(script.Parent.UI.Hud)
local Panels = require(script.Parent.UI.Panels)

local gui = K.new("ScreenGui", { Name = "NeonUI", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, Parent = Client.player:WaitForChild("PlayerGui") })
-- Масштабируемый корень: одинаковая компоновка на телефоне, планшете и мониторе
local root = K.box({ Name = "Root", Parent = gui })
local scale = K.new("UIScale", { Parent = root })
local cam = Workspace.CurrentCamera
local function fit()
	local v = cam.ViewportSize
	local s = math.clamp(math.min(v.X / 1280, v.Y / 700), 0.5, 1.4)
	scale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
end
cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

-- ── экран загрузки ───────────────────────────────────────────────────────────
local cover = K.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.col.ink, ZIndex = 100, Parent = root })
K.text({ Text = "NEON INDUSTRIES", FontFace = Font.new("rbxasset://fonts/families/Michroma.json"), TextSize = 46, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(900, 60), ZIndex = 101, Parent = cover })
local tip = K.text({ Text = "Запускаем генераторы…", TextColor3 = K.col.dim, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(600, 24), ZIndex = 101, Parent = cover })
local bar = K.bar({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 6), ZIndex = 101, Parent = cover }, K.col.mint)
bar.set(0.35)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)
K.start()
W.init(root)
Notify.init(root)
Hud.init(root)
Panels.init()
bar.set(0.6)

Client.on("ready", function()
	Panels.setQuality(Client.state.settings.quality)
	Factory.start()
	WorldR.start()
	Animator.start()
	Sfx.volume("music", Client.state.settings.music)
	Sfx.volume("sfx", Client.state.settings.sfx)
	Sfx.startMusic()
	tip.Text = "Собираем фабрику…"
	bar.set(1)
	task.wait(1.6)
	for _, x in cover:GetDescendants() do
		if x:IsA("TextLabel") then
			K.tween(x, 0.5, { TextTransparency = 1 })
		end
	end
	K.tween(cover, 0.6, { BackgroundTransparency = 1 })
	task.wait(0.6)
	cover:Destroy()
	if not Client.state.owned.iron_proc then
		Notify.toast("Добро пожаловать! Этот цех давно заброшен. Встаньте на светящуюся площадку, чтобы запустить генератор.", "event")
	end
end)

-- ── обучение: короткие подсказки по ходу первых покупок ──────────────────────
local HINTS: { [string]: string } = {
	generator = "Энергия есть! Теперь нужна буровая: следуйте за мятным лучом.",
	iron_ext = "Сырьё пошло. Проложите конвейер к станку.",
	iron_belt = "Осталось поставить плавильню, и линия заработает.",
	iron_proc = "Линия запущена! Товар копится на складе справа вверху. Жмите «Продать всё».",
	warehouse = "Склад растёт вместе с уровнем «Вместимость».",
	office = "Открыты контракты: они платят заметно больше обычной продажи.",
	robot_1 = "Робот продаёт товар сам. Даже когда вас нет в игре.",
	lab_1 = "Лаборатория даёт очки исследований. Откройте «Технологии».",
	sector_c = "Сплавам нужны железо и медь со склада. Нажмите на ресурс в списке, чтобы копить его.",
}
Client.on("built", function(v)
	local it = Config.Items.byId[v.id]
	Sfx.play("buy")
	if it.kind == "sector" or it.price >= 400000 then
		Notify.rare(string.upper(it.name), it.desc)
	else
		Notify.toast("Построено: " .. it.name, "info")
	end
	if HINTS[v.id] then
		task.delay(1.5, Notify.toast, HINTS[v.id], "event")
	end
end)
Client.on("pickup", function(v)
	Sfx.play("reward")
	Fx.burst("sparkle", v.at, 20)
	Client.fire("sold", { cash = v.cash })
end)
Client.on("teleported", function()
	Sfx.play("teleport")
	local f = K.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.col.mint, BackgroundTransparency = 0.2, ZIndex = 60, Parent = root })
	K.tween(f, 0.6, { BackgroundTransparency = 1 })
	task.delay(0.65, function()
		f:Destroy()
	end)
end)
Client.on("cosmetic", function(v)
	Sfx.play("reward")
	Notify.toast("Новинка в коллекции: " .. Config.Cosmetics.byId[v.id].name, "rare")
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	if player ~= Players.LocalPlayer then
		return
	end
	local id = prompt.Parent and prompt.Parent:GetAttribute("Terminal")
	if type(id) == "string" then
		Panels.terminal(id)
	end
end)
Client.start()
