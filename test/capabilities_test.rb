require_relative "test_helper"

class CapabilitiesTest < Minitest::Test
  PROVIDERS = [AiLite::OpenAI, AiLite::Gemini, AiLite::Claude].freeze

  def without_constructor(provider)
    provider.define_singleton_method(:new) { |*args| raise "Must not construct client" }
    yield
  ensure
    provider.singleton_class.send(:remove_method, :new)
  end

  def test_discovery_is_local_and_lists_only_callable_operations
    original = Net::HTTP.method(:start)
    Net::HTTP.define_singleton_method(:start) { |*args| raise "Unexpected network" }
    PROVIDERS.each do |provider|
      provider.reset_configuration!
      without_constructor(provider) do
        assert provider.supports?(:chat)
        assert provider.supports?("chat_stream")
        assert_equal false, provider.supports?(:inspect)
        [nil, 12, Object.new, :chatt, ""].each { |name| assert_equal false, provider.supports?(name) }
      end
      client = provider.new(api_key: "test")
      expected = %i[chat chat_stream count_tokens available_models model_available? configured_models check_configured_models]
      expected += provider == AiLite::Claude ? %i[image_input pdf_input document_input read_url search_web] : %i[embed image speak transcribe]
      expected += %i[moderate] if provider == AiLite::OpenAI
      expected += %i[youtube image_input pdf_input] if provider == AiLite::Gemini
      assert_equal expected.sort, provider.supported_methods.sort
      assert_equal provider.supported_methods, client.supported_methods
      provider.supported_methods.each do |method|
        assert provider.respond_to?(method), "Missing class #{provider}.#{method}"
        assert client.respond_to?(method), "Missing instance #{provider}##{method}"
        assert client.supports?(method.to_s)
      end
      list = client.supported_methods
      list.clear
      refute_empty provider.supported_methods
      refute client.supports?(:supported_methods)
    end
    assert_raises(NoMethodError) { AiLite::OpenAI.youtube("url") }
    assert_raises(NoMethodError) { AiLite::Claude.new(api_key: "test").embed("text") }
  ensure
    Net::HTTP.define_singleton_method(:start, original)
  end
end
