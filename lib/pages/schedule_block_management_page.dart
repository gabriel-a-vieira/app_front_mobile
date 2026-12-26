import 'package:schedule_app_front/widgets/common/adaptive_row.dart';
import 'package:schedule_app_front/widgets/common/responsive_grid_row.dart';
import 'package:schedule_app_front/utils/responsive.dart';
import 'package:schedule_app_front/config/api_config.dart';
import 'package:schedule_app_front/models/system_module.dart';
import 'package:schedule_app_front/pages/schedule_block_form_page.dart';
import 'package:schedule_app_front/services/schedule_block_service.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:schedule_app_front/utils/app_message.dart';
import 'package:schedule_app_front/utils/user_permissions.dart';
import 'package:schedule_app_front/widgets/app_scaffold.dart';
import 'package:schedule_app_front/widgets/common/async_list_section.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// "24/12/2026", "24/12/2026 a 02/01/2027", "24/12/2026, 14:00 às 16:00" or
/// "24/12/2026 14:00 a 26/12/2026 10:00".
String blockPeriodLabel(ScheduleBlock block) {
  final date = DateFormat('dd/MM/yyyy');
  final time = DateFormat('HH:mm');

  final first = date.format(block.startAt);
  final last = date.format(block.lastDay);

  if (block.isAllDay) return first == last ? first : '$first a $last';

  final start = time.format(block.startAt);
  final end = time.format(block.endAt);

  return first == last
      ? '$first, $start às $end'
      : '$first $start a $last $end';
}

class ScheduleBlockManagementPage extends StatefulWidget {
  final String currentUserRole;

  /// Overridable for tests.
  final ScheduleBlockService? service;

  const ScheduleBlockManagementPage({
    super.key,
    required this.currentUserRole,
    this.service,
  });

  bool get isMasterAdmin => currentUserRole.toUpperCase() == 'MASTER_ADMIN';

  @override
  State<ScheduleBlockManagementPage> createState() =>
      _ScheduleBlockManagementPageState();
}

class _ScheduleBlockManagementPageState
    extends State<ScheduleBlockManagementPage> {
  static const _pageSize = 10;

  late final ScheduleBlockService _service =
      widget.service ??
      ScheduleBlockService(baseUrl: '${ApiConfig.baseUrl}/schedule-block');

  final _searchCtrl = TextEditingController();
  final Set<String> _selectedIds = {};

  List<ScheduleBlock> _blocks = [];
  bool _includePast = false;

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasError = false;
  int _page = 0;
  bool _last = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<ScheduleBlockPage> _fetch(int page) {
    return _service.findAll(
      page: page,
      size: _pageSize,
      search: _searchCtrl.text.trim(),
      includePast: _includePast,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _hasError = false;
      _selectedIds.clear();
    });

    try {
      final result = await _fetch(0);

      if (!mounted) return;

      setState(() {
        _blocks = result.content;
        _page = result.number;
        _last = result.last;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _hasError = true;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _last) return;

    setState(() => _loadingMore = true);

    try {
      final result = await _fetch(_page + 1);

      if (!mounted) return;

      setState(() {
        _blocks.addAll(result.content);
        _page = result.number;
        _last = result.last;
      });
    } catch (e) {
      if (!mounted) return;

      AppMessage.apiError(context, e, fallback: 'Erro ao buscar bloqueios.');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openForm({String? blockId}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleBlockFormPage(
          currentUserRole: widget.currentUserRole,
          blockId: blockId,
        ),
      ),
    );

    if (mounted && saved == true) await _load();
  }

  void _editSelected() {
    if (_selectedIds.length != 1) {
      AppMessage.info(context, 'Selecione um bloqueio para editar');
      return;
    }

    _openForm(blockId: _selectedIds.first);
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) {
      AppMessage.info(context, 'Selecione um ou mais bloqueios');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir bloqueio'),
        content: Text(
          _selectedIds.length == 1
              ? 'O período volta a aceitar agendamentos. Deseja excluir o '
                    'bloqueio selecionado?'
              : 'Os períodos voltam a aceitar agendamentos. Deseja excluir os '
                    'bloqueios selecionados?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteMany(_selectedIds.toList());

      if (!mounted) return;

      AppMessage.success(context, 'Bloqueio excluído com sucesso');
      await _load();
    } catch (e) {
      if (!mounted) return;

      AppMessage.apiError(context, e, fallback: 'Erro ao excluir bloqueio.');
    }
  }

  void _toggle(String id) {
    setState(() {
      if (!_selectedIds.remove(id)) _selectedIds.add(id);
    });
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool danger = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: danger ? colorScheme.error : colorScheme.primary,
        foregroundColor: danger ? colorScheme.onError : colorScheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                'Bloqueios de agenda',
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Folgas, férias, feriados e outros períodos sem atendimento',
                style: TextStyle(
                  color: colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            // Same permission as Disponibilidade, on the backend too.
            if (UserPermissions.can(
              SystemModule.availability,
              CrudAction.create,
            ))
              _actionButton(
                label: 'Inserir',
                icon: Icons.add,
                onPressed: _openForm,
              ),
            if (UserPermissions.can(
              SystemModule.availability,
              CrudAction.update,
            ))
              _actionButton(
                label: 'Editar',
                icon: Icons.edit_outlined,
                onPressed: _editSelected,
              ),
            if (UserPermissions.can(
              SystemModule.availability,
              CrudAction.delete,
            ))
              _actionButton(
                label: 'Excluir',
                icon: Icons.delete_outline,
                danger: true,
                onPressed: _deleteSelected,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return AdaptiveRow(
      spacing: 14,
      children: [
        Expanded(
          child: TextField(
            controller: _searchCtrl,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: widget.isMasterAdmin
                  ? 'Buscar por profissional, motivo ou empresa'
                  : 'Buscar por profissional ou motivo',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _load,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        FilterChip(
          label: const Text('Mostrar passados'),
          selected: _includePast,
          onSelected: (value) {
            _includePast = value;
            _load();
          },
        ),
      ],
    );
  }

  Expanded _cell(String text, {required int flex, bool header = false}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Text(
          text.isEmpty ? '-' : text,
          // The full period has to be readable on the phone card.
          maxLines: isCompactScreen(context) ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: header ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildGrid() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          if (!isCompactScreen(context))
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : colorScheme.surfaceContainerHighest,
              child: Row(
                children: [
                  const SizedBox(width: 42),
                  if (widget.isMasterAdmin)
                    _cell('Empresa', flex: 3, header: true),
                  _cell('Profissional', flex: 3, header: true),
                  _cell('Período', flex: 4, header: true),
                  _cell('Motivo', flex: 3, header: true),
                ],
              ),
            ),
          if (_blocks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Text('Nenhum bloqueio encontrado'),
            )
          else
            ..._blocks.map(_buildRow),
        ],
      ),
    );
  }

  Widget _buildRow(ScheduleBlock block) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _selectedIds.contains(block.id);

    return InkWell(
      onTap: () => _toggle(block.id),
      child: Container(
        height: ResponsiveGridRow.height(context, 58),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? colorScheme.primary.withValues(alpha: 0.08) : null,
          border: Border(
            top: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
          ),
        ),
        child: ResponsiveGridRow(
          leading: SizedBox(
            width: 42,
            child: Checkbox(
              value: selected,
              onChanged: (_) => _toggle(block.id),
            ),
          ),
          labels: [
            if (widget.isMasterAdmin) 'Empresa',
            'Profissional',
            'Período',
            'Motivo',
          ],
          cells: [
            if (widget.isMasterAdmin) _cell(block.companyName, flex: 3),
            _cell(
              block.isWholeCompany ? 'Empresa inteira' : block.professionalName,
              flex: 3,
            ),
            _cell(blockPeriodLabel(block), flex: 4),
            _cell(block.reason, flex: 3),
          ],
        ),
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
                AsyncListSection(
                  loading: _loading,
                  hasError: _hasError,
                  errorLabel: 'Erro ao buscar bloqueios',
                  onRetry: _load,
                  content: _buildGrid(),
                  hasMore: !_last,
                  loadingMore: _loadingMore,
                  onLoadMore: _loadMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
