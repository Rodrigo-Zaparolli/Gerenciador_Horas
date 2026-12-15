"""Inventario estatico dos seletores usados pelos scripts do E-Desk.

Somente leitura do codigo-fonte: nao abre navegador nem acessa o E-Desk.

    python scripts/edesk_selector_inventory.py            # resumo
    python scripts/edesk_selector_inventory.py --json     # tudo, em JSON
    python scripts/edesk_selector_inventory.py --shared   # seletores usados em 2+ arquivos
"""
import argparse
import ast
import json
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOT = ROOT / 'edesk_bot'
METHODS = {'locator', 'get_by_role', 'get_by_text', 'get_by_label', 'get_by_placeholder',
           'wait_for_selector', 'query_selector', 'query_selector_all', 'frame_locator'}


def literal(node):
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return node.value
    return None


def scan(path):
    tree = ast.parse(path.read_text(encoding='utf-8-sig'))
    found = []

    class Visitor(ast.NodeVisitor):
        def __init__(self):
            self.function = '<modulo>'

        def visit_FunctionDef(self, node):
            previous, self.function = self.function, node.name
            self.generic_visit(node)
            self.function = previous
        visit_AsyncFunctionDef = visit_FunctionDef

        def visit_Call(self, node):
            name = node.func.attr if isinstance(node.func, ast.Attribute) else None
            if name in METHODS and node.args:
                text = literal(node.args[0])
                found.append({'file': path.name, 'function': self.function, 'line': node.lineno,
                              'method': name, 'selector': text if text is not None else '<dinamico>'})
            self.generic_visit(node)

    Visitor().visit(tree)
    return found


def collect():
    items = []
    for path in sorted(BOT.glob('*.py')):
        items += scan(path)
    return items


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--json', action='store_true')
    parser.add_argument('--shared', action='store_true')
    args = parser.parse_args()
    items = collect()
    if args.json:
        print(json.dumps(items, ensure_ascii=False, indent=1))
        return
    by_selector = defaultdict(list)
    for item in items:
        by_selector[(item['method'], item['selector'])].append(item)
    if args.shared:
        rows = [(key, hits) for key, hits in by_selector.items()
                if len({hit['file'] for hit in hits}) > 1 and key[1] != '<dinamico>']
        for (method, selector), hits in sorted(rows, key=lambda r: -len(r[1])):
            files = sorted({hit['file'] for hit in hits})
            print(f'{len(hits):3}x  {method}({selector!r})  em {", ".join(files)}')
        print(f'\n{len(rows)} seletores compartilhados entre arquivos')
        return
    per_file = defaultdict(int)
    for item in items:
        per_file[item['file']] += 1
    print('Chamadas de seletor por arquivo:')
    for name, count in sorted(per_file.items(), key=lambda r: -r[1]):
        print(f'  {count:4}  {name}')
    dynamic = sum(1 for item in items if item['selector'] == '<dinamico>')
    print(f'\nTotal: {len(items)} chamadas, {len(by_selector)} seletores distintos, {dynamic} dinamicos')
    ids = sorted({i['selector'] for i in items if i['selector'].startswith('#')})
    print(f'Seletores por id (#...): {len(ids)}')


if __name__ == '__main__':
    main()
