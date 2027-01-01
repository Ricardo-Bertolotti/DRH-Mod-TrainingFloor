package mods.training_floor;

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** A number to raise or lower. A click on a button is one step, and holding it goes on until it is let go. */
class Stepper {
	var choices:Choices;

	var key:String;

	/** Takes the number once the button is let go. */
	var done:Int->Void;

	var value:Int;

	var least:Int;

	var most:Int;

	var number:TextField;

	/** What the number means, or a table for a floor. */
	var note:TextField;

	var table:FloorTable;

	var hold:Hold = new Hold();

	/** The words of the button for the most. */
	var limit:TextField;

	public function new(kit:Kit, choices:Choices, key:String, wide:Float, into:Sprite, done:Int->Void) {
		this.choices = choices;
		this.key = key;
		this.done = done;
		value = choices.get(key);
		var all = choices.options(key);
		least = all[0].id;
		most = choices.most(key);
		var layer = Art.outlined();
		number = kit.art.text("", 0, 96, wide, 96, 0xFFFFFF, true, TextFormatAlign.CENTER);
		layer.addChild(number);
		into.addChild(layer);
		var leap = choices.leap(key);
		var part = (wide - 32 - 3 * 12) / 4;
		var steps = [-leap, -1, 1, leap];
		for (i in 0...steps.length)
			knob(kit, steps[i], 16 + i * (part + 12), part, into);
		var half = (wide - 32 - 12) / 2;
		kit.button("Set min (" + least + ")", null, 16, 366, half, 54, Kit.GRAY, false, into, function() take(least));
		limit = Kit.words(kit.button("Set max (" + most + ")", null, 28 + half, 366, half, 54, Kit.GRAY, false, into, function() take(most)));
		kit.field("Or type a number, then Enter", 16, 436, wide - 32, 3, true, into, function(_) {}, function(typed) {
			if (typed != "")
				take(Std.parseInt(typed));
		});
		if (key == "floor")
			table = new FloorTable(kit, choices, 490, wide, into);
		else
			note = kit.lines("", 20, 494, wide - 40, 190, 17, 0xEFE6DA, into);
		show();
	}

	/** Blue lowers it, green raises it. */
	function knob(kit:Kit, by:Int, x:Float, wide:Float, into:Sprite):Void {
		var one = kit.button(by > 0 ? "+" + by : Std.string(by), null, x, 276, wide, 74, by > 0 ? Kit.GREEN : Kit.BLUE, false, into, function() {});
		hold.on(one, function() step(by), function() done(value));
	}

	/** It was changed somewhere else. */
	public function renew():Void {
		most = choices.most(key);
		value = choices.get(key);
		limit.text = "Set max (" + most + ")";
		show();
	}

	function step(by:Int):Void {
		value = within(value + by);
		show();
	}

	function within(to:Int):Int
		return to < least ? least : to > most ? most : to;

	function show():Void {
		number.text = Std.string(value);
		if (table != null)
			table.show(value);
		else
			note.text = choices.says(key, value);
	}

	function take(to:Int):Void {
		value = within(to);
		show();
		done(value);
	}

	/** Nothing holds it any more. */
	public function stop():Void
		hold.stop();
}
