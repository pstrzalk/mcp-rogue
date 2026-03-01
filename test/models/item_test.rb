require "test_helper"

class ItemTest < ActiveSupport::TestCase
  setup do
    @game = Game.create!
  end

  test "item_type enum" do
    expected = %w[weapon armor accessory consumable key_item]
    assert_equal expected, Item.item_types.keys
  end

  test "validates name presence" do
    item = Item.new(game: @game, item_type: :weapon)
    assert_not item.valid?
    assert_includes item.errors[:name], "can't be blank"
  end

  test "creates valid item" do
    item = @game.items.create!(name: "Sword", item_type: :weapon, effect_type: "atk_bonus", effect_value: 3, x: 0, y: 0)
    assert item.weapon?
    assert_equal 3, item.effect_value
    assert_not item.picked_up?
    assert_not item.used?
  end
end
