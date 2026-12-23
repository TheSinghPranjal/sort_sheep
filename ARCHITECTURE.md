# Sheep Sort – Architecture

Stage 0 finding: the project was the untouched Flutter counter template (Flutter 3.41, Dart 3.11),
so nothing had to be migrated. Bundle id `com.the_lazy_bear_club.sort_sheep` is kept.

## 1. Principles

1. **Rules live in one place.** `PuzzleEngine` and its services are pure Dart: no Flutter import, no clock, no I/O.
2. **State is immutable.** Every engine call takes a `GameState` and returns a new one. A snapshot is just a reference.
3. **Logic first, animation second.** A move is committed and saved *before* the hop is drawn. Killing the app
   mid-animation can never lose or duplicate a sheep.
4. **Widgets never decide.** They report "hedge 3 was tapped" and draw what they are given.

## 2. Structure

```
lib/
  main.dart                  bootstrap: open storage, load levels, run app
  app/                       MaterialApp, routes, theme
  core/                      constants, sketch UI kit, audio, haptics, storage
  features/
    gameplay/
      domain/entities/       Sheep, Hedge, HedgeState, GameState, Move
      domain/services/       PuzzleEngine + rule services, solver, generator, shuffle
      domain/repositories/   SavedGameRepository (interface)
      data/                  SaveGameManager (Hive implementation)
      presentation/          GameController, board layout, screen, overlays
    levels/                  LevelConfig, LevelRepository, LevelProgressService, level map
    sheep/                   palette, sprite poses, SheepWidget
    hedges/                  HedgeEnclosureWidget (pen, gate, arch, badge)
    powerups/                PowerUp, PowerUpManager
    rewards/                 stars and coins, RewardCalculator
    garden/                  decorations, GardenScene, garden screen
    home/  settings/  tutorial/
assets/                      generated artwork, audio, fonts, level data
tool/                        art, audio and level generators (never shipped)
test/unit  test/widget
```

Dependency rule: `presentation -> domain <- data`. `domain` imports neither of the others, nor Flutter.

## 3. Entities

| Entity | Fields |
|---|---|
| `Sheep` | `id`, `colorId` (pose is presentation, so it is not stored here) |
| `Hedge` | `id`, `sheep` (bottom to top), `capacity`, `state`; derived `isLocked`, `isUniform`, `completionColor` |
| `LevelConfig` | `levelId`, `arrangement`, `hedgeCapacity`, `par`, `isMystery`, `timeLimitSeconds`, `optionalMoveLimit`, `availablePowerUps`; derived `tier`, `colorCount`, `spareHedges` |
| `GameState` | `levelId`, `hedges`, `selectedHedgeId`, `moveCount`, `undoHistory`, `isAnimating`, `isCompleted`, `isPaused`, `hidden` (shy sheep), `remainingSeconds` |
| `HistoryEntry` | `kind` (move / addHedge / shuffle), `hedges`, `moveCount` |

## 4. Engine

`PuzzleEngine` is a facade over small services:

| Service | Responsibility |
|---|---|
| `SheepMovementService` | `validate()` returning a `MoveRejection?`, `movableCount()` and `apply()` |
| `HedgeCompletionService` | the hedge state machine |
| `HedgeManager` | lookup, replace, add hedge, settle animations |
| `MoveHistoryManager` | push and pop snapshots |
| `PuzzleSolverService` | solvability, par, hints |
| `LevelGeneratorService` | reverse-move generation (tool only) |
| `ShuffleService` | solvable redistribution of the open sheep |

### Move validation, in order
`sameHedge -> sourceEmpty -> sourceLocked -> destinationLocked -> destinationFull -> colorMismatch -> valid`

### Tap rules
| Selection | Tapped | Result |
|---|---|---|
| none | empty or locked | ignored |
| none | open with sheep | select |
| A | A | deselect |
| A | valid destination | move |
| A | open, non-empty, invalid | shake; A's sheep goes back down, the tapped hedge's rises instead |
| A | locked | shake, sheep stays in hand |

These are the rules of our own Ball Sort app. One tap moves the **whole run of one colour** on top, as far as it fits,
and counts as one move.

**Shy sheep (mystery levels):** every sheep below the top is in `GameState.hidden` and drawn without its colour. `reveal()`
runs after each change and only ever shrinks the set, so undo does not hide anyone again. A hidden sheep does not travel
with a run, because the player could not have known it belongs there.

**Timed levels:** the controller ticks once a second, except while settings are open or the app is in the background.

## 5. Hedge state machine

```
 empty <-> partiallyFilled <-> open            (open = full but mixed)
               |                |
               +-- 4th match ---+
                       v
               completePending --> closing --> closed
                       ^ locked from here on          |
                       +---- undo restores snapshot --+
```

* `completePending` is assigned in the same step as the move, so the hedge is locked before any pixel moves.
* `closing` starts when the sheep lands. `closed` is set only when the gate animation has finished.
* `settle()` maps `completePending`/`closing` to `closed`. Saves always go through it, so a restored game is never half shut.

## 6. Engine to UI

```
 tap -> HedgeEnclosureWidget.onTap
     -> GameController.tapHedge(id)
          engine.tap()  -> TapOutcome + next GameState     (validate, snapshot, apply)
          save()                                            (persist logical result)
          GameViewState.hop = HopTransition                 (UI draws the flying sheep)
          await clock(hop)   -> landing, engine.beginClosing()
          await clock(close) -> engine.finishClosing() -> checkLevelCompletion()
```

* `GameController` is a Riverpod `Notifier` publishing `GameViewState` = `GameState` + short-lived effects (hop, shake, hint).
* Time is injected as `GameClock`, so tests run with no waiting.
* Each load, restart or undo bumps an *epoch*. A continuation from an older epoch does nothing: that is how
  restarting during an animation stays safe.
* A tap while sheep are in the air lands them at once and then counts, so fast players never wait and moves cannot conflict.
* Hedges close independently, so play continues while a gate is swinging. Undo, shuffle and add-hedge wait until all is still.

## 7. Undo

Each successful move, shuffle or added hedge pushes the **settled pre-action snapshot**. Undo swaps it back in:
arrangement, states and move count return together, so a closed hedge reopens with no special case.
The widget sees `closed -> partiallyFilled` and plays the gate in reverse. Undoing a shuffle or added hedge refunds it.

## 8. Solver and generator

* **Solver:** weighted A* on canonical states (hedges sorted, so permutations collapse). Heuristic = colour runs still to merge.
  Uses the real movement rules, including locking. Bounded by a node budget and run in an isolate for hints.
* **Cost** is counted in taps (run moves), so `par` is what the player sees in the move counter.
* **Blueprint:** `tool/level_blueprint.csv` has one line per level, measured from the 2000 levels of our Ball Sort app:
  colours, spare hedges, capacity, longest run, mystery, timer, solution length and trap rate.
  (Trap rate = share of short careless games that end up unsolvable.) The boards themselves are new, not copies.
* **Generator:** for each line it deals boards of that shape, keeps up to 14 that the solver can finish, and picks the one
  closest in length and trap rate; too easy counts double. Levels 1-3 are hand-made for the tutorial, and 4-20 may also
  come from gentle reverse walks. Duplicates (ignoring hedge order and colour names) are drawn again.
* Output is `assets/data/levels/levels.json`, one compact line per level. Nothing is generated on device.

| Levels | Tier | Colours | Sheep per hedge |
|---|---|---|---|
| 1-5 | First Steps | 2-3 | 4 |
| 6-20 | Meadow | 3-5 | 4 |
| 21-40 | Flower Beds | 5-7 | 4, 6 |
| 41-60 | Orchard | 6-8 | 4, 6 |
| 61-80 | Rose Walk | 7-9 | 4, 6 |
| 81-500 | Hedge Maze | 5-10 | 4, 6, 8 |
| 501-1000 | Moonlit Garden | 5-12 | 4, 5, 6, 8, 10 |
| 1001-1500 | Secret Garden | 5-13 | 4, 5, 6, 10 |
| 1501-2000 | Garden of Legends | 6-13 | 4, 5, 6, 10 |

## 9. Animation

Sheep are sprite sheets (one per colour, identical poses). `SheepWidget` picks the pose and adds squash and stretch.
One board-wide idle clock drives blinking and glancing as a pure function of `(time, sheepId)`, so there are no per-sheep timers.
Pens are layered: back, sheep, front foliage, gate, arch, badge. A chosen sheep rises right out of the top of its pen. The move carries it across above the hedges and
drops it into the other pen, the rest of its group close behind; that flight is drawn above all pens by `HopFlight`.

## 10. Progression and persistence

Hive box of versioned JSON maps: `{schema: 1, data: {...}}`, behind repository interfaces.

| Key | Content | Written |
|---|---|---|
| `savedGame` | level, hedges, moves, history, hidden sheep, time left | after every committed action |
| `progress` | stars per level, best moves, highest unlocked | on level completion |
| `wallet` | coins, power-up counts | on change |
| `garden` | owned, visible and placed decorations | on change |
| `settings` | sound, music, haptics | on change |
| `tutorial` | finished steps | on change |

Unknown or corrupt data falls back to defaults. No network is ever used.

## 11. Screens

```
 Home --> Game --> Win card --> next / replay / home
  |-> Level map -> Game
  |-> Garden        Settings: sheet, from Home and Game
```
Game: header (level, coins, restart, settings), board, tools (undo, hint, shuffle, add hedge).
The level map builds only the visible rows. `BoardLayout` is a pure function: it tries every row count and keeps the one giving the largest pens.

## 12. Assets

See `ASSETS.md`. All art is produced by `tool/art/generate_art.py`, audio by `tool/audio/generate_audio.py`.
One master sheep function draws every colour and pose, which is what guarantees consistency.

## 13. Tests

Unit: rules, completion, undo, solver, generator, all 2000 levels, controller concurrency, persistence, layout.
Widget: game screen played through to a win, sheep, hedge, several screen sizes.
Integration: the real app on a device, with real storage and audio, including a relaunch.
