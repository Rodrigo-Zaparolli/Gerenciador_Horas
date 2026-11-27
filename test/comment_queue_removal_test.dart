import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/comment_queue/comment_queue.dart';
import 'package:gerenciador_horas/features/comment_queue/comment_queue_dialog.dart';
import 'support/comment_queue_memory.dart';
import 'comment_queue_test.dart' show sent;

void main() {
  for (final state in [
    'ready',
    'failed',
    'uncertain',
    'percentagePending',
    'sent',
    'sending'
  ]) {
    testWidgets(
        'exclude queued $state only after confirmation, without delivery',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryCommentQueue();
      final comment = queueFixture();
      await store.enqueue(comment);
      store.entries[comment.id]!['state'] = state;
      var deliveries = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: CommentQueueDialog(
                  store: store,
                  sender: (_) async {
                    deliveries++;
                    return sent;
                  }))));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(QueueEntry(comment.id, store.entries[comment.id]!).active, isTrue);
      await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Excluir da fila'));
      await tester.pumpAndSettle();
      final saved = QueueEntry(comment.id, store.entries[comment.id]!);
      expect(saved.active, isFalse);
      expect(saved.state,
          ['ready', 'failed'].contains(state) ? 'cancelled' : state);
      expect(deliveries, 0);
      expect(find.textContaining('Revisar conte'), findsNothing);
      if (!['ready', 'failed'].contains(state)) {
        expect(await store.enqueue(comment), isFalse);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await store.updates.close();
    });
  }
  test(
      'hidden in-flight item can finish and keep its receipt without enabling a second POST',
      () async {
    final store = MemoryCommentQueue();
    final comment = queueFixture();
    await store.enqueue(comment);
    final receipt = Completer<dynamic>();
    final started = Completer<void>();
    final runner = CommentQueueRunner(store, (_) async {
      started.complete();
      return await receipt.future;
    });
    final running = runner.run([comment.id]);
    await started.future;
    await store.remove(comment.id);
    expect((await store.get(comment.id))!.state, 'sending');
    receipt.complete(sent);
    await running;
    expect((await store.get(comment.id))!.state, 'sent');
    expect((await store.get(comment.id))!.active, isFalse);
    expect(store.histories, [comment.id]);
    expect(await store.enqueue(comment), isFalse);
    await store.updates.close();
  });
}
