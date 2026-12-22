-- Собирает статичную карту: платформы, дороги, коллайдеры и якоря моделей.
-- Визуальные меши к якорям (тег NIProp) подставляет клиент или команда Bake в Studio.
return function(env)
	local Instance, Models, World = env.Instance, env.Models, env.World
	local V, CF, rad, rgb = env.Vector3.new, env.CFrame, math.rad, env.Color3.fromRGB
	local Enum = env.Enum
	local ang = CF.Angles
	local map = Instance.new("Folder")
	map.Name = "Map"
	local function folder(n)
		local f = Instance.new("Folder")
		f.Name = n
		f.Parent = map
		return f
	end
	local ground, props, colliders = folder("Ground"), folder("Props"), folder("Colliders")

	local ASPHALT, SLAB, PAVE, DARK = rgb(48, 52, 65), rgb(76, 82, 100), rgb(96, 103, 122), rgb(42, 46, 59)
	local MINT, AMBER, CORAL = rgb(55, 245, 197), rgb(255, 178, 84), rgb(255, 92, 122)

	local function part(name, size, cf, color, mat, parent, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or Enum.Material.Concrete
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Parent = parent or ground
		return p
	end
	local function glow(name, size, cf, color)
		local p = part(name, size, cf, color, Enum.Material.Neon)
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		return p
	end
	-- плита: верх на высоте y
	local function slab(x, z, sx, sz, color, mat, y, h)
		h = h or 6
		return part("Slab", V(sx, h, sz), CF.new(x, (y or 1) - h / 2, z), color or SLAB, mat)
	end
	local function disc(x, z, r, color, mat, y, h)
		h = h or 6
		return part("Disc", V(h, r * 2, r * 2), CF.new(x, (y or 1) - h / 2, z) * ang(0, 0, rad(90)), color or SLAB, mat, ground, Enum.PartType.Cylinder)
	end
	local function ringGlow(x, z, r, n, color, y)
		local L = 2 * math.pi * r / n
		for i = 1, n do
			local a = i / n * math.pi * 2
			glow("Rim", V(L * 1.02, 0.35, 0.5), CF.new(x + math.cos(a) * r, y or 0.2, z + math.sin(a) * r) * ang(0, -a + math.pi / 2, 0), color)
		end
	end

	-- якорь модели + коллайдеры
	local function prop(model, cf, attrs, scale)
		assert(Models[model], "нет модели " .. model)
		scale = scale or 1
		local a = Instance.new("Part")
		a.Name = model
		a.Anchored = true
		a.Size = V(1, 1, 1)
		a.Transparency = 1
		a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow = false, false, false, false
		a.CFrame = cf
		a:SetAttribute("Model", model)
		if scale ~= 1 then
			a:SetAttribute("Scale", scale)
		end
		for k, v in attrs or {} do
			a:SetAttribute(k, v)
		end
		a:AddTag("NIProp")
		a.Parent = props
		for _, c in Models[model].cols do
			local p = Instance.new("Part")
			p.Name = "Col"
			p.Anchored = true
			p.Transparency = 1
			p.CastShadow, p.CanTouch = false, false
			p.Size = c.s * scale
			p.CFrame = cf * CF.new(c.o * scale) * ang(0, rad(c.ry), 0)
			p.Parent = colliders
		end
		return a
	end
	local function road(x1, z1, x2, z2, w)
		local dx, dz = x2 - x1, z2 - z1
		local L = math.sqrt(dx * dx + dz * dz)
		local cf = CF.new((x1 + x2) / 2, 0, (z1 + z2) / 2) * ang(0, math.atan2(dx, dz), 0)
		part("Road", V(w, 6, L), cf * CF.new(0, -2, 0), PAVE)
		part("Asphalt", V(w * 0.62, 0.3, L), cf * CF.new(0, 0.95, 0), ASPHALT, Enum.Material.Asphalt)
		for _, s in { -1, 1 } do
			glow("Edge", V(0.35, 0.3, L), cf * CF.new(s * w * 0.31, 1.02, 0), MINT)
			glow("Side", V(0.3, 0.5, L), cf * CF.new(s * w / 2, -0.4, 0), MINT)
		end
		for i = 1, math.floor(L / 22) do
			glow("Dash", V(0.6, 0.1, 7), cf * CF.new(0, 1.12, -L / 2 + i * 22 - 11), rgb(220, 228, 240))
		end
		return cf, L
	end

	-- ── Центральная площадь ────────────────────────────────────────────────
	disc(0, 0, 100, PAVE)
	disc(0, 0, 78, SLAB, nil, 1.12)
	disc(0, 0, 40, DARK, Enum.Material.Slate, 1.24)
	ringGlow(0, 0, 100, 48, MINT, -0.2)
	ringGlow(0, 0, 78, 40, MINT, 1.16)
	ringGlow(0, 0, 40, 28, AMBER, 1.28)
	prop("hub_monument", CF.new(0, 1.2, 0))
	for i = 0, 11 do
		local a = rad(i * 30 + 15)
		prop("tree", CF.new(math.cos(a) * 70, 1.1, math.sin(a) * 70) * ang(0, a, 0))
		if i % 2 == 0 then
			prop("bench", CF.new(math.cos(a + 0.2) * 66, 1.1, math.sin(a + 0.2) * 66) * ang(0, -a - 0.2 - math.pi / 2, 0))
		end
	end
	for i = 0, 7 do
		local a = rad(i * 45 + 22.5)
		prop("lamp", CF.new(math.cos(a) * 86, 1, math.sin(a) * 86) * ang(0, -a + math.pi, 0))
	end
	-- табло лидеров
	for _, b in { { "cash", -34 }, { "rocket", 34 } } do
		local a = rad(-90 + b[2])
		prop("billboard", CF.new(math.cos(a) * 88, 1, math.sin(a) * 88) * ang(0, -a - math.pi / 2, 0), { Board = b[1] })
	end
	prop("billboard", CF.new(-62, 1, 64) * ang(0, rad(135), 0), { Board = "rating" })
	prop("billboard", CF.new(62, 1, 64) * ang(0, rad(-135), 0), { Board = "event" })
	-- порталы
	local portals = { { "trade", 62, -20, -72 }, { "research", -62, -20, 72 }, { "space", 26, 62, -157 }, { "rare", 46, 48, -136 }, { "industrial", -26, 62, 157 } }
	for _, p in portals do
		prop("portal", CF.new(p[2], 1.1, p[3]) * ang(0, rad(p[4]), 0), { Zone = p[1] }, 0.8)
	end

	-- ── Промышленный район и участки ───────────────────────────────────────
	slab(0, -412, 460, 616, SLAB)
	road(0, -96, 0, -700, 60)
	for i = 0, 3 do
		glow("EdgeE", V(0.4, 0.5, 616), CF.new(i < 2 and -230 or 230, -0.2 - i % 2 * 2, -412), MINT)
	end
	for i, cf in World.plots do
		for id, b in env.Items.sectors do
			local depth = b[2] - b[1]
			local f = part("Floor_" .. id, V(World.PLOT_W, 0.6, depth), cf * CF.new(0, -0.25, (b[1] + b[2]) / 2), rgb(48, 53, 66), Enum.Material.Concrete)
			f:SetAttribute("Plot", i)
			f:SetAttribute("Sector", id)
			f:AddTag("NIFloor")
		end
		prop("gate", cf * CF.new(World.GATE_X, 0, World.PLOT_FRONT), { Plot = i })
		prop("upgrade_core", cf * CF.new(World.CORE), { Plot = i })
		-- ограда
		local function fence(x1, z1, x2, z2)
			local dx, dz = x2 - x1, z2 - z1
			local L = math.sqrt(dx * dx + dz * dz)
			local n = math.floor(L / 10 + 0.5)
			local base = cf * CF.new((x1 + x2) / 2, 0, (z1 + z2) / 2) * ang(0, math.atan2(-dz, dx), 0)
			for k = 1, n do
				prop("fence", base * CF.new((k - (n + 1) / 2) * L / n, 0, 0), { Plot = i })
			end
			local c = part("Col", V(L, 9, 1), base * CF.new(0, 4.5, 0), DARK, nil, colliders)
			c.Transparency, c.CastShadow = 1, false
		end
		fence(-70, 70, -28, 70)
		fence(0, 70, 70, 70)
		fence(70, 70, 70, -110)
		fence(70, -110, -70, -110)
		fence(-70, -110, -70, 70)
		-- освещение вдоль проспекта
		for _, x in { -52, 40 } do
			prop("lamp", cf * CF.new(x, 0, 74) * ang(0, rad(-90), 0))
		end
	end
	for _, z in { -112, -268, -424 } do
		for _, s in { -1, 1 } do
			prop("tree", CF.new(s * 26, 1, z))
		end
	end
	-- площадь в конце проспекта
	prop("billboard", CF.new(0, 1, -690), { Board = "event" }, 1.3)
	for _, s in { -1, 1 } do
		prop("factory_block", CF.new(s * 66, 1, -676))
		prop("factory_block", CF.new(s * 130, 1, -676))
		prop("tank_farm", CF.new(s * 196, 1, -668) * ang(0, rad(90), 0))
		for k = 0, 2 do
			prop("container", CF.new(s * (180 + k * 9), 1 + (k == 1 and 7.4 or 0), -690) * ang(0, rad(90), 0))
		end
		prop("mega_crane", CF.new(s * 222, 1, -640) * ang(0, rad(s == 1 and 180 or 0), 0))
		prop("portal", CF.new(s * 40, 1, -640) * ang(0, rad(-s * 90), 0), { Zone = "hub" }, 0.8)
	end
	prop("container", CF.new(-52, 1, -640) * ang(0, rad(20), 0))
	prop("container", CF.new(52, 1, -640) * ang(0, rad(-12), 0))

	-- ── Торговый центр ─────────────────────────────────────────────────────
	road(94, 0, 282, 0, 40)
	disc(330, 0, 66, PAVE)
	ringGlow(330, 0, 66, 36, AMBER, -0.2)
	prop("trade_center", World.TRADE)
	for i = 0, 5 do
		local a = rad(i * 60 + 30)
		prop(i % 2 == 0 and "tree" or "lamp", CF.new(330 + math.cos(a) * 58, 1, math.sin(a) * 58) * ang(0, -a + math.pi, 0))
	end
	prop("portal", CF.new(282, 1, -24) * ang(0, rad(-90), 0), { Zone = "hub" }, 0.8)
	-- ── Исследовательский комплекс ─────────────────────────────────────────
	road(-94, 0, -282, 0, 40)
	disc(-330, 0, 66, PAVE)
	ringGlow(-330, 0, 66, 36, rgb(90, 170, 255), -0.2)
	prop("research_dome", World.RESEARCH)
	for i = 0, 5 do
		local a = rad(i * 60 + 30)
		prop(i % 2 == 0 and "lamp" or "tree", CF.new(-330 + math.cos(a) * 58, 1, math.sin(a) * 58) * ang(0, -a + math.pi, 0))
	end
	prop("portal", CF.new(-282, 1, -24) * ang(0, rad(90), 0), { Zone = "hub" }, 0.8)

	-- ── Космопорт ──────────────────────────────────────────────────────────
	road(0, 94, 0, 304, 44)
	slab(0, 420, 230, 250, PAVE)
	disc(0, 420, 46, DARK, Enum.Material.Slate, 1.3)
	ringGlow(0, 420, 46, 32, CORAL, 1.34)
	ringGlow(0, 420, 30, 24, AMBER, 1.36)
	for _, s in { -1, 1 } do
		glow("EdgeS", V(0.4, 0.5, 250), CF.new(s * 115, -0.2, 420), CORAL)
		for k = 0, 3 do
			prop("lamp", CF.new(s * 60, 1, 316 + k * 66) * ang(0, rad(s == 1 and 180 or 0), 0))
		end
		prop("tank_farm", CF.new(s * 88, 1, 470) * ang(0, rad(90), 0))
		prop("container", CF.new(s * 84, 1, 392))
		prop("container", CF.new(s * 84, 8.4, 392) * ang(0, rad(6), 0))
		prop("container", CF.new(s * 84, 1, 401))
	end
	prop("rocket", World.ROCKET * CF.new(0, 0.3, 0), { Rocket = true })
	prop("launch_tower", CF.new(-28, 1.3, 420))
	prop("factory_block", CF.new(60, 1, 522) * ang(0, math.pi, 0))
	prop("factory_block", CF.new(-60, 1, 522) * ang(0, math.pi, 0))
	prop("mega_crane", CF.new(96, 1, 520) * ang(0, rad(200), 0))
	prop("portal", CF.new(40, 1, 322) * ang(0, rad(-90), 0), { Zone = "hub" }, 0.8)
	prop("billboard", CF.new(-44, 1, 322) * ang(0, math.pi, 0), { Board = "cargo" }, 0.9)

	-- ── Кристальный остров ─────────────────────────────────────────────────
	disc(390, 390, 112, rgb(52, 46, 66), Enum.Material.Slate)
	disc(390, 390, 118, rgb(38, 34, 50), Enum.Material.Slate, -0.6)
	ringGlow(390, 390, 112, 44, rgb(178, 96, 255), 0.6)
	prop("mountain", CF.new(456, 0.5, 398) * ang(0, rad(30), 0), { Res = "crystal" })
	prop("mountain", CF.new(398, 0.5, 470) * ang(0, rad(160), 0), { Res = "crystal" }, 0.8)
	prop("mountain", CF.new(448, 0.5, 322) * ang(0, rad(250), 0), { Res = "alloy" }, 0.7)
	prop("portal", CF.new(316, 1, 372) * ang(0, rad(90), 0), { Zone = "hub" }, 0.8)
	-- мосты
	local function bridge(x1, z1, x2, z2)
		local dx, dz = x2 - x1, z2 - z1
		local L = math.sqrt(dx * dx + dz * dz)
		local n = math.max(1, math.floor(L / 40 + 0.5))
		local cf = CF.new((x1 + x2) / 2, 0, (z1 + z2) / 2) * ang(0, math.atan2(-dz, dx), 0)
		part("Deck", V(L + 4, 1.4, 25), cf * CF.new(0, 0.3, 0), ASPHALT, Enum.Material.Asphalt)
		glow("Mid", V(L, 0.1, 0.5), cf * CF.new(0, 1.03, 0), AMBER)
		for k = 1, n do
			prop("bridge", cf * CF.new((k - (n + 1) / 2) * L / n, 1, 0))
		end
	end
	bridge(114, 360, 284, 360)
	bridge(330, 62, 330, 300)
	-- ── Секретная лаборатория: служебный мостик в тумане ───────────────────
	part("Catwalk", V(264, 1, 9), CF.new(-246, 0.5, 330), DARK, Enum.Material.DiamondPlate)
	for _, s in { -1, 1 } do
		part("Rail", V(264, 0.4, 0.4), CF.new(-246, 4, 330 + s * 4.4), rgb(92, 98, 114), Enum.Material.Metal)
		for k = 0, 10 do
			part("Post", V(0.4, 3.2, 0.4), CF.new(-378 + k * 26, 2.4, 330 + s * 4.4), rgb(92, 98, 114), Enum.Material.Metal)
		end
	end
	disc(-420, 330, 48, DARK, Enum.Material.Slate)
	ringGlow(-420, 330, 48, 24, rgb(255, 70, 172), 0)
	prop("secret_lab", World.SECRET)
	local door = prop("lab_door", CF.new(-396, 1, 330) * ang(0, rad(90), 0), { SecretDoor = true })
	door.Name = "SecretDoor"
	for _, s in { -1, 1 } do
		prop("mountain", CF.new(-440, -2, 330 + s * 62) * ang(0, rad(s * 70), 0), { Res = "quantum" }, 0.8)
	end

	-- ── Горизонт: город на воде ────────────────────────────────────────────
	local rnd = 17
	local function r()
		rnd = (rnd * 1103515245 + 12345) % 2147483648
		return rnd / 2147483648
	end
	local kinds = { "tower_a", "tower_b", "tower_c" }
	local spots = {
		{ -190, 190 }, { -250, 250 }, { -150, 300 }, { 200, 170 }, { 230, 250 }, { 210, -80 }, { 470, 90 }, { 500, -60 }, { 440, -140 }, { 330, -190 }, { -470, 110 }, { -480, -60 }, { -400, -150 }, { -300, -170 },
		{ 330, -330 }, { 360, -470 }, { 320, -610 }, { -330, -330 }, { -370, -480 }, { -320, -620 }, { 0, -790 }, { 130, -800 }, { -130, -800 }, { 190, 640 }, { -170, 650 }, { 0, 680 }, { -330, 480 }, { 560, 240 }, { -560, 230 }, { 600, 480 }, { -590, -330 }, { 590, -320 },
	}
	for i, s in spots do
		local k = kinds[i % 3 + 1]
		local sc = 0.9 + r() * 0.8
		prop(k, CF.new(s[1], -4, s[2]) * ang(0, rad(math.floor(r() * 4) * 90 + 15), 0), { Far = true }, sc)
		disc(s[1], s[2], 26 * sc, DARK, Enum.Material.Slate, -4, 14)
	end

	-- ── Терминалы ──────────────────────────────────────────────────────────
	for _, t in World.terminals do
		local a = prop("kiosk", t.at, { Terminal = t.id, Title = t.name })
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "Prompt"
		pr.ActionText = "Открыть"
		pr.ObjectText = t.name
		pr.MaxActivationDistance = 12
		pr.HoldDuration = 0
		pr.RequiresLineOfSight = false
		pr.Parent = a
		local top = Instance.new("Attachment")
		top.Name = "Top"
		top.CFrame = CF.new(0, 9.4, 0)
		top.Parent = a
	end

	local sp = Instance.new("SpawnLocation")
	sp.Anchored, sp.Transparency, sp.CanCollide = true, 1, false
	sp.Size = V(16, 1, 16)
	sp.CFrame = CF.new(World.SPAWN - V(0, 3.4, 0))
	sp.Parent = map
	return map
end
