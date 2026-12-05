require "test_helper"

class Assistant::Function::SearchZakatWebTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @user.update_zakat_preferences(enabled: true, madhhab: "hanafi")
    @function = Assistant::Function::SearchZakatWeb.new(@user)
    @user.update_zakat_preferences(Zakat::FLAGS.to_h { |flag| [ :"#{flag}_enabled", true ] }.except(:reminders_enabled))
  end

  test "labels the result as web and tells the user to verify" do
    Zakat::WebSearch.stubs(:configured?).returns(true)
    Zakat::WebSearch.any_instance.stubs(:call).returns(Zakat::WebSearch::Result.new(answer: "text", sources: [ { title: "A", url: "https://a.example" } ]))

    result = @function.call("query" => "zakat on shares")

    assert_equal "web", result[:source]
    assert_match(/verify/i, result[:verify_notice])
    assert_equal 1, result[:sources].size
  end

  test "without a key it sends the user to a scholar" do
    Zakat::WebSearch.stubs(:configured?).returns(false)

    assert_equal "web_search_not_configured", @function.call("query" => "q")[:error]
  end

  test "a failed search is reported, not raised" do
    Zakat::WebSearch.stubs(:configured?).returns(true)
    Zakat::WebSearch.any_instance.stubs(:call).raises(Zakat::WebSearch::Error, "boom")

    assert_equal "web_search_failed", @function.call("query" => "q")[:error]
  end
end
