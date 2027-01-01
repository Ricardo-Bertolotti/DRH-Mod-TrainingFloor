package mods.training_floor;

import openfl.display.Sprite;

/** How the hero and the pet look: any of the game's skins. */
class SkinPage {
	static inline final TOP = 254;

	static inline final HIGH = 558;

	public static function draw(panel:Panel, into:Sprite):Void {
		HeroPage.hero(panel, into);
		card(panel, "Hero skin", "Hero skins", "skin", 40, into);
		card(panel, "Pet", "Pets", "pet", 485, into);
	}

	/** The chosen one, large. A click shows all of them at the right. */
	static function card(panel:Panel, name:String, title:String, key:String, x:Float, into:Sprite):Void {
		var kit = panel.kit;
		var option = panel.choices.now(key);
		var tile = new Tile(x, TOP, 435, HIGH, panel.shows(key), function() panel.choose(title, key));
		into.addChild(tile);
		kit.heading(name, 18, 10, 300, 21, tile);
		if (option.id == 0) {
			Kit.icon("plus", 217, 210, 90, 0x8A6A4A, tile);
			middle(kit, "Add a pet", 372, 22, Kit.DIM, tile);
			return;
		}
		var large = key == "skin" ? panel.choices.portrait() : null;
		if (large == null)
			kit.face(option, "other", 200, 217, 250, tile);
		else
			kit.art.picture(large.swf, large.symbol, 390, Kit.spot(217, 250, tile));
		middle(kit, option.label, 468, 26, Kit.GOLD, tile);
		middle(kit, option.note, 508, 17, 0xEFE6DA, tile);
	}

	static function middle(kit:Kit, words:String, y:Float, size:Int, color:Int, into:Tile):Void {
		var one = kit.label(words, 10, y, into.wide - 20, size, color, into);
		one.x = (into.wide - one.textWidth) / 2 - 2;
	}
}
