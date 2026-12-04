import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/app.dart';
import 'package:plan_table/data/item_repository.dart';
import 'package:plan_table/data/item_store.dart';
import 'package:plan_table/state/items_controller.dart';

void main() {
  testWidgets('三页导航正常渲染', (WidgetTester tester) async {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        itemRepositoryProvider
            .overrideWithValue(ItemRepository(MemoryItemStore())),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlanTableApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('短期事项'), findsWidgets);
    expect(find.text('DDL'), findsWidgets);
    expect(find.text('长期计划'), findsWidgets);
    expect(find.text('还没有短期事项'), findsOneWidget);
  });
}
