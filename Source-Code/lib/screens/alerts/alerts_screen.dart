import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../models/fleet_ops_models.dart';
import '../../providers/core_providers.dart';
import '../../routing/app_routes.dart';
import '../../services/error_handler.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/status_badge.dart';

/// Complete Notification Center connected to MongoDB/FCM backend records.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  String _selectedType = '';
  bool _unreadOnly = false;
  List<NotificationItemModel> _items = const [];
  bool _loading = true;
  String? _error;

  static const _categories = [
    ('', 'All'),
    ('pressure_alert', 'Pressure'),
    ('tread_alert', 'Tread'),
    ('damage_alert', 'Damage'),
    ('rotation_due', 'Rotation'),
    ('alignment_due', 'Alignment'),
    ('replacement_due', 'Replacement'),
    ('maintenance_due', 'Maintenance'),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp =
          await ref.read(fleetOpsRepositoryProvider).fetchNotifications(
                type: _selectedType.isEmpty ? null : _selectedType,
                unreadOnly: _unreadOnly,
              );
      if (mounted) {
        setState(() {
          _items = resp.data ?? const [];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorHandler.map(e).message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(fleetOpsRepositoryProvider).markAllNotificationsRead();
      await _load();
      if (mounted) {
        AppSnackBar.show(
          context,
          message: 'All notifications marked as read.',
          severity: SnackSeverity.success,
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: ErrorHandler.map(e).message,
          severity: SnackSeverity.error,
        );
      }
    }
  }

  Future<void> _openNotification(NotificationItemModel n) async {
    if (!n.isRead) {
      await ref
          .read(fleetOpsRepositoryProvider)
          .markNotificationRead(n.id)
          .catchError((_) {});
    }
    if (!mounted) return;
    if (n.actionRoute.isNotEmpty) {
      context.push(n.actionRoute);
    } else if (n.type == 'pressure_alert') {
      context.push(AppRoutes.pressureMonitor);
    } else if (n.type == 'tread_alert') {
      context.push(AppRoutes.treadMonitor);
    } else if (n.type == 'damage_alert') {
      context.push(AppRoutes.aiInspection);
    } else if (n.type == 'rotation_due') {
      context.push(AppRoutes.rotation);
    } else if (n.type == 'alignment_due') {
      context.push(AppRoutes.alignment);
    } else if (n.type == 'replacement_due') {
      context.push(AppRoutes.replacement);
    }
    _load();
  }

  IconData _iconForType(String type) {
    return switch (type) {
      'pressure_alert' => Icons.speed_rounded,
      'tread_alert' => Icons.straighten_rounded,
      'damage_alert' => Icons.warning_amber_rounded,
      'rotation_due' => Icons.sync_rounded,
      'alignment_due' => Icons.build_circle_outlined,
      'replacement_due' => Icons.tire_repair_outlined,
      _ => Icons.notifications_active_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _items.where((i) => !i.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            unreadCount > 0 ? 'Notifications ($unreadCount)' : 'Notifications'),
        actions: [
          if (_items.any((i) => !i.isRead))
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Unread'),
                    selected: _unreadOnly,
                    onSelected: (v) {
                      setState(() => _unreadOnly = v);
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  for (final cat in _categories) ...[
                    ChoiceChip(
                      label: Text(cat.$2),
                      selected: _selectedType == cat.$1,
                      onSelected: (_) {
                        setState(() => _selectedType = cat.$1);
                        _load();
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? AppErrorView(message: _error!, onRetry: _load)
                      : _items.isEmpty
                          ? const ResponsiveContainer(
                              child: AppEmptyState(
                                icon: Icons.notifications_none_rounded,
                                title: 'All Clear',
                                message:
                                    'No notifications match this filter. Real alerts from pressure, tread, AI scans, and maintenance schedules appear here.',
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                itemCount: _items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: AppSpacing.sm),
                                itemBuilder: (context, index) {
                                  final n = _items[index];
                                  final tone = switch (n.severity) {
                                    'critical' => BadgeTone.critical,
                                    'warning' => BadgeTone.caution,
                                    _ => BadgeTone.info,
                                  };
                                  return AppCard(
                                    onTap: () => _openNotification(n),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: n.isRead
                                              ? AppColors.slate200
                                              : AppColors.green100,
                                          child: Icon(
                                            _iconForType(n.type),
                                            color: n.isRead
                                                ? AppColors.slate500
                                                : AppColors.green700,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      n.title,
                                                      style: context.textTheme
                                                          .titleSmall
                                                          ?.copyWith(
                                                        fontWeight: n.isRead
                                                            ? FontWeight.w500
                                                            : FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  if (!n.isRead)
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration:
                                                          const BoxDecoration(
                                                        color:
                                                            AppColors.green500,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                n.description,
                                                style:
                                                    context.textTheme.bodySmall,
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  StatusBadge(
                                                    label: n.severity
                                                        .toUpperCase(),
                                                    tone: tone,
                                                    compact: true,
                                                  ),
                                                  Text(
                                                    DateFormat.yMMMd()
                                                        .add_jm()
                                                        .format(n.timestamp),
                                                    style: context
                                                        .textTheme.labelSmall,
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 20,
                                          ),
                                          onPressed: () async {
                                            await ref
                                                .read(
                                                    fleetOpsRepositoryProvider)
                                                .deleteNotification(n.id);
                                            _load();
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
