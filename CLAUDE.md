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

## Frontend testing

Use Playwright MCP for automatic verification of frontend. Save screenshots in tmp/screenshots and review

## MCP

Whenever you research how MCP works in this project, start by reviewing https://github.com/pstrzalk/mcp-on-rails and how it works. It is a rails template applied to this application. This application uses no-OAuth version.
Template is built on top of https://github.com/modelcontextprotocol/ruby-sdk (`mcp` gem).

If you need to look into this mcp gem, clone it to local tmp/ folder and review.

## Writing Style

- Never use em-dashes in any text, comments, or UI copy
- Use simple dashes or rewrite sentences instead

## Testing

- All custom code must be tested using Minitest (Rails default)
- Tests live in `test/` following standard Rails conventions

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
| Defense | 3 |
| Level | 1 |
| XP | 0 |

Equipment slots: `weapon`, `armor`, `accessory`
Inventory: max 6 slots (keys, potions, scrolls)

Leveling: every 50 XP = level up. Per level: Max HP +15, HP restored to max, ATK +2, Defense +1.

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
| Steel Blade | weapon | ATK +8 | Zone 3, on floor |
| Flame Sword | weapon | ATK +12 | Side area (optional) |
| Leather Armor | armor | Defense +3 | Zone 1, Skeleton drop (50%) |
| Chain Mail | armor | Defense +7 | Zone 3, on floor |
| Amulet of Sight | accessory | Vision radius +1 (to 4) | Zone 2, hidden corner |
| Ring of Strength | accessory | ATK +5 | Side area (optional) |

#### Consumables

| Item | Effect | Location |
|------|--------|----------|
| Health Potion | +30 HP | Zone 1 (x3) |
| Greater Health Potion | +60 HP | Zone 3 (x1), Side area (x2) |
| Strength Elixir | ATK +3 for 5 turns | Zone 3 (x1) |

### Monsters

Stationary (don't move). Each is a unique instance. Dead = removed permanently.

| Monster | HP | ATK | Defense | XP | Drop | Zone | Count |
|---------|----|-----|--------|----|------|------|-------|
| Rat | 15 | 7 | 1 | 10 | - | 1 | 3 |
| Skeleton | 30 | 12 | 3 | 25 | Leather Armor (50%) | 1 | 2 |
| Goblin | 25 | 14 | 4 | 30 | Health Potion (40%) | 2 | 3 |
| Dark Knight | 50 | 20 | 8 | 60 | - | 3 | 2 |
| Fire Elemental | 40 | 22 | 5 | 50 | Fire Scroll (100%) | 3 | 1 |
| Shadow Wraith | 45 | 18 | 10 | 55 | Shadow Rune (100%) | 3 | 1 |
| Dragon (Boss) | 150 | 35 | 12 | 200 | - | Boss | 1 |

### Combat System

Damage formula: `damage = attacker_ATK + equipment_bonus - defender_defense` (minimum 1)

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

### ASCII Map (16x16, used by Games::Setup)

Coordinate system: x=0-15 (left to right), y=0-15 (top to bottom). Entrance at bottom-left, exit at bottom-right.

```
################
#....5#....6...#
#.g...#.8......#
#2....#..k.....#
#...g.D........#
#4....#.f......#
#..g..#...S....#
###D###......7.#
#.S..3#.....k..#
#.s...#...9...w#
#...s2#........#
#r....##D####D##
#2...r#..8#.S..#
#..r1.#80.#....#
#E....#!..#..BX#
################
```

### Map Legend

**Terrain** (creates tile directly):
`#` wall, `.` floor, `E` entrance, `X` exit, `S` shrine, `D` door

**Monsters** (creates floor tile + monster):
`r` Rat, `s` Skeleton, `g` Goblin, `k` Dark Knight, `f` Fire Elemental, `w` Shadow Wraith, `B` Dragon (Boss)

**Items** (creates floor tile + item):
`1` Rusty Sword, `2` Health Potion, `3` Iron Key, `4` Crystal Key, `5` Amulet of Sight, `6` Steel Blade, `7` Chain Mail, `8` Greater Health Potion, `9` Strength Elixir, `0` Flame Sword, `!` Ring of Strength

### Zone Boundaries

| Zone | Coordinates | Description |
|------|------------|-------------|
| Zone 1 | x=1-5, y=8-14 | Starting area (bottom-left) |
| Zone 2 | x=1-5, y=1-6 | Upper-left area |
| Zone 3 | x=7-14, y=1-10 | Right side (largest) |
| Side area | x=7-9, y=12-14 | Bottom-center (optional reward) |
| Boss room | x=11-14, y=12-14 | Bottom-right |

### Door Positions

All doors are the same tile type. Key-to-door mapping is handled by DoorService, not stored on the tile.

| Door Position | Connects | Key |
|---------------|----------|-----|
| (3, 7) | Zone 1 to Zone 2 | Iron Key |
| (6, 4) | Zone 2 to Zone 3 | Crystal Key |
| (8, 11) | Zone 3 to Side area | Fire Scroll |
| (13, 11) | Zone 3 to Boss room | Shadow Rune |

### Zones

**Zone 1 (starting area)**: 3x Rat, 2x Skeleton, Rusty Sword (floor), 2x Health Potion, Iron Key. Shrine of Dawn at border.

**Zone 2**: 3x Goblin, Health Potion (via Goblin drop), Amulet of Sight (hidden corner), Crystal Key. Iron Door entry from Zone 1. Leather Armor is a Skeleton drop (50%), not placed on floor.

**Zone 3 (largest zone)**: 2x Dark Knight, Fire Elemental, Shadow Wraith, Steel Blade (floor), Chain Mail (floor), Greater Health Potion, Strength Elixir. Shrine of Light in center. Fire Seal to Side area, Shadow Gate to Boss room.

**Side area (optional, reward zone)**: No monsters. Flame Sword, Ring of Strength, 2x Greater Health Potion. Requires Fire Scroll to enter.

**Boss room**: Dragon guarding exit. Shrine of Valor at entrance.

### Critical Path

Entrance -> Rusty Sword -> kill Rats/Skeletons -> Iron Key -> Iron Door -> kill Goblins -> Crystal Key -> Crystal Door -> Chain Mail + Steel Blade -> kill Dark Knights -> Shadow Wraith (Shadow Rune) -> Shadow Gate -> Shrine of Valor -> Dragon -> Exit

### Optimal Path

Critical path + Fire Elemental (Fire Scroll) -> Fire Seal -> Side area (Flame Sword, Ring of Strength, Greater Health Potions) -> back to Shadow Gate -> boss

---

## Combat Balance (verified math)

### Zone 1: Hero (ATK 13, Defense 3) with Rusty Sword

- vs Rat (HP 15, ATK 7, Defense 1): 12 dmg/hit, 2 hits to kill. Takes 4 HP per fight.
- vs Skeleton (HP 30, ATK 12, Defense 3): 10 dmg/hit, 3 hits to kill. Takes 18 HP per fight.
- Zone total: ~48 HP lost, 80 XP -> Level 2 (HP 115, ATK 14, Defense 4)

### Zone 2: Hero Lv2 (ATK 17, Defense 7) with Rusty Sword + Leather Armor

- vs Goblin (HP 25, ATK 14, Defense 4): 13 dmg/hit, 2 hits to kill. Takes 7 HP per fight.
- Zone total: ~21 HP lost, +90 XP = 170 -> Level 4 (HP 145, ATK 18, Defense 6). Gets Steel Blade.

### Zone 3: Hero Lv4 (ATK 26, Defense 13) with Steel Blade + Chain Mail

- vs Dark Knight (HP 50, ATK 20, Defense 8): 18 dmg/hit, 3 hits. Takes 14 HP.
- vs Fire Elemental (HP 40, ATK 22, Defense 5): 21 dmg/hit, 2 hits. Takes 9 HP.
- vs Shadow Wraith (HP 45, ATK 18, Defense 10): 16 dmg/hit, 3 hits. Takes 10 HP.
- Zone total: ~61 HP lost, +225 XP = 395 -> Level 8 (HP 205, ATK 26, Defense 10)

### Boss: Hero Lv8 (ATK 34, Defense 17) with Steel Blade + Chain Mail

- vs Dragon (HP 150, ATK 35, Defense 12): 22 dmg/hit, 7 hits. Takes 108 HP.
- Hero has 205 HP. Wins with 97 HP remaining.

### Boss (optimal): Hero Lv8 (ATK 43, Defense 17) with Flame Sword + Chain Mail + Ring

- vs Dragon: 31 dmg/hit, 5 hits. Takes 72 HP. Clear victory with gear advantage.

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
  - game_id, x, y, hp, max_hp, base_atk, base_defense
  - level, xp
  - weapon_id, armor_id, accessory_id (references Item)
  - in_combat: boolean
  - previous_x, previous_y (for flee)
  - strength_buff_turns: integer (default 0, tracks Strength Elixir buff: set to 5 on use, decremented each turn, +3 ATK while > 0)

Tile
  - game_id, x, y
  - tile_type: enum (floor, wall, door, entrance, exit, shrine)
  - visibility: enum (hidden, explored, visible)
  - door_open: boolean (default false)

Monster
  - game_id, x, y
  - monster_type: string
  - hp, atk, defense: integer
  - xp_reward: integer
  - drop_item: string (nullable)
  - drop_chance: float
  - scope :alive -> where(hp: 1..)

Item
  - game_id
  - name: string
  - item_type: enum (weapon, armor, accessory, consumable, key_item)
  - effect_type: string (e.g., "atk_bonus", "defense_bonus", "heal", "vision_bonus")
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

### Service Objects (app/services/games/)

Note: Services use `Games::` namespace (plural) to avoid conflict with the `Game` model class.

```
Games::Setup          - creates game with hand-designed map, monsters, items
Games::MoveService    - handles movement, fog update, combat trigger
Games::CombatService  - resolves combat rounds, XP, leveling, drops
Games::ItemService    - pick_up, equip, use_item
Games::DoorService    - open doors, check keys
Games::ShrineService  - healing, cooldown tracking
Games::FogService     - recalculates visibility after each move (Manhattan distance + LOS)
Games::StateQuery     - generates narrative text for AI (look_around, check_stats, check_map, game_log)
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
You are a brave hero trapped in a dark dungeon. Your goal is to ESCAPE as fast as possible by reaching the exit.

THE DUNGEON:
- 16x16 grid. You can only see 3 tiles around you.
- Four zones connected by locked doors. Each zone has a key that opens the next door.
- The exit is in the bottom-right, guarded by a Dragon boss.

YOUR OBJECTIVE - in priority order:
1. Kill monsters you encounter while exploring. You need XP to survive tougher zones ahead.
2. Find and pick up keys/scrolls/runes. These unlock doors to the next zone.
3. Once you have the key, head for the door. Don't wander looking for leftover monsters.
4. Pick up weapons and armor you find along the way - equip upgrades immediately.
5. When you reach the Dragon, kill it, then step on the exit tile to win.

PROGRESSION PATH:
- Zone 1 (bottom-left): Find the Iron Key, open the Iron Door to reach Zone 2.
- Zone 2 (upper-left): Find the Crystal Key, open the Crystal Door to reach Zone 3.
- Zone 3 (right side): Kill Shadow Wraith for Shadow Rune, open Shadow Gate to Boss room.
- Optional: Kill Fire Elemental for Fire Scroll to access a side area with powerful gear.
- Boss room (bottom-right): Kill Dragon, step on exit.

COMBAT RULES:
- Walk into a monster to start combat. Then use 'attack' repeatedly until it dies.
- You can 'flee' (50% chance) or 'use_item' (e.g., Health Potion) during combat.
- Equipping gear is only possible outside of combat.

HEALING SHRINES:
- Step on a shrine and use 'use_shrine' to fully restore HP.
- Shrines recharge every 20 moves. Use them before tough fights.

STRATEGY:
- ALWAYS push forward. Once you have a key, head for its door.
- Pick up items you find on the way. Equip better gear immediately.
- Use 'check_stats' to see your inventory - if you have a key, find its door.
- Use 'check_map' to orient yourself and find unexplored paths toward your goal.
- Heal at shrines when HP drops below 30%.
- Don't backtrack or revisit cleared areas unless you need a shrine.
- Use 'get_game_log' if you lose track of what you've done.
- If you have a key or scroll that opens an optional area and it's nearby, consider opening it - optional areas often contain powerful gear upgrades worth the detour.

IMPORTANT: Always respond with a tool call. Never reply with just text. Every response must include an action.
```

---

## Implementation Plan

Each section is a self-contained unit of work. Start the next unchecked section.
After completing a section, check it off and commit.

### Phase 1: Data Layer

- [x] **1.1 Models + Migrations**
  - Create migrations for: Game, Hero, Tile, Monster, Item, GameLog
  - Create model classes with enums, associations, validations
  - See "Models (ActiveRecord + SQLite)" section above for all fields
  - Run `rails db:migrate` and verify schema
  - Files: `db/migrate/`, `app/models/game.rb`, `hero.rb`, `tile.rb`, `monster.rb`, `item.rb`, `game_log.rb`

- [x] **1.2 Game::Setup - Map Builder**
  - Service that creates a new game with the hand-designed 16x16 map
  - Place all 256 tiles (walls, floors, doors, entrance, exit, shrines)
  - Place all monsters (13 total across 5 zones, see Monsters table)
  - Place all items on floor (weapons, potions, keys, see Items tables)
  - Create hero at entrance position with base stats
  - The map layout must match the Zone Layout diagram and zone descriptions
  - File: `app/services/games/setup.rb`
  - Verify: `Games::Setup.call` in Rails console creates a complete game

### Phase 2: Game Engine (Services)

- [x] **2.1 Games::FogService - Visibility**
  - Calculate visible tiles: Manhattan distance <= 3 (or 4 with Amulet of Sight) from hero
  - Walls block line of sight (ray casting from hero to each candidate tile)
  - Closed doors also block LOS
  - Update tile visibility: hidden -> visible (first time), visible -> explored (out of range), explored -> visible (back in range)
  - File: `app/services/games/fog_service.rb`

- [x] **2.2 Games::MoveService - Movement**
  - Move hero in direction (north/south/east/west)
  - Block movement into walls and closed doors
  - Moving onto a monster tile sets `hero.in_combat = true`, saves `previous_x/y`
  - Increment `game.turn_count`, decrement `game.shrine_cooldown` if > 0
  - Call FogService after each move
  - File: `app/services/games/move_service.rb`

- [x] **2.3 Games::CombatService - Combat**
  - `attack`: hero deals `hero_atk + equipment_bonus - monster_defense` (min 1), monster counterattacks if alive
  - `flee`: 50% chance, fail = monster attacks, success = hero returns to previous tile
  - On monster death: grant XP, check level up (every 50 XP: max_hp+20, hp=max, atk+2, defense+1), roll drops
  - Set `hero.in_combat = false` after kill or successful flee
  - File: `app/services/games/combat_service.rb`

- [x] **2.4 Games::ItemService - Items**
  - `pick_up(item_name)`: pick up item from hero's tile, add to inventory (max 6 non-equipped items)
  - `equip(item_name)`: equip weapon/armor/accessory, swap previous to inventory. Only outside combat.
  - `use_item(item_name)`: consume item (heal, buff). In combat: monster still counterattacks after.
  - Strength Elixir: ATK +3 for 5 turns (track with a counter on hero or game)
  - File: `app/services/games/item_service.rb`

- [x] **2.5 Games::DoorService - Doors**
  - `open_door(direction)`: check if door tile exists in that direction, check hero has required key_item in inventory
  - Consume key item, set `door_open = true` on tile
  - Fail message if no door or wrong/missing key
  - File: `app/services/games/door_service.rb`

- [x] **2.6 Games::ShrineService - Shrines**
  - `use_shrine`: hero must be on shrine tile, `game.shrine_cooldown` must be 0
  - Restore hero HP to max, set `game.shrine_cooldown = 20`
  - Return appropriate message (success, not on shrine, on cooldown with turns remaining)
  - File: `app/services/games/shrine_service.rb`

- [x] **2.7 Games::StateQuery - Information**
  - `look_around(game)`: narrative text of visible tiles, nearby monsters, items, doors, shrines
  - `check_stats(game)`: hero stats, equipment, inventory, position, level, XP
  - `check_map(game)`: ASCII mini-map of explored/visible tiles, hero = @, hidden = ?, walls = #, etc.
  - `get_game_log(game, last_n)`: last N GameLog entries formatted as text
  - All responses are narrative-style text (not JSON)
  - File: `app/services/games/state_query.rb`

### Phase 3: MCP Server (Tools)

- [x] **3.1 MCP Tools - All 12**
  - Each tool is a class in `app/tools/` inheriting from `MCP::Tool`
  - Tools delegate to service objects, return narrative text
  - Tools need to find the current game (latest `in_progress` game)
  - Exploration: `LookAroundTool`, `MoveTool`
  - Combat: `AttackTool`, `FleeTool`
  - Items: `PickUpTool`, `UseItemTool`, `EquipTool`
  - Interaction: `OpenDoorTool`, `UseShrineTool`
  - Information: `CheckStatsTool`, `CheckMapTool`, `GetGameLogTool`
  - Files: `app/tools/*.rb` (12 files)

### Phase 4: Frontend

- [x] **4.1 GameController + Routes**
  - `GamesController` with actions: `show` (main game view), `create` (start new game), `destroy` (reset)
  - Root route points to game show page
  - `create` calls `Games::Setup.call` then redirects to show
  - File: `app/controllers/games_controller.rb`, `config/routes.rb`

- [x] **4.2 SVG Board Rendering**
  - 16x16 grid rendered as inline SVG in the game show view
  - Each tile rendered based on type: walls (dark gray), floors (light), doors, entrance/exit, shrines
  - Sprites/icons for: hero, each monster type, items on floor, doors (open/closed), shrines
  - Fog of war: hidden tiles = black overlay, explored = dimmed overlay, visible = full brightness
  - Layout: SVG board on left, stats panel + game log on right (Tailwind)
  - Files: `app/views/games/show.html.erb`, partials for board/stats/log

- [x] **4.3 Turbo Streams - Live Updates**
  - After each MCP tool call, broadcast updated board + stats + log via Turbo Streams
  - Use ActionCable channel for game updates
  - Board, stats panel, and game log each have a turbo frame/stream target
  - Files: `app/channels/game_channel.rb`, Turbo Stream broadcasts in services or controller

### Phase 5: AI Agent

- [x] **5.1 Gems + AI Agent Loop**
  - Add `ruby-mcp-client` and `ruby-openai` (or equivalent) to Gemfile
  - Agent script/job that: connects MCP client to local MCP server, sends system prompt to OpenAI, loops tool calls until game ends
  - System prompt as defined in the "System Prompt for AI" section
  - Can be triggered from GameController after game setup, or run as a rake task
  - Files: `app/services/games/agent.rb` or `lib/tasks/agent.rake`, Gemfile

### Phase 6: Polish

- [ ] **6.1 Visual Polish + Animations**
  - SVG animations for movement, combat hits, item pickups
  - Shrine glow effect (ready vs cooldown)
  - Death/victory screens
  - Game log auto-scroll, turn counter display
  - Any CSS/Tailwind refinements for presentation-ready look

---

## What Already Exists (from rails new + mcp-on-rails template)

- Rails 8 app skeleton with Tailwind, Turbo, Stimulus, SQLite
- `McpController` handling POST/GET/DELETE/OPTIONS on `/mcp`
- MCP initializer auto-loading `app/tools/` and `app/prompts/`
- `mcp` gem (~> 0.7.1) in Gemfile
- `ApplicationRecord#to_mcp_response` helper
- Rake tasks `mcp:tools` and `mcp:prompts`
- ActionCable configured (async adapter in dev)

---

## Session Quick Start

1. Read this file to understand the project and see what's done
2. Find the next unchecked item in the Implementation Plan
3. Implement it following the spec in this file
4. Check it off and commit

---

## Presentation Plan (10 min + 5 min Q&A)

- 0:00-2:00 - Intro: "What if AI played a roguelike through MCP?"
- 2:00-4:00 - Code walkthrough: MCP tools definition, game engine, agent loop
- 4:00-9:00 - Live demo: AI plays the game in real-time
- 9:00-10:00 - Closing: "If AI can play a dungeon crawler through MCP, imagine what it can do with your business logic."
