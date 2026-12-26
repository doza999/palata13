#ifndef DOZA_LOGIC_H
#define DOZA_LOGIC_H

#include <stddef.h>
#include <wchar.h>

/* Локальный ответ не обращается к сети и не имитирует внешнюю модель. */
void local_reply(const wchar_t *input, wchar_t *output, size_t output_size);
int local_calculate(const wchar_t *input, double *result);
int local_is_weather_request(const wchar_t *input);

#endif
