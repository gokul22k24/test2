import { connectDatabase, disconnectDatabase } from '../src/config/db.js';
import { MaintenanceLog } from '../src/models/maintenanceLog.model.js';
import { PressureLog } from '../src/models/pressureLog.model.js';
import { TreadRecord } from '../src/models/treadRecord.model.js';
import { Tyre } from '../src/models/tyre.model.js';
import { User } from '../src/models/user.model.js';
import { Vehicle } from '../src/models/vehicle.model.js';

const VEHICLES_TO_SEED = [
  {
    name: 'Daily Sedan',
    make: 'Honda',
    model: 'City ZX',
    year: 2023,
    plate: 'TN37AB1234',
    vehicleType: 'sedan',
    fuelType: 'petrol',
    odometerKm: 24500,
    recommendedFrontPsi: 33,
    recommendedRearPsi: 32,
    drivetrainType: 'fwd',
    isPrimary: true,
    tyres: [
      { position: 'FL', brand: 'Michelin', model: 'Primacy 4 ST', sizeSpec: '185/55 R16', initialTreadMm: 8.0, currentTreadMm: 6.2, targetPressurePsi: 33, lastPressurePsi: 33 },
      { position: 'FR', brand: 'Michelin', model: 'Primacy 4 ST', sizeSpec: '185/55 R16', initialTreadMm: 8.0, currentTreadMm: 6.0, targetPressurePsi: 33, lastPressurePsi: 29 },
      { position: 'RL', brand: 'Michelin', model: 'Primacy 4 ST', sizeSpec: '185/55 R16', initialTreadMm: 8.0, currentTreadMm: 6.6, targetPressurePsi: 32, lastPressurePsi: 32 },
      { position: 'RR', brand: 'Michelin', model: 'Primacy 4 ST', sizeSpec: '185/55 R16', initialTreadMm: 8.0, currentTreadMm: 6.5, targetPressurePsi: 32, lastPressurePsi: 32 },
      { position: 'SPARE', brand: 'MRF', model: 'ZVTV', sizeSpec: '175/65 R15', category: 'spare_compact', initialTreadMm: 7.5, currentTreadMm: 7.4, targetPressurePsi: 60, lastPressurePsi: 58 },
    ],
  },
  {
    name: 'Highway SUV',
    make: 'Toyota',
    model: 'Fortuner 4x4',
    year: 2024,
    plate: 'TN37XY9999',
    vehicleType: 'suv',
    fuelType: 'diesel',
    odometerKm: 14200,
    recommendedFrontPsi: 36,
    recommendedRearPsi: 35,
    drivetrainType: '4wd',
    isPrimary: false,
    tyres: [
      { position: 'FL', brand: 'Bridgestone', model: 'Dueler H/T 684', sizeSpec: '265/60 R18', initialTreadMm: 9.0, currentTreadMm: 7.5, targetPressurePsi: 36, lastPressurePsi: 36 },
      { position: 'FR', brand: 'Bridgestone', model: 'Dueler H/T 684', sizeSpec: '265/60 R18', initialTreadMm: 9.0, currentTreadMm: 7.4, targetPressurePsi: 36, lastPressurePsi: 36 },
      { position: 'RL', brand: 'Bridgestone', model: 'Dueler H/T 684', sizeSpec: '265/60 R18', initialTreadMm: 9.0, currentTreadMm: 7.2, targetPressurePsi: 35, lastPressurePsi: 35 },
      { position: 'RR', brand: 'Bridgestone', model: 'Dueler H/T 684', sizeSpec: '265/60 R18', initialTreadMm: 9.0, currentTreadMm: 7.1, targetPressurePsi: 35, lastPressurePsi: 34 },
      { position: 'SPARE', brand: 'Bridgestone', model: 'Dueler H/T 684', sizeSpec: '265/60 R18', category: 'all_season', initialTreadMm: 9.0, currentTreadMm: 8.8, targetPressurePsi: 36, lastPressurePsi: 36 },
    ],
  },
  {
    name: 'City EV',
    make: 'Tata',
    model: 'Nexon EV Max',
    year: 2024,
    plate: 'TN09EV4040',
    vehicleType: 'suv',
    fuelType: 'electric',
    odometerKm: 18900,
    recommendedFrontPsi: 35,
    recommendedRearPsi: 35,
    drivetrainType: 'fwd',
    isPrimary: false,
    tyres: [
      { position: 'FL', brand: 'MRF', model: 'Wanderer Ecotred', sizeSpec: '215/60 R16', initialTreadMm: 8.2, currentTreadMm: 5.4, targetPressurePsi: 35, lastPressurePsi: 35 },
      { position: 'FR', brand: 'MRF', model: 'Wanderer Ecotred', sizeSpec: '215/60 R16', initialTreadMm: 8.2, currentTreadMm: 5.3, targetPressurePsi: 35, lastPressurePsi: 34 },
      { position: 'RL', brand: 'MRF', model: 'Wanderer Ecotred', sizeSpec: '215/60 R16', initialTreadMm: 8.2, currentTreadMm: 6.1, targetPressurePsi: 35, lastPressurePsi: 35 },
      { position: 'RR', brand: 'MRF', model: 'Wanderer Ecotred', sizeSpec: '215/60 R16', initialTreadMm: 8.2, currentTreadMm: 6.0, targetPressurePsi: 35, lastPressurePsi: 35 },
    ],
  },
  {
    name: 'Weekend Hatchback',
    make: 'Hyundai',
    model: 'i20 N Line',
    year: 2022,
    plate: 'TN38CD5678',
    vehicleType: 'hatchback',
    fuelType: 'petrol',
    odometerKm: 36400,
    recommendedFrontPsi: 33,
    recommendedRearPsi: 31,
    drivetrainType: 'fwd',
    isPrimary: false,
    tyres: [
      { position: 'FL', brand: 'CEAT', model: 'SecuraDrive', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 3.1, targetPressurePsi: 33, lastPressurePsi: 32 },
      { position: 'FR', brand: 'CEAT', model: 'SecuraDrive', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 2.9, targetPressurePsi: 33, lastPressurePsi: 27 },
      { position: 'RL', brand: 'CEAT', model: 'SecuraDrive', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 4.1, targetPressurePsi: 31, lastPressurePsi: 31 },
      { position: 'RR', brand: 'CEAT', model: 'SecuraDrive', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 4.0, targetPressurePsi: 31, lastPressurePsi: 31 },
    ],
  },
  {
    name: 'Touring XUV',
    make: 'Mahindra',
    model: 'XUV700 AX7L',
    year: 2025,
    plate: 'TN37MV7007',
    vehicleType: 'suv',
    fuelType: 'diesel',
    odometerKm: 9800,
    recommendedFrontPsi: 34,
    recommendedRearPsi: 34,
    drivetrainType: 'awd',
    isPrimary: false,
    tyres: [
      { position: 'FL', brand: 'Apollo', model: 'Apterra HP', sizeSpec: '235/60 R18', initialTreadMm: 8.5, currentTreadMm: 7.8, targetPressurePsi: 34, lastPressurePsi: 34 },
      { position: 'FR', brand: 'Apollo', model: 'Apterra HP', sizeSpec: '235/60 R18', initialTreadMm: 8.5, currentTreadMm: 7.7, targetPressurePsi: 34, lastPressurePsi: 34 },
      { position: 'RL', brand: 'Apollo', model: 'Apterra HP', sizeSpec: '235/60 R18', initialTreadMm: 8.5, currentTreadMm: 7.9, targetPressurePsi: 34, lastPressurePsi: 33 },
      { position: 'RR', brand: 'Apollo', model: 'Apterra HP', sizeSpec: '235/60 R18', initialTreadMm: 8.5, currentTreadMm: 7.8, targetPressurePsi: 34, lastPressurePsi: 34 },
      { position: 'SPARE', brand: 'Apollo', model: 'Apterra HP', sizeSpec: '235/60 R18', category: 'all_season', initialTreadMm: 8.5, currentTreadMm: 8.4, targetPressurePsi: 34, lastPressurePsi: 34 },
    ],
  },
  {
    name: 'Office Commuter',
    make: 'Maruti Suzuki',
    model: 'Baleno Alpha',
    year: 2023,
    plate: 'TN66BK2023',
    vehicleType: 'hatchback',
    fuelType: 'petrol',
    odometerKm: 28100,
    recommendedFrontPsi: 32,
    recommendedRearPsi: 30,
    drivetrainType: 'fwd',
    isPrimary: false,
    tyres: [
      { position: 'FL', brand: 'Yokohama', model: 'BluEarth-GT', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 5.2, targetPressurePsi: 32, lastPressurePsi: 32 },
      { position: 'FR', brand: 'Yokohama', model: 'BluEarth-GT', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 5.1, targetPressurePsi: 32, lastPressurePsi: 32 },
      { position: 'RL', brand: 'Yokohama', model: 'BluEarth-GT', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 5.8, targetPressurePsi: 30, lastPressurePsi: 30 },
      { position: 'RR', brand: 'Yokohama', model: 'BluEarth-GT', sizeSpec: '195/55 R16', initialTreadMm: 8.0, currentTreadMm: 5.7, targetPressurePsi: 30, lastPressurePsi: 29 },
    ],
  },
];

async function run() {
  await connectDatabase();
  const users = await User.find({ isActive: true }).sort({ createdAt: 1 });
  if (users.length === 0) {
    console.error('No user found in database. Register a user in the app first.');
    process.exit(1);
  }

  for (const user of users) {
    let createdCount = 0;
    for (const spec of VEHICLES_TO_SEED) {
    const existing = await Vehicle.findOne({
      userId: user._id,
      plate: spec.plate,
      isArchived: false,
    });
    if (existing) {
      const logCount = await PressureLog.countDocuments({
        vehicleId: existing._id,
      });
      if (logCount > 0) {
        console.log(`Skipping existing vehicle ${spec.name} (${spec.plate})`);
        continue;
      }
      await Tyre.deleteMany({ vehicleId: existing._id });
      await TreadRecord.deleteMany({ vehicleId: existing._id });
      await MaintenanceLog.deleteMany({ vehicleId: existing._id });
      await Vehicle.deleteOne({ _id: existing._id });
    }

    const { tyres, ...vehicleData } = spec;
    const vehicle = await Vehicle.create({
      ...vehicleData,
      userId: user._id,
    });

    const createdTyres = [];
    for (const t of tyres) {
      const tyre = await Tyre.create({
        ...t,
        userId: user._id,
        vehicleId: vehicle._id,
        installedAt: new Date(Date.now() - 180 * 24 * 60 * 60 * 1000),
        installedOdometerKm: Math.max(0, vehicle.odometerKm - 10000),
        lastRotatedKm: Math.max(0, vehicle.odometerKm - 6000),
        lastRotatedAt: new Date(Date.now() - 90 * 24 * 60 * 60 * 1000),
        lastCheckedAt: new Date(),
      });
      createdTyres.push(tyre);

      const deviationPct = Number(
        (
          ((t.lastPressurePsi - t.targetPressurePsi) / t.targetPressurePsi) *
          100
        ).toFixed(1),
      );
      await PressureLog.create({
        userId: user._id,
        vehicleId: vehicle._id,
        tyreId: tyre._id,
        pressurePsi: t.lastPressurePsi,
        pressureValue: t.lastPressurePsi,
        measurementUnit: 'PSI',
        targetPsiSnapshot: t.targetPressurePsi,
        deviationPct,
        odometerKm: vehicle.odometerKm,
        status: deviationPct <= -15 ? 'critical' : deviationPct <= -8 ? 'caution' : 'safe',
        source: 'manual',
        recordedAt: new Date(Date.now() - 2 * 24 * 60 * 60 * 1000),
      });

      await TreadRecord.create({
        userId: user._id,
        vehicleId: vehicle._id,
        tyreId: tyre._id,
        treadDepthMm: t.currentTreadMm,
        wearPercentage: Number(
          (
            ((t.initialTreadMm - t.currentTreadMm) /
              (t.initialTreadMm - 1.6)) *
            100
          ).toFixed(1),
        ),
        odometerKm: vehicle.odometerKm,
        inspectionDate: new Date(Date.now() - 5 * 24 * 60 * 60 * 1000),
      });
    }

    await MaintenanceLog.create({
      userId: user._id,
      vehicleId: vehicle._id,
      type: 'rotation',
      tyreIds: createdTyres.slice(0, 4).map((x) => x._id),
      odometerKm: Math.max(0, vehicle.odometerKm - 6000),
      cost: 800,
      serviceCenter: 'TyreTrack Care Hub',
      performedAt: new Date(Date.now() - 90 * 24 * 60 * 60 * 1000),
      notes: 'Routine 4-wheel rotation & valve check',
    });

      createdCount += 1;
      console.log(`Seeded vehicle: ${vehicle.name} (${vehicle.plate}) with ${createdTyres.length} tyres for ${user.email}`);
    }

    console.log(`Done! Added ${createdCount} vehicle(s) for ${user.email}.`);
  }
  await disconnectDatabase();
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});
