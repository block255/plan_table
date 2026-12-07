import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/data/item_repository.dart';
import 'package:plan_table/data/item_store.dart';
import 'package:plan_table/models/plan_item.dart';
import 'package:plan_table/state/items_controller.dart';

PlanItem ddl(
  String id,
  String dueDate, {
  bool done = false,
  bool sunk = false,
}) {
  return PlanItem(
    id: id,
    kind: ItemKind.ddl,
    title: id,
    createdAt: DateTime(2026, 1, 1),
    completedAt: done ? DateTime(2026, 1, 2) : null,
    dueDate: dueDate,
    sunk: sunk,
  );
}

ProviderContainer makeContainer() {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      itemRepositoryProvider.overrideWithValue(ItemRepository(MemoryItemStore())),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('DDL 沉底排序', () {
    test('沉底的一整片排在最后，区内仍按日期', () {
      final List<PlanItem> items = <PlanItem>[
        ddl('sunk-late', '2026-12-20', done: true, sunk: true),
        ddl('normal-late', '2026-12-18'),
        ddl('sunk-early', '2026-12-02', done: true, sunk: true),
        ddl('normal-early', '2026-12-04'),
      ];
      final List<String> order =
          sortedByKind(ItemKind.ddl, items).map((PlanItem e) => e.id).toList();
      expect(
        order,
        <String>['normal-early', 'normal-late', 'sunk-early', 'sunk-late'],
      );
    });

    test('已完成但没打标记的仍按日期留在原位', () {
      final List<PlanItem> items = <PlanItem>[
        ddl('done', '2026-12-02', done: true),
        ddl('todo', '2026-12-09'),
      ];
      expect(
        sortedByKind(ItemKind.ddl, items).map((PlanItem e) => e.id).toList(),
        <String>['done', 'todo'],
      );
    });

    test('旧数据没有 sunk 字段时按 false 读', () {
      final PlanItem item = PlanItem.fromMap(<String, Object?>{
        'id': 'legacy',
        'kind': 'ddl',
        'title': '旧条目',
        'createdAt': DateTime(2026, 1, 1).toIso8601String(),
        'dueDate': '2026-12-01',
      });
      expect(item.sunk, isFalse);
    });
  });

  group('已完成沉底操作', () {
    test('DDL：只给已完成且未沉底的打标记', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(
        kind: ItemKind.ddl,
        title: 'a',
        dueDate: DateTime(2026, 12, 1),
      );
      await controller.add(
        kind: ItemKind.ddl,
        title: 'b',
        dueDate: DateTime(2026, 12, 2),
      );

      List<PlanItem> ddlItems = container.read(itemsProvider).of(ItemKind.ddl);
      await controller.toggleDone(ddlItems.first);

      expect(await controller.sinkCompleted(ItemKind.ddl), isTrue);
      ddlItems = container.read(itemsProvider).of(ItemKind.ddl);
      expect(ddlItems.map((PlanItem e) => e.title).toList(), <String>['b', 'a']);
      expect(ddlItems.last.sunk, isTrue);
      expect(ddlItems.first.sunk, isFalse);

      // 再来一次没有可沉的，不算一次操作。
      expect(await controller.sinkCompleted(ItemKind.ddl), isFalse);
    });

    test('短 / 长：已完成的挪到末尾并重排序号', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');

      final List<PlanItem> list =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(list.map((PlanItem e) => e.title).toList(), <String>['c', 'b', 'a']);

      await controller.toggleDone(list[1]); // b 完成

      expect(await controller.sinkCompleted(ItemKind.shortTerm), isTrue);
      final List<PlanItem> after =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(after.map((PlanItem e) => e.title).toList(), <String>['c', 'a', 'b']);
      expect(after.map((PlanItem e) => e.position).toList(), <int>[0, 1, 2]);
    });

    test('短 / 长：已完成本来就在最后时不算改动', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.longTerm, title: 'a');
      await controller.add(kind: ItemKind.longTerm, title: 'b');

      final List<PlanItem> list =
          container.read(itemsProvider).of(ItemKind.longTerm);
      await controller.toggleDone(list.last); // b 已完成且在末尾

      expect(await controller.sinkCompleted(ItemKind.longTerm), isFalse);
    });

    test('取消完成时清掉沉底标记', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(
        kind: ItemKind.ddl,
        title: 'a',
        dueDate: DateTime(2026, 12, 1),
      );
      final PlanItem item =
          container.read(itemsProvider).of(ItemKind.ddl).single;
      await controller.toggleDone(item);
      await controller.sinkCompleted(ItemKind.ddl);

      final PlanItem sunk = container.read(itemsProvider).of(ItemKind.ddl).single;
      expect(sunk.sunk, isTrue);

      await controller.toggleDone(sunk);
      final PlanItem reopened = container.read(itemsProvider).of(ItemKind.ddl).single;
      expect(reopened.isDone, isFalse);
      expect(reopened.sunk, isFalse);
    });
  });

  group('已完成清理', () {
    test('只删本页已完成项，其余页不受影响', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(
        kind: ItemKind.ddl,
        title: 'd',
        dueDate: DateTime(2026, 12, 1),
      );

      final List<PlanItem> shortItems =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      await controller.toggleDone(shortItems.first);
      await controller.toggleDone(
        container.read(itemsProvider).of(ItemKind.ddl).single,
      );

      expect(await controller.clearCompleted(ItemKind.shortTerm), 1);
      final List<PlanItem> rest =
          container.read(itemsProvider).of(ItemKind.shortTerm);
      expect(rest.map((PlanItem e) => e.title).toList(), <String>['a']);
      expect(rest.single.position, 0);
      expect(container.read(itemsProvider).of(ItemKind.ddl), hasLength(1));

      // 没有已完成项时什么都不做。
      expect(await controller.clearCompleted(ItemKind.shortTerm), 0);
    });
  });
}
