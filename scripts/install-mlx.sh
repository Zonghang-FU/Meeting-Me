#!/bin/bash
set -euo pipefail
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
base="$HOME/Meeting Me"
env="$base/Runtime/mlx"
model="$base/Models/MLX-Nemotron-3.5-8bit"
rev=7279359e4481b5e9e185a318bd618e429c6d86cd
mkdir -p "$model" "$base/Runtime"
command -v uv >/dev/null || { echo '请先安装 uv，再安装 MLX 运行环境。' >&2; exit 1; }
[[ -x "$env/bin/python" ]] || uv venv --python 3.12 "$env"
uv pip install --python "$env/bin/python" 'mlx-audio==0.6.9'
if [[ "${1:-}" == Qwen3-ASR-* ]]; then
  helper="$(dirname "$0")/download_qwen.py"
  [[ -f "$helper" ]] || helper="$(dirname "$0")/../Resources/download_qwen.py"
  exec "$env/bin/python" "$helper" "$1"
fi
while read -r expected file; do
  if [[ -s "$model/$file" ]] && [[ "$(shasum -a 256 "$model/$file" | cut -d' ' -f1)" == "$expected" ]]; then
    continue
  fi
  curl --retry 3 -fsSL "https://huggingface.co/mlx-community/nemotron-3.5-asr-streaming-0.6b-8bit/resolve/$rev/$file" -o "$model/$file.part"
  [[ "$(shasum -a 256 "$model/$file.part" | cut -d' ' -f1)" == "$expected" ]] || { echo "校验失败 $file" >&2; exit 1; }
  mv "$model/$file.part" "$model/$file"
done <<'FILES'
f30c7bc469fc01fd5483172b4d7c75075030ddb60f347589c44e216b0a5ea9b6 config.json
ce3895e40806f02a26c3a225161b96ef682d6c0054bae32a245dec4258d7d291 tokenizer.model
d74b60edd1cad792cfce25dcb7e1048d78d717cf4f29acaae2854262d5189f4f vocab.txt
a64a4da048e7d28dde4cd4ff61ce59308a63314bb5563e73e06c24aae50ea941 model.safetensors
FILES
