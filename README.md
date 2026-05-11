# Liukanshan 2D Parkour

Godot 4.6 project with a start screen, level select screen, and the first parkour level.

## Structure

- `scenes/main/` - start screen and level select screen.
- `scenes/level_host/` - runtime host and HUD.
- `scenes/modes/snail_chase/` - first parkour level.
- `scripts/core/game_state.gd` - autoload singleton containing the single level entry.
- `scripts/modes/mini_game_mode.gd` - base class for the level runtime.
