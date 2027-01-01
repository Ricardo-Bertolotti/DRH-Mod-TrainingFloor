package mods.training_floor;

import openfl.display.GradientType;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;

/** Something to click: brown or a color of its own, lighter under the mouse, with a gold line when it is the chosen one. */
class Tile extends Sprite {
	public static inline final BROWN = 0;

	/** As the game's bar of experience. */
	public static inline final BLUE = 1;

	public static inline final GRAY = 2;

	/** Something that is on. */
	public static inline final GREEN = 3;

	public static inline final RED = 4;

	public static inline final PURPLE = 5;

	public static inline final ORANGE = 6;

	public static inline final TEAL = 7;

	/** Of each color: its line, its top and its bottom, and both again under the mouse. */
	static final TONES = [
		[0x6A4C32, 0x432C1B, 0x2A1A0E, 0x5E422C, 0x3A2616],
		[0x5FB8EE, 0x1D78B4, 0x0F4878, 0x2C92D4, 0x145A94],
		[0x9C9890, 0x6E6A66, 0x44403C, 0x86827E, 0x545048],
		[0x46D23A, 0x2C6E24, 0x143C10, 0x3A8A30, 0x1C5218],
		[0xF08A7A, 0xA83028, 0x641212, 0xC8403A, 0x7C1A18],
		[0xC79AF0, 0x7440AC, 0x42206A, 0x8C52C8, 0x522A82],
		[0xFFC27A, 0xB8681C, 0x6E380A, 0xD67E2A, 0x86480E],
		[0x7FE0D0, 0x1C8274, 0x0C4840, 0x269C8C, 0x105A50]
	];

	public var wide:Float;

	public var high:Float;

	public var lit:Bool;

	var over = false;

	var tone = 0;

	/** The color of its line when it has one of its own, -1 for none. */
	var edge = -1;

	public function new(x:Float, y:Float, wide:Float, high:Float, lit:Bool, press:Void->Void) {
		super();
		this.x = x;
		this.y = y;
		this.wide = wide;
		this.high = high;
		this.lit = lit;
		buttonMode = true;
		mouseChildren = false;
		tabEnabled = false;
		paint();
		addEventListener(MouseEvent.ROLL_OVER, function(_) hover(true));
		addEventListener(MouseEvent.ROLL_OUT, function(_) hover(false));
		addEventListener(MouseEvent.CLICK, function(_) {
			// It may go away with the click: with the keyboard still on it, no key would reach the game
			if (stage != null)
				stage.focus = null;
			press();
		});
	}

	public function light(on:Bool):Void {
		if (on == lit)
			return;
		lit = on;
		paint();
	}

	public function look(tone:Int):Void {
		this.tone = tone;
		paint();
	}

	public function ring(color:Int):Void {
		if (color == edge)
			return;
		edge = color;
		paint();
	}

	function hover(on:Bool):Void {
		over = on;
		paint();
	}

	function paint():Void {
		var g = graphics;
		g.clear();
		var down = new Matrix();
		down.createGradientBox(wide, high, Math.PI / 2);
		var own = edge >= 0 && !(lit && tone > 0);
		g.lineStyle(own || lit && tone > 0 ? 3 : 2, own ? edge : lit ? 0xFFCC00 : over ? 0xE0D4C0 : TONES[tone][0]);
		var fill = lit && tone == BROWN ? [0x7A5A12, 0x4A3208] : TONES[tone].slice(over || lit ? 3 : 1, over || lit ? 5 : 3);
		g.beginGradientFill(GradientType.LINEAR, fill, [1, 1], [0, 255], down);
		g.drawRoundRect(1, 1, wide - 2, high - 2, 12, 12);
		g.endFill();
	}
}
