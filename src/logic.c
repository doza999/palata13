#include "logic.h"

#include <windows.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <wchar.h>

static int contains_ci(const wchar_t *text, const wchar_t *needle)
{
    wchar_t a[2048];
    wchar_t b[256];
    size_t i;

    if (!text || !needle || wcslen(text) >= 2048 || wcslen(needle) >= 256)
        return 0;
    wcscpy(a, text);
    wcscpy(b, needle);
    CharLowerBuffW(a, (DWORD)wcslen(a));
    CharLowerBuffW(b, (DWORD)wcslen(b));
    for (i = 0; a[i]; ++i) {
        if (a[i] == L'ё')
            a[i] = L'e';
    }
    for (i = 0; b[i]; ++i) {
        if (b[i] == L'ё')
            b[i] = L'e';
    }
    return wcsstr(a, b) != NULL;
}

int local_is_weather_request(const wchar_t *input)
{
    if (!input)
        return 0;
    return contains_ci(input, L"погод") || contains_ci(input, L"температур") ||
           contains_ci(input, L"дожд") || contains_ci(input, L"снег") ||
           contains_ci(input, L"ветер");
}

static int only_math_characters(const wchar_t *text)
{
    size_t i;
    int digit = 0;
    int operation = 0;

    for (i = 0; text[i]; ++i) {
        wchar_t c = text[i];
        if (c >= L'0' && c <= L'9') {
            digit = 1;
        } else if (c == L'+' || c == L'-' || c == L'*' || c == L'/' ||
                   c == L'(' || c == L')' || c == L'.' || c == L',' ||
                   c == L' ' || c == L'\t') {
            if (c == L'+' || c == L'-' || c == L'*' || c == L'/')
                operation = 1;
        } else {
            return 0;
        }
    }
    return digit && operation;
}

/* Небольшой безопасный разбор арифметики: без eval и выполнения кода. */
typedef struct {
    const wchar_t *p;
    int error;
} MathParser;

static void math_space(MathParser *parser)
{
    while (*parser->p == L' ' || *parser->p == L'\t')
        ++parser->p;
}

static double math_expression(MathParser *parser);

static double math_number(MathParser *parser)
{
    double value = 0.0;
    double scale = 1.0;
    int digits = 0;
    int fraction = 0;

    math_space(parser);
    while (*parser->p >= L'0' && *parser->p <= L'9') {
        digits = 1;
        if (!fraction) {
            value = value * 10.0 + (double)(*parser->p - L'0');
        } else {
            scale *= 0.1;
            value += (double)(*parser->p - L'0') * scale;
        }
        ++parser->p;
    }
    if (*parser->p == L'.' || *parser->p == L',') {
        fraction = 1;
        ++parser->p;
        while (*parser->p >= L'0' && *parser->p <= L'9') {
            digits = 1;
            scale *= 0.1;
            value += (double)(*parser->p - L'0') * scale;
            ++parser->p;
        }
    }
    if (!digits) {
        parser->error = 1;
        return 0.0;
    }
    return value;
}

static double math_factor(MathParser *parser)
{
    double value;
    int negative = 0;

    math_space(parser);
    if (*parser->p == L'+' || *parser->p == L'-') {
        negative = (*parser->p == L'-');
        ++parser->p;
        math_space(parser);
    }
    if (*parser->p == L'(') {
        ++parser->p;
        value = math_expression(parser);
        math_space(parser);
        if (*parser->p != L')') {
            parser->error = 1;
            return 0.0;
        }
        ++parser->p;
    } else {
        value = math_number(parser);
    }
    return negative ? -value : value;
}

static double math_term(MathParser *parser)
{
    double value = math_factor(parser);

    for (;;) {
        wchar_t operation;
        double right;
        math_space(parser);
        operation = *parser->p;
        if (operation != L'*' && operation != L'/')
            break;
        ++parser->p;
        right = math_factor(parser);
        if (parser->error)
            return 0.0;
        if (operation == L'/') {
            if (fabs(right) < 1e-12) {
                parser->error = 2;
                return 0.0;
            }
            value /= right;
        } else {
            value *= right;
        }
    }
    return value;
}

static double math_expression(MathParser *parser)
{
    double value = math_term(parser);

    for (;;) {
        wchar_t operation;
        double right;
        math_space(parser);
        operation = *parser->p;
        if (operation != L'+' && operation != L'-')
            break;
        ++parser->p;
        right = math_term(parser);
        if (parser->error)
            return 0.0;
        value = operation == L'+' ? value + right : value - right;
    }
    return value;
}

int local_calculate(const wchar_t *input, double *result)
{
    MathParser parser;
    double value;

    if (!input || !result || !only_math_characters(input))
        return 0;
    parser.p = input;
    parser.error = 0;
    value = math_expression(&parser);
    math_space(&parser);
    if (parser.error || *parser.p != L'\0' || !isfinite(value))
        return 0;
    *result = value;
    return 1;
}

static void set_reply(wchar_t *output, size_t output_size, const wchar_t *text)
{
    if (!output || output_size == 0)
        return;
    wcsncpy(output, text ? text : L"", output_size - 1);
    output[output_size - 1] = L'\0';
}

static void reply_time(wchar_t *output, size_t output_size)
{
    SYSTEMTIME now;
    wchar_t date[128];
    wchar_t time[128];
    int date_len;
    int time_len;

    if (output_size < 2) {
        set_reply(output, output_size, L"");
        return;
    }
    GetLocalTime(&now);
    date_len = GetDateFormatW(LOCALE_USER_DEFAULT, DATE_SHORTDATE, &now, NULL, date, 128);
    time_len = GetTimeFormatW(LOCALE_USER_DEFAULT, 0, &now, NULL, time, 128);
    if (date_len && time_len) {
        _snwprintf(output, output_size - 1, L"Сейчас %ls, %ls.", time, date);
        output[output_size - 1] = L'\0';
    } else {
        set_reply(output, output_size, L"Не удалось прочитать системные время и дату.");
    }
}

void local_reply(const wchar_t *input, wchar_t *output, size_t output_size)
{
    double result;

    if (!output || output_size == 0)
        return;
    output[0] = L'\0';
    if (!input)
        input = L"";

    if (!*input) {
        set_reply(output, output_size, L"Напишите сообщение или выберите один из быстрых вопросов ниже.");
        return;
    }
    if (contains_ci(input, L"привет") || contains_ci(input, L"здравствуй") ||
        contains_ci(input, L"добрый день") || contains_ci(input, L"доброе утро")) {
        set_reply(output, output_size, L"Привет! Я Алина, голосовой помощник DozaAgent. Рада тебя видеть. Чем занимаемся?");
    } else if (contains_ci(input, L"кто ты") || contains_ci(input, L"как тебя зовут")) {
        set_reply(output, output_size, L"Я Алина — локальный помощник проекта DozaAgent. У меня нет тела: я общаюсь текстом и системным голосом.");
    } else if (contains_ci(input, L"автор") || contains_ci(input, L"theamnesty") ||
               contains_ci(input, L"телеграм") || contains_ci(input, L"telegram") ||
               contains_ci(input, L"создал") || contains_ci(input, L"создала") ||
               contains_ci(input, L"разработ")) {
        set_reply(output, output_size, L"Меня и проект DozaAgent создал автор doza. Telegram: @TheAmnesty. Спасибо, что выбрали этот проект!");
    } else if (local_is_weather_request(input)) {
        set_reply(output, output_size, L"Сейчас запрашиваю погоду в Ставрополе через открытый сервис Open-Meteo. API-ключ не нужен, но у сервиса могут быть лимиты.");
    } else if (contains_ci(input, L"время") || contains_ci(input, L"дата") ||
               contains_ci(input, L"час")) {
        reply_time(output, output_size);
    } else if (contains_ci(input, L"помоги") || contains_ci(input, L"что ты умеешь") ||
               contains_ci(input, L"команды") || contains_ci(input, L"возможности")) {
        set_reply(output, output_size, L"Могу поприветствовать, назвать время и дату, узнать погоду в Ставрополе, посчитать выражение, например 12*8+4, написать простой калькулятор на Python и озвучить ответ. Управление мышью и клавиатурой доступно отдельно — только с вашим подтверждением.");
    } else if (contains_ci(input, L"как дела") || contains_ci(input, L"как ты")) {
        set_reply(output, output_size, L"У меня всё хорошо: я на месте и готова помочь. А у тебя как дела?");
    } else if (contains_ci(input, L"благодар") || contains_ci(input, L"спасибо")) {
        set_reply(output, output_size, L"Пожалуйста! Я всегда рада помочь в рамках локальных возможностей.");
    } else if (local_calculate(input, &result)) {
        if (output_size < 2) {
            output[output_size - 1] = L'\0';
            return;
        }
        _snwprintf(output, output_size - 1, L"Результат: %.12g", result);
        output[output_size - 1] = L'\0';
    } else if ((contains_ci(input, L"калькулятор") &&
                (contains_ci(input, L"питон") || contains_ci(input, L"python"))) ||
               contains_ci(input, L"напиши на питоне")) {
        set_reply(output, output_size,
                  L"Вот простой калькулятор на Python:\n\n"
                  L"a = float(input(\"Первое число: \").replace(\",\", \".\"))\n"
                  L"b = float(input(\"Второе число: \").replace(\",\", \".\"))\n"
                  L"op = input(\"Операция (+, -, *, /): \")\n"
                  L"if op == \"+\": result = a + b\n"
                  L"elif op == \"-\": result = a - b\n"
                  L"elif op == \"*\": result = a * b\n"
                  L"elif op == \"/\": result = a / b if b != 0 else \"Деление на ноль\"\n"
                  L"else: result = \"Неизвестная операция\"\n"
                  L"print(\"Результат:\", result)");
    } else if (contains_ci(input, L"блокнот") || contains_ci(input, L"мышь") ||
               contains_ci(input, L"клавиатур")) {
        set_reply(output, output_size, L"Эти действия находятся на странице «Управление ПК». Я ничего не выполняю без вашего явного разрешения и подтверждения.");
    } else {
        set_reply(output, output_size, L"Я работаю в локальном режиме и пока не подключена к внешней модели. Могу назвать время и дату, посчитать выражение, озвучить ответ или помочь с настройками.");
    }
    output[output_size - 1] = L'\0';
}
