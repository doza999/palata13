"""Полный конвейер генерации DozaAi без зависимости от графического интерфейса.

Модуль намеренно не импортирует PySide6: его можно тестировать и использовать
из консоли. ``PipelineWorker`` из pipeline.py — лишь тонкая QThread-обёртка.
"""
from __future__ import annotations

import io
import json
import shutil
import time
from pathlib import Path
from typing import Callable, Optional

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

from ..config import add_history
from ..model import Scene, VideoSpec
from ..util import ensure_dir, projects_dir, resource_path, safe_filename
from .horde import Horde
from .local_art import FrameRenderer, make_base_art
from .music import render_music
from .pollinations import Pollinations
from .scenario import build_scenes
from .tts import TTSEngine
from .video import VideoEncoder, audio_to_numpy, first_frame, mux_video_audio, save_wav

ProgressCallback = Callable[[str, int, str], None]
LogCallback = Callable[[str], None]
CancelCallback = Callable[[], bool]

_FONT_PATHS = ["assets/fonts/DejaVuSans-Bold.ttf", "assets/fonts/DejaVuSans.ttf"]
_FONT_FALLBACKS = {
    "win32": [r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arial.ttf"],
    "darwin": ["/System/Library/Fonts/Helvetica.ttc", "/Library/Fonts/Arial.ttf"],
}.get(__import__("sys").platform, [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
])
_font_cache: dict[tuple[int, bool], ImageFont.FreeTypeFont] = {}


class GenerationCancelled(Exception):
    """Пользователь отменил генерацию."""


def get_font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    size = max(8, int(size))
    key = (size, bold)
    if key in _font_cache:
        return _font_cache[key]
    font = None
    bundled = _FONT_PATHS if bold else list(reversed(_FONT_PATHS))
    fallbacks = _FONT_FALLBACKS if bold else list(reversed(_FONT_FALLBACKS))
    for candidate in bundled + fallbacks:
        try:
            path = Path(candidate)
            if not path.is_absolute():
                path = resource_path(path)
            if path.exists():
                font = ImageFont.truetype(str(path), size)
                break
        except (OSError, ValueError):
            continue
    if font is None:
        font = ImageFont.load_default()
    _font_cache[key] = font
    return font


def _text_width(text: str, font: ImageFont.FreeTypeFont) -> float:
    try:
        return float(font.getlength(text))
    except Exception:
        return float(len(text) * max(8, font.size // 2))


def _wrap_text(text: str, font: ImageFont.FreeTypeFont, max_width: int) -> list[str]:
    """Перенос по словам с аварийным разрывом очень длинных слов."""
    max_width = max(16, int(max_width))
    lines: list[str] = []
    for paragraph in (text or "").splitlines() or [""]:
        current = ""
        for word in paragraph.split():
            trial = f"{current} {word}".strip()
            if _text_width(trial, font) <= max_width:
                current = trial
                continue
            if current:
                lines.append(current)
                current = ""
            while _text_width(word, font) > max_width and len(word) > 1:
                cut = len(word)
                while cut > 1 and _text_width(word[:cut], font) > max_width:
                    cut -= 1
                lines.append(word[:cut])
                word = word[cut:]
            current = word
        if current:
            lines.append(current)
    return lines or [""]


def _text_size(draw: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont) -> tuple[int, int]:
    try:
        box = draw.textbbox((0, 0), text, font=font)
        return box[2] - box[0], box[3] - box[1]
    except Exception:
        return int(_text_width(text, font)), max(8, font.size)


def _centered_text(draw: ImageDraw.ImageDraw, lines: list[str], font: ImageFont.FreeTypeFont,
                   y: float, w: int, fill: tuple, line_height: int) -> int:
    for line in lines:
        width, _ = _text_size(draw, line, font)
        draw.text(((w - width) / 2, y), line, font=font, fill=fill)
        y += line_height
    return int(y)


def make_end_card(w: int, h: int) -> Image.Image:
    """Финальная заставка с фирменным логотипом, автором и Telegram."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rectangle([0, 0, w, h], fill=(5, 5, 5, 130))
    card_w, card_h = int(w * 0.80), int(h * 0.42)
    x0, y0 = (w - card_w) // 2, (h - card_h) // 2
    draw.rounded_rectangle(
        [x0, y0, x0 + card_w, y0 + card_h], radius=max(4, int(h * 0.03)),
        fill=(14, 14, 12, 238), outline=(255, 214, 10, 255), width=max(1, int(h * 0.004)),
    )
    logo_size = max(24, int(h * 0.15))
    lx = x0 + int(card_w * 0.06)
    ly = y0 + (card_h - logo_size) // 2
    logo_path = resource_path("assets/logo.png")
    logo_loaded = False
    if logo_path.exists():
        try:
            with Image.open(logo_path) as source:
                logo = source.convert("RGBA").resize((logo_size, logo_size), Image.Resampling.LANCZOS)
            img.alpha_composite(logo, (lx, ly))
            logo_loaded = True
        except OSError:
            logo_loaded = False
    if not logo_loaded:
        draw.rounded_rectangle([lx, ly, lx + logo_size, ly + logo_size], radius=logo_size // 4,
                               fill=(255, 214, 10, 255))
        pad = logo_size // 4
        draw.polygon([(lx + pad, ly + pad), (lx + pad, ly + logo_size - pad),
                      (lx + logo_size - pad, ly + logo_size // 2)], fill=(15, 15, 12, 255))

    tx = lx + logo_size + int(card_w * 0.04)
    max_text_w = x0 + card_w - tx - int(card_w * 0.04)
    big = get_font(int(h * 0.050))
    small = get_font(int(h * 0.027), bold=False)
    title_lines = _wrap_text("Создано в DozaAi", big, max_text_w)
    tag_lines = _wrap_text("бесплатная ИИ-видеомастерская", small, max_text_w)
    credit_lines = _wrap_text("автор: doza  ·  Telegram: @TheAmnesty", small, max_text_w)
    big_lh = max(10, int(h * 0.060))
    small_lh = max(9, int(h * 0.036))
    total_h = len(title_lines) * big_lh + len(tag_lines) * small_lh + len(credit_lines) * small_lh
    y = y0 + max(2, (card_h - total_h) // 2)
    draw = ImageDraw.Draw(img)
    for line in title_lines:
        draw.text((tx, y), line, font=big, fill=(255, 214, 10, 255))
        y += big_lh
    for line in tag_lines:
        draw.text((tx, y), line, font=small, fill=(230, 225, 205, 255))
        y += small_lh
    for line in credit_lines:
        draw.text((tx, y), line, font=small, fill=(255, 255, 255, 255))
        y += small_lh
    return img


def overlay_frame(img: Image.Image, scene: Scene, scene_time: float, global_time: float,
                  total_dur: float, end_card: Optional[Image.Image], show_watermark: bool) -> Image.Image:
    """Титры, субтитры, логотип-баг и финальная заставка для одного кадра."""
    w, h = img.size
    rgba = img.convert("RGBA")

    title_duration = min(2.4, max(0.8, scene.duration * 0.35))
    if 0.0 <= scene_time <= title_duration:
        alpha = 1.0
        if scene_time < 0.35:
            alpha = scene_time / 0.35
        elif scene_time > title_duration - 0.35:
            alpha = max(0.0, (title_duration - scene_time) / 0.35)
        overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        draw = ImageDraw.Draw(overlay)
        draw.rectangle([0, 0, w, h], fill=(0, 0, 0, int(100 * alpha)))
        f_num = get_font(int(h * 0.13))
        f_title = get_font(int(h * 0.048))
        f_sub = get_font(int(h * 0.024), bold=False)
        number = f"{scene.index + 1:02d}"
        _, num_h = _text_size(draw, number, f_num)
        title_lines = _wrap_text(scene.title, f_title, int(w * 0.84))
        sub_lines = _wrap_text(scene.visual_ru[:140], f_sub, int(w * 0.80))
        title_lh = max(10, int(h * 0.060))
        sub_lh = max(9, int(h * 0.032))
        y = h * 0.22
        num_w, _ = _text_size(draw, number, f_num)
        draw.text(((w - num_w) / 2, y), number, font=f_num, fill=(255, 214, 10, int(255 * alpha)))
        y += num_h + h * 0.025
        y = _centered_text(draw, title_lines, f_title, y, w, (255, 255, 255, int(245 * alpha)), title_lh)
        line_w = int(w * 0.16)
        draw.rectangle([(w - line_w) / 2, y, (w + line_w) / 2, y + max(1, h // 270)],
                       fill=(255, 214, 10, int(220 * alpha)))
        y += h * 0.035
        _centered_text(draw, sub_lines, f_sub, y, w, (200, 195, 175, int(200 * alpha)), sub_lh)
        rgba = Image.alpha_composite(rgba, overlay)

    narration = (scene.narration or "").strip()
    if narration and 0.2 < scene_time < scene.duration:
        import re

        parts = [p.strip() for p in re.split(r"(?<=[.!?…])\s+", narration) if p.strip()] or [narration]
        weights = [max(1, len(p)) for p in parts]
        total_weight = sum(weights)
        elapsed = max(0.0, scene_time - 0.2)
        speech_dur = max(0.1, scene.duration - 0.3)
        acc = 0.0
        shown = parts[-1]
        for part, weight in zip(parts, weights):
            end = acc + weight / total_weight * speech_dur
            if elapsed < end:
                shown = part
                break
            acc = end
        font = get_font(int(h * 0.035), bold=False)
        lines = _wrap_text(shown, font, int(w * 0.80))
        line_h = max(10, int(h * 0.050))
        band_h = line_h * len(lines) + int(h * 0.03)
        y0 = max(0, h - band_h - int(h * 0.06))
        overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        draw = ImageDraw.Draw(overlay)
        draw.rounded_rectangle([int(w * 0.06), y0, int(w * 0.94), y0 + band_h],
                               radius=max(2, int(h * 0.015)), fill=(0, 0, 0, 170))
        _centered_text(draw, lines, font, y0 + int(h * 0.015), w, (255, 255, 255, 240), line_h)
        rgba = Image.alpha_composite(rgba, overlay)

    if show_watermark:
        draw = ImageDraw.Draw(rgba)
        font = get_font(int(h * 0.022))
        bug = f"DozaAi · {scene.index + 1:02d}"
        bug_w, bug_h = _text_size(draw, bug, font)
        draw.rectangle([w - bug_w - 26, 14, w - 10, 14 + bug_h + 12], fill=(0, 0, 0, 100))
        draw.text((w - bug_w - 18, 20), bug, font=font, fill=(255, 214, 10, 210))
        if end_card is not None and total_dur > 0 and global_time >= total_dur - 2.4:
            alpha = min(1.0, max(0.0, (global_time - (total_dur - 2.4)) / 0.45))
            card = end_card.copy()
            if alpha < 1.0:
                card.putalpha(card.getchannel("A").point(lambda value: int(value * alpha)))
            rgba = Image.alpha_composite(rgba, card)
    return rgba.convert("RGB")


def _decode_image(content: bytes) -> Image.Image:
    with Image.open(io.BytesIO(content)) as source:
        image = source.convert("RGB")
        image.load()
    return image


def _frame_counts(scenes: list[Scene], fps: int) -> list[int]:
    """Целое число кадров с минимумом 3 и точной общей длительностью."""
    if not scenes:
        return []
    ideal = [max(0.0, scene.duration) * fps for scene in scenes]
    target = max(3 * len(scenes), int(round(sum(ideal))))
    counts = [max(3, int(value)) for value in ideal]
    difference = target - sum(counts)
    while difference > 0:
        index = max(range(len(scenes)), key=lambda i: ideal[i] - counts[i])
        counts[index] += 1
        difference -= 1
    while difference < 0:
        candidates = [i for i, count in enumerate(counts) if count > 3]
        if not candidates:
            break
        index = max(candidates, key=lambda i: counts[i] - ideal[i])
        counts[index] -= 1
        difference += 1
    return counts


def _fade_audio(data: np.ndarray, sr: int) -> np.ndarray:
    data = np.array(data, dtype=np.float32, copy=True)
    fade_in = min(len(data), int(0.025 * sr))
    fade_out = min(len(data), int(0.08 * sr))
    if fade_in > 1:
        data[:fade_in] *= np.linspace(0.0, 1.0, fade_in, dtype=np.float32)
    if fade_out > 1:
        data[-fade_out:] *= np.linspace(1.0, 0.0, fade_out, dtype=np.float32)
    return data


def generate_video(spec: VideoSpec, progress: Optional[ProgressCallback] = None,
                   log: Optional[LogCallback] = None,
                   cancel_check: Optional[CancelCallback] = None) -> str:
    """Сгенерировать MP4 и вернуть путь. Исключения намеренно не маскируются."""
    temp_paths: list[Path] = []

    def emit_log(message: str) -> None:
        if log:
            log(message)

    def stage(name: str, percent: int, message: str) -> None:
        percent = int(max(0, min(100, percent)))
        if progress:
            progress(name, percent, message)
        emit_log(f"[{name}] {message}")

    def check_cancel() -> None:
        if cancel_check and cancel_check():
            raise GenerationCancelled()

    started = time.time()
    try:
        if spec.width < 2 or spec.height < 2 or spec.width % 2 or spec.height % 2:
            raise ValueError("Разрешение должно быть чётным, например 1280×720")
        if spec.fps <= 0:
            raise ValueError("Частота кадров должна быть больше нуля")
        output_root = ensure_dir(Path(spec.output_dir) if spec.output_dir else projects_dir())
        name = safe_filename(spec.project_name or spec.prompt or "video")
        ts = time.strftime("%Y%m%d_%H%M%S") + f"_{int(time.time() * 1000) % 1000:03d}"
        project = ensure_dir(output_root / f"{name}_{ts}")
        emit_log(f"Проект: {project}")
        check_cancel()

        client = None
        if spec.use_ai_scenario or spec.image_engine == "pollinations":
            client = Pollinations(spec.pollinations_key)

        # 1. Сценарий и точная раскадровка.
        stage("Сценарий", 3, "Анализирую замысел…")
        if spec.lock_scenes and spec.scenes:
            scenes = [Scene.from_dict(scene.to_dict()) for scene in spec.scenes]
            source = "ручной"
        else:
            scenes, source = build_scenes(
                spec.prompt, spec.style, spec.duration, spec.per_scene, spec.seed,
                spec.use_ai_scenario, client,
                lambda message: stage("Сценарий", 6, message),
            )
        if not scenes:
            raise RuntimeError("Не удалось построить сцены")
        if any(scene.duration <= 0 for scene in scenes):
            raise ValueError("Длительность каждой сцены должна быть больше нуля")
        for index, scene in enumerate(scenes):
            scene.index = index

        # Тайминг видео вычисляем до звука:crossfade не укорачивает сцены,
        # поэтому видео, музыка, озвучка и субтитры используют одну шкалу.
        fps = int(spec.fps)
        counts = _frame_counts(scenes, fps)
        total_frames = sum(counts)
        start_times: list[float] = []
        accumulator = 0
        for count in counts:
            start_times.append(accumulator / fps)
            accumulator += count
        total_dur = total_frames / fps
        stage("Сценарий", 9, f"Сцен: {len(scenes)} · хронометраж {total_dur:.1f} с · сценарий: {source}")

        # 2. Озвучка. Ошибка одного голоса не останавливает всё видео.
        stage("Голос", 11, "Синтезирую озвучку…")
        narration_paths: list[Optional[Path]] = []
        audio_dir = ensure_dir(project / "audio")
        tts = TTSEngine()
        voice_enabled = spec.voice_id not in ("", "none", "off")
        for index, scene in enumerate(scenes):
            check_cancel()
            path: Optional[Path] = None
            if voice_enabled and scene.narration.strip():
                try:
                    path = tts.synth(scene.narration, audio_dir / f"scene_{index:02d}.mp3",
                                     spec.voice_id, spec.voice_rate)
                except Exception as error:
                    emit_log(f"⚠ Сцена {index + 1}: озвучка недоступна ({error}) — будут субтитры")
            narration_paths.append(path)
            stage("Голос", 11 + int(19 * (index + 1) / len(scenes)),
                  f"Озвучка: сцена {index + 1}/{len(scenes)}")
        if not voice_enabled:
            emit_log("Озвучка отключена")

        # 3. Процедурная музыка той же длины, что и видеоряд.
        stage("Музыка", 31, "Синтезирую музыку…")
        music_path: Optional[Path] = None
        if spec.music_style and spec.music_style != "none":
            try:
                music = render_music(spec.music_style, total_dur, seed=spec.seed)
                music_path = save_wav(project / "music.wav", music, sr=44100)
                temp_paths.append(music_path)
                del music
                emit_log("Музыка синтезирована процедурно, без лицензий")
            except Exception as error:
                emit_log(f"⚠ Музыка не удалась: {error}")
        else:
            emit_log("Музыка отключена")

        # 4. Изображения сохраняем на диск, а не держим все сцены в RAM.
        if spec.image_engine == "pollinations":
            emit_log("Pollinations: на бесплатном тарифе возможен лимит ~1 кадр / 45 сек")
        elif spec.image_engine == "horde":
            emit_log("AI-Horde: возможна очередь бесплатного комьюнити-кластера")
        stage("Кадры", 38, "Готовлю изображения сцен…")
        width, height = int(spec.width), int(spec.height)
        images_dir = ensure_dir(project / "images")
        image_paths: list[Path] = []
        horde = None
        base_w = max(960, int(width * 1.25) // 2 * 2)
        base_h = max(540, int(base_w * height / width) // 2 * 2)
        for index, scene in enumerate(scenes):
            check_cancel()
            image: Optional[Image.Image] = None
            if spec.image_engine == "pollinations" and client is not None:
                try:
                    content = client.image(scene.visual_en, width=768, height=432, seed=scene.seed)
                    image = _decode_image(content)
                except Exception as error:
                    emit_log(f"⚠ Pollinations, сцена {index + 1}: {error} — локальный движок")
            elif spec.image_engine == "horde":
                try:
                    if horde is None:
                        horde = Horde()
                    content = horde.image(scene.visual_en, 768, 432, seed=scene.seed)
                    image = _decode_image(content)
                except Exception as error:
                    emit_log(f"⚠ AI-Horde, сцена {index + 1}: {error} — локальный движок")
            if image is None:
                image = make_base_art(
                    spec.style, scene.visual_en or scene.visual_ru, scene.seed,
                    w=base_w, h=base_h, element=scene.element,
                )
            image_path = images_dir / f"scene_{index:02d}.jpg"
            image.save(image_path, format="JPEG", quality=94)
            image.close()
            image_paths.append(image_path)
            stage("Кадры", 38 + int(17 * (index + 1) / len(scenes)),
                  f"Кадры: сцена {index + 1}/{len(scenes)}")

        # 5. Потоковый рендер. Одновременно в памяти не более двух сцен.
        stage("Рендер", 55, "Рендерю видео…")
        transition_frames = max(1, int(round(0.7 * fps)))
        temp_video = project / "render.mp4"
        temp_paths.append(temp_video)
        encoder = VideoEncoder(temp_video, width, height, fps, crf=20, preset="veryfast")
        end_card = make_end_card(width, height) if spec.watermark else None
        frame_index = 0
        previous: Optional[FrameRenderer] = None

        def render_one(renderer: FrameRenderer, t: float) -> Image.Image:
            if spec.scene_fx:
                return renderer.frame(t)
            return ImageOps.fit(renderer.base, (width, height), Image.Resampling.LANCZOS)

        try:
            for index, image_path in enumerate(image_paths):
                check_cancel()
                with Image.open(image_path) as image_file:
                    base = image_file.convert("RGB")
                renderer = FrameRenderer(base, width, height, seed=scenes[index].seed,
                                         reverse=(index % 2 == 1))
                base.close()
                for frame_in_scene in range(counts[index]):
                    check_cancel()
                    t = frame_in_scene / max(1, counts[index] - 1)
                    image = render_one(renderer, t)
                    if index > 0 and previous is not None and frame_in_scene < transition_frames:
                        alpha = (frame_in_scene + 1) / transition_frames
                        previous_t = 1.0 - (transition_frames - frame_in_scene) / counts[index - 1]
                        prev_image = render_one(previous, max(0.0, min(1.0, previous_t)))
                        image = Image.blend(prev_image, image, alpha)
                        prev_image.close()
                    global_time = frame_index / fps
                    scene_time = frame_in_scene / fps
                    image = overlay_frame(image, scenes[index], scene_time, global_time,
                                          total_dur, end_card, spec.watermark)
                    encoder.write(np.asarray(image, dtype=np.uint8))
                    image.close()
                    frame_index += 1
                    if frame_index % max(1, fps * 2) == 0:
                        percent = 55 + int(37 * frame_index / max(1, total_frames))
                        stage("Рендер", percent,
                              f"Кадры: {frame_index}/{total_frames} · {time.time() - started:.0f} с")
                previous = renderer
            encoder.close()
        except Exception:
            try:
                encoder.close()
            except Exception:
                pass
            raise
        finally:
            if previous is not None:
                previous.base.close()

        # 6. Микширование с границами массивов и fit озвучки в слот сцены.
        stage("Звук", 92, "Свожу звук…")
        sample_rate = 44100
        sample_count = int(round(total_dur * sample_rate))
        mix = np.zeros(sample_count, dtype=np.float32)
        if music_path is not None:
            try:
                music = audio_to_numpy(music_path, sample_rate)
                length = min(len(music), sample_count)
                mix[:length] += music[:length] * spec.music_volume
                del music
            except Exception as error:
                emit_log(f"⚠ Не удалось добавить музыку: {error}")
        for index, path in enumerate(narration_paths):
            if path is None or not Path(path).exists():
                continue
            try:
                offset = min(0.2, scenes[index].duration * 0.05)
                start = int((start_times[index] + offset) * sample_rate)
                available = max(0, sample_count - start)
                slot = max(0.1, scenes[index].duration - offset - 0.08)
                max_samples = min(available, int(slot * sample_rate))
                if max_samples <= 0:
                    continue
                voice = audio_to_numpy(Path(path), sample_rate)
                if len(voice) > max_samples:
                    tempo = len(voice) / max_samples * 1.01
                    try:
                        voice = audio_to_numpy(Path(path), sample_rate, tempo=tempo)
                    except Exception as error:
                        emit_log(f"⚠ Не удалось ускорить озвучку сцены {index + 1}: {error}")
                if len(voice) > max_samples:
                    voice = voice[:max_samples]
                voice = _fade_audio(voice, sample_rate)
                end = min(sample_count, start + len(voice))
                mix[start:end] += voice[:end - start] * spec.narration_volume
            except Exception as error:
                emit_log(f"⚠ Не удалось смешать озвучку сцены {index + 1}: {error}")
        peak = float(np.max(np.abs(mix))) if mix.size else 0.0
        if peak > 0.95:
            mix *= 0.95 / peak
        audio_path = save_wav(project / "mix.wav", mix, sr=sample_rate)
        temp_paths.append(audio_path)

        # 7. Финальный MP4, миниатюра, история и проект.
        stage("Финал", 96, "Собираю готовый файл…")
        output = output_root / f"DozaAi_{ts}.mp4"
        mux_video_audio(temp_video, audio_path, output)
        thumb = first_frame(output, project / "thumb.png")
        if thumb and thumb.exists():
            try:
                shutil.copy2(thumb, output.with_suffix(".png"))
            except OSError:
                pass
        try:
            add_history({
                "name": output.name,
                "path": str(output),
                "ts": time.time(),
                "duration": total_dur,
                "prompt": spec.prompt[:120],
                "thumb": str(thumb) if thumb else "",
            })
        except Exception as error:
            emit_log(f"⚠ Не удалось сохранить историю: {error}")
        try:
            (project / "project.json").write_text(json.dumps({
                "spec": spec.to_dict(),
                "scenes": [scene.to_dict() for scene in scenes],
                "source": source,
                "output": str(output),
                "duration": total_dur,
                "frames": total_frames,
            }, ensure_ascii=False, indent=2), encoding="utf-8")
        except (OSError, TypeError, ValueError) as error:
            emit_log(f"⚠ Не удалось сохранить project.json: {error}")
        stage("Готово", 100, f"Готово за {time.time() - started:.0f} с: {output.name}")
        return str(output)
    finally:
        for path in temp_paths:
            try:
                path.unlink(missing_ok=True)
            except OSError:
                pass
