import 'package:flutter/material.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_work_percentages.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_additional_block.dart';

void main() {
  testWidgets('two percentages share one compact row and keep editor height', (tester) async {
    final primary = TextEditingController(text:'100');
    final model = CommentWorkPercentages([
      for (var i=1;i<=2;i++) TaskModel(subId:'$i', stage:'Work $i', status:'TRAB', startDate:DateTime(2026), estimatedHours:'08:00',hourType:'Hs Cobradas',edeskIdTrabalho:'$i')
    ],primary);
    model.rows.first.work='1'; model.add();model.rows[1].work='2';model.rows[1].controller.text='20';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body:SizedBox(width:740,height:500,child:Column(children:[
      CommentWorkPercentagesEditor(model:model,enabled:true,changed:(){}),
      const Expanded(child:TextField(key:ValueKey('editor'),expands:true,maxLines:null))
    ])))));
    expect(tester.getSize(find.byType(CommentWorkPercentagesEditor)).height,lessThanOrEqualTo(40));
    expect(tester.getSize(find.byKey(const ValueKey('editor'))).height,greaterThan(450));
    expect(model.values.map((v)=>v['percentualRealizado']),[100.0,20.0]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());model.dispose();primary.dispose();
  });

  test('Different targets retain zero and hundred; duplicate targets rejected',
      () {
    expect(
        validateCommentWorkPercentages([
          {'idTrabalho': '1', 'percentualRealizado': 0},
          {'idTrabalho': '2', 'percentualRealizado': 100}
        ]).length,
        2);
    expect(
        () => validateCommentWorkPercentages([
              {'idTrabalho': '1', 'percentualRealizado': 10},
              {'idTrabalho': '1', 'percentualRealizado': 20}
            ]),
        throwsFormatException);
  });
  test('Invalid work and out of range percentage rejected', () {
    for (final value in [
      {'idTrabalho': 'x', 'percentualRealizado': 10},
      {'idTrabalho': '1', 'percentualRealizado': 101}
    ]) {
      expect(
          () => validateCommentWorkPercentages([value]), throwsFormatException);
    }
  });
  testWidgets('Block supports joined and separate modes', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => editCommentAdditionalBlock(context, [], []),
                child: const Text('Open')))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(SegmentedButton<bool>), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
