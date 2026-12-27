import base64
import io

import pytest
from PIL import Image

from dozaai.engines.horde import Horde
from dozaai.engines.pollinations import Pollinations, PollinationsError


class Response:
    def __init__(self, status=200, content=b"", data=None, headers=None):
        self.status_code = status
        self.content = content
        self._data = data
        self.headers = headers or {}
        self.text = content.decode("utf-8", "ignore")

    def json(self):
        if self._data is None:
            raise ValueError("нет JSON")
        return self._data

    def raise_for_status(self):
        if self.status_code >= 400:
            raise RuntimeError(self.status_code)


class Session:
    def __init__(self, post_response=None, get_response=None):
        self.headers = {}
        self.post_response = post_response
        self.get_response = get_response

    def post(self, *args, **kwargs):
        return self.post_response

    def get(self, *args, **kwargs):
        return self.get_response


def png_bytes():
    buffer = io.BytesIO()
    Image.new("RGB", (32, 18), (255, 214, 10)).save(buffer, format="PNG")
    return buffer.getvalue()


def test_pollinations_validates_image():
    client = Pollinations(session=Session(get_response=Response(content=png_bytes())))
    client._throttle = lambda kind: None
    assert client.image("test") == png_bytes()
    client.s.get_response = Response(content=b"<html>limit</html>" * 100)
    with pytest.raises(PollinationsError):
        client.image("test")


def test_pollinations_retry_after():
    response = Response(status=402, content=b"limit", headers={"Retry-After": "17"})
    client = Pollinations(session=Session(get_response=response))
    client._throttle = lambda kind: None
    with pytest.raises(PollinationsError) as caught:
        client.image("test")
    assert caught.value.retry_after == 17


def test_horde_accepts_202_and_data_url():
    encoded = base64.b64encode(png_bytes()).decode("ascii")
    post = Response(status=202, data={"id": "job", "is_possible": True})
    status = Response(status=200, data={
        "done": True,
        "faulted": False,
        "generations": [{"img": "data:image/png;base64," + encoded}],
    })
    client = Horde(session=Session(post_response=post, get_response=status))
    result = client.image("test", timeout=1, poll=0)
    assert result.startswith(b"\xff\xd8")
    with Image.open(io.BytesIO(result)) as image:
        assert image.size == (32, 18)
