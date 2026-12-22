--!strict
local F = {}
local SUF = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }
function F.num(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	if n < 1000 then
		local s = n < 10 and n % 1 > 0.049 and string.format("%.1f", n) or tostring(math.floor(n))
		return (neg and "-" or "") .. s
	end
	local i = math.min(math.floor(math.log10(n) / 3 + 1e-9), #SUF - 1)
	local v = n / 1000 ^ i
	local s = v >= 100 and string.format("%d", math.floor(v)) or v >= 10 and string.format("%.1f", math.floor(v * 10) / 10) or string.format("%.2f", math.floor(v * 100) / 100)
	return (neg and "-" or "") .. s .. SUF[i + 1]
end
function F.cash(n: number): string
	return "$" .. F.num(n)
end
function F.time(s: number): string
	s = math.max(0, math.floor(s))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end
-- Склонение: F.plural(5, "объект", "объекта", "объектов")
function F.plural(n: number, one: string, few: string, many: string): string
	local a, b = n % 10, n % 100
	if a == 1 and b ~= 11 then
		return one
	elseif a >= 2 and a <= 4 and (b < 12 or b > 14) then
		return few
	end
	return many
end
return F
