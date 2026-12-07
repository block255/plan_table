import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/data/item_repository.dart';
import 'package:plan_table/data/item_store.dart';
import 'package:plan_table/models/plan_item.dart';
import 'package:plan_table/state/items_controller.dart';
import 'package:plan_table/theme/theme.dart';
import 'package:plan_table/widgets/item_editor_sheet.dart';

PlanItem sampleItem() => PlanItem(
      id: 'x',
      kind: ItemKind.shortTerm,
      title: '英语作业',
      description: '',
      createdAt: DateTime(2026, 12, 7),
    );

Future<void> openEditor(WidgetTester tester) async {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      itemRepositoryProvider.overrideWithValue(ItemRepository(MemoryItemStore())),
    ],
  );
  addTearDown(container.dispose);

  final PlanItem item = sampleItem();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => showItemEditor(
                context,
                item: item,
                kind: ItemKind.shortTerm,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('编辑弹层的滚动', () {
    testWidgets('描述框不封顶行数，长描述把弹层撑高后由弹层滚动', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await openEditor(tester);

      // 描述框：不限行数（内容多高就多高），不再内部滚动。
      final TextField description =
          tester.widget<TextField>(find.byType(TextField).at(1));
      expect(description.maxLines, isNull);

      // 只有弹层自己那一条滚动条，框内不再叠一条。
      expect(find.byType(Scrollbar), findsOneWidget);

      // 灌一段长描述后，弹层内容溢出、可以滚。
      await tester.enterText(
        find.byType(TextField).at(1),
        List<String>.generate(30, (int i) => '第 ${i + 1} 行：先把作业要求列清楚').join('\n'),
      );
      await tester.pumpAndSettle();

      final SingleChildScrollView sheet =
          tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
      expect(sheet.controller!.position.maxScrollExtent, greaterThan(0));
    });

    testWidgets('短描述时弹层不需要滚动', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await openEditor(tester);

      final SingleChildScrollView sheet =
          tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
      expect(sheet.controller!.position.maxScrollExtent, 0);
    });
  });
}
