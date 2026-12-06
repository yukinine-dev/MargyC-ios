# MargyC for iOS

A SwiftUI port of the [MargyC](../README.md) mod. **It is not a patch of the Claude app.** iOS does not
allow the approach the Android mod uses (`patcher.py` decompiles an APK, patches smali and re-signs it;
an App Store IPA is encrypted and cannot be repackaged like that). So this is a standalone app that talks
to Claude through the Anthropic API with your own API key, and brings over the parts of the mod that make
sense outside the Claude app.

## Using your subscription (no API credits)

The **Claude** tab opens claude.ai in an in-app browser. Sign in there **with email** (Google sign-in does not
work in embedded browsers) and chat on your normal subscription; the login is kept between launches. On top of the
page the app applies the theme and accent (CSS variables), font, seasonal effects, the Clawd pet and the message
counter for the stats. The CSS variable names are written from memory and may need adjusting when claude.ai changes.

Not available on this tab: system prompt presets, meme models and in-chat search/export — they need the app's own
requests, which the website does not let us change. They work in the **API** tab, which needs an API key.

## What is ported

| Android mod | iOS app |
|---|---|
| Theme gallery (AMOLED, Catppuccin, Nord, Dracula, Gruvbox, Tokyo Night, Sepia) | ✅ same ten-colour ramps, **Themes** tab |
| Accent colour, font, light/dark | ✅ |
| Seasonal effects (snow, leaves, petals, stars) | ✅ |
| Greetings by time of day, custom phrases, `{name}` | ✅ |
| Streamer mode | ✅ hides your name in the greeting |
| System prompt presets (hidden context) | ✅ sent as `system` with every message |
| Meme models ("Fable 6969") | ✅ a real model answers with its own system prompt |
| Clawd pet over the message box | ✅ draggable, jumps on tap, types while Claude answers |
| Clawd game | ✅ same physics constants |
| Claude in numbers (stats) | ✅ messages, days, streak, best day, favourite model, hours chart |
| Conversation export to `.md`, open a `.md` as a chat | ✅ share sheet / file importer |
| Search in chat, character counter | ✅ |
| App lock | ✅ Face ID / Touch ID / passcode, hidden in the app switcher |

## What is not ported

- **Russian translation of the Claude app, model descriptions from the server, the splash screen,
  wallpaper, app-icon choice.** They all patch the Claude app itself.
- **`.mcmod` plugins.** They are compiled Dalvik code loaded into the Claude process.
- **Home screen widget.** Needs a separate WidgetKit target and an App Group.
- **Updater, crash log.** The App Store / TestFlight and Xcode do that on iOS.
- **Signing in to claude.ai.** Not possible from a third-party app; use an API key
  ([console.anthropic.com](https://console.anthropic.com/settings/keys)). API usage is billed separately from a Claude subscription.

If you want the real thing — hooks inside the Claude iOS app — that would be a Theos/Substrate tweak on a
decrypted IPA of a jailbroken or sideloaded device. That is a different project.

## Build

You need a Mac with Xcode 15+.

```sh
brew install xcodegen
cd ios
xcodegen generate
open MargyC.xcodeproj
```

Pick your team in *Signing & Capabilities* and run on a device or simulator. The project targets iOS 17.
The `iOS build` GitHub workflow does the same without signing.

> ⚠️ This code was written on Linux and has **not been compiled or run yet**. Expect to fix a few compiler
> errors on the first build; the CI workflow will show them.

## Layout

| Path | |
|---|---|
| `project.yml` | XcodeGen project description |
| `MargyC/Models` | settings store, themes, stats, prompts and greetings, conversations |
| `MargyC/Services` | Anthropic streaming client, Keychain |
| `MargyC/Views` | chat, themes, stats, game, Mods screen, Clawd drawing |

## License

GPL-3.0 like the rest of the repository. The author attribution and the donation details on the **Mods**
screen must stay, see [NOTICE](../NOTICE).
