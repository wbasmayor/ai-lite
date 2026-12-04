require_relative "test_helper"
require "tmpdir"
require "pathname"

class GeminiMediaTest < Minitest::Test
  def without_constructor(provider)
    provider.define_singleton_method(:new) { |*args| raise "Must not construct client" }
    yield
  ensure
    provider.singleton_class.send(:remove_method, :new)
  end

  def without_network
    original = Net::HTTP.method(:start)
    Net::HTTP.define_singleton_method(:start) { |*args| raise "Must not fetch URL" }
    yield
  ensure
    Net::HTTP.define_singleton_method(:start, original)
  end

  def setup
    @client = AiLite::Gemini.new(api_key: "test")
  end

  def test_local_files_are_encoded_as_interactions_blocks
    Dir.mktmpdir do |dir|
      { "JPG" => "image/jpeg", "jpeg" => "image/jpeg", "png" => "image/png",
        "webp" => "image/webp", "heic" => "image/heic", "heif" => "image/heif",
        "PDF" => "application/pdf" }.each do |ext, mime|
        path = File.join(dir, "sample.#{ext}")
        bytes = "\x00\xff\x80\n".b
        File.binwrite(path, bytes)
        block = @client.public_send(ext == "PDF" ? :pdf_input : :image_input, path: Pathname.new(path))
        assert_equal ext == "PDF" ? "document" : "image", block["type"]
        assert_equal mime, block["mime_type"]
        assert_equal bytes, block["data"].unpack("m0").first
        refute_includes block["data"], "\n"
      end
      path = File.join(dir, "extensionless")
      File.binwrite(path, "bytes")
      assert_equal "image/png", @client.image_input(path: path, mime_type: "image/png")["mime_type"]
    end
  end

  def test_urls_and_class_helpers_are_local_and_do_not_mutate_inputs
    without_constructor(AiLite::Gemini) do
      without_network do
        url = "https://example.com/photo.JPG?signature=a%2Bb"
        block = AiLite::Gemini.image_input(url: url)
        assert_equal({ "type" => "image", "uri" => url, "mime_type" => "image/jpeg" }, block)
        block["uri"].replace("changed")
        assert_equal "https://example.com/photo.JPG?signature=a%2Bb", url
        mime = "image/png"
        block = AiLite::Gemini.image_input(url: "https://example.com/download", mime_type: mime)
        block["mime_type"].replace("changed")
        assert_equal "image/png", mime
        assert_equal({ "type" => "document", "uri" => "https://example.com/download", "mime_type" => "application/pdf" },
                     AiLite::Gemini.pdf_input(url: "https://example.com/download"))
      end
    end
  end

  def test_invalid_sources_fail_before_requests
    [:image_input, :pdf_input].each do |method|
      [{}, { path: "x", url: "https://example.com/a" }, { path: "" }, { path: 1 },
       { url: "" }, { url: 1 }, { url: "not a url" }, { url: "file:///tmp/file" },
       { url: "https:///" }, { url: "https://user:pass@example.com/a" }].each do |args|
        assert_raises(ArgumentError) { @client.public_send(method, **args) }
      end
    end
    assert_raises(ArgumentError) { @client.image_input(url: "https://example.com/download") }
    assert_raises(ArgumentError) { @client.image_input(url: "https://example.com/a.gif") }
    assert_raises(ArgumentError) { @client.image_input(url: "https://example.com/a.png", mime_type: "text/plain") }
    assert_raises(ArgumentError) { @client.pdf_input(url: "https://example.com/a.pdf", citations: true) }
    Dir.mktmpdir do |dir|
      assert_raises(ArgumentError) { @client.image_input(path: File.join(dir, "missing.png")) }
      path = File.join(dir, "empty.pdf")
      File.binwrite(path, "")
      assert_raises(ArgumentError) { @client.pdf_input(path: path) }
      assert_raises(ArgumentError) { @client.pdf_input(path: dir) }
      assert_raises(ArgumentError) { @client.image_input(path: path) }
    end
  end
end
