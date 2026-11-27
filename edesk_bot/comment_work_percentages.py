"""Validated work targets and individual receipts for one saved comment."""
try:
    from .comment_percentage import parse_percentage
except ImportError:
    from comment_percentage import parse_percentage


def parse_work_percentages(data):
    raw = data.get('percentuaisTrabalhos')
    if raw is None:
        value = parse_percentage(data.get('percentualRealizado'))
        return [] if value is None else [{'idTrabalho': str(data.get('idTrabalho', '')),
            'trabalhoNome': '', 'percentualRealizado': value}]
    if not isinstance(raw, list) or len(raw) > 100:
        raise ValueError('Informe até 100 trabalhos por comentário.')
    if raw and data.get('percentualRealizado') is not None:
        raise ValueError('Não misture percentual único com a lista de trabalhos.')
    result, seen = [], set()
    for item in raw:
        if not isinstance(item, dict):
            raise ValueError('Percentual de trabalho inválido.')
        work = item.get('idTrabalho')
        value = parse_percentage(item.get('percentualRealizado'))
        if not isinstance(work, str) or not work.isascii() or not work.isdigit() or work in seen or value is None:
            raise ValueError('Selecione trabalhos diferentes com percentuais válidos.')
        seen.add(work)
        result.append({'idTrabalho': work, 'trabalhoNome': str(item.get('trabalhoNome', ''))[:200],
                       'percentualRealizado': value})
    return result


def update_work_percentages(targets, update, receipts):
    """Stop on uncertainty; retain confirmed, failed and unattempted targets."""
    receipts[:] = [{**t, 'percentualRealizado': str(t['percentualRealizado']),
                   'confirmed': False, 'attempted': False} for t in targets]
    for target, receipt in zip(targets, receipts):
        receipt['attempted'] = True
        try:
            update(target['idTrabalho'], target['percentualRealizado'])
        except Exception:
            receipt['message'] = 'Percentual não confirmado. Confira este trabalho antes de repetir.'
            raise
        receipt['confirmed'] = True
