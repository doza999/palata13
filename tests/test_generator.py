import json

import numpy as np
import pytest

from dozaai.config import load_history
from dozaai.engines.generator import GenerationCancelled, _frame_counts, generate_video
from dozaai.engines.tts import TTSEngine
from dozaai.engines.video import save_wav
from dozaai.model import Scene, VideoSpec


def make_spec(tmp_path, voice="none"):
    scenes = [
        Scene(index=0, title="Первая", visual_ru="Город", visual_en="city", narration="Текст первой сцены.",
              duration=0.6, seed=1, element="city"),
        Scene(index=1, title="Вторая", visual_ru="Ночь", visual_en="night", narration="Текст второй сцены.",
              duration=0.6, seed=2, element="moon"),
    ]
    return VideoSpec(
        prompt="тест", style="cyberpunk", width=192, height=108, fps=12,
        duration=1.2, per_scene=0.6, seed=4, use_ai_scenario=False,
        lock_scenes=True, scenes=scenes, voice_id=voice, music_style="none",
        output_dir=str(tmp_path), project_name="test", watermark=True,
    )


def test_real_mp4_project_and_history(tmp_path):
    output = generate_video(make_spec(tmp_path))
    assert output.endswith(".mp4")
    from pathlib import Path
    path = Path(output)
    assert path.stat().st_size > 1000
    assert path.with_suffix(".png").exists()
    projects = list(tmp_path.glob("test_*/project.json"))
    assert len(projects) == 1
    metadata = json.loads(projects[0].read_text(encoding="utf-8"))
    assert metadata["duration"] == pytest.approx(14 / 12)
    assert metadata["frames"] == 14
    assert metadata["source"] == "ручной"
    assert len(load_history()) == 1


def test_long_narration_is_fitted_without_broadcast_error(tmp_path, monkeypatch):
    def fake_synth(self, text, out_path, voice_id, rate=1.0):
        sr = 44100
        time = np.arange(sr * 2, dtype=np.float32) / sr
        save_wav(out_path, 0.15 * np.sin(2 * np.pi * 330 * time), sr)
        return out_path

    monkeypatch.setattr(TTSEngine, "synth", fake_synth)
    output = generate_video(make_spec(tmp_path, voice="test-voice"))
    from pathlib import Path
    assert Path(output).stat().st_size > 1000


def test_cancel_before_render(tmp_path):
    with pytest.raises(GenerationCancelled):
        generate_video(make_spec(tmp_path), cancel_check=lambda: True)
    assert not list(tmp_path.glob("DozaAi_*.mp4"))


def test_frame_rounding_does_not_accumulate_on_long_videos():
    scenes = [Scene(duration=10.0, index=i) for i in range(60)]
    scenes[0].duration = 9.99
    scenes[-1].duration = 10.01
    counts = _frame_counts(scenes, 24)
    assert sum(counts) == round(sum(scene.duration for scene in scenes) * 24)
    assert min(counts) >= 3
