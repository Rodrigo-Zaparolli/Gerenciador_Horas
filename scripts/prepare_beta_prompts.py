"""Render fixed Dora prompts once; no project data or sending outcomes."""
import base64
import hashlib
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from local_edesk import beta_voice

PROMPTS = [
    'Escolha o projeto na tela. Vou abrir o cadastro para o ADV.',
    'Bom dia, Rodrigo! Como posso ajudar?',
    'Boa tarde, Rodrigo! Como posso ajudar?',
    'Boa noite, Rodrigo! Como posso ajudar?',
    'Qualquer coisa, é só me chamar.',
    'Vamos conferir suas horas de hoje?',
    'Confira na tela. Quando estiver tudo certo, diga: pode enviar.',
    'Não encontrei sobreposição. Quer que eu leia ou prefere conferir na tela?',
    'Quer que eu leia ou prefere conferir na tela?',
    'Se estiver tudo certo, diga: pode enviar.',
]

def main():
    output = ROOT / 'web' / 'beta-voice'
    output.mkdir(exist_ok=True)
    manifest = {}
    for text in PROMPTS:
        filename = hashlib.sha256(('Dora:.98:' + text).encode()).hexdigest()[:20] + '.wav'
        target = output / filename
        start = time.perf_counter()
        if not target.exists():
            response = beta_voice.execute({'action': 'speech', 'text': text, 'speed': .98})
            wav = base64.b64decode(response['audio'])
            assert wav[:4] == b'RIFF'
            target.write_bytes(wav)
        manifest[text] = filename
        print('FIXED_PROMPT_READY', filename, round(time.perf_counter() - start, 2), flush=True)
    (output / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding='utf-8')

if __name__ == '__main__':
    main()
