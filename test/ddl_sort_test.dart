import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/models/plan_item.dart';

PlanItem ddl(
  String id,
  String dueDate, {
  int? minute,
  int createdMinute = 0,
  DateTime? completedAt,
}) {
  return PlanItem(
    id: id,
    kind: ItemKind.ddl,
    title: id,
    createdAt: DateTime(2026, 1, 1, 0, createdMinute),
    completedAt: completedAt,
    dueDate: dueDate,
    dueMinute: minute,
  );
}

void main() {
  group('DDL 排序', () {
    test('日期升序', () {
      final List<PlanItem> items = <PlanItem>[
        ddl('c', '2026-12-06'),
        ddl('a', '2026-12-04'),
        ddl('b', '2026-12-05'),
      ];
      final List<String> order =
          sortedByKind(ItemKind.ddl, items).map((PlanItem e) => e.id).toList();
      expect(order, <String>['a', 'b', 'c']);
    });

    test('同一天：有时刻的按时刻升序，排在无时刻之前', () {
      final List<PlanItem> items = <PlanItem>[
        ddl('untimed', '2026-12-04', createdMinute: 1),
        ddl('late', '2026-12-04', minute: 18 * 60),
        ddl('early', '2026-12-04', minute: 9 * 60),
      ];
      final List<String> order =
          sortedByKind(ItemKind.ddl, items).map((PlanItem e) => e.id).toList();
      expect(order, <String>['early', 'late', 'untimed']);
    });

    test('同一天无时刻的按录入顺序', () {
      final List<PlanItem> items = <PlanItem>[
        ddl('second', '2026-12-04', createdMinute: 2),
        ddl('first', '2026-12-04', createdMinute: 1),
        ddl('third', '2026-12-04', createdMinute: 3),
      ];
      final List<String> order =
          sortedByKind(ItemKind.ddl, items).map((PlanItem e) => e.id).toList();
      expect(order, <String>['first', 'second', 'third']);
    });

    test('已完成不改变排序位置', () {
      final DateTime done = DateTime(2026, 12, 4, 12);
      final List<PlanItem> items = <PlanItem>[
        ddl('b', '2026-12-05', completedAt: done),
        ddl('a', '2026-12-04'),
      ];
      final List<String> order =
          sortedByKind(ItemKind.ddl, items).map((PlanItem e) => e.id).toList();
      expect(order, <String>['a', 'b']);
    });
  });
}
