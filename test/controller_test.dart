import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/data/item_repository.dart';
import 'package:plan_table/data/item_store.dart';
import 'package:plan_table/models/plan_item.dart';
import 'package:plan_table/state/items_controller.dart';

ProviderContainer makeContainer() {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      itemRepositoryProvider.overrideWithValue(ItemRepository(MemoryItemStore())),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

List<String> titlesOf(ProviderContainer container, ItemKind kind) =>
    container
        .read(itemsProvider)
        .of(kind)
        .map((PlanItem item) => item.title)
        .toList();

void main() {
  group('条目控制器', () {
    test('新增落在第 1 位，序号连续', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);

      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');

      final List<PlanItem> list =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(list.map((PlanItem e) => e.title).toList(), <String>['c', 'b', 'a']);
      expect(list.map((PlanItem e) => e.position).toList(), <int>[0, 1, 2]);
    });

    test('新增不影响其它页的序号', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);

      await controller.add(kind: ItemKind.longTerm, title: 'x');
      await controller.add(kind: ItemKind.longTerm, title: 'y');
      await controller.add(kind: ItemKind.shortTerm, title: 'a');

      expect(titlesOf(container, ItemKind.longTerm), <String>['y', 'x']);
      expect(titlesOf(container, ItemKind.shortTerm), <String>['a']);
    });

    test('短期转 DDL 后源列表序号重排', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');

      final List<PlanItem> before =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(before.map((PlanItem e) => e.title).toList(), <String>['c', 'b', 'a']);

      await controller.convertToDdl(
        before.first,
        dueDate: DateTime(2026, 12, 5),
      );

      final List<PlanItem> after =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(after.map((PlanItem e) => e.title).toList(), <String>['b', 'a']);
      expect(after.map((PlanItem e) => e.position).toList(), <int>[0, 1]);

      final List<PlanItem> ddl = container.read(itemsProvider).of(ItemKind.ddl);
      expect(ddl.length, 1);
      expect(ddl.single.title, 'c');
      expect(ddl.single.dueDate, '2026-12-05');
    });

    test('拖拽重排写入连续序号', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');

      // 置顶后是 c, b, a；把第 1 条拖到最后。
      await controller.reorder(ItemKind.shortTerm, 0, 2);

      final List<PlanItem> after =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(after.map((PlanItem e) => e.title).toList(), <String>['b', 'a', 'c']);
      expect(after.map((PlanItem e) => e.position).toList(), <int>[0, 1, 2]);
    });

    test('拖到自己身上不算改动', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');

      await controller.reorder(ItemKind.shortTerm, 1, 1);
      // 没有多出一步：撤回撤掉的是"新增 b"。
      await controller.undo();
      expect(titlesOf(container, ItemKind.shortTerm), <String>['a']);
    });

    test('保存时内容没变就不落库、不进撤回栈', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      final PlanItem item =
          container.read(itemsProvider).of(ItemKind.shortTerm).single;

      await controller.update(item);
      // 没有多出一步：撤回撤掉的是"新增"。
      await controller.undo();
      expect(container.read(itemsProvider).items, isEmpty);
    });
  });
}
