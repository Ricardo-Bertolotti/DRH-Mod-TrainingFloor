package mods.training_floor;

/** One thing to choose: the game's number for it (0 for none), its name, what it does, and its picture in the game's files. */
class Option {
	public var id:Int;

	public var label:String;

	public var note:String;

	/** Null for the ones without a picture. */
	public var swf:String;

	public var symbol:String;

	/** Everything the search looks through, in small letters. */
	public var words:String;

	/** For a modifier: what the game's table of weapons calls its kind. For a skin: its hero. For a pet: its family. */
	public var kind:String;

	public function new(id:Int, label:String, note:String = "", ?swf:String, ?symbol:String, more:String = "") {
		this.id = id;
		this.label = tidy(label);
		this.note = tidy(note);
		this.swf = swf;
		this.symbol = symbol;
		words = (label + " " + note + " " + StringTools.replace(more, "_", " ")).toLowerCase();
	}

	/** Some of the game's names and texts have two spaces in a row, or one at their end. */
	public static function tidy(text:String):String
		return StringTools.trim(StringTools.replace(text, "  ", " "));
}
