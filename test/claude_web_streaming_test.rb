require_relative "claude_streaming_test"

class ClaudeStreamingTest
  def test_web_stream_fragments_errors_citations_and_pause_replay
    %w[end_turn pause_turn].each do |reason|
      %w[web_fetch web_search].each do |name|
        citation = { type: "web_search_result_location", url: "https://example.com", cited_text: "Héllo", encrypted_index: "opaque" }
        items = [events.first,
          { type: "content_block_start", index: 0, content_block: { type: "server_tool_use", id: "srv_1", name: name, input: {} } },
          { type: "content_block_delta", index: 0, delta: { type: "input_json_delta", partial_json: '{"query":' } },
          { type: "content_block_delta", index: 0, delta: { type: "input_json_delta", partial_json: '"Ruby"}' } },
          { type: "content_block_stop", index: 0 },
          { type: "content_block_start", index: 1, content_block: { type: "#{name}_tool_result", tool_use_id: "srv_1",
            content: { type: "#{name}_tool_result_error", error_code: "max_uses_exceeded" } } },
          { type: "content_block_stop", index: 1 },
          { type: "content_block_start", index: 2, content_block: { type: "text", text: "" } },
          { type: "content_block_delta", index: 2, delta: { type: "text_delta", text: "Héllo" } },
          { type: "content_block_delta", index: 2, delta: { type: "citations_delta", citation: citation } },
          { type: "content_block_stop", index: 2 },
          { type: "message_delta", delta: { stop_reason: reason }, usage: { output_tokens: 9 } },
          { type: "message_stop" }]
        yielded = []
        tools = [{ name: name, type: name == "web_fetch" ? "web_fetch_20250910" : "web_search_20250305", max_uses: 1 }]
        with_http(wire(items).bytes.map { |byte| byte.chr }) do |http|
          result = @client.chat_stream("Question", tools: tools, debug: true) { |text| yielded << text }
          assert_equal ["Héllo"], yielded
          assert_equal "Héllo", result["content"]
          assert_equal reason, result["stop_reason"]
          reason == "end_turn" ? assert_nil(result["error"]) : assert_match(/pause_turn/, result["error"])
          assert_equal [{ "type" => "#{name}_tool_result_error", "error_code" => "max_uses_exceeded", "tool_use_id" => "srv_1" }], result["tool_errors"]
          refute result.key?("tool_calls")
          blocks = result["assistant_message"]["content"]
          assert_equal({ "query" => "Ruby" }, blocks[0]["input"])
          assert_equal JSON.parse(JSON.generate(citation)), blocks[2]["citations"][0]
          assert_equal 9, result["raw"]["usage"]["output_tokens"]
          history = [{ role: "user", content: "Question" }, result["assistant_message"]]
          @client.chat_stream(history, tools: tools) { |_| }
          payload = JSON.parse(http.request_received.body)
          assert_equal JSON.parse(JSON.generate(history)), payload["messages"]
          assert_equal JSON.parse(JSON.generate(tools)), payload["tools"]
        end
        with_http([wire(items)]) do
          failure = RuntimeError.new("Callback failed")
          assert_same failure, assert_raises(RuntimeError) { @client.chat_stream("Question", tools: tools) { raise failure } }
        end
      end
    end
  end
end
