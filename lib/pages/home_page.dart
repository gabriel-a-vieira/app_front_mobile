import 'package:app_front_mobile/services/company_service.dart';
import 'package:app_front_mobile/widgets/common/company_cover.dart';
import 'package:app_front_mobile/widgets/common/surface_card.dart';
import 'package:flutter/material.dart';
import 'package:app_front_mobile/pages/company_detail_page.dart';
import 'package:app_front_mobile/storage/token_storage.dart';
import 'package:app_front_mobile/utils/auth_gate.dart';
import 'package:app_front_mobile/utils/auth_session.dart';
import 'package:app_front_mobile/widgets/app_header.dart';
import 'package:app_front_mobile/widgets/app_scaffold.dart';

import '../l10n/app_localizations.dart';
import 'package:app_front_mobile/config/api_config.dart';
import 'package:app_front_mobile/utils/api_error_handler.dart';
import 'package:app_front_mobile/theme/app_colors.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _companyService = CompanyService(
    baseUrl: '${ApiConfig.baseUrl}/company',
  );
  final _searchController = TextEditingController();
  final _tokenStorage = TokenStorage();

  String? _selectedCompanyType;
  bool _favoritesOnly = false;
  bool _isLoggedIn = false;

  List<CompanyTypeOption> _companyTypes = [];
  List<CompanySummary> _companies = [];

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  int _page = 0;
  final int _size = 8;
  bool _last = true;

  @override
  void initState() {
    super.initState();
    AuthSession.sessionChanged.addListener(_onSessionChanged);
    _syncLoginState(reloadCompaniesOnChange: false);
    _loadInitialData();
  }

  @override
  void dispose() {
    AuthSession.sessionChanged.removeListener(_onSessionChanged);
    _searchController.dispose();
    super.dispose();
  }

  // Fires on any login or logout anywhere in the app - AppHeader's own
  // "Entrar" modal, a login prompted by AuthGate.requireLogin from a
  // booking/review/etc. flow, or ApiClient invalidating the token after a
  // 401. Keeps the favorites filter correct without every login entry point
  // having to know it needs to notify this page directly.
  void _onSessionChanged() {
    _syncLoginState(reloadCompaniesOnChange: true);
  }

  Future<void> _syncLoginState({required bool reloadCompaniesOnChange}) async {
    final authenticated = await AuthGate.isAuthenticated();

    if (!mounted) return;

    final changed = _isLoggedIn != authenticated;

    setState(() {
      _isLoggedIn = authenticated;

      if (!authenticated) {
        _favoritesOnly = false;
      }
    });

    if (changed && reloadCompaniesOnChange) {
      await _reloadCompanies();
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 0;
      _last = true;
    });

    try {
      final types = await _companyService.findCompanyTypes();
      final token = await _tokenStorage.getAccessToken();

      final companiesPage = await _companyService.findCompanies(
        page: 0,
        size: _size,
        type: _selectedCompanyType,
        search: _searchController.text,
        favoritesOnly: _favoritesOnly,
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _companyTypes = types;
        _companies = companiesPage.content;
        _page = companiesPage.number;
        _last = companiesPage.last;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = ApiErrorHandler.getMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _reloadCompanies() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 0;
      _last = true;
    });

    try {
      final token = await _tokenStorage.getAccessToken();

      final companiesPage = await _companyService.findCompanies(
        page: 0,
        size: _size,
        type: _selectedCompanyType,
        search: _searchController.text,
        favoritesOnly: _favoritesOnly,
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _companies = companiesPage.content;
        _page = companiesPage.number;
        _last = companiesPage.last;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = ApiErrorHandler.getMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _loadMoreCompanies() async {
    if (_loadingMore || _last) return;

    setState(() {
      _loadingMore = true;
    });

    try {
      final token = await _tokenStorage.getAccessToken();

      final companiesPage = await _companyService.findCompanies(
        page: _page + 1,
        size: _size,
        type: _selectedCompanyType,
        search: _searchController.text,
        favoritesOnly: _favoritesOnly,
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _companies.addAll(companiesPage.content);
        _page = companiesPage.number;
        _last = companiesPage.last;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = ApiErrorHandler.getMessage(e);
        _loadingMore = false;
      });
    }
  }

  void _toggleFavoritesOnly() {
    setState(() {
      _favoritesOnly = !_favoritesOnly;
    });

    _reloadCompanies();
  }

  Widget _buildHero(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: AppColors.brandDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              Text(
                l10n.welcomeMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.welcomeSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 26),
              _buildSearchInput(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchInput(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _reloadCompanies(),
      style: TextStyle(color: colorScheme.onSurface, fontSize: 15),
      decoration: InputDecoration(
        hintText: l10n.findABusinessHint,
        prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
        suffixIcon: Padding(
          padding: const EdgeInsets.all(6),
          child: FilledButton(
            onPressed: _reloadCompanies,
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(l10n.navSearch),
          ),
        ),
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.brandLight, width: 2),
        ),
      ),
    );
  }

  Widget _buildCompanyTypeFilters(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          selected: _selectedCompanyType == null,
          label: Text(AppLocalizations.of(context).allCompanyTypes),
          onSelected: (_) {
            setState(() {
              _selectedCompanyType = null;
            });

            _reloadCompanies();
          },
        ),
        if (_isLoggedIn)
          ChoiceChip(
            selected: _favoritesOnly,
            avatar: Icon(
              _favoritesOnly ? Icons.favorite : Icons.favorite_border,
              size: 18,
              color: _favoritesOnly ? Theme.of(context).colorScheme.favorite : null,
            ),
            label: Text(AppLocalizations.of(context).favoritesLabel),
            selectedColor: Theme.of(context).colorScheme.favorite.withOpacity(0.18),
            onSelected: (_) => _toggleFavoritesOnly(),
          ),
        ..._companyTypes.map((type) {
          final selected = _selectedCompanyType == type.code;

          return ChoiceChip(
            selected: selected,
            label: Text(type.label),
            selectedColor: colorScheme.primary.withOpacity(0.22),
            onSelected: (_) {
              setState(() {
                _selectedCompanyType = selected ? null : type.code;
              });

              _reloadCompanies();
            },
          );
        }),
      ],
    );
  }

  Widget _buildCompaniesContent(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Text(
            AppLocalizations.of(context).errorLoadingBusinesses,
            style: TextStyle(
              color: colorScheme.error,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    if (_companies.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 64),
          child: Column(
            children: [
              Icon(
                Icons.search_off,
                color: colorScheme.onSurfaceVariant,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).noBusinessesFound,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).tryChangingFilter,
                style: TextStyle(
                  color: colorScheme.onSurface.withOpacity(0.65),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;

        final cardWidth = maxWidth >= 1000
            ? (maxWidth - 32) / 3
            : maxWidth >= 700
            ? (maxWidth - 16) / 2
            : maxWidth;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: _companies.map((company) {
                return SizedBox(
                  width: cardWidth,
                  child: _CompanyCard(
                    company: company,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CompanyDetailPage(company: company),
                        ),
                      );
                    },
                  ),
                );
              }).toList(),
            ),
            if (!_last) ...[
              const SizedBox(height: 24),
              Center(
                child: OutlinedButton(
                  onPressed: _loadingMore ? null : _loadMoreCompanies,
                  child: _loadingMore
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(AppLocalizations.of(context).loadMore),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppScaffold(
      currentRoute: AppHeaderRoute.home,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHero(context),
                const SizedBox(height: 36),
                Text(
                  AppLocalizations.of(context).nearbyBusinesses,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _buildCompanyTypeFilters(context),
                const SizedBox(height: 24),
                _buildCompaniesContent(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompanyCard extends StatelessWidget {
  final CompanySummary company;
  final VoidCallback onTap;

  const _CompanyCard({required this.company, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final displayName = company.tradeName.isNotEmpty
        ? company.tradeName
        : company.legalName;

    return SurfaceCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompanyCover(
            imageUrl: company.imageUrl,
            name: displayName,
            height: 150,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        company.typeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (company.favorited) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.favorite, color: colorScheme.favorite, size: 20),
                ],
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
