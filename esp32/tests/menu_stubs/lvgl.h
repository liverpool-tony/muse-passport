/* Minimal LVGL surface for compiling muse_menu.c on the host. */
#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>

typedef struct _lv_obj_t lv_obj_t;
typedef struct { int dummy; } lv_font_glyph_dsc_t;
struct _lv_font_t;
typedef struct _lv_font_t {
    const struct _lv_font_t *fallback;
    bool (*get_glyph_dsc)(const struct _lv_font_t *font, lv_font_glyph_dsc_t *dsc, uint32_t letter, uint32_t letter_next);
} lv_font_t;
typedef struct { uint8_t dummy; } lv_color_t;
typedef struct _lv_timer_t lv_timer_t;
typedef int lv_align_t;
typedef int lv_obj_flag_t;

uint32_t lv_pct(int32_t x);
lv_color_t lv_color_hex(uint32_t c);
lv_color_t lv_color_black(void);
lv_obj_t *lv_obj_create(lv_obj_t *parent);
lv_obj_t *lv_label_create(lv_obj_t *parent);
void lv_obj_remove_style_all(lv_obj_t *obj);
void lv_obj_set_size(lv_obj_t *obj, int32_t w, int32_t h);
void lv_obj_set_width(lv_obj_t *obj, int32_t w);
void lv_obj_set_height(lv_obj_t *obj, int32_t h);
void lv_obj_set_pos(lv_obj_t *obj, int32_t x, int32_t y);
void lv_obj_align(lv_obj_t *obj, lv_align_t align, int32_t x, int32_t y);
void lv_obj_center(lv_obj_t *obj);
void lv_obj_add_flag(lv_obj_t *obj, lv_obj_flag_t flag);
void lv_obj_remove_flag(lv_obj_t *obj, lv_obj_flag_t flag);
void lv_obj_set_flag(lv_obj_t *obj, lv_obj_flag_t flag, bool on);
void lv_obj_move_foreground(lv_obj_t *obj);
void lv_obj_scroll_to_y(lv_obj_t *obj, int32_t y, int32_t anim);
void lv_obj_set_flex_flow(lv_obj_t *obj, int flow);
void lv_obj_set_scrollbar_mode(lv_obj_t *obj, int mode);
void lv_obj_set_style_text_font(lv_obj_t *obj, const lv_font_t *font, uint32_t sel);
void lv_obj_set_style_text_color(lv_obj_t *obj, lv_color_t color, uint32_t sel);
void lv_obj_set_style_bg_color(lv_obj_t *obj, lv_color_t color, uint32_t sel);
void lv_obj_set_style_bg_opa(lv_obj_t *obj, int32_t opa, uint32_t sel);
void lv_obj_set_style_pad_hor(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_radius(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_text_letter_space(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_text_line_space(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_transform_rotation(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_transform_pivot_x(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_transform_pivot_y(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_label_set_text(lv_obj_t *obj, const char *text);
const char *lv_label_get_text(const lv_obj_t *obj);
void lv_label_set_long_mode(lv_obj_t *obj, int mode);
int32_t lv_font_get_line_height(const lv_font_t *font);

extern lv_font_t lv_font_montserrat_12, lv_font_montserrat_14, lv_font_montserrat_16, lv_font_montserrat_20;
extern lv_font_t lv_font_unscii_8, lv_font_unscii_16;

#define LV_FONT_DECLARE(name) extern lv_font_t name

#define LV_ALIGN_TOP_MID 3
#define LV_ALIGN_LEFT_MID 4
#define LV_ALIGN_RIGHT_MID 5
#define LV_ALIGN_CENTER 8
#define LV_ALIGN_BOTTOM_LEFT 9
#define LV_ALIGN_BOTTOM_MID 10
#define LV_ALIGN_BOTTOM_RIGHT 11

#define LV_OPA_TRANSP 0
#define LV_OPA_COVER 255
#define LV_OBJ_FLAG_HIDDEN (1 << 0)
#define LV_OBJ_FLAG_CLICKABLE (1 << 1)
#define LV_OBJ_FLAG_SCROLLABLE (1 << 2)
#define LV_ANIM_OFF 0
#define LV_LABEL_LONG_MODE_WRAP 2
#define LV_FLEX_FLOW_COLUMN 2
#define LV_SCROLLBAR_MODE_OFF 0
#define LV_SYMBOL_DOWN "\xEF\x81\x93"
#define LV_SYMBOL_RIGHT "\xEF\x81\x94"
#define LV_FONT_MONTSERRAT_12 1
#define LV_FONT_MONTSERRAT_14 1
typedef struct { int dummy; } lv_image_dsc_t;
typedef struct _lv_display_t lv_display_t;
typedef struct _lv_indev_t lv_indev_t;

lv_obj_t *lv_screen_active(void);
lv_obj_t *lv_image_create(lv_obj_t *parent);
void lv_image_set_src(lv_obj_t *obj, const void *src);
lv_timer_t *lv_timer_create(void (*cb)(lv_timer_t *), uint32_t period, void *user_data);
void lv_obj_set_style_pad_all(lv_obj_t *obj, int32_t v, uint32_t sel);
void lv_obj_set_style_bg_opa_all(lv_obj_t *obj, int32_t v);
int32_t lv_obj_get_height(const lv_obj_t *obj);
