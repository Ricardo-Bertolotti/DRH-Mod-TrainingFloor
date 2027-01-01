package mods.training_floor;

import openfl.display.DisplayObject;
import openfl.display.GradientType;
import openfl.display.Graphics;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.Matrix;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** The parts the screens are made of: frames, headings, buttons, switches and pictures. */
class Kit {
	public static inline final GOLD = 0xFFCC00;

	public static inline final WHITE = 0xFFFFFF;

	public static inline final DIM = 0xB8A48C;

	public static inline final GREEN = 0;

	public static inline final BLUE = 1;

	public static inline final RED = 2;

	public static inline final GRAY = 3;

	public var art:Art;

	/** The words about what is under the cursor, beside it. */
	public var balloon:Balloon;

	/** Shows a few words at the bottom of the page. */
	public var tell:String->Void;

	public function new(art:Art) {
		this.art = art;
		tell = function(_) {};
		balloon = new Balloon(this);
	}

	/** A gold line around a group. */
	public static function frame(g:Graphics, x:Float, y:Float, width:Float, height:Float):Void {
		g.lineStyle(3, 0xFFCC00, 0.9);
		g.beginFill(0x000000, 0.2);
		g.drawRoundRect(x, y, width, height, 18, 18);
		g.endFill();
	}

	public function heading(value:String, x:Float, y:Float, width:Float, size:Int, into:Sprite):TextField {
		var layer = Art.outlined();
		var one = art.text(value.toUpperCase(), x, y, width, size, 0xFFCC00, true, TextFormatAlign.LEFT);
		Art.fit(one);
		layer.addChild(one);
		into.addChild(layer);
		return one;
	}

	public function label(value:String, x:Float, y:Float, width:Float, size:Int, color:Int, into:Sprite):TextField {
		var one = art.text(value, x, y, width, size, color, false, TextFormatAlign.LEFT);
		Art.fit(one);
		into.addChild(one);
		return one;
	}

	/** Words over as many lines as they need, down to `height`. */
	public function lines(value:String, x:Float, y:Float, width:Float, height:Float, size:Int, color:Int, into:Sprite):TextField {
		var one = art.text(value, x, y, width, size, color, false, TextFormatAlign.LEFT);
		one.multiline = true;
		one.wordWrap = true;
		one.height = height;
		into.addChild(one);
		return one;
	}

	public static function icon(name:String, x:Float, y:Float, size:Float, color:Int, into:Sprite):Shape {
		var one = Icons.make(name, size, color);
		one.x = x;
		one.y = y;
		into.addChild(one);
		return one;
	}

	/** A place for pictures, which stand around its middle. */
	public static function spot(x:Float, y:Float, into:Sprite):Sprite {
		var one = new Sprite();
		one.x = x;
		one.y = y;
		one.mouseEnabled = false;
		one.mouseChildren = false;
		into.addChild(one);
		return one;
	}

	/** An option's own picture, or an icon for the ones without. */
	public function face(option:Option, other:String, size:Float, x:Float, y:Float, into:Sprite):Void {
		if (option != null && option.symbol != null)
			art.picture(option.swf, option.symbol, size, spot(x, y, into));
		else if (other != null)
			icon(other, x, y, size * 0.6, 0xB8A48C, into);
	}

	/** What the balloon says over a part. */
	public function about(one:Sprite, title:String, words:String):Void
		if (words != "")
			tells(one, title, function() return words);

	/** The same, with words that are only made when they are needed. */
	public function tells(one:Sprite, title:String, words:Void->String):Void {
		one.addEventListener(MouseEvent.ROLL_OVER, function(_) balloon.enter(one, title, words));
		one.addEventListener(MouseEvent.ROLL_OUT, function(_) balloon.leave(one));
	}

	/** A box to type in, with a hint while it is empty. */
	public function field(hint:String, x:Float, y:Float, width:Float, letters:Int, digits:Bool, into:Sprite, changed:String->Void, entered:String->Void):TextField {
		var g = into.graphics;
		g.lineStyle(2, 0xB8A48C);
		g.beginFill(0x24160C);
		g.drawRoundRect(x, y, width, 38, 10, 10);
		g.endFill();
		var one = art.input(x + 12, y + 7, width - 24, 17, letters);
		if (digits)
			one.restrict = "0-9";
		var ghost = label(hint, x + 12, y + 7, width - 24, 17, 0x8A7A66, into);
		one.addEventListener(Event.CHANGE, function(_) {
			ghost.visible = one.text == "";
			changed(one.text);
		});
		one.addEventListener(KeyboardEvent.KEY_DOWN, function(e:KeyboardEvent) {
			var code:Int = e.keyCode;
			if (code == 13)
				entered(one.text);
		});
		into.addChild(one);
		return one;
	}

	/** The line around a modifier: green when the game gives it to that weapon, red when it does not. */
	public static function suits(yes:Bool):Int
		return yes ? 0x46D23A : 0xE23B2E;

	/** Top, bottom and border of a button. */
	static function colors(style:Int):Array<Int> {
		if (style == 1)
			return [0x2C8BDC, 0x0C4596, 0x8EC2F0];
		if (style == 2)
			return [0xD23E2E, 0x860C0E, 0xEE9A8C];
		if (style == 3)
			return [0x807A70, 0x46413A, 0xB8B0A4];
		return [0x3CB02C, 0x0D6212, 0x98DA84];
	}

	/** A drawn button, lighter under the mouse. Without words the icon stands in its middle. */
	public function button(words:String, picture:String, x:Float, y:Float, width:Float, height:Float, style:Int, chosen:Bool, into:Sprite, press:Void->Void):Sprite {
		var one = new Sprite();
		one.x = x;
		one.y = y;
		var tones = colors(style);
		var g = one.graphics;
		g.beginFill(0x000000, 0.35);
		g.drawRoundRect(1, 4, width, height, 14, 14);
		g.endFill();
		var down = new Matrix();
		down.createGradientBox(width, height, Math.PI / 2);
		g.lineStyle(chosen ? 4 : 2, chosen ? 0xFFFFFF : tones[2]);
		g.beginGradientFill(GradientType.LINEAR, [tones[0], tones[1]], [1, 1], [0, 255], down);
		g.drawRoundRect(0, 0, width, height, 14, 14);
		g.endFill();
		g.lineStyle(0, 0, 0);
		g.beginFill(0xFFFFFF, 0.14);
		g.drawRoundRect(4, 3, width - 8, height * 0.42, 10, 10);
		g.endFill();
		var tall = height * 0.52;
		if (words == "") {
			if (picture != null)
				icon(picture, width / 2, height / 2, tall, 0xFFFFFF, one);
		} else {
			// The picture and the words stand in the middle together
			var from = picture == null ? 0.0 : tall + 7;
			var field = art.text(words, 6, 0, width - from - 12, Std.int(Math.min(21, height * 0.45)), 0xFFFFFF, false,
				picture == null ? TextFormatAlign.CENTER : TextFormatAlign.LEFT);
			Art.fit(field);
			field.y = level(field, height);
			if (picture != null) {
				field.x = (width - from - field.textWidth) / 2 + from - 2;
				icon(picture, field.x + 2 - from + tall / 2, height / 2, tall, 0xFFFFFF, one);
			}
			one.addChild(field);
		}
		pressed(one, press);
		into.addChild(one);
		return one;
	}

	/** Where a line of words stands in the middle of a part so tall. */
	public static function level(one:TextField, height:Float):Float
		return (height - one.textHeight) / 2 - 2;

	/** What is written on a button. */
	public static function words(button:Sprite):TextField
		return cast button.getChildAt(button.numChildren - 1);

	/** Makes something a button, lighter under the mouse. */
	public function pressed(one:Sprite, press:Void->Void):Void {
		one.buttonMode = true;
		one.mouseChildren = false;
		one.tabEnabled = false;
		var bright = [new ColorMatrixFilter([1, 0, 0, 0, 32, 0, 1, 0, 0, 32, 0, 0, 1, 0, 32, 0, 0, 0, 1, 0])];
		one.addEventListener(MouseEvent.ROLL_OVER, function(_) one.filters = bright);
		one.addEventListener(MouseEvent.ROLL_OUT, function(_) one.filters = []);
		one.addEventListener(MouseEvent.CLICK, function(_) {
			if (one.stage != null)
				one.stage.focus = null;
			press();
		});
	}

	/** On is green, or the color of `own` (its top, bottom and line), with a check. Off is brown with an empty box. A small one has smaller words, in its middle together with the box and the icon. */
	public function toggle(words:String, picture:String, x:Float, y:Float, width:Float, height:Float, on:Bool, into:Sprite, press:Void->Void, ?own:Array<Int>):Sprite {
		var one = new Sprite();
		var tones = own == null ? [0x3CC82C, 0x0E7A16, 0xD8FFC8] : own;
		one.x = x;
		one.y = y;
		var g = one.graphics;
		var down = new Matrix();
		down.createGradientBox(width, height, Math.PI / 2);
		g.lineStyle(2, on ? tones[2] : 0x8A6A4A);
		g.beginGradientFill(GradientType.LINEAR, on ? [tones[0], tones[1]] : [0x4A3220, 0x2A1A0C], [1, 1], [0, 255], down);
		g.drawRoundRect(0, 0, width, height, 14, 14);
		g.endFill();
		var small = width < 170;
		var field = label(words, 78, 0, width - (small ? 62 : 86), small ? 14 : 18, 0xFFFFFF, one);
		field.y = level(field, height);
		var left = small ? (width - 54 - field.textWidth) / 2 : 12.0;
		if (small)
			field.x = left + 52;
		var top = height / 2 - 12;
		g.lineStyle(2, on ? 0xFFFFFF : 0x8A6A4A);
		g.beginFill(on ? tones[1] : 0x1A0E06);
		g.drawRoundRect(left, top, 24, 24, 6, 6);
		g.endFill();
		if (on) {
			g.lineStyle(4, 0xFFFFFF);
			g.moveTo(left + 5, top + 12);
			g.lineTo(left + 10, top + 18);
			g.lineTo(left + 19, top + 6);
		}
		icon(picture, small ? left + 39 : 58, height / 2, small ? 20 : 24, on ? 0xFFFFFF : own == null ? 0xB8A48C : own[0], one);
		pressed(one, press);
		into.addChild(one);
		return one;
	}

	/** The keyboard goes back to the game before a part that has it goes away: without that, no key would reach the game. */
	public static function release(one:Sprite):Void {
		var stage = one.stage;
		var has:DisplayObject = stage == null ? null : stage.focus;
		if (has != null && one.contains(has))
			stage.focus = null;
	}
}
