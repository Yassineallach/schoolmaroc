class_name AdLimits
extends RefCounted
## Every limit on ads, in one place. Times are in seconds.
## A round is one solved puzzle, a run is one world with its main puzzles solved, and a session
## lasts from opening the app until it closes.

const MINUTE := 60.0
const HOUR := 3600.0

# ---- ads between puzzles --------------------------------------------------------

const FREE_RUNS := 1  # none until this many runs are finished
const NEWCOMER := 24 * HOUR  # for this long, only when leaving a finished run
const FIRST_GAP := 5 * MINUTE  # since the last one, or since the session began
const FIRST_ROUNDS := 3
const MORE_GAP := 1 * MINUTE  # added for each one shown in this session
const MORE_ROUNDS := 1
const PER_SESSION := 4
const PER_DAY := 10
const AFTER_REWARDED := 10 * MINUTE

# ---- ads the player asks for ----------------------------------------------------

const REWARDED_PER_DAY := 12
## How often each reward can be earned in a day. The whole solution is earned once for each
## visit to a puzzle and has no limit of its own for the day.
const REWARDS_PER_DAY := {"quiet_hour": 2}
const QUIET := 1 * HOUR

# ---- loading --------------------------------------------------------------------

## How long to wait after each failed load in a row. The last one repeats.
const WAITS: Array[float] = [30.0, 1 * MINUTE, 2 * MINUTE, 4 * MINUTE, 8 * MINUTE, 10 * MINUTE]
const TRIES := 6  # for each ad unit, when nothing at all has loaded since the start
const EXPIRES := 1 * HOUR

# ---- never getting stuck --------------------------------------------------------

const SHOW_PATIENCE := 10.0  # an ad that has not opened by then is given up
const CLOSE_PATIENCE := 3.0  # the game is in front again, but nobody said that the ad closed
