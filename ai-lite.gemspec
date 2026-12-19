require_relative "lib/ai_lite/version"

Gem::Specification.new do |spec|
  spec.name = "ai-lite"
  spec.version = AiLite::VERSION
  spec.authors = ["William Basmayor"]
  spec.summary = "Lightweight Ruby client for OpenAI, Gemini, and Claude."
  spec.description = <<~DESCRIPTION.strip
    AI Lite is a lightweight Ruby client for OpenAI, Gemini, and Claude, built for Rails apps and plain Ruby projects. It uses only Ruby's standard library and has no runtime gem dependencies.

    AI Lite handles the API calls while you control your application's architecture, providing straightforward AI integration without a larger SDK or framework. Supports Ruby 2.6 through 4.0 with no Rails dependency.

    OpenAI and Gemini support chat, streaming, function calling, embeddings, image generation, speech, transcription, token counting, and model checks. OpenAI also supports moderation. Gemini also supports image/PDF input helpers, structured media inputs, and a YouTube helper. Claude supports chat, streaming, function calling, token counting, model checks, image/PDF/plain-text document input helpers, and native web-fetch/search wrappers with explicit message history.
  DESCRIPTION
  spec.homepage = "https://github.com/wbasmayor/ai-lite"
  spec.license = "MIT"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["documentation_uri"] = "#{spec.homepage}#readme"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.files = Dir[
    "README.md",
    "LICENSE",
    "CHANGELOG.md",
    "lib/**/*.rb",
    "test/**/*.rb"
  ]
  spec.require_paths = ["lib"]
  spec.required_ruby_version = ">= 2.6"
end
