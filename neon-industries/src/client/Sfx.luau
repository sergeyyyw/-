--!nonstrict
-- Звук: составные эффекты, позиционные циклы станков и фоновая музыка с плавными переходами.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sounds = require(ReplicatedStorage:WaitForChild("Shared").Config).Sounds

local S = {}
local groups: { [string]: SoundGroup } = {}
local function group(name: string): SoundGroup
	local g = groups[name]
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = "NI_" .. name
		g.Volume = 0.7
		g.Parent = SoundService
		if name == "wet" then
			local r = Instance.new("ReverbSoundEffect")
			r.DecayTime, r.WetLevel, r.DryLevel, r.Density = 1.8, -8, 0, 0.7
			r.Parent = g
		end
		groups[name] = g
	end
	return g
end
local function make(name: string, parent: Instance): (Sound, any)
	local d = Sounds.sfx[name]
	local s = Instance.new("Sound")
	local own = d.custom and d.custom > 0
	s.Name = name
	s.SoundId = own and "rbxassetid://" .. d.custom or d.id
	s.PlaybackSpeed = own and 1 or d.speed
	s.Volume = d.vol
	s.Looped = d.loop == true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMaxDistance = d.dist or 120
	s.RollOffMinDistance = 8
	s.SoundGroup = group(d.reverb and "wet" or "dry")
	s.Parent = parent
	return s, d
end
function S.play(name: string, at: Instance?)
	local d = Sounds.sfx[name]
	if not d then
		return
	end
	local notes = (d.custom and d.custom > 0) and { 1 } or d.notes or { 1 }
	for i, n in notes do
		task.delay((i - 1) * (d.gap or 0), function()
			local s = make(name, at or SoundService)
			s.PlaybackSpeed *= n
			s:Play()
			task.delay(5, function()
				s:Destroy()
			end)
		end)
	end
end
function S.loop(name: string, at: Instance): Sound
	local s = make(name, at)
	s.PlaybackSpeed *= 0.94 + math.random() * 0.12 -- чтобы одинаковые станки не звучали в унисон
	s:Play()
	return s
end
function S.volume(kind: string, v: number)
	if kind == "music" then
		group("music").Volume = v * 0.55
	else
		group("dry").Volume = v
		group("wet").Volume = v
	end
end
function S.startMusic()
	S.loop("wind", SoundService)
	task.spawn(function()
		local i = 0
		while true do
			i = i % #Sounds.music + 1
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. Sounds.music[i]
			s.Volume = 0
			s.SoundGroup = group("music")
			s.Parent = SoundService
			s:Play()
			TweenService:Create(s, TweenInfo.new(5), { Volume = 0.5 }):Play()
			-- Если трек недоступен, просто идём дальше
			local t = 0
			while t < 8 and not s.IsLoaded do
				t += task.wait(1)
			end
			local len = s.TimeLength > 12 and s.TimeLength or (s.IsLoaded and 120 or 20)
			task.wait(len - 6)
			TweenService:Create(s, TweenInfo.new(5), { Volume = 0 }):Play()
			task.wait(6)
			s:Destroy()
		end
	end)
end
return S
