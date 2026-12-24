import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import mongoose from 'mongoose';

import {
  AiAnalysis,
  MaintenanceLog,
  Notification,
  PressureLog,
  TreadRecord,
  Tyre,
  User,
  Vehicle,
} from '../src/models/index.js';
import { assertOwnership, scopedFilter } from '../src/utils/accessGuard.js';
import { computeVehicleTyreSummary } from '../src/services/vehicle.service.js';
import {
  computePressureAnalytics,
  toCanonicalPsi,
} from '../src/services/pressure.service.js';
import { evaluateManualTreadMetrics } from '../src/services/tread.service.js';
import { recommendRotationPattern } from '../src/services/rotation.service.js';
import { computeTyreReplacementEstimate } from '../src/services/replacement.service.js';
import { ALIGNMENT_DISCLAIMER } from '../src/services/alignment.service.js';

const uid = new mongoose.Types.ObjectId();
const otherUid = new mongoose.Types.ObjectId();
const vid = new mongoose.Types.ObjectId();
const tid = new mongoose.Types.ObjectId();

describe('Mongoose schema validation', () => {
  it('validates User phone, email, profileImage URL, and hides passwordHash', () => {
    const valid = new User({
      name: 'Gokul Kumar',
      email: 'gokul@example.com',
      passwordHash: '$2a$12$hashed',
      phoneNumber: '+919876543210',
      profileImage: { url: 'https://example.com/avatar.png' },
    });
    assert.equal(valid.validateSync(), undefined);
    assert.equal(valid.toJSON().passwordHash, undefined);

    const invalid = new User({
      name: 'G',
      email: 'not-email',
      passwordHash: 'x',
      phoneNumber: 'abc',
      profileImage: { url: 'ftp://invalid.example/pic.png' },
    });
    const err = invalid.validateSync();
    assert.ok(err.errors.name);
    assert.ok(err.errors.email);
    assert.ok(err.errors.phoneNumber);
    assert.ok(err.errors['profileImage.url']);
  });

  it('validates Vehicle virtual aliases, fuelType, image URL, and mileage bounds', () => {
    const vehicle = new Vehicle({
      userId: uid,
      name: 'Highway Sedan',
      make: 'Honda',
      model: 'Civic',
      year: 2023,
      plate: 'TN37AB1234',
      vehicleType: 'sedan',
      fuelType: 'hybrid',
      image: { url: 'https://res.cloudinary.com/demo/image/upload/civic.webp' },
      odometerKm: 24850,
    });
    assert.equal(vehicle.validateSync(), undefined);
    assert.equal(String(vehicle.ownerId), String(uid));
    assert.equal(vehicle.registrationNumber, 'TN37AB1234');
    assert.equal(vehicle.currentMileage, 24850);
    assert.equal(vehicle.fuelType, 'hybrid');

    const badVehicle = new Vehicle({
      userId: uid,
      name: 'Bad Car',
      make: 'Test',
      model: 'X',
      year: 2023,
      fuelType: 'nuclear',
      image: { url: 'ftp://invalid.example/car.jpg' },
    });
    const err = badVehicle.validateSync();
    assert.ok(err.errors.fuelType);
    assert.ok(err.errors['image.url']);
  });

  it('supports 4+ tyres including multi-axle, category, lifespan, and spare positions', () => {
    for (const pos of ['FL', 'FR', 'RL', 'RR', 'RL_OUTER', 'SPARE', 'SPARE_2']) {
      const tyre = new Tyre({
        userId: uid,
        vehicleId: vid,
        position: pos,
        brand: 'Michelin',
        category: pos.startsWith('SPARE') ? 'spare_compact' : 'all_season',
        expectedLifespanKm: 60000,
        serialNumber: `SN-${pos}`,
      });
      assert.equal(tyre.validateSync(), undefined);
    }

    const badCategory = new Tyre({
      userId: uid,
      vehicleId: vid,
      position: 'FL',
      brand: 'Michelin',
      category: 'invalid_category',
    });
    assert.ok(badCategory.validateSync().errors.category);
  });

  it('validates PressureLog measurement units and defaults pressureValue', () => {
    const log = new PressureLog({
      userId: uid,
      vehicleId: vid,
      tyreId: tid,
      pressurePsi: 32,
      measurementUnit: 'PSI',
      targetPsiSnapshot: 33,
      deviationPct: -3.0,
      odometerKm: 24850,
      status: 'safe',
    });
    assert.equal(log.validateSync(), undefined);
    assert.equal(log.pressureValue, 32);
    assert.equal(log.pressureStatus, 'safe');
  });

  it('validates TreadRecord bounds and URL format', () => {
    const valid = new TreadRecord({
      userId: uid,
      vehicleId: vid,
      tyreId: tid,
      treadDepthMm: 5.8,
      wearPercentage: 34.4,
      imageUrl: 'https://res.cloudinary.com/demo/image/upload/tread.webp',
    });
    assert.equal(valid.validateSync(), undefined);

    const invalid = new TreadRecord({
      userId: uid,
      vehicleId: vid,
      tyreId: tid,
      treadDepthMm: -1,
      wearPercentage: 120,
      imageUrl: 'javascript:alert(1)',
    });
    const err = invalid.validateSync();
    assert.ok(err.errors.treadDepthMm);
    assert.ok(err.errors.wearPercentage);
    assert.ok(err.errors.imageUrl);
  });

  it('validates AiAnalysis confidenceScore, damage bbox, and condition enum', () => {
    const valid = new AiAnalysis({
      userId: uid,
      vehicleId: vid,
      tyreId: tid,
      imageUrl: 'https://res.cloudinary.com/demo/image/upload/scan.webp',
      detectedDamage: [
        { type: 'uneven_wear', severity: 'low', confidence: 0.76, bbox: [10, 20, 100, 80] },
      ],
      treadCondition: 'good',
      confidenceScore: 0.87,
    });
    assert.equal(valid.validateSync(), undefined);

    const invalid = new AiAnalysis({
      userId: uid,
      vehicleId: vid,
      tyreId: tid,
      imageUrl: 'https://res.cloudinary.com/demo/image/upload/scan.webp',
      detectedDamage: [{ type: 'crack', confidence: 0.9, bbox: [1, 2] }],
      confidenceScore: 1.5,
    });
    const err = invalid.validateSync();
    assert.ok(err.errors.confidenceScore);
    assert.ok(err.errors['detectedDamage.0.bbox']);
  });

  it('validates MaintenanceLog and Notification schemas', () => {
    const maint = new MaintenanceLog({
      userId: uid,
      vehicleId: vid,
      type: 'rotation',
      odometerKm: 20000,
      cost: 1200,
    });
    assert.equal(maint.validateSync(), undefined);
    assert.equal(maint.serviceCost, 1200);

    const notif = new Notification({
      userId: uid,
      type: 'pressure_alert',
      title: 'Low pressure on FL',
      description: 'Inflate to 33 PSI before driving.',
      severity: 'warning',
    });
    assert.equal(notif.validateSync(), undefined);
    assert.equal(notif.isRead, false);
  });
});

describe('Access control helpers', () => {
  it('scopes queries to userId and blocks cross-user record access', () => {
    const user = { id: String(uid), role: 'user' };
    const admin = { id: String(otherUid), role: 'admin' };

    assert.deepEqual(scopedFilter(user, { isArchived: false }), {
      isArchived: false,
      userId: String(uid),
    });
    assert.deepEqual(scopedFilter(admin, { isArchived: false }), {
      isArchived: false,
    });

    assert.throws(
      () => assertOwnership({ userId: otherUid }, user, 'Vehicle'),
      (err) => err.statusCode === 403,
    );
    assert.doesNotThrow(() =>
      assertOwnership({ userId: otherUid }, admin, 'Vehicle'),
    );
  });

  it('computes per-vehicle health percentage and tyres needing attention', () => {
    const summary = computeVehicleTyreSummary([
      { position: 'FL', currentTreadMm: 6.0, lastPressurePsi: 33, targetPressurePsi: 33 },
      { position: 'FR', currentTreadMm: 2.5, lastPressurePsi: 29, targetPressurePsi: 33 },
      { position: 'RL', currentTreadMm: 1.5, lastPressurePsi: 32, targetPressurePsi: 32 },
      { position: 'SPARE', currentTreadMm: 1.0, lastPressurePsi: 20, targetPressurePsi: 60 },
    ]);
    assert.equal(summary.activeTyreCount, 4);
    assert.equal(summary.tyresNeedingAttention, 2); // FR + RL (SPARE excluded)
    assert.equal(summary.healthScore, 48); // 100 - 12 - 10 - 30
  });
});

describe('Pressure & Tread telemetry helpers', () => {
  it('converts PSI, bar, and kPa to canonical PSI', () => {
    assert.equal(toCanonicalPsi(33, 'PSI'), 33);
    assert.ok(Math.abs(toCanonicalPsi(2.2, 'bar') - 31.9) < 0.2);
    assert.ok(Math.abs(toCanonicalPsi(220, 'kPa') - 31.9) < 0.2);
  });

  it('detects repeated pressure loss and unusual variation in analytics', () => {
    const now = Date.now();
    const logs = [
      {
        _id: new mongoose.Types.ObjectId(),
        tyreId: { _id: tid, position: 'FL', brand: 'Michelin', model: 'Primacy' },
        pressurePsi: 33,
        recommendedPsi: 33,
        status: 'normal',
        recordedAt: new Date(now - 3 * 86400_000),
      },
      {
        _id: new mongoose.Types.ObjectId(),
        tyreId: { _id: tid, position: 'FL', brand: 'Michelin', model: 'Primacy' },
        pressurePsi: 27,
        recommendedPsi: 33,
        status: 'low',
        recordedAt: new Date(now - 2 * 86400_000),
      },
      {
        _id: new mongoose.Types.ObjectId(),
        tyreId: { _id: tid, position: 'FL', brand: 'Michelin', model: 'Primacy' },
        pressurePsi: 26,
        recommendedPsi: 33,
        status: 'low',
        recordedAt: new Date(now - 1 * 86400_000),
      },
    ];
    const analytics = computePressureAnalytics(logs, 'daily');
    assert.equal(analytics.totalReadings, 3);
    assert.equal(analytics.repeatedPressureLoss, true);
    assert.ok(analytics.unusualVariations.length >= 1);
  });

  it('evaluates manual tread wear %, uneven wear spread, and safety limits', () => {
    const uneven = evaluateManualTreadMetrics({
      treadDepthMm: 4.5,
      initialTreadMm: 8.0,
      innerDepthMm: 3.0,
      centerDepthMm: 4.8,
      outerDepthMm: 4.5,
      regionalMinMm: 1.6,
    });
    assert.equal(uneven.unevenWearDetected, true);
    assert.equal(uneven.wearType, 'edge_wear');
    assert.ok(uneven.wearPercentage > 50);

    const center = evaluateManualTreadMetrics({
      treadDepthMm: 4.0,
      initialTreadMm: 8.0,
      innerDepthMm: 5.5,
      centerDepthMm: 3.5,
      outerDepthMm: 5.5,
      regionalMinMm: 1.6,
    });
    assert.equal(center.unevenWearDetected, true);
    assert.equal(center.wearType, 'center_wear');
  });
});

describe('Rotation, Alignment & Replacement helpers', () => {
  it('selects drivetrain-aware and directional rotation patterns', () => {
    const fwd = recommendRotationPattern({ drivetrainType: 'fwd' });
    assert.equal(fwd.pattern, 'forward_cross');

    const rwd = recommendRotationPattern({ drivetrainType: 'rwd' });
    assert.equal(rwd.pattern, 'rearward_cross');

    const directional = recommendRotationPattern({
      drivetrainType: 'awd',
      directionalTyres: true,
    });
    assert.equal(directional.pattern, 'front_to_rear');

    const staggered = recommendRotationPattern({
      drivetrainType: 'rwd',
      staggeredFitment: true,
    });
    assert.equal(staggered.pattern, 'side_to_side');
  });

  it('computes replacement wear rate, reliability, and disclaimer', () => {
    const estimate = computeTyreReplacementEstimate({
      tyre: {
        _id: tid,
        position: 'FL',
        brand: 'Michelin',
        model: 'Primacy 4',
        initialTreadMm: 8.0,
        currentTreadMm: 4.0,
      },
      vehicle: { odometerKm: 25000 },
      treadRecords: [
        { treadDepthMm: 7.0, odometerKm: 5000, inspectionDate: '2026-01-01' },
        { treadDepthMm: 6.0, odometerKm: 10000, inspectionDate: '2026-03-01' },
        { treadDepthMm: 5.0, odometerKm: 15000, inspectionDate: '2026-05-01' },
        { treadDepthMm: 4.0, odometerKm: 20000, inspectionDate: '2026-07-01' },
      ],
      safetyThresholdMm: 1.6,
    });
    assert.equal(estimate.reliabilityLabel, 'high');
    assert.ok(estimate.wearRateMmPer1000Km > 0);
    assert.ok(estimate.estimatedRemainingKm > 0);
    assert.ok(estimate.disclaimer.includes('never guarantee'));
    assert.ok(ALIGNMENT_DISCLAIMER.includes('cannot physically measure'));
  });
});
