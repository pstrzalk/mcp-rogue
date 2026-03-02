module Games
  class Agent
    MODEL = "gpt-5-mini"
    DELAY_BETWEEN_CALLS = 0.5
    MAX_RETRIES = 5
    MAX_TURNS = 500
    MAX_TEXT_REPLIES = 5

    SYSTEM_PROMPT = <<~PROMPT
      You are a brave hero trapped in a dark dungeon. To escape, you must:
      1. Explore the dungeon (16x16 grid). You can only see 3 tiles around you.
      2. Defeat monsters to gain XP and level up.
      3. Collect keys and scrolls to unlock doors leading deeper.
      4. Find better weapons and armor to prepare for tougher enemies.
      5. Defeat the Dragon boss guarding the exit.

      COMBAT RULES:
      - Walk into a monster to start combat. Then use 'attack' repeatedly.
      - Damage = your ATK - enemy Defense (minimum 1). Enemy hits back each round.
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
      mcp = @mcp_client || ::MCPClient.connect(mcp_url)
      openai = @openai_client || OpenAI::Client.new(access_token: ENV.fetch("OPENAI_API_KEY"))
      tools = fix_tool_schemas(mcp.to_openai_tools)
      messages = initial_messages
      retries = 0
      turns = 0
      text_replies = 0

      loop do
        break if turns >= MAX_TURNS
        break if game_over?

        messages_snapshot = messages.dup

        response = openai.chat(
          parameters: { model: MODEL, messages: messages, tools: tools }
        )

        message = response.dig("choices", 0, "message")

        if message["tool_calls"].nil? || message["tool_calls"].empty?
          text_replies += 1
          break if text_replies >= MAX_TEXT_REPLIES
          messages << { role: "assistant", content: message["content"] || "" }
          messages << { role: "user", content: "Continue playing. Use your tools to take the next action." }
          next
        end

        text_replies = 0

        messages << { role: "assistant", tool_calls: message["tool_calls"] }

        message["tool_calls"].each do |tool_call|
          name = tool_call.dig("function", "name")
          args = JSON.parse(tool_call.dig("function", "arguments"))

          result = mcp.call_tool(name, args)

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

        retries = 0
      rescue => e
        retries += 1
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

    def mcp_url
      port = ENV.fetch("PORT", 3000)
      "http://localhost:#{port}/mcp"
    end
  end
end
