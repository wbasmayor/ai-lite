# Changelog

## 1.6.0 (unreleased)

- Add Claude class/instance `document_input` for UTF-8 text and local plain-text
  files, with optional titles/citations and no network or credentials required.
- Add Claude `read_url` and `search_web` wrappers around `chat` using native
  Anthropic server tools. Expose model, instructions, output-token limits, native
  options, tool-use/domain controls, fetch content limits, and search location.
- Add `stop_reason` and `tool_errors` to completed Claude chat/stream envelopes
  while preserving existing error behavior, native citations, and replay blocks.
  HTTP 200 web-tool failures are reported separately in `tool_errors`.
- Extend capability discovery and document native streaming and explicit bounded
  continuation. No automatic retries, continuation loop, or runtime dependencies.

## 1.5.0 (2026-12-04)

- Add local class/instance `supported_methods` and `supports?` discovery for all
  providers; checks describe implemented methods, not model or account access.
- Add Gemini `image_input` and `pdf_input` helpers for local files and HTTP/HTTPS
  URLs, producing native blocks for chat and streaming with no new dependencies.
- Redact client/configuration inspection across providers without changing
  credential readers or authentication behavior.
- Document and test existing Gemini structured-output and native search/URL-context
  passthrough; preserve result envelopes and debug-only metadata.

## 1.4.0 (2026-11-24)

- Add Claude image/PDF content-block helpers for local files and URLs, including
  optional PDF titles/citations and use with chat, streaming, and token counting.

- Add Claude model listing with pagination, exact availability checks, local
  configuration snapshots, and configured-model reports.

- Add Claude `count_tokens` for text and native message history, with instructions,
  native counting options, integer results, and the standard error/debug envelope.

- Add Claude native tool definitions, normalized tool calls, and manual tool-result
  continuation with explicit history for chat and streaming.

- Add Claude `chat_stream` with incremental text, replayable assistant content,
  thinking/signature preservation, assembled debug usage, and stream error handling.

## 1.3.0 (2026-11-10)

- Begin Claude support with independent configuration, stdlib Messages transport,
  synchronous chat, explicit history, replayable assistant messages, and tests.
  Streaming, tool helpers, token counting, and model helpers remain pending.

## 1.2.0 (2026-11-02)

- Add `tools:` and `tool_results:` to OpenAI and Gemini chat and streaming,
  normalized function calls, and manual tool-result continuation. Gemini
  interactions awaiting valid function results are no longer reported as errors.

- Add `count_tokens` for OpenAI and Gemini using provider counting APIs, with
  integer results, instructions, native inputs/options, and no tokenizer dependency.
- Add Gemini `transcribe` for local audio files using `gemini-3.5-transcribe`,
  with inline size validation, native options, configuration, and model checks.
- Add Gemini single-speaker speech with voice/style controls, WAV and raw audio
  formats, binary/base64/file output, speech configuration, and model checks.
- Preserve dependency-free loading on newer Ruby versions by using built-in
  base64 packing/unpacking instead of requiring the separately packaged library.
- Expand Ruby compatibility CI to Ruby 2.6, 2.7, 3.0, 3.1, 3.2, 3.3, 3.4, and
  4.0, and test isolated gem installation/loading.

## 1.1.0

- Add Gemini image generation with base64 results, optional file output, native
  options, image model configuration, and model checks.
- Add Gemini text embeddings for single and multiple inputs, with dimensions,
  embedding model configuration, model checks, and the standard result envelope.

## 1.0.0

- Introduce independent `AiLite::OpenAI` and `AiLite::Gemini` providers.
- Preserve documented legacy OpenAI entry points through `AiLite`, with deprecation
  warnings once per entry point per process. Removal is planned for v2.0.
- Add OpenAI and Gemini text streaming through `chat_stream`.
- Add `available_models`, `model_available?`, `configured_models`, and
  `check_configured_models` to both providers; Gemini discovery follows all pages.
- Add Gemini chat with native structured media input and interaction continuation,
  plus a YouTube URL helper. Existing OpenAI utility methods remain available.
- Document model-list limitations, provider-specific debug output, and migration.
- Treat failed/incomplete OpenAI generations as errors even when HTTP status is 200.
- Handle fragmented UTF-8 and mixed SSE line endings in both stream parsers.
