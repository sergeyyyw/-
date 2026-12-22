-- ЗАГРУЗКА МОДЕЛЕЙ В ROBLOX (рекомендуется перед публикацией)
-- Как запустить: Studio → View → Command Bar → вставить весь файл → Enter.
-- Каждый меш загружается в ваш аккаунт как ассет Mesh, готовые MeshPart складываются в ReplicatedStorage.BakedMeshes.
-- После этого игра не зависит от Mesh API, быстрее загружается и экономит память. Если прервать — запустите ещё раз, продолжит с места.
local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local Models = require(RS.Shared.Models)
local Mesh = require(RS.Shared.MeshLibrary)

local folder = RS:FindFirstChild("BakedMeshes") or Instance.new("Folder")
folder.Name = "BakedMeshes"
folder.Parent = RS

local function upload(em, name)
	-- Новый метод, если он уже доступен в вашей версии Studio
	local ok, content = pcall(function()
		return (AssetService :: any):CreatePlatformContentAsync(em, Enum.AssetType.Mesh, { Name = name })
	end)
	if ok and content then
		return content
	end
	local res, id = AssetService:CreateAssetAsync(em, Enum.AssetType.Mesh, { Name = name, Description = "NEON INDUSTRIES" })
	assert(res == Enum.CreateAssetResult.Success, tostring(res))
	return Content.fromAssetId(id)
end

local list = {}
for _, def in Models do
	for _, d in def.parts do
		if not folder:FindFirstChild(d.m) then
			table.insert(list, d)
		end
	end
end
print(("Нужно загрузить мешей: %d"):format(#list))
local done, failed = 0, 0
for _, d in list do
	for attempt = 1, 5 do
		local ok, err = pcall(function()
			local em = Mesh.editable(Mesh.decode(d.c, d.m))
			local content = upload(em, "NI_" .. d.m)
			local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
			p.Name = d.m
			p.Anchored = true
			p.Size = d.s
			p.Parent = folder
			em:Destroy()
		end)
		if ok then
			done += 1
			break
		elseif attempt == 5 then
			failed += 1
			warn(d.m .. ": " .. tostring(err))
		else
			task.wait(2 ^ attempt) -- лимит загрузок: ждём и повторяем
		end
	end
	if (done + failed) % 20 == 0 then
		print(("%d / %d"):format(done + failed, #list))
	end
end
print(("Готово. Загружено %d, ошибок %d. Сохраните место (Ctrl+S) и опубликуйте."):format(done, failed))
