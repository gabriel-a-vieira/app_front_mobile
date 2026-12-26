import 'package:schedule_app_front/utils/responsive.dart';
import 'package:schedule_app_front/widgets/common/adaptive_row.dart';
import 'package:schedule_app_front/widgets/common/responsive_grid_row.dart';
import 'package:schedule_app_front/config/api_config.dart';
import 'package:schedule_app_front/pages/permission_form_page.dart';
import 'package:schedule_app_front/services/permission_service.dart';
import 'package:schedule_app_front/storage/token_storage.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:schedule_app_front/utils/api_error_handler.dart';
import 'package:schedule_app_front/utils/app_message.dart';
import 'package:schedule_app_front/widgets/common/async_list_section.dart';
import 'package:schedule_app_front/widgets/app_scaffold.dart';
import 'package:flutter/material.dart';

/// COMPANY_ADMIN-only cadastro: which users of this company have a custom
/// permission profile configured, following the same visual pattern as
/// ClientManagementPage/ProfessionalManagementPage/ServiceOfferingManagementPage.
class PermissionManagementPage extends StatefulWidget {
  const PermissionManagementPage({super.key});

  @override
  State<PermissionManagementPage> createState() =>
      _PermissionManagementPageState();
}

class _PermissionManagementPageState extends State<PermissionManagementPage> {
  final _permissionService = PermissionService(
    baseUrl: '${ApiConfig.baseUrl}/permission',
  );

  final _tokenStorage = TokenStorage();
  final _searchController = TextEditingController();

  final Set<String> _selectedIds = {};

  List<PermissionProfile> _profiles = [];

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  int _page = 0;
  final int _size = 10;
  bool _last = true;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<String> _getToken() async {
    final token = await _tokenStorage.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token nao encontrado');
    }

    return token;
  }

  Future<void> _loadProfiles() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 0;
      _last = true;
      _selectedIds.clear();
    });

    try {
      final token = await _getToken();

      final result = await _permissionService.findProfiles(
        token: token,
        page: 0,
        size: _size,
        search: _searchController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _profiles = result.content;
        _page = result.number;
        _last = result.last;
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

  Future<void> _loadMoreProfiles() async {
    if (_loadingMore || _last) return;

    setState(() {
      _loadingMore = true;
    });

    try {
      final token = await _getToken();

      final result = await _permissionService.findProfiles(
        token: token,
        page: _page + 1,
        size: _size,
        search: _searchController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _profiles.addAll(result.content);
        _page = result.number;
        _last = result.last;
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

  Future<void> _openCreatePage() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PermissionFormPage()));

    if (!mounted) return;

    if (created == true) {
      await _loadProfiles();
    }
  }

  Future<void> _openEditPage() async {
    if (_selectedIds.isEmpty) {
      AppMessage.info(context, 'Selecione um usuario para editar');
      return;
    }

    if (_selectedIds.length > 1) {
      AppMessage.info(context, 'Selecione apenas um usuario para editar');
      return;
    }

    final userId = _selectedIds.first;
    final profile = _profiles.firstWhere((item) => item.userId == userId);

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PermissionFormPage(profile: profile)),
    );

    if (!mounted) return;

    if (updated == true) {
      await _loadProfiles();
    }
  }

  Future<void> _deleteSelectedProfiles() async {
    if (_selectedIds.isEmpty) {
      AppMessage.info(context, 'Selecione um ou mais usuarios para excluir');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;

        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurfaceElevated : null,
          title: const Text('Excluir permissoes'),
          content: Text(
            _selectedIds.length == 1
                ? 'Deseja realmente remover o perfil de permissoes selecionado? O usuario voltara a ter acesso total por padrao.'
                : 'Deseja realmente remover os perfis de permissoes selecionados? Os usuarios voltarao a ter acesso total por padrao.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final token = await _getToken();

      await _permissionService.deleteProfiles(
        token: token,
        userIds: _selectedIds.toList(),
      );

      if (!mounted) return;

      AppMessage.success(context, 'Permissoes removidas com sucesso');
      await _loadProfiles();
    } catch (e) {
      if (!mounted) return;

      AppMessage.apiError(context, e, fallback: 'Erro ao excluir permissoes.');
    }
  }

  String _roleLabel(String role) {
    return switch (role.toUpperCase()) {
      'COMPANY_ADMIN' => 'Administrador da empresa',
      'PROFESSIONAL' => 'Profissional',
      _ => role,
    };
  }

  InputDecoration _inputDecoration({required String hint}) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: isDark
          ? AppColors.darkInputFill
          : colorScheme.surfaceContainerHighest,
      prefixIcon: Icon(
        Icons.search,
        color: colorScheme.onSurface.withOpacity(0.65),
      ),
      suffixIcon: IconButton(
        onPressed: _loadProfiles,
        icon: const Icon(Icons.arrow_forward),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.25)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.primary),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool danger = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 42,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        style: FilledButton.styleFrom(
          backgroundColor: danger ? colorScheme.error : colorScheme.primary,
          foregroundColor: danger ? colorScheme.onError : colorScheme.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final colorScheme = Theme.of(context).colorScheme;

    return AdaptiveRow(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Permissoes',
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Defina o que cada usuario da empresa pode fazer em cada modulo',
                style: TextStyle(
                  color: colorScheme.onSurface.withOpacity(0.65),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildActionButton(
              label: 'Inserir',
              icon: Icons.add,
              onPressed: _openCreatePage,
            ),
            _buildActionButton(
              label: 'Editar',
              icon: Icons.edit_outlined,
              onPressed: _openEditPage,
            ),
            _buildActionButton(
              label: 'Excluir',
              icon: Icons.delete_outline,
              danger: true,
              onPressed: _deleteSelectedProfiles,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      onSubmitted: (_) => _loadProfiles(),
      decoration: _inputDecoration(hint: 'Buscar por nome ou email'),
    );
  }

  Widget _buildContent() {
    return AsyncListSection(
      loading: _loading,
      hasError: _error != null,
      errorLabel: 'Erro ao buscar permissoes',
      onRetry: _loadProfiles,
      content: _buildProfilesGrid(),
      hasMore: !_last,
      loadingMore: _loadingMore,
      onLoadMore: _loadMoreProfiles,
    );
  }

  Widget _buildProfilesGrid() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withOpacity(0.22)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            _buildGridHeader(),
            if (_profiles.isEmpty)
              _buildEmptyGridState()
            else
              ..._profiles.map(_buildGridRow),
          ],
        ),
      ),
    );
  }

  Widget _buildGridHeader() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final allSelected =
        _profiles.isNotEmpty && _selectedIds.length == _profiles.length;
    final partiallySelected =
        _selectedIds.isNotEmpty && _selectedIds.length < _profiles.length;

    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(color: colorScheme.outline.withOpacity(0.18)),
        ),
      ),
      child: ResponsiveGridHeader(
        selectAll: SizedBox(
          width: 42,
          child: Checkbox(
            tristate: true,
            value: partiallySelected ? null : allSelected,
            onChanged: _profiles.isEmpty
                ? null
                : (value) {
                    setState(() {
                      if (value == true) {
                        _selectedIds
                          ..clear()
                          ..addAll(_profiles.map((item) => item.userId));
                      } else {
                        _selectedIds.clear();
                      }
                    });
                  },
          ),
        ),
        cells: [
          _buildHeaderCell('Nome', flex: 3),
          _buildHeaderCell('Email', flex: 3),
          _buildHeaderCell('Funcao', flex: 2),
        ],
      ),
    );
  }

  Widget _buildGridRow(PermissionProfile profile) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _selectedIds.contains(profile.userId);

    return InkWell(
      onTap: () {
        setState(() {
          if (selected) {
            _selectedIds.remove(profile.userId);
          } else {
            _selectedIds.add(profile.userId);
          }
        });
      },
      child: Container(
        height: ResponsiveGridRow.height(context, 58),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? colorScheme.primary.withOpacity(0.08) : null,
          border: Border(
            bottom: BorderSide(color: colorScheme.outline.withOpacity(0.12)),
          ),
        ),
        child: ResponsiveGridRow(
          leading: SizedBox(
            width: 42,
            child: Checkbox(
              value: selected,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedIds.add(profile.userId);
                  } else {
                    _selectedIds.remove(profile.userId);
                  }
                });
              },
            ),
          ),
          labels: ['Nome', 'Email', 'Funcao'],
          cells: [
            _buildBodyCell(profile.name, flex: 3),
            _buildBodyCell(profile.email, flex: 3),
            _buildBodyCell(_roleLabel(profile.role), flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCell(String text, {required int flex}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      flex: flex,
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colorScheme.onSurface.withOpacity(0.8),
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Expanded _buildBodyCell(String value, {required int flex}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      flex: flex,
      child: Text(
        value.isEmpty ? '-' : value,
        overflow: TextOverflow.ellipsis,
        maxLines: isCompactScreen(context) ? 2 : 1,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyGridState() {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Column(
        children: [
          Icon(
            Icons.admin_panel_settings_outlined,
            color: colorScheme.onSurface.withOpacity(0.45),
            size: 52,
          ),
          const SizedBox(height: 14),
          Text(
            'Nenhuma permissao configurada',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Insira um perfil de permissoes para um usuario da empresa',
            style: TextStyle(
              color: colorScheme.onSurface.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 22),
                _buildSearch(),
                const SizedBox(height: 22),
                _buildContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
