import 'package:app_front_mobile/services/public_company_service.dart';
import 'package:app_front_mobile/widgets/common/surface_card.dart';
import 'package:flutter/material.dart';
import 'package:app_front_mobile/config/api_config.dart';

class CompanyServicesTab extends StatefulWidget {
  final String companyId;

  final void Function(PublicCompanyServiceOption service) onSchedule;

  const CompanyServicesTab({
    super.key,
    required this.companyId,
    required this.onSchedule,
  });

  @override
  State<CompanyServicesTab> createState() => _CompanyServicesTabState();
}

class _CompanyServicesTabState extends State<CompanyServicesTab> {
  final _service = PublicCompanyService(
    baseUrl: '${ApiConfig.baseUrl}/public/company',
  );

  bool _loading = true;

  List<PublicCompanyServiceOption> _services = [];

  @override
  void initState() {
    super.initState();

    _load();
  }

  Future<void> _load() async {
    try {
      final result = await _service.findServices(companyId: widget.companyId);

      if (!mounted) return;

      setState(() {
        _services = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  String _price(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_loading) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_services.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(child: Text('Nenhum serviço disponível')),
      );
    }

    return Column(
      children: _services.map((service) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SurfaceCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      if (service.description.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          service.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.onSurface.withOpacity(0.62),
                            fontSize: 13,
                          ),
                        ),
                      ],

                      const SizedBox(height: 7),

                      Row(
                        children: [
                          Icon(
                            Icons.schedule,
                            size: 15,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${service.durationMinutes} min',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            _price(service.price),
                            style: TextStyle(
                              color: colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                SizedBox(
                  height: 38,
                  child: FilledButton(
                    onPressed: () => widget.onSchedule(service),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Agendar'),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
