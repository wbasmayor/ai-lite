require_relative "claude_test"

class ClaudeTest
  def web_response(blocks, reason = "end_turn")
    body("Answer", reason).merge("content" => blocks + [{ "type" => "text", "text" => "Answer", "citations" => [
      { "type" => "web_search_result_location", "url" => "https://example.com", "encrypted_index" => "opaque", "cited_text" => "Source" }
    ] }])
  end

  def web_blocks(name = "web_search", error = nil)
    [{ "type" => "server_tool_use", "id" => "srv_1", "name" => name, "input" => { "query" => "Ruby" } },
     { "type" => "#{name}_tool_result", "tool_use_id" => "srv_1", "content" => error ?
       { "type" => "#{name}_tool_result_error", "error_code" => error } : [] }]
  end

  def test_web_wrapper_defaults_and_class_delegation
    AiLite::Claude.configure { |c| c.api_key = "test" }
    with_http do |http|
      result = AiLite::Claude.read_url(url: "https://example.com/a", question: "Summary?")
      assert_nil result["error"]
      payload = JSON.parse(http.request_received.body)
      assert_equal [{ "role" => "user", "content" => "Use the web_fetch tool to read this URL: https://example.com/a\n\nQuestion: Summary?" }], payload["messages"]
      assert_equal [{ "type" => "web_fetch_20250910", "name" => "web_fetch", "max_uses" => 1, "citations" => { "enabled" => true } }], payload["tools"]
      result = AiLite::Claude.search_web(query: "Ruby release")
      assert_nil result["error"]
      payload = JSON.parse(http.request_received.body)
      assert_equal "Use the web_search tool to search the web for: Ruby release", payload["messages"][0]["content"]
      assert_equal [{ "type" => "web_search_20250305", "name" => "web_search", "max_uses" => 3 }], payload["tools"]
      # A model answer without server blocks is not evidence of tool execution.
      assert_empty result["tool_errors"]
      refute result["assistant_message"]["content"].any? { |part| part["type"] == "server_tool_use" }
    end
  end

  def test_web_controls_options_precedence_and_input_immutability
    tools = [{ name: "lookup", input_schema: { type: "object" } }]
    options = { tools: [{ name: "ignored" }], max_tokens: 19, system: "ignored", thinking: { type: "disabled" } }
    domains = ["example.com/docs"].freeze
    location = { type: "approximate", country: "PH" }.freeze
    before = Marshal.dump([tools, options, domains, location])
    with_http do |http|
      result = @client.read_url(url: "https://example.com", question: "Summary?", model: "chosen", instructions: "Brief",
        max_output_tokens: 50, max_content_tokens: 2000, max_uses: 2, citations: false,
        allowed_domains: domains, tools: tools, options: options, debug: true)
      assert_nil result["error"]
      assert_equal body, result["raw"]
      payload = JSON.parse(http.request_received.body)
      assert_equal "chosen", payload["model"]
      assert_equal "Brief", payload["system"]
      assert_equal 50, payload["max_tokens"]
      assert_equal({ "type" => "disabled" }, payload["thinking"])
      assert_equal "lookup", payload["tools"][0]["name"]
      assert_equal({ "type" => "web_fetch_20250910", "name" => "web_fetch", "max_uses" => 2,
        "max_content_tokens" => 2000, "citations" => { "enabled" => false }, "allowed_domains" => domains }, payload["tools"][1])
      result = @client.search_web(query: "Ruby", max_uses: 4, blocked_domains: domains,
        user_location: location, options: { "tools" => tools, max_tokens: 22, system: "Native" })
      assert_nil result["error"]
      payload = JSON.parse(http.request_received.body)
      assert_equal 22, payload["max_tokens"]
      assert_equal "Native", payload["system"]
      assert_equal "lookup", payload["tools"][0]["name"]
      assert_equal 4, payload["tools"][1]["max_uses"]
      assert_equal domains, payload["tools"][1]["blocked_domains"]
      assert_equal JSON.parse(JSON.generate(location)), payload["tools"][1]["user_location"]
    end
    assert_equal before, Marshal.dump([tools, options, domains, location])
  end

  def test_web_invalid_arguments_never_make_a_request
    shared = [{ max_uses: nil }, { max_uses: 0 }, { max_uses: -1 }, { max_uses: 1.5 },
      { allowed_domains: [], blocked_domains: [] }, { allowed_domains: "example.com" },
      { blocked_domains: [nil] }, { allowed_domains: [""] }, { options: nil }, { tools: {} },
      { options: { tools: nil } }, { options: { stream: true } }, { instructions: {} }, { max_output_tokens: -1 }]
    with_http do |http|
      { read_url: { url: "https://example.com", question: "Summary?" }, search_web: { query: "Ruby" } }.each do |method, base|
        name = method == :read_url ? "web_fetch" : "web_search"
        invalid = shared + [{ tools: [{ name: name }] }, { options: { tools: [{ "name" => name }] } },
          { tools: [{ type: "#{name}_20990101", name: "other" }] }]
        invalid.each do |args|
          result = @client.public_send(method, **base.merge(args))
          refute_nil result["error"], args.inspect
          assert_equal "unknown", result["status"]
        end
      end
      [{ url: "file:///tmp/a" }, { url: "https://u:p@example.com" }, { url: "not url" },
       { url: "" }, { question: "" }, { question: nil }, { max_content_tokens: 0 },
       { max_content_tokens: "100" }, { citations: nil }].each do |args|
        refute_nil @client.read_url(**{ url: "https://example.com", question: "Summary?" }.merge(args))["error"]
      end
      [nil, "", " \n", 1].each { |query| refute_nil @client.search_web(query: query)["error"] }
      refute_nil @client.search_web(query: "Ruby", user_location: "PH")["error"]
      assert_nil http.request_received
    end
  end

  def test_web_tool_errors_preserve_partial_answer_citations_and_native_codes
    %w[web_search web_fetch].each do |name|
      %w[max_uses_exceeded unavailable url_not_accessible content_too_large future_code].each do |code|
        raw = web_response(web_blocks(name, code))
        with_http(raw) do
          result = @client.chat("Question")
          assert_nil result["error"] # Existing chat success/error behavior is unchanged.
          assert_nil result["raw"]
          assert_equal 200, result["status"]
          assert_equal "Answer", result["content"]
          assert_equal "end_turn", result["stop_reason"]
          assert_equal [{ "type" => "#{name}_tool_result_error", "error_code" => code, "tool_use_id" => "srv_1" }], result["tool_errors"]
          assert_equal raw["content"], result["assistant_message"]["content"]
          refute result.key?("tool_calls")
        end
      end
    end
    with_http(web_response(web_blocks)) do
      result = @client.search_web(query: "No results")
      assert_nil result["error"]
      assert_empty result["tool_errors"] # An empty successful search is not a failure.
    end
  end

  def test_web_successful_fetch_and_search_preserve_native_sources
    sources = {
      "web_fetch" => { "type" => "web_fetch_result", "url" => "https://example.com", "retrieved_at" => "2026-12-19T00:00:00Z",
        "content" => @client.document_input(text: "Ruby notes", title: "Release", citations: true) },
      "web_search" => [{ "type" => "web_search_result", "url" => "https://example.com", "title" => "Release", "encrypted_content" => "opaque" }]
    }
    sources.each do |name, source|
      blocks = web_blocks(name)
      blocks[0]["input"] = name == "web_fetch" ? { "url" => "https://example.com" } : { "query" => "Ruby" }
      blocks[1]["content"] = source
      raw = web_response(blocks)
      with_http(raw) do
        result = name == "web_fetch" ? @client.read_url(url: "https://example.com", question: "Summary?") : @client.search_web(query: "Ruby")
        assert_nil result["error"]
        assert_empty result["tool_errors"]
        assert_equal raw["content"], result["assistant_message"]["content"]
        refute result.key?("tool_calls")
      end
    end
  end

  def test_web_pause_continuation_replays_exact_initial_request_without_hidden_requests
    raw = web_response(web_blocks, "pause_turn")
    initial = nil
    with_http(raw) do |http|
      result = @client.search_web(query: "Ruby", instructions: "Brief", max_output_tokens: 40)
      assert_equal "pause_turn", result["stop_reason"]
      assert_match(/pause_turn/, result["error"])
      initial = JSON.parse(http.request_received.body)
      initial["messages"] << result.fetch("assistant_message")
    end
    with_http do |http|
      result = @client.chat(initial["messages"], model: initial["model"], instructions: initial["system"],
        max_output_tokens: initial["max_tokens"], tools: initial["tools"])
      assert_nil result["error"]
      assert_equal initial, JSON.parse(http.request_received.body)
    end
  end

  def test_web_mixed_client_calls_and_server_failures_remain_separate
    blocks = web_blocks("web_search", "unavailable") + [{ "type" => "tool_use", "id" => "client_1", "name" => "lookup", "input" => {} }]
    with_http(web_response(blocks, "tool_use")) do
      result = @client.search_web(query: "Ruby")
      assert_nil result["error"]
      assert_equal "tool_use", result["stop_reason"]
      assert_equal ["client_1"], result["tool_calls"].map { |call| call["id"] }
      assert_equal ["srv_1"], result["tool_errors"].map { |error| error["tool_use_id"] }
    end
    %w[refusal max_tokens pause_turn].each do |reason|
      with_http(web_response(web_blocks, reason)) do
        result = @client.search_web(query: "Ruby")
        assert_equal reason, result["stop_reason"]
        assert_includes result["error"], reason
        assert_empty result["tool_errors"]
      end
    end
    with_http(IOError.new("timeout")) do
      assert_equal "timeout", @client.search_web(query: "Ruby")["error"]
    end
  end

  def test_document_chat_preserves_native_citation_positions_and_replay
    document = @client.document_input(text: "Café is open.", title: "Hours", citations: true)
    history = [{ role: "user", content: [document, { type: "text", text: "Open?" }] }]
    raw = body.merge("content" => [{ "type" => "text", "text" => "Yes.", "citations" => [
      { "type" => "char_location", "document_index" => 0, "document_title" => "Hours", "start_char_index" => 0,
        "end_char_index" => 13, "cited_text" => "Café is open." }
    ] }])
    before = Marshal.dump(history)
    with_http(raw) do |http|
      result = @client.chat(history)
      assert_equal JSON.parse(JSON.generate(history)), JSON.parse(http.request_received.body)["messages"]
      assert_equal raw["content"], result["assistant_message"]["content"]
      continued = history + [result["assistant_message"], { role: "user", content: "Thanks" }]
      @client.chat(continued)
      assert_equal JSON.parse(JSON.generate(continued)), JSON.parse(http.request_received.body)["messages"]
    end
    assert_equal before, Marshal.dump(history)
  end
end
