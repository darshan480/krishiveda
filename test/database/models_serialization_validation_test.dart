import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/base_entity.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/finance_model.dart';
import 'package:krishiveda/data/models/task_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_role.dart';

void main() {
  test('Models serialize to UTC maps, deserialize, and support copyWith', () {
    final DateTime localSowing = DateTime(2026, 6, 15, 10, 30);
    final String ownerId = UuidGenerator.v4();
    final String farmId = UuidGenerator.v4();
    final String plotId = UuidGenerator.v4();

    final CropRecord original = CropRecord(
      ownerId: ownerId,
      farmId: farmId,
      plotId: plotId,
      cropName: 'Wheat',
      variety: 'HD-2967',
      sowingDate: localSowing,
      growthStage: 'vegetative',
      estimatedYieldKg: 1450.5,
    );

    final Map<String, Object?> serialized = original.toMap();
    expect(serialized['sowing_date'], localSowing.toUtc().toIso8601String());
    expect(serialized['sync_status'], SyncStatus.pending.value);

    final CropRecord roundTripped = CropRecord.fromMap(serialized);
    expect(roundTripped.id, original.id);
    expect(roundTripped.cropName, 'Wheat');
    expect(roundTripped.variety, 'HD-2967');
    expect(roundTripped.sowingDate.isUtc, isTrue);
    expect(roundTripped.estimatedYieldKg, 1450.5);

    final CropRecord updated = roundTripped.copyWith(growthStage: 'flowering');
    expect(updated.id, original.id);
    expect(updated.growthStage, 'flowering');
    expect(updated.cropName, 'Wheat');
  });

  test('Validation rejects invalid model inputs', () {
    final String ownerId = UuidGenerator.v4();
    final String farmId = UuidGenerator.v4();

    expect(
      () => UserModel(fullName: '   ').validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => UserModel(
        fullName: 'Farmer',
        email: 'not-an-email',
        primaryRole: UserRole.farmer,
      ).validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => Farm(
        ownerId: ownerId,
        name: 'North Field',
        locationName: 'Pune',
        totalArea: 0,
      ).validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => FarmPlot(
        ownerId: ownerId,
        farmId: farmId,
        name: 'Plot 1',
        area: 1.0,
        soilPh: 15.2,
      ).validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => ExpenseRecord(
        ownerId: ownerId,
        farmId: farmId,
        category: 'seeds',
        description: 'Hybrid seeds',
        amountPaise: -500,
        incurredAt: DateTime.now(),
      ).validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => FarmingTask(
        ownerId: ownerId,
        farmId: farmId,
        title: '',
        dueAt: DateTime.now(),
      ).validate(),
      throwsA(isA<ValidationException>()),
    );
  });
}
