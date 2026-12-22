--!strict
-- Звуки. Каждый эффект собран из файлов, встроенных в клиент Roblox (rbxasset://), поэтому работает без загрузок.
-- Чтобы поставить свой звук, загрузите файл из assets/audio в Creator Hub и впишите id в custom — он заменит встроенный.
export type Sfx = { id: string, speed: number, vol: number, custom: number?, notes: { number }?, gap: number?, loop: boolean?, dist: number?, reverb: boolean? }
local BLIP, WIND, STEPS, BOOM, LAND, RISE, SPLASH = "rbxasset://sounds/volume_slider.ogg", "rbxasset://sounds/action_falling.ogg", "rbxasset://sounds/action_footsteps_plastic.mp3", "rbxasset://sounds/impact_explosion_03.mp3", "rbxasset://sounds/action_jump_land.mp3", "rbxasset://sounds/action_get_up.mp3", "rbxasset://sounds/impact_water.mp3"
local sfx: { [string]: Sfx } = {
	click = { id = BLIP, speed = 1.5, vol = 0.35, custom = 0 },
	hover = { id = BLIP, speed = 2.2, vol = 0.12, custom = 0 },
	error = { id = BLIP, speed = 0.55, vol = 0.5, custom = 0, notes = { 1, 0.8 }, gap = 0.09 },
	buy = { id = BLIP, speed = 1, vol = 0.5, custom = 0, notes = { 1, 1.26, 1.5, 2 }, gap = 0.06, reverb = true },
	build = { id = LAND, speed = 0.7, vol = 0.9, custom = 0, reverb = true },
	reward = { id = BLIP, speed = 1.12, vol = 0.55, custom = 0, notes = { 1, 1.25, 1.5, 1.88, 2.25 }, gap = 0.08, reverb = true },
	rare = { id = BLIP, speed = 0.75, vol = 0.6, custom = 0, notes = { 1, 1.5, 2, 1.5, 2, 2.5, 3 }, gap = 0.1, reverb = true },
	sell = { id = BLIP, speed = 1.7, vol = 0.4, custom = 0, notes = { 1, 1.33 }, gap = 0.05 },
	teleport = { id = RISE, speed = 0.8, vol = 0.8, custom = 0, reverb = true },
	mine = { id = LAND, speed = 1.5, vol = 0.8, custom = 0 },
	rocket = { id = BOOM, speed = 0.45, vol = 1, custom = 0, reverb = true, dist = 900 },
	event = { id = BLIP, speed = 0.5, vol = 0.7, custom = 0, notes = { 1, 1, 1.5 }, gap = 0.16, reverb = true },
	door = { id = SPLASH, speed = 2.4, vol = 0.12, custom = 0, dist = 60 },
	-- циклы
	machine = { id = WIND, speed = 0.55, vol = 0.16, custom = 0, loop = true, dist = 55 },
	reactor = { id = WIND, speed = 0.3, vol = 0.35, custom = 0, loop = true, dist = 90, reverb = true },
	conveyor = { id = STEPS, speed = 1.6, vol = 0.07, custom = 0, loop = true, dist = 45 },
	wind = { id = WIND, speed = 0.2, vol = 0.05, custom = 0, loop = true },
}
-- Лицензированная музыка APM из каталога Roblox — разрешена во всех играх.
local music = { 1836098504, 9046435309 }
return { sfx = sfx, music = music }
