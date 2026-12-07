class FieldFlags {
  const FieldFlags({
    required this.maskedCall,
    required this.cashCollect,
    required this.documentScan,
    required this.custody,
    required this.shiftFaceMatch,
    required this.offlineSync,
  });

  final bool maskedCall;
  final bool cashCollect;
  final bool documentScan;
  final bool custody;
  final bool shiftFaceMatch;
  final bool offlineSync;

  factory FieldFlags.fromJson(Map<String, dynamic> json) => FieldFlags(
    maskedCall: json['maskedCall'] == true,
    cashCollect: json['cashCollect'] == true,
    documentScan: json['documentScan'] == true,
    custody: json['custody'] == true,
    shiftFaceMatch: json['shiftFaceMatch'] == true,
    offlineSync: json['offlineSync'] == true,
  );
}

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.minAndroidBuild,
    required this.minIosBuild,
    required this.forceUpdate,
    required this.featureFlags,
    required this.publishedAt,
    this.storeUrlAndroid,
    this.storeUrlIos,
    this.supportPhone,
    this.opsPhone,
    this.geofenceDefaultRadiusMeters = 200,
    this.geofenceMaxAccuracyMeters = 100,
  });

  final String environment;
  final int minAndroidBuild;
  final int minIosBuild;
  final bool forceUpdate;
  final String? storeUrlAndroid;
  final String? storeUrlIos;
  final String? supportPhone;
  final String? opsPhone;
  final int geofenceDefaultRadiusMeters;
  final int geofenceMaxAccuracyMeters;
  final FieldFlags featureFlags;
  final String publishedAt;

  static const demo = AppConfig(
    environment: 'demo',
    minAndroidBuild: 1,
    minIosBuild: 1,
    forceUpdate: false,
    supportPhone: '+902124440026',
    opsPhone: '+902124440026',
    featureFlags: FieldFlags(
      maskedCall: false,
      cashCollect: true,
      documentScan: false,
      custody: false,
      shiftFaceMatch: false,
      offlineSync: true,
    ),
    publishedAt: '2026-08-25T17:00:00.000Z',
  );

  bool get isDemo => environment == 'demo';

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      environment: json['environment'] as String? ?? 'demo',
      minAndroidBuild: (json['minAndroidBuild'] as num?)?.toInt() ?? 1,
      minIosBuild: (json['minIosBuild'] as num?)?.toInt() ?? 1,
      forceUpdate: json['forceUpdate'] == true,
      storeUrlAndroid: json['storeUrlAndroid'] as String?,
      storeUrlIos: json['storeUrlIos'] as String?,
      supportPhone: json['supportPhone'] as String?,
      opsPhone: json['opsPhone'] as String?,
      geofenceDefaultRadiusMeters:
          (json['geofenceDefaultRadiusMeters'] as num?)?.toInt() ?? 200,
      geofenceMaxAccuracyMeters:
          (json['geofenceMaxAccuracyMeters'] as num?)?.toInt() ?? 100,
      featureFlags: FieldFlags.fromJson(
        Map<String, dynamic>.from(json['featureFlags'] as Map? ?? const {}),
      ),
      publishedAt:
          json['publishedAt'] as String? ??
          DateTime.now().toUtc().toIso8601String(),
    );
  }
}

class PresignResult {
  const PresignResult({
    required this.mediaId,
    required this.uploadUrl,
    required this.headers,
    required this.alreadyUploaded,
  });

  final String mediaId;
  final String uploadUrl;
  final Map<String, String> headers;
  final bool alreadyUploaded;

  factory PresignResult.fromJson(Map<String, dynamic> json) => PresignResult(
    mediaId: json['mediaId'] as String? ?? '',
    uploadUrl: json['uploadUrl'] as String? ?? '',
    headers: {
      for (final e in (json['headers'] as Map? ?? const {}).entries)
        '${e.key}': '${e.value}',
    },
    alreadyUploaded: json['alreadyUploaded'] == true,
  );
}

class MaskedCallDto {
  const MaskedCallDto({
    required this.mode,
    required this.sessionId,
    required this.expiresAt,
    this.dialNumber = '',
    this.message,
  });

  /// `originated`: Solveline already ringing; do not open `tel:`.
  /// `dial`: mock / fallback; app may dial [dialNumber].
  final String mode;
  final String dialNumber;
  final String sessionId;
  final String expiresAt;
  final String? message;

  bool get originated => mode == 'originated';

  factory MaskedCallDto.fromJson(Map<String, dynamic> json) => MaskedCallDto(
    mode: json['mode'] as String? ?? 'dial',
    dialNumber: json['dialNumber'] as String? ?? '',
    sessionId: json['sessionId'] as String? ?? '',
    expiresAt: json['expiresAt'] as String? ?? '',
    message: json['message'] as String?,
  );
}

class SyncBatchResult {
  const SyncBatchResult({required this.clientEventId, required this.status});
  final String clientEventId;
  final String status;
}

class ShiftDto {
  const ShiftDto({
    required this.id,
    required this.status,
    required this.startedAt,
    this.vehiclePlate,
    this.endedAt,
  });

  final String id;
  final String status;
  final String startedAt;
  final String? vehiclePlate;
  final String? endedAt;

  bool get isOpen => status == 'active' || status == 'paused';

  factory ShiftDto.fromJson(Map<String, dynamic> json) => ShiftDto(
    id: json['id'] as String? ?? '',
    status: json['status'] as String? ?? 'closed',
    startedAt: json['startedAt'] as String? ?? '',
    vehiclePlate: json['vehiclePlate'] as String?,
    endedAt: json['endedAt'] as String?,
  );
}

class TokenPair {
  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime refreshExpiresAt;
}

class WeekWindow {
  const WeekWindow({
    required this.weekday,
    required this.start,
    required this.end,
  });

  final int weekday;
  final String start;
  final String end;

  factory WeekWindow.fromJson(Map<String, dynamic> json) => WeekWindow(
    weekday: (json['weekday'] as num?)?.toInt() ?? 1,
    start: json['start'] as String? ?? '09:00',
    end: json['end'] as String? ?? '18:00',
  );
}

const _weekdays = ['', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String hoursFromWeekly(List<WeekWindow> weekly) {
  if (weekly.isEmpty) return '—';
  final first = weekly.first;
  final sameHours = weekly.every(
    (w) => w.start == first.start && w.end == first.end,
  );
  String label(int weekday) {
    final i = weekday < 1 ? 1 : (weekday > 7 ? 7 : weekday);
    return _weekdays[i];
  }

  if (sameHours && weekly.length >= 5) {
    return '${label(weekly.first.weekday)}–${label(weekly.last.weekday)} ${first.start}–${first.end}';
  }
  return [for (final w in weekly) '${label(w.weekday)} ${w.start}–${w.end}']
      .join(' · ');
}

class CourierAvailabilityDto {
  const CourierAvailabilityDto({
    required this.status,
    required this.vehicle,
    required this.employmentType,
    required this.city,
    required this.weekly,
    this.district,
    this.updatedAt,
  });

  final String status;
  final String vehicle;
  final String employmentType;
  final String city;
  final String? district;
  final List<WeekWindow> weekly;
  final String? updatedAt;

  String get vehicleLabel => switch (vehicle) {
    'CAR' => 'Otomobil',
    'MOTORCYCLE' => 'Motosiklet',
    'BICYCLE' => 'Bisiklet',
    'ON_FOOT' => 'Yaya',
    'VAN' => 'Van',
    _ => vehicle,
  };

  String get employmentLabel => switch (employmentType) {
    'FULL_TIME' => 'Tam zamanlı',
    'PART_TIME' => 'Yarı zamanlı',
    'SEASONAL' => 'Sezonluk',
    _ => employmentType,
  };

  String get statusLabel => switch (status) {
    'AVAILABLE' => 'Müsait',
    'UNAVAILABLE' => 'Müsait değil',
    'ON_SHIFT' => 'Vardiyada',
    'ON_BREAK' => 'Molada',
    _ => status,
  };

  String get hoursLabel => hoursFromWeekly(weekly);

  factory CourierAvailabilityDto.fromJson(Map<String, dynamic> json) {
    final raw = json['weekly'] as List? ?? const [];
    return CourierAvailabilityDto(
      status: json['status'] as String? ?? 'AVAILABLE',
      vehicle: json['vehicle'] as String? ?? 'CAR',
      employmentType: json['employmentType'] as String? ?? 'PART_TIME',
      city: json['city'] as String? ?? 'Denizli',
      district: json['district'] as String?,
      weekly: [
        for (final row in raw)
          if (row is Map) WeekWindow.fromJson(Map<String, dynamic>.from(row)),
      ],
      updatedAt: json['updatedAt'] as String?,
    );
  }
}

class CourierDocumentDto {
  const CourierDocumentDto({
    required this.id,
    required this.type,
    required this.label,
    required this.status,
  });

  final String id;
  final String type;
  final String label;
  final String status;

  factory CourierDocumentDto.fromJson(Map<String, dynamic> json) =>
      CourierDocumentDto(
        id: json['id'] as String? ?? '',
        type: json['type'] as String? ?? 'OTHER',
        label: json['label'] as String? ?? json['type'] as String? ?? 'Belge',
        status: json['status'] as String? ?? 'PENDING',
      );
}

class RouteStopDto {
  const RouteStopDto({
    required this.taskId,
    required this.sequence,
    this.etaAt,
    this.distanceMeters,
    this.durationSeconds,
  });

  final String taskId;
  final int sequence;
  final String? etaAt;
  final int? distanceMeters;
  final int? durationSeconds;

  factory RouteStopDto.fromJson(Map<String, dynamic> json) => RouteStopDto(
    taskId: json['taskId'] as String? ?? '',
    sequence: (json['sequence'] as num?)?.toInt() ?? 0,
    etaAt: json['etaAt'] as String?,
    distanceMeters: (json['distanceMeters'] as num?)?.toInt(),
    durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
  );
}

/// Mirrors `Route` in packages/contracts/src/shift.ts — the response shape
/// of `GET /v1/routes/current` (apps/api/src/routes/routing.ts).
class RoutePlanDto {
  const RoutePlanDto({
    required this.id,
    required this.mode,
    required this.stops,
    this.geometry,
    this.computedAt,
  });

  final String id;

  /// `sequence_only` (no real engine), `distance_optimized` (real OSRM
  /// distances, Faz 2 reordered) or `traffic_aware` (Faz 1.5, not built).
  final String mode;

  /// Encoded polyline (see lib/geo.dart#decodePolyline); null in sequence_only mode.
  final String? geometry;
  final String? computedAt;
  final List<RouteStopDto> stops;

  int get totalDistanceMeters =>
      stops.fold(0, (sum, s) => sum + (s.distanceMeters ?? 0));
  int get totalDurationSeconds =>
      stops.fold(0, (sum, s) => sum + (s.durationSeconds ?? 0));

  bool get hasRealGeometry => geometry != null && geometry!.isNotEmpty;

  /// Demo / interceptor tohumu — OSRM `/trip` Güney turu
  /// (kurye → Mehmet → Ahmet → Elif → Fatma). Precision 5.
  static const demoGeometry =
      r'imygFejlpDo@p@Yl@Gh@Cf@G\ORmA|@WDk@@g@Fo@L{@CWNU^a@PWIOGi@@yBZ_BD_ALcAk@k@QM]Uo@KOa@MQEEAo@Oa@E_@EiAK{@WSOOM[E{BAKKYIMJB[@GFWTu@BM^w@@YIS?QLc@@k@BYHm@JeA[PIFIDO?C?E@EBQJWHKHi@BUDWZ_@\[@c@Iw@Sc@MsBm@oAYcBKQPYXa@z@b@WZCt@RlCvAv@~@Xj@Tb@BDbAhBPVr@`Al@^PBK|@Gn@GZEXAROfDMhAEr@B^XGl@HN@h@Fn@TT\j@`A@^P|@Rh@\`@Vp@\VBDRt@PlAL^HJH@BEFJVIJIPIPKPIJKLKJMVMLMNGJKLBP?HDRNTRLLTXHD\VVVPPNJNLJGFKFSB[?_@@UGWESM[SUOOIIMMQUH@v@l@Zd@d@bA|@fATJ`@p@p@v@j@j@XXf@LlAt@dAj@^PTLT`@Jj@Ln@?d@Cr@An@B~@E`AIp@Gz@Mz@En@?j@I`A[jAITKZYdAMVGVAt@Rf@Lf@P\VPVTBTA`@BZNb@P\Jh@A`@Eb@Cr@BVDd@?h@Er@?h@B\GX?f@?h@Mh@Ff@L^Bb@Gb@Mv@';

  factory RoutePlanDto.demo({DateTime? now}) {
    var eta = now ?? DateTime.now().toUtc();
    RouteStopDto stop(
      String taskId,
      int sequence,
      int? distanceMeters,
      int? durationSeconds,
    ) {
      if (durationSeconds != null) {
        eta = eta.add(Duration(seconds: durationSeconds));
      }
      return RouteStopDto(
        taskId: taskId,
        sequence: sequence,
        etaAt: eta.toIso8601String(),
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
      );
    }

    return RoutePlanDto(
      id: 'demo-route',
      mode: 'distance_optimized',
      geometry: demoGeometry,
      computedAt: (now ?? DateTime.now().toUtc()).toIso8601String(),
      stops: [
        stop('t3', 0, 1435, 219),
        stop('t1', 1, 1486, 196),
        stop('t2', 2, 1026, 281),
        stop('t4', 3, 592, 213),
      ],
    );
  }

  factory RoutePlanDto.fromJson(Map<String, dynamic> json) {
    final raw = json['stops'] as List? ?? const [];
    return RoutePlanDto(
      id: json['id'] as String? ?? '',
      mode: json['mode'] as String? ?? 'sequence_only',
      geometry: json['geometry'] as String?,
      computedAt: json['computedAt'] as String?,
      stops: [
        for (final row in raw)
          if (row is Map) RouteStopDto.fromJson(Map<String, dynamic>.from(row)),
      ],
    );
  }
}

/// Mirrors `CustodyItem` in packages/contracts/src/custody.ts.
class CustodyItemDto {
  const CustodyItemDto({
    required this.id,
    required this.type,
    required this.description,
    required this.quantity,
    required this.acquiredAt,
    this.barcode,
    this.amount,
    this.taskId,
    this.warehouseId,
    this.transferItemId,
    this.transferNumber,
    this.sourceName,
  });

  final String id;
  final String type;
  final String? barcode;
  final String description;
  final int quantity;
  final double? amount;
  final String? taskId;
  final String acquiredAt;

  /// Panel `GET courier-custody` — şubeye iade için `warehouseId` gerekir.
  final String? warehouseId;

  /// Panel `courier-custody/pending` kabul bekleyen devir kalemi
  /// (`itemId`); uyuşmazlık bildiriminde `transferItemId`. Eldeki
  /// gönderilerde yoktur.
  final String? transferItemId;

  /// Devir numarası (`transferNumber`); kabul bekleyen kalemde dolu.
  final String? transferNumber;

  /// Zimmeti gönderen birim ya da kurye (`unitName` / `fromCourierName`).
  final String? sourceName;

  /// İş ortağı ya da depo bu kalemi kuryeye zimmetledi; kurye okutarak
  /// kabul edene kadar bekler.
  bool get awaitsAccept => transferItemId != null;

  factory CustodyItemDto.fromJson(Map<String, dynamic> json) => CustodyItemDto(
    id: json['id'] as String? ?? '',
    type: json['type'] as String? ?? 'parcel',
    barcode: json['barcode'] as String?,
    description: json['description'] as String? ?? '',
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    amount: (json['amount'] as num?)?.toDouble(),
    taskId: json['taskId'] as String? ?? json['shipmentId'] as String?,
    acquiredAt: json['acquiredAt'] as String? ?? '',
    warehouseId: json['warehouseId'] as String?,
  );
}

/// Mirrors `CustodyHandoverResponse` — result of `POST /v1/custody/handover`.
class CustodyHandoverResultDto {
  const CustodyHandoverResultDto({
    required this.handoverId,
    required this.remaining,
    required this.appliedAt,
  });

  final String handoverId;
  final List<CustodyItemDto> remaining;
  final String appliedAt;

  factory CustodyHandoverResultDto.fromJson(Map<String, dynamic> json) {
    final raw = json['remaining'] as List? ?? const [];
    return CustodyHandoverResultDto(
      handoverId: json['handoverId'] as String? ?? '',
      remaining: [
        for (final row in raw)
          if (row is Map)
            CustodyItemDto.fromJson(Map<String, dynamic>.from(row)),
      ],
      appliedAt: json['appliedAt'] as String? ?? '',
    );
  }
}

class SupportTicketDto {
  const SupportTicketDto({
    required this.id,
    required this.reference,
    required this.category,
    required this.subject,
    required this.body,
    required this.status,
    required this.priority,
    required this.createdAt,
    this.taskId,
  });

  final String id;
  final String reference;
  final String category;
  final String subject;
  final String body;
  final String status;
  final String priority;
  final String createdAt;
  final String? taskId;

  String get statusLabel => switch (status) {
    'open' => 'Açık',
    'in_progress' => 'İşlemde',
    'resolved' => 'Çözüldü',
    'closed' => 'Kapalı',
    _ => status,
  };

  String get categoryLabel => supportCategoryLabel(category);

  factory SupportTicketDto.fromJson(Map<String, dynamic> json) =>
      SupportTicketDto(
        id: json['id'] as String? ?? json['caseId'] as String? ?? '',
        reference: json['reference'] as String? ??
            json['caseNumber'] as String? ??
            '',
        category: json['category'] as String? ?? 'OTHER',
        subject: json['subject'] as String? ?? '',
        body: json['body'] as String? ?? json['message'] as String? ?? '',
        status: (json['status'] as String? ??
                json['statusCode'] as String? ??
                'open')
            .toLowerCase(),
        priority: (json['priority'] as String? ??
                json['priorityCode'] as String? ??
                'normal')
            .toLowerCase(),
        createdAt: json['createdAt'] as String? ?? '',
        taskId: json['taskId'] as String? ?? json['shipmentId'] as String?,
      );
}

class TrainingModuleDto {
  const TrainingModuleDto({
    required this.id,
    required this.title,
    required this.body,
    required this.sortOrder,
    required this.completed,
    this.summary,
    this.completedAt,
    this.mandatory = false,
    this.overdue = false,
  });

  final String id;
  final String title;
  final String? summary;
  final String body;
  final int sortOrder;
  final bool completed;
  final String? completedAt;

  /// Zorunlu eğitim. Tamamlanmamış olması hiçbir işlemi engellemez
  /// (backend kuralı); yalnız uyarı gösterilir.
  final bool mandatory;
  final bool overdue;

  factory TrainingModuleDto.fromJson(Map<String, dynamic> json) =>
      TrainingModuleDto(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        summary: json['summary'] as String?,
        body: json['body'] as String? ?? '',
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        completed: json['completed'] as bool? ?? false,
        completedAt: json['completedAt'] as String?,
      );
}

String supportCategoryLabel(String category) => switch (category) {
  'APP_ISSUE' => 'Uygulama',
  'ADDRESS_PROBLEM' => 'Adres',
  'RECIPIENT_UNREACHABLE' => 'Alıcıya ulaşılamıyor',
  'VEHICLE' => 'Araç',
  'ACCIDENT' => 'Kaza',
  'SECURITY' => 'Güvenlik',
  'PAYMENT' => 'Ödeme',
  'EXPEDITE' => 'Hızlandırma',
  'OTHER' => 'Diğer',
  _ => category,
};

const supportCategories = [
  'APP_ISSUE',
  'ADDRESS_PROBLEM',
  'RECIPIENT_UNREACHABLE',
  'VEHICLE',
  'ACCIDENT',
  'SECURITY',
  'PAYMENT',
  'OTHER',
];

class CourierDocumentListDto {
  const CourierDocumentListDto({
    required this.items,
    required this.completedCount,
    required this.requiredCount,
  });

  final List<CourierDocumentDto> items;
  final int completedCount;
  final int requiredCount;

  String get summary {
    final done = items
        .where((d) => d.status == 'COMPLETED')
        .map((d) => d.label)
        .toList();
    if (done.isEmpty) {
      if (requiredCount <= 0) return '—';
      return '$completedCount / $requiredCount belge';
    }
    if (completedCount >= requiredCount || done.length == items.length) {
      return '${done.join(' ve ')} tamam';
    }
    return '$completedCount / $requiredCount belge';
  }

  factory CourierDocumentListDto.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List? ?? const [];
    return CourierDocumentListDto(
      items: [
        for (final row in raw)
          if (row is Map)
            CourierDocumentDto.fromJson(Map<String, dynamic>.from(row)),
      ],
      completedCount: (json['completedCount'] as num?)?.toInt() ?? 0,
      requiredCount: (json['requiredCount'] as num?)?.toInt() ?? 0,
    );
  }
}
