--!strict
-- Remote events. The server creates them; clients wait for them.
-- TuningApplied (Studio only). Salvage (Phase 3a): client→server GrabItem(id, side), ReleaseItem(side, throw),
-- VoteExtract(); server→client RunState(snapshot), Toast(text), MonsterNear(distance).
-- Hunt (Phase 3c): server→client HuntState(snapshot), SonarPing({Vector3}); Lunge both ways (client asks, server
-- confirms to the monster and every client sees the wind-up).
-- Progress (v1): server→client Profile(snapshot); client→server ShopBuy(id), ShopEquip(id), SaveSettings(t), TutorialSeen(), Decoy() (a monkey's fake noise). Every server handler type-checks and rate-limits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local NAMES = { "PickMode", "LeaveMode", "ModeState", "TuningApplied", "GrabItem", "ReleaseItem", "VoteExtract", "RunState", "Toast", "MonsterNear", "HuntState", "SonarPing", "Lunge",
	"Profile", "ShopBuy", "ShopEquip", "SaveSettings", "TutorialSeen", "Decoy", "MonsterAttack",
	"PartyInvite", "PartyRespond", "PartyLeave", "PartyState", "UseAbility", "MonsterGrab" }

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
