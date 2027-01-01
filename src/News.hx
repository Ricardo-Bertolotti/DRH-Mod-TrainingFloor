package mods.training_floor;

import facade.DBFacade;
import generatedCode.CombatResult;
import openfl.events.DataEvent;

/**
 * The hits in the room, for other mods: there is no server message they could read them from. Each is an event on the
 * game's own event manager, told just before the game shows it. Nothing is put together while nobody listens.
 */
class News {
	/** A hit or a heal: attacker, who is hit, damage (below 0 for a hit), weapon slot, 1 for a booster, attack, its target, then suffer, knockback, critical (1 or 0) and effectiveness (-2 to 2). */
	static inline final HIT = "TRAINING_FLOOR_HIT";

	/** One that a buff burns: who, damage (below 0) and the game's number for the color. */
	static inline final BURN = "TRAINING_FLOOR_BURN";

	public static function hit(game:DBFacade, one:CombatResult):Void
		if (game.eventManager.hasEventListener(HIT))
			tell(game, HIT, [one.attacker, one.attackee, one.damage, one.attack.weaponSlot, one.attack.isConsumableWeapon, one.attack.attackType, one.attack.targetActorDoid, one.suffer, one.knockback, one.criticalHit, one.effectiveness]);

	public static function burn(game:DBFacade, who:Int, damage:Int, color:Int):Void
		if (game.eventManager.hasEventListener(BURN))
			tell(game, BURN, [who, damage, color]);

	static function tell(game:DBFacade, event:String, what:Array<Dynamic>):Void
		game.eventManager.dispatchEvent(new DataEvent(event, false, false, what.join(",")));
}
