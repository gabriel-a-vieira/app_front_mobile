import 'package:app_front_mobile/services/company_service.dart';
import 'package:app_front_mobile/services/public_company_service.dart';
import 'package:app_front_mobile/services/company_review_service.dart';
import 'package:app_front_mobile/storage/token_storage.dart';
import 'package:app_front_mobile/utils/auth_gate.dart';
import 'package:app_front_mobile/utils/app_message.dart';
import 'package:app_front_mobile/widgets/company_services_tab.dart';
import 'package:app_front_mobile/widgets/company_professionals_tab.dart';
import 'package:app_front_mobile/widgets/company_reviews_tab.dart';
import 'package:app_front_mobile/widgets/service_booking_modal.dart';
import 'package:app_front_mobile/theme/app_colors.dart';
import 'package:app_front_mobile/widgets/common/company_cover.dart';
import 'package:app_front_mobile/widgets/common/surface_card.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_front_mobile/widgets/company_products_tab.dart';
import 'package:app_front_mobile/widgets/app_scaffold.dart';
import 'package:app_front_mobile/config/api_config.dart';

class CompanyDetailPage extends StatefulWidget {
  final CompanySummary company;

  const CompanyDetailPage({super.key, required this.company});

  @override
  State<CompanyDetailPage> createState() => _CompanyDetailPageState();
}

class _CompanyDetailPageState extends State<CompanyDetailPage> {
  final _companyReviewService = CompanyReviewService(
    baseUrl: ApiConfig.baseUrl,
  );

  final _publicCompanyService = PublicCompanyService(
    baseUrl: '${ApiConfig.baseUrl}/public/company',
  );

  final _companyService = CompanyService(
    baseUrl: '${ApiConfig.baseUrl}/company',
  );

  final _tokenStorage = TokenStorage();

  PublicCompanyDetail? _companyDetail;

  bool _loadingCompanyDetail = true;

  bool _favorited = false;
  bool _togglingFavorite = false;

  String _selectedTab = 'services';

  CompanyReviewSummary _reviewSummary = const CompanyReviewSummary(
    average: 0,
    total: 0,
  );

  bool _loadingReviewSummary = true;

  String get _displayName {
    if (widget.company.tradeName.trim().isNotEmpty) {
      return widget.company.tradeName.trim();
    }

    return widget.company.legalName.trim();
  }

  @override
  void initState() {
    super.initState();

    _favorited = widget.company.favorited;

    _loadCompanyDetail();
    _loadReviewSummary();
  }

  Future<void> _loadReviewSummary() async {
    try {
      final summary = await _companyReviewService.findSummary(
        companyId: widget.company.id,
      );

      if (!mounted) return;

      setState(() {
        _reviewSummary = summary;
        _loadingReviewSummary = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingReviewSummary = false;
      });
    }
  }

  Future<void> _loadCompanyDetail() async {
    try {
      final token = await _tokenStorage.getAccessToken();

      final detail = await _publicCompanyService.findDetail(
        companyId: widget.company.id,
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _companyDetail = detail;
        _favorited = detail.favorited;
        _loadingCompanyDetail = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingCompanyDetail = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final logged = await AuthGate.requireLogin(
      context,
      reason: 'Você precisa estar logado para favoritar um estabelecimento.',
    );

    if (!logged || !mounted) {
      return;
    }

    if (_togglingFavorite) {
      return;
    }

    setState(() {
      _togglingFavorite = true;
    });

    try {
      final token = await _tokenStorage.getAccessToken();

      final favorited = await _companyService.toggleFavorite(
        token: token ?? '',
        id: widget.company.id,
      );

      if (!mounted) return;

      setState(() {
        _favorited = favorited;
        _togglingFavorite = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _togglingFavorite = false;
      });

      AppMessage.apiError(context, e);
    }
  }

  Future<void> _openMainSchedule() async {
    final logged = await AuthGate.requireLogin(
      context,
      reason: 'Você precisa estar logado para realizar um agendamento.',
    );

    if (!logged || !mounted) {
      return;
    }

    setState(() {
      _selectedTab = 'services';
    });

    AppMessage.info(
      context,
      'Selecione um serviço para continuar o agendamento.',
    );
  }

  Future<void> _scheduleService(PublicCompanyServiceOption service) async {
    final logged = await AuthGate.requireLogin(
      context,
      reason: 'Você precisa estar logado para agendar este serviço.',
    );

    if (!logged || !mounted) {
      return;
    }

    final scheduled = await ServiceBookingModal.show(
      context: context,
      companyId: widget.company.id,
      companyName: _displayName,
      service: service,
    );

    if (scheduled == true && mounted) {
      AppMessage.success(context, 'Seu horário foi agendado.');
    }
  }

  /*
   * Abre o endereço da empresa no Google Maps.
   */
  Future<void> _openGoogleMaps() async {
    final address = _companyDetail?.address;

    if (address == null) {
      return;
    }

    String query;

    if (address.latitude != null && address.longitude != null) {
      query = '${address.latitude},${address.longitude}';
    } else {
      query = address.formattedAddress;
    }

    if (query.trim().isEmpty) {
      return;
    }

    final uri = Uri.parse(
      'https://www.google.com/maps/search/'
      '?api=1&query=${Uri.encodeComponent(query)}',
    );

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      AppMessage.info(context, 'Não foi possível abrir o Google Maps.');
    }
  }

  /*
   * Método único para Instagram, Facebook,
   * Website e TikTok.
   *
   * Também aceita links cadastrados sem
   * "https://".
   */
  Future<void> _openExternalUrl(String? value) async {
    if (value == null || value.trim().isEmpty) {
      return;
    }

    String url = value.trim();

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }

    final uri = Uri.tryParse(url);

    if (uri == null || !uri.hasScheme) {
      if (!mounted) return;

      AppMessage.info(context, 'Link inválido.');

      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened && mounted) {
        AppMessage.info(context, 'Não foi possível abrir o link.');
      }
    } catch (_) {
      if (!mounted) return;

      AppMessage.info(context, 'Não foi possível abrir o link.');
    }
  }

  void _selectTab(String key) {
    setState(() {
      _selectedTab = key;
    });
  }

  String _amenityLabel(String amenity) {
    switch (amenity) {
      case 'WIFI':
        return 'Wi-fi';

      case 'PARKING':
        return 'Estacionamento';

      case 'ACCESSIBILITY':
        return 'Acessibilidade';

      case 'CHILD_FRIENDLY':
        return 'Atende crianças';

      case 'AIR_CONDITIONING':
        return 'Ar-condicionado';

      case 'PET_FRIENDLY':
        return 'Aceita pets';

      default:
        return _formatEnumLabel(amenity);
    }
  }

  IconData _amenityIcon(String amenity) {
    switch (amenity) {
      case 'WIFI':
        return Icons.wifi;

      case 'PARKING':
        return Icons.local_parking;

      case 'ACCESSIBILITY':
        return Icons.accessible;

      case 'CHILD_FRIENDLY':
        return Icons.child_friendly;

      case 'AIR_CONDITIONING':
        return Icons.ac_unit;

      case 'PET_FRIENDLY':
        return Icons.pets_outlined;

      default:
        return Icons.check_circle_outline;
    }
  }

  /*
   * Caso um novo enum seja criado no backend
   * e ainda não exista tradução específica
   * no frontend, evita mostrar algo como:
   *
   * PRIVATE_ROOM
   *
   * e mostra:
   *
   * Private Room
   */
  String _formatEnumLabel(String value) {
    final normalized = value.trim();

    if (normalized.isEmpty) {
      return '';
    }

    final words = normalized
        .toLowerCase()
        .split('_')
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return normalized;
    }

    return words
        .map((word) {
          if (word.length == 1) {
            return word.toUpperCase();
          }

          return '${word[0].toUpperCase()}'
              '${word.substring(1)}';
        })
        .join(' ');
  }

  String _dayLabel(String day) {
    switch (day) {
      case 'MONDAY':
        return 'Segunda-feira';

      case 'TUESDAY':
        return 'Terça-feira';

      case 'WEDNESDAY':
        return 'Quarta-feira';

      case 'THURSDAY':
        return 'Quinta-feira';

      case 'FRIDAY':
        return 'Sexta-feira';

      case 'SATURDAY':
        return 'Sábado';

      case 'SUNDAY':
        return 'Domingo';

      default:
        return day;
    }
  }

  String _todayDayWeek() {
    switch (DateTime.now().weekday) {
      case DateTime.monday:
        return 'MONDAY';

      case DateTime.tuesday:
        return 'TUESDAY';

      case DateTime.wednesday:
        return 'WEDNESDAY';

      case DateTime.thursday:
        return 'THURSDAY';

      case DateTime.friday:
        return 'FRIDAY';

      case DateTime.saturday:
        return 'SATURDAY';

      case DateTime.sunday:
        return 'SUNDAY';

      default:
        return '';
    }
  }

  String _formatHour(String value) {
    if (value.length >= 5) {
      return value.substring(0, 5);
    }

    return value;
  }

  String _paymentLabel(String payment) {
    switch (payment) {
      case 'CASH':
        return 'Dinheiro';

      case 'PIX':
        return 'PIX';

      case 'BANK_TRANSFER':
        return 'Transferência bancária';

      case 'CREDIT_CARD':
        return 'Cartão de Crédito';

      case 'DEBIT_CARD':
        return 'Cartão de Débito';

      default:
        return _formatEnumLabel(payment);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 980;

                final main = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMainImage(context),
                    const SizedBox(height: 22),
                    _buildHeader(context, isMobile: isMobile),
                    const SizedBox(height: 28),
                    _buildTabs(context),
                    const SizedBox(height: 20),
                    _buildSelectedTabContent(),
                    _buildAmenitiesSection(context),
                  ],
                );

                if (isMobile) {
                  return Column(
                    children: [
                      main,
                      const SizedBox(height: 32),
                      _buildSidebar(context),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: main),
                    const SizedBox(width: 28),
                    Expanded(flex: 4, child: _buildSidebar(context)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, {required bool isMobile}) {
    final colorScheme = Theme.of(context).colorScheme;
    final todayHours = _todayHours();

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _displayName,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildRatingHeader(context),
            if (widget.company.typeLabel.isNotEmpty)
              _buildHeaderDetail(
                context,
                Icons.storefront_outlined,
                widget.company.typeLabel,
              ),
            if (todayHours != null)
              _buildHeaderDetail(context, Icons.schedule, todayHours),
          ],
        ),
      ],
    );

    final favorite = IconButton.outlined(
      tooltip: _favorited ? 'Remover dos favoritos' : 'Favoritar',
      onPressed: _toggleFavorite,
      style: IconButton.styleFrom(
        fixedSize: const Size(46, 46),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      icon: Icon(
        _favorited ? Icons.favorite : Icons.favorite_border,
        color: colorScheme.favorite,
      ),
    );

    final schedule = FilledButton.icon(
      onPressed: _openMainSchedule,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.calendar_month_outlined, size: 20),
      label: const Text('Agendar agora'),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          info,
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: schedule),
              const SizedBox(width: 12),
              favorite,
            ],
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: info),
        const SizedBox(width: 16),
        favorite,
        const SizedBox(width: 12),
        schedule,
      ],
    );
  }

  Widget _buildHeaderDetail(BuildContext context, IconData icon, String text) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text, style: TextStyle(color: color, fontSize: 14)),
        ),
      ],
    );
  }

  /// "Hoje: 08:00 - 12:00, 14:00 - 18:00", or null when the company has no
  /// opening hours registered.
  String? _todayHours() {
    final days = _companyDetail?.openingHours ?? [];

    if (days.isEmpty) return null;

    final intervals = days
        .where((day) => day.dayWeek == _todayDayWeek())
        .expand((day) => day.intervals)
        .map((i) => '${_formatHour(i.startTime)} - ${_formatHour(i.endTime)}')
        .join(', ');

    return intervals.isEmpty ? 'Fechado hoje' : 'Hoje: $intervals';
  }

  Widget _buildRatingHeader(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_loadingReviewSummary) {
      return SizedBox(
        width: 70,
        height: 18,
        child: LinearProgressIndicator(
          minHeight: 2,
          backgroundColor: Colors.transparent,
          color: colorScheme.primary,
        ),
      );
    }

    if (_reviewSummary.total == 0) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star_border,
            color: colorScheme.onSurface.withOpacity(0.55),
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(
            'Sem avaliações',
            style: TextStyle(
              color: colorScheme.onSurface.withOpacity(0.65),
              fontSize: 14,
            ),
          ),
        ],
      );
    }

    return InkWell(
      onTap: () {
        _selectTab('reviews');
      },
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, color: Theme.of(context).colorScheme.rating, size: 18),
            const SizedBox(width: 6),
            Text(
              _reviewSummary.average.toStringAsFixed(1),
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.78),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '(${_reviewSummary.total})',
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.52),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainImage(BuildContext context) {
    final imageUrl = (_companyDetail?.imageUrl ?? widget.company.imageUrl)
        .trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: CompanyCover(
        imageUrl: imageUrl,
        name: _displayName,
        // Without a photo, a shorter band: the services matter more
        height: imageUrl.isEmpty ? 160 : 340,
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    const tabs = [
      (key: 'services', label: 'Serviços'),
      (key: 'professionals', label: 'Profissionais'),
      (key: 'products', label: 'Produtos'),
      (key: 'reviews', label: 'Avaliações'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: tabs.map((tab) {
            final selected = _selectedTab == tab.key;

            return InkWell(
              onTap: () => _selectTab(tab.key),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.fromLTRB(2, 6, 2, 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected
                          ? colorScheme.primary
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  tab.label,
                  style: TextStyle(
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        Divider(color: colorScheme.outlineVariant, height: 1),
      ],
    );
  }

  Widget _buildSelectedTabContent() {
    final companyId = widget.company.id;

    switch (_selectedTab) {
      case 'services':
        return CompanyServicesTab(
          companyId: companyId,
          onSchedule: _scheduleService,
        );

      case 'professionals':
        return CompanyProfessionalsTab(companyId: companyId);

      case 'reviews':
        return CompanyReviewsTab(companyId: companyId);

      case 'products':
        return CompanyProductsTab(companyId: companyId);

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildAmenitiesSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final amenities = _companyDetail?.amenities ?? [];

    if (amenities.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comodidades',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: amenities.map((amenity) {
              return Chip(
                avatar: Icon(
                  _amenityIcon(amenity),
                  size: 18,
                  color: colorScheme.primary,
                ),
                label: Text(_amenityLabel(amenity)),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final detail = _companyDetail;

    final hasPayments = (detail?.paymentMethods ?? []).isNotEmpty;
    final hasSocial = _socialLinks(detail).isNotEmpty;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLocationSection(context),
          _sidebarDivider(context),
          _buildOpeningHoursSection(context),
          if (hasPayments) ...[
            _sidebarDivider(context),
            _buildPaymentSection(context),
          ],
          if (hasSocial) ...[
            _sidebarDivider(context),
            _buildSocialSection(context),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationSection(BuildContext context) {
    final address = _companyDetail?.address;

    final hasAddress =
        address != null && address.formattedAddress.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Localização',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 12),

              if (_loadingCompanyDetail)
                const Text('Carregando...')
              else
                Text(
                  hasAddress
                      ? address.formattedAddress
                      : 'Endereço não informado',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.76),
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(width: 14),

        IconButton(
          tooltip: 'Abrir no Google Maps',
          onPressed: hasAddress ? _openGoogleMaps : null,
          icon: const Icon(Icons.navigation_outlined),
        ),
      ],
    );
  }

  Widget _buildOpeningHoursSection(BuildContext context) {
    final days = _companyDetail?.openingHours ?? [];

    final today = _todayDayWeek();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Horário de atendimento',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 18),

        if (_loadingCompanyDetail)
          const Center(child: CircularProgressIndicator())
        else if (days.isEmpty)
          const Text('Horários não informados')
        else
          ...days.map((day) {
            final isToday = day.dayWeek == today;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(_dayLabel(day.dayWeek)),

                        if (isToday)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.success.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Hoje',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.success,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  if (day.intervals.isEmpty)
                    const Text('Fechado')
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: day.intervals.map((interval) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            '${_formatHour(interval.startTime)}'
                            ' - '
                            '${_formatHour(interval.endTime)}',
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPaymentSection(BuildContext context) {
    final payments = _companyDetail?.paymentMethods ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Formas de pagamento',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 16),

        Wrap(
            spacing: 10,
            runSpacing: 10,
            children: payments.map((payment) {
              return Chip(label: Text(_paymentLabel(payment)));
            }).toList(),
          ),
      ],
    );
  }

  List<_SocialLink> _socialLinks(PublicCompanyDetail? detail) {
    if (detail == null) return const [];

    return [
      _SocialLink(
        tooltip: 'Instagram',
        icon: FontAwesomeIcons.instagram,
        url: detail.instagramUrl,
      ),
      _SocialLink(
        tooltip: 'Site',
        icon: FontAwesomeIcons.globe,
        url: detail.websiteUrl,
      ),
      _SocialLink(
        tooltip: 'Facebook',
        icon: FontAwesomeIcons.facebookF,
        url: detail.facebookUrl,
      ),
      _SocialLink(
        tooltip: 'TikTok',
        icon: FontAwesomeIcons.tiktok,
        url: detail.tiktokUrl,
      ),
    ].where((item) => item.url.trim().isNotEmpty).toList();
  }

  Widget _buildSocialSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Redes sociais',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _socialLinks(_companyDetail).map((social) {
            return IconButton.filled(
              tooltip: social.tooltip,
              onPressed: () => _openExternalUrl(social.url),
              style: IconButton.styleFrom(
                fixedSize: const Size(42, 42),
                backgroundColor: colorScheme.surfaceContainerHighest,
                foregroundColor: colorScheme.onSurface,
              ),
              icon: FaIcon(social.icon, size: 18),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _sidebarDivider(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Divider(
        color: Theme.of(context).colorScheme.outline.withOpacity(0.18),
        height: 1,
      ),
    );
  }
}

class _SocialLink {
  final String tooltip;
  final FaIconData icon;
  final String url;

  const _SocialLink({
    required this.tooltip,
    required this.icon,
    required this.url,
  });
}
