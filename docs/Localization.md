# Language packs

Meeting Me 3.1 has 11 interface languages. Select one in **Settings → General**. Follow System uses the primary macOS language and falls back to English. The app reads local resources only. Credits are in Chinese or English.

## Edit a translation

Edit the matching JSON file in [Languages](../Sources/MeetingMe/Languages). The English template is the key. A few ambiguous labels use a specific key such as `Edit.menu`. Change the value only. Preserve leading and trailing spaces, Markdown, shortcuts and placeholders. Edit the source files and rebuild the app so its signature remains valid.

## Add a message

Keep Chinese and English together in Swift.

```swift
tr("译文显示 \(count) 行", en: "Translation Lines \(count)", in: language)
```

Add the matching entry to each language pack. For example, the Japanese entry is

```json
"Translation Lines {0}": "翻訳 {0} 行"
```

Numbers start at zero in English interpolation order. Translations may change the order. The prompt variables `{target}` and `{targetlanguage}` are literal tokens. Keep both intact. Missing translations fall back to English.

## Add a language

1. Register the locale in `AppLanguage` in [Localization.swift](../Sources/MeetingMe/Localization.swift). The raw value must match the JSON filename without its extension.
2. Copy an existing pack and translate its values. Check the language direction in `interfaceLanguage` and keep speaker labels distinct.
3. Run `swift test --filter LanguagePackTests` and `bash scripts/build.sh`. Check the packaged app, including the narrow meeting panel, subtitle settings, keyboard shortcuts and window protection when switching languages.
