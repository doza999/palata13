#ifndef DOZA_ACTIONS_H
#define DOZA_ACTIONS_H

#include <windows.h>

/* Каждое действие вызывает явное подтверждение пользователя. */
int action_click(HWND owner, HWND target, int right_button);
int action_move(HWND owner, int x, int y);
int action_type(HWND owner, HWND target, const wchar_t *text);
int action_key_enter(HWND owner, HWND target);
int action_open_notepad(HWND owner);

#endif
