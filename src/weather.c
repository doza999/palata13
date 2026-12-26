#include "weather.h"

#include <winhttp.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define WEATHER_HOST L"api.open-meteo.com"
#define WEATHER_OBJECT L"/v1/forecast?latitude=45.0428&longitude=41.9817&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m&timezone=auto"
#define WEATHER_ANSWER_SIZE 4096

typedef struct {
    HWND window;
    HANDLE thread;
    DozaWeatherHandler handler;
    int error;
    wchar_t answer[WEATHER_ANSWER_SIZE];
} WeatherJob;

static WeatherJob *g_job = NULL;

static void free_job(WeatherJob *job)
{
    if (!job)
        return;
    if (job->thread)
        CloseHandle(job->thread);
    HeapFree(GetProcessHeap(), 0, job);
}

static int parse_json_number(const char *text, double *value)
{
    const char *p = text;
    double result = 0.0;
    double scale = 0.1;
    int sign = 1;
    int digits = 0;
    int exponent = 0;
    int exponent_sign = 1;

    while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n')
        ++p;
    if (*p == '-') {
        sign = -1;
        ++p;
    } else if (*p == '+') {
        ++p;
    }
    while (*p >= '0' && *p <= '9') {
        digits = 1;
        result = result * 10.0 + (double)(*p - '0');
        ++p;
    }
    if (*p == '.') {
        ++p;
        while (*p >= '0' && *p <= '9') {
            digits = 1;
            result += (double)(*p - '0') * scale;
            scale *= 0.1;
            ++p;
        }
    }
    if (!digits)
        return 0;
    if (*p == 'e' || *p == 'E') {
        ++p;
        if (*p == '-') {
            exponent_sign = -1;
            ++p;
        } else if (*p == '+') {
            ++p;
        }
        if (*p < '0' || *p > '9')
            return 0;
        while (*p >= '0' && *p <= '9') {
            if (exponent > 308)
                return 0;
            exponent = exponent * 10 + (*p - '0');
            ++p;
        }
    }
    *value = sign * result * pow(10.0, (double)(exponent * exponent_sign));
    return isfinite(*value) != 0;
}

static int json_number(const char *json, const char *key, double *value)
{
    const char *found = strstr(json, key);
    const char *colon;
    if (!found)
        return 0;
    colon = strchr(found, ':');
    if (!colon)
        return 0;
    return parse_json_number(colon + 1, value);
}

static const wchar_t *weather_description(int code)
{
    switch (code) {
    case 0: return L"ясно";
    case 1: return L"преимущественно ясно";
    case 2: return L"переменная облачность";
    case 3: return L"пасмурно";
    case 45:
    case 48: return L"туман";
    case 51:
    case 53:
    case 55: return L"морось";
    case 56:
    case 57: return L"ледяная морось";
    case 61:
    case 63:
    case 65: return L"дождь";
    case 66:
    case 67: return L"ледяной дождь";
    case 71:
    case 73:
    case 75: return L"снег";
    case 77: return L"снежная крупа";
    case 80:
    case 81:
    case 82: return L"ливень";
    case 85:
    case 86: return L"снегопад";
    case 95: return L"гроза";
    case 96:
    case 99: return L"гроза с градом";
    default: return L"изменчивая погода";
    }
}

static void set_error_answer(wchar_t *answer, size_t capacity)
{
    if (!answer || capacity == 0)
        return;
    _snwprintf(answer, capacity - 1,
               L"Не удалось получить погоду. Проверьте интернет-соединение и попробуйте ещё раз. У бесплатного сервиса также могут действовать лимиты.");
    answer[capacity - 1] = L'\0';
}

static int fetch_weather(wchar_t *answer, size_t capacity)
{
    HINTERNET session = NULL;
    HINTERNET connection = NULL;
    HINTERNET request = NULL;
    char response[65536];
    DWORD total = 0;
    int result = -1;

    if (!answer || capacity < 2)
        return -1;
    answer[0] = L'\0';
    ZeroMemory(response, sizeof(response));

    session = WinHttpOpen(L"DozaAgent/1.0", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
                          WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    if (!session)
        goto cleanup;
    WinHttpSetTimeouts(session, 5000, 5000, 10000, 10000);
    connection = WinHttpConnect(session, WEATHER_HOST, 443, 0);
    if (!connection)
        goto cleanup;
    request = WinHttpOpenRequest(connection, L"GET", WEATHER_OBJECT,
                                 NULL, WINHTTP_NO_REFERER,
                                 WINHTTP_DEFAULT_ACCEPT_TYPES, WINHTTP_FLAG_SECURE);
    if (!request)
        goto cleanup;
    WinHttpSetTimeouts(request, 5000, 5000, 10000, 10000);
    WinHttpAddRequestHeaders(request, L"Accept: application/json\r\n",
                             (DWORD)-1L, WINHTTP_ADDREQ_FLAG_ADD);
    if (!WinHttpSendRequest(request, WINHTTP_NO_ADDITIONAL_HEADERS, 0,
                            WINHTTP_NO_REQUEST_DATA, 0, 0, 0))
        goto cleanup;
    if (!WinHttpReceiveResponse(request, NULL))
        goto cleanup;
    {
        DWORD status = 0;
        DWORD status_size = sizeof(status);
        if (!WinHttpQueryHeaders(request,
                                 WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
                                 NULL, &status, &status_size, NULL) || status != 200)
            goto cleanup;
    }
    for (;;) {
        DWORD available = 0;
        DWORD read_bytes = 0;
        if (!WinHttpQueryDataAvailable(request, &available))
            goto cleanup;
        if (available == 0)
            break;
        if (available > sizeof(response) - total - 1)
            available = sizeof(response) - total - 1;
        if (available == 0)
            goto cleanup;
        if (!WinHttpReadData(request, response + total, available, &read_bytes))
            goto cleanup;
        total += read_bytes;
        if (read_bytes == 0)
            break;
    }
    response[total] = '\0';
    {
        double temperature;
        double feels_like;
        double humidity;
        double wind;
        double code_value;
        if (!json_number(response, "\"temperature_2m\"", &temperature) ||
            !json_number(response, "\"apparent_temperature\"", &feels_like) ||
            !json_number(response, "\"relative_humidity_2m\"", &humidity) ||
            !json_number(response, "\"wind_speed_10m\"", &wind) ||
            !json_number(response, "\"weather_code\"", &code_value))
            goto cleanup;
        _snwprintf(answer, capacity - 1,
                   L"В Ставрополе сейчас %ls. Температура %.1f °C, ощущается как %.1f °C. Влажность %.0f%%, ветер %.1f км/ч. Данные: Open-Meteo.",
                   weather_description((int)code_value), temperature, feels_like,
                   humidity, wind);
        answer[capacity - 1] = L'\0';
        result = 0;
    }

cleanup:
    if (request)
        WinHttpCloseHandle(request);
    if (connection)
        WinHttpCloseHandle(connection);
    if (session)
        WinHttpCloseHandle(session);
    if (result != 0)
        set_error_answer(answer, capacity);
    return result;
}

static DWORD WINAPI weather_worker(LPVOID parameter)
{
    WeatherJob *job = (WeatherJob *)parameter;
    job->error = fetch_weather(job->answer, WEATHER_ANSWER_SIZE);
    PostMessage(job->window, WM_DOZA_WEATHER, 0, (LPARAM)job);
    return 0;
}

int weather_request(HWND window, DozaWeatherHandler handler)
{
    WeatherJob *job;
    if (!window || !handler || g_job)
        return -1;
    job = (WeatherJob *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, sizeof(*job));
    if (!job)
        return -1;
    job->window = window;
    job->handler = handler;
    g_job = job;
    job->thread = CreateThread(NULL, 0, weather_worker, job, 0, NULL);
    if (!job->thread) {
        g_job = NULL;
        free_job(job);
        return -1;
    }
    return 0;
}

void weather_handle_message(LPARAM parameter)
{
    WeatherJob *job = (WeatherJob *)parameter;
    if (!job || job != g_job)
        return;
    g_job = NULL;
    if (job->handler)
        job->handler(job->answer, job->error);
    free_job(job);
}

void weather_shutdown(void)
{
    if (!g_job)
        return;
    if (WaitForSingleObject(g_job->thread, 12000) == WAIT_OBJECT_0) {
        WeatherJob *job = g_job;
        g_job = NULL;
        free_job(job);
    }
}
