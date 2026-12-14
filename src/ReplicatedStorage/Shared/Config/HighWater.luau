--!strict
-- High Water tuning (GDD §4.3). Heights in studs above the map floor.
return {
	rounds = 7,
	introSeconds = 8, -- look around before the water comes
	roundSeconds = 24, -- the tide rises during the first half of each round
	breakSeconds = 5,
	resultsSeconds = 8,
	tideStart = 1.5, -- water level for round 1
	tidePerRound = 2.6, -- +1 level each round: round 7 is at 17.1
	riseShare = 0.5, -- share of the round the water spends rising to its new level
	drownerFirst = 1.5, -- seconds in the water before the Drowner gets you (round 1)
	drownerLast = 0.9, -- ... and in round 7
	driftFromRound = 3, -- pallets start drifting
	swingFromRound = 4, -- crane hooks start swinging
	sinkSpeed = 1.6, -- studs/s a floating crate sinks while someone stands on it
	riseBack = 1.0, -- studs/s it floats back up when empty
	maxSink = 4,
}
