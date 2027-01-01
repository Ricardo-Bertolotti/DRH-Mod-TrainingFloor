package mods.training_floor;

import gameMasterDictionary.GMWeaponItem;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.geom.Matrix;

/** A weapon as it was when it attacked, with its modifiers, and all it did since the log was cleared. A booster or the buster too. */
class Build extends Sum {
	/** Pixels of the small picture's side. */
	static inline final SIDE = 48;

	/** Tells it from the others: the same weapon with another modifier is another one. */
	public var key:String;

	/** Null for a booster or the buster. */
	public var weapon:GMWeaponItem;

	public var power = 0;

	public var level = 0;

	/** Its modifiers, or the booster itself. */
	public var parts:Array<Option> = [];

	/** The small picture, and its modifiers' side by side. */
	public var face:BitmapData;

	public var strip:BitmapData;

	public function new(key:String, name:String, weapon:GMWeaponItem) {
		super(name);
		this.key = key;
		this.weapon = weapon;
		build = this;
	}

	public function draw(art:Art, choices:Choices):Void {
		face = new BitmapData(SIDE, SIDE, true, 0);
		var one = new Sprite();
		var again = function() copy(one, face, SIDE / 2);
		if (weapon != null)
			Card.picture(art, choices, weapon, SIDE - 2, one, again);
		else if (parts.length > 0)
			art.picture(parts[0].swf, parts[0].symbol, SIDE - 2, one, again);
		else {
			one.graphics.beginFill(0xE8841A);
			one.graphics.drawCircle(0, 0, SIDE / 2 - 2);
			one.graphics.endFill();
			one.addChild(Icons.make("buster", 32, 0xFFFFFF));
			again();
		}
		if (weapon == null || parts.length == 0)
			return;
		strip = new BitmapData(SIDE * 3, SIDE, true, 0);
		var row = new Sprite();
		for (i in 0...parts.length)
			art.picture(parts[i].swf, parts[i].symbol, SIDE - 6, Kit.spot(i * SIDE, 0, row), function() copy(row, strip, SIDE / 2));
	}

	function copy(from:Sprite, to:BitmapData, middle:Float):Void {
		// The log was cleared while the picture loaded
		if (to != face && to != strip)
			return;
		to.fillRect(to.rect, 0);
		var place = new Matrix();
		place.translate(middle, SIDE / 2);
		to.draw(from, place, null, null, null, true);
	}

	public function free():Void {
		if (face != null)
			face.dispose();
		if (strip != null)
			strip.dispose();
		face = null;
		strip = null;
	}
}
