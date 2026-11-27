import unittest
from types import SimpleNamespace
from unittest.mock import patch
from local_edesk.excel_editor import snapshot, validated_changes


class CatalogChecklistTests(unittest.TestCase):
    def test_catalog_layout_22_columns_and_no_other_sheet_reads(self):
        values = {(9, 5): '% Status Tarefas', (9, 6): 'Tarefas',
                  (10, 4): 'Treinamento', (10, 5): 0, (10, 6): 'Preparar',
                  (10, 8): 1 / 24}
        sheet = SimpleNamespace(Name='Checklist-Catalog',
            formulas=[['=SUM(A1:A2)']],
            ListObjects=[SimpleNamespace(Range=SimpleNamespace(Row=9, Column=3,
                Columns=SimpleNamespace(Count=22), Rows=SimpleNamespace(Count=2)))],
            Cells=lambda row, col: SimpleNamespace(Value2=values.get((row,col)), HasFormula=False))
        names = []
        def worksheet(name):
            names.append(name)
            return sheet
        with patch('local_edesk.excel_editor.SheetSnapshot', side_effect=lambda value: value):
            data = snapshot(SimpleNamespace(Worksheets=worksheet), 'catalog-checklist',
                {'entry': 'Entrada', 'checklist': 'Checklist-Catalog'}, include_status=True)
        self.assertEqual(names, ['Checklist-Catalog'])
        self.assertEqual(data['fields'], [])
        self.assertEqual(data['catalogChecklistVersion'], 1)
        self.assertEqual(data['tasks'][0]['cell'], 'E10')
        self.assertEqual(data['tasks'][0]['estimated'], '01:00')
        change = {'sheet':'Checklist-Catalog','cell':'E10','before':0,'value':0.5}
        self.assertEqual(validated_changes(data,[change])[0][1],0.5)
        with self.assertRaises(ValueError):
            validated_changes(data,[{**change,'sheet':'Checklist-Processo'}])

if __name__ == '__main__':
    unittest.main()
