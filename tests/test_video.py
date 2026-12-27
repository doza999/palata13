import numpy as np
import pytest

from dozaai.engines.video import FFmpegError, VideoEncoder, _atempo_chain, audio_to_numpy, mux_video_audio, save_wav


def test_audio_roundtrip_and_tempo(tmp_path):
    sr = 44100
    time = np.arange(sr * 2, dtype=np.float32) / sr
    source = tmp_path / "tone.wav"
    save_wav(source, 0.2 * np.sin(2 * np.pi * 440 * time), sr)
    original = audio_to_numpy(source, sr)
    faster = audio_to_numpy(source, sr, tempo=2.0)
    assert len(original) == sr * 2
    assert 0.8 * sr < len(faster) < 1.2 * sr
    assert np.isfinite(faster).all()
    assert _atempo_chain(8) == "atempo=2.0,atempo=2.0,atempo=2.000000"


def test_video_encoder_validates_and_muxes(tmp_path):
    with pytest.raises(ValueError):
        VideoEncoder(tmp_path / "bad.mp4", 101, 90, 12)
    silent = tmp_path / "silent.mp4"
    encoder = VideoEncoder(silent, 64, 48, 12, preset="ultrafast")
    for index in range(12):
        frame = np.full((48, 64, 3), index * 10, dtype=np.uint8)
        encoder.write(frame)
    encoder.close()
    with pytest.raises(FFmpegError):
        encoder.write(np.zeros((48, 64, 3), dtype=np.uint8))

    audio = save_wav(tmp_path / "audio.wav", np.zeros(44100, dtype=np.float32))
    output = mux_video_audio(silent, audio, tmp_path / "final.mp4")
    assert output.exists() and output.stat().st_size > 1000
