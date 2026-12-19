require "json"
require "net/http"
require "uri"
require_relative "version"
require_relative "claude/configuration"
require_relative "claude/capabilities"
require_relative "claude/tool_calling"
require_relative "claude/chat"
require_relative "claude/streaming"
require_relative "claude/tokens"
require_relative "claude/models"
require_relative "claude/media"
require_relative "claude/web"

class AiLite
  class Claude
    include Inspection
    class << self
      def configuration
        @configuration ||= Configuration.new
      end

      def configure
        yield configuration
        reset_client!
        configuration
      end

      def reset_configuration!
        @configuration = Configuration.new
        reset_client!
        configuration
      end

      def client
        @client ||= new
      end

      def reset_client!
        @client = nil
      end

      def chat_stream(message, **kwargs, &block)
        client.chat_stream(message, **kwargs, &block)
      end

      def count_tokens(input, **kwargs)
        client.count_tokens(input, **kwargs)
      end

      def chat(message, **kwargs)
        client.chat(message, **kwargs)
      end

      def read_url(**kwargs)
        client.read_url(**kwargs)
      end

      def search_web(**kwargs)
        client.search_web(**kwargs)
      end
    end

    attr_reader :api_key, :model, :api_version, :workspace_id, :timeout, :max_output_tokens, :headers

    def initialize(api_key: nil, model: nil, api_version: nil, workspace_id: nil, timeout: nil, max_output_tokens: nil)
      config = self.class.configuration
      @api_key = api_key || config.api_key || ENV["ANTHROPIC_API_KEY"]
      raise ArgumentError, "Missing Anthropic API key" if @api_key.to_s.strip.empty?

      @model = model || config.model
      @api_version = api_version || config.api_version
      @workspace_id = workspace_id || config.workspace_id
      @timeout = timeout || config.timeout
      @max_output_tokens = max_output_tokens || config.max_output_tokens
      @headers = { "Authorization" => "Bearer #{@api_key}", "anthropic-version" => @api_version,
                   "Content-Type" => "application/json" }
      @headers["anthropic-workspace-id"] = @workspace_id if @workspace_id
    end

    private

    def post_json(payload, endpoint:)
      uri = URI.parse(endpoint)
      request = Net::HTTP::Post.new(uri)
      headers.each { |key, value| request[key] = value }
      request.body = JSON.generate(payload)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
        http.open_timeout = timeout
        http.read_timeout = timeout
        http.request(request)
      end
    end

    def result_envelope(status:, content: nil, error: nil, response_id: nil, raw: nil, debug: false)
      { "content" => content, "response_id" => response_id, "status" => status,
        "error" => error, "raw" => debug ? raw : nil }
    end

    def error_message(raw)
      return raw.to_s unless raw.is_a?(Hash)
      error = raw["error"]
      error.is_a?(Hash) ? (error["message"] || error["type"] || error.to_s) : (error || raw["message"] || raw.to_s)
    end
  end
end
