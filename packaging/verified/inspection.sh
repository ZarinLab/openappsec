#!/usr/bin/env bash
# Execute the pinned offline integration suite against the exact local candidate.
set -euo pipefail
cd "${RUNNER_TEMP:?}"
curl -fsSL --proto '=https' --retry 3 https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz -o helm.tgz
echo '6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656  helm.tgz' | sha256sum -c -
tar xzf helm.tgz linux-amd64/helm
export PATH="$RUNNER_TEMP/linux-amd64:$PATH"
curl -fsSL --proto "=https" --retry 3 https://files.pythonhosted.org/packages/05/8e/961c0007c59b8dd7729d542c61a4d537767a59645b82a0b521206e1e25c2/pyyaml-6.0.3.tar.gz -o yaml.tgz
echo "d76623373421df22fb4cf8817020cbb7ef15c725b9d5e45f17e189bfc384190f  yaml.tgz" | sha256sum -c -
tar xzf yaml.tgz pyyaml-6.0.3/lib
export PYTHONPATH="$RUNNER_TEMP/pyyaml-6.0.3/lib"
python3 -c 'import yaml'
cd "$GITHUB_WORKSPACE/fixture"
test "$(git rev-parse HEAD)" = ef1c890a51b44faefd71c06ca0defa1ba0dff490
docker pull --platform linux/amd64 ghcr.io/zarinlab/waf-hop-nginx@sha256:1915258bb401bd2254fd126d30575a835fa1b007388a54bc7aaefc621c3a6666
# Substitute only in this isolated test checkout. This image is offline only.
python3 - <<'PY'
from pathlib import Path
p = Path("tests/cold_start.py")
s = p.read_text()
start = s.index('    hybrid = render(')
end = s.index('    data = docs["ConfigMap"]', start)
assert s.count("    nginx, agent = pod[\"containers\"]") == 1
s = s[:start] + s[end:]
s = s.replace('    nginx, agent = pod["containers"]', '    nginx, agent = pod["containers"]\n    agent["image"] = "agent:check"')
p.write_text(s)
PY
python3 -B tests/cold_start.py
docker run --network none --rm --pull=never --entrypoint cat agent:check /opt/seed/offline/waap/waap.data > "$RUNNER_TEMP/waap.data"
python3 -B tests/cold_start.py --mode local --model "$RUNNER_TEMP/waap.data"
