import 'package:intl/intl.dart';

import '../models/plan_item.dart';

/// 存储用的日期键：`yyyy-MM-dd`。
String formatDateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// DDL 卡片上显示的日期文案：今天 / 明天 / 昨天 / 12月6日 / 2027年1月5日，
/// 标了时刻的再拼上 HH:mm。
String formatDueLabel(PlanItem item, DateTime now) {
  final DateTime? due = dueDateTimeOf(item);
  if (due == null) return '';
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime dueDay = DateTime(due.year, due.month, due.day);
  final int diff = dueDay.difference(today).inDays;

  final String dayText;
  if (diff == 0) {
    dayText = '今天';
  } else if (diff == 1) {
    dayText = '明天';
  } else if (diff == -1) {
    dayText = '昨天';
  } else if (due.year == now.year) {
    dayText = DateFormat('M月d日').format(due);
  } else {
    dayText = DateFormat('yyyy年M月d日').format(due);
  }

  if (item.dueMinute == null) return dayText;
  return '$dayText ${DateFormat('HH:mm').format(due)}';
}

const List<String> _weekdays = <String>[
  '周一',
  '周二',
  '周三',
  '周四',
  '周五',
  '周六',
  '周日',
];

/// 编辑面板里的日期标题：2026年12月5日 周六。
String formatDateTitle(DateTime date) {
  final String base = DateFormat('yyyy年M月d日').format(date);
  return '$base ${_weekdays[date.weekday - 1]}';
}

String formatMinuteOfDay(int minute) {
  final String hour = (minute ~/ 60).toString().padLeft(2, '0');
  final String minutePart = (minute % 60).toString().padLeft(2, '0');
  return '$hour:$minutePart';
}
