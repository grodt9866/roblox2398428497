-- Lune test runner: lune run tests/run [filter]
local fs = require("@lune/fs")
local process = require("@lune/process")

local filter = process.args[1]
local passed, failed = 0, 0
local files = {}
for _, name in fs.readDir("tests") do
	if string.sub(name, -10) == ".spec.luau" then
		table.insert(files, name)
	end
end
table.sort(files)

for _, file in files do
	local okLoad, mod = pcall(require, "./" .. string.sub(file, 1, -6))
	if not okLoad then
		failed += 1
		print("FAIL " .. file .. " (load): " .. tostring(mod))
		continue
	end
	local cases = {}
	(mod :: any)({
		test = function(name: string, fn: () -> ())
			table.insert(cases, { name = name, fn = fn })
		end,
	})
	for _, case in cases do
		if filter == nil or string.find(case.name, filter, 1, true) then
			local ok, err = pcall(case.fn)
			if ok then
				passed += 1
				print("PASS " .. case.name)
			else
				failed += 1
				print("FAIL " .. case.name .. ": " .. tostring(err))
			end
		end
	end
end

print(string.format("%d passed, %d failed", passed, failed))
process.exit(if failed > 0 then 1 else 0)
