import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/models/plan_item.dart';

PlanItem item({
  String dueDate = '2026-12-04',
  int? dueMinute,
  DateTime? completedAt,
}) {
  return PlanItem(
    id: 'x',
    kind: ItemKind.ddl,
    title: 'x',
    createdAt: DateTime(2026, 12, 1),
    completedAt: completedAt,
    dueDate: dueDate,
    dueMinute: dueMinute,
  );
}

void main() {
  group('DDL 状态', () {
    test('当天 23:59 仍未过期（留补救窗口）', () {
      expect(
        ddlStatusOf(item(dueMinute: 18 * 60), DateTime(2026, 12, 4, 23, 59)),
        DdlStatus.upcoming,
      );
    });

    test('次日 00:00 起算过期', () {
      expect(
        ddlStatusOf(item(dueMinute: 18 * 60), DateTime(2026, 12, 5, 0, 0)),
        DdlStatus.overdue,
      );
    });

    test('无时刻的当天也是未到期', () {
      expect(
        ddlStatusOf(item(), DateTime(2026, 12, 4, 23, 59)),
        DdlStatus.upcoming,
      );
    });

    test('未来日期未到期', () {
      expect(
        ddlStatusOf(item(dueDate: '2026-12-06'), DateTime(2026, 12, 4, 10)),
        DdlStatus.upcoming,
      );
    });

    test('已完成优先于已过期', () {
      expect(
        ddlStatusOf(
          item(
            dueDate: '2026-12-01',
            completedAt: DateTime(2026, 12, 4, 9),
          ),
          DateTime(2026, 12, 4, 10),
        ),
        DdlStatus.done,
      );
    });
  });
}
