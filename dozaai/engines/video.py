"""FFmpeg-обёртка DozaAi: кодирование кадров в MP4, склейка со звуком, служебные функции."""
from __future__ import annotations

import io
import shutil
import subprocess
import sys
import wave
from pathlib import Path
from typing import List, Optional

import numpy as np

from ..util import ffmpeg_exe


class FFmpegError(Exception):
    pass


def _popen_kwargs() -> dict:
    if sys.platform == "win32":
        return {"creationflags": getattr(subprocess, "CREATE_NO_WINDOW", 0)}
    return {}


def _run(cmd: List[str], input_bytes: Optional[bytes] = None, timeout: Optional[float] = None):
    try:
        proc = subprocess.run(
            cmd,
            input=input_bytes,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=timeout,
            **_popen_kwargs(),
        )
    except subprocess.TimeoutExpired as e:
        raise FFmpegError(f"FFmpeg превысил время ожидания ({timeout} с)") from e
    except OSError as e:
        raise FFmpegError(f"Не удалось запустить FFmpeg: {e}") from e
    return proc.returncode, proc.stdout, proc.stderr


class VideoEncoder:
    """Потоковый кодировщик: сырые RGB-кадры -> временный MP4 (без звука)."""

    def __init__(self, path: Path, w: int, h: int, fps: int, crf: int = 20, preset: str = "medium") -> None:
        self.path = Path(path)
        self.path.parent.mkdir(parents=True, exist_ok=True)
        if w < 2 or h < 2 or w % 2 or h % 2:
            raise ValueError("Ширина и высота видео должны быть чётными (например, 1280×720)")
        if fps <= 0:
            raise ValueError("Частота кадров должна быть больше нуля")
        self._closed = False
        self.w, self.h = int(w), int(h)
        cmd = [
            ffmpeg_exe(), "-y", "-loglevel", "error",
            "-f", "rawvideo", "-pix_fmt", "rgb24", "-s:v", f"{w}x{h}", "-r", str(fps),
            "-i", "-",
            "-an", "-c:v", "libx264", "-pix_fmt", "yuv420p",
            "-crf", str(crf), "-preset", preset, "-movflags", "+faststart",
            str(self.path),
        ]
        try:
            self.proc = subprocess.Popen(
                cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, **_popen_kwargs()
            )
        except OSError as e:
            raise FFmpegError(f"Не удалось запустить FFmpeg: {e}") from e

    def write(self, frame: np.ndarray) -> None:
        if self._closed:
            raise FFmpegError("Попытка записи в закрытый видеокодировщик")
        if frame.ndim != 3 or frame.shape[2] != 3:
            raise ValueError(f"Ожидался кадр RGB (высота, ширина, 3), получен {frame.shape}")
        if frame.shape[:2] != (self.h, self.w):
            raise ValueError(f"Размер кадра {frame.shape[:2]} не совпадает с видео {(self.h, self.w)}")
        if frame.shape[0] == 0:
            return
        try:
            self.proc.stdin.write(np.ascontiguousarray(frame, dtype=np.uint8).tobytes())
        except (BrokenPipeError, OSError):
            err = b""
            try:
                self.proc.stdin.close()
            except Exception:
                pass
            self.proc.wait(timeout=10)
            err = self.proc.stderr.read() if self.proc.stderr else b""
            raise FFmpegError("FFmpeg прервал кодирование: " + err.decode("utf-8", "ignore")[-500:])

    def close(self) -> Path:
        if self._closed:
            return self.path
        self._closed = True
        try:
            self.proc.stdin.close()
        except Exception:
            pass
        code = self.proc.wait(timeout=300)
        err = b""
        try:
            err = self.proc.stderr.read() or b""
        except Exception:
            pass
        if code != 0:
            raise FFmpegError("FFmpeg завершился с ошибкой: " + err.decode("utf-8", "ignore")[-800:])
        return self.path


def mux_video_audio(video_path: Path, audio_path: Optional[Path], out_path: Path, timeout: float = 600) -> Path:
    """Финальный MP4: видео + (опционально) аудио, без перекодирования видео."""
    out_path = Path(out_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if audio_path is None or not Path(audio_path).exists():
        video_path = Path(video_path)
        if video_path.resolve() != out_path.resolve():
            shutil.copy2(video_path, out_path)
        return out_path
    cmd = [
        ffmpeg_exe(), "-y", "-loglevel", "error",
        "-i", str(video_path),
        "-i", str(audio_path),
        "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
        "-movflags", "+faststart", "-shortest",
        str(out_path),
    ]
    code, _, err = _run(cmd, timeout=timeout)
    if code != 0:
        raise FFmpegError("Ошибка склейки звука: " + err.decode("utf-8", "ignore")[-800:])
    return out_path


def _atempo_chain(tempo: float) -> str:
    """Цепочка atempo: старые FFmpeg принимают только диапазон 0.5…2.0."""
    tempo = max(0.05, min(100.0, float(tempo)))
    filters: List[str] = []
    while tempo > 2.0:
        filters.append("atempo=2.0")
        tempo /= 2.0
    while tempo < 0.5:
        filters.append("atempo=0.5")
        tempo /= 0.5
    filters.append(f"atempo={tempo:.6f}")
    return ",".join(filters)


def audio_to_numpy(path: Path, sr: int = 44100, tempo: float = 1.0) -> np.ndarray:
    """Декодировать mp3/wav в моно float32; tempo > 1 ускоряет без смены тона."""
    cmd = [ffmpeg_exe(), "-loglevel", "error", "-i", str(Path(path))]
    if abs(float(tempo) - 1.0) > 1e-4:
        cmd += ["-af", _atempo_chain(tempo)]
    cmd += [
        "-f", "wav", "-c:a", "pcm_s16le", "-ac", "1", "-ar", str(int(sr)), "-",
    ]
    code, out, err = _run(cmd, timeout=180)
    if code != 0 or not out:
        raise FFmpegError("Не удалось декодировать аудио: " + err.decode("utf-8", "ignore")[-500:])
    try:
        with wave.open(io.BytesIO(out), "rb") as wf:
            if wf.getsampwidth() != 2:
                raise FFmpegError("Неожиданный формат WAV от FFmpeg")
            frames = wf.readframes(wf.getnframes())
            ch = wf.getnchannels()
        data = np.frombuffer(frames, dtype=np.int16).astype(np.float32) / 32768.0
        if ch > 1:
            data = data.reshape(-1, ch).mean(axis=1)
        return np.ascontiguousarray(data, dtype=np.float32)
    except (wave.Error, EOFError) as e:
        raise FFmpegError(f"Повреждённый WAV в ответе FFmpeg: {e}") from e


def save_wav(path: Path, data: np.ndarray, sr: int = 44100) -> Path:
    """Сохранить float32-массив [-1..1] как моно 16-битный WAV."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.asarray(data, dtype=np.float32).reshape(-1), -1.0, 1.0)
    pcm = (pcm * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    return path


def first_frame(video_path: Path, out_png: Path) -> Optional[Path]:
    out_png = Path(out_png)
    out_png.parent.mkdir(parents=True, exist_ok=True)
    cmd = [ffmpeg_exe(), "-y", "-loglevel", "error", "-ss", "0", "-i", str(video_path), "-frames:v", "1", str(out_png)]
    try:
        code, _, _ = _run(cmd, timeout=60)
    except Exception:
        return None
    if code == 0 and Path(out_png).exists():
        return Path(out_png)
    return None
