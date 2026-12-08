<div align="center">

<img src="docs/images/icon.png" width="128" alt="Meeting Me">

# Meeting Me

**Votre copilote IA gratuit et local pour réunions sur Mac — fini les abonnements hors de prix !** ✨

Transcription en direct sur GPU · Sous-titres bilingues · Q&R intelligentes · Audio vers texte en un clic — 100 % natif sur votre Mac 🚀

**💸 0 $ d’abonnement · 🕵️ Mode discret gratuit · ⚡ Minutes locales illimitées · 🔐 Clés dans le Trousseau macOS · 🌍 Interface & réponses en 4 langues**

![macOS](docs/images/badges/macos.svg)
![Swift](docs/images/badges/swift.svg)
![MLX](docs/images/badges/mlx.svg)
![Free](docs/images/badges/free.svg)
![Keychain](docs/images/badges/keychain.svg)
[![Download](docs/images/badges/download.svg)](https://github.com/Zonghang-FU/Meeting-Me/releases/latest)

[English](README.md) · [简体中文](README.zh-CN.md) · Français · [Español](README.es.md) · [🚀 Démarrage rapide](#démarrage-rapide) · [📖 Guide](GUIDE.fr.md)

<img src="docs/images/panel.png" width="550" alt="Fenêtre flottante Meeting Me affichant la transcription, la traduction et une réponse avec code">

</div>

Suivez une réunion en langue étrangère avec des sous-titres ultra fluides, remontez dans l’échange si vous avez manqué une phrase et appuyez sur un raccourci quand c’est à votre tour de parler : Meeting Me comprend tout le fil de la discussion et prépare une réponse naturelle basée sur vos propres notes 💬 Une fois l’appel terminé, l’audio multipiste, la transcription horodatée et le compte rendu restent bien au chaud sur votre Mac.

**Tout peut fonctionner 100 % hors ligne sur votre Mac !** Associez Apple Speech ou MLX, la traduction hors ligne d’Apple et Ollama en local : zéro facture d’API, zéro quota mensuel. Meeting Me intègre des interfaces complètes en **français, anglais, chinois simplifié et espagnol** : changez de langue à tout moment et tous les prompts par défaut ainsi que les réponses de l’IA basculent instantanément dans cette langue !

---

## 🔥 Pourquoi choisir Meeting Me plutôt que Cluely ?

[Cluely](https://cluely.com/pricing) coûte une fortune — et surtout son mode discret (**Pro + Undetectability**) grimpe jusqu’à **249,99 $** ! 💸

Meeting Me vous offre gratuitement la protection de fenêtre, la transcription locale sur GPU Apple Silicon, les sous-titres bilingues, des prompts 100 % éditables et un assistant IA complet dans une app Mac ultra légère à **0 $**.

| Ce qui compte pour vous | Meeting Me ✨ | [Tarifs Cluely](https://cluely.com/pricing) |
| --- | --- | --- |
| 🕵️ Mode discret & protection | **Inclus gratuitement !** Protection au partage d’écran, masquage éclair, clic traversant, icône Dock personnalisée, raccourcis | Très cher — le mode discret (**Pro + Undetectability**) coûte **249,99 $** |
| ⏱️ Longues réunions & questions à volonté | **Gratuit, sans quota local ni limite de minutes** | Le plan Starter plafonne les réponses IA et notes ; l’illimité coûte très cher |
| 🧠 Liberté des modèles | **Vos règles :** 100 % local gratuit ou vos propres clés API | Bloqué sur un abonnement hébergé récurrent |
| ✍️ Prompts et documents | **Modifiez chaque bouton/prompt** et joignez autant de PDF, docs, notes ou code que voulu | Personnalisation et fichiers limités en Starter |
| 🌍 Interface & réponses multilingues | **FR / EN / ZH / ES intégrés** — prompts par défaut et réponses IA synchronisés | Paramètres hébergés par défaut |
| 🔐 Clés & confidentialité | **Toutes les clés API et comptes de service Google sont lus/enregistrés via le Trousseau macOS (Keychain)** ; fichiers locaux, aucun bot en réunion | Traitement dans le cloud |

> 💡 La protection de fenêtre repose sur macOS et l’app de visioconférence et ne garantit pas l’invisibilité dans tous les modes de partage d’écran complet ou d’enregistrement. Vérifiez toujours côté destinataire.

---

## ⚡ Des performances natives Mac bluffantes

Écrit en **Swift, SwiftUI et Core Audio**, le bundle ne pèse qu’environ **14 Mo** (modèles téléchargés à la demande). Zéro lourdeur : si vous utilisez Apple Speech, pas même besoin d’installer Python ou MLX !

| Votre style | Moteur conseillé |
| --- | --- |
| 🏃 Démarrage immédiat sans prise de tête | **Apple Speech** — téléchargez un pack hors ligne et c’est parti |
| 🚀 Puissance maximale du GPU Apple Silicon | **MLX** — Nemotron 3.5 ou Qwen3-ASR 0.6B & 1.7B |
| 🧩 Accélération gérée par macOS | **Core ML** — Nemotron 3.5 sur votre matériel Apple |
| ☁️ Vos services préférés | **Deepgram (Streaming), OpenAI Whisper, ElevenLabs, Azure Speech, IBM Watson, NVIDIA Riva, Google Cloud, Groq, Soniox** ou **whisper.cpp** |

📊 **Mesure réelle (M1 Max) :** sur un extrait anglais de 6,02 secondes, Nemotron préchauffé a mis une médiane de **0,24 s avec MLX** et **1,42 s avec Core ML** !

🛡️ **Bascule automatique :** si un moteur cloud rencontre une erreur, Meeting Me passe tout seul sur votre modèle local de secours puis sur Apple Speech, sans jamais basculer inutilement pendant un silence.

---

## 🎯 Une petite fenêtre, quatre usages géniaux

### 01 · 🎙️ Double piste audio, WebRTC AEC3 & traduction en direct
Enregistrez le son système et votre micro séparément en visio, ou uniquement le micro en présentiel. Activez l’**annulation d’écho WebRTC AEC3** intégrée sur haut-parleurs (sans baisser le volume ni perturber Zoom/Teams). Inclut un **arrêt automatique après inactivité** (silencieux en mode discret) et la compatibilité **Apple hors ligne, Google, DeepL, Ollama** et **Google Live Translate**.

### 02 · 🎬 Cours, conférences ou vidéos en VO ? Mode Sous-titres !

<p align="center"><img src="docs/images/subtitles.png" width="760" alt="Fenêtre autonome de sous-titres bilingues"></p>

Capturez uniquement le son système dans un bandeau de sous-titres épuré avec sa **taille de texte indépendante**, nombre de lignes, opacité, thème clair/sombre et une option **sans enregistrement** en mode Traduction en direct.

### 03 · 🤖 Une IA qui suit vraiment toute la conversation
Glissez votre ordre du jour, CV ou notes de projet avant l’appel. L’assistant suit chaque prise de parole horodatée et ses corrections :

- **Question :** Repère la dernière question en attente avec toutes ses contraintes.
- **Réponse :** Rédige une réponse prête à être prononcée, fidèle à vos documents.
- **Résumé & Relances :** Un moment d’inattention ? Rattrapez le sujet instantanément et obtenez 3 questions de suivi pertinentes.
- **Capture d’écran ou de zone :** Capturez l’écran ou sélectionnez une zone — rendu Markdown propre, blocs de code proportionnels et copie en un clic !
- **Recherche web par réunion (`🌐 Web`) :** Activez ponctuellement la recherche web pour la réunion en cours via **DeepSeek, Gemini, OpenAI, Anthropic** ou **OpenRouter** (bascule automatique et remise à zéro en fin d’appel).

Personnalisez chaque prompt dans **Réglages → Prompts** avec une **langue de réponse indépendante (`{targetlanguage}`)**, glissez-déposez l’ordre de priorité et choisissez parmi 12 fournisseurs : **OpenAI, Anthropic, Gemini, DeepSeek, OpenRouter, Groq, NVIDIA NIM, LiteLLM, Sidrune, 9Router, AgentRouter** et tout serveur **compatible OpenAI (dont Ollama en local)**.

### 04 · 📂 Lecture synchronisée façon paroles, suppression groupée & dossiers séparés
Importez un fichier audio ou vidéo ou réécoutez vos réunions depuis l’**Historique** : **lecture synchronisée façon paroles** (clic pour naviguer, double-clic pour lire, défilement intelligent), forme d’onde alignée, **suppression par lot** et dossiers `Settings/` et `Meetings/` séparés. Le compte rendu optionnel utilise uniquement la transcription brute.

---

## 🚀 Démarrage rapide

Nécessite un Mac **Apple Silicon** sous **macOS 15.0+ (Sequoia)**. *(Apple Speech `SpeechAnalyzer` et la traduction hors ligne Apple nécessitent macOS 26.0+, avec stratégie basse latence sous macOS 26.4+ ; macOS 15 prend entièrement en charge Nemotron Core ML, MLX, Whisper, ASR cloud, Google / DeepL / Ollama / Google Live Translate, WebRTC AEC3 et le mode discret.)*

### Option 1 · Télécharger l’application prête à l’emploi (sans Xcode)

1. Téléchargez `Meeting-Me-v1.7-macOS-arm64.dmg` (ou `.zip`) depuis [**GitHub Releases**](https://github.com/Zonghang-FU/Meeting-Me/releases/latest).
2. Ouvrez le DMG et glissez `Meeting Me.app` dans `Applications`.
3. Cette version gratuite utilise une signature ad-hoc (sans notarisation Apple payante). Si macOS bloque le premier lancement, exécutez une fois dans le Terminal :

```sh
xattr -dr com.apple.quarantine "/Applications/Meeting Me.app"
```

### Option 2 · Compiler depuis les sources

Nécessite un Xcode compatible. Deux commandes suffisent :

```sh
./scripts/build.sh
open "dist/Meeting Me.app"
```

### Premiers pas

1. 🌍 Changez de langue quand vous voulez dans **Réglages → Général** (Français, English, 简体中文, Español ou Système).
2. 🎧 Choisissez votre mode et vos périphériques dans **Audio**, puis cliquez sur **Tester l’audio**.
3. 🗣️ Téléchargez un pack Apple Speech ou installez un modèle MLX dans **Dictée**.
4. ▶️ Cliquez sur **Démarrer** ! Les sous-titres fonctionnent même sans configurer de LLM.

Voir [📖 GUIDE.fr.md](GUIDE.fr.md) pour Core ML, l’installation des modèles, les raccourcis et le dépannage.

---

## 🔐 Sécurité & confidentialité avant tout

- **Stockage dans le Trousseau macOS (Keychain) :** toutes les clés API (Gemini, Groq, DeepSeek, Compatible OpenAI, Google Cloud, Soniox, DeepL) ainsi que les **fichiers JSON de compte de service Google Cloud** sont exclusivement lus et enregistrés via le **Trousseau d’accès macOS (Keychain)** — jamais en clair dans un fichier de configuration.
- **Vos fichiers restent chez vous :** enregistrements, transcriptions et comptes rendus sont stockés dans `~/Documents/Meeting Me`. Pensez à obtenir le consentement des participants et à respecter les règles de vos réunions, examens ou entretiens. Pour un usage 100 % hors ligne, vérifiez vos moteurs principal/secours, le résumé automatique et la synchronisation iCloud.

---

<div align="center">

**Zonghang FU** · Made with love in Paris ❤️

</div>
