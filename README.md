<div align="center">

<img src="docs/images/icon.png" width="128" alt="Meeting Me">

# Meeting Me

**Your free, local AI meeting sidekick for Mac — ditch the pricey subscriptions!** ✨

Live GPU transcription · Bilingual captions · Context-aware Q&A · Instant audio-to-text — running natively right on your Mac 🚀

**💸 $0 Subscription · 🕵️ Free Stealth Mode · ⚡ Unlimited Local Minutes · 🔐 macOS Keychain Secrets · 🌍 4-Language UI & Replies**

![macOS](https://img.shields.io/badge/macOS-26.4%2B-black)
![Swift](https://img.shields.io/badge/Swift-Native-F05138)
![MLX](https://img.shields.io/badge/Apple_Silicon-MLX_GPU-16865c)
![Free](https://img.shields.io/badge/Subscription-%240-16865c)
![Keychain](https://img.shields.io/badge/Secrets-macOS_Keychain-0A84FF)
[![Download](https://img.shields.io/badge/Download-GitHub_Releases-16865c)](https://github.com/Zonghang-FU/Meeting-Me/releases/latest)

English · [简体中文](README.zh-CN.md) · [Français](README.fr.md) · [Español](README.es.md) · [🚀 Get Started](#get-started) · [📖 Guide (CN)](GUIDE.md)

<img src="docs/images/panel.png" width="550" alt="Meeting Me floating panel showing live transcript, translation, and a code answer">

</div>

Jump into a two-hour call in another language with smooth live captions, scroll back anytime you miss a sentence, and hit one shortcut when it’s your turn to speak — Meeting Me pulls the full context and drafts a natural, ready-to-say answer grounded in your own notes 💬 When the call wraps up, your split-track audio, timestamped transcript, and crisp summary stay right on your Mac.

**The whole workflow can run 100% locally!** Pair Apple Speech or MLX transcription with Apple offline translation and local Ollama — zero API bills, zero monthly limits. Built with native **English, Simplified Chinese, French, and Spanish** interfaces: switch languages anytime and every default prompt and AI reply switches right along with it.

---

## 🔥 Why Meeting Me instead of pricey Cluely?

[Cluely](https://cluely.com/pricing) is seriously expensive — especially its stealth mode (**Pro + Undetectability**), which costs a whopping **$249.99**! 💸

Meeting Me gives you stealth window protection, Apple Silicon GPU transcription, bilingual captions, editable prompts, and full-context AI Q&A in a fast native Mac app for **$0**.

| What matters to you | Meeting Me ✨ | [Cluely Pricing](https://cluely.com/pricing) |
| --- | --- | --- |
| 🕵️ Stealth mode & window protection | **100% free & built-in!** Window protection, brief hiding, click-through, Dock icon disguise, custom hotkeys | Expensive — stealth mode (**Pro + Undetectability**) costs **$249.99** |
| ⏱️ Long meetings & non-stop Q&A | **Free with zero local quotas or minute caps** | Starter caps AI replies & notes; unlimited requires pricey subscriptions |
| 🧠 Models & cost | **Total freedom:** run 100% offline for free, or bring your own API keys | Locked into recurring hosted plans |
| ✍️ Prompts & context files | **Customize every action prompt** and attach unlimited PDFs, docs, code, or notes | Starter limits custom instructions & files |
| 🌍 Multilingual UI & answers | **Native EN / ZH / FR / ES UI** — default prompts & AI replies match your language | Hosted defaults |
| 🔐 Secrets & data privacy | **All API keys & Google service accounts are stored exclusively in macOS Keychain**; files stay local, no meeting bot | Cloud-hosted processing |

> 💡 Window sharing protection depends on macOS and your conferencing client and cannot guarantee invisibility under every full-screen share or recorder. Always verify from the receiving side first.

---

## ⚡ Native Mac speed that feels effortless

Pure **Swift, SwiftUI, and Core Audio** in a tiny **~14 MB** app bundle (models download on demand). No heavy Electron bloat — if you only use Apple Speech, you don't even need Python or MLX installed!

| Pick your vibe | Engine |
| --- | --- |
| 🏃 Fastest zero-setup start | **Apple Speech** — download an offline pack and go |
| 🚀 Max out your Apple Silicon GPU | **MLX** — Nemotron 3.5 or Qwen3-ASR 0.6B & 1.7B |
| 🧩 System-managed acceleration | **Core ML** — Nemotron 3.5 across Apple hardware |
| ☁️ Bring your favorite service | **Google Cloud Speech, Groq, Soniox**, or your own **whisper.cpp** |

📊 **Real M1 Max benchmark:** On a 6.02-second English clip, warmed-up Nemotron finished in a median of **0.24s on MLX** and **1.42s on Core ML**! Blazing fast, zero friction.

🛡️ **Automatic failover:** If a cloud ASR engine hiccups, Meeting Me automatically falls back to your chosen local model and then Apple Speech — without ever triggering false switches during silence.

---

## 🎯 One compact panel, four awesome workflows

### 01 · 🎙️ Dual-track capture & live translation
Capture system audio and your microphone on separate tracks for online calls, or mic-only in person. Scroll the transcript and translation independently so checking an earlier point never disrupts live captions. Supports **Apple Offline, Google, DeepL, Ollama**, and **Google Live Translate**.

### 02 · 🎬 Watching a talk or foreign stream? Flip on Captions Mode

<p align="center"><img src="docs/images/subtitles.png" width="760" alt="Standalone bilingual captions"></p>

Capture system audio only in a sleek floating caption bar. Tweak font size, line count, opacity, and dark/light theme on the fly.

### 03 · 🤖 An AI assistant that actually follows the whole conversation
Drop in your agenda, resume, or project docs before the call. Every question includes timestamped turns and transcript revisions so follow-ups keep earlier constraints intact:

- **Question:** Pinpoints the exact unanswered question and all its constraints.
- **Answer:** Drafts a spoken-ready reply grounded in your own notes.
- **Recap & Follow-up:** Zoned out for a minute? Catch up instantly and get 3 sharp follow-up questions.
- **Screenshot & Region Capture:** Snap the full display or drag a region — renders crisp Markdown, syntax-highlighted code blocks, and one-click copy!

Edit every preset in **Settings → Prompts**, and switch freely between **Gemini, Groq, DeepSeek**, and any **OpenAI-compatible endpoint (including local Ollama)** with automatic model fallback.

### 04 · 📂 Already have a recording? Drop it in for instant transcripts & notes
Import local audio or video from **History**, click anywhere on the waveform to jump right to that moment, and export timestamped TXT files. Automatic post-meeting summaries use only the raw transcript — your private Q&A and background notes never leak into the summary.

---

## 🚀 Get started

Requires **macOS 26.4+** on **Apple Silicon**.

### Option 1 · Download Prebuilt App (No Xcode needed)

1. Download `Meeting-Me-v1.4-macOS-arm64.zip` from [**GitHub Releases**](https://github.com/Zonghang-FU/Meeting-Me/releases/latest).
2. Unzip and drag `Meeting Me.app` into `/Applications`.
3. Since this free open-source build is ad-hoc signed (not notarized with a paid Apple Developer ID), if macOS blocks the first launch, run once in Terminal:

```sh
xattr -dr com.apple.quarantine "/Applications/Meeting Me.app"
```

### Option 2 · Build from Source

Requires a compatible Xcode. Two commands and you're live:

```sh
./scripts/build.sh
open "dist/Meeting Me.app"
```

### First-time setup

1. 🌍 Pick your language anytime from the globe button in the sidebar or **Settings → General** (English, 简体中文, Français, Español, or Follow System).
2. 🎧 Choose your meeting mode and audio devices in **Audio**, then click **Test Audio** to check levels.
3. 🗣️ Download an Apple Speech pack or install an MLX model in **Speech**.
4. ▶️ Hit **Start Meeting**! Captions work great even without configuring any LLM.

Check [📖 GUIDE.md](GUIDE.md) for optional Core ML builds, model setup, shortcuts, and troubleshooting.

---

## 🔐 Privacy & security first

- **macOS Keychain storage:** Every API key (Gemini, Groq, DeepSeek, OpenAI-compatible, Google Cloud, Soniox, DeepL) and **Google Cloud service account JSON** is read from and written directly to **macOS Keychain** — never stored in plaintext config files.
- **Your files stay yours:** Recordings, transcripts, and summaries live in `~/Documents/Meeting Me`. Always obtain participant consent and follow your meeting, exam, or interview rules. For strictly offline use, review your primary/fallback engines, auto-summary, and iCloud Drive sync settings.

---

<div align="center">

**Zonghang FU** · Made with love in Paris ❤️

</div>
