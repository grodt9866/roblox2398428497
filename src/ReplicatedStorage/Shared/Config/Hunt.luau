--!strict
-- Hunt round tuning (GDD §4.2). Kai, 2026-12-12: the main game. One player is the monster and has 2 minutes to
-- catch every other monkey. Values are a starting point ⚑ for Kai.
return {
	minPlayers = 2, -- real players (Kai, 2026-12-14); bots never count
	lobbySize = 8, -- bots fill a round up to this many monkeys + the monster
	intermission = 10, -- s before a round starts, once enough players are in
	headStart = 15, -- s the monkeys get while the monster waits in its cage
	huntSeconds = 120, -- the 2-minute timer (Kai)
	results = 8, -- s the winner banner shows
	catchRadius = 4.5, -- studs from the monster's body to a monkey's body (generous: lag fairness)
	graceAfterRelease = 1.0, -- s after the cage opens before catches count
	sonarEvery = 20, -- s between sonar pulses
	sonarWindow = 3, -- s: only monkeys that moved or made noise this recently show up
	sonarMoveSpeed = 2, -- studs/s: slower than this counts as frozen
	sonarJitter = 6, -- studs: pings are rough, not exact
	sonarShow = 2.5, -- s a ping stays visible to the monster
	lungeWindup = 0.5, -- s the monster crouches before a lunge (everyone can see it coming)
	lungeSpeed = 38, -- studs/s forward pounce (under the movement guard's 45 cap with the hop)
	lungeUp = 16, -- studs/s upward hop so the pounce carries
	lungeCooldown = 6, -- s
	decoyCooldown = 25, -- s between a monkey's decoy throws
	decoyDistance = 14, -- studs in front of you where the fake noise lands
	monster = { -- monster movement: faster on the ground, worse at climbing
		assistRunSpeed = 23,
		walkSpeed = 15,
		maxWallJumps = 1,
		mantleHeight = 2,
	},
}
