package mods.training_floor;

import haxe.Timer;
import mods.api.Context;
import mods.api.MenuButton;
import mods.api.Mod;
import mods.api.settings.KeyAction;
import openfl.display.DisplayObjectContainer;
import openfl.display.Sprite;
import openfl.filters.ColorMatrixFilter;
import openfl.ui.Keyboard;
import uI.popup.DBUITwoButtonPopup;

/** A button that opens the training room from town, and the choices inside it. */
class Main extends Mod {
	static inline final DARK = 0x2A1206;

	var ctx:Context;

	var button:MenuButton;

	var room:Null<Room>;

	var look:Look;

	/** In the order of `Choices.OPEN`, `LOG` and `BOOST`. */
	var keys:Array<KeyAction>;

	/** The question before leaving town, while it is open. */
	var question:Null<DBUITwoButtonPopup>;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		look = new Look(ctx, function() if (room != null) room.restyle());
		button = ctx.menuButton(draw, [MenuButton.TOWN, MenuButton.DUNGEONS]);
		button.onPress(press);
		// The game's own notices can cover the button for a while
		keys = [ctx.keys.action("choices", "Training Floor", "Opens or closes the choices inside the room.", 84),
			ctx.keys.action("log", "Attack Log", "Opens or closes the attack log inside the room.", 71),
			ctx.keys.action("boost", "Training Buffs", "Starts your chosen buffs again inside the room.", 84, true)];
		keys[Choices.OPEN].onPress(open);
		keys[Choices.LOG].onPress(function() if (room != null) room.log());
		keys[Choices.BOOST].onPress(function() if (room != null) room.boost());
		// Not in the real dungeons
		ctx.onTownEnter(function() button.visible = true);
		ctx.onTownExit(function() {
			button.visible = room != null;
			if (question != null)
				question.destroy();
			question = null;
		});
	}

	override public function dispose():Void {
		if (room != null)
			room.close();
	}

	/** The api gives this key with Ctrl held too, and that is not meant for the choices. */
	function open():Void
		if (room != null && !ctx.core.facade.inputManager.check(Keyboard.CONTROL))
			room.press();

	function press():Void {
		if (room != null) {
			room.press();
			return;
		}
		if (ctx.state.inTown && question == null)
			ask();
	}

	function ask():Void {
		question = new DBUITwoButtonPopup(ctx.core.facade, "TRAINING_FLOOR_POPUP", "TRAINING FLOOR", "Leave town and go to the training floor?\n\nThe fights are only on your computer. They give no rewards.", "CONFIRM", function() {
			answered();
			// The question goes away first
			Timer.delay(enter, 1);
		}, "CANCEL", answered, true, answered);
		// The game has no red button: as bright as its own one, in red. The words stay white.
		var red = [new ColorMatrixFilter([0.3, 0.7, 0.1, 0, 20, 0.03, 0.08, 0.02, 0, 5, 0.03, 0.08, 0.02, 0, 5, 0, 0, 0, 1, 0])];
		var board = question.root.numChildren == 0 ? null : Std.downcast(question.root.getChildAt(0), DisplayObjectContainer);
		var cancel = board == null ? null : Std.downcast(board.getChildByName("right_button"), DisplayObjectContainer);
		if (cancel != null)
			for (i in 0...cancel.numChildren)
				if (cancel.getChildAt(i).name != "label")
					cancel.getChildAt(i).filters = red;
	}

	function answered():Void
		question = null;

	function enter():Void {
		if (room != null || !ctx.state.inTown)
			return;
		room = new Room(ctx, look, keys, closed);
		room.open();
	}

	function closed():Void
		room = null;

	/** A red and white target. Few and wide rings, as the button can be tiny among those of other mods. */
	function draw(into:Sprite):Void {
		var g = into.graphics;
		var colors = [DARK, 0xE0301E, 0xFFF4DC, 0xE0301E];
		var sizes = [20, 18.5, 12.5, 6.5];
		for (i in 0...colors.length) {
			g.beginFill(colors[i]);
			g.drawCircle(0, 0, sizes[i]);
			g.endFill();
		}
	}
}
