import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/studyverse_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../../settings/utils/display_name_resolver.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  static const BorderRadius _drawerBorderRadius = BorderRadius.only(
    topRight: Radius.circular(24),
    bottomRight: Radius.circular(24),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final drawerBackgroundColor =
        isDark
            ? colorScheme.primary.withValues(alpha: 0.94)
            : colorScheme.surface.withValues(alpha: 0.98);
    final settings = ref.watch(settingsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final displayName = DisplayNameResolver.resolve(
      settings: settings,
      currentUser: currentUser,
    );
    final email = currentUser?.email;

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: _drawerBorderRadius),
      clipBehavior: Clip.antiAlias,
      child: ClipRRect(
        borderRadius: _drawerBorderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: drawerBackgroundColor,
              borderRadius: _drawerBorderRadius,
              border: Border.all(
                color: colorScheme.onSurface.withValues(alpha: 0.12),
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  StudyVerseAvatar(
                    radius: 28,
                    avatarBytes: settings.avatarBytes,
                    label: displayName,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (email != null && email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _tile(
                    context,
                    icon: Icons.folder,
                    title: 'My Collections',
                    route: '/collections',
                  ),
                  _tile(
                    context,
                    icon: Icons.person,
                    title: 'Profile',
                    route: '/profile',
                  ),
                  _tile(
                    context,
                    icon: Icons.timer,
                    title: 'Focus Mode',
                    route: '/focus',
                  ),
                  _tile(
                    context,
                    icon: Icons.info_outline,
                    title: 'About',
                    route: '/about',
                  ),
                  _tile(
                    context,
                    icon: Icons.settings,
                    title: 'Settings',
                    route: '/settings',
                  ),
                  const Spacer(),
                  if (currentUser == null) ...[
                    _tile(
                      context,
                      icon: Icons.login,
                      title: 'Sign In',
                      route: '/sign-in',
                    ),
                  ] else ...[
                    ListTile(
                      leading: Icon(
                        Icons.logout,
                        color: colorScheme.onSurface,
                      ),
                      title: Text(
                        'Sign Out',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                      onTap: () async {
                        Navigator.pop(context);
                        try {
                          await ref.read(signOutProvider.future);
                          if (context.mounted) {
                            context.push('/sign-in');
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Sign out failed: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      leading: Icon(icon, color: colorScheme.onSurface),
      title: Text(
        title,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      onTap: () {
        Navigator.pop(context);
        context.push(route);
      },
    );
  }
}
