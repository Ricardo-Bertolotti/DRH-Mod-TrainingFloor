package mods.training_floor;

import brain.assetRepository.JsonAsset;
import brain.stateMachine.State;
import brain.stateMachine.StateMachine;
import distributedObjects.DistributedDungeonFloor;
import distributedObjects.DistributedDungionArea;
import distributedObjects.MatchMaker;
import distributedObjects.PlayerGameObjectOwner;
import facade.DBFacade;
import generatedCode.Swrapper;
import haxe.Timer;
import modding.ModSubscription;
import mods.api.Context;
import mods.api.settings.KeyAction;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;
import stateMachine.mainStateMachine.LoadingScreenState;
import stateMachine.mainStateMachine.RunState;
import stateMachine.mainStateMachine.SocketErrorState;

/**
 * One visit to the training room. The game asks for a floor and a hero as it asks the server; the room
 * answers on this PC, through links that have no connection behind them. The town's own connection is left alone.
 */
class Room {
	/** The game's layer for its interface, under its popups. */
	static inline final SCREEN = 50;

	/** The first Arena dungeon lends its name and music. */
	static inline final MAP = 50003;

	static inline final TIER = "ARENA_A";

	var ctx:Context;

	var game:DBFacade;

	var closed:Void->Void;

	var isOpen = false;

	/** The live ones, put back when the room closes. */
	var liveMaker:MatchMaker;

	var achievements:Dynamic;

	var maker:MatchMaker;

	var area:DistributedDungionArea;

	var player:PlayerGameObjectOwner;

	var floor:DistributedDungeonFloor;

	var choices:Choices;

	var look:Look;

	var keys:Array<KeyAction>;

	var fight:Fight;

	var panel:Panel;

	var table:Table;

	var art:Art;

	/** Pictures of the enemies, kept while the room is open. */
	var faces:Faces;

	/** The words in the middle of the screen, null without any. */
	var words:TextField;

	var watch:ModSubscription;

	/** What is set for later. */
	var timers:Array<Timer> = [];

	public function new(ctx:Context, look:Look, keys:Array<KeyAction>, closed:Void->Void) {
		this.ctx = ctx;
		this.look = look;
		this.keys = keys;
		this.closed = closed;
		game = ctx.core.facade;
	}

	public function open():Void {
		var manager = game.mDistributedObjectManager;
		if (manager.mMatchMaker == null) {
			closed();
			return;
		}
		achievements = game.steamAchievementsManager;
		liveMaker = manager.mMatchMaker;
		isOpen = true;
		attempt(go);
	}

	function go():Void {
		var manager = game.mDistributedObjectManager;
		choices = new Choices(ctx, keys, null);
		// Steam counts nothing done here
		game.steamAchievementsManager = null;
		maker = new MatchMaker(game, 0);
		maker.setNetworkComponentMatchMaker(new Door(this, maker));
		manager.mMatchMaker = maker;
		game.AddTileLibraryJson(Ground.NAME, new JsonAsset(Ground.tileSet()));
		watch = ctx.core.onStateEnter(entered);
		game.mainStateMachine.enterLoadingScreenState(MAP, "DUNGEON", 0, 0, false, false);
		ctx.log("room opened");
	}

	/** The game goes on first, as it does while the server answers. */
	public function answer(act:Void->Void):Void
		later(0.001, act);

	/** Null once the room is closed. */
	public function later(seconds:Float, act:Void->Void):Timer {
		if (!isOpen)
			return null;
		var one:Timer = null;
		one = Timer.delay(function() {
			timers.remove(one);
			attempt(act);
		}, Std.int(seconds * 1000));
		timers.push(one);
		return one;
	}

	/** It is not needed any more. */
	public function stop(one:Timer):Void {
		if (one == null)
			return;
		one.stop();
		timers.remove(one);
	}

	/** A failed step must not leave the player in a loading screen. */
	function attempt(act:Void->Void):Void {
		try {
			act();
		} catch (e:Dynamic) {
			ctx.log("room failed: " + Std.string(e));
			close();
		}
	}

	/** The town's connection was lost: the game shows that itself, the room only cleans up. */
	function entered(machine:StateMachine, state:State):Void {
		if (Std.isOfType(state, SocketErrorState))
			answer(close);
	}

	// ---- what the server would send

	public function makeArea():Void {
		player = new PlayerGameObjectOwner(game, ctx.state.account.id);
		player.setOwnerNetworkComponentPlayerGameObject(new PlayerLink(this, player));
		player.screenName = game.dbAccountInfo.name;
		var set = new Swrapper();
		set.fileName = Ground.NAME;
		area = new DistributedDungionArea(game, 0);
		area.tileLibrary(Lists.of([set]));
		// Their pictures load with the room
		area.cacheNpc = Lists.numbers(choices.mobs());
		area.cacheSWC = Lists.of([]);
		area.postGenerate();
	}

	public function makeFloor():Void {
		floor = new DistributedDungeonFloor(game, 0);
		floor.mapNodeId = MAP;
		floor.coliseumTierConstant = TIER;
		floor.tileLibrary(Ground.NAME);
		floor.tiles(Lists.of(Ground.tiles()));
		// Floor 1 of 1
		floor.currentFloorNum = 1000;
		floor.activeDungeonModifiers = Lists.of([]);
		floor.postGenerate();
		area.newNetworkChild(floor);
	}

	/** The screens' fonts come from the game's files: after them the actors can come. */
	public function makeActors():Void
		art = new Art(ctx, function() answer(enter));

	function enter():Void {
		fight = new Fight(ctx, this, floor, choices, art);
		var kit = new Kit(art);
		faces = new Faces(ctx);
		table = new Table(ctx, this, kit, choices, fight.blows, look);
		panel = new Panel(ctx, kit, choices, faces, function() {
			hush();
			attempt(fight.again);
		}, log, remind);
		fight.begin();
		floor.InterestClosure();
		ctx.log("room ready");
		panel.toggle();
	}

	/** The pages were closed before the first start. */
	function remind():Void
		write("Nothing started yet. Open your choices again and click Start.", 0.62);

	/** A few words in the middle of the screen, for two seconds. */
	public function say(text:String):Void {
		write(text, 0.3);
		var mine = words;
		later(2, function() if (words == mine) hush());
	}

	/** They stay until the next ones. `at` is how far down, of 1. */
	function write(text:String, at:Float):Void {
		hush();
		words = art.text(text, 0, ctx.viewHeight * at, ctx.viewWidth, 32, Kit.GOLD, true, TextFormatAlign.CENTER);
		words.filters = [new GlowFilter(0x330000, 1, 4, 4, 4)];
		game.sceneGraphManager.addChild(words, SCREEN);
	}

	function hush():Void {
		if (words != null)
			game.sceneGraphManager.removeChild(words);
		words = null;
	}

	public function press():Void {
		if (panel == null)
			return;
		// What stands over the room would stand over the pages too
		hush();
		panel.toggle();
	}

	public function choosing():Bool
		return panel != null && panel.isOpen();

	public function log():Void
		if (table != null)
			table.toggle();

	/** The hero gets the chosen buffs again. */
	public function boost():Void
		if (fight != null && !choosing())
			fight.boost();

	/** The settings of the log changed. */
	public function restyle():Void
		if (table != null)
			table.build();

	// ---- the way back

	function end(one:Dynamic):Void
		if (one != null && !one.isDestroyed)
			one.destroy();

	public function close():Void {
		if (!isOpen)
			return;
		isOpen = false;
		for (one in timers)
			one.stop();
		timers = [];
		var steps:Array<Void->Void> = [function() if (watch != null) watch.cancel(), function() if (panel != null) panel.drop(), function() if (table != null) table.hide(),
			function() if (faces != null) faces.free(), hush];
		if (fight != null)
			steps = steps.concat([function() fight.clear(true), fight.blows.clear, function() end(fight.hero)]);
		// Newest first, as the game does when a dungeon ends
		steps = steps.concat([function() end(floor), function() end(area), function() end(player), function() end(maker), game.ClearCachedTileLibraryJson]);
		// Whatever fails, the real dungeons have to work again after it
		for (step in steps)
			try {
				step();
			} catch (e:Dynamic) {
				ctx.log("could not clear: " + Std.string(e));
			}
		var manager = game.mDistributedObjectManager;
		if (!liveMaker.isDestroyed)
			manager.mMatchMaker = liveMaker;
		game.steamAchievementsManager = achievements;
		var now = game.mainStateMachine.currentState;
		if (Std.isOfType(now, RunState) || Std.isOfType(now, LoadingScreenState))
			// As the game leaves a dungeon: other mods wait for it, to join a friend
			game.mainStateMachine.enterReloadTownState();
		ctx.log("room closed");
		closed();
	}
}
