class_name Difficulty
## EASY, NORMAL or HARD. Picked beside ENTER HOSPITAL, and changed at any time in the settings, under ACCESSIBILITY. In co-op
## the one of the host counts for all.

const LEVELS := {
	"easy": {"speed": 0.88, "sight": 0.75, "away": 1.5, "stays": 0.7, "breath": 1.4, "tough": 0.7, "wounds": 4, "hint": 45.0, "answer": 120.0},
	"normal": {"speed": 1.0, "sight": 1.0, "away": 1.0, "stays": 1.0, "breath": 1.0, "tough": 1.0, "wounds": 3, "hint": 120.0, "answer": 300.0},
	"hard": {"speed": 1.07, "sight": 1.15, "away": 0.7, "stays": 1.25, "breath": 1.0, "tough": 1.5, "wounds": 2, "hint": INF, "answer": INF},
}


static func now() -> String:
	return Network.it.difficulty if Network.in_match() else Settings.value("difficulty")


## speed: how fast they hunt. sight: how far they see. away and stays: how long they are gone and there. breath: how long he
## can run. tough: how much it takes to drive them off, or to kill
## those in Craben. All of these multiply the values of NORMAL. wounds: with so many he falls, in Craben. hint and answer: after so
## many seconds on one step.
static func of(what: String) -> float:
	return LEVELS[now()][what]
