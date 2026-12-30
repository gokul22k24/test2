import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/api_config.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/responsive_layout.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final units = ref.watch(unitPreferencesProvider);
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Appearance', style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Theme Mode', style: context.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.md),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_outlined),
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined),
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined),
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (selected) {
                          ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(selected.first);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Units', style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pressure Unit',
                            style: context.textTheme.titleSmall,
                          ),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'PSI', label: Text('PSI')),
                              ButtonSegment(value: 'bar', label: Text('bar')),
                              ButtonSegment(value: 'kPa', label: Text('kPa')),
                            ],
                            selected: {units.pressureUnit},
                            onSelectionChanged: (selected) {
                              ref
                                  .read(unitPreferencesProvider.notifier)
                                  .setPressureUnit(selected.first);
                            },
                          ),
                        ],
                      ),
                      const Divider(height: AppSpacing.xxl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Distance Unit',
                            style: context.textTheme.titleSmall,
                          ),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'km', label: Text('km')),
                              ButtonSegment(value: 'mi', label: Text('mi')),
                            ],
                            selected: {units.distanceUnit},
                            onSelectionChanged: (selected) {
                              ref
                                  .read(unitPreferencesProvider.notifier)
                                  .setDistanceUnit(selected.first);
                            },
                          ),
                        ],
                      ),
                      const Divider(height: AppSpacing.xxl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Regional Tread Limit',
                                  style: context.textTheme.titleSmall,
                                ),
                                Text(
                                  'Minimum legal/safety tread depth',
                                  style: context.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SegmentedButton<double>(
                            segments: const [
                              ButtonSegment(value: 1.6, label: Text('1.6 mm')),
                              ButtonSegment(value: 2.0, label: Text('2.0 mm')),
                              ButtonSegment(value: 3.0, label: Text('3.0 mm')),
                            ],
                            selected: {units.regionalMinTreadMm},
                            onSelectionChanged: (selected) {
                              ref
                                  .read(unitPreferencesProvider.notifier)
                                  .setRegionalMinTreadMm(selected.first);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Environment', style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    children: [
                      _InfoRow(
                        label: 'App Version',
                        value: AppConstants.appVersion,
                      ),
                      const Divider(height: AppSpacing.xl),
                      _InfoRow(
                        label: 'Environment',
                        value: ApiConfig.environment.name.toUpperCase(),
                      ),
                      const Divider(height: AppSpacing.xl),
                      _InfoRow(
                        label: 'API Base URL',
                        value: ApiConfig.baseUrl,
                      ),
                      const Divider(height: AppSpacing.xl),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.wifi_tethering_rounded,
                          color: AppColors.green500,
                        ),
                        title: const Text('API Configuration & Status'),
                        subtitle: const Text(
                            'Check backend, MongoDB, Cloudinary, FCM & AI status'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppRoutes.apiConfig),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Account', style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (auth.isAuthenticated && auth.user != null) ...[
                        _InfoRow(label: 'Signed in as', value: auth.user!.name),
                        const SizedBox(height: AppSpacing.xs),
                        _InfoRow(label: 'Email', value: auth.user!.email),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: 'Log Out',
                          icon: Icons.logout_rounded,
                          variant: AppButtonVariant.danger,
                          fullWidth: true,
                          onPressed: () async {
                            final confirmed = await AppDialog.confirm(
                              context,
                              title: 'Log out of TyreTrack?',
                              message:
                                  'Your local tokens will be securely cleared from this device.',
                              confirmLabel: 'Log Out',
                              isDestructive: true,
                              icon: Icons.logout_rounded,
                            );
                            if (!confirmed || !context.mounted) return;
                            await ref.read(authProvider.notifier).logout();
                            if (context.mounted) context.go(AppRoutes.login);
                          },
                        ),
                      ] else ...[
                        Text(
                          'Sign in to back up vehicles, AI scans, and sync reminders across devices.',
                          style: context.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: 'Sign In / Create Account',
                          icon: Icons.login_rounded,
                          variant: AppButtonVariant.accent,
                          fullWidth: true,
                          onPressed: () => context.push(AppRoutes.login),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: context.textTheme.bodyMedium),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
