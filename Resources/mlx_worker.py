"""One offline MLX model, independent decoder caches per meeting track."""
import base64
import contextlib
import json
import sys

import numpy as np
from mlx_audio.stt import load

with contextlib.redirect_stdout(sys.stderr):
    model = load(sys.argv[1])
sessions = {}


def process(request):
    key = request["id"]
    action = request["action"]
    if action == "ready":
        return ""
    if action in ("transcribe", "detect"):
        pcm = np.frombuffer(base64.b64decode(request["data"]), dtype="<i2")
        result = model.generate(
            pcm.astype(np.float32) / 32768,
            language=request.get("language") or None,
            max_tokens=256,
            verbose=False,
        )
        if action == "detect":
            return next((lang for lang in result.language if lang), "")
        return result.text
    if action == "open":
        sessions[key] = model.create_streaming_session(
            language=request["language"], transcription_delay_ms=1120
        )
        return ""
    if action == "discard":
        sessions.pop(key, None)
        return ""
    session = sessions[key]
    if action == "finish":
        session.close()
        parts = []
        while not session.done:
            parts.extend(session.step())
        del sessions[key]
        return "".join(parts)
    pcm = np.frombuffer(base64.b64decode(request["data"]), dtype="<i2")
    session.feed(pcm.astype(np.float32) / 32768)
    return "".join(session.step())


for line in sys.stdin:
    try:
        with contextlib.redirect_stdout(sys.stderr):
            delta = process(json.loads(line))
        response = {"delta": delta}
    except Exception as error:
        response = {"error": str(error)[:250]}
    print(json.dumps(response), flush=True)
