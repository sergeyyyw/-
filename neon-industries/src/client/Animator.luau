--!strict
-- Единый цикл анимации всех моделей: обновляет только видимые вблизи, дальние — реже.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Rig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Rig)
local Client = require(script.Parent.Client)
local A = {}
A.extra = {} :: { (number, { BasePart }, { CFrame }, Vector3) -> () } -- товары, роботы, транспорт
local frame = 0

function A.start()
	RunService.RenderStepped:Connect(function(dt)
		frame += 1
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
		local P: { BasePart }, C: { CFrame } = {}, {}
		local low = Client.quality == "low"
		local near, far = low and 60 or 130, low and 140 or 340
		for h in Rig.live do
			h.stamp += dt
			local d = h.cf.Position - eye
			local m = d.Magnitude
			local size = h.scale.X * 20
			if (h.moving and m < 2000) or (m < far + size * 4 and (m < 40 + size or d:Dot(look) > -size)) then
				local every = m < near + size and 1 or m < near * 2 + size and 2 or 4
				if h.moving or (frame + h.cf.X // 1) % every == 0 then
					local s = h.stamp
					h.stamp = 0
					h.speed += (h.target - h.speed) * math.min(1, s * 3)
					h.phase += s * h.speed
					h.open += (h.wantOpen - h.open) * math.min(1, s * 6)
					Rig.pose(h, P, C, h.moving)
				end
			end
		end
		for _, f in A.extra do
			f(dt, P, C, eye)
		end
		if #P > 0 then
			Workspace:BulkMoveTo(P, C, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end
return A
