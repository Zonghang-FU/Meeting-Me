"""Fetch pinned MLX weights and verify each file before making it visible."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys


def valid(path, spec):
    if not path.is_file() or path.stat().st_size != spec["bytes"]:
        return False
    expected = spec["hash"]
    if len(expected) == 64:
        digest = hashlib.sha256()
    else:
        digest = hashlib.sha1(f"blob {spec['bytes']}\0".encode())
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest() == expected


def install(name):
    manifest = json.loads(Path(__file__).with_name("qwen-models.json").read_text())[name]
    folder = Path.home() / "Meeting Me" / "Models" / name
    folder.mkdir(parents=True, exist_ok=True)
    base = f"https://huggingface.co/mlx-community/{name}/resolve/{manifest['revision']}"
    # Publish the weights last, after the tokenizer and configuration.
    for filename in sorted(manifest["files"], key=lambda key: key == "model.safetensors"):
        spec = manifest["files"][filename]
        target = folder / filename
        if name.startswith("cohere-transcribe-2.0-"):
            target.parent.mkdir(parents=True, exist_ok=True)
        if valid(target, spec):
            continue
        print(f"[STAGE] file:{filename}", flush=True)
        partial = folder / (filename + ".part")
        subprocess.run(["/usr/bin/curl", "--retry", "3", "--connect-timeout", "20",
                        "--speed-limit", "100", "--speed-time", "60", "-fsSL",
                        f"{base}/{filename}", "-o", str(partial)], check=True)
        if not valid(partial, spec):
            raise ValueError(f"校验失败 {filename}")
        partial.replace(target)


if __name__ == "__main__":
    install(sys.argv[1])
