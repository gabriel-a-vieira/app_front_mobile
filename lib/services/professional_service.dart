import 'package:dio/dio.dart';
import 'package:schedule_app_front/config/api_client.dart';

class ProfessionalService {
  ProfessionalService({Dio? dio, required this.baseUrl})
    : _dio = dio ?? ApiClient.dio;

  final Dio _dio;
  final String baseUrl;

  Future<ProfessionalPage> findAll({
    required String token,
    required int page,
    required int size,
    ProfessionalSearchFilters filters = const ProfessionalSearchFilters(),
  }) async {
    final response = await _dio.get(
      baseUrl,
      queryParameters: {
        'page': page,
        'size': size,
        if (filters.search.isNotEmpty) 'search': filters.search,
        if (filters.name.isNotEmpty) 'name': filters.name,
        if (filters.cpfCnpj.isNotEmpty) 'cpfCnpj': filters.cpfCnpj,
        if (filters.phone.isNotEmpty) 'phone': filters.phone,
        if (filters.city.isNotEmpty) 'city': filters.city,
        if (filters.state.isNotEmpty) 'state': filters.state,
        if (filters.status.isNotEmpty) 'status': filters.status,
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return ProfessionalPage.fromJson(response.data);
  }

  Future<ProfessionalSummary> findById({
    required String token,
    required String id,
  }) async {
    final response = await _dio.get(
      '$baseUrl/$id',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return ProfessionalSummary.fromJson(response.data);
  }

  Future<void> createProfessional({
    required String token,
    required ProfessionalRequest request,
  }) async {
    final response = await _dio.post(
      baseUrl,
      data: request.toJson(),
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Erro ao cadastrar profissional');
    }
  }

  Future<void> updateProfessional({
    required String token,
    required String id,
    required ProfessionalRequest request,
  }) async {
    final response = await _dio.put(
      '$baseUrl/$id',
      data: request.toJson(),
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Erro ao atualizar profissional');
    }
  }

  Future<void> deleteProfessionals({
    required String token,
    required List<String> ids,
  }) async {
    final response = await _dio.delete(
      baseUrl,
      data: ids,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 204 && response.statusCode != 200) {
      throw Exception('Erro ao excluir profissionais');
    }
  }
}

class ProfessionalSearchFilters {
  final String search;
  final String name;
  final String cpfCnpj;
  final String phone;
  final String city;
  final String state;
  final String status;

  const ProfessionalSearchFilters({
    this.search = '',
    this.name = '',
    this.cpfCnpj = '',
    this.phone = '',
    this.city = '',
    this.state = '',
    this.status = 'ALL',
  });

  bool get hasAdvancedFilters {
    return name.isNotEmpty ||
        cpfCnpj.isNotEmpty ||
        phone.isNotEmpty ||
        city.isNotEmpty ||
        state.isNotEmpty ||
        status != 'ALL';
  }

  ProfessionalSearchFilters copyWith({
    String? search,
    String? name,
    String? cpfCnpj,
    String? phone,
    String? city,
    String? state,
    String? status,
  }) {
    return ProfessionalSearchFilters(
      search: search ?? this.search,
      name: name ?? this.name,
      cpfCnpj: cpfCnpj ?? this.cpfCnpj,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      state: state ?? this.state,
      status: status ?? this.status,
    );
  }
}

class ProfessionalPage {
  final List<ProfessionalSummary> content;
  final int number;
  final int totalPages;
  final bool last;

  ProfessionalPage({
    required this.content,
    required this.number,
    required this.totalPages,
    required this.last,
  });

  factory ProfessionalPage.fromJson(Map json) {
    final contentData = json['content'];

    return ProfessionalPage(
      content: contentData is List
          ? contentData
                .whereType<Map>()
                .map((item) => ProfessionalSummary.fromJson(item))
                .toList()
          : [],
      number: json['number'] is int ? json['number'] as int : 0,
      totalPages: json['totalPages'] is int ? json['totalPages'] as int : 0,
      last: json['last'] is bool ? json['last'] as bool : true,
    );
  }
}

class ProfessionalSummary {
  final String id;
  final String personId;
  final String name;
  final String cpfCnpj;
  final String phone;
  final String birthDate;
  final String gender;
  final String status;
  final String street;
  final String number;
  final String postalCode;
  final String complement;
  final String neighborhood;
  final String city;
  final String state;
  final String cityId;
  final String userId;
  final String userName;
  final String userEmail;

  ProfessionalSummary({
    required this.id,
    required this.personId,
    required this.name,
    required this.cpfCnpj,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.status,
    required this.street,
    required this.number,
    required this.postalCode,
    required this.complement,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.cityId,
    this.userId = '',
    this.userName = '',
    this.userEmail = '',
  });

  factory ProfessionalSummary.fromJson(Map json) {
    return ProfessionalSummary(
      id: json['id']?.toString() ?? '',
      personId: json['personId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      cpfCnpj: json['cpfCnpj']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      birthDate: json['birthDate']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      street: json['street']?.toString() ?? '',
      number: json['number']?.toString() ?? '',
      postalCode: json['postalCode']?.toString() ?? '',
      complement: json['complement']?.toString() ?? '',
      neighborhood: json['neighborhood']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      cityId: json['cityId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? '',
      userEmail: json['userEmail']?.toString() ?? '',
    );
  }
}

class ProfessionalRequest {
  final String name;
  final String cpfCnpj;
  final String phone;
  final String birthDate;
  final String gender;
  final String status;

  final String street;
  final String number;
  final String postalCode;
  final String complement;
  final String neighborhood;
  final String city;
  final String state;
  final String cityId;
  final String? userId;
  final String? companyId;

  ProfessionalRequest({
    required this.name,
    required this.cpfCnpj,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.status,
    required this.street,
    required this.number,
    required this.postalCode,
    required this.complement,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.cityId,
    this.userId,
    this.companyId,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'cpfCnpj': cpfCnpj,
      'phone': phone,
      'birthDate': birthDate.isEmpty ? null : birthDate,
      'gender': gender,
      'status': status,
      'userId': userId,
      'companyId': companyId,
      'address': {
        'street': street,
        'number': number,
        'postalCode': postalCode,
        'complement': complement,
        'neighborhood': neighborhood,
        'city': city,
        'state': state,
        'cityId': cityId,
      },
    };
  }
}
