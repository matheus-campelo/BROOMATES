## 14. Text and languages

Every text a player can read is in one gettext catalogue, `data/i18n/en.po`.
Its `msgid` is the Portuguese (pt_BR) source, as written in the code or scene, and its `msgstr` is the English.
`tests/text_catalogue_check.gd` refuses a text that is not there, has no English or changes the placeholders.

### Adding a text

- Write it in Portuguese where it is shown, and add the `msgid`/`msgstr` pair to `en.po`.
- A whole text put on a `Label`, `Label3D`, `Button` or `OptionButton`, in a scene or from code, translates on its own.
- A composed text does not: wrap each source part in `tr()` before formatting or joining it, as in `tr("VOO %d") % number`.
  In a static function use `String(TranslationServer.translate("..."))`.
- The same goes for a template with an action name: `InputGlyphs.live.text(tr("[{grab_interact}] Pegar"))`.
- A node that measures its own text measures `tr(text)`.
- Keep placeholders in the same order in both languages.
- A line that no player reads, or whose text is the same in every language, ends with `# untranslated: why`.

The check cannot tell a lone lowercase word from an identifier, such as `"caixa"`: put those in the catalogue by hand.

### Choosing the language

The settings panel of the main menu keeps `interface/language` in `settings.cfg`, `pt_BR` by default.
It cannot be changed in a room or a match, whose texts are already composed.

### Not yet covered

The market modules under `scenes/world/modules/` are exempt until their signs join the catalogue.
