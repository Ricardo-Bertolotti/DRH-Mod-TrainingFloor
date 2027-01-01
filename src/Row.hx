package mods.training_floor;

/** An option of the list, drawn when it first comes into view. */
class Row {
	/** More than one for a modifier: its levels. */
	public var ids:Array<Int>;

	/** For the order, in small letters. */
	public var name:String;

	/** What stays at the top: "None" (2) and the favorites (1). */
	public var rank = 0;

	/** What the search looks through. */
	public var words:String;

	public var draw:Row->Void;

	public var tile:Tile;

	public var done = false;

	public var fits = true;

	/** For a modifier: whether the weapon can have it in the game. */
	public var suits = true;

	/** It looks different once chosen, so it is drawn again. */
	public var again = false;

	public function new(ids:Array<Int>, name:String, words:String, draw:Row->Void) {
		this.ids = ids;
		this.name = name.toLowerCase();
		this.words = words;
		this.draw = draw;
	}
}
