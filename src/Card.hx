package mods.training_floor;

import gameMasterDictionary.GMRarity;
import gameMasterDictionary.GMWeaponItem;
import openfl.display.Sprite;

/** A weapon as Storage shows it: its picture on its rarity's background, and what it is beside it. `star` is the room for one in the corner. */
class Card {
	public static function draw(kit:Kit, choices:Choices, weapon:GMWeaponItem, power:Int, wide:Float, high:Float, star:Float, into:Sprite):Void {
		var size = high - 14;
		picture(kit.art, choices, weapon, size, Kit.spot(8 + size / 2, high / 2, into), null);
		var left = size + 20;
		var room = wide - left - 6;
		var name = kit.lines(Choices.named(weapon), left, 7, room - star, 46, 16, 0xFFCC00, into);
		Art.fit(name);
		var at = 9 + name.textHeight;
		// The star is as high as two lines
		if (star > 0 && at < 40) {
			name.y += (40 - at) / 2;
			at = 40;
		}
		var type = weapon.ClassType;
		kit.label(type.charAt(0) + type.substr(1).toLowerCase() + " power " + Choices.amount(power), left, at + 2, room, 15, 0xFFFFFF, into);
		kit.label(weapon.Name, left, at + 22, room, 13, 0xD8CCBC, into);
		if (Choices.hold(weapon) != "")
			kit.label("Hold for " + Choices.hold(weapon), left, at + 39, room + 4, 13, 0xB8A48C, into);
	}

	/** The weapon on its background. `done` after each part that comes in. */
	public static function picture(art:Art, choices:Choices, weapon:GMWeaponItem, size:Float, into:Sprite, done:Void->Void):Void {
		var look = Choices.look(weapon);
		var rarity:GMRarity = choices.rarity();
		art.picture(rarity.BackgroundSwf, rarity.BackgroundIconBorder, size, into, done);
		// Its rays go far beyond the square that shows
		art.picture(rarity.BackgroundSwf, rarity.BackgroundIcon, size * 2.15, into, done);
		art.picture(look.IconSwf, look.IconName, size * 0.84, into, done);
	}
}
