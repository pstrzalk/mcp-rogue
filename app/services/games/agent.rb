module Games
  class Agent
    MODEL = "gemini-2.5-flash"
    DELAY_BETWEEN_CALLS = 0.5
    MAX_RETRIES = 5
    MAX_TURNS = 500
    MAX_TEXT_REPLIES = 5

    SYSTEM_PROMPT = <<~PROMPT
      You are a brave hero trapped in a dark dungeon. Your goal is to ESCAPE as fast as possible by reaching the exit.

      THE DUNGEON:
      - 16x16 grid. You can only see 3 tiles around you.
      - Four zones connected by locked doors. Each zone has a key that opens the next door.
      - The exit is in the bottom-right, guarded by a Dragon boss.

      YOUR OBJECTIVE - in priority order:
      1. Kill monsters you encounter while exploring. You need XP to survive tougher zones ahead.
      2. Find and pick up keys/scrolls/runes. These unlock doors to the next zone.
      3. Pick up weapons and armor you find along the way - equip upgrades immediately.
      4. Step on the exit tile to win only if you killed the Dragon first.

      PROGRESSION PATH:
      - Kill enough smaller enemies to gain stats needed for the final combat with dragon.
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
      - Never use a shire when you are at full HP
      - Step on a shrine and use 'use_shrine' to fully restore HP.
      - Shrines recharge every 20 moves. Use them before tough fights.

      ITEMS:
      - ALWAYS go for items of types you don't own yet - collect and equip armor, weapon or accessory if you have none
      - ALWAYS go for items with better stats if you have a choice
      - COLLECT and EQUIP rings, they increse your stats

      STRATEGY:
      - ALWAYS push forward. Once you have a key, head for its door.
      - Pick up items you find on the way. Equip better gear immediately.
      - Use 'check_stats' to see your inventory - if you have a key, find its door.
      - Use 'check_map' to orient yourself and find unexplored paths toward your goal.
      - Heal at shrines only when HP drops below 30%.
      - Don't backtrack or revisit cleared areas unless you need a shrine.
      - Use 'get_game_log' if you lose track of what you've done.
      - If you have a key or scroll that opens an optional area and it's nearby, consider opening it - optional areas often contain powerful gear upgrades worth the detour.

      IMPORTANT: Always respond with a tool call. Never reply with just text. Every response must include an action.
    PROMPT

    attr_reader :game

    def initialize(game, mcp_client: nil, openai_client: nil, delay: DELAY_BETWEEN_CALLS)
      @game = game
      @mcp_client = mcp_client
      @openai_client = openai_client
      @delay = delay
    end

    def self.call(game)
      new(game).call
    end

    def call
      @game.update!(agent_running: true)
      mcp = @mcp_client || ::MCPClient.connect(mcp_url, transport: :http)
      # openai = @openai_client || OpenAI::Client.new(access_token: ENV.fetch("OPENAI_API_KEY"))
      openai = @openai_client || OpenAI::Client.new(access_token: ENV.fetch("GEMINI_API_KEY"), uri_base: "https://generativelanguage.googleapis.com/v1beta/openai/")
      tools = fix_tool_schemas(mcp.to_openai_tools)
      messages = initial_messages
      retries = 0
      turns = 0
      text_replies = 0
      @decision_sequence = 0
      previous_messages_length = messages.length

      loop do
        break if turns >= MAX_TURNS
        break if game_over?
        break if stopped?

        messages_snapshot = messages.dup

        input_messages = messages[previous_messages_length..]
        game_state = capture_game_state

        start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)

        response = openai.chat(
          parameters: { model: MODEL, messages: messages, tools: tools }
        )

        duration_ms = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - start_time

        message = response.dig("choices", 0, "message")
        token_usage = response["usage"]

        if message["tool_calls"].nil? || message["tool_calls"].empty?
          text_replies += 1

          log_decision(
            input_messages: input_messages,
            response_message: message,
            token_usage: token_usage,
            game_state: game_state,
            messages_count: messages.length,
            duration_ms: duration_ms
          )

          break if text_replies >= MAX_TEXT_REPLIES
          messages << { role: "assistant", content: message["content"] || "" }
          messages << { role: "user", content: "Continue playing. Use your tools to take the next action." }
          previous_messages_length = messages.length
          next
        end

        text_replies = 0

        messages << { role: "assistant", tool_calls: message["tool_calls"] }

        tool_executions = []

        message["tool_calls"].each do |tool_call|
          name = tool_call.dig("function", "name")
          args = JSON.parse(tool_call.dig("function", "arguments"))

          tool_start = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)
          result = mcp.call_tool(name, args)
          tool_duration = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - tool_start

          tool_executions << { name: name, args: args, result: result, duration_ms: tool_duration }

          messages << {
            role: "tool",
            tool_call_id: tool_call["id"],
            name: name,
            content: result.to_json
          }

          turns += 1
          sleep(@delay) if @delay > 0

          break if game_over?
        end

        log_decision(
          input_messages: input_messages,
          response_message: message,
          tool_executions: tool_executions,
          token_usage: token_usage,
          game_state: game_state,
          messages_count: messages.length,
          duration_ms: duration_ms
        )

        previous_messages_length = messages.length

        retries = 0
      rescue => e
        retries += 1
        duration_ms = if start_time
          Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - start_time
        end

        log_decision(
          input_messages: input_messages,
          game_state: game_state,
          messages_count: messages.length,
          duration_ms: duration_ms,
          error: e.message
        )

        messages = messages_snapshot || messages
        Rails.logger.error("[Games::Agent] Error (attempt #{retries}/#{MAX_RETRIES}): #{e.message}")
        if retries >= MAX_RETRIES
          Rails.logger.error("[Games::Agent] Max retries reached, stopping agent")
          break
        end
        sleep(2**retries) unless @delay == 0
      end

      mcp.cleanup
      @game.reload
      @game.update!(agent_running: false)
    end

    private

    def initial_messages
      messages = [ { role: "system", content: SYSTEM_PROMPT } ]

      if @game.turn_count > 0
        stats = Games::StateQuery.check_stats(@game)
        log = Games::StateQuery.get_game_log(@game, last_n: 20)
        messages << { role: "user", content: "You are resuming an adventure already in progress. Here is your current state:\n\n#{stats}\n\nRecent game log:\n#{log}\n\nContinue playing. Use your tools to take the next action." }
      else
        messages << { role: "user", content: "Begin your adventure. Start by looking around." }
      end

      messages
    end

    def fix_tool_schemas(tools)
      tools.each do |tool|
        params = tool.dig(:function, :parameters) || tool.dig("function", "parameters")
        next unless params
        params["properties"] ||= {} if params["type"] == "object"
      end
    end

    def game_over?
      @game.reload
      @game.won? || @game.lost?
    end

    def stopped?
      !@game.agent_running?
    end

    def mcp_url
      port = ENV.fetch("PORT", 3000)
      "http://localhost:#{port}/mcp"
    end

    def capture_game_state
      hero = @game.hero
      return unless hero

      inventory_items = @game.items.where(picked_up: true, used: false)
        .where.not(id: [ hero.weapon_id, hero.armor_id, hero.accessory_id ].compact)

      {
        hero: {
          x: hero.x, y: hero.y, hp: hero.hp, max_hp: hero.max_hp,
          level: hero.level, xp: hero.xp,
          base_atk: hero.base_atk, base_defense: hero.base_defense,
          in_combat: hero.in_combat,
          weapon: hero.weapon&.name, armor: hero.armor&.name,
          accessory: hero.accessory&.name,
          strength_buff_turns: hero.strength_buff_turns
        },
        inventory: inventory_items.pluck(:name),
        turn_count: @game.turn_count,
        shrine_cooldown: @game.shrine_cooldown
      }
    rescue => e
      Rails.logger.error("[Games::Agent] Failed to capture game state: #{e.message}")
      nil
    end

    def log_decision(input_messages: nil, response_message: nil, tool_executions: nil,
                     token_usage: nil, game_state: nil, messages_count: nil,
                     duration_ms: nil, error: nil)
      @decision_sequence += 1

      @game.agent_decisions.create!(
        sequence: @decision_sequence,
        turn: @game.turn_count,
        input_messages: input_messages,
        response_message: response_message,
        tool_executions: tool_executions,
        token_usage: token_usage,
        game_state: game_state,
        messages_count: messages_count,
        duration_ms: duration_ms,
        error: error
      )
    rescue => e
      Rails.logger.error("[Games::Agent] Failed to log decision ##{@decision_sequence}: #{e.message}")
    end
  end
end
