/* SPDX-License-Identifier: Apache-2.0 */
#pragma once
#include <stdbool.h>
#include "sdkconfig.h"

/*
 * Device UI language. Everything a person reads on the screen goes through
 * MUSE_UI_TEXT, which keeps the English, Chinese and Japanese text side by
 * side at the call site. The Passport starts in Chinese and other boards in
 * English; the saved choice wins once the user picks one. Service identifiers,
 * logs and the settings tile titles never change.
 */
typedef enum {
    MUSE_LANG_EN = 0,
    MUSE_LANG_ZH = 1,
    MUSE_LANG_JA = 2,
    MUSE_LANG_COUNT,
} muse_lang_t;

#if CONFIG_MUSE_BOARD_FOLOTOY_PASSPORT
#define MUSE_LANG_DEFAULT MUSE_LANG_ZH
#else
#define MUSE_LANG_DEFAULT MUSE_LANG_EN
#endif

/* All three languages stay at the call site. Use it where a table needs the
 * text before the language is known; read a field through muse_locale_text(). */
typedef struct {
    const char *en;
    const char *zh;
    const char *ja;
} label_pair_t;

/* Reads the saved language. Call once after muse_settings_init(). */
void muse_locale_init(void);
muse_lang_t muse_locale_lang(void);
/* Saves the choice and switches text now. Labels built at boot keep the old
 * language, so the caller restarts the device afterwards. */
void muse_locale_set(muse_lang_t lang);
/* The next language the menu offers. */
muse_lang_t muse_locale_next(muse_lang_t lang);
/* The string for the current language; NULL becomes an empty string. */
const char *muse_locale_text(const char *en, const char *zh, const char *ja);

#define MUSE_UI_TEXT(en, zh, ja) muse_locale_text((en), (zh), (ja))
