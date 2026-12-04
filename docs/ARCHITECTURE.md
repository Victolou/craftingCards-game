# Crafting Cards — Architecture

## Current development phase

Phase 1: architecture and project foundation.

## Main folders

- `scripts/core/`: game state and high-level coordination.
- `scripts/data/`: reusable definitions for materials, recipes, and cards.
- `scripts/cards/`: runtime card instances and card-related behavior.
- `scripts/players/`: player state and hand management.
- `scripts/turns/`: turn flow (to be implemented).
- `scripts/crafting/`: recipe validation and crafting actions (to be implemented).
- `scripts/special_cards/`: enchantments and gold cards (to be implemented).
- `scripts/ai/`: opponent decision-making (to be implemented).
- `scripts/interface/`: UI scenes and scripts (to be implemented).
- `scenes/`: Godot scenes.
- `assets/`: visual and audio assets.

## Design rules represented in code

- One shared deck contains 39 cards.
- Both players have a maximum hand size of 10.
- There are six material definitions and nine recipes.
- Enchantment cards are linked to a recipe/object identifier.
- Scores are stored as integer half-points (`score_x2`) to avoid floating-point rounding.
- The initial game state has two players and a shuffled shared deck.

## Deliberately not implemented yet

- Drawing and discarding cards.
- Turn timers and automatic actions.
- Crafting and permanent material consumption.
- Enchantment resolution and object sacrifice.
- Gold-card effects.
- End-of-game and tie resolution.
- Local/online multiplayer and AI.

These systems will be added in their corresponding development phases after the remaining rule details have been finalized.
