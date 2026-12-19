class AiLite
  class Claude
    module Web
      def read_url(url:, question:, model: nil, instructions: nil, max_output_tokens: nil,
                   max_uses: 1, max_content_tokens: nil, citations: true,
                   allowed_domains: nil, blocked_domains: nil, tools: nil, debug: false, options: {})
        # Reuse the media helper's URL validation; this does not fetch locally.
        validated_url = media_source(nil, url, {})["url"]
        validate_web_text(question, "question")
        unless citations == true || citations == false
          raise ArgumentError, "citations must be true or false"
        end
        unless max_content_tokens.nil? || (max_content_tokens.is_a?(Integer) && max_content_tokens > 0)
          raise ArgumentError, "max_content_tokens must be a positive integer"
        end
        tool = web_tool("web_fetch", "web_fetch_20250910", max_uses, allowed_domains, blocked_domains)
        tool["citations"] = { "enabled" => citations }
        tool["max_content_tokens"] = max_content_tokens unless max_content_tokens.nil?
        chat("Use the web_fetch tool to read this URL: #{validated_url}\n\nQuestion: #{question}",
             model: model, instructions: instructions, max_output_tokens: max_output_tokens,
             tools: merged_web_tools(tool, tools, options), debug: debug, options: options)
      rescue StandardError => e
        result_envelope(status: "unknown", error: e.message)
      end

      def search_web(query:, model: nil, instructions: nil, max_output_tokens: nil,
                     max_uses: 3, allowed_domains: nil, blocked_domains: nil,
                     user_location: nil, tools: nil, debug: false, options: {})
        validate_web_text(query, "query")
        tool = web_tool("web_search", "web_search_20250305", max_uses, allowed_domains, blocked_domains)
        unless user_location.nil? || user_location.is_a?(Hash)
          raise ArgumentError, "user_location must be a native location hash"
        end
        tool["user_location"] = user_location unless user_location.nil?
        chat("Use the web_search tool to search the web for: #{query}",
             model: model, instructions: instructions, max_output_tokens: max_output_tokens,
             tools: merged_web_tools(tool, tools, options), debug: debug, options: options)
      rescue StandardError => e
        result_envelope(status: "unknown", error: e.message)
      end

      private

      def validate_web_text(value, name)
        unless value.is_a?(String) && value.valid_encoding? && !value.strip.empty?
          raise ArgumentError, "#{name} must be a nonempty string"
        end
      end

      def web_tool(name, type, max_uses, allowed_domains, blocked_domains)
        unless max_uses.is_a?(Integer) && max_uses > 0
          raise ArgumentError, "max_uses must be a positive integer"
        end
        unless allowed_domains.nil? || blocked_domains.nil?
          raise ArgumentError, "Use allowed_domains or blocked_domains, not both"
        end
        tool = { "type" => type, "name" => name, "max_uses" => max_uses }
        { "allowed_domains" => allowed_domains, "blocked_domains" => blocked_domains }.each do |key, domains|
          next if domains.nil?
          unless domains.is_a?(Array) && domains.all? { |domain| domain.is_a?(String) && domain.valid_encoding? && !domain.strip.empty? }
            raise ArgumentError, "#{key} must be an array of nonempty domain strings"
          end
          tool[key] = domains
        end
        tool
      end

      def merged_web_tools(tool, tools, options)
        raise ArgumentError, "options must be a hash" unless options.is_a?(Hash)
        payload = options.each_with_object({}) { |(key, value), hash| hash[key.to_s] = value }
        # Match chat: explicit tools replace options[:tools], then append the helper.
        apply_chat_tools(payload, tools)
        existing = payload.fetch("tools", [])
        if existing.any? { |entry| (entry["name"] || entry[:name]) == tool["name"] ||
            (entry["type"] || entry[:type]).to_s.start_with?("#{tool['name']}_") }
          raise ArgumentError, "Duplicate #{tool['name']} tool; configure it through helper arguments"
        end
        existing + [tool]
      end
    end

    include Web
    private_constant :Web
  end
end
