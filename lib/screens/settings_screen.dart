// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/theme_service.dart';
import '../services/locale_service.dart';
import '../services/signature_service.dart';
import '../services/history_service.dart';
import '../config/app_constants.dart';
import '../widgets/fade_slide_transition.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ========== APP BAR ==========
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Text(
                context.tr('settings'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // ========== APPARENCE ==========
                  FadeSlideTransition(
                    child: _SettingsSection(
                      title: context.tr('appearance'),
                      icon: Icons.palette_outlined,
                      children: const [
                        _ThemeSelector(),
                        Divider(height: 1),
                        _LanguageSelector(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ========== DONNÉES ==========
                  FadeSlideTransition(
                    delay: const Duration(milliseconds: 100),
                    child: _SettingsSection(
                      title: context.tr('data'),
                      icon: Icons.folder_outlined,
                      children: [
                        _SettingsTile(
                          icon: Icons.draw_outlined,
                          iconColor: Colors.blue,
                          title: context.tr('saved_signatures'),
                          subtitle: context.tr('signatures_count', {
                            'count': context.watch<SignatureService>().signatures.length.toString()
                          }),
                          onTap: () => Navigator.pushNamed(context, '/saved-signatures'),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.history_rounded,
                          iconColor: Colors.green,
                          title: context.tr('history'),
                          subtitle: context.tr('documents_count', {
                            'count': context.watch<HistoryService>().history.length.toString()
                          }),
                          onTap: () => Navigator.pushNamed(context, '/history'),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.delete_outline_rounded,
                          iconColor: Colors.red,
                          title: context.tr('clear_data'),
                          subtitle: context.tr('delete_all_local_data'),
                          onTap: () => _showClearDataDialog(context),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ========== À PROPOS ==========
                  FadeSlideTransition(
                    delay: const Duration(milliseconds: 200),
                    child: _SettingsSection(
                      title: context.tr('about'),
                      icon: Icons.info_outline_rounded,
                      children: [
                        _SettingsTile(
                          icon: Icons.star_outline_rounded,
                          iconColor: Colors.orange,
                          title: context.tr('rate_app'),
                          subtitle: context.tr('leave_review_store'),
                          onTap: () => _rateApp(),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.share_outlined,
                          iconColor: Colors.purple,
                          title: context.tr('share_app'),
                          subtitle: context.tr('recommend_to_friends'),
                          onTap: () => _shareApp(),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.privacy_tip_outlined,
                          iconColor: Colors.teal,
                          title: context.tr('privacy_policy'),
                          onTap: () => _openPrivacyPolicy(),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.description_outlined,
                          iconColor: Colors.indigo,
                          title: context.tr('terms_of_use'),
                          onTap: () => _openTerms(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ========== SUPPORT ==========
                  FadeSlideTransition(
                    delay: const Duration(milliseconds: 300),
                    child: _SettingsSection(
                      title: context.tr('support'),
                      icon: Icons.support_agent_outlined,
                      children: [
                        _SettingsTile(
                          icon: Icons.email_outlined,
                          iconColor: Colors.blue,
                          title: context.tr('contact_us'),
                          subtitle: AppConstants.supportEmail,
                          onTap: () => _contactSupport(),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.bug_report_outlined,
                          iconColor: Colors.red,
                          title: context.tr('report_bug'),
                          onTap: () => _reportBug(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ========== VERSION ==========
                  FadeSlideTransition(
                    delay: const Duration(milliseconds: 400),
                    child: Center(
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  theme.colorScheme.primary,
                                  theme.colorScheme.secondary,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.draw_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppConstants.appName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr('version', {'version': AppConstants.appVersion}),
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Made with ❤️',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orange),
            const SizedBox(width: 8),
            Text(context.tr('clear_data')),
          ],
        ),
        content: Text(context.tr('clear_data_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SignatureService>().clearAll();
              context.read<HistoryService>().clearHistory();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr('data_cleared'))),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(context.tr('clear'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _rateApp() {
    // TODO: Implémenter
  }

  void _shareApp() {
    // TODO: Implémenter
  }

  void _openPrivacyPolicy() async {
    // final url = Uri.parse(AppConstants.privacyPolicyUrl);
    // if (await canLaunchUrl(url)) launchUrl(url);
  }

  void _openTerms() async {
    // final url = Uri.parse(AppConstants.termsUrl);
    // if (await canLaunchUrl(url)) launchUrl(url);
  }

  void _contactSupport() async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppConstants.supportEmail,
      queryParameters: {'subject': 'Support ${AppConstants.appName}'},
    );
    if (await canLaunchUrl(uri)) launchUrl(uri);
  }

  void _reportBug() async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppConstants.supportEmail,
      queryParameters: {'subject': 'Bug Report - ${AppConstants.appName}'},
    );
    if (await canLaunchUrl(uri)) launchUrl(uri);
  }
}

// ========== WIDGETS ==========

class _SettingsSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.textTheme.bodySmall?.color,
                ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeService = context.watch<ThemeService>();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.palette_outlined,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                context.tr('theme'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _ThemeChip(
                icon: Icons.light_mode_rounded,
                label: context.tr('light'),
                isSelected: themeService.themeMode == ThemeMode.light,
                onTap: () => themeService.setThemeMode(ThemeMode.light),
              ),
              const SizedBox(width: 8),
              _ThemeChip(
                icon: Icons.dark_mode_rounded,
                label: context.tr('dark'),
                isSelected: themeService.themeMode == ThemeMode.dark,
                onTap: () => themeService.setThemeMode(ThemeMode.dark),
              ),
              const SizedBox(width: 8),
              _ThemeChip(
                icon: Icons.brightness_auto_rounded,
                label: context.tr('auto'),
                isSelected: themeService.themeMode == ThemeMode.system,
                onTap: () => themeService.setThemeMode(ThemeMode.system),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primary.withOpacity(0.15)
                : theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? theme.colorScheme.primary : theme.dividerColor,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.textTheme.bodyMedium?.color,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.textTheme.bodyMedium?.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localeService = context.watch<LocaleService>();

    return InkWell(
      onTap: () => _showLanguageBottomSheet(context),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.language_rounded, color: Colors.teal, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('language'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    localeService.currentLocaleOption.name,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              localeService.currentLocaleOption.flag,
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: theme.textTheme.bodySmall?.color),
          ],
        ),
      ),
    );
  }

  void _showLanguageBottomSheet(BuildContext context) {
    final theme = Theme.of(context);
    final localeService = context.read<LocaleService>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.tr('choose_language'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...LocaleService.supportedLocales.map((locale) {
              final isSelected =
                  localeService.locale.languageCode == locale.locale.languageCode;
              return _LanguageTile(
                locale: locale,
                isSelected: isSelected,
                onTap: () {
                  localeService.setLocale(locale.locale);
                  Navigator.pop(ctx);
                },
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  final LocaleOption locale;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageTile({
    required this.locale,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.1)
              : theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary : theme.dividerColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(locale.flag, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                locale.name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.textTheme.bodyMedium?.color,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}