import 'dart:convert';

import 'calendar_days.dart';

/// 一条出行清单项目。完成状态绑定到逻辑日，而不是一个可反复切换的 bool。
class PackingItem {
  const PackingItem({
    required this.id,
    required this.name,
    required this.required,
    this.completedDate,
  });

  final String id;
  final String name;
  final bool required;
  final String? completedDate;

  bool isCompletedOn(String logicalDate) => completedDate == logicalDate;

  PackingItem copyWith({
    String? name,
    bool? required,
    Object? completedDate = _keep,
  }) {
    return PackingItem(
      id: id,
      name: name ?? this.name,
      required: required ?? this.required,
      completedDate: identical(completedDate, _keep)
          ? this.completedDate
          : completedDate as String?,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'required': required,
    if (completedDate != null) 'completedDate': completedDate,
  };

  static PackingItem? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id']?.toString() ?? '';
    final name = value['name']?.toString().trim() ?? '';
    if (id.isEmpty || name.isEmpty) return null;
    return PackingItem(
      id: id,
      name: name,
      required: value['required'] != false,
      completedDate: value['completedDate']?.toString(),
    );
  }
}

const Object _keep = Object();

const int defaultPackingResetHour = 4;

String packingLogicalDate(DateTime now, int resetHour) {
  final local = now.hour < resetHour ? addCalendarDays(now, -1) : now;
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
}

List<PackingItem> defaultPackingItems(
  String Function(String prefix) idFactory,
) {
  return <PackingItem>[
    PackingItem(id: idFactory('packing'), name: '身份证/证件', required: true),
    PackingItem(id: idFactory('packing'), name: '手机', required: true),
    PackingItem(id: idFactory('packing'), name: '充电器', required: true),
    PackingItem(id: idFactory('packing'), name: '钥匙', required: true),
    PackingItem(id: idFactory('packing'), name: '水杯', required: false),
  ];
}

String encodePackingItems(List<PackingItem> items) =>
    jsonEncode(items.map((item) => item.toJson()).toList());
