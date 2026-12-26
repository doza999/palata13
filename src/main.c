#include <windows.h>
#include <windowsx.h>
#include <commctrl.h>
#include <dwmapi.h>
#include <mmsystem.h>
#include <shellapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#include <math.h>

#include "logic.h"
#include "actions.h"
#include "speech.h"
#include "weather.h"

#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif

#define APP_NAME L"DozaAgent"
#define APP_VERSION L"1.0"
#define MAX_MESSAGES 100
#define MAX_BUTTONS 64
#define FIELD_COUNT 4
#define TIMER_ID 1
#define FRAME_MS 32

#define COL_BG          RGB(8, 13, 27)
#define COL_SIDEBAR     RGB(13, 20, 38)
#define COL_PANEL       RGB(20, 29, 51)
#define COL_PANEL_2     RGB(25, 36, 61)
#define COL_BORDER      RGB(48, 61, 91)
#define COL_TEXT        RGB(237, 242, 255)
#define COL_MUTED       RGB(145, 158, 184)
#define COL_PURPLE      RGB(139, 92, 246)
#define COL_PURPLE_DARK RGB(76, 29, 149)
#define COL_CYAN        RGB(34, 211, 238)
#define COL_PINK        RGB(244, 114, 182)
#define COL_GREEN       RGB(52, 211, 153)
#define COL_USER        RGB(49, 46, 129)

#ifndef max
#define max(a,b) ((a) > (b) ? (a) : (b))
#endif
#ifndef min
#define min(a,b) ((a) < (b) ? (a) : (b))
#endif

typedef enum {
    PAGE_CHAT = 0,
    PAGE_CONTROL,
    PAGE_VOICE,
    PAGE_ABOUT
} Page;

typedef enum {
    BTN_CHAT = 1,
    BTN_CONTROL,
    BTN_VOICE,
    BTN_ABOUT,
    BTN_SEND,
    BTN_CLEAR,
    BTN_SOUND,
    BTN_AUTO,
    BTN_QUICK_GREET,
    BTN_QUICK_HELP,
    BTN_QUICK_TIME,
    BTN_QUICK_WEATHER,
    BTN_ALLOW,
    BTN_CLICK_LEFT,
    BTN_CLICK_RIGHT,
    BTN_MOVE,
    BTN_TYPE,
    BTN_KEY_ENTER,
    BTN_NOTEPAD,
    BTN_LISTEN,
    BTN_SPEAK,
    BTN_STOP,
    BTN_TELEGRAM
} ButtonId;

typedef enum {
    BUTTON_GHOST = 0,
    BUTTON_SECONDARY,
    BUTTON_PRIMARY,
    BUTTON_DANGER
} ButtonStyle;

typedef struct {
    int id;
    RECT rect;
    wchar_t label[160];
    ButtonStyle style;
    int selected;
    int enabled;
} Button;

typedef struct {
    int id;
    RECT rect;
    wchar_t value[2048];
    wchar_t placeholder[160];
    int max_length;
} Field;

typedef struct {
    wchar_t text[4096];
    int from_user;
    int height;
} ChatMessage;

typedef struct {
    HWND hwnd;
    HINSTANCE instance;
    HFONT fonts[6];
    Page page;
    Button buttons[MAX_BUTTONS];
    int button_count;
    Field fields[FIELD_COUNT];
    int active_field;
    ChatMessage messages[MAX_MESSAGES];
    int message_count;
    int chat_scroll;
    int hover_id;
    int pressed_id;
    int sound_on;
    int auto_speak;
    int control_allowed;
    int speech_state;
    int speech_available;
    DWORD listening_since;
    DWORD toast_until;
    wchar_t toast[512];
    HWND last_external;
    unsigned tick;
    int sidebar_width;
    RECT messages_rect;
    RECT input_rect;
} App;

static App g;

static void copy_w(wchar_t *destination, size_t capacity, const wchar_t *source)
{
    if (!destination || capacity == 0)
        return;
    if (!source)
        source = L"";
    wcsncpy(destination, source, capacity - 1);
    destination[capacity - 1] = L'\0';
}

static int rect_width(const RECT *r) { return r->right - r->left; }
static int rect_height(const RECT *r) { return r->bottom - r->top; }
static int point_in_rect(const RECT *r, int x, int y)
{
    return x >= r->left && x < r->right && y >= r->top && y < r->bottom;
}
static void empty_rect(RECT *r) { SetRect(r, 0, 0, 0, 0); }

static void toast(const wchar_t *message)
{
    copy_w(g.toast, 512, message);
    g.toast_until = GetTickCount() + 4200;
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void init_fonts(void)
{
    g.fonts[0] = CreateFontW(-15, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
    g.fonts[1] = CreateFontW(-12, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
    g.fonts[2] = CreateFontW(-14, 0, 0, 0, FW_SEMIBOLD, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
    g.fonts[3] = CreateFontW(-25, 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
    g.fonts[4] = CreateFontW(-19, 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
    g.fonts[5] = CreateFontW(-13, 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
}

static void free_fonts(void)
{
    int i;
    for (i = 0; i < 6; ++i) {
        if (g.fonts[i])
            DeleteObject(g.fonts[i]);
        g.fonts[i] = NULL;
    }
}

static void fill_round(HDC dc, const RECT *r, int radius, COLORREF color)
{
    HBRUSH brush;
    HGDIOBJ old_brush;
    HGDIOBJ old_pen;
    if (rect_width(r) <= 0 || rect_height(r) <= 0)
        return;
    brush = CreateSolidBrush(color);
    old_brush = SelectObject(dc, brush);
    old_pen = SelectObject(dc, GetStockObject(NULL_PEN));
    RoundRect(dc, r->left, r->top, r->right, r->bottom, radius, radius);
    SelectObject(dc, old_pen);
    SelectObject(dc, old_brush);
    DeleteObject(brush);
}

static void stroke_round(HDC dc, const RECT *r, int radius, COLORREF color, int width)
{
    HPEN pen;
    HGDIOBJ old_pen;
    HGDIOBJ old_brush;
    if (rect_width(r) <= 0 || rect_height(r) <= 0)
        return;
    pen = CreatePen(PS_SOLID, width, color);
    old_pen = SelectObject(dc, pen);
    old_brush = SelectObject(dc, GetStockObject(HOLLOW_BRUSH));
    RoundRect(dc, r->left, r->top, r->right, r->bottom, radius, radius);
    SelectObject(dc, old_brush);
    SelectObject(dc, old_pen);
    DeleteObject(pen);
}

static void panel(HDC dc, const RECT *r, int radius, COLORREF color)
{
    RECT shadow = *r;
    OffsetRect(&shadow, 0, 4);
    fill_round(dc, &shadow, radius, RGB(5, 9, 20));
    fill_round(dc, r, radius, color);
    stroke_round(dc, r, radius, COL_BORDER, 1);
}

static void gradient_panel(HDC dc, const RECT *r, int radius, COLORREF left, COLORREF right)
{
    TRIVERTEX vertices[2];
    GRADIENT_RECT gradient_rect;
    RECT inner = *r;
    int i;
    COLORREF colors[2] = { left, right };

    fill_round(dc, r, radius, left);
    InflateRect(&inner, -1, -1);
    if (rect_width(&inner) <= 2 || rect_height(&inner) <= 2)
        return;
    for (i = 0; i < 2; ++i) {
        vertices[i].x = i == 0 ? inner.left : inner.right;
        vertices[i].y = inner.top;
        vertices[i].Red = (GetRValue(colors[i]) << 8);
        vertices[i].Green = (GetGValue(colors[i]) << 8);
        vertices[i].Blue = (GetBValue(colors[i]) << 8);
        vertices[i].Alpha = 0;
    }
    gradient_rect.UpperLeft = 0;
    gradient_rect.LowerRight = 1;
    GradientFill(dc, vertices, 2, &gradient_rect, 1, GRADIENT_FILL_RECT_H);
    stroke_round(dc, r, radius, COL_BORDER, 1);
}

static void draw_text(HDC dc, const wchar_t *text, const RECT *r, COLORREF color,
                      HFONT font, UINT format)
{
    HGDIOBJ old_font;
    if (!text)
        text = L"";
    old_font = SelectObject(dc, font ? font : g.fonts[0]);
    SetBkMode(dc, TRANSPARENT);
    SetTextColor(dc, color);
    DrawTextW(dc, text, -1, (LPRECT)r, format | DT_NOPREFIX);
    SelectObject(dc, old_font);
}

static int measure_text(HDC dc, const wchar_t *text, int width, HFONT font)
{
    RECT r;
    HGDIOBJ old_font;
    SetRect(&r, 0, 0, width, 10000);
    old_font = SelectObject(dc, font ? font : g.fonts[0]);
    DrawTextW(dc, text, -1, &r, DT_WORDBREAK | DT_CALCRECT | DT_NOPREFIX);
    SelectObject(dc, old_font);
    return r.bottom - r.top;
}

static void line(HDC dc, int x1, int y1, int x2, int y2, COLORREF color, int width)
{
    HPEN pen = CreatePen(PS_SOLID, width, color);
    HGDIOBJ old = SelectObject(dc, pen);
    MoveToEx(dc, x1, y1, NULL);
    LineTo(dc, x2, y2);
    SelectObject(dc, old);
    DeleteObject(pen);
}

static void circle(HDC dc, int x, int y, int radius, COLORREF color, int border)
{
    HBRUSH brush = CreateSolidBrush(color);
    HPEN pen = CreatePen(PS_SOLID, border, color);
    HGDIOBJ old_brush = SelectObject(dc, brush);
    HGDIOBJ old_pen = SelectObject(dc, pen);
    Ellipse(dc, x - radius, y - radius, x + radius, y + radius);
    SelectObject(dc, old_pen);
    SelectObject(dc, old_brush);
    DeleteObject(pen);
    DeleteObject(brush);
}

static void draw_logo(HDC dc, const RECT *r, int animated)
{
    int x = r->left;
    int y = r->top;
    int size = rect_width(r);
    RECT box = *r;
    POINT a[7];
    POINT cut[3];
    int pulse = animated ? (int)(sin((double)g.tick / 18.0) * 3.0) : 0;

    if (rect_height(r) < size)
        size = rect_height(r);
    box.right = box.left + size;
    box.bottom = box.top + size;
    gradient_panel(dc, &box, size / 5, RGB(23, 33, 59), RGB(9, 14, 29));
    /* Орбита и знак Алины: оригинальный векторный логотип. */
    {
        HPEN pen = CreatePen(PS_SOLID, max(2, size / 30), COL_CYAN);
        HGDIOBJ old = SelectObject(dc, pen);
        HGDIOBJ old_brush = SelectObject(dc, GetStockObject(HOLLOW_BRUSH));
        Ellipse(dc, x + size / 7, y + size / 5, x + size * 5 / 6, y + size * 4 / 5);
        SelectObject(dc, old_brush);
        SelectObject(dc, old);
        DeleteObject(pen);
    }
    a[0].x = x + size / 2;       a[0].y = y + size / 4;
    a[1].x = x + size * 3 / 4;   a[1].y = y + size * 7 / 10;
    a[2].x = x + size * 5 / 8;   a[2].y = y + size * 7 / 10;
    a[3].x = x + size * 9 / 20;  a[3].y = y + size * 3 / 5;
    a[4].x = x + size * 7 / 20;  a[4].y = y + size * 3 / 5;
    a[5].x = x + size / 8;       a[5].y = y + size * 7 / 10;
    a[6] = a[0];
    {
        HBRUSH brush = CreateSolidBrush(COL_PURPLE);
        HGDIOBJ old_brush = SelectObject(dc, brush);
        HGDIOBJ old_pen = SelectObject(dc, GetStockObject(NULL_PEN));
        Polygon(dc, a, 7);
        SelectObject(dc, old_pen);
        SelectObject(dc, old_brush);
        DeleteObject(brush);
    }
    cut[0].x = x + size * 9 / 20; cut[0].y = y + size * 41 / 100;
    cut[1].x = x + size * 11 / 20; cut[1].y = y + size * 41 / 100;
    cut[2].x = x + size / 2;       cut[2].y = y + size / 4;
    {
        HBRUSH brush = CreateSolidBrush(RGB(15, 23, 43));
        HGDIOBJ old = SelectObject(dc, brush);
        SelectObject(dc, GetStockObject(NULL_PEN));
        Polygon(dc, cut, 3);
        SelectObject(dc, old);
        DeleteObject(brush);
    }
    circle(dc, x + size * 5 / 6 + pulse, y + size * 27 / 50, max(3, size / 25), COL_PINK, 1);
    circle(dc, x + size / 7, y + size * 9 / 20, max(2, size / 30), COL_CYAN, 1);
}

static void add_button(int id, const wchar_t *label, int x, int y, int w, int h, ButtonStyle style)
{
    Button *button;
    if (g.button_count >= MAX_BUTTONS)
        return;
    button = &g.buttons[g.button_count++];
    ZeroMemory(button, sizeof(*button));
    button->id = id;
    button->style = style;
    button->enabled = 1;
    SetRect(&button->rect, x, y, x + w, y + h);
    copy_w(button->label, 160, label);
}

static void set_field_rect(int index, int x, int y, int w, int h)
{
    if (index < 0 || index >= FIELD_COUNT)
        return;
    SetRect(&g.fields[index].rect, x, y, x + w, y + h);
}

static void layout_window(void)
{
    RECT client;
    int w;
    int h;
    int side;
    int x;
    int right;
    int i;
    int content_w;

    if (!g.hwnd)
        return;
    GetClientRect(g.hwnd, &client);
    w = rect_width(&client);
    h = rect_height(&client);
    side = w < 900 ? 180 : 218;
    g.sidebar_width = side;
    x = side + 28;
    right = w - 28;
    content_w = right - x;
    g.button_count = 0;
    for (i = 0; i < FIELD_COUNT; ++i)
        empty_rect(&g.fields[i].rect);
    empty_rect(&g.messages_rect);
    empty_rect(&g.input_rect);

    add_button(BTN_CHAT, L"Чат с Алиной", 14, 142, side - 28, 44, BUTTON_GHOST);
    add_button(BTN_CONTROL, L"Управление ПК", 14, 196, side - 28, 44, BUTTON_GHOST);
    add_button(BTN_VOICE, L"Голос", 14, 250, side - 28, 44, BUTTON_GHOST);
    add_button(BTN_ABOUT, L"О проекте", 14, 304, side - 28, 44, BUTTON_GHOST);
    for (i = 0; i < 4; ++i) {
        g.buttons[i].selected = (i == (int)g.page);
        if (g.buttons[i].selected)
            g.buttons[i].style = BUTTON_SECONDARY;
    }

    /* Общая панель быстрых настроек. */
    add_button(BTN_SOUND, g.sound_on ? L"Звук: вкл" : L"Звук: выкл",
               w - 154, 24, 126, 38, BUTTON_GHOST);

    if (g.page == PAGE_CHAT) {
        int input_y = h - 102;
        int quick_y = h - 164;
        int quick_w = min(170, (content_w - 30) / 4);
        add_button(BTN_CLEAR, L"Очистить", w - 274, 24, 106, 38, BUTTON_GHOST);
        SetRect(&g.messages_rect, x, 154, right, h - 184);
        SetRect(&g.input_rect, x, input_y, right - 116, input_y + 52);
        set_field_rect(0, g.input_rect.left, g.input_rect.top,
                       rect_width(&g.input_rect), rect_height(&g.input_rect));
        add_button(BTN_SEND, L"Отправить", right - 108, input_y, 108, 52, BUTTON_PRIMARY);
        add_button(BTN_QUICK_GREET, L"Привет", x, quick_y, quick_w, 34, BUTTON_GHOST);
        add_button(BTN_QUICK_HELP, L"Что умеешь?", x + quick_w + 10, quick_y, quick_w, 34, BUTTON_GHOST);
        add_button(BTN_QUICK_TIME, L"Который час?", x + (quick_w + 10) * 2, quick_y, quick_w, 34, BUTTON_GHOST);
        add_button(BTN_QUICK_WEATHER, L"Погода", x + (quick_w + 10) * 3, quick_y, quick_w, 34, BUTTON_GHOST);
    } else if (g.page == PAGE_CONTROL) {
        int row_w = (content_w - 12) / 2;
        add_button(BTN_ALLOW, g.control_allowed ? L"Управление разрешено" : L"Разрешить управление",
                   x, 108, 250, 44, g.control_allowed ? BUTTON_SECONDARY : BUTTON_PRIMARY);
        set_field_rect(2, x + 20, 202, 100, 40);
        set_field_rect(3, x + 140, 202, 100, 40);
        add_button(BTN_MOVE, L"Переместить курсор", x + 260, 202, 190, 40, BUTTON_SECONDARY);
        add_button(BTN_CLICK_LEFT, L"Левая кнопка мыши", x, 282, row_w, 46, BUTTON_SECONDARY);
        add_button(BTN_CLICK_RIGHT, L"Правая кнопка мыши", x + row_w + 12, 282, row_w, 46, BUTTON_SECONDARY);
        add_button(BTN_KEY_ENTER, L"Нажать Enter", x, 344, row_w, 46, BUTTON_SECONDARY);
        add_button(BTN_NOTEPAD, L"Открыть блокнот", x + row_w + 12, 344, row_w, 46, BUTTON_SECONDARY);
        set_field_rect(1, x, 414, content_w - 154, 50);
        add_button(BTN_TYPE, L"Ввести текст", right - 142, 414, 142, 50, BUTTON_PRIMARY);
    } else if (g.page == PAGE_VOICE) {
        int voice_button_width = (content_w - 20) / 3;
        add_button(BTN_LISTEN, L"Слушать", x, 300, voice_button_width, 48, BUTTON_PRIMARY);
        add_button(BTN_SPEAK, L"Озвучить ответ", x + voice_button_width + 10, 300, voice_button_width, 48, BUTTON_SECONDARY);
        add_button(BTN_STOP, L"Остановить", x + (voice_button_width + 10) * 2, 300, voice_button_width, 48, BUTTON_GHOST);
        add_button(BTN_AUTO, g.auto_speak ? L"Автоозвучка: вкл" : L"Автоозвучка: выкл",
                   x, 368, 220, 42, BUTTON_GHOST);
    } else if (g.page == PAGE_ABOUT) {
        add_button(BTN_TELEGRAM, L"Написать автору в Telegram", x + 200, 354, 280, 48, BUTTON_PRIMARY);
    }
}

static void set_page(Page page)
{
    g.page = page;
    g.active_field = -1;
    g.pressed_id = 0;
    g.chat_scroll = 0;
    layout_window();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void init_fields(void)
{
    ZeroMemory(g.fields, sizeof(g.fields));
    g.fields[0].id = 0;
    g.fields[1].id = 1;
    g.fields[2].id = 2;
    g.fields[3].id = 3;
    copy_w(g.fields[0].placeholder, 160, L"Напишите сообщение…");
    copy_w(g.fields[1].placeholder, 160, L"Текст для отправки в выбранное окно");
    copy_w(g.fields[2].placeholder, 160, L"X");
    copy_w(g.fields[3].placeholder, 160, L"Y");
    copy_w(g.fields[2].value, 2048, L"0");
    copy_w(g.fields[3].value, 2048, L"0");
    g.fields[0].max_length = 2048;
    g.fields[1].max_length = 2048;
    g.fields[2].max_length = 5;
    g.fields[3].max_length = 5;
    g.active_field = -1;
}

static void add_message(const wchar_t *text, int from_user)
{
    ChatMessage *message;
    if (g.message_count >= MAX_MESSAGES) {
        MoveMemory(&g.messages[0], &g.messages[1], (MAX_MESSAGES - 1) * sizeof(ChatMessage));
        g.message_count = MAX_MESSAGES - 1;
    }
    message = &g.messages[g.message_count++];
    ZeroMemory(message, sizeof(*message));
    copy_w(message->text, 4096, text);
    message->from_user = from_user;
    message->height = 0;
    g.chat_scroll = 0;
}

static void reset_chat(void)
{
    g.message_count = 0;
    add_message(L"Привет! Я Алина. Могу поговорить, назвать время, посчитать выражение или озвучить ответ. Выберите вопрос ниже или напишите сообщение.", 0);
}

static void write_u16(unsigned char *destination, unsigned value)
{
    destination[0] = (unsigned char)(value & 255);
    destination[1] = (unsigned char)((value >> 8) & 255);
}

static void write_u32(unsigned char *destination, unsigned value)
{
    destination[0] = (unsigned char)(value & 255);
    destination[1] = (unsigned char)((value >> 8) & 255);
    destination[2] = (unsigned char)((value >> 16) & 255);
    destination[3] = (unsigned char)((value >> 24) & 255);
}

static void play_click(void)
{
    /* Полноценный моно-WAV в памяти: 44 байта заголовка + PCM. */
    static unsigned char wav[44 + 4410];
    static int initialized = 0;
    int i;
    if (!g.sound_on)
        return;
    if (!initialized) {
        memcpy(wav, "RIFF", 4);
        write_u32(wav + 4, 36 + 4410);
        memcpy(wav + 8, "WAVEfmt ", 8);
        write_u32(wav + 16, 16);
        write_u16(wav + 20, 1);
        write_u16(wav + 22, 1);
        write_u32(wav + 24, 44100);
        write_u32(wav + 28, 88200);
        write_u16(wav + 32, 2);
        write_u16(wav + 34, 16);
        memcpy(wav + 36, "data", 4);
        write_u32(wav + 40, 4410);
        for (i = 0; i < 2205; ++i) {
            double t = (double)i / 44100.0;
            double envelope = (1.0 - (double)i / 2205.0) * (1.0 - (double)i / 2205.0);
            double wave = sin(2.0 * 3.14159265 * (880.0 * t + 900.0 * t * t));
            SHORT sample = (SHORT)(wave * envelope * 3200.0);
            write_u16(wav + 44 + i * 2, (unsigned short)sample);
        }
        initialized = 1;
    }
    PlaySoundW((LPCWSTR)wav, NULL, SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
}

static Field *active_field(void)
{
    if (g.active_field >= 0 && g.active_field < FIELD_COUNT)
        return &g.fields[g.active_field];
    return NULL;
}

static int field_visible(int index)
{
    RECT r = g.fields[index].rect;
    return rect_width(&r) > 0 && rect_height(&r) > 0;
}

static void field_append(wchar_t c)
{
    Field *field = active_field();
    size_t length;
    if (!field || c < 32 || c == 127)
        return;
    length = wcslen(field->value);
    if ((int)length >= field->max_length)
        return;
    field->value[length] = c;
    field->value[length + 1] = L'\0';
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void field_backspace(void)
{
    Field *field = active_field();
    size_t length;
    if (!field)
        return;
    length = wcslen(field->value);
    if (length) {
        field->value[length - 1] = L'\0';
        InvalidateRect(g.hwnd, NULL, FALSE);
    }
}

static void field_paste(void)
{
    Field *field = active_field();
    HGLOBAL memory;
    const wchar_t *text;
    size_t length;
    size_t room;
    if (!field || !OpenClipboard(g.hwnd))
        return;
    memory = GetClipboardData(CF_UNICODETEXT);
    if (!memory) {
        CloseClipboard();
        return;
    }
    text = (const wchar_t *)GlobalLock(memory);
    if (text) {
        length = wcslen(text);
        room = (size_t)(field->max_length - (int)wcslen(field->value));
        if (length > room)
            length = room;
        wcsncat(field->value, text, length);
        field->value[wcslen(field->value)] = L'\0';
        GlobalUnlock(memory);
    }
    CloseClipboard();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void cycle_field(void)
{
    int i;
    for (i = 1; i <= FIELD_COUNT; ++i) {
        int next = (g.active_field + i) % FIELD_COUNT;
        if (field_visible(next)) {
            g.active_field = next;
            break;
        }
    }
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void on_weather_answer(const wchar_t *answer, int error)
{
    if (!answer || !*answer)
        answer = L"Не удалось получить ответ о погоде. Попробуйте ещё раз.";
    add_message(answer, 0);
    if (g.auto_speak)
        speech_speak(answer);
    toast(error ? L"Погода не загружена. Проверьте подключение к интернету."
                : L"Погода в Ставрополе получена. Данные: Open-Meteo.");
    layout_window();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void send_chat_text(const wchar_t *text)
{
    wchar_t reply[4096];
    if (!text || !*text) {
        toast(L"Сначала напишите сообщение.");
        return;
    }
    add_message(text, 1);
    if (local_is_weather_request(text)) {
        add_message(L"Сейчас узнаю погоду в Ставрополе через Open-Meteo. API-ключ не нужен.", 0);
        if (weather_request(g.hwnd, on_weather_answer) != 0)
            add_message(L"Не удалось запустить запрос погоды. Возможно, предыдущий запрос ещё выполняется.", 0);
        layout_window();
        InvalidateRect(g.hwnd, NULL, FALSE);
        return;
    }
    local_reply(text, reply, 4096);
    add_message(reply, 0);
    if (g.auto_speak)
        speech_speak(reply);
    layout_window();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void send_from_field(void)
{
    wchar_t text[2048];
    copy_w(text, 2048, g.fields[0].value);
    if (!*text) {
        toast(L"Сначала напишите сообщение.");
        return;
    }
    g.fields[0].value[0] = L'\0';
    send_chat_text(text);
}

static void on_speech_text(const wchar_t *text)
{
    if (!text || !*text)
        return;
    send_chat_text(text);
    g.page = PAGE_CHAT;
    g.active_field = -1;
    toast(L"Речь распознана. Ответ добавлен в чат.");
    layout_window();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void on_speech_state(int state)
{
    g.speech_state = state;
    if (state == 0)
        g.listening_since = 0;
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void start_listening(void)
{
    if (speech_start_listening() != 0) {
        toast(L"Распознавание речи недоступно. Проверьте микрофон и установленный распознаватель речи в системе.");
        return;
    }
    g.listening_since = GetTickCount();
    g.page = PAGE_VOICE;
    toast(L"Слушаю. Говорите естественно; через 12 секунд прослушивание завершится.");
    layout_window();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void speak_last_answer(void)
{
    int i;
    for (i = g.message_count - 1; i >= 0; --i) {
        if (!g.messages[i].from_user) {
            if (speech_speak(g.messages[i].text) != 0)
                toast(L"Системный голос недоступен. Проверьте установленные системные голоса.");
            else
                toast(L"Алина озвучивает ответ.");
            return;
        }
    }
    toast(L"Пока нет ответа для озвучивания.");
}

static int require_control(void)
{
    if (!g.control_allowed) {
        toast(L"Сначала разрешите управление на этой странице.");
        return 0;
    }
    return 1;
}

static int parse_coordinate(int index, int *value)
{
    wchar_t *end = NULL;
    long parsed;
    if (!value)
        return 0;
    parsed = wcstol(g.fields[index].value, &end, 10);
    if (!end || *end != L'\0' || parsed < -2147483647L || parsed > 2147483647L)
        return 0;
    *value = (int)parsed;
    return 1;
}

static void handle_button(int id)
{
    int x;
    int y;
    int ok;

    play_click();
    switch (id) {
    case BTN_CHAT: set_page(PAGE_CHAT); break;
    case BTN_CONTROL: set_page(PAGE_CONTROL); break;
    case BTN_VOICE: set_page(PAGE_VOICE); break;
    case BTN_ABOUT: set_page(PAGE_ABOUT); break;
    case BTN_SEND: send_from_field(); break;
    case BTN_CLEAR:
        reset_chat();
        toast(L"История чата очищена.");
        InvalidateRect(g.hwnd, NULL, FALSE);
        break;
    case BTN_SOUND:
        g.sound_on = !g.sound_on;
        if (!g.sound_on)
            PlaySoundW(NULL, NULL, 0);
        toast(g.sound_on ? L"Звуки интерфейса включены." : L"Звуки интерфейса выключены.");
        break;
    case BTN_AUTO:
        g.auto_speak = !g.auto_speak;
        toast(g.auto_speak ? L"Ответы будут озвучиваться автоматически." : L"Автоозвучка выключена.");
        break;
    case BTN_QUICK_GREET: send_chat_text(L"Привет, Алина!"); break;
    case BTN_QUICK_HELP: send_chat_text(L"Что ты умеешь?"); break;
    case BTN_QUICK_TIME: send_chat_text(L"Который час и какая дата?"); break;
    case BTN_QUICK_WEATHER: send_chat_text(L"Какая погода в Ставрополе?"); break;
    case BTN_ALLOW:
        g.control_allowed = !g.control_allowed;
        toast(g.control_allowed
              ? L"Разрешение включено. Каждое действие всё равно потребует подтверждения."
              : L"Управление компьютером запрещено.");
        layout_window();
        break;
    case BTN_CLICK_LEFT:
        if (require_control() && action_click(g.hwnd, g.last_external, 0))
            toast(L"Нажатие левой кнопки выполнено.");
        break;
    case BTN_CLICK_RIGHT:
        if (require_control() && action_click(g.hwnd, g.last_external, 1))
            toast(L"Нажатие правой кнопки выполнено.");
        break;
    case BTN_MOVE:
        if (!require_control())
            break;
        if (!parse_coordinate(2, &x) || !parse_coordinate(3, &y)) {
            toast(L"Введите корректные целые координаты X и Y.");
            break;
        }
        if (action_move(g.hwnd, x, y))
            toast(L"Курсор перемещён.");
        break;
    case BTN_TYPE:
        if (require_control()) {
            ok = action_type(g.hwnd, g.last_external, g.fields[1].value);
            if (ok) {
                g.fields[1].value[0] = L'\0';
                toast(L"Текст отправлен в выбранное окно.");
            }
        }
        break;
    case BTN_KEY_ENTER:
        if (require_control() && action_key_enter(g.hwnd, g.last_external))
            toast(L"Нажатие Enter выполнено.");
        break;
    case BTN_NOTEPAD:
        if (require_control() && action_open_notepad(g.hwnd))
            toast(L"Блокнот запущен.");
        break;
    case BTN_LISTEN: start_listening(); break;
    case BTN_SPEAK: speak_last_answer(); break;
    case BTN_STOP:
        speech_stop();
        speech_stop_listening();
        toast(L"Озвучивание и прослушивание остановлены.");
        break;
    case BTN_TELEGRAM:
        ShellExecuteW(g.hwnd, L"open", L"https://t.me/TheAmnesty", NULL, NULL, SW_SHOWNORMAL);
        break;
    default: break;
    }
    layout_window();
    InvalidateRect(g.hwnd, NULL, FALSE);
}

static void draw_button(HDC dc, const Button *button)
{
    RECT r = button->rect;
    int hover = button->id == g.hover_id && button->enabled;
    int pressed = button->id == g.pressed_id && button->enabled;
    COLORREF fill = COL_PANEL_2;
    COLORREF border = COL_BORDER;
    COLORREF color = COL_TEXT;
    RECT text_rect;

    if (!button->enabled) {
        fill = COL_PANEL;
        color = COL_MUTED;
    } else if (button->style == BUTTON_PRIMARY) {
        fill = pressed ? RGB(99, 60, 190) : (hover ? RGB(157, 112, 255) : COL_PURPLE);
        border = hover ? COL_CYAN : COL_PURPLE;
    } else if (button->style == BUTTON_SECONDARY) {
        fill = button->selected ? COL_PURPLE_DARK : (hover ? RGB(40, 52, 82) : COL_PANEL_2);
        border = button->selected ? COL_PURPLE : (hover ? COL_CYAN : COL_BORDER);
    } else if (button->style == BUTTON_DANGER) {
        fill = hover ? RGB(90, 40, 60) : COL_PANEL_2;
        border = COL_PINK;
        color = COL_PINK;
    } else {
        fill = hover ? RGB(30, 42, 68) : COL_SIDEBAR;
        border = button->selected ? COL_PURPLE : COL_BORDER;
        if (button->selected)
            fill = COL_PURPLE_DARK;
    }
    if (pressed)
        OffsetRect(&r, 0, 1);
    fill_round(dc, &r, 12, fill);
    stroke_round(dc, &r, 12, border, button->selected ? 2 : 1);
    if (button->selected) {
        RECT accent = { r.left, r.top + 10, r.left + 4, r.bottom - 10 };
        fill_round(dc, &accent, 2, COL_CYAN);
    }
    text_rect = r;
    InflateRect(&text_rect, -8, 0);
    draw_text(dc, button->label, &text_rect, color, g.fonts[2],
              DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
}

static void draw_field(HDC dc, const Field *field)
{
    RECT r = field->rect;
    RECT text_rect;
    int active = g.active_field == field->id && GetFocus() == g.hwnd;
    HGDIOBJ old_font;
    int text_width = 0;
    int available;

    fill_round(dc, &r, 12, active ? RGB(27, 38, 65) : RGB(15, 23, 42));
    stroke_round(dc, &r, 12, active ? COL_CYAN : COL_BORDER, active ? 2 : 1);
    text_rect = r;
    InflateRect(&text_rect, -14, 0);
    if (field->id >= 2)
        text_rect.left += 24;
    old_font = SelectObject(dc, g.fonts[0]);
    if (!field->value[0]) {
        draw_text(dc, field->placeholder, &text_rect, COL_MUTED, g.fonts[0],
                  DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    } else {
        SIZE size;
        GetTextExtentPoint32W(dc, field->value, (int)wcslen(field->value), &size);
        text_width = size.cx;
        available = rect_width(&text_rect) - 4;
        draw_text(dc, field->value, &text_rect, COL_TEXT, g.fonts[0],
                  DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
        if (active && (g.tick % 32) < 20) {
            int caret_x = text_rect.left + min(text_width, available);
            line(dc, caret_x, r.top + 12, caret_x, r.bottom - 12, COL_CYAN, 2);
        }
    }
    SelectObject(dc, old_font);
}

static void draw_sidebar(HDC dc, int height)
{
    RECT side = { 0, 0, g.sidebar_width, height };
    RECT logo = { 22, 24, 80, 82 };
    RECT author = { 14, height - 116, g.sidebar_width - 14, height - 26 };
    RECT label;

    fill_round(dc, &side, 0, COL_SIDEBAR);
    line(dc, g.sidebar_width, 0, g.sidebar_width, height, COL_BORDER, 1);
    draw_logo(dc, &logo, 1);
    label = (RECT){ 92, 28, g.sidebar_width - 12, 52 };
    draw_text(dc, L"DOZA", &label, COL_TEXT, g.fonts[4], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ 92, 54, g.sidebar_width - 12, 78 };
    draw_text(dc, L"АГЕНТ", &label, COL_CYAN, g.fonts[1], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ 22, 96, g.sidebar_width - 22, 122 };
    draw_text(dc, L"ЛОКАЛЬНЫЙ ПОМОЩНИК", &label, COL_MUTED, g.fonts[1],
              DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

    panel(dc, &author, 14, RGB(17, 26, 47));
    label = (RECT){ author.left + 14, author.top + 10, author.right - 14, author.top + 30 };
    draw_text(dc, L"АВТОР ПРОЕКТА", &label, COL_MUTED, g.fonts[1], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ author.left + 14, author.top + 30, author.right - 14, author.top + 54 };
    draw_text(dc, L"doza", &label, COL_TEXT, g.fonts[3], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ author.left + 14, author.top + 56, author.right - 14, author.bottom - 8 };
    draw_text(dc, L"@TheAmnesty", &label, COL_CYAN, g.fonts[1], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
}

static void draw_header(HDC dc, int width)
{
    RECT title = { g.sidebar_width + 28, 22, width - 310, 56 };
    RECT subtitle = { g.sidebar_width + 28, 58, width - 310, 84 };
    const wchar_t *name = L"Чат с Алиной";
    const wchar_t *description = L"Локальный диалог · ответы без внешнего сервера";

    if (g.page == PAGE_CONTROL) {
        name = L"Управление компьютером";
        description = L"Только по вашему разрешению и подтверждению";
    } else if (g.page == PAGE_VOICE) {
        name = L"Голос Алины";
        description = L"Системный синтез и распознавание речи";
    } else if (g.page == PAGE_ABOUT) {
        name = L"О проекте";
        description = L"DozaAgent · автор doza · @TheAmnesty";
    }
    draw_text(dc, name, &title, COL_TEXT, g.fonts[3], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    draw_text(dc, description, &subtitle, COL_MUTED, g.fonts[0], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    circle(dc, g.sidebar_width + 36, 94, 4, g.speech_state ? COL_CYAN : COL_GREEN, 1);
    {
        RECT status = { g.sidebar_width + 48, 84, g.sidebar_width + 300, 106 };
        draw_text(dc, g.speech_state == 1 ? L"микрофон активен" : L"готов к работе · локальный режим",
                  &status, COL_MUTED, g.fonts[1], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    }
}

static void draw_chat(HDC dc)
{
    RECT area = g.messages_rect;
    int viewport = rect_height(&area) - 24;
    int total = 0;
    int max_scroll;
    int scroll;
    int y;
    int i;
    HRGN clip = NULL;
    int saved_dc;

    panel(dc, &area, 18, RGB(15, 23, 42));
    if (viewport <= 0 || g.message_count <= 0)
        return;
    for (i = 0; i < g.message_count; ++i) {
        ChatMessage *message = &g.messages[i];
        int max_bubble = rect_width(&area) - 32;
        int desired;
        int text_height;
        if (message->from_user)
            max_bubble = max_bubble * 68 / 100;
        desired = (int)wcslen(message->text) * 9 + 34;
        desired = max(190, min(max_bubble, desired));
        text_height = measure_text(dc, message->text, desired - 28, g.fonts[0]);
        message->height = max(62, text_height + 40);
        total += message->height + 10;
    }
    max_scroll = max(0, total - viewport);
    scroll = max(0, min(g.chat_scroll, max_scroll));
    g.chat_scroll = scroll;
    y = area.top + 12 - max(0, total - viewport) + scroll;
    saved_dc = SaveDC(dc);
    if (saved_dc) {
        clip = CreateRectRgn(area.left + 1, area.top + 1, area.right - 1, area.bottom - 1);
        if (clip)
            SelectObject(dc, clip);
    }
    for (i = 0; i < g.message_count; ++i) {
        ChatMessage *message = &g.messages[i];
        int max_bubble = rect_width(&area) - 32;
        int bubble_width;
        int bubble_height = message->height;
        RECT bubble;
        RECT label;
        RECT text_rect;
        if (message->from_user)
            max_bubble = max_bubble * 68 / 100;
        bubble_width = (int)wcslen(message->text) * 9 + 34;
        bubble_width = max(190, min(max_bubble, bubble_width));
        bubble.left = message->from_user ? area.right - 12 - bubble_width : area.left + 12;
        bubble.right = bubble.left + bubble_width;
        bubble.top = y;
        bubble.bottom = y + bubble_height;
        if (bubble.bottom >= area.top && bubble.top <= area.bottom) {
            fill_round(dc, &bubble, 15, message->from_user ? COL_USER : COL_PANEL_2);
            stroke_round(dc, &bubble, 15, message->from_user ? COL_PURPLE : COL_BORDER, 1);
            label = (RECT){ bubble.left + 14, bubble.top + 7, bubble.right - 14, bubble.top + 25 };
            draw_text(dc, message->from_user ? L"ВЫ" : L"АЛИНА · ЛОКАЛЬНО", &label,
                      message->from_user ? COL_CYAN : COL_PURPLE, g.fonts[1],
                      DT_LEFT | DT_VCENTER | DT_SINGLELINE);
            text_rect = (RECT){ bubble.left + 14, bubble.top + 27, bubble.right - 14, bubble.bottom - 9 };
            draw_text(dc, message->text, &text_rect, COL_TEXT, g.fonts[0],
                      DT_LEFT | DT_TOP | DT_WORDBREAK | DT_END_ELLIPSIS);
        }
        y += bubble_height + 10;
    }
    if (saved_dc)
        RestoreDC(dc, saved_dc);
    if (clip)
        DeleteObject(clip);
}

static void draw_control(HDC dc)
{
    RECT client;
    RECT cursor_card;
    RECT note;
    RECT label;
    POINT cursor;
    wchar_t coordinates[160];
    int x;
    int right;
    int height;

    GetClientRect(g.hwnd, &client);
    x = g.sidebar_width + 28;
    right = rect_width(&client) - 28;
    height = rect_height(&client);
    cursor_card = (RECT){ x, 174, right, 254 };
    panel(dc, &cursor_card, 16, COL_PANEL);
    label = (RECT){ x + 20, 180, right - 20, 200 };
    draw_text(dc, L"Координаты курсора", &label, COL_TEXT, g.fonts[2], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    if (GetCursorPos(&cursor)) {
        _snwprintf(coordinates, 159, L"Текущий курсор: X %d · Y %d", cursor.x, cursor.y);
        coordinates[159] = L'\0';
        label = (RECT){ right - 330, 180, right - 20, 200 };
        draw_text(dc, coordinates, &label, COL_CYAN, g.fonts[1], DT_RIGHT | DT_VCENTER | DT_SINGLELINE);
    }
    label = (RECT){ g.fields[2].rect.left + 9, g.fields[2].rect.top + 8,
                    g.fields[2].rect.left + 28, g.fields[2].rect.bottom - 8 };
    draw_text(dc, L"X", &label, COL_MUTED, g.fonts[1], DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ g.fields[3].rect.left + 9, g.fields[3].rect.top + 8,
                    g.fields[3].rect.left + 28, g.fields[3].rect.bottom - 8 };
    draw_text(dc, L"Y", &label, COL_MUTED, g.fonts[1], DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    label = (RECT){ x, 260, right, 280 };
    draw_text(dc, L"Действия с компьютером", &label, COL_TEXT, g.fonts[2], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ x, 388, right, 410 };
    draw_text(dc, L"Текст для отправки клавиатурой", &label, COL_MUTED, g.fonts[1], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    note = (RECT){ x, 486, right, height - 48 };
    if (rect_height(&note) > 30) {
        panel(dc, &note, 14, RGB(24, 27, 48));
        InflateRect(&note, -16, -10);
        draw_text(dc, L"Безопасный режим: разрешение включено только для этой сессии. Перед каждым кликом, перемещением курсора, вводом текста или запуском программы появляется окно подтверждения. Сначала выберите другое окно на рабочем столе, затем вернитесь сюда.",
                  &note, COL_MUTED, g.fonts[0], DT_LEFT | DT_TOP | DT_WORDBREAK);
    }
}

static void draw_voice(HDC dc)
{
    RECT client;
    RECT info;
    RECT label;
    int x;
    int right;
    int center_x;
    int center_y;
    int radius = 72;
    int active = g.speech_state == 1 || g.speech_state == 2;
    int i;

    GetClientRect(g.hwnd, &client);
    x = g.sidebar_width + 28;
    right = rect_width(&client) - 28;
    center_x = x + 75;
    center_y = 201;
    if (active) {
        for (i = 3; i >= 1; --i) {
            HPEN pen = CreatePen(PS_SOLID, 2, i == 1 ? COL_CYAN : COL_PURPLE);
            HGDIOBJ old_pen = SelectObject(dc, pen);
            HGDIOBJ old_brush = SelectObject(dc, GetStockObject(HOLLOW_BRUSH));
            int extra = radius + i * 10 + (int)(sin((double)g.tick / 10.0 + i) * 4.0);
            Ellipse(dc, center_x - extra, center_y - extra, center_x + extra, center_y + extra);
            SelectObject(dc, old_brush);
            SelectObject(dc, old_pen);
            DeleteObject(pen);
        }
    }
    circle(dc, center_x, center_y, radius, COL_PANEL_2, 2);
    {
        RECT logo = { center_x - 43, center_y - 43, center_x + 43, center_y + 43 };
        draw_logo(dc, &logo, active);
    }
    label = (RECT){ x + 180, 132, right, 174 };
    draw_text(dc, g.speech_state == 1 ? L"Слушаю вас…" : (g.speech_state == 2 ? L"Алина говорит…" : L"Алина на связи"),
              &label, COL_TEXT, g.fonts[3], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    label = (RECT){ x + 180, 184, right, 214 };
    draw_text(dc, speech_voice_name(), &label, COL_CYAN, g.fonts[0], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    label = (RECT){ x + 180, 224, right, 254 };
    draw_text(dc, speech_has_voice() && speech_has_recognition()
                  ? L"Голос и распознавание речи готовы"
                  : (speech_has_voice() ? L"Синтез речи готов · распознавание недоступно"
                                        : (speech_has_recognition() ? L"Распознавание речи готово · синтез недоступен"
                                                                    : L"Голосовые возможности не найдены")),
              &label, COL_MUTED, g.fonts[0], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    /* Мягкая волна показывает активность без лишней анимации интерфейса. */
    for (i = 0; i < 24; ++i) {
        int bar_height = active ? 8 + (int)(25.0 * (0.5 + 0.5 * sin((double)g.tick / 5.0 + i * 0.7))) : 5;
        int bar_x = x + 184 + i * 12;
        line(dc, bar_x, 274 - bar_height / 2, bar_x, 274 + bar_height / 2,
             i % 3 == 0 ? COL_PINK : COL_PURPLE, 4);
    }
    info = (RECT){ x, 442, right, rect_height(&client) - 48 };
    if (rect_height(&info) > 30) {
        panel(dc, &info, 16, COL_PANEL);
        InflateRect(&info, -18, -12);
        draw_text(dc, L"Микрофон включается только кнопкой «Слушать». Озвучивание использует установленный системный голос. Распознавание речи может зависеть от языковых компонентов и настроек операционной системы.",
                  &info, COL_MUTED, g.fonts[0], DT_LEFT | DT_TOP | DT_WORDBREAK);
    }
}

static void draw_about(HDC dc)
{
    RECT client;
    RECT logo;
    RECT author;
    RECT label;
    int x;
    int right;
    int height;

    GetClientRect(g.hwnd, &client);
    x = g.sidebar_width + 28;
    right = rect_width(&client) - 28;
    height = rect_height(&client);
    logo = (RECT){ x, 126, x + 104, 230 };
    draw_logo(dc, &logo, 1);
    label = (RECT){ x + 132, 132, right, 174 };
    draw_text(dc, L"DozaAgent", &label, COL_TEXT, g.fonts[3], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ x + 132, 184, right, 216 };
    draw_text(dc, L"Версия 1.0 · голосовой помощник Алина", &label, COL_CYAN, g.fonts[0], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ x + 132, 232, right, 282 };
    draw_text(dc, L"Нативное приложение для компьютера с русским интерфейсом, локальным чатом, анимациями и звуками.",
              &label, COL_MUTED, g.fonts[0], DT_LEFT | DT_TOP | DT_WORDBREAK);
    author = (RECT){ x, 292, right, 342 };
    panel(dc, &author, 14, COL_PANEL);
    label = (RECT){ author.left + 18, author.top + 10, author.right - 18, author.bottom - 10 };
    draw_text(dc, L"Автор: doza     ·     Telegram: @TheAmnesty", &label, COL_TEXT, g.fonts[2], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ x, 420, right, 454 };
    draw_text(dc, L"Что внутри", &label, COL_TEXT, g.fonts[2], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    label = (RECT){ x, 458, right, height - 48 };
    draw_text(dc, L"Чат с локальным помощником · калькулятор · время и дата · системный голос · распознавание речи · управляемые действия с мышью и клавиатурой. Чат не отправляет сообщения в интернет. Для внешних облачных моделей нужен отдельный провайдер; в этой версии он не встроен.",
              &label, COL_MUTED, g.fonts[0], DT_LEFT | DT_TOP | DT_WORDBREAK);
}

static void draw_footer(HDC dc, int width, int height)
{
    RECT line_rect = { 0, height - 32, width, height - 31 };
    RECT left = { g.sidebar_width + 28, height - 30, width / 2, height - 4 };
    RECT right = { width / 2, height - 30, width - 28, height - 4 };
    fill_round(dc, &line_rect, 0, COL_BORDER);
    draw_text(dc, L"DozaAgent · версия 1.0", &left, COL_MUTED, g.fonts[1], DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    draw_text(dc, L"Локальный чат · системный голос", &right, COL_MUTED, g.fonts[1],
              DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
}

static void draw_toast(HDC dc, int width, int height)
{
    RECT toast_rect;
    RECT text_rect;
    int toast_width;
    if (!g.toast[0] || GetTickCount() >= g.toast_until)
        return;
    toast_width = min(540, width - g.sidebar_width - 56);
    toast_rect = (RECT){ width - toast_width - 24, height - 154, width - 24, height - 102 };
    panel(dc, &toast_rect, 14, RGB(30, 40, 70));
    text_rect = toast_rect;
    InflateRect(&text_rect, -16, -8);
    draw_text(dc, g.toast, &text_rect, COL_TEXT, g.fonts[0], DT_LEFT | DT_VCENTER | DT_WORDBREAK);
}

static void draw_all(HDC dc)
{
    RECT client;
    int width;
    int height;
    int i;

    GetClientRect(g.hwnd, &client);
    width = rect_width(&client);
    height = rect_height(&client);
    fill_round(dc, &client, 0, COL_BG);
    draw_sidebar(dc, height);
    draw_header(dc, width);
    if (g.page == PAGE_CHAT)
        draw_chat(dc);
    else if (g.page == PAGE_CONTROL)
        draw_control(dc);
    else if (g.page == PAGE_VOICE)
        draw_voice(dc);
    else
        draw_about(dc);
    for (i = 0; i < g.button_count; ++i)
        draw_button(dc, &g.buttons[i]);
    for (i = 0; i < FIELD_COUNT; ++i) {
        if (field_visible(i))
            draw_field(dc, &g.fields[i]);
    }
    draw_footer(dc, width, height);
    draw_toast(dc, width, height);
}

static int hit_button(int x, int y)
{
    int i;
    for (i = g.button_count - 1; i >= 0; --i) {
        if (g.buttons[i].enabled && point_in_rect(&g.buttons[i].rect, x, y))
            return g.buttons[i].id;
    }
    return 0;
}

static int hit_field(int x, int y)
{
    int i;
    for (i = 0; i < FIELD_COUNT; ++i) {
        if (field_visible(i) && point_in_rect(&g.fields[i].rect, x, y))
            return i;
    }
    return -1;
}

static void field_copy(void)
{
    Field *field = active_field();
    HGLOBAL memory;
    wchar_t *destination;
    size_t length;
    if (!field || !OpenClipboard(g.hwnd))
        return;
    EmptyClipboard();
    length = (wcslen(field->value) + 1) * sizeof(wchar_t);
    memory = GlobalAlloc(GMEM_MOVEABLE, length);
    if (memory) {
        destination = (wchar_t *)GlobalLock(memory);
        if (destination) {
            copy_w(destination, length / sizeof(wchar_t), field->value);
            GlobalUnlock(memory);
            SetClipboardData(CF_UNICODETEXT, memory);
        } else {
            GlobalFree(memory);
        }
    }
    CloseClipboard();
}

static void on_key_down(WPARAM key)
{
    Field *field = active_field();
    int control = (GetKeyState(VK_CONTROL) & 0x8000) != 0;
    if (!field)
        return;
    if (control && (key == L'V' || key == L'v')) {
        field_paste();
        return;
    }
    if (control && (key == L'C' || key == L'c')) {
        field_copy();
        return;
    }
    if (control && (key == L'A' || key == L'a')) {
        field->value[0] = L'\0';
        InvalidateRect(g.hwnd, NULL, FALSE);
        return;
    }
    switch (key) {
    case VK_BACK: field_backspace(); break;
    case VK_DELETE: field->value[0] = L'\0'; InvalidateRect(g.hwnd, NULL, FALSE); break;
    case VK_RETURN:
        if (field->id == 0)
            send_from_field();
        else
            cycle_field();
        break;
    case VK_TAB: cycle_field(); break;
    case VK_ESCAPE: g.active_field = -1; InvalidateRect(g.hwnd, NULL, FALSE); break;
    default: break;
    }
}

static LRESULT CALLBACK window_proc(HWND hwnd, UINT message, WPARAM w_param, LPARAM l_param)
{
    switch (message) {
    case WM_CREATE: {
        LPCREATESTRUCTW create = (LPCREATESTRUCTW)l_param;
        BOOL dark = TRUE;
        g.hwnd = hwnd;
        g.instance = create->hInstance;
        g.sound_on = 1;
        g.auto_speak = 1;
        g.control_allowed = 0;
        g.speech_state = 0;
        g.page = PAGE_CHAT;
        init_fonts();
        init_fields();
        reset_chat();
        speech_set_handlers(on_speech_text, on_speech_state);
        g.speech_available = speech_initialize(hwnd) == 0;
        if (!g.speech_available)
            toast(L"Системные голосовые компоненты не найдены. Текстовый чат продолжит работать.");
#ifdef DWMWA_USE_IMMERSIVE_DARK_MODE
        DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark, sizeof(dark));
#endif
        SetTimer(hwnd, TIMER_ID, FRAME_MS, NULL);
        layout_window();
        return 0;
    }
    case WM_PAINT: {
        PAINTSTRUCT paint;
        HDC memory_dc;
        HBITMAP bitmap;
        HGDIOBJ old_bitmap;
        RECT client;
        int width;
        int height;
        BeginPaint(hwnd, &paint);
        GetClientRect(hwnd, &client);
        width = rect_width(&client);
        height = rect_height(&client);
        memory_dc = CreateCompatibleDC(paint.hdc);
        bitmap = CreateCompatibleBitmap(paint.hdc, width, height);
        old_bitmap = SelectObject(memory_dc, bitmap);
        layout_window();
        draw_all(memory_dc);
        BitBlt(paint.hdc, 0, 0, width, height, memory_dc, 0, 0, SRCCOPY);
        SelectObject(memory_dc, old_bitmap);
        DeleteObject(bitmap);
        DeleteDC(memory_dc);
        EndPaint(hwnd, &paint);
        return 0;
    }
    case WM_ERASEBKGND:
        return 1;
    case WM_SIZE:
        layout_window();
        InvalidateRect(hwnd, NULL, FALSE);
        return 0;
    case WM_GETMINMAXINFO: {
        MINMAXINFO *info = (MINMAXINFO *)l_param;
        info->ptMinTrackSize.x = 900;
        info->ptMinTrackSize.y = 600;
        return 0;
    }
    case WM_TIMER:
        ++g.tick;
        if (g.listening_since && GetTickCount() - g.listening_since > 12000) {
            speech_stop_listening();
            toast(L"Время прослушивания истекло. Нажмите «Слушать», чтобы попробовать ещё раз.");
        }
        InvalidateRect(hwnd, NULL, FALSE);
        return 0;
    case WM_LBUTTONDOWN: {
        int x = GET_X_LPARAM(l_param);
        int y = GET_Y_LPARAM(l_param);
        int button = hit_button(x, y);
        int field = hit_field(x, y);
        SetFocus(hwnd);
        if (button) {
            g.pressed_id = button;
            SetCapture(hwnd);
        } else if (field >= 0) {
            g.active_field = field;
        } else {
            g.active_field = -1;
        }
        InvalidateRect(hwnd, NULL, FALSE);
        return 0;
    }
    case WM_LBUTTONUP: {
        int x = GET_X_LPARAM(l_param);
        int y = GET_Y_LPARAM(l_param);
        int button = hit_button(x, y);
        if (g.pressed_id && button == g.pressed_id)
            handle_button(button);
        g.pressed_id = 0;
        if (GetCapture() == hwnd)
            ReleaseCapture();
        InvalidateRect(hwnd, NULL, FALSE);
        return 0;
    }
    case WM_MOUSEMOVE: {
        int x = GET_X_LPARAM(l_param);
        int y = GET_Y_LPARAM(l_param);
        int button = hit_button(x, y);
        int field = hit_field(x, y);
        if (button != g.hover_id) {
            g.hover_id = button;
            InvalidateRect(hwnd, NULL, FALSE);
        }
        SetCursor(LoadCursorW(NULL, (button || field >= 0) ? IDC_HAND : IDC_ARROW));
        return 0;
    }
    case WM_MOUSEWHEEL:
        if (g.page == PAGE_CHAT) {
            int delta = GET_WHEEL_DELTA_WPARAM(w_param);
            g.chat_scroll += delta > 0 ? 120 : -120;
            g.chat_scroll = max(0, g.chat_scroll);
            InvalidateRect(hwnd, NULL, FALSE);
        }
        return 0;
    case WM_KEYDOWN:
        on_key_down(w_param);
        return 0;
    case WM_CHAR:
        if (w_param >= 32 && w_param != 127)
            field_append((wchar_t)w_param);
        return 0;
    case WM_PASTE:
        field_paste();
        return 0;
    case WM_ACTIVATEAPP:
        if (!w_param) {
            HWND foreground = GetForegroundWindow();
            wchar_t class_name[64];
            class_name[0] = L'\0';
            if (foreground && foreground != hwnd && IsWindow(foreground)) {
                GetClassNameW(foreground, class_name, 64);
                if (wcscmp(class_name, L"#32770") != 0)
                    g.last_external = foreground;
            }
        }
        return 0;
    case WM_DOZA_SPEECH:
        speech_handle_events();
        return 0;
    case WM_DOZA_WEATHER:
        weather_handle_message(l_param);
        return 0;
    case WM_CLOSE:
        speech_stop();
        speech_stop_listening();
        DestroyWindow(hwnd);
        return 0;
    case WM_DESTROY:
        KillTimer(hwnd, TIMER_ID);
        weather_shutdown();
        speech_shutdown();
        free_fonts();
        PostQuitMessage(0);
        return 0;
    default:
        return DefWindowProcW(hwnd, message, w_param, l_param);
    }
}

static ATOM register_window_class(HINSTANCE instance)
{
    WNDCLASSEXW window_class;
    ZeroMemory(&window_class, sizeof(window_class));
    window_class.cbSize = sizeof(window_class);
    window_class.style = CS_DBLCLKS;
    window_class.lpfnWndProc = window_proc;
    window_class.hInstance = instance;
    window_class.hIcon = LoadIconW(instance, MAKEINTRESOURCEW(1));
    window_class.hIconSm = LoadIconW(instance, MAKEINTRESOURCEW(1));
    window_class.hCursor = LoadCursorW(NULL, IDC_ARROW);
    window_class.lpszClassName = L"DozaAgentWindow";
    return RegisterClassExW(&window_class);
}

int WINAPI WinMain(HINSTANCE instance, HINSTANCE previous, LPSTR command_line, int show_command)
{
    HWND window;
    MSG message;
    HRESULT com_result;
    INITCOMMONCONTROLSEX controls;

    (void)previous;
    (void)command_line;
    SetProcessDPIAware();
    controls.dwSize = sizeof(controls);
    controls.dwICC = ICC_STANDARD_CLASSES | ICC_WIN95_CLASSES;
    InitCommonControlsEx(&controls);
    com_result = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
    if (FAILED(com_result)) {
        MessageBoxW(NULL, L"Не удалось инициализировать компоненты операционной системы.", APP_NAME, MB_OK | MB_ICONERROR);
        return 1;
    }
    g.instance = instance;
    if (!register_window_class(instance)) {
        CoUninitialize();
        return 1;
    }
    window = CreateWindowExW(WS_EX_APPWINDOW, L"DozaAgentWindow", L"DozaAgent — Алина",
                             WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN,
                             CW_USEDEFAULT, CW_USEDEFAULT, 1120, 720,
                             NULL, NULL, instance, NULL);
    if (!window) {
        CoUninitialize();
        return 1;
    }
    ShowWindow(window, show_command);
    UpdateWindow(window);
    while (GetMessageW(&message, NULL, 0, 0) > 0) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }
    CoUninitialize();
    return (int)message.wParam;
}
