# MCP Rogue

A roguelike dungeon crawler where an AI plays the hero through the [Model Context Protocol](https://modelcontextprotocol.io/). Built with Ruby on Rails 8 as a live demo for the talk **"Make a game with Ruby and Model Context Protocol"** at Ruby Community Conference (March 2026).

The game runs on a 16x16 grid with fog of war, combat, items, locked doors, and a dragon boss. An LLM connects to the Rails app via MCP, receives game state through 12 tool endpoints, and makes decisions autonomously while the audience watches in real-time.

## How It Works

```
LLM (OpenAI/Gemini) <--MCP--> Rails App (MCP Server) <--Turbo Streams--> Browser (SVG Board)
```

The Rails app exposes MCP tools like `move`, `attack`, `pick_up`, `open_door`, etc. The AI agent connects as an MCP client, explores the dungeon, fights monsters, collects keys, and tries to reach the exit. The browser shows the game live via Turbo Streams.

## Setup

Requires Ruby 3.4+ and an OpenAI API key.

```bash
bundle install
rails db:prepare
```

Set your API key:

```bash
export OPENAI_API_KEY=your_key_here
```

## Running

Start the server:

```bash
bin/dev
```

Open `http://localhost:3000`, click **Start Game**, then **Start Agent** to watch the AI play.

## Running Tests

```bash
rails test
```

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.

### Third-Party Licenses

Files in `.claude/agents/`, `.claude/commands/`, and `hack/` are derived from [HumanLayer](https://github.com/humanlayer/humanlayer) by HumanLayer, Inc. and contributors, licensed under the **Apache License, Version 2.0**. You may obtain a copy of the license at: https://www.apache.org/licenses/LICENSE-2.0

The MCP server functionality is built on top of [mcp-on-rails](https://github.com/pstrzalk/mcp-on-rails), a Rails template for the [Ruby MCP SDK](https://github.com/modelcontextprotocol/ruby-sdk).
