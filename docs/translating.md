# Translating

Each language is one file in `pkg/l10n/`, named by its code with `_` for `-` (`de.blood`, `pt_br.blood`,
`zh_cn.blood`). Translating a language means editing that file and nothing else. The English text is in
`english.blood`; `key.blood` lists the keys.

## Check and list what is missing

```sh
blood test pkg/l10n/ -k "lang de:" --show-output
```

Use the language's code (`pt-BR`, `zh-CN`, `zh-TW`, `zh-HK`, ...) and keep the colon. It prints how many
strings are missing, then each one as a line ready to paste, with the English still in it:

```blood
        .MenubarShown => "Show menu bar icon"
```

It fails when a translation's `{name}` marks differ from the English ones.

## Add strings

Paste the lines inside the `match`, above `_ => ""`, and replace the English between the quotes. Keep
`_ => ""` as the last arm: it serves every string without a translation, which then shows in English.
A key may appear once.

- Keep each `{name}` mark as it is. It may move within the sentence: `{keys}`, `{number}`, `{name}`, `{action}`.
- Inside the quotes write `\"` for a quote, `\\` for a backslash, `\n` for a line break and `$$` for a dollar sign.
- Keep `…`, and use your language's quotation marks in place of `“ ”`.
- Use the words macOS itself uses in your language, for example for Screen Recording, Accessibility, Space,
  Dock, menu bar and System Settings.
- `DeviceControl`, `SystemOverride`, `RecentlyRequested`, `OverrideProtections` and `ChooseApps` are what System Settings
  says from macOS 27 on. Only add them as macOS shows them in your language; until then they stay in English.
  `SystemOverride` is from Apple's support page 149699 in German, Spanish, Korean, Dutch, Thai and both traditional
  Chinese; the rest, and all of `OverrideProtections`, is from AltTab's `Localizable.strings` at commit 88e404ca, said to
  match macOS's own tables.
- Leave `Riffle`, `AltTab` (the original app) and `Blood` untranslated, the first two in Latin letters.
- `SearchWords...` are not shown: they are extra words the settings search matches. Keep the English
  words and add yours after them.
- Short is better: labels sit beside controls, and `Small`, `Medium`, `Large`, `Auto`, `Light`, `Dark`,
  `Start`, `Middle` and `End` share one row with their neighbours.

A string left alone falls back to English, so partial files are fine. Don't copy the English in to make a
string count as translated.

## See it

Set the language in the settings window (General), or render every page to PNG:

```sh
blood build settings.shots.main -o /tmp/riffle-shots
printf '[general]\nlanguage = "de"\n' > /tmp/de.toml
mkdir -p /tmp/shots-de && /tmp/riffle-shots /tmp/shots-de /tmp/de.toml
```
