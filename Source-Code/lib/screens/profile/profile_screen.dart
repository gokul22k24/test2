import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routing/app_routes.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Complete User Profile & Account Management screen with profile editing,
/// avatar upload, password change, vehicle summary, logout, and account deletion.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phoneNumber);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Personal Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameCtrl, label: 'Full Name'),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: phoneCtrl,
              label: 'Mobile Number',
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      try {
        await ref.read(fleetOpsRepositoryProvider).updateProfile({
          'name': nameCtrl.text.trim(),
          if (phoneCtrl.text.trim().isNotEmpty)
            'phoneNumber': phoneCtrl.text.trim(),
        });
        await ref.read(authProvider.notifier).refreshUser();
        if (context.mounted) {
          AppSnackBar.show(
            context,
            message: 'Profile updated.',
            severity: SnackSeverity.success,
          );
        }
      } catch (e) {
        if (context.mounted) {
          AppSnackBar.show(
            context,
            message: ErrorHandler.map(e).message,
            severity: SnackSeverity.error,
          );
        }
      }
    }
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: currentCtrl,
              label: 'Current Password',
              obscureText: true,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: newCtrl,
              label: 'New Password (min 8 chars)',
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      try {
        await ref.read(fleetOpsRepositoryProvider).changePassword(
              currentPassword: currentCtrl.text,
              newPassword: newCtrl.text,
            );
        if (context.mounted) {
          AppSnackBar.show(
            context,
            message: 'Password updated successfully.',
            severity: SnackSeverity.success,
          );
        }
      } catch (e) {
        if (context.mounted) {
          AppSnackBar.show(
            context,
            message: ErrorHandler.map(e).message,
            severity: SnackSeverity.error,
          );
        }
      }
    }
  }

  Future<void> _uploadAvatar(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
    );
    if (picked == null || !context.mounted) return;
    try {
      final bytes = await picked.readAsBytes();
      await ref
          .read(fleetOpsRepositoryProvider)
          .uploadAvatar(bytes, picked.name);
      await ref.read(authProvider.notifier).refreshUser();
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: 'Profile photograph updated.',
          severity: SnackSeverity.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: ErrorHandler.map(e).message,
          severity: SnackSeverity.error,
        );
      }
    }
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await AppDialog.confirm(
      context,
      title: 'Delete TyreTrack Account?',
      message:
          'Your personal details will be anonymized and active sessions revoked immediately.',
      confirmLabel: 'Delete Account',
      isDestructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(fleetOpsRepositoryProvider).deleteAccount();
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go(AppRoutes.login);
    } catch (e) {
      if (context.mounted) {
        AppSnackBar.show(
          context,
          message: ErrorHandler.map(e).message,
          severity: SnackSeverity.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final units = ref.watch(unitPreferencesProvider);
    final vehicles = ref.watch(dashboardProvider).vehicles;
    final user = auth.user;

    final displayName =
        (user?.name.isNotEmpty ?? false) ? user!.name : 'TyreTrack Driver';
    final initials = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'App Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.push(AppRoutes.settings),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppHeroCard(
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => _uploadAvatar(context, ref),
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.navy700,
                          backgroundImage:
                              (user?.profileImageUrl.isNotEmpty ?? false)
                                  ? NetworkImage(user!.profileImageUrl)
                                  : null,
                          child: (user?.profileImageUrl.isEmpty ?? true)
                              ? Text(
                                  initials.isEmpty ? 'T' : initials,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.green400,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: context.textTheme.titleLarge?.copyWith(
                                color: AppColors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (user?.email.isNotEmpty ?? false)
                              Text(
                                user!.email,
                                style: const TextStyle(
                                  color: AppColors.slate300,
                                  fontSize: 13,
                                ),
                              ),
                            if (user?.phoneNumber.isNotEmpty ?? false)
                              Text(
                                user!.phoneNumber,
                                style: const TextStyle(
                                  color: AppColors.slate300,
                                  fontSize: 12,
                                ),
                              ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                StatusBadge(
                                  label: (user?.isVerified ?? false)
                                      ? 'VERIFIED ACCOUNT'
                                      : 'UNVERIFIED EMAIL',
                                  tone: (user?.isVerified ?? false)
                                      ? BadgeTone.optimal
                                      : BadgeTone.caution,
                                  compact: true,
                                ),
                                StatusBadge(
                                  label: '${vehicles.length} VEHICLE(S)',
                                  tone: BadgeTone.info,
                                  compact: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined,
                            color: AppColors.white),
                        onPressed: () => _editProfile(context, ref),
                      ),
                    ],
                  ),
                ),
                if (user?.createdAt != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Member since ${DateFormat.yMMMd().format(user!.createdAt!)}',
                    style: context.textTheme.bodySmall,
                    textAlign: TextAlign.end,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Text('Preferences', style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.dark_mode_outlined,
                          color: AppColors.green500,
                        ),
                        title: const Text('Theme Mode'),
                        subtitle: Text(themeMode.name.toUpperCase()),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppRoutes.settings),
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.speed_rounded,
                          color: AppColors.green500,
                        ),
                        title: const Text('Measurement & Tread Limits'),
                        subtitle: Text(
                          '${units.pressureUnit} • ${units.distanceUnit} • ${units.regionalMinTreadMm.toStringAsFixed(1)} mm',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppRoutes.settings),
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.notifications_outlined,
                          color: AppColors.green500,
                        ),
                        title: const Text('Notification Center'),
                        subtitle:
                            const Text('View alerts, reminders & history'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppRoutes.alerts),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Account Management', style: context.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!(user?.isVerified ?? false) && user != null) ...[
                        AppButton(
                          label: 'Verify Email Address',
                          icon: Icons.mark_email_read_outlined,
                          variant: AppButtonVariant.outlined,
                          fullWidth: true,
                          onPressed: () => context.push(
                            AppRoutes.verifyEmail,
                            extra: {'email': user.email},
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      AppButton(
                        label: 'Change Password',
                        icon: Icons.password_rounded,
                        variant: AppButtonVariant.outlined,
                        fullWidth: true,
                        onPressed: () => _changePassword(context, ref),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Update Profile Photo',
                        icon: Icons.photo_camera_outlined,
                        variant: AppButtonVariant.outlined,
                        fullWidth: true,
                        onPressed: () => _uploadAvatar(context, ref),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Log Out',
                        icon: Icons.logout_rounded,
                        variant: AppButtonVariant.danger,
                        fullWidth: true,
                        onPressed: () async {
                          final ok = await AppDialog.confirm(
                            context,
                            title: 'Log out of TyreTrack?',
                            message:
                                'Your secure session tokens will be cleared from this device.',
                            confirmLabel: 'Log Out',
                            isDestructive: true,
                            icon: Icons.logout_rounded,
                          );
                          if (!ok || !context.mounted) return;
                          await ref.read(authProvider.notifier).logout();
                          if (context.mounted) context.go(AppRoutes.login);
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: () => _deleteAccount(context, ref),
                        child: Text(
                          'Delete Account',
                          style: TextStyle(color: context.statusColors.critical),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Text(
                    '${AppConstants.appName} v${AppConstants.appVersion}',
                    style: context.textTheme.labelSmall,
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
