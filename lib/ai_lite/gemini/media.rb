class AiLite
  class Gemini
    module Media
      IMAGE_TYPES = {
        ".jpg" => "image/jpeg", ".jpeg" => "image/jpeg", ".png" => "image/png",
        ".webp" => "image/webp", ".heic" => "image/heic", ".heif" => "image/heif"
      }.freeze
      private_constant :IMAGE_TYPES

      def image_input(path: nil, url: nil, mime_type: nil)
        media_input("image", path, url, IMAGE_TYPES, mime_type)
      end

      def pdf_input(path: nil, url: nil)
        media_input("document", path, url, { ".pdf" => "application/pdf" }, "application/pdf")
      end

      private

      def media_input(type, path, url, types, mime_type)
        raise ArgumentError, "Provide exactly one of path or url" unless path.nil? != url.nil?
        unless mime_type.nil? || types.values.include?(mime_type)
          raise ArgumentError, "Unsupported mime_type"
        end
        unless url.nil?
          unless url.is_a?(String) && !url.strip.empty?
            raise ArgumentError, "url must be an HTTP or HTTPS URL"
          end
          uri = URI.parse(url)
          unless %w[http https].include?(uri.scheme) && uri.host && !uri.host.empty? && !uri.userinfo
            raise ArgumentError, "url must be an HTTP or HTTPS URL without credentials"
          end
          mime = mime_type || types[File.extname(uri.path).downcase]
          raise ArgumentError, "Cannot infer image MIME type; provide mime_type" unless mime
          return { "type" => type, "uri" => url.dup, "mime_type" => mime.dup }
        end
        path = path.to_path if path.respond_to?(:to_path)
        unless path.is_a?(String) && !path.strip.empty?
          raise ArgumentError, "path must be a nonempty file path"
        end
        inferred = types[File.extname(path).downcase]
        # PDFs require a .pdf extension; an explicit image MIME type permits
        # extensionless image files. Content validity remains the API's concern.
        if type == "document" && !inferred
          raise ArgumentError, "Expected a .pdf file"
        end
        mime = mime_type || inferred
        raise ArgumentError, "Unsupported file extension; provide a supported mime_type" unless mime
        raise ArgumentError, "path must refer to a regular file" unless File.file?(path)
        data = File.binread(path)
        raise ArgumentError, "File must not be empty" if data.empty?
        { "type" => type, "data" => [data].pack("m0"), "mime_type" => mime.dup }
      rescue URI::InvalidURIError
        raise ArgumentError, "url must be a valid HTTP or HTTPS URL"
      end
    end

    include Media
    extend Media
    private_constant :Media
  end
end
