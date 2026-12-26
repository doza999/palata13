#include "actions.h"

#include <shellapi.h>
#include <stdio.h>
#include <wchar.h>

static int confirmed(HWND owner, const wchar_t *message)
{
    return MessageBoxW(owner, message, L"Подтверждение действия", MB_YESNO | MB_ICONWARNING | MB_DEFBUTTON2) == IDYES;
}

static void restore_window(HWND target)
{
    if (target && IsWindow(target) && target != GetDesktopWindow()) {
        SetForegroundWindow(target);
        Sleep(140);
    }
}

int action_click(HWND owner, HWND target, int right_button)
{
    INPUT input;
    const wchar_t *message = right_button
        ? L"Разрешить одно нажатие правой кнопки мыши в текущей позиции курсора?"
        : L"Разрешить одно нажатие левой кнопки мыши в текущей позиции курсора?";

    if (!confirmed(owner, message))
        return 0;
    restore_window(target);
    ZeroMemory(&input, sizeof(input));
    input.type = INPUT_MOUSE;
    input.mi.dwFlags = right_button ? MOUSEEVENTF_RIGHTDOWN : MOUSEEVENTF_LEFTDOWN;
    SendInput(1, &input, sizeof(input));
    ZeroMemory(&input, sizeof(input));
    input.type = INPUT_MOUSE;
    input.mi.dwFlags = right_button ? MOUSEEVENTF_RIGHTUP : MOUSEEVENTF_LEFTUP;
    SendInput(1, &input, sizeof(input));
    return 1;
}

int action_move(HWND owner, int x, int y)
{
    wchar_t message[256];
    int max_x = GetSystemMetrics(SM_CXSCREEN) - 1;
    int max_y = GetSystemMetrics(SM_CYSCREEN) - 1;

    if (x < 0 || y < 0 || x > max_x || y > max_y) {
        MessageBoxW(owner, L"Координаты выходят за пределы экрана.", L"Проверьте координаты", MB_OK | MB_ICONINFORMATION);
        return 0;
    }
    _snwprintf(message, 255, L"Переместить курсор в точку X: %d, Y: %d?", x, y);
    message[255] = L'\0';
    if (!confirmed(owner, message))
        return 0;
    return SetCursorPos(x, y) != 0;
}

int action_type(HWND owner, HWND target, const wchar_t *text)
{
    size_t i;
    size_t length;

    if (!target || !IsWindow(target) || target == owner) {
        MessageBoxW(owner, L"Сначала выберите другое окно на рабочем столе, затем вернитесь в DozaAgent.", L"Окно не выбрано", MB_OK | MB_ICONINFORMATION);
        return 0;
    }
    if (!text || !*text) {
        MessageBoxW(owner, L"Введите текст, который нужно отправить.", L"Пустой текст", MB_OK | MB_ICONINFORMATION);
        return 0;
    }
    if (!confirmed(owner, L"Отправить введённый текст в последнее выбранное окно? Проверьте, что в нём не открыты важные данные."))
        return 0;

    restore_window(target);
    length = wcslen(text);
    for (i = 0; i < length; ++i) {
        INPUT input;
        ZeroMemory(&input, sizeof(input));
        input.type = INPUT_KEYBOARD;
        input.ki.wScan = (WORD)text[i];
        input.ki.dwFlags = KEYEVENTF_UNICODE;
        SendInput(1, &input, sizeof(input));
        ZeroMemory(&input, sizeof(input));
        input.type = INPUT_KEYBOARD;
        input.ki.wScan = (WORD)text[i];
        input.ki.dwFlags = KEYEVENTF_UNICODE | KEYEVENTF_KEYUP;
        SendInput(1, &input, sizeof(input));
    }
    return 1;
}

int action_key_enter(HWND owner, HWND target)
{
    INPUT input;

    if (!target || !IsWindow(target) || target == owner) {
        MessageBoxW(owner, L"Сначала выберите другое окно на рабочем столе, затем вернитесь в DozaAgent.", L"Окно не выбрано", MB_OK | MB_ICONINFORMATION);
        return 0;
    }
    if (!confirmed(owner, L"Нажать клавишу Enter в последнее выбранное окно?"))
        return 0;
    restore_window(target);
    ZeroMemory(&input, sizeof(input));
    input.type = INPUT_KEYBOARD;
    input.ki.wVk = VK_RETURN;
    SendInput(1, &input, sizeof(input));
    ZeroMemory(&input, sizeof(input));
    input.type = INPUT_KEYBOARD;
    input.ki.wVk = VK_RETURN;
    input.ki.dwFlags = KEYEVENTF_KEYUP;
    SendInput(1, &input, sizeof(input));
    return 1;
}

int action_open_notepad(HWND owner)
{
    HINSTANCE result;

    if (!confirmed(owner, L"Открыть «Блокнот» на вашем компьютере?"))
        return 0;
    result = ShellExecuteW(owner, L"open", L"notepad.exe", NULL, NULL, SW_SHOWNORMAL);
    return (INT_PTR)result > 32;
}
