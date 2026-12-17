"""UI language: saved choice wins, every label stays localizable.

`MUSE_UI_TEXT` picks English, Chinese or Japanese at runtime, so the device can
switch language from the menu. These tests cover the locale module, that the
menu still compiles when the strings are no longer constants, that no screen
text escaped the macro, and that the Japanese text has glyphs to draw.
"""
import os
import re
import shlex
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
COMPONENT = ROOT / "components/muse"
FONTS = COMPONENT / "fonts"
CC = shlex.split(os.environ.get("CC", "cc"))
CJK = re.compile(r"[\u3000-\u303f\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uff00-\uffef]")
INCLUDES = ["-I", str(ROOT / "tests/link_fakes"), "-I", str(ROOT / "tests/passport_audio_stubs")]


def strip_comments(source):
    """Blanks out /* ... */ and // ... so only code and literals remain."""
    out, i, in_str = [], 0, False
    while i < len(source):
        ch = source[i]
        if in_str:
            out.append(ch)
            if ch == "\\" and i + 1 < len(source):
                out.append(source[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
        elif ch == '"':
            in_str = True
            out.append(ch)
            i += 1
        elif source.startswith("/*", i):
            end = source.find("*/", i + 2)
            end = len(source) if end < 0 else end + 2
            out.append(re.sub(r"[^\n]", " ", source[i:end]))
            i = end
        elif source.startswith("//", i):
            end = source.find("\n", i)
            end = len(source) if end < 0 else end
            out.append(" " * (end - i))
            i = end
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def call_spans(source, name):
    """Yields (start, end) of every `name(...)` call, parens balanced."""
    pos = 0
    while True:
        start = source.find(name + "(", pos)
        if start < 0:
            return
        depth, i, in_str = 0, start + len(name), False
        while i < len(source):
            ch = source[i]
            if in_str:
                if ch == "\\":
                    i += 1
                elif ch == '"':
                    in_str = False
            elif ch == '"':
                in_str = True
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        yield start, i + 1
        pos = i + 1


def top_level_args(inner):
    args, depth, cur, i, in_str = [], 0, [], 0, False
    while i < len(inner):
        ch = inner[i]
        if in_str:
            cur.append(ch)
            if ch == "\\" and i + 1 < len(inner):
                cur.append(inner[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
        elif ch == '"':
            in_str = True
            cur.append(ch)
        elif ch in "([{":
            depth += 1
            cur.append(ch)
        elif ch in ")]}":
            depth -= 1
            cur.append(ch)
        elif ch == "," and depth == 0:
            args.append("".join(cur))
            cur = []
        else:
            cur.append(ch)
        i += 1
    args.append("".join(cur))
    return [a.strip() for a in args]


def literal(text):
    match = re.fullmatch(r'"((?:[^"\\]|\\.)*)"', text)
    return match.group(1) if match else None


def screen_texts():
    """Every MUSE_UI_TEXT call and label table in the component: (en, zh, ja)."""
    texts = []
    for path in sorted(list(COMPONENT.glob("*.c")) + list(COMPONENT.glob("*.cpp"))):
        source = strip_comments(path.read_text())
        for start, end in call_spans(source, "MUSE_UI_TEXT"):
            args = top_level_args(source[start + len("MUSE_UI_TEXT("):end - 1])
            if len(args) == 3:
                texts.append((path.name,) + tuple(args))
        for match in re.finditer(r'\{ ("(?:[^"\\]|\\.)*"), ("(?:[^"\\]|\\.)*"), ("(?:[^"\\]|\\.)*") \}', source):
            if CJK.search(match.group(2)):
                texts.append((path.name, match.group(1), match.group(2), match.group(3)))
    return texts


class LocaleTest(unittest.TestCase):
    def build(self, tmp, config, saved, default):
        """Compiles muse_locale.c against a fake settings module."""
        Path(tmp, "sdkconfig.h").write_text(config)
        harness = Path(tmp) / "locale_harness.c"
        harness.write_text(
            '''#include <stdio.h>
#include <string.h>
#include "muse_locale.h"

/* muse_settings, faked: the saved value and the last write. */
static int saved = SAVED;
int muse_settings_lang(void) { return saved; }
static int written = -1;
void muse_settings_set_lang(int lang) { written = lang; }

int main(void)
{
    printf("%s|%s|%s|", muse_locale_text("en", "zh", "ja"), muse_locale_text("a", NULL, NULL),
           muse_locale_text("a", "b", NULL));
    if (muse_locale_lang() != DEFAULT) return 1;
    muse_locale_init();
    printf("%s", muse_locale_text("en", "zh", "ja"));
    if (written != -1) return 2;
    if (muse_locale_next(MUSE_LANG_EN) != MUSE_LANG_ZH) return 3;
    if (muse_locale_next(MUSE_LANG_ZH) != MUSE_LANG_JA) return 4;
    if (muse_locale_next(MUSE_LANG_JA) != MUSE_LANG_EN) return 5;
    muse_locale_set(MUSE_LANG_JA);
    if (written != MUSE_LANG_JA || muse_locale_lang() != MUSE_LANG_JA) return 6;
    if (strcmp(muse_locale_text("en", "zh", "ja"), "ja") != 0) return 7;
    muse_locale_set(MUSE_LANG_ZH);
    if (strcmp(muse_locale_text("en", "zh", "ja"), "zh") != 0) return 8;
    muse_locale_set((muse_lang_t)MUSE_LANG_COUNT);
    if (muse_locale_lang() != MUSE_LANG_EN) return 9;
    return 0;
}
'''.replace("SAVED", str(saved)).replace("DEFAULT", default)
        )
        binary = Path(tmp) / "locale_harness"
        built = subprocess.run(
            [*CC, "-std=c11", "-Wall", "-Wextra", "-Werror", "-Wno-unused-variable",
             "-I", tmp, "-I", str(COMPONENT), *INCLUDES,
             str(COMPONENT / "muse_locale.c"), str(harness), "-o", str(binary)],
            capture_output=True, text=True)
        self.assertEqual(built.returncode, 0, built.stdout + built.stderr)
        run = subprocess.run([str(binary)], capture_output=True, text=True)
        self.assertEqual(run.returncode, 0, "%s %s" % (run.returncode, run.stderr))
        return run.stdout

    def test_passport_defaults_to_chinese_and_remembers_the_choice(self):
        config = "#pragma once\n#define CONFIG_MUSE_BOARD_FOLOTOY_PASSPORT 1\n"
        with tempfile.TemporaryDirectory() as tmp:
            text = self.build(tmp, config, -1, "MUSE_LANG_ZH")
        # Before init: the board default. After init: the saved choice.
        self.assertEqual((text.split("|")[0], text.split("|")[-1]), ("zh", "zh"), text)

    def test_other_boards_default_to_english(self):
        with tempfile.TemporaryDirectory() as tmp:
            text = self.build(tmp, "#pragma once\n", -1, "MUSE_LANG_EN")
        self.assertEqual((text.split("|")[0], text.split("|")[-1]), ("en", "en"), text)

    def test_saved_language_overrides_the_board_default(self):
        config = "#pragma once\n#define CONFIG_MUSE_BOARD_FOLOTOY_PASSPORT 1\n"
        with tempfile.TemporaryDirectory() as tmp:
            # Saved Japanese on a Passport: init() switches before any label.
            text = self.build(tmp, config, 2, "MUSE_LANG_ZH")
        self.assertEqual((text.split("|")[0], text.split("|")[-1]), ("zh", "ja"), text)


class MenuCompileTest(unittest.TestCase):
    """The menu tables no longer hold constants, so compile the real file."""

    def compile_menu(self, tmp, config):
        Path(tmp, "sdkconfig.h").write_text(config)
        result = subprocess.run(
            [*CC, "-std=c11", "-Wall", "-Wextra", "-Werror", "-Wno-unused-variable",
             "-Wno-format-nonliteral",
             "-I", str(ROOT / "tests/menu_stubs"), "-I", tmp,
             "-I", str(ROOT / "tests/link_fakes"),
             "-I", str(ROOT / "tests/passport_audio_stubs"),
             "-I", str(COMPONENT), "-I", str(ROOT / "components"),
             "-c", str(COMPONENT / "muse_menu.c"), "-o", str(Path(tmp) / "menu.o")],
            capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return (Path(tmp) / "menu.o").stat().st_size

    def test_menu_compiles_with_three_languages(self):
        with tempfile.TemporaryDirectory() as tmp:
            size = self.compile_menu(
                tmp, "#pragma once\n#define CONFIG_MUSE_BOARD_FOLOTOY_PASSPORT 1\n#define CONFIG_MUSE_PHONE_BRIDGE 1\n")
        self.assertGreater(size, 0)

    def test_menu_compiles_with_english_labels(self):
        with tempfile.TemporaryDirectory() as tmp:
            size = self.compile_menu(tmp, "#pragma once\n#define CONFIG_MUSE_PHONE_BRIDGE 0\n")
        self.assertGreater(size, 0)


class UiTextTest(unittest.TestCase):
    """Every string a person reads goes through MUSE_UI_TEXT."""

    def test_every_label_keeps_three_languages(self):
        texts = screen_texts()
        self.assertGreater(len(texts), 100)
        for name, en, zh, ja in texts:
            english, chinese, japanese = literal(en), literal(zh), literal(ja)
            self.assertIsNotNone(japanese, "%s: third argument must be a Japanese literal" % name)
            self.assertTrue(japanese, "%s: empty Japanese text" % name)
            self.assertIsNotNone(chinese, "%s: second argument must be a Chinese literal" % name)
            self.assertTrue(chinese, "%s: empty Chinese text" % name)
            # The English side stays ASCII; boards without the CJK font read it.
            # An icon macro may lead it: LV_SYMBOL_DOWN " Down".
            self.assertIn('"', en, "%s: first argument must hold English text" % name)
            self.assertIsNone(CJK.search(en), "%s: non-ASCII English text %r" % (name, en))
            self.assertIsNotNone(CJK.search(japanese), "%s: Japanese text is not Japanese" % name)
            # Format specifiers must survive translation.
            for spec in re.findall(r"%[-#0-9.]*[a-zA-Z%]", english or ""):
                self.assertEqual((english or "").count(spec), japanese.count(spec),
                                 "%s: %r is missing from the Japanese text" % (name, spec))
                self.assertEqual(chinese.count(spec), japanese.count(spec),
                                 "%s: %r is missing from the Japanese text" % (name, spec))

    def test_no_screen_text_bypasses_the_macro(self):
        for path in sorted(list(COMPONENT.glob("*.c")) + list(COMPONENT.glob("*.cpp"))):
            source = strip_comments(path.read_text())
            masked = list(source)
            for start, end in call_spans(source, "MUSE_UI_TEXT"):
                for i in range(start, end):
                    if masked[i] != "\n":
                        masked[i] = " "
            remaining = "".join(masked)
            # Label tables keep the languages side by side: { "Volume", "音量", "音量" }.
            remaining = re.sub(
                r'\{\s*"(?:[^"\\]|\\.)*"\s*,\s*"(?:[^"\\]|\\.)*"\s*,\s*"(?:[^"\\]|\\.)*"\s*\}', "{}", remaining)
            for text in re.finditer(r'"(?:[^"\\]|\\.)*"', remaining):
                self.assertIsNone(CJK.search(text.group(0)),
                                  "%s: untranslated text %s" % (path.name, text.group(0)))


class JapaneseFontTest(unittest.TestCase):
    """The Japanese font must carry every glyph its UI strings need."""

    def glyphs(self):
        source = (FONTS / "passport_font_16_ja.c").read_text()
        return {int(cp, 16) for cp in re.findall(r"/\* U\+([0-9A-F]+) ", source)}

    def test_font_covers_every_japanese_string(self):
        glyphs = self.glyphs()
        missing = set()
        for name, _en, _zh, ja in screen_texts():
            text = literal(ja) or ""
            for ch in text:
                if ord(ch) > 0x7E and ord(ch) not in glyphs:
                    missing.add("%s:%s" % (name, ch))
        self.assertFalse(missing, sorted(missing))

    def test_symbol_inventory_matches_the_font(self):
        inventory = (FONTS / "passport_font_16_ja_symbols.txt").read_text()
        self.assertEqual(len(inventory), len(set(inventory)), "duplicate symbols")
        self.assertEqual({ord(c) for c in inventory}, self.glyphs())

    def test_font_is_a_quarter_of_the_chinese_font(self):
        # The app slots have ~5% headroom on the Passport.
        self.assertLess((FONTS / "passport_font_16_ja.c").stat().st_size * 4,
                        (FONTS / "passport_font_16.c").stat().st_size)


if __name__ == "__main__":
    unittest.main()
