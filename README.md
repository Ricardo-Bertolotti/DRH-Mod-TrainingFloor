# Training Floor

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe), made from [DRH-Mods-Template](https://github.com/Tutez64/DRH-Mods-Template).

<!-- drh:show -->
An empty room on your own PC to try any hero and weapon on any enemy, standing still or fighting back.

- The round button in town opens it, after a question.
- Your choices open as you enter, on five pages. Nobody is in the room until you click Start. After that T opens and closes them.
- It is ready to use the first time. Every hero has three weapons at level 150 with their modifiers, and one dragon stands still in the room.
- How it works explains every page beside its real buttons, as you have them set. Point at anything to read what it does.
- Heroes & Weapons has the hero, three legendary weapons with their level, damage and modifiers, two boosters and a pet. Each hero keeps its own weapons. A modifier has a green line when the weapon can have it in the game and a red line when it cannot.
- Infinite mana, health and buster, No cooldown and No charge are switches on that page. With No charge one click is a fully charged attack.
- Skills has the training points of your hero, with the game's own bars. Each level gives two points, and every hero keeps its own.
- Skins has the skins of the chosen hero and pet. Without a pet it shows all of them.
- Buffs has what heroes give, such as the chef's soups, the charms and berserk, and the power-ups. They last forever, their real time or the seconds you choose. Shift + T starts them again. With No cooldown there, the power-ups in your two booster slots are ready again at once.
- Enemies has up to six kinds of enemies or a ready horde, with their health, defense and damage. Ready hordes are the enemies that live together in each place, and the ones that open each kill gate of Ultimate Rampage, with the game's own numbers. Choose a floor of Ultimate Rampage from 1 to 55, or a normal dungeon with 1 to 4 heroes.
- Every search has an A to Z order, favorites that stay at the top and a button to clear it. It stays when you go to another enemy or weapon.
- Stuns, slows, pushes, pulls and burns work on the enemies, and a message tells when an enemy is immune to one. Turn Fight back on to see them, as enemies stand still without it.
- Traps, helpers, bombs and food that your attacks place work too. The food stays on the floor when you change your hero, so a chef can cook for another one.
- G opens the attack log. Summary has one line for each kind of attack, Full log has every single one, and Compare puts your weapons and pet side by side, the best first. Fire, poison and other burns have their own columns.
- Range is how far away the enemy was when your shot hit it, and how far that shot can fly. Dash is how far an attack really moved you. Both are in the game's own measure.
- The damage per second counts only the time that the attacks, their charge and their cooldown need. Waiting does not make it lower.
- Drag the log by its top, change its size from its corner, or show it on the full screen. The mouse wheel or the gold bar shows more lines. The MODS page of the settings has its letter size and transparency.
- The fights are only on your computer. They give no rewards and no achievements. If the game shows one of its first-time tips there, it remembers on your account that you saw it, as in any dungeon.

The damage, the health of the enemies, what they do to you and how your health and mana come back follow rules measured in recorded dungeons. The health of the enemies and most hits fit to the last point. Your health and mana come back every 5 seconds, as in the game. Still not measured are the burns that enemies put on you, how much resistance takes from a burn, and the bleeding of the Skull Charm. Pets cannot be hurt here.
<!-- /drh:show -->

## Changelog

### 1.0.1

- Dungeon Replay Cinema, and any other mod, can read every hit and burn in the room. Thank you to Drandox, who suggested it and wrote it.
- The attack log opens at the left side, halfway down, and no longer covers your hero's health and mana. If you moved it before, it stays where you left it.
- Enemies of big hordes no longer show "Hello World!" over their heads for a moment.
- The button's target is drawn right at every size. In the small picture with other mods' buttons, it was a red blot.
- Joining a friend from inside the room with another mod now takes you to them. Before, it only brought you back to town.

### 1.0.0

- First version.

## For other mods

The room has no server messages to read, so it tells these on `facade.eventManager`, as a `DataEvent` with its parts between commas. They come just before the game shows the hit.

- `TRAINING_FLOOR_HIT`, for a hit or a heal: attacker, who is hit, damage (below 0 for a hit), weapon slot, 1 for a booster, attack, its target, suffer, knockback, critical, effectiveness. The first two and the target are the game's object ids, the attack is its id in the game's table.
- `TRAINING_FLOOR_BURN`, for what a buff burns: who, damage (below 0), the id of its color in the game's table.

## Credits

- Icons: [Lucide](https://lucide.dev), ISC License, some from Feather, MIT License. The full texts are at the end of `src/Icons.hx`.
- Every other picture is loaded from the game itself.
- [Drandox](https://github.com/Drandoxy), who makes Dungeon Replay Cinema, suggested and wrote the messages for other mods.
