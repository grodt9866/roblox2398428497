--!strict
-- Parties (Kai, 2026-12-14: "add party, friends and invite system"). Pure: the server keeps one State.
-- Invite someone in your server; if they accept, you're a party (up to MAX). The leader picks the mode for everyone.
-- Leaving hands the lead to the next member; a party of one is closed.
export type PartyT = { id: number, leader: number, members: { number } }
export type State = {
	partyOf: { [number]: number },
	parties: { [number]: PartyT },
	invites: { [number]: { [number]: number } }, -- invites[to][from] = expires at
	nextId: number,
}

local Party = {}
Party.MAX = 4
Party.INVITE_SECONDS = 30

function Party.new(): State
	return { partyOf = {}, parties = {}, invites = {}, nextId = 1 }
end

local function partyFor(s: State, uid: number): PartyT?
	local id = s.partyOf[uid]
	return if id then s.parties[id] else nil
end

-- Everyone in uid's party (just uid if not in one).
function Party.members(s: State, uid: number): { number }
	local p = partyFor(s, uid)
	return if p then table.clone(p.members) else { uid }
end

function Party.leader(s: State, uid: number): number?
	local p = partyFor(s, uid)
	return p and p.leader
end

function Party.invite(s: State, from: number, to: number, now: number): (boolean, string?)
	if from == to then
		return false, "You can't invite yourself"
	end
	local p = partyFor(s, from)
	if p and table.find(p.members, to) then
		return false, "Already in your party"
	elseif p and #p.members >= Party.MAX then
		return false, "Your party is full"
	end
	local list = s.invites[to] or {}
	list[from] = now + Party.INVITE_SECONDS
	s.invites[to] = list
	return true, nil
end

function Party.leave(s: State, uid: number)
	local p = partyFor(s, uid)
	s.partyOf[uid] = nil
	if not p then
		return
	end
	local i = table.find(p.members, uid)
	if i then
		table.remove(p.members, i)
	end
	if #p.members <= 1 then
		for _, m in p.members do
			s.partyOf[m] = nil
		end
		s.parties[p.id] = nil
	elseif p.leader == uid then
		p.leader = p.members[1]
	end
end

-- `to` answers an invite from `from`.
function Party.respond(s: State, to: number, from: number, accept: boolean, now: number): (boolean, string?)
	local list = s.invites[to]
	local expires = list and list[from]
	if not list or not expires or now > expires then
		return false, "That invite ran out"
	end
	list[from] = nil
	if not accept then
		return true, nil
	end
	local p = partyFor(s, from)
	if p and #p.members >= Party.MAX then
		return false, "That party is full"
	end
	if s.partyOf[to] and s.partyOf[to] == (p and p.id) then
		return true, nil
	end
	Party.leave(s, to)
	if not p then
		local np: PartyT = { id = s.nextId, leader = from, members = { from } }
		s.nextId += 1
		s.parties[np.id] = np
		s.partyOf[from] = np.id
		p = np
	end
	local party = p :: PartyT
	table.insert(party.members, to)
	s.partyOf[to] = party.id
	return true, nil
end

-- Unexpired invites waiting for `to`, by who sent them.
function Party.invitesFor(s: State, to: number, now: number): { number }
	local out = {}
	for from, expires in s.invites[to] or {} do
		if now <= expires then
			table.insert(out, from)
		end
	end
	table.sort(out)
	return out
end

-- A player left the server: out of their party and every invite.
function Party.forget(s: State, uid: number)
	Party.leave(s, uid)
	s.invites[uid] = nil
	for _, list in s.invites do
		list[uid] = nil
	end
end

return Party
