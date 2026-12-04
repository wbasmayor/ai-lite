require_relative "test_helper"
require "pp"

class InspectionTest < Minitest::Test
  def test_clients_and_configurations_hide_sensitive_state_without_mutating_it
    [AiLite::OpenAI, AiLite::Gemini, AiLite::Claude].each do |provider|
      secret = "fake-api-key-sentinel"
      client = provider.new(api_key: secret)
      client.headers["custom-secret"] = "fake-header-sentinel"
      client.instance_variable_set(:@future_secret, "fake-future-sentinel")
      config = provider::Configuration.new
      config.api_key = secret
      config.instance_variable_set(:@future_secret, "fake-future-sentinel")
      [client, config].each do |object|
        [object.inspect, PP.pp(object, +""), [object].inspect].each do |output|
          assert_includes output, object.class.name
          assert_includes output, "[REDACTED]"
          refute_includes output, secret
          refute_includes output, "fake-header-sentinel"
          refute_includes output, "fake-future-sentinel"
        end
      end
      assert_equal secret, client.api_key
      assert_equal secret, config.api_key
      assert_equal "fake-header-sentinel", client.headers["custom-secret"]
      assert client.headers.values.any? { |value| value.include?(secret) }
    end
  end
end
