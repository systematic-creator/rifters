# Localization

UI text lives in [`Strings.luau`](../shared/src/shared/Strings.luau), keyed by dotted names and read with `Strings.get` (OT-030).
- **English is the source.** Other languages are tables keyed the same way.
- **Migrated so far:** only the settings panel. The HUD, faction panel, shop and tutorial move in a later task. `Tutorial.luau` and `TutorialHints.luau` keep their own copy tables (D25) until then.
- **Not migrated by OT-030:** `Hints.luau` has no text of its own; its labels come from `Controls` and its glyphs from `Device`, so they move with those modules.

## Using a string

```lua
local Strings = require(Shared:WaitForChild("Strings"))
label.Text = Strings.get("settings.title")                                    -- "Settings"
label.Text = Strings.get("settings.scale_value", { name = "HUD", percent = 125 }) -- "HUD 125%"
```

Lookup order for `Strings.get(key, args?, locale?)`:
1. The string in `locale`, or the current locale if none is given.
2. The English string.
3. The key itself, so a missing string is visible on screen and easy to spot.

**Placeholders:**
- They are written `{name}`, where `name` is a plain identifier (letters, digits, `_`).
- A missing argument stays on screen as `{name}` rather than vanishing.
- The same placeholder may appear more than once.

**Locale:**
- The client picks its locale once with `Strings.setLocale(Strings.localeFor(LocalizationService.RobloxLocaleId))`; `SettingsPanel.mount` does this.
- `localeFor` is pure. It tries an exact table (`pt-br`), then the language part (`pt`), then English.

## Adding a string

1. Add the key under its screen's group in `Strings.en`, for example `["shop.buy"] = "Buy"`. Keys match `^[a-z0-9_]+(%.[a-z0-9_]+)+$`: the screen first, then the item.
2. If it has placeholders, add an example to `Strings.examples` (it fills the CSV's Example column).
3. Use it with `Strings.get("shop.buy")`.
4. Re-export the CSV with `lune run games/extract/tools/strings_csv.luau` and commit `docs/localization-en.csv`. A test fails if the CSV is stale.

## Adding a language

1. Add a table, for example `Strings.pt = { ["settings.title"] = "Configurações", ... }`, with only the keys you translate (the rest fall back to English).
2. Register it: `Strings.locales.pt = Strings.pt`. Use the Roblox locale id (`pt-br`) for a regional variant.
3. Re-run the CSV tool. Each locale becomes a column.
4. Alternatively, translate in the Creator Hub: upload `docs/localization-en.csv` under Localization > Localization Table, or import it with Studio's Localization Tools, and let Roblox's translators fill the columns.
   - The columns are Roblox's format: `Key, Source, Context, Example`, then one per locale.
   - Roblox uses the same `{name}` placeholder syntax.

## Plurals

`Strings.get` has no plural rules. Use one key per form, for example `inventory.items_one = "{count} item"` and `inventory.items_other = "{count} items"`, and pick the key in code (`count == 1`). Languages with more forms add their own keys (`_few`, `_many`) when they arrive.

## Rules

- **No sentences built by concatenation.** Word order changes between languages, so a whole sentence is one string with placeholders: `"{name} cut you. Run!"`, not `name .. " cut you. Run!"`.
- **No text in images.** Icons and glyphs only; words go through `Strings`.
- **Length:** keep strings under 120 characters unless a comment next to the key says why (a test enforces the cap). German and French run about 30 % longer than English, so leave room in the UI.
- **Keys never change meaning.** If the text changes meaning, add a new key so old translations are not shown for the new text.
- **13+ friendly, plain English** (see `docs/design.md`).
