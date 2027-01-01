class_name AdLimits
## Every number that decides how often ads come. Times are in seconds.

# Interstitials
const FIRST_DAY := 24 * 3600.0  # until then only when a finished island is left
const GAP := 5 * 60.0
const GAP_ROUNDS := 3
const GAP_GROWS := 60.0  # after each one shown in the session
const GAP_ROUNDS_GROW := 1
const PER_SESSION := 4
const PER_DAY := 10
const AFTER_REWARDED := 10 * 60.0
const NEW_SESSION := 30 * 60.0  # away from the game for so long starts a new session

# Rewarded ads
const REWARDED_PER_DAY := 12
const PER_KEY := {"hint_piece": 2, "find_hidden": 1}  # per pane, per island

# Loading
const WAITS: Array[float] = [30.0, 60.0, 120.0, 240.0, 480.0, 600.0]
const TRIES := 6  # per ad unit until the next launch, while no ad has loaded at all
const LIFE := 55 * 60.0  # Google drops an ad after an hour

# When the SDK stays silent
const NEVER_SHOWN := 8.0  # the ad did not come up
const NEVER_CLOSED := 2.0  # the game is back in front, but nobody said that the ad has gone
const NEVER_GONE := 120.0  # the ad came up in front of a game that kept running
const LATE_REWARD := 0.5  # a reward may arrive just after the ad has closed
