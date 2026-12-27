import numpy as np
import pytest

from dozaai.engines.local_art import FrameRenderer, _smooth_noise, make_base_art
from dozaai.engines.music import STYLES, render_music
from dozaai.engines.palettes import STYLE_ORDER


def test_noise_keeps_requested_length():
    for size in (1, 2, 3, 26, 27, 100):
        assert _smooth_noise(np.random.default_rng(4), size).shape == (size,)


@pytest.mark.parametrize("style", STYLE_ORDER)
def test_every_style_renders_rgb_frames(style):
    image = make_base_art(style, "город и дождь", 11, w=320, h=180)
    assert image.mode == "RGB"
    assert image.size == (320, 180)
    renderer = FrameRenderer(image, 160, 90, seed=11)
    frame = renderer.frame(0.5)
    assert frame.mode == "RGB"
    assert frame.size == (160, 90)
    assert np.asarray(frame).shape == (90, 160, 3)


@pytest.mark.parametrize("style", list(STYLES))
def test_music_is_finite_and_supports_sample_rate(style):
    audio = render_music(style, 0.25, seed=5, sr=22050)
    assert audio.shape == (int(22050 * 0.25),)
    assert audio.dtype == np.float32
    assert np.isfinite(audio).all()
    assert float(np.max(np.abs(audio))) <= 1.0


def test_music_seed_changes_noise():
    first = render_music("dance", 0.3, seed=1)
    second = render_music("dance", 0.3, seed=2)
    assert not np.array_equal(first, second)
