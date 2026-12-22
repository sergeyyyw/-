--!strict
-- Геометрия участка: где идут ленты и как по ним движется товар. Общая для сервера (коллайдеры) и клиента (визуал).
local Items = require(script.Parent.Config).Items
local V = Vector3.new
local L = {}

export type Seg = { a: Vector3, b: Vector3 }
-- Отрезки ленты, которые появляются вместе с покупкой конвейера линии
function L.segments(line: string): { Seg }
	local c = Items.lineById[line]
	return {
		{ a = V(Items.BELT_FROM, 0, c.z), b = V(Items.PROC_X - 6, 0, c.z) },
		{ a = V(Items.PROC_X + 6, 0, c.z), b = V(Items.TRUNK_X - 2.7, 0, c.z) },
		{ a = V(Items.TRUNK_X, 0, c.z + 2.7), b = V(Items.TRUNK_X, 0, line == "iron" and c.joinZ or c.joinZ - 2.7) },
	}
end
-- Полный путь товара от добытчика до склада
function L.path(line: string): ({ Vector3 }, number, number)
	local c = Items.lineById[line]
	local y = Items.BELT_Y
	local pts = { V(Items.BELT_FROM - 1, y, c.z), V(Items.TRUNK_X, y, c.z), V(Items.TRUNK_X, y, 49) }
	local len = (pts[2] - pts[1]).Magnitude + (pts[3] - pts[2]).Magnitude
	return pts, len, Items.PROC_X - (Items.BELT_FROM - 1)
end
function L.at(pts: { Vector3 }, d: number): (Vector3, Vector3)
	for i = 1, #pts - 1 do
		local seg = pts[i + 1] - pts[i]
		local m = seg.Magnitude
		if d <= m or i == #pts - 1 then
			return pts[i] + seg.Unit * math.min(d, m), seg.Unit
		end
		d -= m
	end
	return pts[#pts], V(0, 0, 1)
end
function L.itemCFrame(plot: CFrame, it: any): CFrame
	return plot * CFrame.new(it.pos) * CFrame.Angles(0, math.rad(it.ry), 0)
end
return L
