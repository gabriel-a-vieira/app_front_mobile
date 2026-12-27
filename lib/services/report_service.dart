import 'package:schedule_app_front/config/api_client.dart';
import 'package:dio/dio.dart';

/// Talks to the backend's `/report` endpoints. What each role may see is
/// decided there; the filters sent here can only narrow it down.
class ReportService {
  ReportService({Dio? dio, required this.baseUrl}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;
  final String baseUrl;

  /// Both dates are inclusive.
  Future<ReportOverview> overview({
    required DateTime dateFrom,
    required DateTime dateTo,
    String companyId = '',
    String professionalId = '',
  }) async {
    final response = await _dio.get(
      '$baseUrl/overview',
      queryParameters: {
        'dateFrom': _apiDate(dateFrom),
        'dateTo': _apiDate(dateTo),
        if (companyId.isNotEmpty) 'companyId': companyId,
        if (professionalId.isNotEmpty) 'professionalId': professionalId,
      },
    );

    return ReportOverview.fromJson(_map(response.data));
  }
}

class ReportOverview {
  final ReportRevenue revenue;
  final List<ProfessionalPerformance> professionals;
  final List<ServiceSales> services;
  final ReportLosses losses;

  const ReportOverview({
    required this.revenue,
    required this.professionals,
    required this.services,
    required this.losses,
  });

  factory ReportOverview.fromJson(Map<String, dynamic> json) => ReportOverview(
    revenue: ReportRevenue.fromJson(_map(json['revenue'])),
    professionals: _list(json['professionals'], ProfessionalPerformance.fromJson),
    services: _list(json['services'], ServiceSales.fromJson),
    losses: ReportLosses.fromJson(_map(json['losses'])),
  );
}

class ReportRevenue {
  final double realized;
  final double expected;
  final int completedCount;
  final int openCount;
  final int awaitingOutcomeCount;
  final double averageTicket;

  /// Null when the selected period hasn't started yet.
  final PreviousPeriod? previous;

  /// Whether each point of [series] is a month instead of a day.
  final bool monthly;
  final List<RevenuePoint> series;

  const ReportRevenue({
    required this.realized,
    required this.expected,
    required this.completedCount,
    required this.openCount,
    required this.awaitingOutcomeCount,
    required this.averageTicket,
    required this.previous,
    required this.monthly,
    required this.series,
  });

  factory ReportRevenue.fromJson(Map<String, dynamic> json) => ReportRevenue(
    realized: _toDouble(json['realized']),
    expected: _toDouble(json['expected']),
    completedCount: _toInt(json['completedCount']),
    openCount: _toInt(json['openCount']),
    awaitingOutcomeCount: _toInt(json['awaitingOutcomeCount']),
    averageTicket: _toDouble(json['averageTicket']),
    previous: json['previous'] is Map
        ? PreviousPeriod.fromJson(_map(json['previous']))
        : null,
    monthly: json['monthly'] == true,
    series: _list(json['series'], RevenuePoint.fromJson),
  );
}

class PreviousPeriod {
  final DateTime dateFrom;
  final DateTime dateTo;
  final double realized;

  const PreviousPeriod({
    required this.dateFrom,
    required this.dateTo,
    required this.realized,
  });

  factory PreviousPeriod.fromJson(Map<String, dynamic> json) => PreviousPeriod(
    dateFrom: DateTime.parse(json['dateFrom'].toString()),
    dateTo: DateTime.parse(json['dateTo'].toString()),
    realized: _toDouble(json['realized']),
  );
}

class RevenuePoint {
  final DateTime date;
  final double realized;
  final double expected;

  const RevenuePoint({
    required this.date,
    required this.realized,
    required this.expected,
  });

  double get total => realized + expected;

  factory RevenuePoint.fromJson(Map<String, dynamic> json) => RevenuePoint(
    date: DateTime.parse(json['date'].toString()),
    realized: _toDouble(json['realized']),
    expected: _toDouble(json['expected']),
  );
}

class ProfessionalPerformance {
  final String name;
  final int completedCount;
  final double realized;
  final double averageTicket;
  final int noShowCount;

  const ProfessionalPerformance({
    required this.name,
    required this.completedCount,
    required this.realized,
    required this.averageTicket,
    required this.noShowCount,
  });

  factory ProfessionalPerformance.fromJson(Map<String, dynamic> json) =>
      ProfessionalPerformance(
        name: json['name']?.toString() ?? '',
        completedCount: _toInt(json['completedCount']),
        realized: _toDouble(json['realized']),
        averageTicket: _toDouble(json['averageTicket']),
        noShowCount: _toInt(json['noShowCount']),
      );
}

class ServiceSales {
  final String name;
  final int quantity;
  final double realized;

  const ServiceSales({
    required this.name,
    required this.quantity,
    required this.realized,
  });

  factory ServiceSales.fromJson(Map<String, dynamic> json) => ServiceSales(
    name: json['name']?.toString() ?? '',
    quantity: _toInt(json['quantity']),
    realized: _toDouble(json['realized']),
  );
}

/// Rates go from 0 to 1.
class ReportLosses {
  final int noShowCount;
  final double noShowRate;
  final double noShowAmount;
  final int cancelledCount;
  final double cancellationRate;
  final double cancelledAmount;
  final int cancelledByClient;
  final int cancelledByCompany;

  /// Cancelled before the author started being recorded.
  final int cancelledByUnknown;
  final List<ClientNoShows> clients;

  const ReportLosses({
    required this.noShowCount,
    required this.noShowRate,
    required this.noShowAmount,
    required this.cancelledCount,
    required this.cancellationRate,
    required this.cancelledAmount,
    required this.cancelledByClient,
    required this.cancelledByCompany,
    required this.cancelledByUnknown,
    required this.clients,
  });

  factory ReportLosses.fromJson(Map<String, dynamic> json) => ReportLosses(
    noShowCount: _toInt(json['noShowCount']),
    noShowRate: _toDouble(json['noShowRate']),
    noShowAmount: _toDouble(json['noShowAmount']),
    cancelledCount: _toInt(json['cancelledCount']),
    cancellationRate: _toDouble(json['cancellationRate']),
    cancelledAmount: _toDouble(json['cancelledAmount']),
    cancelledByClient: _toInt(json['cancelledByClient']),
    cancelledByCompany: _toInt(json['cancelledByCompany']),
    cancelledByUnknown: _toInt(json['cancelledByUnknown']),
    clients: _list(json['clients'], ClientNoShows.fromJson),
  );
}

class ClientNoShows {
  final String name;
  final int noShowCount;
  final double amount;

  const ClientNoShows({
    required this.name,
    required this.noShowCount,
    required this.amount,
  });

  factory ClientNoShows.fromJson(Map<String, dynamic> json) => ClientNoShows(
    name: json['name']?.toString() ?? '',
    noShowCount: _toInt(json['noShowCount']),
    amount: _toDouble(json['amount']),
  );
}

String _apiDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) fromJson) =>
    value is List
    ? value.whereType<Map>().map((item) => fromJson(_map(item))).toList()
    : [];

int _toInt(dynamic value) => value is num ? value.toInt() : 0;

double _toDouble(dynamic value) => value is num ? value.toDouble() : 0;
