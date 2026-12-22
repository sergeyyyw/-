--!strict
-- Сборка модели из мешей по описанию Models и анимация её подвижных узлов.
local Models = require(script.Parent.Models)
local Mesh = require(script.Parent.MeshLibrary)
local c = Color3.fromRGB

local R = {}
type Role = { mat: Enum.Material, color: Color3, tr: number?, refl: number?, shadow: boolean? }
local M = Enum.Material
R.roles = {
	hull = { mat = M.SmoothPlastic, color = c(206, 211, 220), refl = 0.05, shadow = true },
	dark = { mat = M.Metal, color = c(44, 49, 62), shadow = true },
	steel = { mat = M.Metal, color = c(150, 160, 176), refl = 0.12, shadow = true },
	trim = { mat = M.SmoothPlastic, color = c(240, 138, 44), refl = 0.04, shadow = true },
	neon = { mat = M.Neon, color = c(55, 245, 197) },
	core = { mat = M.Neon, color = c(255, 120, 60) },
	glass = { mat = M.Glass, color = c(140, 205, 226), tr = 0.55, refl = 0.15 },
	rubber = { mat = M.Plastic, color = c(26, 28, 34) },
	grate = { mat = M.DiamondPlate, color = c(84, 92, 106) },
	concrete = { mat = M.Concrete, color = c(122, 126, 136), shadow = true },
	warn = { mat = M.SmoothPlastic, color = c(250, 196, 40) },
	res = { mat = M.Metal, color = c(205, 122, 82), refl = 0.2 },
	resA = { mat = M.Metal, color = c(172, 182, 198), refl = 0.2 },
	resB = { mat = M.Metal, color = c(232, 124, 66), refl = 0.2 },
	rust = { mat = M.CorrodedMetal, color = c(124, 76, 52), shadow = true },
	leaf = { mat = M.Neon, color = c(38, 176, 140), shadow = true },
	soil = { mat = M.Slate, color = c(64, 58, 76), shadow = true },
	holo = { mat = M.Neon, color = c(90, 200, 255), tr = 0.55 },
} :: { [string]: Role }
-- Цвет энергии у конкретных машин
local CORE: { [string]: Color3 } = {
	refinery = c(178, 96, 255), collider = c(255, 70, 172), assembler = c(255, 70, 172), lab = c(90, 170, 255), quantum_gen = c(255, 70, 172), upgrade_core = c(120, 230, 255),
	research_dome = c(120, 190, 255), secret_lab = c(255, 70, 172), fragment = c(255, 70, 172), sorter = c(255, 92, 122), lab_door = c(255, 70, 172), trade_center = c(255, 194, 75), hub_monument = c(255, 178, 84),
}
R.live = {} :: { [any]: boolean } -- модели с подвижными узлами, их двигает Animator

export type Theme = { [string]: Color3 }
export type Handle = {
	name: string, cf: CFrame, scale: Vector3, root: BasePart, folder: Instance, parts: { { p: BasePart, off: CFrame, j: string, role: string } },
	joints: { any }, jcf: { [string]: CFrame }, phase: number, speed: number, target: number, open: number, wantOpen: number, dead: boolean, ready: boolean, moving: boolean,
	lights: { PointLight }, fx: { ParticleEmitter }, theme: Theme, static: { number }, animated: { number }, stamp: number, extra: any?, glass: number?,
}
export type Opts = { parent: Instance, theme: Theme?, scale: Vector3?, light: boolean?, fx: ((string, Attachment) -> ParticleEmitter?)?, still: boolean?, done: ((Handle) -> ())? }

function R.style(p: BasePart, role: string, model: string, theme: Theme?)
	local r = R.roles[role] or R.roles.hull
	p.Material = r.mat
	p.Color = theme and theme[role] or role == "core" and CORE[model] or r.color
	p.Transparency = r.tr or 0
	p.Reflectance = r.refl or 0
	p.CastShadow = r.shadow == true
end

function R.build(name: string, cf: CFrame, o: Opts): Handle
	local def = Models[name]
	assert(def, "нет модели " .. name)
	local s = o.scale or Vector3.one
	local folder = Instance.new("Folder")
	folder.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = false, false, false, false
	root.Transparency = 1
	root.Size = Vector3.new(0.5, 0.5, 0.5)
	root.CFrame = cf
	root.Parent = folder
	local h: Handle = {
		name = name, cf = cf, scale = s, root = root, folder = folder, parts = {}, joints = {}, jcf = {}, phase = (cf.X * 0.37 + cf.Z * 0.13) % 10, speed = 1, target = 1,
		open = 0, wantOpen = 0, dead = false, ready = false, moving = false, lights = {}, fx = {}, theme = o.theme or {}, static = {}, animated = {}, stamp = 0,
	}
	for _, j in def.joints do
		table.insert(h.joints, { n = j.n, k = j.k, p = j.p * s, a = j.a, amp = j.amp, sp = j.sp, up = j.up, ph = j.ph })
	end
	if o.light ~= false then
		for _, l in def.lights do
			local at = Instance.new("Attachment")
			at.Position = l.o * s
			at.Parent = root
			local pl = Instance.new("PointLight")
			pl.Color = h.theme[l.r] or l.r == "core" and CORE[name] or R.roles[l.r].color
			pl.Range = math.min(60, l.rng * s.X)
			pl.Brightness = l.b
			pl.Shadows = false
			pl.Parent = at
			table.insert(h.lights, pl)
		end
	end
	if o.fx then
		for _, f in def.fx do
			local at = Instance.new("Attachment")
			at.Position = f.o * s
			at.Parent = root
			local e = o.fx(f.k, at)
			if e then
				table.insert(h.fx, e)
			end
		end
	end
	folder.Parent = o.parent
	if #h.joints > 0 and not o.still then
		R.live[h] = true
	end
	task.spawn(function()
		for _, d in def.parts do
			local tpl = Mesh.get(d)
			if h.dead then
				return
			end
			local p = tpl:Clone()
			R.style(p, d.r, name, h.theme)
			p.Size = d.s * s
			local off = CFrame.new(d.o * s)
			p.CFrame = h.cf * (h.jcf[d.j] or CFrame.identity) * off
			p.Parent = folder
			table.insert(h.parts, { p = p, off = off, j = d.j, role = d.r })
			table.insert(d.j == "" and h.static or h.animated, #h.parts)
		end
		h.ready = true
		if o.done then
			o.done(h)
		end
	end)
	return h
end

function R.recolor(h: Handle, theme: Theme)
	h.theme = theme
	for _, x in h.parts do
		R.style(x.p, x.role, h.name, theme)
	end
	for i, l in h.lights do
		local role = Models[h.name].lights[i].r
		l.Color = theme[role] or role == "core" and CORE[h.name] or R.roles[role].color
	end
end
function R.destroy(h: Handle)
	h.dead = true
	R.live[h] = nil
	h.folder:Destroy()
end

-- Поза узлов на текущей фазе. Записывает новые CFrame в общие массивы для BulkMoveTo.
local TAU = math.pi * 2
function R.pose(h: Handle, outP: { BasePart }, outC: { CFrame }, all: boolean?)
	local t = h.phase
	for _, j in h.joints do
		local base = h.jcf[j.up] or CFrame.identity
		local cf: CFrame
		if j.k == "spin" then
			cf = CFrame.new(j.p) * CFrame.fromAxisAngle(j.a, (t * j.sp + j.ph) % 1 * TAU) * CFrame.new(-j.p)
		elseif j.k == "swing" then
			cf = CFrame.new(j.p) * CFrame.fromAxisAngle(j.a, math.rad(j.amp) * math.sin((t * j.sp + j.ph) * TAU)) * CFrame.new(-j.p)
		elseif j.k == "slide" then
			cf = CFrame.new(j.a * h.scale * (j.amp * math.sin((t * j.sp + j.ph) * TAU)))
		else
			cf = CFrame.new(j.a * h.scale * (j.amp * h.open))
		end
		h.jcf[j.n] = base * cf
	end
	for _, i in h.animated do
		local x = h.parts[i]
		table.insert(outP, x.p)
		table.insert(outC, h.cf * h.jcf[x.j] * x.off)
	end
	if all then
		h.root.CFrame = h.cf
		for _, i in h.static do
			local x = h.parts[i]
			table.insert(outP, x.p)
			table.insert(outC, h.cf * x.off)
		end
	end
end
return R
