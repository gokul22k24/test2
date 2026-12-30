import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tyretrack/app.dart';
import 'package:tyretrack/constants/unit_formatter.dart';
import 'package:tyretrack/constants/validators.dart';
import 'package:tyretrack/routing/app_router.dart';
import 'package:tyretrack/routing/app_routes.dart';
import 'package:tyretrack/models/api_response.dart';
import 'package:tyretrack/models/app_exception.dart';
import 'package:tyretrack/models/dashboard_models.dart';
import 'package:tyretrack/models/fleet_ops_models.dart';
import 'package:tyretrack/models/telemetry_models.dart';
import 'package:tyretrack/models/tyre_model.dart';
import 'package:tyretrack/models/user_model.dart';
import 'package:tyretrack/models/vehicle_model.dart';
import 'package:tyretrack/providers/core_providers.dart';
import 'package:tyretrack/repositories/auth_repository.dart';
import 'package:tyretrack/repositories/dashboard_repository.dart';
import 'package:tyretrack/repositories/maintenance_repository.dart';
import 'package:tyretrack/screens/inspections/ai_analysis_result_screen.dart';
import 'package:tyretrack/services/api_client.dart';
import 'package:tyretrack/services/error_handler.dart';
import 'package:tyretrack/services/responsive.dart';
import 'package:tyretrack/services/secure_storage_service.dart';
import 'package:tyretrack/themes/app_theme.dart';
import 'package:tyretrack/widgets/dashboard/tyre_health_card.dart';
import 'package:tyretrack/widgets/dashboard/vehicle_tyre_diagram.dart';

class _FakeMaintenanceRepository extends MaintenanceRepository {
  _FakeMaintenanceRepository()
      : super(ApiClient(secureStorage: SecureStorageService()));

  @override
  Future<ApiResponse<List<MaintenanceItem>>> fetchLogs(
    String vehicleId, {
    String? type,
    String? tyreId,
    DateTime? from,
    DateTime? to,
    int limit = 50,
  }) async =>
      const ApiResponse(success: true, data: []);
}

class _FakeDashboardRepository extends DashboardRepository {
  _FakeDashboardRepository()
      : super(ApiClient(secureStorage: SecureStorageService()));

  @override
  Future<List<VehicleModel>> fetchVehicles() async => const [
        VehicleModel(
          id: 'v1',
          name: 'Daily Sedan',
          make: 'Honda',
          model: 'Civic',
          year: 2023,
          plate: 'TN37AB1234',
          odometerKm: 24500,
          recommendedFrontPsi: 33,
          recommendedRearPsi: 32,
          healthScore: 86,
          activeTyreCount: 4,
          tyresNeedingAttention: 1,
          isPrimary: true,
        ),
        VehicleModel(
          id: 'v2',
          name: 'Weekend SUV',
          make: 'Toyota',
          model: 'Fortuner',
          year: 2024,
          plate: 'TN37XY9999',
          odometerKm: 12000,
          recommendedFrontPsi: 36,
          recommendedRearPsi: 35,
          healthScore: 95,
          activeTyreCount: 4,
          tyresNeedingAttention: 0,
        ),
      ];

  @override
  Future<List<TyreModel>> fetchVehicleTyres(String vehicleId) async {
    if (vehicleId == 'v2') {
      return [
        TyreModel(
          id: 't5',
          vehicleId: 'v2',
          position: 'FL',
          brand: 'Bridgestone',
          model: 'Dueler',
          sizeSpec: '265/60 R18',
          currentPressurePsi: 36,
          targetPressurePsi: 36,
          currentTreadMm: 7.5,
          lastCheckedAt: DateTime.now(),
        ),
      ];
    }
    return [
      TyreModel(
        id: 't1',
        vehicleId: 'v1',
        position: 'FL',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 33,
        targetPressurePsi: 33,
        currentTreadMm: 6.2,
        lastCheckedAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      const TyreModel(
        id: 't2',
        vehicleId: 'v1',
        position: 'FR',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 29,
        targetPressurePsi: 33,
        currentTreadMm: 4.5,
      ),
      const TyreModel(
        id: 't3',
        vehicleId: 'v1',
        position: 'RL',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 32,
        targetPressurePsi: 32,
        currentTreadMm: 5.8,
      ),
      const TyreModel(
        id: 't4',
        vehicleId: 'v1',
        position: 'RR',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 32,
        targetPressurePsi: 32,
        currentTreadMm: 5.6,
      ),
    ];
  }

  @override
  Future<VehicleAnalytics?> fetchVehicleAnalytics(String vehicleId) async =>
      vehicleId == 'v2'
          ? const VehicleAnalytics(
              vehicleId: 'v2',
              healthScore: 95,
              activeTyreCount: 4,
              averageTreadMm: 7.5,
              minEstimatedRemainingKm: 42000,
              totalSpend: 1500,
            )
          : const VehicleAnalytics(
              vehicleId: 'v1',
              healthScore: 86,
              activeTyreCount: 4,
              averageTreadMm: 5.5,
              minEstimatedRemainingKm: 24000,
              totalSpend: 4800,
            );

  @override
  Future<List<ReminderItem>> fetchReminders(String vehicleId) async =>
      vehicleId == 'v2'
          ? [
              ReminderItem(
                id: 'r2',
                vehicleId: 'v2',
                type: 'alignment',
                title: 'SUV alignment check',
                status: 'upcoming',
                dueOdometerKm: 20000,
              ),
            ]
          : [
              ReminderItem(
                id: 'r1',
                vehicleId: 'v1',
                type: 'rotation',
                title: 'Rotate tyres soon',
                status: 'due',
                dueOdometerKm: 30000,
              ),
            ];

  @override
  Future<List<AlertItem>> fetchAlerts(String vehicleId) async =>
      vehicleId == 'v2'
          ? []
          : [
              AlertItem(
                id: 'a1',
                vehicleId: 'v1',
                source: 'pressure',
                severity: 'warning',
                title: 'FR pressure slightly low',
                message: '29.0 PSI vs 33 PSI target',
                status: 'active',
                createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
              ),
            ];

  @override
  Future<List<MaintenanceItem>> fetchMaintenance(String vehicleId) async =>
      vehicleId == 'v2'
          ? []
          : [
              MaintenanceItem(
                id: 'm1',
                vehicleId: 'v1',
                type: 'alignment',
                odometerKm: 20000,
                performedAt: DateTime.now().subtract(const Duration(days: 10)),
                serviceCenter: 'Apex Tyres',
              ),
            ];
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({required this.hasToken, this.sessionUser})
      : super(
          apiClient: ApiClient(secureStorage: SecureStorageService()),
          secureStorage: SecureStorageService(),
        );

  final bool hasToken;
  final UserModel? sessionUser;

  @override
  Future<bool> hasStoredSession() async => hasToken;

  @override
  Future<ApiResponse<UserModel>> getCurrentUser() async {
    return ApiResponse<UserModel>(success: true, data: sessionUser);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Responsive breakpoints', () {
    test('classifies compact, medium, and expanded Android widths', () {
      expect(Responsive.sizeClassForWidth(360), ScreenSizeClass.compact);
      expect(Responsive.sizeClassForWidth(599), ScreenSizeClass.compact);
      expect(Responsive.sizeClassForWidth(600), ScreenSizeClass.medium);
      expect(Responsive.sizeClassForWidth(839), ScreenSizeClass.medium);
      expect(Responsive.sizeClassForWidth(840), ScreenSizeClass.expanded);
    });
  });

  group('ErrorHandler', () {
    test('maps timeout errors to AppErrorType.timeout', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/api/v1/vehicles'),
        type: DioExceptionType.receiveTimeout,
      );
      final mapped = ErrorHandler.map(err);
      expect(mapped.type, AppErrorType.timeout);
      expect(mapped.isRecoverable, isTrue);
    });

    test('extracts backend error envelope message and code', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/api/v1/auth/login'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/auth/login'),
          statusCode: 401,
          data: {
            'success': false,
            'error': {
              'code': 'INVALID_CREDENTIALS',
              'message': 'Email or password is incorrect.',
            },
          },
        ),
      );
      final mapped = ErrorHandler.map(err);
      expect(mapped.type, AppErrorType.unauthorized);
      expect(mapped.code, 'INVALID_CREDENTIALS');
      expect(mapped.message, 'Email or password is incorrect.');
    });
  });

  group('TyreModel healthStatus', () {
    test('computes optimal, caution, and critical states', () {
      const optimal = TyreModel(
        id: '1',
        vehicleId: 'v1',
        position: 'FL',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 33,
        targetPressurePsi: 33,
        currentTreadMm: 6.2,
      );
      const caution = TyreModel(
        id: '2',
        vehicleId: 'v1',
        position: 'FR',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 29,
        targetPressurePsi: 33,
        currentTreadMm: 4.5,
      );
      const critical = TyreModel(
        id: '3',
        vehicleId: 'v1',
        position: 'RL',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 32,
        targetPressurePsi: 33,
        currentTreadMm: 1.5,
      );

      expect(optimal.healthStatus, TyreHealthStatus.optimal);
      expect(caution.healthStatus, TyreHealthStatus.caution);
      expect(critical.healthStatus, TyreHealthStatus.critical);

      const missingPressure = TyreModel(
        id: '4',
        vehicleId: 'v1',
        position: 'RR',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 0,
        targetPressurePsi: 32,
        currentTreadMm: 4.8,
      );
      expect(missingPressure.hasPressureReading, isFalse);
      expect(missingPressure.healthStatus, TyreHealthStatus.inspectionRequired);
      expect(missingPressure.healthLabel, 'Inspection Required');
      expect(missingPressure.wearPercent, closeTo(50.0, 0.1));
    });
  });

  group('Validators', () {
    test('validates email, strong password, confirmation, and reset token', () {
      expect(Validators.email('bad'), isNotNull);
      expect(Validators.email('driver@tyretrack.app'), isNull);
      expect(Validators.strongPassword('short'), isNotNull);
      expect(Validators.strongPassword('onlyletters'), isNotNull);
      expect(Validators.strongPassword('Secure123'), isNull);
      expect(Validators.confirmPassword('diff', 'Secure123'), isNotNull);
      expect(Validators.confirmPassword('Secure123', 'Secure123'), isNull);
      expect(Validators.resetToken('tiny'), isNotNull);
      expect(Validators.resetToken('a' * 32), isNull);
    });
  });

  group('UnitFormatter', () {
    test('formats PSI/bar, km/mi, and tread conditions', () {
      expect(UnitFormatter.pressure(33, unit: 'PSI', decimals: 0), '33 PSI');
      expect(UnitFormatter.pressure(33, unit: 'bar'), contains('bar'));
      expect(UnitFormatter.distance(24500, unit: 'km'), '24,500 km');
      expect(UnitFormatter.treadConditionLabel(6.0), 'Healthy');
      expect(UnitFormatter.treadConditionLabel(2.5), 'Worn');
      expect(UnitFormatter.treadConditionLabel(1.5), 'Critical');
    });
  });

  testWidgets('Auto-login restores valid session to live Dashboard and switches theme',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(),
          ),
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              hasToken: true,
              sessionUser: const UserModel(
                id: 'u1',
                name: 'Alex Driver',
                email: 'alex@tyretrack.app',
              ),
            ),
          ),
        ],
        child: const TyreTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TyreTrack', findRichText: true), findsOneWidget);
    expect(find.text('Alex Driver'), findsOneWidget);
    expect(find.text('Daily Sedan'), findsOneWidget);
    expect(find.text('OVERALL TYRE HEALTH'), findsOneWidget);
    expect(find.text('Tyre Overview'), findsOneWidget);
    expect(find.text('Pressure Monitoring'), findsOneWidget);
    expect(find.text('Tread Monitoring'), findsOneWidget);
    expect(find.text('Maintenance Reminders'), findsOneWidget);
    expect(find.text('Recent Activities'), findsOneWidget);
    expect(find.text('Rotate tyres soon'), findsOneWidget);

    // Toggle theme via AppBar action
    await tester.tap(find.byTooltip('Switch to dark theme'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to light theme'), findsOneWidget);

    // Navigate to Settings screen and verify authenticated account + logout button
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Theme Mode'), findsOneWidget);
    expect(find.text('Pressure Unit'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('Switches all 5 navigation tabs and blocks unauthorized routes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'tt_onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        dashboardRepositoryProvider.overrideWithValue(
          _FakeDashboardRepository(),
        ),
        maintenanceRepositoryProvider.overrideWithValue(
          _FakeMaintenanceRepository(),
        ),
        authRepositoryProvider.overrideWithValue(
          _FakeAuthRepository(
            hasToken: true,
            sessionUser: const UserModel(
              id: 'u1',
              name: 'Alex Driver',
              email: 'alex@tyretrack.app',
              isVerified: true,
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TyreTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify all 5 primary navigation labels exist
    for (final label in const [
      'Home',
      'Vehicles',
      'Tyre Health',
      'Maintenance',
      'Profile',
    ]) {
      expect(find.text(label), findsWidgets);
    }

    // Switch through tabs
    await tester.tap(find.text('Vehicles').first);
    await tester.pumpAndSettle();
    expect(find.text('Vehicles (2)'), findsOneWidget);
    expect(find.text('PRIMARY'), findsOneWidget);
    expect(find.text('Set Primary'), findsOneWidget);
    expect(find.text('1 tyre needs attention'), findsOneWidget);
    expect(find.text('Register Another Vehicle'), findsOneWidget);
    expect(find.text('Edit'), findsWidgets);
    expect(find.text('Delete'), findsWidgets);

    // Switch to Weekend SUV and confirm Dashboard updates with isolated data
    await tester.tap(find.text('Weekend SUV'));
    await tester.pumpAndSettle();
    expect(find.text('Weekend SUV'), findsWidgets);
    expect(find.text('SUV alignment check'), findsOneWidget);
    expect(find.text('Rotate tyres soon'), findsNothing);

    // Return to Vehicles tab and open form
    await tester.tap(find.text('Vehicles').first);
    await tester.pumpAndSettle();

    // Open Vehicle Registration form and verify fuel/type/photo fields
    await tester.ensureVisible(find.text('Register Another Vehicle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register Another Vehicle'));
    await tester.pumpAndSettle();
    expect(find.text('Vehicle Photo'), findsOneWidget);
    expect(find.text('Fuel type'), findsOneWidget);
    expect(find.text('Vehicle type'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tyre Health').first);
    await tester.pumpAndSettle();
    expect(find.text('Health Monitoring Tools'), findsOneWidget);
    expect(find.text('Pressure'), findsWidgets);
    expect(find.text('Tread Depth'), findsWidgets);
    expect(find.text('Log Check'), findsWidgets);
    expect(find.text('Not Registered'), findsWidgets);
    expect(find.text('Spare Tyres'), findsOneWidget);
    expect(find.text('Add Spare Tyre'), findsOneWidget);
    expect(find.text('Show Retired / Replaced Tyres'), findsOneWidget);

    // Open Tyre Registration form and verify fields
    await tester.tap(find.text('Add Tyre'));
    await tester.pumpAndSettle();
    expect(find.text('Register Tyre'), findsWidgets);
    expect(find.text('Serial number'), findsOneWidget);
    expect(find.text('Expected lifespan (km)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Maintenance').first);
    await tester.pumpAndSettle();
    expect(find.text('No Maintenance Records'), findsOneWidget);

    await tester.tap(find.text('Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('VERIFIED ACCOUNT'), findsOneWidget);
  });

  testWidgets('Redirects unauthenticated users away from protected routes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'tt_onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(
          _FakeAuthRepository(hasToken: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TyreTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Attempt direct navigation to protected route while signed out
    container.read(appRouterProvider).go(AppRoutes.vehicles);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Routes new users through 4 onboarding screens to Registration',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(hasToken: false),
          ),
        ],
        child: const TyreTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Screen 1 – Smart Tyre Monitoring
    expect(find.text('SMART TYRE MONITORING'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Screen 2 – AI Tyre Analysis
    expect(find.text('AI TYRE ANALYSIS'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Screen 3 – Smart Maintenance
    expect(find.text('SMART MAINTENANCE'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Screen 4 – Journey Safety
    expect(find.text('JOURNEY SAFETY'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Start monitoring your tyres'), findsOneWidget);
    expect(prefs.getBool('tt_onboarding_completed'), isTrue);
  });

  testWidgets('Validators cover phone number and auth inputs', (tester) async {
    expect(Validators.phoneNumber(''), isNotNull);
    expect(Validators.phoneNumber('abc'), isNotNull);
    expect(Validators.phoneNumber('+91 98765 43210'), isNull);
  });

  testWidgets('TyreHealthCard shows Not recorded for missing readings',
      (tester) async {
    const missing = TyreModel(
      id: 'm1',
      vehicleId: 'v1',
      position: 'RR',
      brand: 'Michelin',
      model: 'Primacy 4',
      sizeSpec: '205/55 R16',
      currentPressurePsi: 0,
      targetPressurePsi: 32,
      currentTreadMm: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: TyreHealthCard(
              position: 'RR',
              positionLabel: 'Rear Right',
              pressureUnit: 'PSI',
              tyre: missing,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Inspection Required'), findsOneWidget);
    expect(find.text('Not recorded'), findsOneWidget);
    expect(find.text('Not measured'), findsOneWidget);
    expect(find.text('Last check: Never'), findsOneWidget);
  });

  testWidgets('VehicleTyreDiagramCard displays 4 wheels + spare and selects tyre',
      (tester) async {
    TyreModel? opened;
    var rotateTapped = false;

    const tyres = [
      TyreModel(
        id: 't1',
        vehicleId: 'v1',
        position: 'FL',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 33,
        targetPressurePsi: 33,
        currentTreadMm: 6.2,
      ),
      TyreModel(
        id: 't2',
        vehicleId: 'v1',
        position: 'FR',
        brand: 'Michelin',
        model: 'Primacy 4',
        sizeSpec: '205/55 R16',
        currentPressurePsi: 27,
        targetPressurePsi: 33,
        currentTreadMm: 2.8,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: VehicleTyreDiagramCard(
              tyres: tyres,
              pressureUnit: 'PSI',
              onTyreOpen: (t) => opened = t,
              onRotatePressed: () => rotateTapped = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Interactive Vehicle Map'), findsOneWidget);
    expect(find.text('+ SPARE'), findsOneWidget);

    await tester.tap(find.text('FR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(opened?.id, 't2');

    await tester.tap(find.text('Rotate'));
    await tester.pumpAndSettle();
    expect(rotateTapped, isTrue);
  });

  testWidgets('Routes returning users to Login and opens Forgot Password',
      (tester) async {
    SharedPreferences.setMockInitialValues({'tt_onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(hasToken: false),
          ),
        ],
        child: const TyreTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Remember session'), findsOneWidget);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);
  });

  testWidgets('Registration screen shows mobile number and Terms acceptance',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(hasToken: false),
          ),
        ],
        child: const TyreTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Skip onboarding directly to Registration
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
  });

  test('UnitFormatter converts PSI, bar, and kPa accurately', () {
    expect(UnitFormatter.toPsi(33, unit: 'PSI'), closeTo(33.0, 0.01));
    expect(UnitFormatter.toPsi(2.2, unit: 'bar'), closeTo(31.91, 0.2));
    expect(UnitFormatter.toPsi(227.5, unit: 'kPa'), closeTo(33.0, 0.2));
    expect(UnitFormatter.pressure(33.0, unit: 'kPa'), contains('kPa'));
  });

  testWidgets(
      'AiAnalysisResultScreen renders critical safety warning and disclaimer',
      (tester) async {
    final result = AiAnalysisResult(
      id: 'ai1',
      tyreId: 't1',
      imageUrl: '',
      treadObservation: 'Possible damage',
      treadCondition: 'severe_wear',
      wearPattern: 'uneven',
      confidenceScore: 0.87,
      status: 'completed',
      analysisDate: DateTime(2026, 12, 24),
      isCriticalSafetyRisk: true,
      safetyWarning:
          'Potential sidewall bulge detected. Avoid unnecessary driving and seek professional inspection.',
      recommendations: const [
        'Avoid highway speeds until a technician inspects the sidewall.',
      ],
      disclaimer:
          'AI analysis is an assistance feature; uncalibrated photos cannot measure exact tread depth in mm.',
      detectedDamage: const [
        AiDamageFinding(
          type: 'bulges_deformation',
          confidence: 0.87,
          severity: 'critical',
          bbox: [0.2, 0.3, 0.4, 0.25],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: AiAnalysisResultScreen(result: result),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Critical Safety Warning'), findsOneWidget);
    expect(find.text('Possible damage'), findsOneWidget);
    expect(find.text('Bulges / Deformation'), findsOneWidget);
    expect(
      find.textContaining('cannot measure exact tread depth in mm'),
      findsOneWidget,
    );
  });

  test('FleetOps models parse rotation, replacement, and analytics payloads', () {
    final rotation = RotationScheduleModel.fromJson({
      'vehicleId': 'v1',
      'currentOdometerKm': 18500,
      'lastRotationKm': 10000,
      'kmDrivenSinceRotation': 8500,
      'intervalKm': 10000,
      'intervalDays': 180,
      'nextDueKm': 20000,
      'kmRemaining': 1500,
      'daysRemaining': 20,
      'status': 'due_soon',
      'drivetrainType': 'awd',
      'recommendation': {
        'pattern': 'x_pattern',
        'label': 'X-Pattern (Recommended for AWD)',
        'reason': 'AWD drivetrain',
        'suggestedPositionMap': {'FL': 'RR', 'FR': 'RL'},
      },
    });
    expect(rotation.recommendation.pattern, 'x_pattern');
    expect(rotation.recommendation.suggestedPositionMap['FL'], 'RR');

    final analytics = VehicleAnalyticsModel.fromJson({
      'vehicleId': 'v1',
      'period': 'monthly',
      'healthScore': 91,
      'activeTyreCount': 4,
      'averageTreadMm': 6.1,
      'averagePressurePsi': 33.2,
      'totalDistanceTravelledKm': 18500,
      'totalMaintenanceSpend': 2400,
      'totalSpend': 2400,
      'completedRotationsCount': 2,
      'expenseByCategory': [
        {'category': 'rotation', 'totalCost': 900},
        {'category': 'alignment', 'totalCost': 1500},
      ],
    });
    expect(analytics.healthScore, 91);
    expect(analytics.expenseByCategory.length, 2);
  });
}
