--!strict
-- Частицы и вспышки. Текстуры — встроенные в клиент.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local F = {}
local c = Color3.fromRGB
local SPARK, SMOKE, FIRE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
F.enabled = true

local function seq(...: number): NumberSequence
	local a = { ... }
	local k = {}
	for i, v in a do
		table.insert(k, NumberSequenceKeypoint.new((i - 1) / (#a - 1), v))
	end
	return NumberSequence.new(k)
end
type Spec = { tex: string, rate: number, life: NumberRange, speed: NumberRange, size: NumberSequence, tr: NumberSequence, color: Color3, le: number, acc: Vector3?, spread: number?, rot: number? }
local kinds: { [string]: Spec } = {
	smoke = { tex = SMOKE, rate = 5, life = NumberRange.new(2.5, 4), speed = NumberRange.new(3, 5), size = seq(0.8, 2.4, 4), tr = seq(0.65, 0.8, 1), color = c(150, 160, 180), le = 0.1, acc = Vector3.new(1.2, 1, 0), spread = 12, rot = 30 },
	dust = { tex = SMOKE, rate = 7, life = NumberRange.new(0.8, 1.6), speed = NumberRange.new(2, 5), size = seq(0.6, 2), tr = seq(0.6, 1), color = c(170, 150, 130), le = 0, spread = 180, rot = 60 },
	ember = { tex = SPARK, rate = 9, life = NumberRange.new(0.8, 1.7), speed = NumberRange.new(4, 9), size = seq(0.28, 0), tr = seq(0, 0.2, 1), color = c(255, 142, 60), le = 1, acc = Vector3.new(0, 2, 0), spread = 24 },
	spark = { tex = SPARK, rate = 6, life = NumberRange.new(0.25, 0.6), speed = NumberRange.new(6, 14), size = seq(0.3, 0), tr = seq(0, 0, 1), color = c(255, 224, 150), le = 1, acc = Vector3.new(0, -30, 0), spread = 180 },
	sparkle = { tex = SPARK, rate = 5, life = NumberRange.new(1, 2.2), speed = NumberRange.new(0.6, 2), size = seq(0, 0.4, 0), tr = seq(0.1, 0.1, 1), color = c(214, 190, 255), le = 1, spread = 180, rot = 80 },
	energy = { tex = SPARK, rate = 16, life = NumberRange.new(0.6, 1.2), speed = NumberRange.new(2, 7), size = seq(0.1, 0.6, 0), tr = seq(0.2, 0, 1), color = c(160, 240, 255), le = 1, spread = 180, rot = 160 },
	bubble = { tex = SPARK, rate = 4, life = NumberRange.new(1, 2), speed = NumberRange.new(1, 2), size = seq(0.2, 0.3, 0), tr = seq(0.3, 1), color = c(120, 210, 255), le = 0.8, spread = 20 },
	frost = { tex = SMOKE, rate = 3, life = NumberRange.new(1.5, 2.5), speed = NumberRange.new(0.3, 1), size = seq(0.8, 2.4), tr = seq(0.8, 1), color = c(190, 230, 255), le = 0.4, spread = 180, rot = 20 },
	thrust = { tex = FIRE, rate = 40, life = NumberRange.new(0.2, 0.45), speed = NumberRange.new(10, 18), size = seq(1.3, 0), tr = seq(0.1, 1), color = c(110, 225, 255), le = 1, spread = 6 },
	rocket = { tex = FIRE, rate = 90, life = NumberRange.new(0.6, 1.2), speed = NumberRange.new(40, 60), size = seq(6, 9, 0), tr = seq(0, 0.3, 1), color = c(255, 176, 92), le = 1, spread = 10 },
}
function F.emitter(kind: string, at: Instance, color: Color3?): ParticleEmitter?
	local k = kinds[kind]
	if not k or not F.enabled then
		return nil
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = k.tex
	e.Rate = k.rate
	e.Lifetime = k.life
	e.Speed = k.speed
	e.Size = k.size
	e.Transparency = k.tr
	e.Color = ColorSequence.new(color or k.color)
	e.LightEmission = k.le
	e.Acceleration = k.acc or Vector3.zero
	e.SpreadAngle = Vector2.new(k.spread or 0, k.spread or 0)
	e.RotSpeed = NumberRange.new(-(k.rot or 0), k.rot or 0)
	if kind == "rocket" then
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Enabled = false
	elseif kind == "thrust" then
		e.EmissionDirection = Enum.NormalId.Left
	end
	e.Parent = at
	return e
end
local holder: BasePart?
local function anchor(): BasePart
	if not holder then
		local p = Instance.new("Part")
		p.Name = "FxAnchor"
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.Transparency = 1
		p.Size = Vector3.one
		p.CFrame = CFrame.new()
		p.Parent = Workspace
		holder = p
	end
	return holder :: BasePart
end
-- Разовый всплеск частиц в точке мира
function F.burst(kind: string, pos: Vector3, n: number, color: Color3?)
	local at = Instance.new("Attachment")
	at.CFrame = CFrame.new(pos)
	at.Parent = anchor()
	local e = F.emitter(kind, at, color)
	if e then
		e.Enabled = false
		e:Emit(n)
	end
	task.delay(4, function()
		at:Destroy()
	end)
end
-- Расходящееся неоновое кольцо и вспышка света
function F.ring(pos: Vector3, r: number, color: Color3, time: number?)
	local t = time or 0.7
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.25
	p.Size = Vector3.new(0.25, 2, 2)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, math.min(60, r * 3), 6
	l.Parent = p
	p.Parent = Workspace
	local ti = TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	TweenService:Create(p, ti, { Size = Vector3.new(0.05, r * 2, r * 2), Transparency = 1 }):Play()
	TweenService:Create(l, ti, { Brightness = 0 }):Play()
	task.delay(t + 0.1, function()
		p:Destroy()
	end)
end
return F
