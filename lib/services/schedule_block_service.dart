import 'package:schedule_app_front/config/api_client.dart';
import 'package:dio/dio.dart';

/// Talks to the backend's `/schedule-block` endpoints. The Authorization
/// header comes from [ApiClient]'s interceptor.
class ScheduleBlockService {
  ScheduleBlockService({Dio? dio, required this.baseUrl})
    : _dio = dio ?? ApiClient.dio;

  final Dio _dio;
  final String baseUrl;

  Future<ScheduleBlockPage> findAll({
    required int page,
    required int size,
    String search = '',
    bool includePast = false,
  }) async {
    final response = await _dio.get(
      baseUrl,
      queryParameters: {
        'page': page,
        'size': size,
        'includePast': includePast,
        if (search.isNotEmpty) 'search': search,
      },
    );

    return ScheduleBlockPage.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<ScheduleBlock> findById(String id) async {
    final response = await _dio.get('$baseUrl/$id');

    return ScheduleBlock.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// Creates the block, or updates it when [id] is given. The returned block
  /// carries [ScheduleBlock.affectedAppointments].
  Future<ScheduleBlock> save({
    String? id,
    required ScheduleBlockRequest request,
  }) async {
    final response = id == null
        ? await _dio.post(baseUrl, data: request.toJson())
        : await _dio.put('$baseUrl/$id', data: request.toJson());

    return ScheduleBlock.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<void> deleteMany(List<String> ids) async {
    await _dio.delete(
      baseUrl,
      data: ids,
      // Dio doesn't detect a List<String> body as JSON on its own.
      options: Options(contentType: Headers.jsonContentType),
    );
  }
}

class ScheduleBlockPage {
  final List<ScheduleBlock> content;
  final int number;
  final bool last;

  const ScheduleBlockPage({
    required this.content,
    required this.number,
    required this.last,
  });

  factory ScheduleBlockPage.fromJson(Map<String, dynamic> json) {
    final rawContent = json['content'];

    return ScheduleBlockPage(
      content: rawContent is List
          ? rawContent
                .whereType<Map>()
                .map(
                  (item) =>
                      ScheduleBlock.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : [],
      number: (json['number'] as num?)?.toInt() ?? 0,
      last: json['last'] == true,
    );
  }
}

class ScheduleBlock {
  final String id;
  final String companyId;
  final String companyName;

  /// Empty when the block applies to every professional of the company.
  final String professionalId;
  final String professionalName;

  final DateTime startAt;

  /// Exclusive: a block covering whole days ends at 00:00 of the next day.
  final DateTime endAt;

  final String reason;

  /// Active appointments already booked inside the period; only filled in the
  /// response of a save.
  final int affectedAppointments;

  const ScheduleBlock({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.professionalId,
    required this.professionalName,
    required this.startAt,
    required this.endAt,
    required this.reason,
    this.affectedAppointments = 0,
  });

  bool get isWholeCompany => professionalId.isEmpty;

  bool get isAllDay => _isMidnight(startAt) && _isMidnight(endAt);

  /// Last day actually covered, i.e. what the user picked as the end date.
  DateTime get lastDay => isAllDay
      ? DateTime(endAt.year, endAt.month, endAt.day - 1)
      : DateTime(endAt.year, endAt.month, endAt.day);

  factory ScheduleBlock.fromJson(Map<String, dynamic> json) {
    return ScheduleBlock(
      id: json['id']?.toString() ?? '',
      companyId: json['companyId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      professionalId: json['professionalId']?.toString() ?? '',
      professionalName: json['professionalName']?.toString() ?? '',
      startAt: DateTime.parse(json['startAt'].toString()),
      endAt: DateTime.parse(json['endAt'].toString()),
      reason: json['reason']?.toString() ?? '',
      affectedAppointments:
          (json['affectedAppointments'] as num?)?.toInt() ?? 0,
    );
  }
}

class ScheduleBlockRequest {
  final String companyId;
  final String professionalId;
  final DateTime startAt;
  final DateTime endAt;
  final String reason;

  const ScheduleBlockRequest({
    required this.companyId,
    required this.professionalId,
    required this.startAt,
    required this.endAt,
    required this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      if (companyId.isNotEmpty) 'companyId': companyId,
      if (professionalId.isNotEmpty) 'professionalId': professionalId,
      'startAt': _toApiDateTime(startAt),
      'endAt': _toApiDateTime(endAt),
      'reason': reason,
    };
  }
}

bool _isMidnight(DateTime value) => value.hour == 0 && value.minute == 0;

/// "yyyy-MM-ddTHH:mm:ss" with no offset, the shape of a Java LocalDateTime.
String _toApiDateTime(DateTime value) =>
    value.toIso8601String().substring(0, 19);
