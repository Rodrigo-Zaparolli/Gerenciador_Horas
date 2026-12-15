"""Mapa central das telas do E-Desk e dos elementos dos quais a automacao depende.

Somente dados: os scripts continuam com seus proprios seletores. Este mapa existe para
  * documentar o que cada tela precisa ter;
  * alimentar a verificacao de saude (edesk_saude.py);
  * ser conferido contra o codigo por test/test_edesk_screen_map.py, que falha se um
    script passar a usar um id que nao esta aqui (ou se um id deste mapa sumir do codigo).

Chave de cada elemento: seletor CSS exatamente como aparece nos scripts.
"""

SCREENS = {
    'grid': {
        'title': 'Minha Grid (Portal/ListaSolicitacao.aspx)',
        'elements': {
            '#cph1_txtSol': 'campo de busca da solicitacao',
            '#cph1_btnLocSol': 'botao Localizar',
            '#ctl00_cph1_hgrSol_ctl00': 'tabela de solicitacoes',
        },
    },
    'solicitacao': {
        'title': 'Solicitacao (abas Trabalhos / Fases)',
        'elements': {
            '#cph1_BtCom': 'botao de comentario (tambem indica sessao autenticada)',
            '#cph1_rpvTrabalhos': 'painel Trabalhos',
            '#cph1_gvwTra': 'tabela de trabalhos',
            '#cph1_rpvFasePro': 'painel Fases do projeto',
            '#ctl00_cph1_rTabSol_ClientState': 'estado das abas (lido para localizar Fases)',
            "span[id*='lblGFasNome']": 'nome da fase',
            "input[id*='txtGFasDtIniAj']": 'inicio ajustado da fase',
            "input[id*='txtGFasDtTerAju']": 'termino ajustado da fase',
        },
    },
    'trabalho': {
        'title': 'Trabalho (Trabalho.aspx, registro de horas)',
        'elements': {
            '#cph1_txtDatTem': 'data do apontamento',
            '#cph1_txtHorIni': 'hora inicial',
            '#cph1_txtHorFin': 'hora final',
            '#cph1_txtRea': 'descricao realizada',
            '#cph1_ddlTipReg': 'tipo de registro',
            '#cph1_BtAtu': 'botao Atualizar/Salvar',
        },
    },
    'comentario': {
        'title': 'Janela de comentario',
        'elements': {
            '#popC_ddlTipCom': 'tipo do comentario',
            '#popC_BtAtu': 'botao Salvar do comentario',
            '#ctl00_popC_rdeCom_contentIframe': 'editor (iframe)',
            '#ctl00_popC_rdeComContentHiddenTextarea': 'editor (texto oculto)',
        },
    },
}

# Telas que a verificacao de saude consegue abrir sozinha, sem uma solicitacao especifica.
SELF_CONTAINED = ('grid',)


def all_selectors():
    return {sel for screen in SCREENS.values() for sel in screen['elements']}
