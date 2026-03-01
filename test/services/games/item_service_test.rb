require "test_helper"

class Games::ItemServiceTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  # --- Pick Up ---

  test "pick up item from hero's tile" do
    sword = @game.items.find_by(name: "Rusty Sword")
    @hero.update!(x: sword.x, y: sword.y)

    result = Games::ItemService.pick_up(@game, "Rusty Sword")
    sword.reload
    assert sword.picked_up?
    assert_nil sword.x
    assert_nil sword.y
    assert_includes result, "Rusty Sword"
  end

  test "cannot pick up item not on hero's tile" do
    result = Games::ItemService.pick_up(@game, "Rusty Sword")
    assert_includes result, "no Rusty Sword here"
  end

  test "cannot pick up when inventory full" do
    # Fill inventory with 6 health potions
    6.times do |i|
      @game.items.create!(name: "Junk #{i}", item_type: :consumable, picked_up: true)
    end

    sword = @game.items.find_by(name: "Rusty Sword")
    @hero.update!(x: sword.x, y: sword.y)

    result = Games::ItemService.pick_up(@game, "Rusty Sword")
    assert_includes result, "full"
    sword.reload
    assert_not sword.picked_up?
  end

  # --- Equip ---

  test "equip weapon from inventory" do
    sword = @game.items.find_by(name: "Rusty Sword")
    sword.update!(picked_up: true, x: nil, y: nil)

    result = Games::ItemService.equip(@game, "Rusty Sword")
    @hero.reload
    assert_equal sword, @hero.weapon
    assert_includes result, "equip"
  end

  test "equip armor from inventory" do
    chain = @game.items.find_by(name: "Chain Mail")
    chain.update!(picked_up: true, x: nil, y: nil)

    Games::ItemService.equip(@game, "Chain Mail")
    @hero.reload
    assert_equal chain, @hero.armor
  end

  test "equip accessory from inventory" do
    amulet = @game.items.find_by(name: "Amulet of Sight")
    amulet.update!(picked_up: true, x: nil, y: nil)

    Games::ItemService.equip(@game, "Amulet of Sight")
    @hero.reload
    assert_equal amulet, @hero.accessory
  end

  test "equip swaps previous equipment" do
    sword = @game.items.find_by(name: "Rusty Sword")
    sword.update!(picked_up: true, x: nil, y: nil)
    @hero.update!(weapon: sword)

    blade = @game.items.find_by(name: "Steel Blade")
    blade.update!(picked_up: true, x: nil, y: nil)

    result = Games::ItemService.equip(@game, "Steel Blade")
    @hero.reload
    assert_equal blade, @hero.weapon
    assert_includes result, "unequip"
    assert_includes result, "Rusty Sword"
  end

  test "cannot equip in combat" do
    sword = @game.items.find_by(name: "Rusty Sword")
    sword.update!(picked_up: true, x: nil, y: nil)
    @hero.update!(in_combat: true)

    result = Games::ItemService.equip(@game, "Rusty Sword")
    assert_includes result, "combat"
    @hero.reload
    assert_nil @hero.weapon_id
  end

  test "cannot equip item not in inventory" do
    result = Games::ItemService.equip(@game, "Rusty Sword")
    assert_includes result, "don't have"
  end

  # --- Use Item ---

  test "use health potion heals hero" do
    @hero.update!(hp: 50)
    potion = @game.items.where(name: "Health Potion").first
    potion.update!(picked_up: true, x: nil, y: nil)

    result = Games::ItemService.use_item(@game, "Health Potion")
    @hero.reload
    assert_equal 80, @hero.hp  # 50 + 30
    assert potion.reload.used?
    assert_includes result, "restore"
  end

  test "health potion capped at max HP" do
    @hero.update!(hp: 90)
    potion = @game.items.where(name: "Health Potion").first
    potion.update!(picked_up: true, x: nil, y: nil)

    Games::ItemService.use_item(@game, "Health Potion")
    @hero.reload
    assert_equal 100, @hero.hp
  end

  test "use strength elixir sets buff turns" do
    elixir = @game.items.find_by(name: "Strength Elixir")
    elixir.update!(picked_up: true, x: nil, y: nil)

    result = Games::ItemService.use_item(@game, "Strength Elixir")
    @hero.reload
    assert_equal 5, @hero.strength_buff_turns
    assert_includes result, "empowered"
  end

  test "using item in combat triggers monster counterattack" do
    rat = @game.monsters.alive.find_by(monster_type: "Rat")
    @hero.update!(x: rat.x, y: rat.y, in_combat: true, previous_x: 1, previous_y: 14)

    potion = @game.items.where(name: "Health Potion").first
    potion.update!(picked_up: true, x: nil, y: nil)
    @hero.update!(hp: 50)

    result = Games::ItemService.use_item(@game, "Health Potion")
    @hero.reload

    # Healed 30 but Rat hits for max(4-5,1) = 1 damage -> 50 + 30 - 1 = 79
    assert_equal 79, @hero.hp
    assert_includes result, "Rat hits"
  end

  test "cannot use non-existent item" do
    result = Games::ItemService.use_item(@game, "Magic Wand")
    assert_includes result, "don't have"
  end

  test "creates game log entry" do
    sword = @game.items.find_by(name: "Rusty Sword")
    @hero.update!(x: sword.x, y: sword.y)

    Games::ItemService.pick_up(@game, "Rusty Sword")
    log = @game.game_logs.last
    assert_equal "pick_up", log.action
  end
end
