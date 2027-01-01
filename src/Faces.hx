package mods.training_floor;

import brain.assetRepository.SafeAtfTextureFactory;
import brain.assetRepository.SafeXmlFactory;
import brain.assetRepository.StarlingAssetMapper;
import brain.utils.ColorMatrix;
import mods.api.Context;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.PixelSnapping;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import starling.extensions.animate.AnimAssetManager;
import starling.extensions.animate.Animation;

/**
 * Small pictures of the enemies. The game has none, so each is drawn once from the enemy's own art, standing and with its
 * weapon, in its own color. The art of one body at a time is loaded for it, and freed as soon as all who share it are drawn.
 */
class Faces {
	/** Pixels of a picture's side, for the largest place that shows one. */
	static inline final SIDE = 144;

	var ctx:Context;

	/** The game's table of enemies. */
	var rows:Array<Dynamic>;

	var drawn:Map<Int, BitmapData> = new Map();

	/** The places that wait for a picture, by the enemy's number. */
	var ids:Array<Int> = [];

	var places:Array<Bitmap> = [];

	var sizes:Array<Float> = [];

	var assets:AnimAssetManager;

	public function new(ctx:Context) {
		this.ctx = ctx;
		rows = ctx.core.facade.gameMaster.mGameMasterJson.Npc;
	}

	/** Puts an enemy's picture around the middle of `into`, now or once it is drawn. */
	public function add(id:Int, size:Float, into:Sprite):Void {
		var place = new Bitmap(null, PixelSnapping.AUTO, true);
		into.addChild(place);
		var data = drawn.get(id);
		if (data != null) {
			put(place, data, size);
			return;
		}
		ids.push(id);
		places.push(place);
		sizes.push(size);
		next();
	}

	function put(place:Bitmap, data:BitmapData, size:Float):Void {
		place.bitmapData = data;
		place.smoothing = true;
		place.scaleX = size / SIDE;
		place.scaleY = size / SIDE;
		place.x = -size / 2;
		place.y = -size / 2;
	}

	/** Nobody looks any more: what is not loaded yet is not needed. */
	public function rest():Void {
		ids = [];
		places = [];
		sizes = [];
	}

	public function free():Void {
		rest();
		drop();
		for (data in drawn)
			data.dispose();
		drawn = new Map();
	}

	function drop():Void {
		if (assets == null)
			return;
		var old = assets;
		assets = null;
		old.purgeQueue();
		old.dispose();
	}

	function next():Void {
		if (assets != null || ids.length == 0)
			return;
		var row = byId(ids[0]);
		if (row == null) {
			forget(0);
			next();
			return;
		}
		var path:String = row.AtlasPath;
		var group = rows.filter(function(one) return one.AtlasPath == path && one.CharType == "ENEMY" && one.AssetType == "SPRITE_SHEET");
		var paths = [path];
		for (one in group) {
			var held = weapon(one);
			if (held != null && paths.indexOf(held) < 0)
				paths.push(held);
		}
		var mine = new AnimAssetManager();
		assets = mine;
		mine.verbose = false;
		mine.registerFactory(new SafeAtfTextureFactory(), 1);
		mine.registerFactory(new SafeXmlFactory(), 1);
		for (one in paths) {
			var folder:Dynamic = StarlingAssetMapper.getActorAtlasFile(one);
			if (folder != null)
				mine.enqueue([folder]);
		}
		mine.loadQueue(function(_) {
			if (assets != mine)
				return;
			try {
				draw(mine, path, group);
			} catch (e:Dynamic) {
				ctx.log("could not draw " + key(path) + ": " + Std.string(e));
			}
			drop();
			settle(group);
			next();
		});
	}

	/** The places that waited for one of these get their picture. The others keep waiting. */
	function settle(group:Array<Dynamic>):Void {
		var i = ids.length - 1;
		while (i >= 0) {
			for (one in group)
				if (one.Id == ids[i]) {
					var data = drawn.get(ids[i]);
					if (data != null)
						put(places[i], data, sizes[i]);
					forget(i);
					break;
				}
			i--;
		}
	}

	function forget(at:Int):Void {
		ids.splice(at, 1);
		places.splice(at, 1);
		sizes.splice(at, 1);
	}

	// ---- drawing

	function draw(from:AnimAssetManager, path:String, group:Array<Dynamic>):Void {
		var body = shot(from, key(path));
		if (body == null)
			return;
		var weapons:Map<String, Array<Dynamic>> = new Map();
		for (one in group) {
			var held = weapon(one);
			if (held != null && !weapons.exists(held))
				weapons.set(held, shot(from, key(held)));
			var id:Int = one.Id;
			if (!drawn.exists(id))
				drawn.set(id, join(body, held == null ? null : weapons.get(held), one));
		}
		for (one in [body].concat([for (held in weapons) held]))
			if (one != null)
				one[0].dispose();
	}

	/** A clip standing still, turned to the front: its pixels, and where their corner is from the middle of the clip. */
	function shot(from:AnimAssetManager, name:String):Array<Dynamic> {
		var clip:Animation = from.createAnimationInAtlas(name, name);
		if (clip == null)
			clip = from.createAnimation(name);
		if (clip == null)
			return null;
		clip.stop();
		for (angle in ["idle_angE", "idle_angD", "idle_angB"]) {
			var frame = clip.getFrame(angle);
			if (frame < 0)
				continue;
			clip.gotoFrame(frame);
			break;
		}
		var bounds:Dynamic = clip.getBounds(clip);
		var x:Float = bounds.x;
		var y:Float = bounds.y;
		var wide:Float = bounds.width;
		var one:Array<Dynamic> = null;
		if (wide >= 1) {
			var data = clip.drawToBitmapData();
			one = [data, x, y, data.width / wide];
		}
		clip.dispose();
		return one;
	}

	/** Body and weapon in one picture, cut to what is drawn and fitted to the square. */
	function join(body:Array<Dynamic>, held:Array<Dynamic>, row:Dynamic):BitmapData {
		var bare:BitmapData = body[0];
		// The game colors the body, not the weapon
		var skin = bare.clone();
		tint(skin, row);
		var scale:Float = body[3];
		var left:Float = body[1];
		var top:Float = body[2];
		var right = left + skin.width / scale;
		var bottom = top + skin.height / scale;
		if (held != null) {
			var arm:BitmapData = held[0];
			left = Math.min(left, held[1]);
			top = Math.min(top, held[2]);
			right = Math.max(right, held[1] + arm.width / held[3]);
			bottom = Math.max(bottom, held[2] + arm.height / held[3]);
		}
		var all = new BitmapData(Math.ceil((right - left) * scale), Math.ceil((bottom - top) * scale), true, 0);
		var place = new Matrix();
		place.translate((body[1] - left) * scale, (body[2] - top) * scale);
		all.draw(skin, place);
		skin.dispose();
		if (held != null) {
			var arm:BitmapData = held[0];
			place = new Matrix();
			place.scale(scale / held[3], scale / held[3]);
			place.translate((held[1] - left) * scale, (held[2] - top) * scale);
			all.draw(arm, place, null, null, null, true);
		}
		var solid = all.getColorBoundsRect(0xFF000000, 0x00000000, false);
		if (solid.width < 1)
			solid = new Rectangle(0, 0, all.width, all.height);
		var fit = (SIDE - 4) / Math.max(solid.width, solid.height);
		var small = new BitmapData(SIDE, SIDE, true, 0);
		place = new Matrix();
		place.translate(-solid.x - solid.width / 2, -solid.y - solid.height / 2);
		place.scale(fit, fit);
		place.translate(SIDE / 2, SIDE / 2);
		small.draw(all, place, null, null, null, true);
		all.dispose();
		return small;
	}

	/** As the game colors one kind of enemy differently from the next. */
	static function tint(data:BitmapData, row:Dynamic):Void {
		var hue = Skill.number(row.Hue, 0);
		var light = Skill.number(row.Brightness, 0);
		var full = Skill.number(row.Saturation, 0);
		if (hue == 0 && light == 0 && full == 0)
			return;
		var colors = new ColorMatrix();
		if (light != 0)
			colors.adjustBrightness(light);
		if (hue != 0)
			colors.adjustHue(hue);
		if (full > 0)
			colors.adjustSaturation((100 + full) / 100 * 2);
		data.applyFilter(data, data.rect, new Point(0, 0), colors.filter);
	}

	// ---- the game's tables

	function byId(id:Int):Dynamic {
		for (row in rows)
			if (row.Id == id)
				return row;
		return null;
	}

	/** Where the art of its weapon is, null for the ones that fight with their hands or teeth. */
	function weapon(row:Dynamic):String {
		if (row.Weapon1 == null)
			return null;
		var looks:Array<Dynamic> = ctx.core.facade.gameMaster.mGameMasterJson.WeaponAesthetics;
		for (look in looks)
			if (look.WeaponItemConstant == row.Weapon1) {
				var model:Dynamic = look.ModelName;
				if (model == null || model == "None")
					return null;
				var path:String = row.AtlasPath + "_" + model;
				return StarlingAssetMapper.getActorAtlasFile(path) == null ? null : path;
			}
		return null;
	}

	static function key(path:String):String
		return path.substr(path.lastIndexOf("/") + 1);
}
