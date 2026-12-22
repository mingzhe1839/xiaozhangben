import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:verifin/app/packing_checklist.dart';
import 'package:verifin/local_storage/local_storage.dart';

import 'support/test_harness.dart';

void main() {
  useTestDatabases();

  test('logical day rolls over at the configured reset hour', () {
    expect(packingLogicalDate(DateTime(2026, 11, 12, 3, 59), 4), '2026-11-11');
    expect(packingLogicalDate(DateTime(2026, 11, 12, 4), 4), '2026-11-12');
  });

  test('controller persists completion and does not toggle it off', () async {
    final store = LocalKeyValueStore();
    final controller = await makeController(store);
    final item = controller.packingItems.first;

    controller.completePackingItem(item.id);
    expect(
      controller.isPackingItemCompleted(controller.packingItems.first),
      isTrue,
    );
    controller.completePackingItem(item.id);
    expect(
      controller.isPackingItemCompleted(controller.packingItems.first),
      isTrue,
    );

    final reloaded = await makeController(store);
    expect(
      reloaded.isPackingItemCompleted(reloaded.packingItems.first),
      isTrue,
    );
    reloaded.resetPackingDay();
    expect(
      reloaded.isPackingItemCompleted(reloaded.packingItems.first),
      isFalse,
    );
  });

  test('packing checklist round-trips through backup import', () async {
    final sourceStore = LocalKeyValueStore();
    final source = await makeController(sourceStore);
    source.addPackingItem('雨伞', required: true);
    source.setPackingResetHour(6);
    final added = source.packingItems.last;
    source.completePackingItem(added.id);
    final backup = source.exportDataJson();

    final targetStore = LocalKeyValueStore();
    final target = await makeController(targetStore);
    target.addPackingItem('local only', required: false);
    await target.importDataJson(backup);

    expect(target.packingResetHour, 6);
    expect(target.packingItems.map((item) => item.name), contains('雨伞'));
    expect(
      target.packingItems.map((item) => item.name),
      isNot(contains('local only')),
    );
    final restored = target.packingItems.singleWhere(
      (item) => item.name == '雨伞',
    );
    expect(target.isPackingItemCompleted(restored), isTrue);

    final reloaded = await makeController(targetStore);
    expect(reloaded.packingResetHour, 6);
    expect(
      reloaded.packingItems
          .singleWhere((item) => item.name == '雨伞')
          .completedDate,
      restored.completedDate,
    );
  });

  test(
    'backup preserves an empty checklist across reload and defaults malformed reset hour',
    () async {
      final source = await makeController();
      final root = jsonDecode(source.exportDataJson()) as Map<String, dynamic>;
      expect(root['version'], 4);
      final data = root['data'] as Map<String, dynamic>;
      data['packingChecklist'] = <String, Object?>{
        'resetHour': 'invalid',
        'items': <Object?>[],
      };

      final targetStore = LocalKeyValueStore();
      final target = await makeController(targetStore);
      await target.importDataJson(jsonEncode(root));

      expect(target.packingResetHour, defaultPackingResetHour);
      expect(target.packingItems, isEmpty);

      final reloaded = await makeController(targetStore);
      expect(reloaded.packingItems, isEmpty);
    },
  );

  test('legacy backup import resets checklist to defaults', () async {
    final store = LocalKeyValueStore();
    final controller = await makeController(store);
    controller.addPackingItem('local only', required: false);
    final root =
        jsonDecode(controller.exportDataJson()) as Map<String, dynamic>;
    final data = root['data'] as Map<String, dynamic>;
    data.remove('packingChecklist');
    root['version'] = 4;

    await controller.importDataJson(jsonEncode(root));

    expect(controller.packingResetHour, defaultPackingResetHour);
    expect(
      controller.packingItems.map((item) => item.name),
      isNot(contains('local only')),
    );
    expect(controller.packingItems, hasLength(5));
  });

  test('completed item is bound to one logical day', () {
    const item = PackingItem(
      id: 'one',
      name: '证件',
      required: true,
      completedDate: '2026-11-12',
    );
    expect(item.isCompletedOn('2026-11-12'), isTrue);
    expect(item.isCompletedOn('2026-11-13'), isFalse);
  });
}
