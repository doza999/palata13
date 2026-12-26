#ifndef DOZA_WEATHER_H
#define DOZA_WEATHER_H

#include <windows.h>

#define WM_DOZA_WEATHER (WM_APP + 101)

typedef void (*DozaWeatherHandler)(const wchar_t *answer, int error);

/* Запрос выполняется в фоновом потоке и не блокирует интерфейс. */
int weather_request(HWND window, DozaWeatherHandler handler);
void weather_handle_message(LPARAM parameter);
void weather_shutdown(void);

#endif
