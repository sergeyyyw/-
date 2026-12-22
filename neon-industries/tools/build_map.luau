-- lune run tools/build_map.luau  →  assets/Map.rbxm
local fs = require("@lune/fs")
local R = require("@lune/roblox") :: any
local M = require("../tests/mock") :: any
local shared = M.mount("src/shared", M.svc("ReplicatedStorage"), "Shared")
local s = M.create("ModuleScript")
s.Parent = shared
M.sources[s] = "return { Models = require(script.Parent.Models), C = require(script.Parent.Config) }"
local L = M.runServer(s)
local map = require("./MapBuilder")({
	Instance = M.Instance, Models = L.Models, World = L.C.World, Items = L.C.Items, Vector3 = R.Vector3, CFrame = R.CFrame, Color3 = R.Color3, Enum = R.Enum,
})
local n = 0
local function conv(x)
	n += 1
	local o = R.Instance.new(x._cn)
	o.Name = x._p.Name
	for k, v in x._p do
		if k ~= "Parent" and k ~= "Name" then
			o[k] = v
		end
	end
	for k, v in x._a do
		o:SetAttribute(k, v)
	end
	for t in x._t do
		o:AddTag(t)
	end
	for _, c in x._c do
		conv(c).Parent = o
	end
	return o
end
local root = conv(map)
fs.writeFile("assets/Map.rbxm", R.serializeModel({ root }))
print("Map.rbxm:", n, "объектов")
