import 'package:schedule_app_front/services/schedule_block_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

/// The API's end is exclusive, so the mapping between "last day" on screen and
/// endAt on the wire is where an off-by-one would block (or free) a wrong day.
void main() {
  ScheduleBlock parse(String startAt, String endAt, {String? professionalId}) {
    return ScheduleBlock.fromJson({
      'id': 'b1',
      'professionalId': professionalId,
      'startAt': startAt,
      'endAt': endAt,
    });
  }

  test('a midnight-to-midnight block is all-day and ends the day before', () {
    final block = parse('2026-12-24T00:00:00', '2027-01-01T00:00:00');

    expect(block.isAllDay, isTrue);
    expect(block.lastDay, DateTime(2026, 12, 31));
    expect(block.isWholeCompany, isTrue);
    expect(block.affectedAppointments, 0);
  });

  test('a block with hours keeps its own end date', () {
    final block = parse(
      '2026-12-24T14:00:00',
      '2026-12-24T16:30:00',
      professionalId: 'p1',
    );

    expect(block.isAllDay, isFalse);
    expect(block.lastDay, DateTime(2026, 12, 24));
    expect(block.isWholeCompany, isFalse);
  });

  test('the request omits an empty professional and sends local date-times', () {
    final json = ScheduleBlockRequest(
      companyId: '',
      professionalId: '',
      startAt: DateTime(2026, 12, 24),
      endAt: DateTime(2026, 12, 25),
      reason: 'Feriado',
    ).toJson();

    expect(json, {
      'startAt': '2026-12-24T00:00:00',
      'endAt': '2026-12-25T00:00:00',
      'reason': 'Feriado',
    });
  });

  test('deleteMany sends the ids explicitly as JSON', () async {
    registerFallbackValue(Options());
    final dio = MockDio();
    when(
      () => dio.delete(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((_) async => Response(requestOptions: RequestOptions()));

    await ScheduleBlockService(dio: dio, baseUrl: '/b').deleteMany(['b1']);

    final options =
        verify(
              () => dio.delete(
                '/b',
                data: ['b1'],
                options: captureAny(named: 'options'),
              ),
            ).captured.single
            as Options;
    expect(options.contentType, Headers.jsonContentType);
  });
}
