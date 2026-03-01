# CLAUDE.md

## Project Overview

This is a Ruby on Rails 8 application for a conference lightning talk demo: "Make a game with Ruby and Model Context Protocol".

It's a roguelike dungeon crawler on a 16x16 grid where an AI (LLM via OpenAI) plays as the hero, controlling the character through MCP tools. The audience watches the game unfold in real-time via SVG rendering and Turbo Streams.

The project author is an experienced Rails developer and CTO. Write clean, idiomatic Ruby/Rails code. No over-engineering, no unnecessary abstractions. Service objects where appropriate. Standard Rails conventions.

## Tech Stack

- Ruby on Rails 8 (with Tailwind CSS)
- SQLite (default Rails 8 database)
- MCP Server: Rails app exposes MCP endpoint via the `mcp` gem (~> 0.7.1), bootstrapped with the [mcp-on-rails](https://github.com/pstrzalk/mcp-on-rails) Rails template. No OAuth flow (not needed for this app). The template provides `McpController`, MCP initializer, tool/prompt generators, and conventional `app/tools/` + `app/prompts/` directories.
- MCP Client: `ruby-mcp-client` gem
- LLM: OpenAI gpt-5-mini (API key in OPENAI_API_KEY env var)
- Frontend: Rails views + Turbo Streams + inline SVG
- Real-time: Turbo Streams via ActionCable

## Writing Style

- Never use em-dashes in any text, comments, or UI copy
- Use simple dashes or rewrite sentences instead

---

## Game Domain Specification

### Map

- 16x16 grid (256 tiles), hand-designed (deterministic, repeatable for demo)
- Tile types: `floor`, `wall`, `door`, `entrance`, `exit`, `shrine`
- Entrance: bottom-left area. Exit: bottom-right (behind boss).

### Fog of War

Three visibility states per tile:

- `hidden` - never seen (black)
- `explored` - previously seen but out of range (dimmed, shows terrain but not current monster/item state)
- `visible` - within current line of sight (full brightness)

Vision radius: 3 tiles (Manhattan distance). Walls block line of sight.

### Hero (Player Character)

Base stats at Level 1:

| Stat | Value |
|------|-------|
| HP / Max HP | 100 / 100 |
| ATK | 10 |
| DEF | 5 |
| Level | 1 |
| XP | 0 |

Equipment slots: `weapon`, `armor`, `accessory`
Inventory: max 6 slots (keys, potions, scrolls)

Leveling: every 50 XP = level up. Per level: Max HP +20, HP restored to max, ATK +2, DEF +1.

### Items

#### Key Items (consumed on use, open specific doors)

| Item | Opens | Location |
|------|-------|----------|
| Iron Key | Iron Door (Zone 1 -> Zone 2) | Zone 1 (after Skeleton) |
| Crystal Key | Crystal Door (Zone 2 -> Zone 3) | Zone 2 (after Goblins) |
| Fire Scroll | Fire Seal (Zone 3 -> Side area) | Zone 3 (Fire Elemental drop, 100%) |
| Shadow Rune | Shadow Gate (Zone 3 -> Boss room) | Zone 3 (Shadow Wraith drop, 100%) |

#### Equipment

| Item | Slot | Effect | Location |
|------|------|--------|----------|
| Rusty Sword | weapon | ATK +3 | Zone 1, on floor |
| Steel Blade | weapon | ATK +8 | Zone 2, behind Crystal Door |
| Flame Sword | weapon | ATK +12 | Side area (optional) |
| Leather Armor | armor | DEF +3 | Zone 1, Skeleton drop (50%) |
| Chain Mail | armor | DEF +7 | Zone 3, on floor |
| Amulet of Sight | accessory | Vision radius +1 (to 4) | Zone 2, hidden corner |
| Ring of Strength | accessory | ATK +5 | Side area (optional) |

#### Consumables

| Item | Effect | Location |
|------|--------|----------|
| Health Potion | +30 HP | Zone 1 (x2), Zone 2 (x1) |
| Greater Health Potion | +60 HP | Zone 3 (x1), Side area (x2) |
| Strength Elixir | ATK +3 for 5 turns | Zone 3 (x1) |

### Monsters

Stationary (don't move). Each is a unique instance. Dead = removed permanently.

| Monster | HP | ATK | DEF | XP | Drop | Zone | Count |
|---------|----|-----|-----|----|------|------|-------|
| Rat | 15 | 4 | 1 | 10 | - | 1 | 3 |
| Skeleton | 30 | 8 | 3 | 25 | Leather Armor (50%) | 1 | 2 |
| Goblin | 25 | 10 | 4 | 30 | Health Potion (40%) | 2 | 3 |
| Dark Knight | 50 | 15 | 8 | 60 | - | 3 | 2 |
| Fire Elemental | 40 | 18 | 5 | 50 | Fire Scroll (100%) | 3 | 1 |
| Shadow Wraith | 45 | 14 | 10 | 55 | Shadow Rune (100%) | 3 | 1 |
| Dragon (Boss) | 120 | 25 | 12 | 200 | - | Boss | 1 |

### Combat System

Damage formula: `damage = attacker_ATK + equipment_bonus - defender_DEF` (minimum 1)

Turn flow when AI calls `attack`:
1. Hero attacks monster (damage formula)
2. Monster counterattacks if alive (damage formula)
3. Check for death

Combat starts when hero moves onto a monster's tile. While in combat, hero cannot move (only attack/use_item/flee).

Alternative combat actions:
- `use_item(item_name)` - use potion instead of attacking (monster still counterattacks)
- `flee` - 50% success chance. Fail = monster attacks. Success = hero returns to previous tile.

After killing a monster: XP gained, possible item drop, monster removed from map.

### Healing Shrines

3 shrines on the map. Full HP restore. Cooldown: 20 AI moves (global counter, not per shrine).

| Shrine | Location | Purpose |
|--------|----------|---------|
| Shrine of Dawn | Zone 1/2 border | Recovery after early fights |
| Shrine of Light | Zone 3 center | Recovery in hardest exploration zone |
| Shrine of Valor | Boss room entrance | Guaranteed full HP before boss |

Activation: AI stands on shrine tile and calls `use_shrine`. Shrine glows when ready, dims when on cooldown.

### Doors

Doors block passage and line of sight. Each requires a specific key item (consumed on use).

| Door | Requires | Connects |
|------|----------|----------|
| Iron Door | Iron Key | Zone 1 -> Zone 2 |
| Crystal Door | Crystal Key | Zone 2 -> Zone 3 |
| Fire Seal | Fire Scroll | Zone 3 -> Side area |
| Shadow Gate | Shadow Rune | Zone 3 -> Boss room |

### Win/Lose Conditions

- **Win**: Defeat Dragon boss AND step on `exit` tile
- **Lose**: Hero HP reaches 0

---

## Map Design

### Zone Layout (conceptual)

```
+-------+-------+
| Zone 1| Zone 2|  (top half = Zones 1-2, left side)
| Start |       |
+---+---+-------+
    |   Zone 3  |  (right side, large)
    |           |
+---+---+-------+
| Side  | Boss  |
| area  | room  |
+-------+--+Exit+
```

### Zones

**Zone 1 (starting area)**: 3x Rat, 2x Skeleton, Rusty Sword (floor), 2x Health Potion, Iron Key. Shrine of Dawn at border.

**Zone 2**: 3x Goblin, Leather Armor (floor), Health Potion, Amulet of Sight (hidden corner), Crystal Key. Iron Door entry from Zone 1.

**Zone 3 (largest zone)**: 2x Dark Knight, Fire Elemental, Shadow Wraith, Steel Blade (floor), Chain Mail (floor), Greater Health Potion, Strength Elixir. Shrine of Light in center. Fire Seal to Side area, Shadow Gate to Boss room.

**Side area (optional, reward zone)**: No monsters. Flame Sword, Ring of Strength, 2x Greater Health Potion. Requires Fire Scroll to enter.

**Boss room**: Dragon guarding exit. Shrine of Valor at entrance.

### Critical Path

Entrance -> Rusty Sword -> kill Rats/Skeletons -> Iron Key -> Iron Door -> kill Goblins -> Crystal Key -> Crystal Door -> Chain Mail + Steel Blade -> kill Dark Knights -> Shadow Wraith (Shadow Rune) -> Shadow Gate -> Shrine of Valor -> Dragon -> Exit

### Optimal Path

Critical path + Fire Elemental (Fire Scroll) -> Fire Seal -> Side area (Flame Sword, Ring of Strength, Greater Health Potions) -> back to Shadow Gate -> boss

---

## Combat Balance (verified math)

### Zone 1: Hero (ATK 13, DEF 5) with Rusty Sword

- vs Rat (HP 15, ATK 4, DEF 1): 12 dmg/hit, 2 hits to kill. Takes 1 HP total.
- vs Skeleton (HP 30, ATK 8, DEF 3): 10 dmg/hit, 3 hits to kill. Takes 6 HP total.
- Zone total: ~11 HP lost, 80 XP -> Level 2 (HP 120, ATK 12, DEF 6)

### Zone 2: Hero Lv2 (ATK 15, DEF 9) with Rusty Sword + Leather Armor

- vs Goblin (HP 25, ATK 10, DEF 4): 11 dmg/hit, 3 hits to kill. Takes 2 HP total.
- Zone total: ~6 HP lost, +90 XP = 170 -> Level 3 (HP 140, ATK 14, DEF 7). Gets Steel Blade.

### Zone 3: Hero Lv3 (ATK 22, DEF 14) with Steel Blade + Chain Mail

- vs Dark Knight (HP 50, ATK 15, DEF 8): 14 dmg/hit, 4 hits. Takes 3 HP.
- vs Fire Elemental (HP 40, ATK 18, DEF 5): 17 dmg/hit, 3 hits. Takes 8 HP.
- vs Shadow Wraith (HP 45, ATK 14, DEF 10): 12 dmg/hit, 4 hits. Takes 3 HP.
- Zone total: ~29 HP lost, +225 XP = 395 -> Level 5 (HP 180, ATK 18, DEF 9)

### Boss: Hero Lv5 (ATK 26, DEF 16) with Steel Blade + Chain Mail

- vs Dragon (HP 120, ATK 25, DEF 12): 14 dmg/hit, 9 hits. Takes 72 HP.
- Hero has 180 HP. Wins with 108 HP to spare.

### Boss (optimal): Hero Lv5 (ATK 35, DEF 16) with Flame Sword + Chain Mail + Ring

- vs Dragon: 23 dmg/hit, 6 hits. Takes 45 HP. Dominant victory.

---

## MCP Tools (12 total)

These are the tools the MCP server exposes. Each returns narrative-style text responses (not raw JSON).

### Exploration
1. **`look_around`** - no params. Returns visible tiles, monsters, items, doors, shrines within vision radius.
2. **`move(direction)`** - direction: "north"/"south"/"east"/"west". Moves hero 1 tile. Returns new position + auto look_around. Moving onto a monster tile initiates combat.

### Combat
3. **`attack`** - no params. Requires active combat. Resolves one round. Returns damage dealt/received, HP status, drops.
4. **`flee`** - no params. Requires active combat. 50% success. Returns outcome.

### Items
5. **`pick_up(item_name)`** - pick up item from current tile. Returns confirmation + inventory.
6. **`use_item(item_name)`** - use consumable from inventory. Works in and out of combat. In combat: replaces attack (monster still hits back).
7. **`equip(item_name)`** - equip weapon/armor/accessory from inventory. Only works outside combat. Previous item returns to inventory.

### Interaction
8. **`open_door(direction)`** - open door in given direction. Consumes required key item. Returns success or "requires X" message.
9. **`use_shrine`** - must be standing on shrine. Restores full HP. 20-move cooldown.

### Information
10. **`check_stats`** - full stats, equipment, inventory, position, level, XP.
11. **`check_map`** - text mini-map of explored/visible tiles. Hidden = "?". Hero position marked.
12. **`get_game_log(last_n)`** - last N log entries (default 10). Helps AI remember what it did.

---

## Architecture

### Models (ActiveRecord + SQLite)

```
Game
  - status: enum (in_progress, won, lost)
  - turn_count: integer
  - shrine_cooldown: integer
  has_one :hero
  has_many :tiles
  has_many :monsters
  has_many :items
  has_many :game_logs

Hero
  - game_id, x, y, hp, max_hp, base_atk, base_def
  - level, xp
  - weapon_id, armor_id, accessory_id (references Item)
  - in_combat: boolean
  - previous_x, previous_y (for flee)

Tile
  - game_id, x, y
  - tile_type: enum (floor, wall, door, entrance, exit, shrine)
  - visibility: enum (hidden, explored, visible)
  - door_key_item: string (nullable)
  - door_open: boolean (default false)

Monster
  - game_id, x, y
  - monster_type: string
  - hp, max_hp, atk, def: integer
  - xp_reward: integer
  - drop_item: string (nullable)
  - drop_chance: float
  - alive: boolean (default true)

Item
  - game_id
  - name: string
  - item_type: enum (weapon, armor, accessory, consumable, key_item)
  - effect_type: string (e.g., "atk_bonus", "def_bonus", "heal", "vision_bonus")
  - effect_value: integer
  - x, y: integer (nullable, nil = in inventory or equipped)
  - picked_up: boolean (default false)
  - used: boolean (default false)

GameLog
  - game_id, turn: integer
  - action: string
  - result: text
  - created_at: datetime
```

### Service Objects (app/services/game/)

```
Game::Setup          - creates game with hand-designed map, monsters, items
Game::MoveService    - handles movement, fog update, combat trigger
Game::CombatService  - resolves combat rounds, XP, leveling, drops
Game::ItemService    - pick_up, equip, use_item
Game::DoorService    - open doors, check keys
Game::ShrineService  - healing, cooldown tracking
Game::FogService     - recalculates visibility after each move (Manhattan distance + LOS)
Game::StateQuery     - generates narrative text for AI (look_around, check_stats, check_map, game_log)
```

### MCP Server

The Rails app exposes an MCP endpoint (SSE transport). Each tool call maps to the appropriate service object. The MCP server reads from and writes to the database.

### AI Agent

Background process (or threaded) that runs the game loop:

1. Initialize MCP client connected to the local MCP server
2. Send system prompt to OpenAI with tool definitions
3. Loop: LLM chooses tool -> MCP client calls tool -> result back to LLM -> Turbo Stream broadcasts new state
4. Loop ends when game status is won or lost

### Frontend

- SVG board (16x16 grid) with sprites for hero, monsters, items, doors, shrines, walls
- Fog of war as SVG overlays (opacity-based)
- Turbo Streams update: board, hero stats panel, game log panel
- Tailwind CSS for layout (board left, panels right)
- Start Game / Reset buttons

### System Prompt for AI

```
You are a brave hero trapped in a dark dungeon. To escape, you must:
1. Explore the dungeon (16x16 grid). You can only see 3 tiles around you.
2. Defeat monsters to gain XP and level up.
3. Collect keys and scrolls to unlock doors leading deeper.
4. Find better weapons and armor to prepare for tougher enemies.
5. Defeat the Dragon boss guarding the exit.

COMBAT RULES:
- Walk into a monster to start combat. Then use 'attack' repeatedly.
- Damage = your ATK - enemy DEF (minimum 1). Enemy hits back each round.
- You can 'flee' (50% chance) or 'use_item' (e.g., Health Potion) during combat.
- Equipping gear is only possible outside of combat.

HEALING SHRINES:
- Step on a shrine and use 'use_shrine' to fully restore HP.
- Shrines recharge every 20 moves. Plan your healing wisely.

STRATEGY:
- Always pick up items you find. Equip better gear immediately.
- Fight weaker monsters first to level up before taking on stronger ones.
- Use 'check_stats' to monitor your condition.
- Use 'check_map' to see where you've been.
- Retreat to a shrine if HP drops below 30%.
- Before the boss: make sure you have the best gear and full HP.
- Use 'get_game_log' if you lose track of what you've done.

Be methodical. Explore every room. Don't leave loot behind. Good luck, hero.
```

---

## Implementation Order

1. Models + migrations
2. Game::Setup (hand-designed map with all entities)
3. Game::FogService (visibility calculation)
4. Game::MoveService (movement + fog update)
5. Game::CombatService (attack, flee, damage, XP, leveling, drops)
6. Game::ItemService (pick_up, equip, use_item)
7. Game::DoorService (open_door)
8. Game::ShrineService (use_shrine, cooldown)
9. Game::StateQuery (look_around, check_stats, check_map, game_log)
10. MCP Server (SSE endpoint, 12 tools)
11. SVG board rendering (static first, then with fog)
12. Turbo Streams (live updates)
13. AI Agent loop (OpenAI + ruby-mcp-client)
14. GameController (start, reset, observe)
15. Polish: animations, visual effects, panel layout

## Presentation Plan (10 min + 5 min Q&A)

- 0:00-2:00 - Intro: "What if AI played a roguelike through MCP?"
- 2:00-4:00 - Code walkthrough: MCP tools definition, game engine, agent loop
- 4:00-9:00 - Live demo: AI plays the game in real-time
- 9:00-10:00 - Closing: "If AI can play a dungeon crawler through MCP, imagine what it can do with your business logic."
