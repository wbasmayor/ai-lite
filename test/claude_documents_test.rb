require_relative "test_helper"
require "tmpdir"
require "pathname"

class ClaudeDocumentsTest < Minitest::Test
  def test_text_and_path_blocks_are_local_and_preserve_bytes_and_metadata
    text = "  Café\r\nSecond line.\n".freeze
    title = "Notes"
    original = Net::HTTP.method(:start)
    Net::HTTP.define_singleton_method(:start) { |*args| raise "Unexpected network" }
    block = AiLite::Claude.document_input(text: text, title: title, citations: true)
    assert_equal({ "type" => "document", "source" => {
      "type" => "text", "media_type" => "text/plain", "data" => text
    }, "title" => title, "citations" => { "enabled" => true } }, block)
    Dir.mktmpdir do |dir|
      path = File.join(dir, "notes.any-extension")
      File.binwrite(path, text)
      assert_equal block, AiLite::Claude.new(api_key: "test").document_input(path: Pathname.new(path), title: title, citations: true)
    end
    block["source"]["data"].replace("changed")
    block["title"].replace("changed")
    assert_equal "  Café\r\nSecond line.\n", text
    assert_equal "Notes", title
    block = AiLite::Claude.document_input(text: "Plain")
    refute block.key?("title")
    refute block.key?("citations")
    assert_equal false, AiLite::Claude.document_input(text: "Plain", citations: false).dig("citations", "enabled")
  ensure
    Net::HTTP.define_singleton_method(:start, original)
  end

  def test_invalid_sources_encodings_and_metadata
    [{}, { text: "a", path: "b" }, { text: 1 }, { text: "" }, { text: " \n" },
     { text: "\xff".b }, { text: "a\0b" }, { text: "Hi".encode("UTF-16LE") },
     { text: "Hi", title: 1 }, { text: "Hi", citations: "true" },
     { path: "" }, { path: 1 }, { path: "missing" }].each do |args|
      assert_raises(ArgumentError) { AiLite::Claude.document_input(**args) }
    end
    Dir.mktmpdir do |dir|
      assert_raises(ArgumentError) { AiLite::Claude.document_input(path: dir) }
      path = File.join(dir, "file.txt")
      ["", " \n", "\xff".b, "a\0b"].each do |bytes|
        File.binwrite(path, bytes)
        assert_raises(ArgumentError) { AiLite::Claude.document_input(path: path) }
      end
      File.binwrite(path, "valid")
      original = File.method(:binread)
      begin
        File.define_singleton_method(:binread) { |*args| raise Errno::EACCES, "read denied" }
        assert_raises(Errno::EACCES) { AiLite::Claude.document_input(path: path) }
      ensure
        File.define_singleton_method(:binread, original)
      end
    end
  end
end
