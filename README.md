# Pixel Dungeon Runner

## Status

Work in Progress (WIP): core vertical slice is playable, and polish/content passes are ongoing.

A polished 2D top-down dungeon crawler prototype built in Godot 4 and GDScript for game-dev portfolio presentation.

## Overview

Pixel Dungeon Runner is a focused vertical slice that demonstrates complete gameplay architecture in a small scope: movement, enemy AI, combat, collision, health, loot, UI, state transitions, and local high-score persistence.

The project is intentionally scoped for finish quality over feature sprawl.

## Gameplay

You play a dungeon hero exploring connected room sections in a single handcrafted dungeon map.

Your goals are to:
- Defeat all enemies across the dungeon.
- Collect loot for score and survivability.
- Avoid damage and manage attack timing.
- Survive to clear the run.

Lose condition:
- Player health reaches 0.

Win condition:
- All spawned enemies are defeated.

## Features

### Core Gameplay
- Top-down 2D movement with acceleration and deceleration.
- Melee attack with cooldown and directional slash feedback.
- Optional dash/dodge with cooldown.
- Collision against dungeon walls and enemies.
- Health, damage intake, and invincibility frames.
- Hit feedback with flash and light camera shake.

### Enemy System
- Two enemy archetypes:
  - Slime (durable, slower chaser)
  - Bat (fragile, fast aggressor)
- State-machine driven behavior:
  - idle
  - wander
  - chase
  - attack
  - dead
- Contact-based enemy damage to player.

### Loot and Progression
- Coin loot for score gain.
- Health potion loot for healing.
- Manual pickup via interact key.
- Enemy death score and random loot drops.

### Dungeon and Rooms
- Multi-room dungeon layout in one map.
- Connected room sections with corridor openings.
- Linear room progression (Northwest -> Northeast -> South).
- Stage gates that open only after clearing the current room.
- Spawn markers for enemies and loot.
- Room name tracking for HUD context.

### UI and Game Flow
- Main Menu
- In-game HUD
  - health
  - score
  - enemies remaining
  - current room
  - current objective
  - current difficulty
  - attack cooldown bar
- Pause Menu (Esc)
- Game Over Screen
- Victory Screen
- Restart and menu return handling across all states.

### Save / High Score
- Local save data in Godot user storage.
- Tracks:
  - best score
  - best clear time (victory runs)

## Controls

- Move: WASD or Arrow Keys
- Attack: Left Mouse Button or Space
- Dash / Dodge: Shift
- Interact / Pick Up Loot: E
- Pause: Esc

## Screenshots / GIFs

Add media to the docs/screenshots folder and reference it here.

Suggested files:
- docs/screenshots/main-menu.png
- docs/screenshots/gameplay-room-1.png
- docs/screenshots/combat-and-loot.gif
- docs/screenshots/victory-screen.png

## Tech Stack

- Godot 4.x
- GDScript

## How to Run Locally

1. Install Godot 4.x.
  - Quick macOS option (Homebrew): brew install --cask godot
2. Clone this repository.
3. Open the project folder in Godot.
4. Run the main scene: res://scenes/Main.tscn.

### Optional Command-Line Run (if Godot CLI is installed)

From the project root:

```bash
godot4 --path .
```

or:

```bash
godot --path .
```

## How to Test

Use this quick manual verification pass for each new change:

1. Main menu appears with title and best score value.
2. Start Run enters gameplay and HUD is visible.
3. Movement works with WASD and arrow keys.
4. Attack works with left mouse and space.
5. Dash works with Shift and respects cooldown feel.
6. Loot can be picked up only when near it using E.
7. Taking enemy hits reduces HP, then invincibility frames prevent immediate repeated damage.
8. Enemy death reduces enemies-remaining counter and grants score.
9. Esc opens pause menu; Resume returns to gameplay; Restart and Main Menu work.
10. Clearing all enemies shows Victory screen with score and clear time.
11. Dying shows Game Over screen with final score.
12. Restart from Victory/Game Over starts a fresh run cleanly.
13. Best score persists after closing and reopening the game.
14. Best clear time persists after at least one victory.

### Save Data Location

The save file is written to Godot user storage as:

- user://save_data.json

On macOS, this typically resolves under your user Library/Application Support path for Godot.

## Project Structure

```text
res://
  scenes/
    Main.tscn
    MainMenu.tscn
    GameOver.tscn
    Victory.tscn
    player/
      Player.tscn
    enemies/
      Slime.tscn
      Bat.tscn
    loot/
      Coin.tscn
      HealthPotion.tscn
    ui/
      HUD.tscn
      PauseMenu.tscn
    levels/
      DungeonLevel.tscn

  scripts/
    player/
      player.gd
    enemies/
      enemy_base.gd
      slime.gd
      bat.gd
    loot/
      loot_base.gd
      coin.gd
      health_potion.gd
    ui/
      hud.gd
      pause_menu.gd
      main_menu.gd
      game_over.gd
      victory.gd
    levels/
      dungeon_level.gd
    managers/
      game_manager.gd
      save_manager.gd
      audio_manager.gd

  assets/
    sprites/
    audio/
    fonts/
```

## Technical Highlights

- Player controller:
  - Input-driven top-down movement with acceleration/deceleration.
  - Dash timing, invulnerability window, and camera hit feedback.
- Enemy AI state machine:
  - Shared enemy base with reusable state logic.
  - Specialized stat tuning in child enemy scripts.
- Combat system:
  - Melee hit detection through physics shape queries.
  - Cooldown gating and damage dispatch to enemies.
- Collision and damage handling:
  - Separate collision layers for player, enemies, and walls.
  - Invincibility frames prevent repeated contact burst damage.
- Loot system:
  - Interactable area-based collectibles.
  - Coin scoring and potion healing flows integrated with level signals.
- UI and game-state management:
  - Clean state transitions across menu, play, pause, game over, and victory.
  - Signal-driven data flow from level to HUD.
- Save/high-score system:
  - JSON-based local persistence in user:// storage.
  - Best score and fastest clear-time updates after runs.

## Future Improvements

- Procedural dungeon generation
- More enemy types
- Boss fights
- Inventory system
- Upgrade tree
- More weapons
- Controller support
- Sound and music content pass
- Particle effects and VFX polish
- Higher fidelity pixel art set
- Web export target

## Portfolio Purpose

This project is designed to demonstrate the ability to build a complete, playable 2D game prototype with:
- organized architecture
- modular gameplay systems
- enemy AI and combat logic
- UI and state management
- persistence and restart-safe game loop handling

It serves as a practical showcase of game programming fundamentals in a production-minded vertical slice.
