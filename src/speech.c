#define INITGUID
#include "speech.h"

#include <objbase.h>
#include <stdio.h>
#include <wchar.h>

static ISpVoice *g_voice = NULL;
static ISpRecoContext *g_reco = NULL;
static ISpRecoGrammar *g_grammar = NULL;
static HWND g_window = NULL;
static int g_listening = 0;
static int g_speaking = 0;
static DozaSpeechTextHandler g_text_handler = NULL;
static DozaSpeechStateHandler g_state_handler = NULL;
static wchar_t g_voice_name[256] = L"Системный голос операционной системы";

static void set_state(int state)
{
    if (state == 0 || state == 1)
        g_listening = (state == 1);
    if (state == 0 || state == 2)
        g_speaking = (state == 2);
    if (g_state_handler)
        g_state_handler(state);
}

static void lowercase_text(wchar_t *text)
{
    size_t i;
    CharLowerBuffW(text, (DWORD)wcslen(text));
    for (i = 0; text[i]; ++i) {
        if (text[i] == L'ё')
            text[i] = L'e';
    }
}

/* Признаки голоса: женский, русский и известный качественный вариант. */
static int voice_text_flags(const wchar_t *text)
{
    wchar_t lower[1024];
    int flags = 0;

    if (!text || wcslen(text) >= 1024)
        return 0;
    wcscpy(lower, text);
    lowercase_text(lower);
    if (wcsstr(lower, L"zira") || wcsstr(lower, L"irina") ||
        wcsstr(lower, L"millena") || wcsstr(lower, L"female") ||
        wcsstr(lower, L"жен") || wcsstr(lower, L"elena") ||
        wcsstr(lower, L"maria") || wcsstr(lower, L"anna"))
        flags |= 1;
    if (wcsstr(lower, L"russian") || wcsstr(lower, L"рус") ||
        wcsstr(lower, L"росс") || wcsstr(lower, L"ru-ru") ||
        wcsstr(lower, L"ru_ru") || wcsstr(lower, L"ruru") ||
        wcsstr(lower, L"(ru)") || wcsstr(lower, L"language=419") ||
        wcsstr(lower, L"lang=419") || wcsstr(lower, L"0419"))
        flags |= 2;
    if (wcsstr(lower, L"zira") || wcsstr(lower, L"irina") ||
        wcsstr(lower, L"millena") || wcsstr(lower, L"elena") ||
        wcsstr(lower, L"maria") || wcsstr(lower, L"anna"))
        flags |= 4;
    return flags;
}

static void copy_voice_name(wchar_t *destination, size_t capacity, const wchar_t *source)
{
    if (!destination || capacity == 0)
        return;
    if (!source || !*source)
        source = L"Женский системный голос";
    wcsncpy(destination, source, capacity - 1);
    destination[capacity - 1] = L'\0';
}

static void choose_voice(void)
{
    ISpObjectTokenCategory *category = NULL;
    IEnumSpObjectTokens *tokens = NULL;
    ISpObjectToken *token = NULL;
    ISpObjectToken *best_token = NULL;
    wchar_t best_name[256] = L"Женский системный голос";
    int best_score = -1;
    ULONG fetched = 0;
    HRESULT hr;

    if (!g_voice)
        return;
    hr = CoCreateInstance(&CLSID_SpObjectTokenCategory, NULL, CLSCTX_ALL,
                          &IID_ISpObjectTokenCategory, (void **)&category);
    if (FAILED(hr) || !category)
        return;
    if (FAILED(ISpObjectTokenCategory_SetId(category, SPCAT_VOICES, FALSE)) ||
        FAILED(ISpObjectTokenCategory_EnumTokens(category, NULL, NULL, &tokens))) {
        ISpObjectTokenCategory_Release(category);
        return;
    }
    ISpObjectTokenCategory_Release(category);
    if (!tokens)
        return;

    while (IEnumSpObjectTokens_Next(tokens, 1, &token, &fetched) == S_OK && fetched == 1) {
        LPWSTR description = NULL;
        LPWSTR attributes = NULL;
        LPWSTR id = NULL;
        int flags = 0;
        int score;

        if (SUCCEEDED(ISpObjectToken_GetStringValue(token, NULL, &description)) && description)
            flags |= voice_text_flags(description);
        if (SUCCEEDED(ISpObjectToken_GetStringValue(token, L"Attributes", &attributes)) && attributes)
            flags |= voice_text_flags(attributes);
        if (SUCCEEDED(ISpObjectToken_GetId(token, &id)) && id)
            flags |= voice_text_flags(id);

        /* Не заменяем системный голос на мужской, если женского не найдено. */
        if (flags & 1) {
            score = 1 + ((flags & 2) ? 4 : 0) + ((flags & 4) ? 2 : 0);
            if (score > best_score) {
                if (best_token)
                    ISpObjectToken_Release(best_token);
                best_token = token;
                ISpObjectToken_AddRef(best_token);
                best_score = score;
                copy_voice_name(best_name, 256,
                                description ? description : (id ? id : NULL));
            }
        }

        if (description)
            CoTaskMemFree(description);
        if (attributes)
            CoTaskMemFree(attributes);
        if (id)
            CoTaskMemFree(id);
        ISpObjectToken_Release(token);
        token = NULL;
    }
    IEnumSpObjectTokens_Release(tokens);

    if (best_token) {
        if (SUCCEEDED(ISpVoice_SetVoice(g_voice, best_token)))
            copy_voice_name(g_voice_name, 256, best_name);
        ISpObjectToken_Release(best_token);
    }
}

static void initialize_recognition(void)
{
    ULONGLONG interest = SPFEI(SPEI_RECOGNITION) |
                         SPFEI(SPEI_SOUND_START) |
                         SPFEI(SPEI_SOUND_END) |
                         SPFEI(SPEI_FALSE_RECOGNITION);
    HRESULT hr;

    hr = CoCreateInstance(&CLSID_SpSharedRecoContext, NULL, CLSCTX_ALL,
                          &IID_ISpRecoContext, (void **)&g_reco);
    if (FAILED(hr) || !g_reco) {
        g_reco = NULL;
        return;
    }
    if (FAILED(ISpRecoContext_SetNotifyWindowMessage(g_reco, g_window, WM_DOZA_SPEECH, 0, 0)) ||
        FAILED(ISpRecoContext_SetInterest(g_reco, interest, interest)) ||
        FAILED(ISpRecoContext_CreateGrammar(g_reco, 0, &g_grammar)) || !g_grammar ||
        FAILED(ISpRecoGrammar_LoadDictation(g_grammar, NULL, SPLO_DYNAMIC))) {
        if (g_grammar) {
            ISpRecoGrammar_Release(g_grammar);
            g_grammar = NULL;
        }
        ISpRecoContext_Release(g_reco);
        g_reco = NULL;
    }
}

int speech_initialize(HWND window)
{
    HRESULT hr;

    g_window = window;
    hr = CoCreateInstance(&CLSID_SpVoice, NULL, CLSCTX_ALL,
                          &IID_ISpVoice, (void **)&g_voice);
    if (SUCCEEDED(hr) && g_voice) {
        ULONGLONG voice_interest = SPFEI(SPEI_END_INPUT_STREAM);
        ISpVoice_SetRate(g_voice, -2);
        ISpVoice_SetVolume(g_voice, 100);
        ISpVoice_SetNotifyWindowMessage(g_voice, g_window, WM_DOZA_SPEECH, 0, 0);
        ISpVoice_SetInterest(g_voice, voice_interest, voice_interest);
        choose_voice();
    } else {
        g_voice = NULL;
    }
    initialize_recognition();
    return (g_voice || g_reco) ? 0 : -1;
}

void speech_set_handlers(DozaSpeechTextHandler text_handler, DozaSpeechStateHandler state_handler)
{
    g_text_handler = text_handler;
    g_state_handler = state_handler;
}

static wchar_t *escape_xml_text(const wchar_t *text)
{
    size_t length = wcslen(text);
    size_t capacity = length * 6 + 1;
    wchar_t *result = (wchar_t *)HeapAlloc(GetProcessHeap(), 0, capacity * sizeof(wchar_t));
    wchar_t *out;
    size_t i;
    if (!result)
        return NULL;
    out = result;
    for (i = 0; i < length; ++i) {
        const wchar_t *replacement = NULL;
        if (text[i] == L'&') replacement = L"&amp;";
        else if (text[i] == L'<') replacement = L"&lt;";
        else if (text[i] == L'>') replacement = L"&gt;";
        if (replacement) {
            size_t replacement_length = wcslen(replacement);
            wcsncpy(out, replacement, replacement_length);
            out += replacement_length;
        } else {
            *out++ = text[i];
        }
    }
    *out = L'\0';
    return result;
}

static int speak_with_warm_tone(const wchar_t *text)
{
    static const wchar_t prefix[] = L"<pitch middle=\"2\">";
    static const wchar_t suffix[] = L"</pitch>";
    wchar_t *escaped = escape_xml_text(text);
    wchar_t *xml = NULL;
    size_t size;
    HRESULT hr = E_FAIL;

    if (escaped) {
        size = (wcslen(prefix) + wcslen(escaped) + wcslen(suffix) + 1) * sizeof(wchar_t);
        xml = (wchar_t *)HeapAlloc(GetProcessHeap(), 0, size);
        if (xml) {
            wcscpy(xml, prefix);
            wcscat(xml, escaped);
            wcscat(xml, suffix);
            hr = ISpVoice_Speak(g_voice, xml,
                                SPF_ASYNC | SPF_PURGEBEFORESPEAK | SPF_IS_XML | SPF_PARSE_SAPI,
                                NULL);
        }
        HeapFree(GetProcessHeap(), 0, escaped);
    }
    if (xml)
        HeapFree(GetProcessHeap(), 0, xml);
    return SUCCEEDED(hr);
}

int speech_speak(const wchar_t *text)
{
    HRESULT hr;
    int spoken = 0;

    if (!g_voice || !text || !*text)
        return -1;
    speech_stop_listening();
    spoken = speak_with_warm_tone(text);
    if (!spoken) {
        hr = ISpVoice_Speak(g_voice, text, SPF_ASYNC | SPF_PURGEBEFORESPEAK, NULL);
        if (FAILED(hr))
            return -1;
    }
    set_state(2);
    return 0;
}

void speech_stop(void)
{
    if (g_voice)
        ISpVoice_Speak(g_voice, L"", SPF_PURGEBEFORESPEAK, NULL);
    g_speaking = 0;
    if (g_listening)
        set_state(1);
    else
        set_state(0);
}

int speech_start_listening(void)
{
    if (!g_reco || !g_grammar)
        return -1;
    speech_stop();
    if (FAILED(ISpRecoGrammar_SetDictationState(g_grammar, SPRS_ACTIVE)))
        return -1;
    set_state(1);
    return 0;
}

void speech_stop_listening(void)
{
    if (g_grammar)
        ISpRecoGrammar_SetDictationState(g_grammar, SPRS_INACTIVE);
    g_listening = 0;
    if (g_speaking)
        set_state(2);
    else
        set_state(0);
}

static void handle_voice_events(void)
{
    SPEVENT events[16];
    ULONG fetched = 0;
    ULONG i;

    if (!g_voice || FAILED(ISpVoice_GetEvents(g_voice, 16, events, &fetched)))
        return;
    for (i = 0; i < fetched; ++i) {
        if (events[i].eEventId == SPEI_END_INPUT_STREAM) {
            g_speaking = 0;
            if (g_listening)
                set_state(1);
            else
                set_state(0);
        }
    }
}

void speech_handle_events(void)
{
    SPEVENT events[16];
    ULONG fetched = 0;
    ULONG i;

    handle_voice_events();
    if (!g_reco)
        return;
    if (FAILED(ISpRecoContext_GetEvents(g_reco, 16, events, &fetched)))
        return;
    for (i = 0; i < fetched; ++i) {
        if (events[i].eEventId == SPEI_SOUND_START) {
            set_state(1);
        } else if (events[i].eEventId == SPEI_RECOGNITION &&
                   events[i].elParamType == SPET_LPARAM_IS_OBJECT && events[i].lParam) {
            ISpRecoResult *result = (ISpRecoResult *)(uintptr_t)events[i].lParam;
            LPWSTR text = NULL;
            wchar_t recognized[2048];
            int has_text = 0;

            recognized[0] = L'\0';
            if (SUCCEEDED(ISpRecoResult_GetText(result, 0, (ULONG)-1, TRUE, &text, NULL)) && text) {
                _snwprintf(recognized, 2047, L"%ls", text);
                recognized[2047] = L'\0';
                has_text = recognized[0] != L'\0';
                CoTaskMemFree(text);
            }
            ISpRecoResult_Release(result);
            speech_stop_listening();
            if (has_text && g_text_handler)
                g_text_handler(recognized);
        } else if (events[i].eEventId == SPEI_FALSE_RECOGNITION) {
            if (events[i].elParamType == SPET_LPARAM_IS_OBJECT && events[i].lParam)
                ISpRecoResult_Release((ISpRecoResult *)(uintptr_t)events[i].lParam);
            speech_stop_listening();
        }
    }
}

void speech_shutdown(void)
{
    if (g_grammar) {
        ISpRecoGrammar_SetDictationState(g_grammar, SPRS_INACTIVE);
        ISpRecoGrammar_Release(g_grammar);
        g_grammar = NULL;
    }
    if (g_reco) {
        ISpRecoContext_Release(g_reco);
        g_reco = NULL;
    }
    if (g_voice) {
        ISpVoice_Speak(g_voice, L"", SPF_PURGEBEFORESPEAK, NULL);
        ISpVoice_Release(g_voice);
        g_voice = NULL;
    }
    g_window = NULL;
    g_listening = 0;
    g_speaking = 0;
}

int speech_is_available(void)
{
    return g_voice != NULL || g_reco != NULL;
}

int speech_has_voice(void)
{
    return g_voice != NULL;
}

int speech_has_recognition(void)
{
    return g_reco != NULL && g_grammar != NULL;
}

int speech_is_listening(void)
{
    return g_listening;
}

const wchar_t *speech_voice_name(void)
{
    return g_voice_name;
}
