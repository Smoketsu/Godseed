class_name God
extends Person
## The hatchling. It has the same body, needs and tasks as a person, so it eats from the same stores and walks the same tiles.
## What it adds is a mind that learns: GodMind chooses what it does, GodDoer carries it out, and data/god.json lists the actions.

## How much play it has had; 1 is plenty. Unit: need points. Range: 0 to 1. Changed by: god_play_per_day, playing.
var play: float = 0.7
## How safe it feels; 1 is perfectly safe. Unit: need points. Range: 0 to 1. Changed by: slaps, storms, growling, god_calm_per_day.
var safety: float = 1.0
## Temperament: "gentle" (cruel to gentle), "bold" (timid to bold) and "curious" (withdrawn to curious). Unit: score. Range: -1 to 1 each. Changed by: its caretaker's traits, losing someone.
var temper: Dictionary = {"gentle": 0.0, "bold": 0.0, "curious": 0.0}
## What it has learned, situation -> value (-1 to 1), count (lessons so far) and by (who taught it last: "you" or a name). A situation is four tags joined by "|": action, object, who for, who from. Unit: see each field. Range: one for each situation met. Changed by: GodMind.lesson().
var habits: Dictionary = {}
## Its trust in the player. Unit: share. Range: 0 to 1. Changed by: care, play, neglect, unfair slaps, orders it hates.
var trust: float = 0.5
## Trust gained since the last morning, which is limited so it can't be bought in an afternoon. Unit: share. Range: 0 to GodMind.TRUST_A_DAY. Changed by: care, each morning.
var trust_today: float = 0.0
## What changed its trust since the last morning, reason in words -> amount. Unit: share. Range: any number of reasons. Changed by: GodMind.trusts(), each morning.
var trust_why: Dictionary = {}
## The same for the day before, so its panel can still explain a drop at dawn. Unit: share. Range: any number of reasons. Changed by: each morning.
var trust_before: Dictionary = {}
## Mornings in a row on which the player's hand had not touched it the day before. Unit: days. Range: 0 upward. Changed by: each morning.
var alone: int = 0
## Whether the player's hand has touched, fed or played with it since the last morning. Unit: none. Range: true or false. Changed by: the hand, each morning.
var cared: bool = true
## The last ten lessons the player gave, oldest first: 1 for praise, -1 for scolding. Raising style is their average. Unit: none. Range: up to ten. Changed by: stroking, slapping.
var raised: Array = []
## Things it did lately that can be praised or scolded, newest last. Each has act, key (situation), text, tick, who (person ID or 0) and judged. Unit: see each field. Range: up to GodMind.DEEDS. Changed by: GodMind.did(), lessons.
var deeds: Array = []
## Who looks after it, and who it copies most. Unit: person ID. Range: 0 if nobody is left. Changed by: hatching, the player, a death.
var caretaker: int = 0
## What it is doing now: act, key (situation), who (person ID or 0) and why. Unit: none. Range: see GodMind.think. Changed by: GodMind.
var doing: Dictionary = {}
## Tick before which it doesn't do an action again, action -> tick. Unit: ticks. Range: 0 upward. Changed by: doing it.
var act_at: Dictionary = {}
## The player's order waiting to be obeyed: cell and at (tick it gives in). Unit: see each field. Range: one, or empty. Changed by: pointing, obeying.
var order: Dictionary = {}
## Tick until which the hand holds it still. Unit: ticks. Range: 0 upward. Changed by: holding it back.
var held_until: int = 0
## Tile where a thrown stick lies. Unit: tiles. Range: inside the map, or Vector3i.MAX for none. Changed by: throwing, fetching.
var stick: Vector3i = Vector3i.MAX
## What it did wrong and has not faced yet: text and until (tick it forgets). Unit: see each field. Range: one, or empty. Changed by: doing wrong, owning up, hiding.
var sorry: Dictionary = {}
## Tick until which it looks proud. Unit: ticks. Range: 0 upward. Changed by: praise, helping.
var proud_until: int = 0
## Tick until which it looks guilty. Unit: ticks. Range: 0 upward. Changed by: scolding, doing what it knows is wrong.
var guilty_until: int = 0
## Tick it hatched at. Unit: ticks. Range: 0 upward. Changed by: set once.
var born: int = 0
## The dead it loved, person ID -> tick it stops visiting often. Unit: ticks. Range: people it was fond of. Changed by: their deaths.
var mourns: Dictionary = {}


## Average of the player's last ten lessons, from -1 for strict to 1 for gentle.
func style() -> float:
	return raised.reduce(func(sum: float, x: int) -> float: return sum + x, 0.0) / raised.size() if not raised.is_empty() else 0.0
