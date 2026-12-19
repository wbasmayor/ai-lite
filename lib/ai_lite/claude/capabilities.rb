class AiLite
  class Claude
    module Capabilities
      METHODS = %i[chat chat_stream count_tokens available_models model_available? configured_models check_configured_models image_input pdf_input document_input read_url search_web].freeze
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
