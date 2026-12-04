class AiLite
  # Avoid traversing credentials, headers, or future sensitive instance state.
  module Inspection
    def inspect
      "#<#{self.class}:0x#{object_id.to_s(16)} credentials=[REDACTED]>"
    end
  end
  private_constant :Inspection
end
