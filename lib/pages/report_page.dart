import 'package:schedule_app_front/config/api_config.dart';
import 'package:schedule_app_front/services/company_lookup_service.dart';
import 'package:schedule_app_front/services/professional_lookup_service.dart';
import 'package:schedule_app_front/services/report_service.dart';
import 'package:schedule_app_front/storage/token_storage.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:schedule_app_front/utils/api_error_handler.dart';
import 'package:schedule_app_front/utils/responsive.dart';
import 'package:schedule_app_front/widgets/app_scaffold.dart';
import 'package:schedule_app_front/widgets/common/async_list_section.dart';
import 'package:schedule_app_front/widgets/common/responsive_grid_row.dart';
import 'package:schedule_app_front/widgets/company_lookup_modal.dart';
import 'package:schedule_app_front/widgets/professional_lookup_modal.dart';
import 'package:schedule_app_front/widgets/report_revenue_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum ReportPeriod {
  thisMonth('Este mês'),
  lastMonth('Mês passado'),
  last30Days('Últimos 30 dias'),
  thisYear('Este ano'),
  custom('Escolher datas');

  final String label;

  const ReportPeriod(this.label);

  /// First and last day, both included. The current month and year go to
  /// their end, so what is already booked shows up as expected revenue.
  DateTimeRange range(DateTime today) => switch (this) {
    thisMonth || custom => DateTimeRange(
      start: DateTime(today.year, today.month),
      end: DateTime(today.year, today.month + 1, 0),
    ),
    lastMonth => DateTimeRange(
      start: DateTime(today.year, today.month - 1),
      end: DateTime(today.year, today.month, 0),
    ),
    last30Days => DateTimeRange(
      start: DateTime(today.year, today.month, today.day - 29),
      end: DateTime(today.year, today.month, today.day),
    ),
    thisYear => DateTimeRange(
      start: DateTime(today.year),
      end: DateTime(today.year, 12, 31),
    ),
  };
}

/// Revenue, professionals, services and losses of a period. MASTER_ADMIN
/// picks the company, COMPANY_ADMIN sees the whole own company and
/// PROFESSIONAL only their own appointments (enforced by the backend).
class ReportPage extends StatefulWidget {
  final String currentUserRole;

  /// Overridable for tests.
  final ReportService? service;

  const ReportPage({super.key, required this.currentUserRole, this.service});

  bool get isMasterAdmin => currentUserRole.toUpperCase() == 'MASTER_ADMIN';

  bool get isProfessional => currentUserRole.toUpperCase() == 'PROFESSIONAL';

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  static final _money = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
  static final _percent = NumberFormat.decimalPercentPattern(
    locale: 'pt_BR',
    decimalDigits: 0,
  );
  static final _day = DateFormat('dd/MM/yyyy');

  late final ReportService _service =
      widget.service ?? ReportService(baseUrl: '${ApiConfig.baseUrl}/report');

  final _companyLookupService = CompanyLookupService(
    baseUrl: '${ApiConfig.baseUrl}/company/companies/home-page',
  );

  final _professionalLookupService = ProfessionalLookupService(
    baseUrl: '${ApiConfig.baseUrl}/professional',
  );

  ReportPeriod _period = ReportPeriod.thisMonth;
  late DateTimeRange _range = _period.range(DateTime.now());

  CompanyLookupOption? _company;
  ProfessionalLookupOption? _professional;

  ReportOverview? _report;
  bool _loading = false;
  String? _error;

  /// Only the answer to the latest request counts when filters change fast.
  int _request = 0;

  bool get _needsCompany => widget.isMasterAdmin && _company == null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_needsCompany) return;

    final request = ++_request;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final report = await _service.overview(
        dateFrom: _range.start,
        dateTo: _range.end,
        companyId: _company?.id ?? '',
        professionalId: _professional?.id ?? '',
      );

      if (!mounted || request != _request) return;

      setState(() {
        _report = report;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;

      setState(() {
        _error = ApiErrorHandler.getMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _selectPeriod(ReportPeriod period) async {
    var range = period.range(DateTime.now());

    if (period == ReportPeriod.custom) {
      final picked = await showDateRangePicker(
        context: context,
        initialDateRange: _range,
        firstDate: DateTime(2020),
        lastDate: DateTime(DateTime.now().year + 2),
      );

      if (picked == null || !mounted) return;

      range = picked;
    }

    setState(() {
      _period = period;
      _range = range;
    });

    await _load();
  }

  Future<void> _selectCompany() async {
    final token = await TokenStorage().getAccessToken() ?? '';

    if (!mounted) return;

    final company = await CompanyLookupModal.show(
      context: context,
      token: token,
      service: _companyLookupService,
    );

    if (company == null || !mounted) return;

    setState(() {
      _company = company;
      _professional = null;
    });

    await _load();
  }

  Future<void> _selectProfessional() async {
    final token = await TokenStorage().getAccessToken() ?? '';

    if (!mounted) return;

    final professional = await ProfessionalLookupModal.show(
      context: context,
      token: token,
      service: _professionalLookupService,
      companyId: _company?.id ?? '',
    );

    if (professional == null || !mounted) return;

    setState(() => _professional = professional);
    await _load();
  }

  void _clearProfessional() {
    setState(() => _professional = null);
    _load();
  }

  Widget _header(ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Relatórios',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${widget.isProfessional ? 'Seus atendimentos' : 'Resultados da empresa'}'
          ' de ${_day.format(_range.start)} a ${_day.format(_range.end)}',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _filters() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.isMasterAdmin)
          InputChip(
            avatar: const Icon(Icons.storefront_outlined, size: 18),
            label: Text(_company?.displayName ?? 'Selecionar empresa'),
            onPressed: _selectCompany,
          ),
        if (!widget.isProfessional && !_needsCompany)
          InputChip(
            avatar: const Icon(Icons.badge_outlined, size: 18),
            label: Text(_professional?.name ?? 'Todos os profissionais'),
            onPressed: _selectProfessional,
            onDeleted: _professional == null ? null : _clearProfessional,
            deleteButtonTooltipMessage: 'Ver todos os profissionais',
          ),
        for (final period in ReportPeriod.values)
          ChoiceChip(
            label: Text(period.label),
            selected: _period == period,
            onSelected: (_) => _selectPeriod(period),
          ),
      ],
    );
  }

  Widget _card({String? title, required Widget child}) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }

  Widget _muted(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  Widget _indicator(String label, String value, Widget detail) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          _muted(label),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          detail,
        ],
      ),
    );
  }

  Widget _comparison(ReportRevenue revenue) {
    final previous = revenue.previous;

    if (previous == null) return _muted('O período ainda não começou');

    final period =
        '${_day.format(previous.dateFrom)} a ${_day.format(previous.dateTo)}';

    if (previous.realized == 0) return _muted('Nada realizado de $period');

    final change = (revenue.realized - previous.realized) / previous.realized;
    final colors = Theme.of(context).colorScheme;
    final up = change >= 0;

    return Row(
      spacing: 4,
      children: [
        Icon(
          up ? Icons.arrow_upward : Icons.arrow_downward,
          size: 14,
          color: up ? colors.success : colors.error,
        ),
        Expanded(
          child: _muted(
            '${_percent.format(change.abs())} ${up ? 'a mais' : 'a menos'} '
            'que de $period',
          ),
        ),
      ],
    );
  }

  Widget _indicators(ReportOverview report) {
    final revenue = report.revenue;
    final losses = report.losses;

    final cards = [
      _indicator(
        'Faturamento realizado',
        _money.format(revenue.realized),
        _comparison(revenue),
      ),
      _indicator(
        'Faturamento previsto',
        _money.format(revenue.expected),
        _muted(
          _count(revenue.openCount, 'agendamento em aberto', 'agendamentos em aberto'),
        ),
      ),
      _indicator(
        'Ticket médio',
        _money.format(revenue.averageTicket),
        _muted(
          _count(revenue.completedCount, 'atendimento concluído', 'atendimentos concluídos'),
        ),
      ),
      _indicator(
        'Taxa de faltas',
        _percent.format(losses.noShowRate),
        _muted(_count(losses.noShowCount, 'falta', 'faltas')),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 520
            ? 2
            : 1;

        return Column(
          spacing: 14,
          children: [
            for (var i = 0; i < cards.length; i += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    for (final card in cards.skip(i).take(columns))
                      Expanded(child: card),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _awaitingNotice(int count) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(Icons.pending_actions_outlined, color: colors.warning),
          Expanded(
            child: Text(
              '${_count(count, 'agendamento já começou e aguarda', 'agendamentos já começaram e aguardam')} '
              'baixa. Até lá, o valor conta como previsto.',
              style: TextStyle(color: colors.warning),
            ),
          ),
        ],
      ),
    );
  }

  Widget _table({
    required List<String> labels,
    required List<List<String>> rows,
    required String empty,
  }) {
    if (rows.isEmpty) return _muted(empty);

    final colors = Theme.of(context).colorScheme;
    final compact = isCompactScreen(context);

    List<Expanded> cells(List<String> values, {bool header = false}) => [
      for (var i = 0; i < values.length; i++)
        Expanded(
          flex: i == 0 ? 3 : 2,
          child: Text(
            values[i].isEmpty ? 'Sem nome' : values[i],
            textAlign: i == 0 || compact ? TextAlign.start : TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: header ? FontWeight.w700 : null,
            ),
          ),
        ),
    ];

    return Column(
      children: [
        if (!compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: cells(labels, header: true)),
          ),
        for (final row in rows)
          Container(
            padding: EdgeInsets.symmetric(vertical: compact ? 0 : 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outlineVariant)),
            ),
            child: ResponsiveGridRow(labels: labels, cells: cells(row)),
          ),
      ],
    );
  }

  Widget _losses(ReportLosses losses) {
    final authors = [
      if (losses.cancelledByClient > 0)
        '${losses.cancelledByClient} pelo cliente',
      if (losses.cancelledByCompany > 0)
        '${losses.cancelledByCompany} pela empresa',
      if (losses.cancelledByUnknown > 0)
        '${losses.cancelledByUnknown} sem registro de quem cancelou',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          losses.noShowCount == 0
              ? 'Nenhuma falta no período.'
              : '${_count(losses.noShowCount, 'falta', 'faltas')}: '
                    '${_money.format(losses.noShowAmount)} que deixaram de entrar.',
        ),
        Text(
          losses.cancelledCount == 0
              ? 'Nenhum cancelamento no período.'
              : '${_count(losses.cancelledCount, 'cancelamento', 'cancelamentos')} '
                    '(${_percent.format(losses.cancellationRate)} dos agendamentos), '
                    'somando ${_money.format(losses.cancelledAmount)}: '
                    '${authors.join(', ')}.',
        ),
        if (losses.clients.isNotEmpty) ...[
          const SizedBox(height: 4),
          const Text(
            'Clientes que mais faltaram',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          _table(
            labels: const ['Cliente', 'Faltas', 'Valor'],
            rows: [
              for (final client in losses.clients)
                [
                  client.name,
                  '${client.noShowCount}',
                  _money.format(client.amount),
                ],
            ],
            empty: '',
          ),
        ],
      ],
    );
  }

  Widget _content(ReportOverview report) {
    return Column(
      spacing: 14,
      children: [
        _indicators(report),
        if (report.revenue.awaitingOutcomeCount > 0)
          _awaitingNotice(report.revenue.awaitingOutcomeCount),
        _card(
          title: report.revenue.monthly
              ? 'Faturamento por mês (R\$)'
              : 'Faturamento por dia (R\$)',
          child: ReportRevenueChart(
            series: report.revenue.series,
            monthly: report.revenue.monthly,
          ),
        ),
        if (!widget.isProfessional)
          _card(
            title: 'Desempenho por profissional',
            child: _table(
              labels: const [
                'Profissional',
                'Atendimentos',
                'Faturamento',
                'Ticket médio',
                'Faltas',
              ],
              rows: [
                for (final item in report.professionals)
                  [
                    item.name,
                    '${item.completedCount}',
                    _money.format(item.realized),
                    _money.format(item.averageTicket),
                    '${item.noShowCount}',
                  ],
              ],
              empty: 'Nenhum atendimento concluído no período',
            ),
          ),
        _card(
          title: 'Serviços mais vendidos',
          child: _table(
            labels: const ['Serviço', 'Quantidade', 'Faturamento'],
            rows: [
              for (final item in report.services)
                [item.name, '${item.quantity}', _money.format(item.realized)],
            ],
            empty: 'Nenhum serviço concluído no período',
          ),
        ),
        _card(title: 'Faltas e cancelamentos', child: _losses(report.losses)),
        Align(
          alignment: Alignment.centerLeft,
          child: _muted(
            'Os valores usam o preço dos serviços agendados, não o valor '
            'recebido no caixa.',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final report = _report;

    return AppScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(colors),
                const SizedBox(height: 18),
                _filters(),
                const SizedBox(height: 22),
                if (_needsCompany)
                  _card(
                    child: const Text(
                      'Selecione uma empresa para ver os relatórios.',
                    ),
                  )
                else
                  AsyncListSection(
                    loading: _loading,
                    hasError: _error != null,
                    errorLabel: _error ?? '',
                    onRetry: _load,
                    content: report == null
                        ? const SizedBox.shrink()
                        : _content(report),
                    hasMore: false,
                    loadingMore: false,
                    onLoadMore: () {},
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _count(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';
