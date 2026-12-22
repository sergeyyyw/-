--!strict
-- Превращает данные из MeshData в MeshPart. Источники по приоритету:
--  1) ReplicatedStorage.BakedMeshes — меши, загруженные в Roblox командой tools/BakeMeshes (рекомендуется для публикации);
--  2) EditableMesh — собирается на лету, загрузок не требует;
--  3) обычная деталь по габаритам — если Mesh API в игре выключен.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local L = {}
local chunks: { [number]: { [string]: string } } = {}
local cache: { [string]: BasePart } = {}
local pending: { [string]: { thread } } = {}
local disabled = false
local failures = 0
local frameStart = os.clock()
L.mode = "editable"
L.count = 0

local function data(chunk: number, key: string): string
	local c = chunks[chunk]
	if not c then
		c = (require :: any)((script.Parent :: any).MeshData["Chunk" .. chunk]) :: { [string]: string }
		chunks[chunk] = c
	end
	return c[key]
end

export type Raw = { pos: { Vector3 }, nor: { Vector3 }, tri: { { number } }, center: Vector3, size: Vector3 }
function L.decode(chunk: number, key: string): Raw
	local b = EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(data(chunk, key))), Enum.CompressionAlgorithm.Zstd)
	local nv, nt = buffer.readu16(b, 0), buffer.readu16(b, 2)
	local f = function(i: number): number
		return buffer.readf32(b, 4 + i * 4)
	end
	local c, s = Vector3.new(f(0), f(1), f(2)), Vector3.new(f(3), f(4), f(5))
	local pos, nor, tri = table.create(nv), table.create(nv), table.create(nt)
	local o = 28
	for i = 1, nv do
		pos[i] = Vector3.new((buffer.readu16(b, o) / 65535 - 0.5) * s.X, (buffer.readu16(b, o + 2) / 65535 - 0.5) * s.Y, (buffer.readu16(b, o + 4) / 65535 - 0.5) * s.Z)
		local x, z = buffer.readu8(b, o + 6) / 127.5 - 1, buffer.readu8(b, o + 7) / 127.5 - 1
		local y = 1 - math.abs(x) - math.abs(z)
		if y < 0 then
			x, z = (1 - math.abs(z)) * (x >= 0 and 1 or -1), (1 - math.abs(x)) * (z >= 0 and 1 or -1)
		end
		nor[i] = Vector3.new(x, y, z).Unit
		o += 8
	end
	for i = 1, nt do
		tri[i] = { buffer.readu16(b, o) + 1, buffer.readu16(b, o + 2) + 1, buffer.readu16(b, o + 4) + 1 }
		o += 6
	end
	return { pos = pos, nor = nor, tri = tri, center = c, size = s }
end

-- EditableMesh из данных (используется и игрой, и командой Bake)
function L.editable(raw: Raw): EditableMesh
	local em = AssetService:CreateEditableMesh()
	if not em then
		error("исчерпан бюджет памяти EditableMesh")
	end
	local ok = pcall(function()
		local v = em:BatchAdd(Enum.MeshAttribute.Vertex, raw.pos)
		local n = em:BatchAdd(Enum.MeshAttribute.Normal, raw.nor)
		local faces, norms = table.create(#raw.tri), table.create(#raw.tri)
		for i, t in raw.tri do
			faces[i] = { v[t[1]], v[t[2]], v[t[3]] }
			norms[i] = { n[t[1]], n[t[2]], n[t[3]] }
		end
		em:BatchSetFaceAttributes(em:BatchAdd(Enum.MeshAttribute.Face, faces), norms)
	end)
	if not ok then
		-- Старые версии клиента без пакетных методов
		em:Destroy()
		em = AssetService:CreateEditableMesh()
		local v, n = table.create(#raw.pos), table.create(#raw.pos)
		for i, p in raw.pos do
			v[i] = em:AddVertex(p)
			n[i] = em:AddNormal(raw.nor[i])
		end
		for _, t in raw.tri do
			local f = em:AddTriangle(v[t[1]], v[t[2]], v[t[3]])
			em:SetFaceNormals(f, { n[t[1]], n[t[2]], n[t[3]] })
		end
	end
	return em
end

local function create(def: any): BasePart
	local baked = ReplicatedStorage:FindFirstChild("BakedMeshes")
	local b = baked and baked:FindFirstChild(def.m)
	if b and b:IsA("BasePart") then
		L.mode = "baked"
		return b:Clone()
	end
	if not disabled then
		local ok, r = pcall(function(): BasePart
			local em = L.editable(L.decode(def.c, def.m))
			local content = Content.fromObject(em)
			local mp: MeshPart
			-- Непрозрачный контент освобождает бюджет редактируемой памяти
			local okC = pcall(function()
				local res, c = AssetService:CreateDataModelContentAsync(content)
				if res ~= Enum.CreateContentResult.Success then
					error("no content")
				end
				mp = AssetService:CreateMeshPartAsync(c, { CollisionFidelity = Enum.CollisionFidelity.Box })
				em:Destroy()
			end)
			if not okC then
				mp = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
			end
			return mp
		end)
		if ok then
			L.count += 1
			failures = 0
			return r
		end
		-- Единичный сбой не выключает меши целиком, три подряд — выключают
		failures += 1
		disabled = failures >= 3
		L.mode = "fallback"
		warn("[Mesh] Mesh API недоступен: " .. tostring(r) .. ". Включите Experience Settings → Security → Allow Mesh / Image APIs или выполните tools/BakeMeshes.")
	end
	local p = Instance.new("Part")
	p.Size = def.s
	return p
end

-- Возвращает общий шаблон. Может ждать, поэтому вызывается из task.spawn.
function L.get(def: any): BasePart
	local key = def.m
	local hit = cache[key]
	if hit then
		return hit
	end
	if pending[key] then
		table.insert(pending[key], coroutine.running())
		coroutine.yield()
		return cache[key]
	end
	pending[key] = {}
	-- Не больше ~5 мс сборки мешей за кадр
	if os.clock() - frameStart > 0.005 then
		task.wait()
		frameStart = os.clock()
	end
	local p = create(def)
	p.Name = key
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Size = def.s
	cache[key] = p
	local w = pending[key]
	pending[key] = nil :: any
	for _, t in w do
		task.spawn(t)
	end
	return p
end
return L
