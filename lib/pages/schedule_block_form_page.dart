import 'package:schedule_app_front/config/api_config.dart';
import 'package:schedule_app_front/services/company_lookup_service.dart';
import 'package:schedule_app_front/services/professional_lookup_service.dart';
import 'package:schedule_app_front/services/schedule_block_service.dart';
import 'package:schedule_app_front/storage/token_storage.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:schedule_app_front/utils/app_message.dart';
import 'package:schedule_app_front/widgets/app_scaffold.dart';
import 'package:schedule_app_front/widgets/company_lookup_modal.dart';
import 'package:schedule_app_front/widgets/professional_lookup_modal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

typedef BlockPeriod = ({DateTime start, DateTime end});

/// Turns what the form collects into the period sent to the API, or null when
/// it is incomplete or doesn't end after it starts. The API's end is
/// exclusive, so an all-day block runs until 00:00 of the day after [lastDay].
BlockPeriod? buildBlockPeriod({
  required bool allDay,
  required DateTime? firstDay,
  required DateTime? lastDay,
  TimeOfDay? startTime,
  TimeOfDay? endTime,
}) {
  if (firstDay == null || lastDay == null) return null;

  if (!allDay && (startTime == null || endTime == null)) return null;

  final start = DateTime(
    firstDay.year,
    firstDay.month,
    firstDay.day,
    allDay ? 0 : startTime!.hour,
    allDay ? 0 : startTime!.minute,
  );

  final end = allDay
      ? DateTime(lastDay.year, lastDay.month, lastDay.day + 1)
      : DateTime(
          lastDay.year,
          lastDay.month,
          lastDay.day,
          endTime!.hour,
          endTime.minute,
        );

  return end.isAfter(start) ? (start: start, end: end) : null;
}

class ScheduleBlockFormPage extends StatefulWidget {
  final String currentUserRole;
  final String? blockId;

  /// Overridable for tests.
  final ScheduleBlockService? service;

  const ScheduleBlockFormPage({
    super.key,
    required this.currentUserRole,
    this.blockId,
    this.service,
  });

  bool get isEditing => blockId != null;

  /// MASTER_ADMIN has no company in the token, so on create they pick one;
  /// on edit it comes from the loaded block and can't change.
  bool get showCompanyField =>
      currentUserRole.toUpperCase() == 'MASTER_ADMIN' && !isEditing;

  @override
  State<ScheduleBlockFormPage> createState() => _ScheduleBlockFormPageState();
}

class _ScheduleBlockFormPageState extends State<ScheduleBlockFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final ScheduleBlockService _service =
      widget.service ??
      ScheduleBlockService(baseUrl: '${ApiConfig.baseUrl}/schedule-block');

  final _professionalLookupService = ProfessionalLookupService(
    baseUrl: '${ApiConfig.baseUrl}/professional',
  );

  final _companyLookupService = CompanyLookupService(
    baseUrl: '${ApiConfig.baseUrl}/company/companies/home-page',
  );

  final _companyCtrl = TextEditingController();
  final _professionalCtrl = TextEditingController();
  final _firstDayCtrl = TextEditingController();
  final _lastDayCtrl = TextEditingController();
  final _startTimeCtrl = TextEditingController();
  final _endTimeCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  String _companyId = '';
  String _professionalId = '';

  bool _wholeCompany = false;
  bool _allDay = true;

  DateTime? _firstDay;
  DateTime? _lastDay;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  bool _loading = false;
  bool _loadFailed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    if (widget.isEditing) _load();
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _professionalCtrl.dispose();
    _firstDayCtrl.dispose();
    _lastDayCtrl.dispose();
    _startTimeCtrl.dispose();
    _endTimeCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });

    try {
      final block = await _service.findById(widget.blockId!);

      if (!mounted) return;

      setState(() {
        _companyId = block.companyId;
        _wholeCompany = block.isWholeCompany;
        _professionalId = block.professionalId;
        _professionalCtrl.text = block.professionalName;
        _allDay = block.isAllDay;
        _setFirstDay(block.startAt);
        _setLastDay(block.lastDay);

        if (!block.isAllDay) {
          _setStartTime(TimeOfDay.fromDateTime(block.startAt));
          _setEndTime(TimeOfDay.fromDateTime(block.endAt));
        }

        _reasonCtrl.text = block.reason;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _loadFailed = true;
      });

      AppMessage.apiError(context, e, fallback: 'Erro ao carregar bloqueio.');
    }
  }

  void _setFirstDay(DateTime value) {
    _firstDay = value;
    _firstDayCtrl.text = DateFormat('dd/MM/yyyy').format(value);
  }

  void _setLastDay(DateTime value) {
    _lastDay = value;
    _lastDayCtrl.text = DateFormat('dd/MM/yyyy').format(value);
  }

  void _setStartTime(TimeOfDay value) {
    _startTime = value;
    _startTimeCtrl.text = _formatTime(value);
  }

  void _setEndTime(TimeOfDay value) {
    _endTime = value;
    _endTimeCtrl.text = _formatTime(value);
  }

  String _formatTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  Future<String> _getToken() async => await TokenStorage().getAccessToken() ?? '';

  Future<void> _pickCompany() async {
    final token = await _getToken();

    if (!mounted) return;

    final company = await CompanyLookupModal.show(
      context: context,
      token: token,
      service: _companyLookupService,
    );

    if (company == null || !mounted) return;

    setState(() {
      // A professional from the previous company is no longer valid.
      if (_companyId != company.id) {
        _professionalId = '';
        _professionalCtrl.clear();
      }

      _companyId = company.id;
      _companyCtrl.text = company.displayName;
    });
  }

  Future<void> _pickProfessional() async {
    if (widget.showCompanyField && _companyId.isEmpty) {
      AppMessage.info(context, 'Selecione a empresa primeiro');
      return;
    }

    final token = await _getToken();

    if (!mounted) return;

    final professional = await ProfessionalLookupModal.show(
      context: context,
      token: token,
      service: _professionalLookupService,
      companyId: _companyId,
    );

    if (professional == null || !mounted) return;

    setState(() {
      _professionalId = professional.id;
      _professionalCtrl.text = professional.name;
    });
  }

  Future<DateTime?> _showDayPicker(DateTime? current, {DateTime? notBefore}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var firstDate = notBefore ?? today;
    // Editing a block that already started must still open on its own date.
    if (current != null && current.isBefore(firstDate)) firstDate = current;

    return showDatePicker(
      context: context,
      initialDate: current ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 5, 12, 31),
    );
  }

  Future<void> _pickFirstDay() async {
    final selected = await _showDayPicker(_firstDay);

    if (selected == null || !mounted) return;

    setState(() {
      _setFirstDay(selected);

      // Most blocks last a single day: follow the start until told otherwise.
      if (_lastDay == null || _lastDay!.isBefore(selected)) {
        _setLastDay(selected);
      }
    });
  }

  Future<void> _pickLastDay() async {
    final selected = await _showDayPicker(_lastDay, notBefore: _firstDay);

    if (selected == null || !mounted) return;

    setState(() => _setLastDay(selected));
  }

  Future<void> _pickTime({required bool start}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime:
          (start ? _startTime : _endTime) ??
          TimeOfDay(hour: start ? 8 : 18, minute: 0),
    );

    if (selected == null || !mounted) return;

    setState(() => start ? _setStartTime(selected) : _setEndTime(selected));
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final period = buildBlockPeriod(
      allDay: _allDay,
      firstDay: _firstDay,
      lastDay: _lastDay,
      startTime: _startTime,
      endTime: _endTime,
    );

    if (period == null) {
      AppMessage.info(context, 'O fim do bloqueio deve ser posterior ao início');
      return;
    }

    setState(() => _saving = true);

    try {
      final saved = await _service.save(
        id: widget.blockId,
        request: ScheduleBlockRequest(
          companyId: _companyId,
          professionalId: _wholeCompany ? '' : _professionalId,
          startAt: period.start,
          endAt: period.end,
          reason: _reasonCtrl.text.trim(),
        ),
      );

      if (!mounted) return;

      if (saved.affectedAppointments > 0) {
        await _warnAffectedAppointments(saved.affectedAppointments);

        if (!mounted) return;
      }

      AppMessage.success(
        context,
        widget.isEditing
            ? 'Bloqueio atualizado com sucesso'
            : 'Bloqueio cadastrado com sucesso',
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      AppMessage.apiError(context, e, fallback: 'Erro ao salvar bloqueio.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _warnAffectedAppointments(int count) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Há agendamentos nesse período'),
        content: Text(
          count == 1
              ? 'O bloqueio foi salvo, mas 1 agendamento já marcado continua '
                    'valendo. Remarque ou cancele em Agendamentos, se necessário.'
              : 'O bloqueio foi salvo, mas $count agendamentos já marcados '
                    'continuam valendo. Remarque ou cancele em Agendamentos, '
                    'se necessário.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, {String? hint, Widget? suffixIcon}) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color),
    );

    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark
          ? AppColors.darkInputFill
          : colorScheme.surfaceContainerHighest,
      enabledBorder: border(colorScheme.outline.withValues(alpha: 0.25)),
      focusedBorder: border(colorScheme.primary),
      errorBorder: border(colorScheme.error),
      focusedErrorBorder: border(colorScheme.error),
    );
  }

  Widget _pickerField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required String requiredMessage,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: onTap,
      decoration: _decoration(
        label,
        suffixIcon: IconButton(onPressed: onTap, icon: Icon(icon)),
      ),
      validator: (value) => (value ?? '').isEmpty ? requiredMessage : null,
    );
  }

  Widget _switch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildFields() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final full = constraints.maxWidth;
        final half = full >= 760 ? (full - 14) / 2 : full;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            if (widget.showCompanyField)
              SizedBox(
                width: full,
                child: _pickerField(
                  controller: _companyCtrl,
                  label: 'Empresa',
                  icon: Icons.search,
                  onTap: _pickCompany,
                  requiredMessage: 'Empresa é obrigatória',
                ),
              ),
            SizedBox(
              width: full,
              child: _switch(
                title: 'Bloquear a empresa inteira',
                subtitle: 'Vale para todos os profissionais, como em feriados',
                value: _wholeCompany,
                onChanged: (value) => setState(() => _wholeCompany = value),
              ),
            ),
            if (!_wholeCompany)
              SizedBox(
                width: full,
                child: _pickerField(
                  controller: _professionalCtrl,
                  label: 'Profissional',
                  icon: Icons.search,
                  onTap: _pickProfessional,
                  requiredMessage: 'Profissional é obrigatório',
                ),
              ),
            SizedBox(
              width: full,
              child: _switch(
                title: 'Dia inteiro',
                subtitle: 'Desative para bloquear só um intervalo de horas',
                value: _allDay,
                onChanged: (value) => setState(() => _allDay = value),
              ),
            ),
            SizedBox(
              width: half,
              child: _pickerField(
                controller: _firstDayCtrl,
                label: 'Data inicial',
                icon: Icons.calendar_today_outlined,
                onTap: _pickFirstDay,
                requiredMessage: 'Data inicial é obrigatória',
              ),
            ),
            if (!_allDay)
              SizedBox(
                width: half,
                child: _pickerField(
                  controller: _startTimeCtrl,
                  label: 'Horário inicial',
                  icon: Icons.access_time,
                  onTap: () => _pickTime(start: true),
                  requiredMessage: 'Horário inicial é obrigatório',
                ),
              ),
            SizedBox(
              width: half,
              child: _pickerField(
                controller: _lastDayCtrl,
                label: 'Data final',
                icon: Icons.calendar_today_outlined,
                onTap: _pickLastDay,
                requiredMessage: 'Data final é obrigatória',
              ),
            ),
            if (!_allDay)
              SizedBox(
                width: half,
                child: _pickerField(
                  controller: _endTimeCtrl,
                  label: 'Horário final',
                  icon: Icons.access_time,
                  onTap: () => _pickTime(start: false),
                  requiredMessage: 'Horário final é obrigatório',
                ),
              ),
            SizedBox(
              width: full,
              child: TextFormField(
                controller: _reasonCtrl,
                maxLength: 200,
                decoration: _decoration(
                  'Motivo (opcional)',
                  hint: 'Férias, feriado, compromisso... O cliente não vê',
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 80),
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Never show an empty edit form: saving it would overwrite the block.
    if (_loadFailed) {
      return Center(
        child: OutlinedButton(
          onPressed: _load,
          child: const Text('Tentar novamente'),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isEditing ? 'Editar bloqueio' : 'Novo bloqueio',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.outline.withValues(alpha: 0.22),
              ),
            ),
            // SwitchListTile paints its ink on the nearest Material.
            child: Material(
              type: MaterialType.transparency,
              child: _buildFields(),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Salvar bloqueio',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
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
            constraints: const BoxConstraints(maxWidth: 980),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }
}
