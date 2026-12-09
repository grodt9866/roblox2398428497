--!strict
-- Remote events. The server creates them; clients wait for them.
-- Phase 2 has one: TuningApplied (Studio only), validated on the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local NAMES = { "TuningApplied" }

function Remotes.get(name: string): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if RunService:IsServer() then
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Remotes"
			folder.Parent = ReplicatedStorage
		end
		local ev = (folder :: Instance):FindFirstChild(name)
		if not ev then
			ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = folder
		end
		return ev :: RemoteEvent
	end
	folder = ReplicatedStorage:WaitForChild("Remotes")
	return (folder :: Instance):WaitForChild(name) :: RemoteEvent
end

function Remotes.createAll()
	for _, n in NAMES do
		Remotes.get(n)
	end
end

return Remotes
