<div align="center">

<img src="docs/images/icon.png" width="128" alt="Meeting Me">

# Meeting Me

**你的免费 Mac AI 会议外挂 · 告别天价订阅，把 Cluely 装进本地！** ✨

实时转录 · 双语字幕 · 懂上下文的会议问答 · 录音秒转文字 —— 直接跑在你 Mac 自己的 GPU 上，快到飞起 🚀

**💸 $0 订阅 · 🕵️ 免费隐身模式 · ⚡ 本地不限分钟 · 🔐 Keychain 钥匙串存密钥 · 🌍 中/英/法/西四语**

![macOS](docs/images/badges/macos.svg)
![Swift](docs/images/badges/swift.svg)
![MLX](docs/images/badges/mlx.svg)
![Free](docs/images/badges/free.svg)
![Keychain](docs/images/badges/keychain.svg)
[![Download](docs/images/badges/download.svg)](https://github.com/Zonghang-FU/Meeting-Me/releases/latest)

[English](README.md) · 简体中文 · [Français](README.fr.md) · [Español](README.es.md) · [🚀 快速开始](#快速开始) · [📖 完整指南](GUIDE.md)

<img src="docs/images/panel.png" width="560" alt="Meeting Me 实际界面，展示英文转录、中文翻译、追问建议和代码回答">

</div>

开一场两小时的全英文会议？边听边看顺滑的双语字幕，走神漏听随时往回翻！轮到你发言时，轻按一下快捷键，AI 秒懂前文追问、结合你的个人资料帮你组织好“直接能说出口”的答案 💬 散会之后，分轨录音、带时间戳的全文转录和结构化纪要全部稳稳留在你自己的 Mac 里。

**整套体验可以 100% 离线本地跑完！** 装好模型和语言包，用 MLX / Apple Speech 转录 + Apple 离线翻译 + 本机 Ollama 问答，一分钱 API 费都不用花。支持**简体中文、English、Français、Español** 四语界面，切哪种语言，所有预设提示词和 AI 回答就自动跟着切哪种语言！

---

## 🔥 为什么选 Meeting Me，而不是天价 Cluely？

[Cluely](https://cluely.com/pricing) 真的太贵了——尤其是大家最想要的**隐身模式（Pro + Undetectability）竟然要 $249.99**！💸

而 Meeting Me 直接把隐身模式、本地 GPU 转录、实时双语字幕、自定义提示词和全上下文 AI 问答全部做进了免费开源的 Mac 原生应用里，**$0 订阅，随你畅用**！

| 你最关心的事 | Meeting Me ✨ | [Cluely 官方方案](https://cluely.com/pricing) |
| --- | --- | --- |
| 🕵️ 隐身模式与窗口保护 | **全免费内置！** 窗口保护、限时隐藏、鼠标直通、Dock 伪装图标、全自定义快捷键一次给齐 | 价格昂贵，隐身模式（Pro + Undetectability）要价 **$249.99** |
| ⏱️ 长时间开会、疯狂提问 | **完全免费，本地转录和提问 0 配额限制** | 免费版 Starter 限制 AI 回答和笔记次数，畅用全靠高价订阅 |
| 🧠 模型自由与成本 | **想用啥就用啥**：全本地 0 成本，或接自己的 API Key 按量付费 | 绑定托管订阅，月月烧钱 |
| ✍️ 提示词与背景资料 | **每个按钮的提示词都能随便改**，无限丢入 PDF/Word/代码/简历做背景 | 免费版限制指令与文件数量 |
| 🌍 多语言界面与回答 | **原生中 / 英 / 法 / 西四语界面**，所有默认提示词与 AI 回答自动同步 | 以托管默认为准 |
| 🔐 密钥与数据安全 | **所有 API 密钥及 Google 服务账号均通过 macOS 钥匙串（Keychain）读写**；录音文件全留本地，无机器人进会 | 云端托管处理 |

> 💡 窗口保护依赖 macOS 与会议软件机制，无法保证所有录屏或整屏共享场景 100% 不可见，重要场合请先在接收端实测确认。

---

## ⚡ 原生 Mac 性能，轻快到上瘾

纯血 **Swift + SwiftUI + Core Audio** 打造，整个 App 只有约 **14 MB**（模型按需下载），不吃内存、不卡风扇。只用系统自带 Apple Speech 时，甚至连 Python 或 MLX 都不用装！

| 你想要怎么玩 | 选它就对了 |
| --- | --- |
| 🏃 零配置光速上手 | **Apple Speech** —— 下个离线语言包直接开用 |
| 🚀 榨干 Apple Silicon GPU | **MLX 加速** —— Nemotron 3.5 / Qwen3-ASR 0.6B & 1.7B |
| 🧩 系统级硬件调度 | **Core ML** —— Nemotron 3.5，由系统自动分配算力 |
| ☁️ 接入已有云端/自建服务 | **Deepgram 流式、OpenAI Whisper、ElevenLabs、Azure Speech、IBM Watson、NVIDIA Riva、Google Cloud、Groq、Soniox** 或本地 **whisper.cpp** |

📊 **本机实测（M1 Max）**：同一段 6.02 秒英文录音，Nemotron 预热后三次处理中位耗时仅 **MLX 0.24 秒**、**Core ML 1.42 秒**！快到几乎无感。[查看测试方法](GUIDE.md#本地识别)

🛡️ **自带掉线兜底**：联网识别万一报错，自动无缝切到你指定的本地模型，最后还有 Apple Speech 托底，静音或空结果绝不乱切。

---

## 🎯 一个小窗，解锁四种超爽用法

### 01 · 🎙️ 双轨转录 + WebRTC AEC3 去回声 + 实时双语字幕
线上会议把「系统声音」和「我的麦克风」拆成双轨分别录、分别转；外放开会时可一键开启纯进程内 **WebRTC AEC3 麦克风去回声与降噪**（不压低外放音量、不干扰 Zoom/Teams/浏览器）。支持可配置的**长时间无操作自动结束**（隐身模式下静默保存不弹主窗），以及 **Apple 离线翻译、Google、DeepL、Ollama** 和 **Google Live Translate**。

### 02 · 🎬 追剧、看外语网课？一键切「字幕模式」

<p align="center"><img src="docs/images/subtitles.png" width="760" alt="独立双语字幕窗口"></p>

只录系统声音，打开清爽的独立悬浮字幕条，拥有**独立字幕字号**、行数、背景透明度、深色/浅色皮肤调节；实时翻译模式还支持关闭「保存会议记录」，纯当外挂字幕用不占历史空间！

### 03 · 🤖 真正“听懂整场会”的 AI 助手
开会前把议程、简历或项目文档往里一拖，提问时 AI 能看到带精确时间戳的双路发言和前后追问脉络，连续追问不丢上下文：

- **刚才问了什么？** 精准捞出还没回答的问题和所有隐藏条件。
- **我应该怎么回答？** 结合你的真实资料，生成可以直接照着说的自然回答。
- **现在在聊什么？** 走神救星！瞬间理清当前话题，还能顺手给你 3 个高情商追问。
- **屏幕这段怎么解？** 整屏或自由框选截图发给 AI，代码块自动按比例精致排版 + 一键复制！
- **会议内临时联网搜索（`🌐 联网`）：** 需要查最新资料时一键临时开启（仅对当前会议生效），支持 **DeepSeek、Gemini、OpenAI、Anthropic、OpenRouter** 官方联网搜索并自动切换可用模型，关闭即恢复纯上下文回答。

在「设置 → 提示词」里，每个快捷按钮都能改成你的专属风格，并支持独立的**默认回答语言**（预选或自定义输入，通过 `{targetlanguage}` 变量传入，手动改写提示词可直接覆盖）：

> 用我的项目资料回答对方最后一个尚未解决的问题。先给一句可以直接说出口的结论，再给一个具体例子。资料里没有的数字不要猜。

支持 **OpenAI 原生、Anthropic (Claude)、Gemini、DeepSeek、OpenRouter、Groq、NVIDIA NIM、LiteLLM、Sidrune、9Router、AgentRouter** 及任意 **OpenAI 第三方/兼容接口（含本机 Ollama）**；菜单按需添加密钥与多模型、支持**鼠标拖拽排序**并自动故障转移，密钥统一保存在单条目 macOS 钥匙串保险库中！

### 04 · 📂 歌词同步回放 + 批量管理 + 设置与会议目录分离
打开「会议记录」，可导入本地音视频或回看历史会议：支持**音乐歌词式高亮同步回放**（单击定位、双击播放、智能防打扰滚动）、垂直对齐的波形与进度条、**批量删除**，且 `Settings/` 与 `Meetings/` 目录完全分离不怕误删配置。散会还能自动生成结构化纪要——总结严格只看原始转录，你的私密提问和背景资料绝不会混进去。

---

## 🚀 快速开始

需要 **Apple Silicon Mac** 与 **macOS 15.0+（Sequoia）**。*（系统原生 Apple Speech 离线识别与 Apple 离线翻译需要 macOS 26.0+，macOS 26.4+ 自动启用低延迟翻译策略；macOS 15 完整支持 Nemotron Core ML、MLX、Whisper、云端转录、Google / DeepL / Ollama / Google Live 翻译、WebRTC AEC3 与隐身模式。）*

### 方式一 · 直接下载免编译版（推荐，无需 Xcode）

1. 前往 [**GitHub Releases**](https://github.com/Zonghang-FU/Meeting-Me/releases/latest) 下载 `Meeting-Me-v1.7-macOS-arm64.dmg`（或 `.zip`）。
2. 双击打开 DMG 镜像，将 `Meeting Me.app` 拖入 `Applications`（应用程序）即可安装。
3. 由于免费开源发布包使用 ad-hoc 签名（未经过 Apple 付费公证），如果首次打开被 macOS 拦截，在终端执行一次：

```sh
xattr -dr com.apple.quarantine "/Applications/Meeting Me.app"
```

### 方式二 · 从源码自行编译

需要兼容的 Xcode，两行命令直接跑起来：

```sh
./scripts/build.sh
open "dist/Meeting Me.app"
```

### 首次使用配置

1. 🌍 可随时在「设置 → 通用」中切换语言（简体中文 / English / Français / Español）。
2. 🎧 在「声音」选好模式和设备，点一下「测试声音」确认电平跳动。
3. 🗣️ 在「转录」下好 Apple Speech 语言包，或一键下载 MLX 模型。
4. ▶️ 点「开始会议」开聊！只看字幕和转录的话，连大模型 API 都不用配。

想折腾 Core ML 构建、模型安装、自定义快捷键或排查问题？去翻 [📖 完整指南](GUIDE.md)！

---

## 🔐 隐私与安全设计

- **钥匙串级密钥保护**：所有 API 密钥（Gemini、Groq、DeepSeek、OpenAI 兼容、Google Cloud、Soniox、DeepL）以及 **Google Cloud 服务账号 JSON** 均严格通过 **macOS 钥匙串（Keychain）** 加密读写，绝不写入配置文件或明文落盘。
- **文件全归你所有**：录音、转录和纪要默认保存在 `~/Documents/Meeting Me`。开始前请确认参会者知情同意，并遵守会议、考试或面试规则。若追求 100% 离线，请同时检查主/备服务、自动总结以及 iCloud 文稿同步设置。

---

<div align="center">

**Zonghang FU** · Made with love in Paris ❤️

</div>
