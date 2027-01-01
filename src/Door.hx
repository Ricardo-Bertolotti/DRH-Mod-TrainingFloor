package mods.training_floor;

import distributedObjects.MatchMaker;
import generatedCode.MatchMakerNetworkComponent;
import networkCode.DcNetworkPacket;

/** Where the game asks to enter and leave a dungeon. The room answers: there is no connection behind it. */
class Door extends MatchMakerNetworkComponent {
	var room:Room;

	public function new(room:Room, maker:MatchMaker) {
		super(maker, null, maker.id);
		this.room = room;
	}

	override public function send_ClientRequestEntry(demographics:String, sCode:UInt, mapnode:UInt, friendtoJoin:UInt, mapid:UInt, onlyfriends:UInt,
			Grouping:String):Void
		room.answer(room.makeArea);

	override public function send_RequestExit(account:UInt):Void
		room.answer(room.close);

	override public function Send_packet(packet:DcNetworkPacket):Void {}
}
