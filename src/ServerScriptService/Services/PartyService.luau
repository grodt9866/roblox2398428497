--!strict
-- Parties on the server (Core/Party). Clients ask with PartyInvite(userId), PartyRespond(fromUserId, accept) and
-- PartyLeave(); everyone gets PartyState(snapshot) after a change. Inviting friends who aren't in this server is
-- Roblox's own game-invite window (client side, PartyHud).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Party = require(Shared.Core.Party)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)

local PartyService = {}

local state = Party.new()
local limit = TokenBucket.new(2)

local function toast(p: Player, text: string)
	Remotes.get("Toast"):FireClient(p, text)
end

local function nameOf(uid: number): string
	local p = Players:GetPlayerByUserId(uid)
	return if p then p.DisplayName else "?"
end

local function push()
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		local members = {}
		for _, uid in Party.members(state, p.UserId) do
			table.insert(members, { id = uid, name = nameOf(uid) })
		end
		local invites = {}
		for _, uid in Party.invitesFor(state, p.UserId, now) do
			table.insert(invites, { id = uid, name = nameOf(uid) })
		end
		Remotes.get("PartyState"):FireClient(p, {
			leader = Party.leader(state, p.UserId) or p.UserId,
			members = members,
			invites = invites,
		})
	end
end

-- The other players who follow `p`'s mode pick (only when p leads a party).
function PartyService.followers(p: Player): { Player }
	local out = {}
	if Party.leader(state, p.UserId) ~= p.UserId then
		return out
	end
	for _, uid in Party.members(state, p.UserId) do
		local m = Players:GetPlayerByUserId(uid)
		if m and m ~= p then
			table.insert(out, m)
		end
	end
	return out
end

local function allowed(p: Player): boolean
	return TokenBucket.take(limit, p, os.clock())
end

function PartyService.init()
	Remotes.get("PartyInvite").OnServerEvent:Connect(function(p: Player, uid: any)
		if typeof(uid) ~= "number" or not allowed(p) then
			return
		end
		local target = Players:GetPlayerByUserId(uid)
		if not target then
			return
		end
		local ok, why = Party.invite(state, p.UserId, target.UserId, os.clock())
		if ok then
			toast(p, "Invite sent to " .. target.DisplayName)
			toast(target, p.DisplayName .. " invited you to their party!")
			push()
		else
			toast(p, why or "Can't invite")
		end
	end)
	Remotes.get("PartyRespond").OnServerEvent:Connect(function(p: Player, from: any, accept: any)
		if typeof(from) ~= "number" or typeof(accept) ~= "boolean" or not allowed(p) then
			return
		end
		local ok, why = Party.respond(state, p.UserId, from, accept, os.clock())
		if not ok then
			toast(p, why or "Can't join")
		elseif accept then
			for _, uid in Party.members(state, p.UserId) do
				local m = Players:GetPlayerByUserId(uid)
				if m then
					toast(m, p.DisplayName .. " joined the party")
				end
			end
		end
		push()
	end)
	Remotes.get("PartyLeave").OnServerEvent:Connect(function(p: Player)
		if not allowed(p) then
			return
		end
		local was = Party.members(state, p.UserId)
		Party.leave(state, p.UserId)
		for _, uid in was do
			local m = Players:GetPlayerByUserId(uid)
			if m and m ~= p then
				toast(m, p.DisplayName .. " left the party")
			end
		end
		push()
	end)
	Players.PlayerAdded:Connect(push)
	Players.PlayerRemoving:Connect(function(p)
		Party.forget(state, p.UserId)
		TokenBucket.forget(limit, p)
		task.defer(push)
	end)
	-- invites run out after 30 s: refresh now and then so they disappear from screens
	task.spawn(function()
		while true do
			task.wait(5)
			push()
		end
	end)
end

return PartyService
