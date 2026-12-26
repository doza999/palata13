#ifndef DOZA_SPEECH_H
#define DOZA_SPEECH_H

#include <windows.h>
#include <sapi.h>

#define WM_DOZA_SPEECH (WM_APP + 100)

typedef void (*DozaSpeechTextHandler)(const wchar_t *text);
typedef void (*DozaSpeechStateHandler)(int state);

int speech_initialize(HWND window);
void speech_shutdown(void);
void speech_set_handlers(DozaSpeechTextHandler text_handler, DozaSpeechStateHandler state_handler);
int speech_speak(const wchar_t *text);
void speech_stop(void);
int speech_start_listening(void);
void speech_stop_listening(void);
void speech_handle_events(void);
int speech_is_available(void);
int speech_has_voice(void);
int speech_has_recognition(void);
int speech_is_listening(void);
const wchar_t *speech_voice_name(void);

#endif
