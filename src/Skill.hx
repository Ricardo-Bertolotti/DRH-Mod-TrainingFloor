package mods.training_floor;

/** One attack of an enemy, and when it may be used again. */
class Skill {
	/** The game's number for it. */
	public var id:Int;

	public var swing:Swing;

	/** Melee (0), shooting (1) or magic (2). */
	public var side:Int;

	public var nearest:Float;

	public var farthest:Float;

	public var speed:Float;

	/** In seconds: how long it takes, and the wait before the same one again. */
	public var lasts:Float;

	public var rest:Float;

	public var ready = 0.0;

	/** How it carries the enemy: how far, in which direction from its front, when it starts and for how long. */
	public var far:Float;

	public var turn:Float;

	public var leaps:Float;

	public var flight:Float;

	/** Whoever does it is gone after so many seconds, -1 when it stays. */
	public var dies = -1.0;

	/** From a row of the game's table and the steps of its timeline. */
	public function new(row:Dynamic, swing:Swing, steps:Dynamic, tick:Float) {
		id = row.Id;
		this.swing = swing;
		side = row.AttackType == "SHOOTING" ? 1 : row.AttackType == "MAGIC" ? 2 : 0;
		nearest = number(row.MinRange, 0);
		farthest = number(row.Range, 80);
		speed = number(row.AttackSpd, 1);
		lasts = steps.totalFrames / speed * tick;
		rest = number(row.AI_RechargeT, 0);
		far = number(row.MoveAmount, 0);
		turn = number(row.MoveAngle, 0);
		flight = number(row.MoveDuration, 0);
		leaps = -1;
		var frames:Array<Dynamic> = steps.frames;
		for (frame in frames) {
			var actions:Array<Dynamic> = frame.actions;
			for (action in actions) {
				if (action.type == "attackautomove" && leaps < 0 && far > 0 && flight > 0)
					leaps = frame.frame / speed * tick;
				if (action.type == "suicide")
					dies = frame.frame / speed * tick;
			}
		}
	}

	/** Whether the attack can hit by itself. The others call for help or lay traps, which this room leaves out. */
	public static function hits(steps:Dynamic):Bool {
		var frames:Array<Dynamic> = steps.frames;
		for (frame in frames) {
			var actions:Array<Dynamic> = frame.actions;
			for (action in actions)
				if (action.type == "circleCollider" || action.type == "rectangleCollider" || action.type == "projectile")
					return true;
		}
		return false;
	}

	/** The game's file leaves out what is 0. */
	public static function number(value:Dynamic, other:Float):Float
		return value == null || value == 0 ? other : value;
}
