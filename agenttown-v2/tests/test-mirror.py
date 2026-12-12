"""Exercise the installed Windows PowerShell entry point in isolated directories."""
import json
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def mirror(slots):
    with tempfile.TemporaryDirectory() as tmp:
        dst = Path(tmp)
        src = dst / 'source'
        src.mkdir()
        (dst / 'agenttown-v2.html').touch()
        (dst / 'agenttown-config.json').write_text(
            json.dumps(dict(version=1, slots=slots)), encoding='utf-8')
        subprocess.run(['powershell.exe', '-NoProfile', '-NonInteractive', '-File',
                        str(ROOT / 'mirror-state.ps1'), '-SourceDirectory', str(src),
                        '-StateDirectory', str(dst)], check=True)
        snapshot = json.loads((dst / 'mirror-observations.json').read_bytes())
        probes = dst / 'probe-agents.json'
        return set(snapshot['files']), json.loads(probes.read_bytes())['sources'] if probes.exists() else {}


defaults = {'agents.json', 'codex.json', 'claude.json', 'hermes.json', 'workbuddy.json'}
probe = dict(slot='upper-3', source='probe', processName='powershell')
files, sources = mirror([probe, dict(slot='upper-1', id='custom'),
                         dict(slot='upper-4', id='polled'), dict(slot='lower-3', enabled=False)])
assert files == {'agents.json', 'custom.json', 'claude.json'}, files
assert sources['hermes']['state'] == 'ready', sources
# Invalid overrides must be discarded together, including earlier probe requests.
assert mirror([probe, dict(slot='lower-1', id='codex')]) == (defaults, {})
assert mirror([]) == (defaults, {})
print('PASS: inherited probe ID, inherited hook/poll sources, disabled slot, duplicate ID fallback, defaults')
