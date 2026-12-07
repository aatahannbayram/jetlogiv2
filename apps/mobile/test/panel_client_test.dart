import 'package:dijigoo_kurye/api/panel_client.dart';
import 'package:dijigoo_kurye/api/panel_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fixture shaped exactly like jetlogi-panel's real `GET courier-tasks`
/// response (verified by reading `courier-tasks/route.ts` in the panel
/// repo) — not our own `apps/api` `/v1/tasks` shape, see
/// docs/05-panel-entegrasyonu.md.
Map<String, dynamic> _taskRow({
  String id = 's-1',
  String statusCode = 'COURIER_ASSIGNED',
}) => {
  'id': id,
  'shipmentNumber': 'JLG-1001',
  'externalReference': 'EXT-1',
  'statusCode': statusCode,
  'statusReasonCode': null,
  'recipientName': 'Ahmet Yılmaz',
  'recipientPhone': '+905551112233',
  'destination': {
    'countryCode': 'TR',
    'cityCode': '20',
    'districtCode': '2001',
    'address': 'Cumhuriyet Cd. 1 · Güney · 20000',
    'latitude': '38.100000',
    'longitude': '29.000000',
    'geoPrecision': 'ROOFTOP',
    'usableForProximity': true,
  },
  'plannedDeliveryAt': '2026-09-06T12:00:00.000Z',
  'createdAt': '2026-09-05T09:00:00.000Z',
  'packageCount': 2,
  'totalWeight': '3.5',
  'order': {'id': 'o-1', 'orderNumber': 'ORD-1', 'customerReference': null},
  'customer': {'code': 'CUST-1', 'displayName': 'Borusan'},
  'service': {'code': 'STD', 'name': 'Standart'},
  'product': {
    'code': 'PRD-STD',
    'name': 'Standart Teslimat',
    'inventoryTrackingCode': null,
  },
  'assignment': {
    'typeCode': 'PRIMARY',
    'statusCode': 'ACCEPTED',
    'assignedAt': '2026-09-05T09:05:00.000Z',
  },
};

Dio _mockDio(
  Map<String, dynamic> Function(RequestOptions options) respond, {
  int statusCode = 200,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://panel.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: statusCode,
            data: respond(options),
          ),
        );
      },
    ),
  );
  return dio;
}

void main() {
  group('DTO parsing (courier-tasks/route.ts şekli)', () {
    test('PanelCourierTaskDto tüm alanları okur', () {
      final task = PanelCourierTaskDto.fromJson(_taskRow());
      expect(task.id, 's-1');
      expect(task.shipmentNumber, 'JLG-1001');
      expect(task.statusCode, 'COURIER_ASSIGNED');
      expect(task.recipientName, 'Ahmet Yılmaz');
      expect(task.destination.address, contains('Cumhuriyet'));
      expect(task.destination.hasCoordinates, isTrue);
      expect(task.destination.latitude, closeTo(38.1, 0.0001));
      expect(task.customerDisplayName, 'Borusan');
      expect(task.assignmentStatusCode, 'ACCEPTED');
      expect(task.packageCount, 2);
    });

    test('eksik destination/customer/assignment kırmadan boş döner', () {
      final task = PanelCourierTaskDto.fromJson({
        'id': 's-2',
        'shipmentNumber': 'JLG-1002',
        'statusCode': 'CREATED',
      });
      expect(task.destination.hasCoordinates, isFalse);
      expect(task.customerDisplayName, isNull);
      expect(task.assignmentStatusCode, isNull);
    });

    test('PanelCourierTaskListDto summary + tasks birlikte parse eder', () {
      final list = PanelCourierTaskListDto.fromJson({
        'tasks': [_taskRow(id: 's-1'), _taskRow(id: 's-2')],
        'summary': {'total': 2, 'created': 0, 'planned': 2, 'today': 1},
      });
      expect(list.tasks.map((t) => t.id), ['s-1', 's-2']);
      expect(list.summary.total, 2);
      expect(list.summary.today, 1);
    });

    test(
      'PanelTaskActionResultDto accept/start/finalize bayraklarını ayırt eder',
      () {
        expect(
          PanelTaskActionResultDto.fromJson({'alreadyAccepted': true}).already,
          isTrue,
        );
        expect(
          PanelTaskActionResultDto.fromJson({
            'alreadyStarted': false,
            'workflowState': 'OUT_FOR_DELIVERY',
          }).workflowState,
          'OUT_FOR_DELIVERY',
        );
      },
    );
  });

  group('PanelApi istekleri', () {
    test('fetchTasks doğru query parametreleriyle GET atar', () async {
      late Uri seen;
      final dio = _mockDio((options) {
        seen = options.uri;
        return {
          'success': true,
          'data': {
            'tasks': [_taskRow()],
            'summary': {'total': 1, 'created': 0, 'planned': 1, 'today': 0},
          },
        };
      });
      final api = PanelApi(dio);
      final result = await api.fetchTasks(
        page: 2,
        pageSize: 10,
        status: 'COURIER_ASSIGNED',
      );
      expect(seen.path, '/courier-tasks');
      expect(seen.queryParameters['page'], '2');
      expect(seen.queryParameters['pageSize'], '10');
      expect(seen.queryParameters['status'], 'COURIER_ASSIGNED');
      expect(result.tasks.single.shipmentNumber, 'JLG-1001');
    });

    test('acceptTask POST atar ve alreadyAccepted döner', () async {
      String? seenPath;
      final dio = _mockDio((options) {
        seenPath = options.path;
        return {
          'success': true,
          'data': {'alreadyAccepted': false},
        };
      });
      final result = await PanelApi(dio).acceptTask('s-1');
      expect(seenPath, '/courier-tasks/s-1/accept');
      expect(result.already, isFalse);
    });

    test('startTask body\'e latitude/longitude/capturedAt koyar', () async {
      Map<String, dynamic>? seenBody;
      final dio = _mockDio((options) {
        seenBody = Map<String, dynamic>.from(options.data as Map);
        return {
          'success': true,
          'data': {
            'alreadyStarted': false,
            'workflowState': 'OUT_FOR_DELIVERY',
          },
        };
      });
      final result = await PanelApi(dio)
          .startTask('s-1', latitude: 38.1, longitude: 29.0, accuracy: 12);
      expect(seenBody!['latitude'], 38.1);
      expect(seenBody!['longitude'], 29.0);
      expect(seenBody!['accuracy'], 12);
      expect(seenBody!['capturedAt'], isNotNull);
      expect(result.workflowState, 'OUT_FOR_DELIVERY');
    });

    test('finalizeTask FAILED için reasonCode gönderir', () async {
      Map<String, dynamic>? seenBody;
      final dio = _mockDio((options) {
        // Finalize öncesi kanıt listesi GET'i de buradan geçer.
        if (options.method == 'POST') {
          seenBody = Map<String, dynamic>.from(options.data as Map);
        }
        return {
          'success': true,
          'data': {'alreadyFinalized': false, 'currentStateCode': 'REDELIVERY'},
        };
      });
      final result = await PanelApi(dio).finalizeTask(
        's-1',
        outcome: 'FAILED',
        idempotencyKey: 'key-finalize-1',
        reasonCode: 'RECIPIENT_NOT_AT_ADDRESS',
      );
      expect(seenBody!['resultCode'], 'DELIVERY_FAILED');
      // Eski `outcome` alanı yeni istemcide gönderilmez.
      expect(seenBody!.containsKey('outcome'), isFalse);
      expect(seenBody!['reasonCode'], 'RECIPIENT_NOT_AT_ADDRESS');
      expect(seenBody!.containsKey('otpEvidenceId'), isFalse);
      // FAILED terminal değil — motor REDELIVERY'ye düşürebilir (bkz. §2).
      expect(result.currentStateCode, 'REDELIVERY');
    });

    test('uploadTaskEvidence multipart evidence ucuna gider', () async {
      String? path;
      String? idem;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            path = options.path;
            idem = options.headers['Idempotency-Key'] as String?;
            expect(options.data, isA<FormData>());
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'success': true,
                  'data': {'evidenceId': 'ev-9'},
                },
              ),
            );
          },
        ),
      );
      final id = await PanelApi(dio).uploadTaskEvidence(
        shipmentId: 's-1',
        bytes: const [1, 2, 3],
        filename: 'a.jpg',
        evidenceType: 'PHOTO',
      );
      expect(path, '/courier-tasks/s-1/evidence');
      expect(idem, isNotEmpty);
      expect(id, 'ev-9');
    });

    test('finalizeTask teslimde otpEvidenceId gider', () async {
      Map<String, dynamic>? seenBody;
      final dio = _mockDio((options) {
        // Finalize öncesi kanıt listesi GET'i de buradan geçer.
        if (options.method == 'POST') {
          seenBody = Map<String, dynamic>.from(options.data as Map);
        }
        return {
          'success': true,
          'data': {'alreadyFinalized': false, 'currentStateCode': 'DELIVERED'},
        };
      });
      await PanelApi(dio).finalizeTask(
        's-1',
        outcome: 'DELIVERED',
        idempotencyKey: 'key-finalize-2',
        otpEvidenceId: 'ev-1',
        receivedBy: 'Kendisi',
      );
      expect(seenBody!['resultCode'], 'DELIVERED');
      expect(seenBody!['otpEvidenceId'], 'ev-1');
      expect(seenBody!['receivedByName'], 'Kendisi');
      expect(seenBody!.containsKey('reasonCode'), isFalse);
    });

    test('yüklenen kanıt id\'leri finalize\'da evidenceIds olarak gider, '
        'konum hassasiyeti yüklemede gider', () async {
      final fields = <String, String>{};
      Map<String, dynamic>? finalizeBody;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.endsWith('/evidence')) {
              final form = options.data as FormData;
              for (final f in form.fields) {
                fields[f.key] = f.value;
              }
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 201,
                  data: {
                    'success': true,
                    'data': {
                      'evidence': {'id': 'ev-${fields.length}'},
                    },
                  },
                ),
              );
              return;
            }
            finalizeBody = Map<String, dynamic>.from(options.data as Map);
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {'currentStateCode': 'DELIVERED'},
                },
              ),
            );
          },
        ),
      );
      final api = PanelApi(dio);
      final id = await api.uploadTaskEvidence(
        shipmentId: 's-1',
        bytes: const [1, 2, 3],
        filename: 'a.jpg',
        evidenceType: 'PHOTO',
        requirementCode: 'DOOR',
        latitude: 41.1,
        longitude: 29.0,
        accuracy: 12.5,
        capturedAt: DateTime.utc(2026, 10, 29),
      );
      expect(fields['evidenceType'], 'PHOTO');
      expect(fields['requirementCode'], 'DOOR');
      expect(fields['accuracy'], '12.5');
      expect(fields['capturedAt'], isNotNull);
      expect(api.knownEvidenceIds('s-1'), [id]);

      await api.finalizeTask(
        's-1',
        outcome: 'DELIVERED',
        idempotencyKey: 'key-finalize-3',
      );
      expect(finalizeBody!['evidenceIds'], [id]);
      // Başarılı finalize sonrası liste temizlenir.
      expect(api.knownEvidenceIds('s-1'), isEmpty);
    });

    test(
      'bellekte kanıt yoksa finalize sunucudaki kanıt listesini gönderir',
      () async {
        Map<String, dynamic>? finalizeBody;
        final dio = _mockDio((options) {
          if (options.method == 'GET') {
            return {
              'success': true,
              'data': {
                'evidences': [
                  {'id': 'ev-a'},
                  {'id': 'ev-b'},
                ],
              },
            };
          }
          finalizeBody = Map<String, dynamic>.from(options.data as Map);
          return {
            'success': true,
            'data': {'currentStateCode': 'DELIVERED'},
          };
        });
        await PanelApi(dio).finalizeTask(
          's-2',
          outcome: 'DELIVERED',
          idempotencyKey: 'key-finalize-4',
        );
        expect(finalizeBody!['evidenceIds'], ['ev-a', 'ev-b']);
      },
    );

    test('canonical hata kodu PanelApiException olarak fırlatılır', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://panel.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 409,
                  data: {
                    'success': false,
                    'error': {'code': 'CURRENT_ASSIGNMENT_NOT_FOUND'},
                  },
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );
      await expectLater(
        () => PanelApi(dio).acceptTask('s-1'),
        throwsA(
          isA<PanelApiException>().having(
            (e) => e.code,
            'code',
            'CURRENT_ASSIGNMENT_NOT_FOUND',
          ),
        ),
      );
    });

    test('fetchSession 401\'de null döner (throw etmez)', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://panel.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: 401),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );
      final session = await PanelApi(dio).fetchSession();
      expect(session, isNull);
    });

    test(
      'login identifier/password ile POST courier-auth/login atar',
      () async {
        String? seenPath;
        Map<String, dynamic>? seenBody;
        final dio = _mockDio((options) {
          seenPath = options.path;
          seenBody = Map<String, dynamic>.from(options.data as Map);
          return {
            'success': true,
            'data': {
              'courier': {
                'id': 'c-1',
                'courierCode': 'DGC-1',
                'fullName': 'Ayşe Kurye',
              },
            },
          };
        });
        final profile = await PanelApi(dio)
            .login(identifier: 'kurye@dijigoo.test', password: 'secret');
        expect(seenPath, '/courier-auth/login');
        expect(seenBody!['identifier'], 'kurye@dijigoo.test');
        expect(seenBody!['password'], 'secret');
        expect(profile.fullName, 'Ayşe Kurye');
        expect(profile.courierCode, 'DGC-1');
      },
    );

    test('hasStoredSession cookie jar\'sız her zaman false', () async {
      final api = PanelApi(Dio());
      expect(await api.hasStoredSession, isFalse);
    });

    test('fetchCustody GET courier-custody items okur', () async {
      late Uri seen;
      final dio = _mockDio((options) {
        seen = options.uri;
        return {
          'success': true,
          'data': {
            'items': [
              {
                'id': 'u-1',
                'shipmentId': 's-1',
                'barcode': 'SN-1',
                'description': 'Koli',
                'quantity': 1,
                'warehouseId': 'wh-1',
                'acquiredAt': '2026-09-07T10:00:00.000Z',
              },
            ],
          },
        };
      });
      final items = await PanelApi(dio).fetchCustody();
      expect(seen.path, '/courier-custody/pending');
      expect(items.single.id, 'u-1');
      expect(items.single.barcode, 'SN-1');
      expect(items.single.taskId, 's-1');
      expect(items.single.warehouseId, 'wh-1');
    });

    test(
      'fetchCustody devir kalemini kaynağıyla, eldekini ayrı okur',
      () async {
        final dio = _mockDio(
          (_) => {
            'success': true,
            'data': {
              'items': [
                {
                  'itemId': 'it-1',
                  'shipmentId': 's-1',
                  'shipmentNumber': 'SN-1',
                  'recipientName': 'Ayşe',
                  'transferNumber': 'TR-77',
                  'unitName': 'Güney Acente',
                  'since': '2026-12-07T09:00:00.000Z',
                },
              ],
              'held': [
                {'shipmentId': 's-9', 'shipmentNumber': 'SN-9'},
              ],
            },
          },
        );
        final items = await PanelApi(dio).fetchCustody();
        final pending = items.firstWhere((c) => c.barcode == 'SN-1');
        expect(pending.awaitsAccept, isTrue);
        expect(pending.transferItemId, 'it-1');
        expect(pending.transferNumber, 'TR-77');
        expect(pending.sourceName, 'Güney Acente');
        final held = items.firstWhere((c) => c.barcode == 'SN-9');
        expect(held.awaitsAccept, isFalse);
      },
    );

    test('returnCustodyUnit warehouseId gönderir', () async {
      String? seenPath;
      Map<String, dynamic>? seenBody;
      final dio = _mockDio((options) {
        seenPath = options.path;
        seenBody = Map<String, dynamic>.from(options.data as Map);
        return {
          'success': true,
          'data': {'alreadyReturned': false, 'statusCode': 'RETURNED'},
        };
      });
      final result = await PanelApi(dio)
          .returnCustodyUnit('u-1', warehouseId: 'wh-1', note: 'iş ortağı');
      expect(seenPath, '/courier-custody/return');
      expect(seenBody!['shipmentIds'], ['u-1']);
      expect(seenBody!['targetUnitId'], 'wh-1');
      expect(result.already, isFalse);
      expect(result.statusCode, 'RETURNED');
    });

    test('createTicket clientEventId ve body gönderir', () async {
      Map<String, dynamic>? seenBody;
      final dio = _mockDio((options) {
        seenBody = Map<String, dynamic>.from(options.data as Map);
        return {
          'success': true,
          'data': {
            'alreadyCreated': false,
            'ticket': {
              'id': 'tk-1',
              'reference': 'TKT-260907-ABC',
              'category': 'ADDRESS_PROBLEM',
              'subject': 'Kapı yok',
              'body': 'Numara yok',
              'status': 'open',
              'priority': 'high',
              'createdAt': '2026-09-07T10:00:00.000Z',
              'taskId': 's-1',
            },
          },
        };
      });
      final ticket = await PanelApi(dio).createTicket(
        clientEventId: 'evt-1',
        category: 'ADDRESS_PROBLEM',
        subject: 'Kapı yok',
        body: 'Numara yok',
        taskId: 's-1',
      );
      expect(seenBody!['idempotencyKey'], 'evt-1');
      expect(seenBody!['category'], 'TICKET');
      expect(seenBody!['message'], 'Numara yok');
      expect(seenBody!['shipmentId'], 's-1');
      expect(ticket.reference, 'TKT-260907-ABC');
      expect(ticket.status, 'open');
    });
  });

  group('Yazma sözleşmesi (courier-guide §5)', () {
    Dio rejecting(int status, Map<String, dynamic> error) {
      final dio = Dio(BaseOptions(baseUrl: 'http://panel.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: status,
                  data: {'success': false, 'error': error},
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );
      return dio;
    }

    test('anahtarı zorunlu uçlar Idempotency-Key gönderir', () async {
      final keys = <String, String?>{};
      final dio = _mockDio((options) {
        keys[options.path] = options.headers['Idempotency-Key'] as String?;
        return {'success': true, 'data': <String, dynamic>{}};
      });
      final api = PanelApi(dio);
      await api.finalizeTask(
        's-1',
        outcome: 'DELIVERED',
        idempotencyKey: 'key-finalize-3',
      );
      await api.markNotificationRead('n-1');
      await api.markAllNotificationsRead();
      await api.completeTraining('tr-1');
      expect(keys['/courier-tasks/s-1/finalize'], 'key-finalize-3');
      for (final path in [
        '/courier-notifications/n-1/read',
        '/courier-notifications/read-all',
        '/courier-trainings/tr-1/complete',
      ]) {
        expect(keys[path]?.length, greaterThanOrEqualTo(8), reason: path);
      }
    });

    test('görev listesinde 401 PanelApiException olur', () async {
      await expectLater(
        () =>
            PanelApi(rejecting(401, {'code': 'UNAUTHENTICATED'})).fetchTasks(),
        throwsA(
          isA<PanelApiException>().having((e) => e.statusCode, 'status', 401),
        ),
      );
    });

    test('hata ek alanları error içinden okunur', () async {
      PanelApiException? locked;
      try {
        await PanelApi(
          rejecting(423, {
            'code': 'ACCOUNT_TEMPORARILY_LOCKED',
            'message': 'Hesap kilitli.',
            'remainingAttempts': 0,
            'lockedUntil': '2026-10-13T09:15:00.000Z',
          }),
        ).login(identifier: 'k@example.com', password: 'x');
      } on PanelApiException catch (e) {
        locked = e;
      }
      expect(locked?.remainingAttempts, 0);
      expect(locked?.lockedUntil, DateTime.utc(2026, 10, 13, 9, 15));
      expect(locked?.serverMessage, 'Hesap kilitli.');

      PanelApiException? missing;
      try {
        await PanelApi(
          rejecting(422, {
            'code': 'DELIVERY_REQUIREMENTS_MISSING',
            'missing': [
              {'type': 'PHOTO', 'code': 'DELIVERY', 'required': 1, 'actual': 0},
              {'type': 'OTP'},
            ],
          }),
        ).finalizeTask(
          's-1',
          outcome: 'DELIVERED',
          idempotencyKey: 'key-12345',
        );
      } on PanelApiException catch (e) {
        missing = e;
      }
      expect(missing?.missing, ['PHOTO', 'OTP']);
      expect(missing?.isRetryable, isFalse);
    });
  });
}
