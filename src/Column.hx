package mods.training_floor;

import openfl.text.TextField;

/** One column of the attack log. */
class Column {
	public var name:String;

	/** The ones side by side with the same group stand under its name. */
	public var group:String;

	/** The least room it needs. */
	public var least:Float;

	/** A narrow log leaves out the highest first. 0 always stays. */
	public var spare:Int;

	public var x = 0.0;

	public var wide = 0.0;

	/** All its lines in one text. */
	public var field:TextField;

	public function new(name:String, group:String, least:Float, spare:Int) {
		this.name = name;
		this.group = group;
		this.least = least;
		this.spare = spare;
	}
}
