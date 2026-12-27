import pytest

from dozaai.engines.scenario import build_scenes, local_scenes


@pytest.mark.parametrize("duration,per_scene", [(16, 4), (30, 12), (90, 7), (600, 4), (600, 12)])
def test_local_scene_duration_is_exact(duration, per_scene):
    scenes = local_scenes("ночной неоновый город", "cyberpunk", duration, per_scene, 7)
    assert 4 <= len(scenes) <= 60
    assert sum(scene.duration for scene in scenes) == pytest.approx(duration, abs=0.011)
    assert [scene.index for scene in scenes] == list(range(len(scenes)))
    assert all(scene.duration > 0 for scene in scenes)
    assert "ночной неоновый город" in scenes[0].visual_en


def test_local_fallback_needs_no_network():
    scenes, source = build_scenes("лес и горы", "nature", 20, 5, 3, True, client=None)
    assert source == "local"
    assert sum(scene.duration for scene in scenes) == pytest.approx(20, abs=0.011)
