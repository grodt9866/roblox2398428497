--!strict
-- Monster and noise tuning (GDD §4.1, §5). Values are a starting point ⚑ for Kai.
return {
	noise = {
		walkLoud = 0.1, -- walking: almost silent (heard within ~6 studs)
		sprintLoud = 0.6, -- sprinting: loud (heard within ~36 studs)
		sprintAbove = 16, -- studs/s of flat speed that counts as sprinting (walk 13, sprint 21)
		moveAbove = 2, -- studs/s: slower than this makes no movement noise
		landMinImpact = 30, -- studs/s falling speed: softer landings are silent
		landFullImpact = 80, -- studs/s falling speed for the loudest landing
		dropBase = 0.2, -- dropped/thrown loot hitting the floor: base loudness...
		dropPerWeight = 0.1, -- ...plus this per loot weight (Scrap 1 → 0.3, Artifact 6 → 0.8)
		depositLoud = 0.7, -- the recycler grinding
	},
	listener = {
		hearRange = 60, -- studs at which a loudness-1 noise is just heard (heard if loudness × range > distance)
		patrolSpeed = 8, -- studs/s
		chaseSpeed = 16, -- studs/s: faster than walking (13), slower than sprinting (21)
		chaseInterest = 0.5, -- a player heard within the nearer half (0.5) of how far that noise carries is chased
		captureRadius = 3.5, -- studs
		searchSeconds = 8, -- how long it searches a quiet spot before patrolling again
		searchRadius = 8, -- studs around the spot it wanders while searching
		chaseMemory = 2.5, -- seconds a chased player can stay quiet before it loses them
		recoverSeconds = 3, -- after a capture it pauses this long
		safeRadius = 14, -- studs around the hub where nobody can be caught (the run's spawn pads are inside it)
		respawnJump = 20, -- studs: a chased player who moves farther than this in one tick (0.2 s) respawned
		arriveRadius = 2, -- studs: close enough to a goal
		nearWarning = 40, -- studs: players this close see the screen-edge warning
	},
}
