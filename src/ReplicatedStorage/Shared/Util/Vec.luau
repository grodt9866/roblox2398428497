--!strict
-- Vector3 constructor that works in Roblox and under Lune (tests).
local Vec: any = if script then Vector3 else (require :: any)("@lune/roblox").Vector3
return Vec
