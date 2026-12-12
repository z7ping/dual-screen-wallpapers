"""Build the standalone offline wallpaper from the source artwork and template."""
import argparse
import base64
from pathlib import Path
ROOT = Path(__file__).resolve().parent

def render():
    html = (ROOT / 'wallpaper.template.html').read_text(encoding='utf-8')
    for token, name in [('__SCENE_BASE64__', 'scene.webp'), ('__ACTORS_BASE64__', 'actors.webp'), ('__WALKERS_BASE64__', 'walkers.webp')]:
        if html.count(token) != 1:
            raise ValueError(f'Expected exactly one {token}')
        html = html.replace(token, base64.b64encode((ROOT / name).read_bytes()).decode('ascii'))
    return html.encode('utf-8')

if __name__ == '__main__':
    p = argparse.ArgumentParser(); p.add_argument('--check', action='store_true'); args = p.parse_args()
    result = render(); target = ROOT / 'agenttown-v2.html'
    if args.check:
        # Existing Windows checkouts may still use CRLF until the next checkout.
        if not target.exists() or target.read_bytes().replace(b'\r\n', b'\n') != result:
            raise SystemExit('Standalone HTML is out of date; run build-wallpaper.py')
        print('Standalone HTML matches source assets.')
    else:
        target.write_bytes(result)
