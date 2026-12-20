extends SceneTree

const Actor := preload("res://skeleton_visual.gd")
const Royal := preload("res://royal_effects.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	var actor := Actor.new()
	root.add_child(actor)
	await process_frame
	Royal.sync(actor, {"story_step": 21})
	check(not actor.has_meta("royal_effects"), "Normal skeleton keeps its original suit.")
	actor.configure(true)
	Royal.sync(actor, {"story_step": 22, "motion": "idle"})
	var guardian: Royal = actor.get_meta("royal_effects")
	check(not actor.blade.visible and guardian.chain.instance_count > 5, "Guardian wields a chain instead of a blade.")
	var loose := guardian.prop.position
	Royal.sync(actor, {"story_step": 22, "motion": "windup"})
	guardian._process(0.3)
	check(guardian == actor.get_meta("royal_effects") and guardian.tension == 1.0, "Windup reuses the same chain.")
	check(guardian.prop.position.distance_to(loose) > 0.4, "Windup pulls the hook to one side.")
	Royal.sync(actor, {"story_step": 22, "motion": "windup", "stagger_ticks": 1})
	guardian._process(0.3)
	check(guardian.tension == 0.0, "Interrupt releases the chain.")
	actor.configure(false)
	Royal.sync(actor, {"story_step": 62, "role": "Chorąży"})
	var bearer: Royal = actor.get_meta("royal_effects")
	check(bearer.has_node("Standard") and actor.blade.visible and not actor.shield.visible, "The banner replaces the shield.")
	Royal.sync(actor, {"story_step": 62, "role": "Sługa korony"})
	check(actor.shield.visible and not bearer.is_inside_tree(), "Reused slot can lose the banner.")
	Royal.sync(actor, {"story_step": 71})
	var guard: Royal = actor.get_meta("royal_effects")
	var low := guard.prop.position
	Royal.sync(actor, {"story_step": 71, "guarding": true})
	guard._process(0.3)
	check(guard.prop.position.y > low.y and guard.prop.position.x < low.x, "Shield covers the front during a block.")
	actor.configure(true)
	Royal.sync(actor, {"story_step": 72})
	var king: Royal = actor.get_meta("royal_effects")
	var dim := king.fire.light_energy
	Royal.sync(actor, {"story_step": 72, "channel": true})
	king._process(0.1)
	check(king.fire.light_energy > dim * 3 and not actor.helmet.visible, "Crown crystal lights up during the summon.")
	Royal.sync(actor, {"story_step": 72})
	king._process(0.1)
	check(king.fire.light_energy < dim * 2, "Crystal dims after interrupt.")
	actor.set_motion(&"death")
	king._process(0.1)
	check(not king.prop.visible, "The crown leaves the dying king.")
	actor.configure(false)
	Royal.sync(actor, {"story_step": 72, "raised": true})
	check(actor.helmet.visible and not king.is_inside_tree(), "Raised skeleton never inherits the crown.")
	actor.queue_free()
	await process_frame
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Łańcuch, chorąży, królewska tarcza i korona")
	quit(0 if failures.is_empty() else 1)
