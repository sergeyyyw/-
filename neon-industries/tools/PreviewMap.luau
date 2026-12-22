-- ПРЕДПРОСМОТР КАРТЫ В РЕДАКТОРЕ (без запуска игры)
-- Studio → View → Command Bar → вставить весь файл → Enter. Повторный запуск убирает предпросмотр.
-- Модели появятся в Workspace.MapPreview. Папка не сохраняется в файл. Двигать нужно якоря в Workspace.Map.Props.
local old = workspace:FindFirstChild("MapPreview")
if old then
	old:Destroy()
	print("Предпросмотр убран")
	return
end
local Shared = game:GetService("ReplicatedStorage").Shared
local Rig = require(Shared.Rig)
local f = Instance.new("Folder")
f.Name = "MapPreview"
f.Archivable = false
f.Parent = workspace
local n = 0
for _, a in game:GetService("CollectionService"):GetTagged("NIProp") do
	Rig.build(a:GetAttribute("Model"), a.CFrame, { parent = f, scale = Vector3.one * (a:GetAttribute("Scale") or 1), still = true })
	n += 1
end
print("Моделей на карте: " .. n)
