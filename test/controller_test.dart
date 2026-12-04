import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/data/item_repository.dart';
import 'package:plan_table/data/item_store.dart';
import 'package:plan_table/models/plan_item.dart';
import 'package:plan_table/state/items_controller.dart';

void main() {
  group('条目控制器', () {
    test('短期转 DDL 后源列表序号重排', () async {
      final MemoryItemStore store = MemoryItemStore();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          itemRepositoryProvider.overrideWithValue(ItemRepository(store)),
        ],
      );
      addTearDown(container.dispose);

      final ItemsController controller =
          container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');

      final List<PlanItem> before =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(before.map((PlanItem e) => e.title).toList(), <String>['a', 'b', 'c']);

      await controller.convertToDdl(
        before.first,
        dueDate: DateTime(2026, 12, 5),
      );

      final List<PlanItem> after =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(after.map((PlanItem e) => e.title).toList(), <String>['b', 'c']);
      expect(after.map((PlanItem e) => e.position).toList(), <int>[0, 1]);

      final List<PlanItem> ddl = container.read(itemsProvider).of(ItemKind.ddl);
      expect(ddl.length, 1);
      expect(ddl.single.title, 'a');
      expect(ddl.single.dueDate, '2026-12-05');
    });

    test('拖拽重排写入连续序号', () async {
      final MemoryItemStore store = MemoryItemStore();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          itemRepositoryProvider.overrideWithValue(ItemRepository(store)),
        ],
      );
      addTearDown(container.dispose);

      final ItemsController controller =
          container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');

      await controller.reorder(ItemKind.shortTerm, 0, 2);

      final List<PlanItem> after =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(after.map((PlanItem e) => e.title).toList(), <String>['b', 'c', 'a']);
      expect(after.map((PlanItem e) => e.position).toList(), <int>[0, 1, 2]);
    });
  });
}
