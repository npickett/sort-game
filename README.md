# Sort Game

A mobile sorting puzzle game built with Godot 4.

## Gameplay

- You are presented with a set of items in random order
- Drag and drop items to arrange them in the correct order
- Press **Check** to verify your solution
- Use **Hint** to reveal the correct item for a specific position (costs points)
- Complete rounds to earn points and progress

## Features

- Configurable number of items (3-10)
- Drag-and-drop sorting
- Hint system (3 per round)
- Score tracking with bonuses for unused hints
- Round progression
- Mobile-optimized (720x1280 portrait)

## Requirements

- Godot 4.2 or higher

## Running the Game

1. Open Godot 4
2. Import the project (`project.godot`)
3. Press F5 to run

### Linux (Flatpak)

```bash
flatpak run org.godotengine.Godot ~/projects/sort-game/project.godot
```

## Project Structure

```
sort-game/
├── project.godot           # Project configuration
├── icon.svg                # App icon
├── scenes/
│   ├── main.tscn          # Main menu
│   ├── game.tscn          # Game scene
│   └── sortable_item.tscn # Draggable item component
├── scripts/
│   ├── game_manager.gd    # Global game state (autoload)
│   ├── main.gd            # Menu logic
│   ├── game.gd            # Game logic
│   └── sortable_item.gd   # Drag-and-drop behavior
└── assets/                # Images, sounds (empty)
```

## Controls

- **Drag**: Click and hold an item, then move to reorder
- **Hint**: Tap to select a position and reveal the correct item
- **Check**: Verify if your ordering is correct
- **Menu**: Return to main menu

## License

MIT
