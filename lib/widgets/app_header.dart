import 'package:schedule_app_front/utils/responsive.dart';
import 'package:schedule_app_front/widgets/common/brand_logo.dart';
import 'package:schedule_app_front/models/system_module.dart';
import 'package:schedule_app_front/pages/appointment_management_page.dart';
import 'package:schedule_app_front/pages/availability_management_page.dart';
import 'package:schedule_app_front/pages/client_management_page.dart';
import 'package:schedule_app_front/pages/company_management_page.dart';
import 'package:schedule_app_front/pages/login_page.dart';
import 'package:schedule_app_front/pages/my_appointments_page.dart';
import 'package:schedule_app_front/pages/permission_management_page.dart';
import 'package:schedule_app_front/pages/product_management_page.dart';
import 'package:schedule_app_front/pages/professional_management_page.dart';
import 'package:schedule_app_front/pages/profile_page.dart';
import 'package:schedule_app_front/pages/register_page.dart';
import 'package:schedule_app_front/pages/report_page.dart';
import 'package:schedule_app_front/pages/schedule_block_management_page.dart';
import 'package:schedule_app_front/pages/service_offering_management_page.dart';
import 'package:schedule_app_front/pages/user_management_page.dart';
import 'package:schedule_app_front/services/google_auth_service.dart';
import 'package:schedule_app_front/utils/auth_gate.dart';
import 'package:schedule_app_front/utils/auth_session.dart';
import 'package:schedule_app_front/utils/user_permissions.dart';
import 'package:country_flags/country_flags.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../locale_provider.dart';
import '../theme_notifier.dart';

/// Which top-nav item (if any) reflects the page currently on screen, so
/// [AppHeader] can highlight it and skip re-navigating when already there.
enum AppHeaderRoute { home, myAppointments, none }

class _AdminEntry {
  final String label;
  final IconData icon;
  final VoidCallback open;
  final bool dividerAfter;

  const _AdminEntry(
    this.label,
    this.icon,
    this.open, {
    this.dividerAfter = false,
  });
}

class _LanguageOption {
  final Locale locale;
  final String countryCode;
  final String shortLabel;
  final String fullLabel;

  const _LanguageOption({
    required this.locale,
    required this.countryCode,
    required this.shortLabel,
    required this.fullLabel,
  });
}

const List<_LanguageOption> _languageOptions = [
  _LanguageOption(
    locale: Locale('pt', 'BR'),
    countryCode: 'BR',
    shortLabel: 'BR',
    fullLabel: 'Portugues - Brasil',
  ),
  _LanguageOption(
    locale: Locale('en', 'US'),
    countryCode: 'US',
    shortLabel: 'USA',
    fullLabel: 'English - United States',
  ),
];

/// The header used on every screen: logo, top nav (Inicio/Meus agendamentos),
/// the Admin menu (gated per module by [UserPermissions]), theme toggle,
/// language selector and the login/profile/logout button.
///
/// Session state (logged-in name/role) is read from [AuthSession]'s cache so
/// switching pages doesn't re-fetch the profile every time; it still listens
/// to [AuthSession.sessionChanged] to stay correct across login/logout
/// triggered from anywhere in the app.
class AppHeader extends StatefulWidget implements PreferredSizeWidget {
  final AppHeaderRoute currentRoute;

  const AppHeader({super.key, this.currentRoute = AppHeaderRoute.none});

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  State<AppHeader> createState() => _AppHeaderState();
}

class _AppHeaderState extends State<AppHeader> {
  String? _loggedUserFirstName = AuthSession.cachedFirstName;
  String? _loggedUserRole = AuthSession.cachedRole;

  bool get _isLoggedIn {
    return _loggedUserFirstName != null && _loggedUserFirstName!.isNotEmpty;
  }

  bool get _isMasterAdmin {
    return _loggedUserRole == 'MASTER_ADMIN';
  }

  bool get _isCompanyAdmin {
    return _loggedUserRole == 'COMPANY_ADMIN';
  }

  bool get _isProfessional {
    return _loggedUserRole == 'PROFESSIONAL';
  }

  bool get _canSeeAdminMenu {
    return _isMasterAdmin || _isCompanyAdmin;
  }

  /// Professionals have no management menu, only their own numbers.
  bool get _canSeeOwnReports {
    return _isProfessional &&
        UserPermissions.can(SystemModule.report, CrudAction.list);
  }

  @override
  void initState() {
    super.initState();
    AuthSession.sessionChanged.addListener(_onSessionChanged);
    _refreshSession();
  }

  @override
  void dispose() {
    AuthSession.sessionChanged.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    _refreshSession();
  }

  Future<void> _refreshSession() async {
    await AuthSession.refreshProfile();

    if (!mounted) return;

    setState(() {
      _loggedUserFirstName = AuthSession.cachedFirstName;
      _loggedUserRole = AuthSession.cachedRole;
    });
  }

  void _goToHome() {
    if (widget.currentRoute == AppHeaderRoute.home) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _openMyAppointmentsPage() async {
    if (widget.currentRoute == AppHeaderRoute.myAppointments) return;

    final logged = await AuthGate.requireLogin(
      context,
      reason: AppLocalizations.of(context).loginRequiredForAppointments,
    );

    if (!logged || !mounted) return;

    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const MyAppointmentsPage()));
  }

  Future<void> _openProfilePage() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ProfilePage()));
  }

  /// Ends the session and sends the user back to the home page (the first
  /// route), discarding every page stacked on top of it - otherwise a page
  /// opened while logged in (admin modules, profile, my appointments) would
  /// stay on screen with its already-loaded data after logout.
  Future<void> _logout() async {
    final navigator = Navigator.of(context);

    await AuthSession.invalidate();
    navigator.popUntil((route) => route.isFirst);

    // Google sign-out goes last: it's best-effort and talks to a platform
    // plugin, so it must never delay (or block) leaving the logged-in page.
    await GoogleAuthService.instance.signOut();
  }

  Future<void> _openCompanyManagementPage() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const CompanyManagementPage()));
  }

  Future<void> _openPermissionManagementPage() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PermissionManagementPage()));
  }

  Future<void> _openUserManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            UserManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openProfessionalManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ProfessionalManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openClientManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ClientManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openServiceOfferingManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServiceOfferingManagementPage(
          currentUserRole: _loggedUserRole ?? '',
        ),
      ),
    );
  }

  Future<void> _openAvailabilityManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AvailabilityManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openScheduleBlockManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ScheduleBlockManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openAppointmentManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AppointmentManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openProductManagementPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ProductManagementPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  Future<void> _openReportPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportPage(currentUserRole: _loggedUserRole ?? ''),
      ),
    );
  }

  void _openLoginModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: LoginPage(
            onLoginSuccess: (result) {
              // AuthSession.sessionChanged (fired by LoginPage._submit via
              // AuthSession.login) drives _onSessionChanged, which
              // repopulates this header everywhere it's mounted.
              Navigator.of(dialogContext).pop();
            },
            onRegisterTap: () {
              Navigator.of(dialogContext).pop();
              _openRegisterModal(context);
            },
          ),
        );
      },
    );
  }

  void _openRegisterModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: RegisterPage(
            onLoginTap: () {
              Navigator.of(dialogContext).pop();

              _openLoginModal(context);
            },

            onRegisterSuccess: () {
              Navigator.of(dialogContext).pop();

              _openLoginModal(context);
            },

            onExternalAuthSuccess: (result) {
              Navigator.of(dialogContext).pop();
            },
          ),
        );
      },
    );
  }

  /// Management modules this user may open, shared by the desktop "ADMIN"
  /// dropdown and the phone menu.
  List<_AdminEntry> get _adminEntries {
    bool canList(SystemModule module) =>
        UserPermissions.can(module, CrudAction.list);

    if (!_canSeeAdminMenu) return const [];

    return [
      if (_isMasterAdmin)
        _AdminEntry(
          'Empresas',
          Icons.storefront_outlined,
          _openCompanyManagementPage,
          dividerAfter: true,
        ),
      // Permissoes e por empresa: so o COMPANY_ADMIN da propria empresa
      // gerencia -- MASTER_ADMIN ja tem bypass total em tudo.
      if (_isCompanyAdmin)
        _AdminEntry(
          'Permissoes',
          Icons.lock_outline,
          _openPermissionManagementPage,
        ),
      if (canList(SystemModule.user))
        _AdminEntry(
          'Usuarios',
          Icons.manage_accounts_outlined,
          _openUserManagementPage,
        ),
      if (canList(SystemModule.product))
        _AdminEntry(
          'Produtos',
          Icons.inventory_2_outlined,
          _openProductManagementPage,
        ),
      if (canList(SystemModule.professional))
        _AdminEntry(
          'Profissionais',
          Icons.badge_outlined,
          _openProfessionalManagementPage,
        ),
      if (canList(SystemModule.client))
        _AdminEntry(
          'Clientes',
          Icons.people_outline,
          _openClientManagementPage,
        ),
      if (canList(SystemModule.appointment))
        _AdminEntry(
          'Agendamentos',
          Icons.event_note_outlined,
          _openAppointmentManagementPage,
        ),
      if (canList(SystemModule.availability)) ...[
        _AdminEntry(
          'Disponibilidade',
          Icons.schedule_outlined,
          _openAvailabilityManagementPage,
        ),
        _AdminEntry(
          'Bloqueios de agenda',
          Icons.event_busy_outlined,
          _openScheduleBlockManagementPage,
        ),
      ],
      if (canList(SystemModule.serviceOffering))
        _AdminEntry(
          'Servicos',
          Icons.design_services_outlined,
          _openServiceOfferingManagementPage,
        ),
      if (canList(SystemModule.report))
        _AdminEntry('Relatórios', Icons.bar_chart_outlined, _openReportPage),
    ];
  }

  void _toggleTheme() {
    Provider.of<ThemeNotifier>(context, listen: false).toggleTheme();
  }

  /// Phone version of the top nav: everything that doesn't fit next to the
  /// logo, in a sheet. It closes first and only then runs the chosen action,
  /// so the page being opened never sits under the sheet.
  Future<void> _openCompactMenu() async {
    final l10n = AppLocalizations.of(context);
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);

    final action = await showModalBottomSheet<VoidCallback>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;

        Widget item(
          String label,
          Widget leading,
          VoidCallback onTap, {
          bool selected = false,
        }) {
          return ListTile(
            leading: leading,
            title: Text(label),
            selected: selected,
            onTap: () => Navigator.of(sheetContext).pop(onTap),
          );
        }

        final adminEntries = _adminEntries;

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              item(
                l10n.navHome,
                const Icon(Icons.home_outlined),
                _goToHome,
                selected: widget.currentRoute == AppHeaderRoute.home,
              ),
              item(
                l10n.navMyAppointments,
                const Icon(Icons.calendar_month_outlined),
                _openMyAppointmentsPage,
                selected: widget.currentRoute == AppHeaderRoute.myAppointments,
              ),
              if (_canSeeOwnReports)
                item(
                  'Relatórios',
                  const Icon(Icons.bar_chart_outlined),
                  _openReportPage,
                ),
              if (adminEntries.isNotEmpty) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    'ADMIN',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                for (final entry in adminEntries)
                  item(entry.label, Icon(entry.icon), entry.open),
              ],
              const Divider(),
              item(
                'Tema claro/escuro',
                const Icon(Icons.brightness_6),
                _toggleTheme,
              ),
              for (final option in _languageOptions)
                item(
                  option.fullLabel,
                  CountryFlag.fromCountryCode(
                    option.countryCode,
                    theme: const ImageTheme(
                      width: 24,
                      height: 18,
                      shape: RoundedRectangle(4),
                    ),
                  ),
                  () => localeProvider.setLocale(option.locale),
                  selected: option.locale == localeProvider.locale,
                ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;

    action?.call();
  }

  Widget _buildAdminMenu(BuildContext context) {
    if (!_canSeeAdminMenu) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<_AdminEntry>(
      tooltip: 'Admin',
      offset: const Offset(0, 36),
      onSelected: (entry) => entry.open(),
      itemBuilder: (context) {
        return [
          for (final entry in _adminEntries) ...[
            PopupMenuItem<_AdminEntry>(value: entry, child: Text(entry.label)),
            if (entry.dividerAfter) const PopupMenuDivider(),
          ],
        ];
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Text(
              'ADMIN',
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required String label,
    required bool selected,
    VoidCallback? onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? colorScheme.primary : colorScheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final menuBackgroundColor = isDark
        ? AppColors.darkSurfaceElevated
        : colorScheme.surface;

    final menuBorderColor = isDark
        ? AppColors.darkBorder
        : colorScheme.outline.withOpacity(0.35);

    final textColor = colorScheme.onSurface;
    final mutedColor = colorScheme.onSurface.withOpacity(0.65);
    final selectedColor = colorScheme.primary;

    final localeProvider = Provider.of<LocaleProvider>(context);
    final currentLocale = localeProvider.locale;

    final selectedLanguage = _languageOptions.firstWhere(
      (option) =>
          option.locale.languageCode == currentLocale.languageCode &&
          option.locale.countryCode == currentLocale.countryCode,
      orElse: () => _languageOptions.first,
    );

    return PopupMenuButton<_LanguageOption>(
      tooltip: l10n.selectLanguage,
      color: menuBackgroundColor,
      elevation: 8,
      offset: const Offset(0, 42),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: menuBorderColor, width: 1),
      ),
      onSelected: (_LanguageOption option) {
        final localeProvider = Provider.of<LocaleProvider>(
          context,
          listen: false,
        );

        localeProvider.setLocale(option.locale);
      },
      itemBuilder: (context) {
        return _languageOptions.map((option) {
          final isSelected =
              option.locale.languageCode ==
                  selectedLanguage.locale.languageCode &&
              option.locale.countryCode == selectedLanguage.locale.countryCode;

          return PopupMenuItem<_LanguageOption>(
            value: option,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: isSelected
                    ? Border.all(color: selectedColor, width: 1.5)
                    : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  CountryFlag.fromCountryCode(
                    option.countryCode,
                    theme: const ImageTheme(
                      width: 24,
                      height: 18,
                      shape: RoundedRectangle(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      option.fullLabel,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle_outline,
                      color: selectedColor,
                      size: 18,
                    ),
                ],
              ),
            ),
          );
        }).toList();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            CountryFlag.fromCountryCode(
              selectedLanguage.countryCode,
              theme: const ImageTheme(
                width: 24,
                height: 18,
                shape: RoundedRectangle(4),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              selectedLanguage.shortLabel,
              style: TextStyle(
                color:
                    theme.appBarTheme.foregroundColor ?? colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down, color: mutedColor, size: 16),
          ],
        ),
      ),
    );
  }

  String _getLogoutLabel(BuildContext context) {
    return AppLocalizations.of(context).logout;
  }

  Widget _buildUserButton(BuildContext context, {bool showName = true}) {
    final l10n = AppLocalizations.of(context);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final label = _isLoggedIn ? _loggedUserFirstName! : l10n.signIn;

    final buttonContent = Padding(
      padding: const EdgeInsets.only(right: 12, left: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.person_outline,
              color: colorScheme.onSurface,
              size: 20,
            ),
          ),
          if (showName) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color:
                    theme.appBarTheme.foregroundColor ?? colorScheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );

    if (!_isLoggedIn) {
      return InkWell(
        onTap: () {
          _openLoginModal(context);
        },
        borderRadius: BorderRadius.circular(999),
        child: buttonContent,
      );
    }

    return PopupMenuButton<String>(
      tooltip: label,
      offset: const Offset(0, 42),
      onSelected: (value) {
        if (value == 'profile') {
          _openProfilePage();
          return;
        }

        if (value == 'logout') {
          _logout();
          return;
        }
      },
      itemBuilder: (context) {
        return [
          const PopupMenuItem<String>(
            value: 'profile',
            child: Row(
              children: [
                Icon(Icons.person_outline, size: 18),
                SizedBox(width: 8),
                Text('Perfil'),
              ],
            ),
          ),

          const PopupMenuDivider(),

          PopupMenuItem<String>(
            value: 'logout',
            child: Row(
              children: [
                const Icon(Icons.logout, size: 18),
                const SizedBox(width: 8),
                Text(_getLogoutLabel(context)),
              ],
            ),
          ),
        ];
      },
      child: buttonContent,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isCompactHeader(context)) {
      return AppBar(
        toolbarHeight: 62,
        titleSpacing: Navigator.of(context).canPop() ? 0 : 20,
        title: InkWell(onTap: _goToHome, child: const BrandLogo(height: 30)),
        actions: [
          _buildUserButton(context, showName: !_isLoggedIn),
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu),
            onPressed: _openCompactMenu,
          ),
          const SizedBox(width: 8),
        ],
      );
    }

    return AppBar(
      toolbarHeight: 62,
      titleSpacing: 28,
      title: Row(
        children: [
          const BrandLogo(height: 34),
          const SizedBox(width: 26),
          _buildNavItem(
            context,
            label: AppLocalizations.of(context).navHome,
            selected: widget.currentRoute == AppHeaderRoute.home,
            onTap: _goToHome,
          ),
          _buildNavItem(
            context,
            label: AppLocalizations.of(context).navMyAppointments,
            selected: widget.currentRoute == AppHeaderRoute.myAppointments,
            onTap: _openMyAppointmentsPage,
          ),
          if (_canSeeOwnReports)
            _buildNavItem(
              context,
              label: 'Relatórios',
              selected: false,
              onTap: _openReportPage,
            ),
          if (_canSeeAdminMenu) _buildAdminMenu(context),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.brightness_6),
          onPressed: _toggleTheme,
        ),
        _buildLanguageSelector(context),
        _buildUserButton(context),
      ],
    );
  }
}
