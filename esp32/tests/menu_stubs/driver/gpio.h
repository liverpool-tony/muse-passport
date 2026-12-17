#pragma once

/* The audio stubs carry the ESP-IDF GPIO surface; muse_board.h also needs the
 * pin type, which its own copy of the header does not declare. */
#include_next "driver/gpio.h"

#ifndef MUSE_TEST_GPIO_NUM_T
#define MUSE_TEST_GPIO_NUM_T
typedef int gpio_num_t;
#endif
