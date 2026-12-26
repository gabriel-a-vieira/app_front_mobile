import 'package:schedule_app_front/services/city_service.dart';
import 'package:schedule_app_front/services/company_lookup_service.dart';
import 'package:schedule_app_front/services/professional_service.dart';
import 'package:schedule_app_front/services/state_service.dart';
import 'package:schedule_app_front/storage/token_storage.dart';
import 'package:schedule_app_front/utils/app_message.dart';
import 'package:schedule_app_front/utils/input_formatters.dart';
import 'package:schedule_app_front/widgets/city_lookup_modal.dart';
import 'package:schedule_app_front/widgets/company_lookup_modal.dart';
import 'package:schedule_app_front/widgets/state_lookup_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:schedule_app_front/config/api_config.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:schedule_app_front/services/user_lookup_service.dart';
import 'package:schedule_app_front/widgets/user_lookup_modal.dart';
import 'package:schedule_app_front/widgets/app_scaffold.dart';

class ProfessionalFormPage extends StatefulWidget {
  final String currentUserRole;

  final String? professionalId;

  const ProfessionalFormPage({
    super.key,
    required this.currentUserRole,
    this.professionalId,
  });

  bool get isEditing {
    return professionalId != null && professionalId!.isNotEmpty;
  }

  bool get isMasterAdmin {
    return currentUserRole.toUpperCase() == 'MASTER_ADMIN';
  }

  @override
  State<ProfessionalFormPage> createState() => _ProfessionalFormPageState();
}

class _ProfessionalFormPageState extends State<ProfessionalFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _professionalService = ProfessionalService(
    baseUrl: '${ApiConfig.baseUrl}/professional',
  );

  final _stateService = StateService(baseUrl: '${ApiConfig.baseUrl}/state');

  final _cityService = CityService(baseUrl: '${ApiConfig.baseUrl}/city');

  final _userLookupService = UserLookupService(
    baseUrl: '${ApiConfig.baseUrl}/users',
  );

  final _companyLookupService = CompanyLookupService(
    baseUrl: '${ApiConfig.baseUrl}/company/companies/home-page',
  );

  final _tokenStorage = TokenStorage();

  final _companyCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _cpfCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _birthDateCtrl = TextEditingController();

  final _postalCodeCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _neighborhoodCtrl = TextEditingController();
  final _complementCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _linkedUserCtrl = TextEditingController();

  bool _loading = false;
  bool _loadingData = false;
  bool _loadingStates = true;
  bool _loadingCities = false;

  StateOption? _selectedState;
  CityOption? _selectedCity;
  UserLookupOption? _selectedUser;
  CompanyLookupOption? _selectedCompany;

  List<StateOption> _states = [];

  String _selectedGender = 'MASCULINO';
  String _selectedStatus = 'ACTIVE';

  final List<String> _genderOptions = ['MASCULINO', 'FEMININO', 'OUTRO'];

  final List<String> _statusOptions = ['ACTIVE', 'INACTIVE'];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _nameCtrl.dispose();
    _cpfCtrl.dispose();
    _phoneCtrl.dispose();
    _birthDateCtrl.dispose();

    _postalCodeCtrl.dispose();
    _streetCtrl.dispose();
    _numberCtrl.dispose();
    _neighborhoodCtrl.dispose();
    _complementCtrl.dispose();
    _stateCtrl.dispose();
    _cityCtrl.dispose();
    _linkedUserCtrl.dispose();

    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _loadingStates = true;
      _loadingData = widget.isEditing;
    });

    try {
      final states = await _stateService.findStates();

      ProfessionalSummary? professional;

      if (widget.isEditing) {
        final token = await _getToken();

        professional = await _professionalService.findById(
          token: token,
          id: widget.professionalId!,
        );
      }

      if (!mounted) return;

      setState(() {
        _states = states;
        _loadingStates = false;

        if (professional != null) {
          _fillForm(professional);
        }

        if (!widget.isEditing) {
          _loadingData = false;
        }
      });

      if (professional != null && _selectedState != null) {
        await _loadCitiesByState(
          _selectedState!.abbreviation,
          selectedCityId: professional.cityId,
        );
      }

      if (!mounted) return;

      setState(() {
        _loadingData = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingStates = false;
        _loadingData = false;
      });

      AppMessage.apiError(context, e, fallback: 'Erro ao carregar dados.');
    }
  }

  Future<String> _getToken() async {
    final token = await _tokenStorage.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token nao encontrado');
    }

    return token;
  }

  void _fillForm(ProfessionalSummary professional) {
    _nameCtrl.text = professional.name;
    _cpfCtrl.text = _formatCpf(professional.cpfCnpj);
    _phoneCtrl.text = _formatPhone(professional.phone);
    _birthDateCtrl.text = _formatDateFromApi(professional.birthDate);

    _postalCodeCtrl.text = _formatCep(professional.postalCode);
    _streetCtrl.text = professional.street;
    _numberCtrl.text = professional.number;
    _neighborhoodCtrl.text = professional.neighborhood;
    _complementCtrl.text = professional.complement;

    _selectedGender = professional.gender.isNotEmpty
        ? professional.gender
        : _selectedGender;

    _selectedStatus = professional.status.isNotEmpty
        ? professional.status
        : _selectedStatus;

    final professionalState = professional.state.trim().toUpperCase();

    if (professionalState.isNotEmpty) {
      _selectedState = _findStateByAbbreviation(professionalState);
      _stateCtrl.text = _selectedState?.label ?? '';
    }

    if (professional.userId.isNotEmpty) {
      _selectedUser = UserLookupOption(
        id: professional.userId,
        name: professional.userName,
        email: professional.userEmail,
        role: 'PROFESSIONAL',
      );
      _linkedUserCtrl.text = professional.userName;
    }
  }

  StateOption? _findStateByAbbreviation(String abbreviation) {
    for (final state in _states) {
      if (state.abbreviation.toUpperCase() == abbreviation.toUpperCase()) {
        return state;
      }
    }

    return null;
  }

  CityOption? _findCityById(List<CityOption> cities, String cityId) {
    for (final city in cities) {
      if (city.id == cityId) {
        return city;
      }
    }

    return null;
  }

  Future<void> _loadCitiesByState(
    String stateAbbreviation, {
    String? selectedCityId,
  }) async {
    if (stateAbbreviation.isEmpty) return;

    setState(() {
      _loadingCities = true;
      _selectedCity = null;
      _cityCtrl.clear();
    });

    try {
      final cities = await _cityService.findByState(state: stateAbbreviation);

      if (!mounted) return;

      setState(() {
        _selectedCity = selectedCityId != null && selectedCityId.isNotEmpty
            ? _findCityById(cities, selectedCityId)
            : null;
        _cityCtrl.text = _selectedCity?.name ?? '';
        _loadingCities = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingCities = false;
      });

      AppMessage.apiError(context, e, fallback: 'Erro ao carregar cidades.');
    }
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) return;

    setState(() {
      _loading = true;
    });

    try {
      final token = await _getToken();

      final request = ProfessionalRequest(
        name: _nameCtrl.text.trim(),
        cpfCnpj: onlyNumbers(_cpfCtrl.text),
        phone: onlyNumbers(_phoneCtrl.text),
        birthDate: _birthDateCtrl.text.trim(),
        gender: _selectedGender,
        status: _selectedStatus,
        street: _streetCtrl.text.trim(),
        number: _numberCtrl.text.trim(),
        postalCode: onlyNumbers(_postalCodeCtrl.text),
        complement: _complementCtrl.text.trim(),
        neighborhood: _neighborhoodCtrl.text.trim(),
        cityId: _selectedCity?.id ?? '',
        city: _selectedCity?.name ?? '',
        state: _selectedState?.abbreviation ?? '',
        userId: _selectedUser?.id,
        companyId: widget.isMasterAdmin && !widget.isEditing
            ? _selectedCompany?.id
            : null,
      );

      if (widget.isEditing) {
        await _professionalService.updateProfessional(
          token: token,
          id: widget.professionalId!,
          request: request,
        );
      } else {
        await _professionalService.createProfessional(
          token: token,
          request: request,
        );
      }

      if (!mounted) return;

      AppMessage.success(
        context,
        widget.isEditing
            ? 'Profissional atualizado com sucesso'
            : 'Profissional cadastrado com sucesso',
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      AppMessage.apiError(context, e, fallback: 'Erro ao salvar profissional.');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _parseDate(_birthDateCtrl.text) ?? DateTime(now.year - 20),
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (selectedDate == null) return;

    _birthDateCtrl.text = _formatDate(selectedDate);
  }

  DateTime? _parseDate(String value) {
    if (value.trim().isEmpty) return null;

    try {
      final parts = value.split('-');

      if (parts.length != 3) return null;

      return DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
    } catch (_) {
      return null;
    }
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  String _formatDateFromApi(String value) {
    if (value.isEmpty) return '';

    if (value.length >= 10) {
      return value.substring(0, 10);
    }

    return value;
  }

  String _formatCpf(String value) {
    final digits = onlyNumbers(value);

    if (digits.length != 11) {
      return value;
    }

    return '${digits.substring(0, 3)}.${digits.substring(3, 6)}.${digits.substring(6, 9)}-${digits.substring(9, 11)}';
  }

  String _formatPhone(String value) {
    final digits = onlyNumbers(value);

    if (digits.length == 11) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 7)}-${digits.substring(7)}';
    }

    if (digits.length == 10) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 6)}-${digits.substring(6)}';
    }

    return value;
  }

  String _formatCep(String value) {
    final digits = onlyNumbers(value);

    if (digits.length != 8) {
      return value;
    }

    return '${digits.substring(0, 5)}-${digits.substring(5)}';
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    Widget? suffixIcon,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark
          ? AppColors.darkInputFill
          : colorScheme.surfaceContainerHighest,
      labelStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.8)),
      hintStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.45)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.25)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.primary),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.error),
      ),
    );
  }

  Future<void> _selectState() async {
    if (_loadingStates) {
      return;
    }

    final selected = await StateLookupModal.show(
      context: context,
      states: _states,
      selectedState: _selectedState,
    );

    if (selected == null || !mounted) {
      return;
    }

    final changedState =
        _selectedState?.abbreviation.toUpperCase() !=
        selected.abbreviation.toUpperCase();

    setState(() {
      _selectedState = selected;
      _stateCtrl.text = selected.label;
    });

    if (changedState) {
      await _loadCitiesByState(selected.abbreviation);
    }
  }

  Future<void> _selectCity() async {
    final state = _selectedState;

    if (state == null) {
      AppMessage.info(context, 'Selecione primeiro a UF.');

      return;
    }

    final selected = await CityLookupModal.show(
      context: context,
      service: _cityService,
      state: state,
      selectedCity: _selectedCity,
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      _selectedCity = selected;
      _cityCtrl.text = selected.name;
    });
  }

  Future<void> _openCompanyZoom() async {
    final token = await _tokenStorage.getAccessToken();

    if (!mounted) return;

    final company = await CompanyLookupModal.show(
      context: context,
      token: token,
      service: _companyLookupService,
    );

    if (company == null) return;

    setState(() {
      _selectedCompany = company;
      _companyCtrl.text = company.displayName;
    });
  }

  Widget _buildCompanyField() {
    return _buildTextField(
      controller: _companyCtrl,
      label: 'Empresa',
      hint: 'Selecione a empresa',
      readOnly: true,
      requiredField: true,
      onTap: _openCompanyZoom,
      suffixIcon: IconButton(
        onPressed: _openCompanyZoom,
        icon: const Icon(Icons.search),
      ),
    );
  }

  Future<void> _openUserZoom() async {
    final token = await _tokenStorage.getAccessToken();

    final user = await UserLookupModal.show(
      context: context,
      token: token ?? '',
      service: _userLookupService,
    );

    if (user == null) return;

    setState(() {
      _selectedUser = user;
      _linkedUserCtrl.text = user.name;
    });
  }

  void _clearUserLink() {
    setState(() {
      _selectedUser = null;
      _linkedUserCtrl.clear();
    });
  }

  Widget _buildUserField() {
    return _buildTextField(
      controller: _linkedUserCtrl,
      label: 'Usuario vinculado',
      hint: 'Selecione um usuario existente (opcional)',
      readOnly: true,
      onTap: _openUserZoom,
      suffixIcon: _selectedUser != null
          ? IconButton(onPressed: _clearUserLink, icon: const Icon(Icons.close))
          : IconButton(
              onPressed: _openUserZoom,
              icon: const Icon(Icons.search),
            ),
    );
  }

  Widget _buildStateField() {
    return TextFormField(
      controller: _stateCtrl,
      readOnly: true,
      onTap: _selectState,
      decoration: _inputDecoration(
        label: 'UF',
        hint: _loadingStates ? 'Carregando UFs...' : 'Selecione a UF',
        suffixIcon: IconButton(
          tooltip: 'Selecionar UF',
          onPressed: _loadingStates ? null : _selectState,
          icon: const Icon(Icons.search),
        ),
      ),
      validator: (_) {
        if (_selectedState == null || _selectedState!.abbreviation.isEmpty) {
          return 'UF e obrigatoria';
        }

        return null;
      },
    );
  }

  Widget _buildCityField() {
    return TextFormField(
      controller: _cityCtrl,
      readOnly: true,
      onTap: _selectCity,
      decoration: _inputDecoration(
        label: 'Cidade',
        hint: _selectedState == null
            ? 'Selecione uma UF primeiro'
            : _loadingCities
            ? 'Carregando cidades...'
            : 'Selecione a cidade',
        suffixIcon: IconButton(
          tooltip: 'Selecionar cidade',
          onPressed: _selectedState == null ? null : _selectCity,
          icon: const Icon(Icons.search),
        ),
      ),
      validator: (_) {
        if (_selectedCity == null || _selectedCity!.id.isEmpty) {
          return 'Cidade e obrigatoria';
        }

        return null;
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool requiredField = false,
    bool readOnly = false,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String value)? customValidator,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onTap: onTap,
      decoration: _inputDecoration(
        label: label,
        hint: hint,
        suffixIcon: suffixIcon,
      ),
      validator: (value) {
        final text = (value ?? '').trim();

        if (requiredField && text.isEmpty) {
          return '$label e obrigatorio';
        }

        if (customValidator != null) {
          return customValidator(text);
        }

        return null;
      },
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> options,
    required void Function(String? value) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: _inputDecoration(label: label),
      items: options.map((option) {
        return DropdownMenuItem<String>(
          value: option,
          child: Text(_formatOptionLabel(option)),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  String _formatOptionLabel(String value) {
    return switch (value) {
      'ACTIVE' => 'Ativo',
      'INACTIVE' => 'Inativo',
      'MASCULINO' => 'Masculino',
      'FEMININO' => 'Feminino',
      'OUTRO' => 'Outro',
      _ => value,
    };
  }

  Widget _buildSectionTitle(String title) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildFormCard({
    required String title,
    required List<Widget> children,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildSectionTitle(title), ...children],
      ),
    );
  }

  Widget _buildResponsiveFields(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        final width = isWide
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: fields.map((field) {
            return SizedBox(width: width, child: field);
          }).toList(),
        );
      },
    );
  }

  Widget _buildBody() {
    final colorScheme = Theme.of(context).colorScheme;

    if (_loadingData) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 80),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isEditing ? 'Editar profissional' : 'Cadastrar profissional',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 22),
          _buildFormCard(
            title: 'Dados pessoais',
            children: [
              _buildResponsiveFields([
                if (widget.isMasterAdmin && !widget.isEditing)
                  _buildCompanyField(),
                _buildTextField(
                  controller: _nameCtrl,
                  label: 'Nome',
                  requiredField: true,
                ),
                _buildTextField(
                  controller: _cpfCtrl,
                  label: 'CPF',
                  hint: '000.000.000-00',
                  requiredField: true,
                  inputFormatters: [_CpfInputFormatter()],
                  customValidator: (value) {
                    final digits = onlyNumbers(value);

                    if (digits.length != 11) {
                      return 'CPF deve ter 11 digitos';
                    }

                    return null;
                  },
                ),
                _buildTextField(
                  controller: _phoneCtrl,
                  label: 'Telefone',
                  hint: '(00) 00000-0000',
                  requiredField: true,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [PhoneInputFormatter()],
                  customValidator: (value) {
                    final digits = onlyNumbers(value);

                    if (digits.length < 10 || digits.length > 11) {
                      return 'Telefone invalido';
                    }

                    return null;
                  },
                ),
                _buildTextField(
                  controller: _birthDateCtrl,
                  label: 'Data de nascimento',
                  hint: 'AAAA-MM-DD',
                  readOnly: true,
                  onTap: _selectBirthDate,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                _buildDropdown(
                  label: 'Genero',
                  value: _selectedGender,
                  options: _genderOptions,
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedGender = value;
                    });
                  },
                ),
                _buildDropdown(
                  label: 'Status',
                  value: _selectedStatus,
                  options: _statusOptions,
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                ),
                _buildUserField(),
              ]),
            ],
          ),
          const SizedBox(height: 18),
          _buildFormCard(
            title: 'Endereco',
            children: [
              _buildResponsiveFields([
                _buildTextField(
                  controller: _postalCodeCtrl,
                  label: 'CEP',
                  hint: '00000-000',
                  inputFormatters: [CepInputFormatter()],
                  customValidator: (value) {
                    final digits = onlyNumbers(value);

                    if (digits.isNotEmpty && digits.length != 8) {
                      return 'CEP deve ter 8 digitos';
                    }

                    return null;
                  },
                ),
                _buildTextField(controller: _streetCtrl, label: 'Rua'),
                _buildTextField(controller: _numberCtrl, label: 'Numero'),
                _buildTextField(controller: _neighborhoodCtrl, label: 'Bairro'),
                _buildStateField(),
                _buildCityField(),
              ]),
              const SizedBox(height: 14),
              _buildTextField(
                controller: _complementCtrl,
                label: 'Complemento',
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _loading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : Text(
                      widget.isEditing
                          ? 'Salvar alteracoes'
                          : 'Cadastrar profissional',
                      style: const TextStyle(fontWeight: FontWeight.w700),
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

class _CpfInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = onlyNumbers(newValue.text);
    final limited = digits.length > 11 ? digits.substring(0, 11) : digits;

    final formatted = _format(limited);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _format(String value) {
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      if (i == 3 || i == 6) {
        buffer.write('.');
      }

      if (i == 9) {
        buffer.write('-');
      }

      buffer.write(value[i]);
    }

    return buffer.toString();
  }
}
