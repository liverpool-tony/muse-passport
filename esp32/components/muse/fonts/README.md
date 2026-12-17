# Passport Chinese font

`passport_font_16.c` is generated from Adobe Source Han Sans CN Regular,
licensed under SIL Open Font License 1.1; see `SOURCE_HAN_LICENSE.txt`.
Source: https://github.com/adobe-fonts/source-han-sans/tree/release/SubsetOTF/CN

The checked-in symbol inventory covers printable ASCII, GB2312 (including
all 6,763 Chinese characters), standard Big5 CJK (13,061 traditional Chinese
characters, with overlap), and extra punctuation: 16,220 glyphs total. The
traditional repertoire is validated against the original font cmap before
generation. This preserves Muse text instead of applying lossy simplified
conversion. It does not cover arbitrary Unicode, all rare names, HKSCS or emoji.
LVGL shows placeholders for unsupported characters.

Generation uses `lv_font_conv@1.5.3`, size 16, 2 bpp, no compression or kerning.
The font's actual line height is 21 px. UI pagination uses this metric, not
the nominal point size. Bitmap data lives in read-only flash.

```sh
npx --yes --package lv_font_conv@1.5.3 lv_font_conv \
  --font /path/to/SourceHanSansCN-Regular.otf \
  --symbols "$(cat passport_font_symbols.txt)" \
  --size 16 --bpp 2 --format lvgl --no-compress --no-kerning \
  --lv-include lvgl.h --lv-font-name passport_font_16 \
  --output passport_font_16.c
```

Run `python3 -m unittest discover -s tests -p test_passport.py` from `esp32/`
to check the generated glyph inventory. Device rendering is a separate check.

## Passport Japanese font

`passport_font_16_ja.c` covers the Japanese UI and Japanese reply text:
hiragana, katakana, the punctuation the labels use, the 113 kanji those labels
need, and the 313 JIS level-1 kanji that the Chinese font lacks. 620 glyphs in
total (inventory in `passport_font_16_ja_symbols.txt`). It is generated from
Noto Sans JP Regular under SIL Open Font License 1.1, the same license as the
Chinese font; see `SOURCE_HAN_LICENSE.txt`.
Source: https://github.com/notofonts/noto-cjk/tree/main/Sans/SubsetOTF/JP

The menu and the portrait UI pick this font when the device language is
Japanese and `passport_font_16.c` otherwise. **The Japanese descriptor chains
to the Chinese font**, which already carries 2,638 of the 2,965 JIS level-1
kanji, and the Chinese font chains to the built-in Montserrat for ASCII. The
chain is set on a writable copy of the descriptor in `muse_menu.c` and
`muse_ui_passport.c`; the generated const data stays untouched.

```sh
npx --yes --package lv_font_conv@1.5.3 lv_font_conv \
  --font /path/to/NotoSansJP-Regular.otf \
  --symbols "$(cat passport_font_16_ja_symbols.txt)" \
  --size 16 --bpp 2 --format lvgl --no-compress --no-kerning \
  --lv-include lvgl.h --lv-font-name passport_font_16_ja \
  --output passport_font_16_ja.c
```

That chain is why full JIS level-1 coverage costs about 40 KB of glyph bitmaps
instead of the ~260 KB a standalone subset needs: only characters neither font
already carries ship here. Text outside the chain — rare names and JIS level 2 —
still shows placeholders, the same limitation the Chinese font has.

To extend the inventory, append characters to
`passport_font_16_ja_symbols.txt` and regenerate. `tests/test_locale.py` fails
when the inventory and the generated font disagree, or when a Japanese label
uses a glyph the font does not carry.
