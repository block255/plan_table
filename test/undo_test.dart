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

List<PlanItem> snapshot(ProviderContainer container) =>
    List<PlanItem>.of(container.read(itemsProvider).items);

Map<String, PlanItem> byId(Iterable<PlanItem> items) =>
    <String, PlanItem>{for (final PlanItem item in items) item.id: item};

/// 逐条比对内容（含 position / sunk / completedAt），与存储顺序无关。
void expectSameItems(Iterable<PlanItem> actual, Iterable<PlanItem> expected) {
  final Map<String, PlanItem> a = byId(actual);
  final Map<String, PlanItem> b = byId(expected);
  expect(a.keys.toSet(), b.keys.toSet());
  for (final String id in b.keys) {
    expect(a[id], b[id], reason: '条目 $id 与快照不一致');
  }
}

void main() {
  group('撤回 / 恢复', () {
    test('新增 → 撤回 → 恢复', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);

      final String id = await controller.add(
        kind: ItemKind.shortTerm,
        title: 'a',
      );
      expect(container.read(itemsProvider).items, hasLength(1));
      expect(container.read(itemsProvider).canUndo, isTrue);
      expect(container.read(itemsProvider).canRedo, isFalse);

      expect(await controller.undo(), ItemKind.shortTerm);
      expect(container.read(itemsProvider).items, isEmpty);
      expect(container.read(itemsProvider).canUndo, isFalse);
      expect(container.read(itemsProvider).canRedo, isTrue);

      await controller.redo();
      expect(container.read(itemsProvider).items.single.id, id);
    });

    test('删除 → 撤回：条目与序号都回来', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');
      final List<PlanItem> before = snapshot(container);

      final PlanItem target =
          container.read(itemsProvider).of(ItemKind.shortTerm).first;
      await controller.remove(target);
      expect(container.read(itemsProvider).items, hasLength(2));

      await controller.undo();
      expectSameItems(container.read(itemsProvider).items, before);
    });

    test('批量删除 → 撤回', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');
      final List<PlanItem> before = snapshot(container);

      final List<PlanItem> targets =
          container.read(itemsProvider).of(ItemKind.shortTerm).take(2).toList();
      await controller.removeAll(targets);
      expect(container.read(itemsProvider).items, hasLength(1));

      await controller.undo();
      expectSameItems(container.read(itemsProvider).items, before);
    });

    test('拖拽 → 撤回：顺序与序号还原', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.add(kind: ItemKind.shortTerm, title: 'c');
      final List<PlanItem> before = snapshot(container);

      await controller.reorder(ItemKind.shortTerm, 0, 2);
      expect(
        container
            .read(itemsProvider)
            .of(ItemKind.shortTerm)
            .map((PlanItem e) => e.title)
            .toList(),
        <String>['b', 'a', 'c'],
      );

      await controller.undo();
      expectSameItems(container.read(itemsProvider).items, before);
    });

    test('完成 / 取消完成都进栈', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      final List<PlanItem> before = snapshot(container);

      await controller.toggleDone(
        container.read(itemsProvider).items.single,
      );
      expect(container.read(itemsProvider).items.single.isDone, isTrue);

      await controller.undo();
      expectSameItems(container.read(itemsProvider).items, before);

      await controller.redo();
      expect(container.read(itemsProvider).items.single.isDone, isTrue);
    });

    test('沉底 → 撤回', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');
      await controller.toggleDone(
        container.read(itemsProvider).of(ItemKind.shortTerm).first,
      );
      final List<PlanItem> before = snapshot(container);

      expect(await controller.sinkCompleted(ItemKind.shortTerm), isTrue);
      await controller.undo();
      expectSameItems(container.read(itemsProvider).items, before);
    });

    test('DDL 沉底 → 撤回把标记清掉', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(
        kind: ItemKind.ddl,
        title: 'a',
        dueDate: DateTime(2026, 12, 1),
      );
      await controller.toggleDone(
        container.read(itemsProvider).items.single,
      );
      expect(await controller.sinkCompleted(ItemKind.ddl), isTrue);
      expect(container.read(itemsProvider).items.single.sunk, isTrue);

      await controller.undo();
      expect(container.read(itemsProvider).items.single.sunk, isFalse);
      expect(container.read(itemsProvider).items.single.isDone, isTrue);
    });

    test('清理 → 撤回：删掉的条目全部回来', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.longTerm, title: 'a');
      await controller.add(kind: ItemKind.longTerm, title: 'b');
      await controller.add(kind: ItemKind.longTerm, title: 'c');
      for (final PlanItem item
          in container.read(itemsProvider).of(ItemKind.longTerm).take(2)) {
        await controller.toggleDone(item);
      }
      final List<PlanItem> before = snapshot(container);

      expect(await controller.clearCompleted(ItemKind.longTerm), 2);
      expect(container.read(itemsProvider).items, hasLength(1));

      await controller.undo();
      expectSameItems(container.read(itemsProvider).items, before);
    });

    test('转 DDL → 撤回：条目回到源页', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      final PlanItem item = container.read(itemsProvider).items.single;

      await controller.convertToDdl(item, dueDate: DateTime(2026, 12, 5));
      expect(container.read(itemsProvider).of(ItemKind.ddl), hasLength(1));

      expect(await controller.undo(), ItemKind.shortTerm);
      expect(container.read(itemsProvider).of(ItemKind.ddl), isEmpty);
      expect(container.read(itemsProvider).of(ItemKind.shortTerm), hasLength(1));
    });

    test('新动作清空恢复栈', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      await controller.add(kind: ItemKind.shortTerm, title: 'a');
      await controller.add(kind: ItemKind.shortTerm, title: 'b');

      await controller.undo();
      expect(container.read(itemsProvider).canRedo, isTrue);

      await controller.add(kind: ItemKind.shortTerm, title: 'c');
      expect(container.read(itemsProvider).canRedo, isFalse);
    });

    test('撤回栈上限 30 步，更老的丢掉', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      for (int i = 0; i < 31; i++) {
        await controller.add(kind: ItemKind.shortTerm, title: 'i$i');
      }

      int steps = 0;
      while (await controller.undo() != null) {
        steps += 1;
        if (steps > 40) break;
      }
      expect(steps, 30);
      expect(container.read(itemsProvider).items, hasLength(1));
      expect(container.read(itemsProvider).canUndo, isFalse);
    });

    test('没得撤时撤回不动任何东西', () async {
      final ProviderContainer container = makeContainer();
      final ItemsController controller = container.read(itemsProvider.notifier);
      expect(await controller.undo(), isNull);
      expect(await controller.redo(), isNull);
      expect(container.read(itemsProvider).items, isEmpty);
    });
  });
}
