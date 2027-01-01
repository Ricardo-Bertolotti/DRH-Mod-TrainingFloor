package mods.training_floor;

import openfl.display.Sprite;

/** The black card beside the cursor, with what the thing under it is and does. It is written when the cursor comes over something, and only moved after that. */
class Balloon extends Sprite {
	static inline final WIDE = 420;

	static inline final EDGE = 14;

	var kit:Kit;

	/** What the cursor is over, the innermost last: a button on a row is over the row too. */
	var over:Array<Sprite> = [];

	var titles:Array<String> = [];

	var words:Array<Void->String> = [];

	/** The corner it stays inside. */
	var right = 0.0;

	var bottom = 0.0;

	public function new(kit:Kit) {
		super();
		this.kit = kit;
		visible = false;
		mouseEnabled = false;
		mouseChildren = false;
	}

	public function put(into:Sprite, right:Float, bottom:Float):Void {
		this.right = right;
		this.bottom = bottom;
		into.addChild(this);
	}

	public function enter(one:Sprite, title:String, text:Void->String):Void {
		if (parent == null)
			return;
		over.push(one);
		titles.push(title);
		words.push(text);
		write();
	}

	public function leave(one:Sprite):Void {
		var at = over.indexOf(one);
		if (at < 0)
			return;
		over.splice(at, 1);
		titles.splice(at, 1);
		words.splice(at, 1);
		write();
	}

	/** What was under the cursor went away or moved. */
	public function clear():Void {
		over = [];
		titles = [];
		words = [];
		write();
	}

	function write():Void {
		removeChildren();
		graphics.clear();
		visible = over.length > 0;
		if (!visible)
			return;
		var title = titles[titles.length - 1];
		var make = words[words.length - 1];
		var at = 10.0;
		var wide = 0.0;
		if (title != "") {
			var name = kit.label(title, EDGE, at, WIDE - 2 * EDGE, 18, Kit.GOLD, this);
			wide = name.textWidth;
			at += 27;
		}
		var text = kit.lines(make(), EDGE, at, WIDE - 2 * EDGE, 500, 15, 0xEFE6DA, this);
		wide = Math.max(wide, text.textWidth);
		text.height = text.textHeight + 6;
		at += text.textHeight + 12;
		graphics.lineStyle(2, 0xFFCC00);
		graphics.beginFill(0x0C0704, 0.97);
		graphics.drawRoundRect(0, 0, wide + 2 * EDGE + 6, at, 14, 14);
		graphics.endFill();
		follow();
	}

	/** Below the cursor and at its right, or on the other side where the page ends. */
	public function follow():Void {
		if (!visible)
			return;
		var toX = parent.mouseX + 20;
		var toY = parent.mouseY + 24;
		if (toX + width > right)
			toX = parent.mouseX - width - 12;
		if (toY + height > bottom)
			toY = parent.mouseY - height - 12;
		x = Math.max(4, toX);
		y = Math.max(4, toY);
	}
}
