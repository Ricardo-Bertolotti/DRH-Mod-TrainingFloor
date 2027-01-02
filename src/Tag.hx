package mods.training_floor;

import actor.ActorNametag;
import facade.DBFacade;

/**
 * The health bar over an enemy, with its health in numbers and the burns and poisons on it. The big ones have the game's own
 * bar; the others get one of the same kind, which the game does not give them.
 */
class Tag {
	var game:DBFacade;

	var foe:Foe;

	/** The one made here, null for an enemy with a bar of its own. */
	var made:ActorNametag;

	public var shows:Bool;

	/** What it says now. */
	var words = "";

	/** The size of the bar was set. */
	var sized = false;

	public function new(game:DBFacade, foe:Foe, shows:Bool) {
		this.game = game;
		this.foe = foe;
		this.shows = shows;
		if (foe.row.HasHealthbar == true || !shows)
			return;
		var root = foe.npc.actorView.root;
		made = new ActorNametag(game, game.assetLoadingComponent, null, Skill.number(foe.row.NametagY, 110));
		// The game's own first text is "Hello World!"
		made.screenName = "";
		root.addChild(made);
	}

	/** The game's own comes with the enemy's picture, which may still load: null until then. */
	function bar():ActorNametag
		return made != null ? made : foe.npc.actorNametag;

	/** The bar without the words. The game fills its own. */
	public function fill():Void {
		if (!shows && bar() != null)
			bar().visible = false;
		if (made == null)
			return;
		if (!sized && made.hpBar != null) {
			var root = foe.npc.actorView.root;
			var size = Skill.number(foe.row.HealthbarScale, 1);
			made.hpBar.scaleX = size / root.scaleX;
			made.hpBar.scaleY = size / root.scaleY;
			sized = true;
		}
		made.setHp(foe.health, foe.full);
	}

	public function write(stacks:String):Void {
		var one = bar();
		if (one == null)
			return;
		var now = Choices.amount(foe.health) + stacks;
		if (now == words)
			return;
		words = now;
		one.screenName = now;
	}

	public function end():Void {
		if (made != null)
			made.destroy();
		made = null;
	}
}
