"""One offline MLX model, independent decoder caches per meeting track."""
import base64
import contextlib
import json
import sys

import numpy as np
from mlx_audio.stt import load

cohere = sys.argv[1].rsplit("/", 1)[-1] in ("cohere-transcribe-2.0-6bit", "cohere-transcribe-2.0-nano-8bit")
with contextlib.redirect_stdout(sys.stderr):
    model = load(sys.argv[1])
    if cohere:
        # Warm Metal without letting model diagnostics enter the JSON response stream.
        model.generate(np.zeros(16000, dtype=np.float32), language="en", max_tokens=4, verbose=False)
sessions = {}


def process(request):
    key = request["id"]
    action = request["action"]
    if action == "ready":
        return ""
    if action in ("transcribe", "detect", "aligned"):
        pcm = np.frombuffer(base64.b64decode(request["data"]), dtype="<i2")
        samples = pcm.astype(np.float32) / 32768
        options = dict(language=request.get("language") or ("auto" if cohere else None),
                       max_tokens=256, verbose=False)
        if cohere and action == "aligned":
            try:
                result = model.generate(samples, word_timestamps=True, **options)
                words = [dict(word=w["word"], start=float(w["start"]), end=float(w["end"]))
                         for segment in result.segments for w in segment.get("words", [])]
                return json.dumps({"text": result.text, "words": words}, ensure_ascii=False, allow_nan=False)
            except Exception:
                # Missing alignment must not interrupt captions or force an ASR switch.
                result = model.generate(samples, **options)
                return json.dumps({"text": result.text, "words": []}, ensure_ascii=False)
        result = model.generate(samples, **options)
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
