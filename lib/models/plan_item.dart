import 'package:flutter/foundation.dart';

/// 条目属于哪一页。
enum ItemKind { shortTerm, ddl, longTerm }

String itemKindLabel(ItemKind kind) => switch (kind) {
      ItemKind.shortTerm => '短期事项',
      ItemKind.ddl => 'DDL',
      ItemKind.longTerm => '长期计划',
    };

ItemKind itemKindFromStorage(String? value) => ItemKind.values.firstWhere(
      (ItemKind kind) => kind.name == value,
      orElse: () => ItemKind.shortTerm,
    );

/// DDL 的三种状态：已完成 / 已过期 / 未到期。
enum DdlStatus { done, overdue, upcoming }

@immutable
class PlanItem {
  const PlanItem({
    required this.id,
    required this.kind,
    required this.title,
    this.description = '',
    this.color,
    required this.createdAt,
    this.completedAt,
    this.position = 0,
    this.dueDate,
    this.dueMinute,
    this.sunk = false,
  });

  final String id;
  final ItemKind kind;
  final String title;
  final String description;

  /// 预设色板下标，null = 无色。
  final int? color;
  final DateTime createdAt;
  final DateTime? completedAt;

  /// 仅短期 / 长期：手动顺序，0 起连续。
  final int position;

  /// 仅 DDL：`yyyy-MM-dd`，避免时区把"某一天"挪走。
  final String? dueDate;

  /// 仅 DDL：一天中的第几分钟，null = 未标时刻。
  final int? dueMinute;

  /// 仅 DDL：被「已完成沉底」挪到列表末尾；列表上没有任何视觉标记。
  final bool sunk;

  bool get isDone => completedAt != null;
  bool get isDdl => kind == ItemKind.ddl;
  bool get isSortable => kind != ItemKind.ddl;

  PlanItem copyWith({
    ItemKind? kind,
    String? title,
    String? description,
    int? color,
    bool clearColor = false,
    DateTime? completedAt,
    bool clearCompleted = false,
    int? position,
    String? dueDate,
    bool clearDueDate = false,
    int? dueMinute,
    bool clearDueMinute = false,
    bool? sunk,
  }) {
    return PlanItem(
      id: id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      description: description ?? this.description,
      color: clearColor ? null : (color ?? this.color),
      createdAt: createdAt,
      completedAt: clearCompleted ? null : (completedAt ?? this.completedAt),
      position: position ?? this.position,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      dueMinute: clearDueMinute ? null : (dueMinute ?? this.dueMinute),
      sunk: sunk ?? this.sunk,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlanItem &&
      other.id == id &&
      other.kind == kind &&
      other.title == title &&
      other.description == description &&
      other.color == color &&
      other.createdAt == createdAt &&
      other.completedAt == completedAt &&
      other.position == position &&
      other.dueDate == dueDate &&
      other.dueMinute == dueMinute &&
      other.sunk == sunk;

  @override
  int get hashCode => Object.hash(
        id,
        kind,
        title,
        description,
        color,
        createdAt,
        completedAt,
        position,
        dueDate,
        dueMinute,
        sunk,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'kind': kind.name,
        'title': title,
        'description': description,
        'color': color,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'position': position,
        'dueDate': dueDate,
        'dueMinute': dueMinute,
        'sunk': sunk,
      };

  static PlanItem fromMap(Map<Object?, Object?> map) {
    final String? completedRaw = map['completedAt'] as String?;
    return PlanItem(
      id: map['id'] as String,
      kind: itemKindFromStorage(map['kind'] as String?),
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      color: map['color'] as int?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      completedAt: completedRaw == null ? null : DateTime.parse(completedRaw),
      position: (map['position'] as int?) ?? 0,
      dueDate: map['dueDate'] as String?,
      dueMinute: map['dueMinute'] as int?,
      sunk: (map['sunk'] as bool?) ?? false,
    );
  }
}

/// 短期 / 长期：按手动顺序。
int compareSortable(PlanItem a, PlanItem b) => a.position.compareTo(b.position);

/// DDL：日期升序 → 同日有时刻的在前（按时刻）→ 无时刻的按录入顺序。
int compareDdl(PlanItem a, PlanItem b) {
  final int byDate = (a.dueDate ?? '').compareTo(b.dueDate ?? '');
  if (byDate != 0) return byDate;
  final int? am = a.dueMinute;
  final int? bm = b.dueMinute;
  if (am != null && bm != null) return am.compareTo(bm);
  if (am != null) return -1;
  if (bm != null) return 1;
  return a.createdAt.compareTo(b.createdAt);
}

/// DDL：沉底的排在最后一区，两区内部都按日期规则。
int compareDdlWithSunk(PlanItem a, PlanItem b) {
  if (a.sunk != b.sunk) return a.sunk ? 1 : -1;
  return compareDdl(a, b);
}

List<PlanItem> sortedByKind(ItemKind kind, Iterable<PlanItem> items) {
  final List<PlanItem> list =
      items.where((PlanItem item) => item.kind == kind).toList();
  list.sort(kind == ItemKind.ddl ? compareDdlWithSunk : compareSortable);
  return list;
}

/// 按列表顺序重排序号。
List<PlanItem> withNormalizedPositions(List<PlanItem> ordered) => <PlanItem>[
      for (int i = 0; i < ordered.length; i++) ordered[i].copyWith(position: i),
    ];

DateTime? dueDateTimeOf(PlanItem item) {
  final String? date = item.dueDate;
  if (date == null) return null;
  final List<String> parts = date.split('-');
  if (parts.length != 3) return null;
  final int? year = int.tryParse(parts[0]);
  final int? month = int.tryParse(parts[1]);
  final int? day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day)
      .add(Duration(minutes: item.dueMinute ?? 0));
}

/// 过期从次日 00:00 起算；已完成优先于已过期。
DdlStatus ddlStatusOf(PlanItem item, DateTime now) {
  if (item.isDone) return DdlStatus.done;
  final DateTime? due = dueDateTimeOf(item);
  if (due == null) return DdlStatus.upcoming;
  final DateTime endOfDay =
      DateTime(due.year, due.month, due.day).add(const Duration(days: 1));
  return now.isBefore(endOfDay) ? DdlStatus.upcoming : DdlStatus.overdue;
}
