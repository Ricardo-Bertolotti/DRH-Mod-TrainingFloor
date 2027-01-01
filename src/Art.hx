package mods.training_floor;

import mods.api.Context;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.KeyboardEvent;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** The game's own board, fonts and pictures, all loaded from its files. */
class Art {
	static inline final TOWN = "Resources/Art2D/UI/db_UI_town.swf";

	var ctx:Context;

	var titles = "_sans";

	var words = "_sans";

	var embedded = false;

	/** `ready` once the fonts are known, or without them when the game has no such board. */
	public function new(ctx:Context, ready:Void->Void) {
		this.ctx = ctx;
		board(function(clip) {
			var title = clip == null ? null : field(clip, "title_label");
			var body = clip == null ? null : field(clip, "message_label");
			if (title != null && body != null) {
				titles = title.defaultTextFormat.font;
				words = body.defaultTextFormat.font;
				embedded = title.embedFonts;
			}
			ready();
		});
	}

	/** The wooden board with its red banner, as the game's popups have it. */
	public function board(ready:MovieClip->Void):Void
		ctx.art(TOWN, "popup", ready);

	/** The bar of heroes in the game's tavern: a place for each, the gray behind them and an arrow at both ends. Null when it is not there. */
	public function heroes(ready:MovieClip->Void):Void
		ctx.art(TOWN, "UI_town_tavern", function(tavern:MovieClip) {
			var body = tavern == null ? null : Std.downcast(tavern.getChildByName("UI_town_tavern_body"), DisplayObjectContainer);
			ready(body == null ? null : Std.downcast(body.getChildByName("UI_town_tavern_avatar_selector"), MovieClip));
		});

	/** The rows of bars of the game's training screen, one for each skill. Null when it is not there. */
	public function training(ready:Array<MovieClip>->Void):Void
		ctx.art(TOWN, "UI_town_train", function(screen:MovieClip) {
			var main = screen == null ? null : Std.downcast(screen.getChildByName("training_main"), DisplayObjectContainer);
			ready(main == null ? null : [for (i in 0...Choices.SKILLS) Std.downcast(main.getChildByName("UI_statupgrade" + (i + 1)), MovieClip)]);
		});

	/** The pictures on three tabs of the game's shop: heroes, styles and weapons. Null where one is not there. */
	public function shop(ready:Array<DisplayObject>->Void):Void
		ctx.art(TOWN, "DR_UI_town_shop", function(shop:MovieClip) {
			var styles = Std.downcast(part(shop, ["tab_skins", "up"]), DisplayObjectContainer);
			var place = styles == null ? null : styles.getChildByName("hit");
			// Larger than the picture, and never seen
			if (place != null)
				styles.removeChild(place);
			ready([part(shop, ["tab_heroes", "up", "up"]), styles, part(shop, ["tab_melee", "up", "up"])]);
		});

	static function part(from:DisplayObject, way:Array<String>):DisplayObject {
		var one = from;
		for (name in way) {
			var box = one == null ? null : Std.downcast(one, DisplayObjectContainer);
			one = box == null ? null : box.getChildByName(name);
		}
		return one;
	}

	public static function field(clip:DisplayObjectContainer, name:String):TextField {
		var one = Std.downcast(clip.getChildByName(name), TextField);
		if (one != null)
			one.mouseEnabled = false;
		return one;
	}

	/** A layer for headings with the game's dark outline: one filter for all of them. */
	public static function outlined():Sprite {
		var layer = new Sprite();
		layer.mouseEnabled = false;
		layer.mouseChildren = false;
		layer.filters = [new GlowFilter(0x330000, 1, 4, 4, 4)];
		return layer;
	}

	public function text(value:String, x:Float, y:Float, width:Float, size:Int, color:Int, title:Bool, align:TextFormatAlign):TextField {
		var one = new TextField();
		one.selectable = false;
		one.mouseEnabled = false;
		one.embedFonts = embedded;
		var format = new TextFormat(title ? titles : words, size, color);
		format.align = align;
		one.defaultTextFormat = format;
		one.x = x;
		one.y = y;
		one.width = width;
		one.height = size * 1.7;
		one.text = value;
		return one;
	}

	/** A box to type in. Its keys are not for the game behind it, and Escape leaves it. */
	public function input(x:Float, y:Float, width:Float, size:Int, letters:Int):TextField {
		var one = text("", x, y, width, size, 0xFFFFFF, false, TextFormatAlign.LEFT);
		one.type = TextFieldType.INPUT;
		one.selectable = true;
		one.mouseEnabled = true;
		one.maxChars = letters;
		one.addEventListener(KeyboardEvent.KEY_UP, function(e:KeyboardEvent) e.stopPropagation());
		one.addEventListener(KeyboardEvent.KEY_DOWN, function(e:KeyboardEvent) {
			e.stopPropagation();
			var code:Int = e.keyCode;
			if (code != 27)
				return;
			// As the game does, so that Escape does not leave the full screen
			e.preventDefault();
			if (one.stage != null)
				one.stage.focus = null;
		});
		return one;
	}

	/** A picture of the game's around the middle of `into`, once it is loaded. Each has its own layer, as they may come in any order. */
	public function picture(swf:String, symbol:String, size:Float, into:Sprite, ?done:Void->Void):Void {
		var layer = new Sprite();
		into.addChild(layer);
		ctx.art(swf, symbol, function(clip:MovieClip) {
			if (clip == null)
				return;
			clip.stop();
			// This one has something in it that is larger than what shows
			set(clip, symbol == "db_icon_melee_atk" ? clip.getChildAt(0) : clip, size, layer);
			if (done != null)
				done();
		});
	}

	/** Puts a picture around the middle of `into`, its part `seen` as large as `size`. */
	public static function set(one:DisplayObject, seen:DisplayObject, size:Float, into:Sprite):Void {
		one.scaleX = 1;
		one.scaleY = 1;
		var bounds = seen.getBounds(one);
		var scale = size / Math.max(bounds.width, bounds.height);
		one.scaleX = scale;
		one.scaleY = scale;
		one.x = -(bounds.x + bounds.width / 2) * scale;
		one.y = -(bounds.y + bounds.height / 2) * scale;
		into.addChild(one);
	}

	/** A smaller font for a text too long for its field. */
	public static function fit(one:TextField):Void {
		var format = one.getTextFormat();
		var size:Int = format.size == null ? 12 : format.size;
		while ((one.wordWrap ? one.textHeight > one.height - 4 : one.textWidth > one.width - 6) && size > 9) {
			size--;
			format.size = size;
			one.setTextFormat(format);
		}
	}
}
