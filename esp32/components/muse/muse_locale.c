/* SPDX-License-Identifier: Apache-2.0 */
#include "muse_locale.h"

#include "esp_log.h"

#include "muse_settings.h"

static const char *TAG = "muse_locale";

static muse_lang_t s_lang = MUSE_LANG_DEFAULT;

void muse_locale_init(void)
{
    int saved = muse_settings_lang();
    if (saved >= 0 && saved < MUSE_LANG_COUNT) {
        s_lang = (muse_lang_t)saved;
    }
    ESP_LOGI(TAG, "ui language: %s", muse_locale_lang() == MUSE_LANG_ZH ? "zh"
                                  : muse_locale_lang() == MUSE_LANG_JA ? "ja" : "en");
}

muse_lang_t muse_locale_lang(void)
{
    return s_lang;
}

muse_lang_t muse_locale_next(muse_lang_t lang)
{
    return (muse_lang_t)(((int)lang + 1) % MUSE_LANG_COUNT);
}

void muse_locale_set(muse_lang_t lang)
{
    s_lang = lang < MUSE_LANG_COUNT ? lang : MUSE_LANG_EN;
    muse_settings_set_lang((int)s_lang);
}

const char *muse_locale_text(const char *en, const char *zh, const char *ja)
{
    const char *text = s_lang == MUSE_LANG_ZH ? zh : s_lang == MUSE_LANG_JA ? ja : en;
    return text ? text : "";
}
