package mods.training_floor;

import distributedObjects.PlayerGameObjectOwner;
import generatedCode.PlayerGameObjectOwnerNetworkComponent;
import networkCode.DcNetworkPacket;

/** Where the game asks for the floor and the hero, and sends the chat, which goes nowhere here. */
class PlayerLink extends PlayerGameObjectOwnerNetworkComponent {
	var room:Room;

	public function new(room:Room, player:PlayerGameObjectOwner) {
		super(player, null, player.id);
		this.room = room;
	}

	override public function send_requestentry():Void
		room.answer(room.makeFloor);

	override public function send_requesthero():Void
		room.answer(room.makeActors);

	override public function Send_packet(packet:DcNetworkPacket):Void {}
}
