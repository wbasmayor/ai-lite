class AiLite
  class OpenAI
    module Capabilities
      METHODS = %i[chat chat_stream count_tokens available_models model_available? configured_models check_configured_models moderate embed image speak transcribe].freeze
      private_constant :METHODS

      def supported_methods
        METHODS.dup
      end

      def supports?(name)
        (name.is_a?(String) || name.is_a?(Symbol)) && METHODS.include?(name.to_sym)
      end
    end

    include Capabilities
    extend Capabilities
    private_constant :Capabilities
  end
end
