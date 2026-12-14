-- Compiles every game script with the real Luau compiler, so syntax errors that
-- Selene's parser accepts (like a line starting with "(") fail here instead of in Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local failed = 0
local count = 0
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			walk(path)
		elseif string.sub(name, -5) == ".luau" then
			count += 1
			local ok, err = pcall(luau.compile, fs.readFile(path))
			if not ok then
				failed += 1
				print("SYNTAX ERROR " .. path .. ": " .. tostring(err))
			end
		end
	end
end
walk("src")
print(`parsed {count} files, {failed} with syntax errors`)
if failed > 0 then
	process.exit(1)
end
