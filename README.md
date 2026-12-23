<div align="center">

<img src="docs/images/icon.png" width="128" alt="Meeting Me">

# Meeting Me

**Glose** · Meeting Me’s sister project for iOS · [App Store](https://apps.apple.com/app/id6845801950) · [GitHub](https://github.com/Zonghang-FU/Glose)

**Ultra-fast, near-human local bilingual translation & AI meeting sidekick for Mac — pure native Swift, zero subscriptions!** ✨

Near-human local live translation · Real-time GPU transcription · Local Micro-RAG · Web-search AI Q&A · Free Cluely alternative 🚀

**🌍 Near-Human Local Translation · 💸 $0 Subscription · 🕵️ Free Stealth Mode · 📚 Modular Local RAG · 🌐 Live Web-Search Q&A · ⚡ Tiny Native Mac App**

![macOS](docs/images/badges/macos.svg)
![Swift](docs/images/badges/swift.svg)
![MLX](docs/images/badges/mlx.svg)
![Free](docs/images/badges/free.svg)
![Keychain](docs/images/badges/keychain.svg)
[![Download](docs/images/badges/download.svg)](https://github.com/Zonghang-FU/Meeting-Me/releases/latest)

English · [简体中文](README.zh-CN.md) · [Français](README.fr.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md) · [Italiano](README.it.md) · [Português (Brasil)](README.pt-BR.md) · [Русский](README.ru.md) · [العربية](README.ar.md)

[✨ Features](#complete-feature-tour) · [🚀 Get Started](#get-started) · [📖 Complete Guide](GUIDE.en.md)

**3.1 · 11 interface languages** — Choose a language in **Settings → General** or follow macOS. Unsupported system languages fall back to English. Speech recognition, translation and AI replies have separate language settings. [Maintain a language pack](docs/Localization.md).

> **New in 3.0 · Live translation with Apple Intelligence**
>
> Choose **Apple Foundation Models** in **Settings → Translate** for on-device translation on macOS 26 or later. Meeting Me checks that Apple Intelligence is enabled, the model is ready and your target language is supported. You can also use it to summarize meetings locally.

<img src="docs/images/panel.png" width="700" alt="Meeting Me floating panel in Stealth Mode showing live bilingual transcript, active RAG toggle, grounded Python code answer, and knowledge citations">

</div>

Jump into a two-hour call in another language with smooth live captions, scroll back anytime you miss a sentence, and hit one shortcut when it’s your turn to speak — Meeting Me pulls the full conversation context, optionally queries your **local Micro-RAG document & past-meeting knowledge base**, and drafts a natural, ready-to-say answer grounded in your real notes 💬 When the call wraps up, your split-track audio, timestamped transcript, and structured summary stay right on your Mac.

**The entire stack can run 100% offline and free!** Pair **Apple Speech** or **MLX GPU transcription** with **native `Hy-MT3 1.8B` (Metal GPU, zero Ollama needed)**, **Ollama**, or **Apple Offline Translation**, **Local GGUF (`Qwen3-Embedding-0.6B`) / Ollama RAG**, and **Local Ollama LLM** — zero API bills, zero monthly quotas, zero meeting bots.

---

## Smooth live captions from non-streaming models

[**Cohere Transcribe 2.0**](https://cohere.com/) is available in **2B** and **Nano (450M)** versions. Both run locally with MLX or Core ML in the release build.

The difference is especially clear during long stretches of speech. You see a preview while the speaker is still talking. As the model revises punctuation, words stay in place instead of jumping between paragraphs. Meeting Me checks pauses and sentence boundaries before committing text for translation, so the translator gets more complete thoughts. You can enable **Silero VAD** and set a **5–30 second** segment limit. These live optimizations apply to both Cohere models. Imported recordings use a separate transcription path.

> **15-hour stress test on a MacBook Pro with M1 Max** — We ran **Transcribe 2.0 2B** and **Hy-MT3 1.8B** together for 15 continuous hours, transcribing and translating entirely on the Mac. Both stayed stable throughout the run. We observed no issues.

## 🌍 Ultra-High-Performance Local Bilingual Translation — Far Beyond Teams & Google Meet

Most built-in meeting captions (**Microsoft Teams**, **Google Meet**, **Zoom**) suffer from choppy word-for-word literal output, mid-sentence breaks, and sluggish multi-paragraph lag. Meeting Me takes a completely different engineering approach:

- **Deeply Optimized Streaming Translation Engine:** Our local translation pipeline uses macOS `NaturalLanguage` sentence boundary detection with **live streaming sentence stitching**, abbreviation & short-clause protection, and a **configurable comma/semicolon clause splitter** (`, ， ; ；`) for long unpunctuated speech. Mid-sentence ASR fragments stitch seamlessly across chunks, completed sentences lock immediately without redundant re-translation, and live preview updates focus strictly on the **single active sentence** — keeping subtitles ultra-responsive and flicker-free.
- **One-Click Native `Hy-MT3 1.8B` (Metal GPU, Zero Ollama Needed):** Download, monitor progress, or remove **Hy-MT3 1.8B (Q4_K_M, 1.35 GB)** directly in **Settings → Translate**. Runs on Meeting Me's on-demand Metal `llama-server` across **macOS 15.0+ and 26.0+**, supports **102 languages** with automatic source-language detection (just pick your target language), auto-prewarms for instant startup, and unloads cleanly when idle or on quit.
- **Near-Human Accuracy Across Local & Cloud Engines:** Pair the optimized streaming engine with native **Hy-MT3 1.8B**, **Ollama** (e.g., **Hy-MT3 7B** or **TranslateGemma 4B**), **Apple Offline Translation** (macOS 26.0+), or cloud services (**Google Live Translate**, **Google Translate**, **DeepL**) to deliver fluent, context-aware bilingual subtitles approaching **human translator quality** — right on your Mac, with zero subscription fees.

---

## 🔥 Why Meeting Me instead of pricey Cluely?

[Cluely](https://cluely.com/pricing) is seriously expensive — especially its stealth mode (**Pro + Undetectability**), which costs **$249.99**! 💸

Meeting Me delivers stealth window protection, Apple Silicon GPU transcription, bilingual captions, a modular local Micro-RAG knowledge base, editable prompts, and full-context AI Q&A in a tiny native Mac app for **$0**.

| What matters to you | Meeting Me 3.1.1 ✨ | [Cluely Pricing](https://cluely.com/pricing) |
| --- | --- | --- |
| 🕵️ Stealth mode & window protection | **100% free & built-in!** Screen-capture protection (`sharingType = .none`), brief hiding, click-through & hold-to-interact, Dock icon disguise, custom global hotkeys | Expensive — stealth mode (**Pro + Undetectability**) costs **$249.99** |
| 📚 Local Micro-RAG knowledge base | **Built-in & optional!** Index entire local folders (PDF/DOCX/MD/Code) + past meetings via local GGUF, Ollama, or online APIs with 3-tier reranking and per-call toggle | Starter limits attached files & context |
| ⏱️ Long meetings & non-stop Q&A | **Free with zero local quotas or minute caps** | Starter caps AI replies & notes; unlimited requires pricey subscriptions |
| 🧠 Model freedom & cost | **Total freedom:** run 100% offline for free, or bring your own API keys across **12 AI providers** & **local and cloud STT engines** | Locked into recurring hosted plans |
| ✍️ Prompts & reply language | **Customize every action prompt** with independent `{targetlanguage}` reply language & drag-and-drop model failover | Hosted defaults |
| 🔐 Secrets & zero background bloat | **Single macOS Keychain vault** for all keys; files stay local; zero meeting bots; zero processes left running after you quit | Cloud-hosted processing |

> 💡 Window sharing protection depends on macOS and your conferencing client and cannot guarantee invisibility under every full-screen share or recorder. Always verify from the receiving side first.

---

## ⚡ Ultra-Lite Native Mac Architecture

Built with Swift, SwiftUI, AppKit, Core Audio, SQLite FTS5 and Accelerate, the native app takes up about 10 MB. The app includes Silero VAD. Speech and language models download separately.

- **On-Demand Everything:** Only use Apple Speech? You don't even need Python, `uv`, or `llama-server`. Need MLX GPU ASR or Local GGUF RAG? Meeting Me downloads the official standalone `uv` or Metal `llama-server` and verified models on demand with real-time stage & MB/MB progress bars.
- **Zero-Footprint Modular RAG:** Turn the RAG master switch off and it uses **0 processes and 0 MB of RAM** — even the floating panel hides the RAG button cleanly.

| Transcription Need | Supported Engines |
| --- | --- |
| 🏃 Zero-setup built-in | **Apple Speech (`SpeechAnalyzer`)** — macOS 26.0+ offline packs with auto-language detection |
| Local transcription | **Cohere Transcribe 2.0 (2B)** · **Transcribe 2.0 Nano (450M)** · MLX / Core ML |
| 🚀 Max Apple Silicon GPU speed | **MLX** — **Nemotron 3.5**, **Qwen3-ASR 0.6B**, **Qwen3-ASR 1.7B** (auto-installs standalone `uv` + isolated Python 3.12 runtime) |
| 🧩 System-managed acceleration | **Core ML** — **Nemotron 3.5** across Apple Silicon |
| ☁️ Cloud & self-hosted STT | **Deepgram (Streaming Nova-3)**, **Soniox (Streaming)**, **OpenAI Whisper**, **Groq**, **ElevenLabs (Scribe v2)**, **Azure Speech**, **IBM Watson**, **NVIDIA Riva / NIM**, **Google Cloud**, and local **whisper.cpp** |

📊 **Real M1 Max benchmark:** On a 6.02-second English clip, warmed-up Nemotron finished in a median of **0.24s on MLX** and **1.42s on Core ML**.

🛡️ **Automatic ASR failover:** If any online STT service hiccups, Meeting Me automatically switches each track to your fallback local model (then Apple Speech on macOS 26+) and replays up to 60 seconds of uncommitted audio — without ever falsely switching during silence.

<p align="center"><img src="docs/images/settings-speech.png" width="820" alt="Settings Speech tab showing MLX Nemotron 3.5, online STT services, fallback transcription, and Apple Speech offline packs"></p>

---

## ✨ Complete Feature Tour

### 01 · 🎙️ Ready-to-Meet Workspace, Dual-Track Capture & WebRTC AEC3

Choose between **Online Meeting** (split-track System Audio + Microphone), **In-Person** (Mic Only), or **Live Translate** (System Audio Only). When joining calls on laptop speakers, flip on the built-in in-process **WebRTC AEC3 echo cancellation & noise suppression** — zero macOS audio ducking, zero interference with Zoom, Teams, Meet, or browsers. Set up your pre-meeting **RAG project**, add custom meeting notes, or attach reference files before hitting **Start Meeting**.

<p align="center"><img src="docs/images/home.png" width="820" alt="Meeting Me main Meeting workspace with Online/In-Person/Live Translate modes, Echo Cancellation toggle, pre-meeting RAG bar, and meeting context"></p>

---

### 02 · 🎬 Standalone Bilingual Captions Mode (`Live Translate`)

Hover to reveal the toolbar. Opening settings keeps captions in place. If a translation briefly gets shorter, the last row stays open so earlier lines don’t bounce. Set transcript and translation line counts independently of Meeting Mode, and choose natural spacing or three spaces between inline translations. You can also adjust font size, opacity and theme, or use Live Translate without saving to History.

<p align="center"><img src="docs/images/subtitles.png" width="760" alt="Standalone floating bilingual captions window in English UI"></p>

---

### 03 · 📚 Modular Local Micro-RAG Knowledge Base *(New in v2.0)*

Turn your technical specs, architecture docs, resumes, codebases, and past meetings into a fast, private, project-scoped knowledge base — **completely isolated** in its own Swift module (`MeetingMeRAG`) and controlled by an independent global ON/OFF switch.

<p align="center"><img src="docs/images/documents.png" width="820" alt="Documents Micro-RAG page showing active local Qwen3-Embedding-0.6B model, Past Meetings context, indexed Projects with Scan File Changes, and scrollable full-chunk Search Test"></p>

- **On-Demand Per-Meeting RAG Toggle (`📚 RAG ▾`):** In the floating meeting panel right next to `🌐 Web`, Meeting Me **only queries RAG when you explicitly turn `RAG` ON**. Click the chevron to switch active Projects or toggle Past Meetings via a stealth-protected popover, and inspect collapsible **`Cited N knowledge excerpts`** directly beneath grounded answers.
- **Zero Background File Watchers — Manual File-Change Scan:** Click **Scan File Changes** whenever your folder changes. Meeting Me detects added, modified, and deleted files (automatically removing stale vectors), alerts on missing folders, and automatically re-chunks if you adjust chunk size — with zero `FSEvents` background daemons.
- **Full-Chunk Scrollable Search Test Sandbox:** Test queries directly inside **Documents** before your call. Every hit displays its source citation, character count, relevance score, one-click copy button, and **complete untruncated chunk text** inside a scrollable viewer.
- **Model-Isolated Per-Project Databases:** Stored cleanly under `~/Documents/Meeting Me/Embedding/<model>/projects/<uuid>.sqlite` + `_meetings.sqlite`, powered by macOS built-in **SQLite3 FTS5** + **Accelerate vDSP** exact SIMD cosine search. Incompatible embedding dimensions never collide, and deleting a project cleans its database across all model spaces.

#### Embedding Routes, Chunk Sizing & 3-Tier Reranking

<p align="center"><img src="docs/images/rag-models.png" width="680" alt="Embedding & Rerank Settings sheet showing per-model recommended chunk size, Local Offline GGUF models, Local Ollama, Online scanned models, and Rerank tab"></p>

- **3 Embedding Backends:**
  - **Local Offline (GGUF · Recommended):** Downloads official arm64 Metal `llama-server` + single-file GGUF weights (`Qwen3-Embedding-0.6B`, `BGE-M3`, `Nomic Embed Text v1.5`, or your own `.gguf`) with live progress bars and **5-minute idle auto-unload** (0 GPU RAM when idle).
  - **Local Ollama:** Auto-discovers installed embedding models via `/api/tags` and embeds via `/api/embed`.
  - **Online APIs:** Reuses only the providers already configured in **Settings → Keys**, scans live available embedding models (excluding retired Gemini models), and verifies exact vector dimensions before activating.
- **Community-Benchmarked Optimal Chunk Size (Customizable `400–8000` chars):** Defaults to **1,400 chars** with a one-click **`Rec. XXXX`** button tailored to your active embedding model (`1,400` for Qwen3-Embedding-0.6B / BGE-M3 / OpenAI small, `1,000` for Nomic v1.5, `1,600` for Gemini Embedding, `1,800` for OpenAI large, `900` for NVIDIA nv-embedqa) plus presets (`800 / 1400 / 2400 / 4000`) and a custom stepper.
- **3-Tier Reranking with 1.2s Deadline Circuit Breaker:**
  - **L0 Built-in RRF** (default, `< 1 ms`, zero dependencies): Reciprocal Rank Fusion + core-term coverage + recency + per-source diversity.
  - **L1 Online Rerank API:** OpenRouter, NVIDIA NIM, Jina AI, Voyage AI, Cohere, or OpenAI-compatible `/rerank`.
  - **L2 Local GGUF Reranker:** `BGE Reranker v2 M3` reusing the same on-demand `llama-server --reranking`.
  - If L1 or L2 exceeds the latency budget (configurable `0.5s–3.0s`, default `1.2s`), it automatically falls back to L0 so a live meeting answer is never stalled.

---

### 04 · 🤖 Context-Aware AI Assistant, Screen Vision & 12-Provider Failover

Every query carries the complete chronological transcript (including live revisions), optional background context, and — when toggled on — live web search or grounded RAG excerpts:

- **One-Click Actions & Global Shortcuts:** **Question** (pinpoints the exact unanswered question and constraints), **Answer** (drafts a spoken-ready reply grounded in your notes), **Recap**, **Follow-up** (3 sharp follow-up questions), and **Custom**.
- **Full-Screen & Region Screenshot Vision:** Snap a display or drag a region to solve coding prompts or analyze slides — renders clean Markdown, proportional code blocks, and one-click copy.
- **Per-Meeting Web Search (`🌐 Web`):** Temporarily turn on official web search for the current call (**DeepSeek, Gemini, OpenAI, Anthropic, OpenRouter**) — automatically routes to a search-capable model and resets when the meeting ends.
- **12 AI Providers & Drag-and-Drop Failover:** Configure **OpenAI, Anthropic (Claude), Gemini, DeepSeek, OpenRouter, Groq, NVIDIA NIM, LiteLLM, Sidrune, 9Router, AgentRouter**, and any **OpenAI-compatible endpoint (including local Ollama)**. Multi-select models per provider, drag to reorder priority, and fail over seamlessly.

<p align="center"><img src="docs/images/settings-models.png" width="820" alt="Settings Models tab showing multi-provider AI answer routes with drag-and-drop priority and Web-ready badges"></p>

---

### 05 · 📂 Synced Lyrics-Style Playback, Audio Import & Clean History

Review past calls or import local audio/video files in **History**. Click any timestamped line to seek, double-click to play from that sentence, and enjoy **music-player-style synced transcript highlighting** with smart scroll protection, aligned waveform & scrub bar, **batch delete**, and cleanly separated `Settings/`, `Meetings/`, and `Embedding/` directories. Automatic post-meeting summaries use **only the raw transcript** — your private Q&A and background notes never leak into the summary.

<p align="center"><img src="docs/images/history.png" width="820" alt="History meeting detail showing waveform, playback scrubber, synced timestamped transcript, and Summarize action"></p>

---

### 06 · 🕵️ Free Stealth Mode, Panel Customization & GitHub Auto-Updater

- **Hardened Stealth Mode (100% Free):** Enforces `sharingType = .none` across the main window, floating meeting panel, captions bar, protected popovers (`RAGQuickMenu`, `ModelQuickMenu`, `PanelMenu`), file pickers, sheets, and region capture overlays — continuously reapplied across Space, display, wake, and activation events. Includes **Dock icon disguise** (Normal & Stealth icons configured independently), menu bar hiding, **click-through** + **hold-to-interact**, **brief hide**, panic hide hotkey, and silent auto-stop.
- **Fully Customizable Floating Overlays:** Fine-tune Dark/Light theme, opacity (`60%–100%`), **separate Meeting & Captions font sizes and transcript/translation line counts**, a shared **continuous translation flow** toggle (joining translated sentences inline with spacing instead of forced line breaks), speaker-clutter-free overlays, and minimum panel width.
- **Built-In GitHub Auto-Updater *(New in v2.0)*:** Check for the latest GitHub Release manually or quietly on launch in **Settings → General**, with one-click download, **SHA-256 + `CFBundleIdentifier` + `codesign --verify --deep --strict`** validation, rollback-safe atomic `.app` swap, and automatic relaunch.

<p align="center">
  <img src="docs/images/settings-panel.png" width="820" alt="Settings Panel tab showing floating panel theme, opacity, independent font sizes, line counts, and screenshot capture">
</p>

<p align="center">
  <img src="docs/images/settings-general.png" width="820" alt="Settings General tab showing interface language, independent AI reply language with {targetlanguage}, and inactivity auto-stop">
</p>

<p align="center">
  <img src="docs/images/settings-updates.png" width="820" alt="Settings General bottom section showing Dock Icon disguise, Knowledge Base RAG master toggle, and Software Update v2.0">
</p>

---

## 🚀 Get Started

Requires **macOS 15.0+ (Sequoia)** on **Apple Silicon**. *(Built-in Apple Speech `SpeechAnalyzer` and Apple Offline Translation require macOS 26.0+, with low-latency translation strategy on macOS 26.4+; macOS 15 supports local **Hy-MT3 1.8B** Metal GPU translation, MLX ASR, Nemotron Core ML, Whisper, all Cloud STT engines, Google / DeepL / Ollama / Google Live Translation, WebRTC AEC3, Micro-RAG, Auto-Updater, and Stealth Mode in full.)*

### Option 1 · Download Prebuilt App *(Recommended — No Xcode needed)*

1. Download `Meeting-Me-v3.1.1-macOS-arm64.dmg` (or `.zip`) from [**GitHub Releases**](https://github.com/Zonghang-FU/Meeting-Me/releases/latest).
2. Open the DMG and drag `Meeting Me.app` into `/Applications`.
3. Open Meeting Me from Applications. Version 3.1.1 is signed with Developer ID and notarized by Apple.

> Future updates can be installed directly from **Settings → General → Check for Updates** once the app is inside `/Applications`.

### Option 2 · Build from Source

Requires a compatible Xcode. Two commands and you're live:

```sh
./scripts/build.sh
open "dist/Meeting Me.app"
```

### First-Time Setup

1. 🌍 Pick your language anytime in **Settings → General** (11 languages or Follow System).
2. 🎧 Choose your meeting mode and audio devices in **Settings → Audio**, then click **Test Audio** to verify levels.
3. 🗣️ Download an Apple Speech offline pack or click **Download** on an MLX model in **Settings → Speech** (`uv` + Python 3.12 runtime installs automatically on demand).
4. 📚 *(Optional)* Enable **RAG Knowledge Base** in **Documents** (or **Settings → General**), download a local GGUF embedding model or pick Ollama / Online, link your project folders, and click **Build Index**.
5. ▶️ Hit **Start Meeting**! Live transcription and captions work great even without configuring any LLM.

Read [📖 GUIDE.en.md](GUIDE.en.md) for Core ML builds, WebRTC AEC3 compilation, RAG architecture details, MLX/`uv` troubleshooting, and custom shortcuts.

---

## 🔐 Privacy & Security Architecture

- **Single macOS Keychain Vault:** Every API key (all 12 AI providers, cloud STT services, translation providers, online rerankers) and **Google Cloud service account JSON** is encrypted in **macOS Keychain** (`local.meetingme.desktop`) — never written to plaintext config files, and Gemini keys are sent exclusively via HTTP headers (never in URL query strings).
- **100% Local Data Ownership:** Recordings, transcripts, summaries, and RAG vector stores live under `~/Documents/Meeting Me/{Settings, Meetings, Embedding}`. Zero telemetry, zero meeting bots.
- **Zero Background Footprint on Quit:** Closing the main window when idle or quitting Meeting Me synchronously shuts down all local worker processes (`llama-server` and `mlx_worker.py`) — nothing stays running in the background.
- Always obtain participant consent and follow your meeting, exam, or interview policies. For strictly offline use, review your primary/fallback engines, auto-summary, auto-update, and iCloud Drive sync settings.

## License

Copyright © 2026 Zonghang FU

Meeting Me is licensed under the [GNU General Public License, version 3 only](LICENSE) (`GPL-3.0-only`). This applies to the project’s own source code, scripts, documentation and assets. Third-party components and models retain their respective licenses.
