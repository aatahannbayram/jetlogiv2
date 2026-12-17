import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../capture_check.dart';
import '../local_image.dart';
import '../locate.dart';
import '../motion.dart';
import '../scan.dart';
import '../theme.dart';
import '../ui/layout.dart';
import '../ui/status.dart';
import '../widgets.dart';
import 'doa_controller.dart';
import 'doa_dbys.dart';
import 'doa_live.dart';
import 'doa_media.dart';
import 'doa_models.dart';
import 'doa_tracking.dart';
import 'doa_ui.dart';
import 'doa_visits.dart';

/// Yeni işletme başvurusu: 8 kısa adım. Her adım tek bir işi sorar, neden
/// sorduğunu söyler ve devam etmek için neyin eksik olduğunu açıkça yazar.
/// Taslak her değişiklikte kaydedilir; sihirbazdan çıkmak veri kaybettirmez.
class DoaWizardScreen extends ConsumerStatefulWidget {
  const DoaWizardScreen({super.key, this.initialStep = 0});

  /// Açılış adımı. Uygulama hep 0'dan açar; test doğrudan adıma gider.
  final int initialStep;

  @override
  ConsumerState<DoaWizardScreen> createState() => _DoaWizardScreenState();
}

class _DoaWizardScreenState extends ConsumerState<DoaWizardScreen> {
  late int _step = widget.initialStep;
  bool _forward = true;

  DoaDraft? get _draft => ref.read(doaProvider).draft;

  void _edit(DoaDraft next) => ref.read(doaProvider).edit(next);

  /// İşletme başvuru istemiyor, kapalı ya da yetkili yok: yalnız ziyaret.
  Future<void> _recordVisitOnly() async {
    FocusScope.of(context).unfocus();
    final saved = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Dg.surface1,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // 1.20.0 kataloğu varsa yeni ekran (neden + tabela fotoğrafı);
      // yoksa eski sonuç listesi aynen durur.
      builder: (_) => ref.read(doaProvider).noMembershipReady
          ? const DoaNoMembershipSheet()
          : const _VisitOutcomeSheet(),
    );
    if (saved == null || !mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).maybePop();
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved)));
  }

  bool _stepOk(DoaDraft draft) => switch (_step) {
    0 => draft.firmOk,
    1 => draft.businessOk,
    2 => draft.addressOk,
    3 => draft.contactOk,
    4 => draft.photosOk,
    5 => draft.documentsOk,
    6 => draft.ekbOk,
    _ => draft.canSubmit,
  };

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _forward = step > _step;
      _step = step;
    });
  }

  Future<void> _next() async {
    final ctrl = ref.read(doaProvider);
    final draft = _draft;
    if (draft == null || !_stepOk(draft) || ctrl.busy) return;
    if (_step < 7) {
      // Canlıda adımın alanları sunucuya yazılır; hata olursa ilerlemez.
      final saved = await ctrl.saveStep(_step);
      if (!mounted || !saved) return;
      HapticFeedback.lightImpact();
      _go(_step + 1);
      return;
    }
    final app = await ctrl.submitAsync();
    if (!mounted) return;
    if (app == null) {
      // Sunucu eksik saydıysa ilk eksik adıma götür.
      final first = ctrl.missingFields.firstOrNull;
      if (first != null) _go(doaStepForField(first));
      return;
    }
    HapticFeedback.heavyImpact();
    Navigator.of(context).pushReplacement(
      DgPageRoute<void>(
        builder: (_) => DoaTrackingScreen(id: app.id, justSubmitted: true),
      ),
    );
  }

  void _back() {
    if (_step > 0) {
      _go(_step - 1);
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _close() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    ref.read(doaProvider).flushDraft();
    // pop: adım geri alma (PopScope) devreye girmesin, sihirbaz kapansın.
    Navigator.of(context).pop();
    messenger?.showSnackBar(
      const SnackBar(
        content: Text('Taslak kaydedildi. Ana sayfadan devam edebilirsin.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(doaProvider.select((c) => c.draft));
    if (draft == null) {
      return Scaffold(
        backgroundColor: Dg.bg,
        body: const Center(child: Text('Ziyaret bulunamadı')),
      );
    }
    final last = _step == 7;
    final ok = _stepOk(draft);
    final ctrl = ref.watch(doaProvider);
    final missing = ok ? const <String>[] : _missing(draft, _step);
    String? serverError(String code) {
      final current = ctrl.fieldErrorCode;
      if (current == null || doaFieldLeaf(current) != code) return null;
      final text = ctrl.fieldErrorText;
      if (text == null || text.isEmpty) return null;
      return text;
    }

    // Alanın altındaki uyarı: sunucunun cümlesi, yoksa gönderimde sayılan eksik.
    String? issue(String code, String fallback) =>
        serverError(code) ??
        (ctrl.missingFields.contains(code) ? fallback : null);

    // Açık başvuru bu kuryenin ise takip ekranına geç. Diğer hatalar alttan.
    final openId = ctrl.openApplicationId;
    final error = ctrl.lastError;
    if (openId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final id = ref.read(doaProvider).takeOpenApplication();
        if (id == null) return;
        Navigator.of(context).pushReplacement(
          DgPageRoute<void>(builder: (_) => DoaTrackingScreen(id: id)),
        );
      });
    } else if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final e = ref.read(doaProvider).takeError();
        if (e != null) {
          ScaffoldMessenger.maybeOf(context)
            ?..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(e)));
        }
      });
    }
    final body = switch (_step) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FirmStep(draft: draft, onChanged: _edit),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              key: const Key('doa-visit-only'),
              onPressed: _recordVisitOnly,
              icon: const Icon(LucideIcons.doorClosed, size: 18),
              label: Text(
                ctrl.noMembership?.label ??
                    'Başvuru alınmayacak, ziyareti kaydet',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
      1 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ctrl.nearbyOpen.isNotEmpty) ...[
            DoaCallout(
              key: const Key('doa-nearby-open'),
              icon: LucideIcons.triangleAlert,
              tone: DgTone.warn,
              title: 'Bu işletme zaten kayıtlı olabilir',
              text: _nearbyText(ctrl.nearbyOpen),
            ),
            const SizedBox(height: 14),
          ],
          _BusinessStep(
            draft: draft,
            onChanged: _edit,
            types: ref.read(doaProvider).businessTypes,
            serverError: serverError,
            observationOptions: ctrl.observationOptions,
            observationIssue: (code) =>
                issue(code, '${doaObservationLabel(code)} seçilmeli.'),
          ),
        ],
      ),
      2 => _AddressStep(
        draft: draft,
        onChanged: _edit,
        places: ctrl.isLive ? ctrl : null,
        serverError: serverError,
      ),
      3 => _ContactStep(
        draft: draft,
        onChanged: _edit,
        serverError: serverError,
      ),
      4 => _PhotoStep(draft: draft, onChanged: _edit),
      5 => _DocStep(
        draft: draft,
        onChanged: _edit,
        identityIssue: issue(
          'identityCard',
          draft.identityTwoSided
              ? 'Kimliğin ön ve arka yüzü ayrı fotoğraf olmalı.'
              : 'Yetkili kimliği eksik.',
        ),
      ),
      6 => _EkbStep(draft: draft, onChanged: _edit),
      _ => _SummaryStep(draft: draft, onJump: _go, dbysOpen: ctrl.dbys != null),
    };
    final mail = draft.email.trim();
    final dbys = ctrl.dbys;
    final showDbys =
        dbys != null &&
        _step >= 3 &&
        draft.taxIdOk &&
        mail.contains('@') &&
        mail.contains('.');
    final page = showDbys
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              body,
              const SizedBox(height: 18),
              DoaDbysCard(registration: dbys, draft: draft),
            ],
          )
        : body;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ref.read(doaProvider).flushDraft();
        } else {
          _go(_step - 1);
        }
      },
      child: Scaffold(
        backgroundColor: Dg.bg,
        body: SafeArea(
          child: Column(
            children: [
              _Header(step: _step, onBack: _back, onClose: _close),
              Expanded(
                child: AnimatedSwitcher(
                  duration: DgMotion.standard,
                  switchInCurve: DgMotion.enter,
                  switchOutCurve: DgMotion.exit,
                  transitionBuilder: (child, animation) {
                    final dx = _forward ? 0.06 : -0.06;
                    final incoming = child.key == ValueKey(_step);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: Offset(incoming ? dx : -dx, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: ListView(
                    key: ValueKey(_step),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(Dg.s20, 8, Dg.s20, 24),
                    children: [page],
                  ),
                ),
              ),
              _Footer(
                last: last,
                ok: ok,
                missing: missing,
                busy: ctrl.busy,
                status: ctrl.uploading
                    ? 'Fotoğraf yükleniyor…'
                    : ctrl.failedUploads > 0
                    ? '${ctrl.failedUploads} fotoğraf yüklenemedi. Devam Et ile tekrar denenir.'
                    : ctrl.warnings.isNotEmpty
                    ? _warningText(ctrl.warnings)
                    : null,
                onNext: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yakındaki açık başvurulu işletmeler → kısa uyarı.
String _nearbyText(
  List<({String signName, int? distanceMeters, bool mine})> hits,
) {
  final names = hits
      .take(3)
      .map(
        (h) => h.distanceMeters == null
            ? h.signName
            : '${h.signName} (${h.distanceMeters} m)',
      )
      .join(', ');
  final mine = hits.any((h) => h.mine);
  return mine
      ? 'Yakında senin açık başvurun var: $names. Aynı işletmeyse '
            'Başvurularım’dan devam et.'
      : 'Yakında açık başvurusu olan işletme var: $names. Aynı işletmeyse '
            'yeni kayıt açma; farklıysa devam edebilirsin.';
}

/// Sunucu uyarı kodu → kısa açıklama (kayıt başarılı, dikkat).
String _warningText(List<String> codes) => codes
    .map(
      (c) => switch (c) {
        'DOA_TAX_TITLE_MISMATCH' => 'Unvan, vergi numarasındaki kayıtla uyuşmuyor. Vergi levhasını kontrol et.',
        'DOA_COMPANY_SHARED' =>
          'Bu vergi numarası başka bir işletmede de kayıtlı.',
        _ => c,
      },
    )
    .join(' ');

/// Devam etmek için eksik olanlar, insan diliyle.
List<String> _missing(DoaDraft d, int step) {
  bool empty(String s) => s.trim().isEmpty;
  return switch (step) {
    0 => ['firma tipi'],
    1 => [
      if (empty(d.signName)) 'tabela adı',
      if (d.businessType == null) 'işletme türü',
      if (empty(d.legalName)) 'resmî unvan',
      if (d.taxIdType == null) 'numara türü',
      if (d.taxIdType != null && !d.taxIdOk)
        d.taxIdType == DoaTaxIdType.tckn ? '11 haneli TCKN' : '10 haneli VKN',
      if (d.siteKind == null) 'merkez / şube',
      if (d.siteKind == DoaSiteKind.branch && empty(d.branchName)) 'şube adı',
      for (final c in d.requiredObservations)
        if ((d.observations[c] ?? '').isEmpty)
          doaObservationLabel(c).toLowerCase(),
    ],
    2 => [
      if (empty(d.city)) 'il',
      if (empty(d.district)) 'ilçe',
      if (empty(d.neighborhood)) 'mahalle',
      if (empty(d.line)) 'açık adres',
      if (!d.hasLocation) 'konum',
    ],
    3 => [
      if (empty(d.firstName)) 'ad',
      if (empty(d.lastName)) 'soyad',
      if (d.mobile.replaceAll(RegExp(r'\D'), '').length < 10) 'cep telefonu',
      if (!(d.email.contains('@') && d.email.contains('.'))) 'e-posta',
    ],
    4 => [
      if (!d.files.containsKey(DoaSlot.storefrontSign)) 'tabela fotoğrafı',
      if (!d.files.containsKey(DoaSlot.storefrontEntrance)) 'giriş fotoğrafı',
    ],
    5 => [
      for (final s in d.requiredDocSlots)
        if (!d.files.containsKey(s)) doaSlotTitle(s, d).toLowerCase(),
    ],
    6 => ['imzalı EK-B'],
    _ => [
      for (final r in d.checklist)
        if (!r.ok) r.title.toLowerCase(),
    ],
  };
}

class _Header extends StatelessWidget {
  const _Header({
    required this.step,
    required this.onBack,
    required this.onClose,
  });

  final int step;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Dg.s16, 10, Dg.s16, 8),
      child: Column(
        children: [
          Row(
            children: [
              DoaRoundButton(
                icon: LucideIcons.arrowLeft,
                tooltip: step == 0 ? 'Çık' : 'Önceki adım',
                onTap: onBack,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Adım ${step + 1} / 8',
                  style: Dg.ui(
                    size: 15,
                    weight: FontWeight.w700,
                    color: Dg.text2,
                  ),
                ),
              ),
              DoaRoundButton(
                icon: LucideIcons.x,
                tooltip: 'Kaydet ve çık',
                onTap: onClose,
              ),
            ],
          ),
          const SizedBox(height: 12),
          DoaProgress(total: 8, current: step),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.last,
    required this.ok,
    required this.missing,
    required this.onNext,
    this.busy = false,
    this.status,
  });

  final bool last;
  final bool ok;
  final List<String> missing;
  final VoidCallback onNext;
  final bool busy;

  /// Yükleme / sunucu uyarısı satırı.
  final String? status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(Dg.s20, 10, Dg.s20, 12),
      decoration: BoxDecoration(
        color: Dg.bg,
        border: Border(top: BorderSide(color: Dg.hairline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: DgMotion.quick,
            child: missing.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Icon(LucideIcons.info, size: 15, color: Dg.text3),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Devam için: ${missing.join(', ')}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Dg.typeCaption(color: Dg.text2),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (status != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(LucideIcons.cloudUpload, size: 15, color: Dg.warn),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Dg.typeCaption(color: Dg.text2),
                    ),
                  ),
                ],
              ),
            ),
          DgButton(
            key: const Key('doa-continue'),
            label: last ? 'Başvuruyu Gönder' : 'Devam Et',
            trailing: last ? LucideIcons.send : LucideIcons.arrowRight,
            busy: busy,
            onPressed: ok ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _FirmStep extends StatelessWidget {
  const _FirmStep({required this.draft, required this.onChanged});

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final type = draft.firmType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DoaStepIntro(
          icon: LucideIcons.building2,
          title: 'Hangi tip işletme?',
          text: 'Seçimine göre hangi evrakları isteyeceğimizi belirleriz.',
        ),
        DoaChoiceCard(
          key: const Key('doa-firm-sole'),
          icon: LucideIcons.userRound,
          title: 'Şahıs işletmesi',
          subtitle: 'Tek kişiye ait. Vergi levhası ve kimlik yeterli.',
          selected: type == DoaFirmType.sole,
          onTap: () => onChanged(
            draft.copyWith(
              firmType: DoaFirmType.sole,
              files: _keep(draft, DoaFirmType.sole),
            ),
          ),
        ),
        const SizedBox(height: 10),
        DoaChoiceCard(
          key: const Key('doa-firm-legal'),
          icon: LucideIcons.landmark,
          title: 'Tüzel işletme',
          subtitle:
              'Ltd. veya A.Ş. Vergi levhası, imza sirküleri, ticaret sicil.',
          selected: type == DoaFirmType.legal,
          onTap: () => onChanged(
            draft.copyWith(
              firmType: DoaFirmType.legal,
              files: _keep(draft, DoaFirmType.legal),
              // Tüzelde TCKN kabul edilmez (422 DOA_TAX_ID_TYPE_INVALID).
              taxIdType: DoaTaxIdType.vkn,
            ),
          ),
        ),
        if (type != null) ...[
          const SizedBox(height: 20),
          Appear(
            key: ValueKey(type),
            child: DoaCallout(
              icon: LucideIcons.listChecks,
              title: 'Ziyarette hazır olsun',
              text: [
                ...requiredSlots(type).map(_short),
                'imzalı EK-B',
                'tabela ve giriş fotoğrafı',
              ].join(' · '),
            ),
          ),
        ],
      ],
    );
  }

  static String _short(DoaSlot slot) => switch (slot) {
    DoaSlot.idCombined => 'kimlik (ön + arka)',
    _ => slotLabel(slot).toLowerCase(),
  };
}

Map<DoaSlot, DoaAsset> _keep(DoaDraft draft, DoaFirmType type) {
  final allowed = {
    ...requiredSlots(type),
    // Arka yüz, sunucu kimliği iki yüz isterse açılır; firma tipi değişse de
    // kimlik yuvasıyla birlikte kalır.
    if (draft.identityTwoSided) ...[DoaSlot.idCombined, DoaSlot.idBack],
    ...optionalSlots(type),
    DoaSlot.ekB,
    DoaSlot.branchList,
    DoaSlot.storefrontSign,
    DoaSlot.storefrontEntrance,
  };
  return {
    for (final entry in draft.files.entries)
      if (allowed.contains(entry.key)) entry.key: entry.value,
  };
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
      child: Text(
        text,
        style: Dg.ui(size: 14, weight: FontWeight.w700, color: Dg.text2),
      ),
    );
  }
}

IconData _businessIcon(String code) => switch (code) {
  'HOTEL' || 'Otel' => LucideIcons.bedDouble,
  'RESTAURANT' || 'Restoran' => LucideIcons.utensils,
  'CAFE' || 'CAFETERIA' || 'TEA_GARDEN' || 'Kafe' => LucideIcons.coffee,
  'FAST_FOOD' || 'Fast Food' => LucideIcons.sandwich,
  'KIOSK' || 'Büfe' => LucideIcons.store,
  'MARKET' || 'SUPERMARKET' || 'BAKKAL' => LucideIcons.shoppingBasket,
  'PATISSERIE' => LucideIcons.cakeSlice,
  'BAR_PUB' => LucideIcons.beer,
  _ => LucideIcons.building2,
};

/// İlk altı tür hap; gerisi "Diğer" ile aranabilir listede.
class _BusinessTypes extends StatelessWidget {
  const _BusinessTypes({
    required this.draft,
    required this.types,
    required this.onChanged,
  });

  final DoaDraft draft;
  final List<DoaOption> types;
  final ValueChanged<DoaDraft> onChanged;

  bool _on(DoaOption o) => draft.businessTypeCode != null
      ? draft.businessTypeCode == o.code
      : draft.businessType == o.label;

  void _pick(DoaOption o) => onChanged(
    draft.copyWith(businessType: o.label, businessTypeCode: o.code),
  );

  @override
  Widget build(BuildContext context) {
    final shown = types.take(6).toList();
    final extra =
        types.length > 6 && draft.businessType != null && !shown.any(_on);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in shown)
          DoaPill(
            label: o.label,
            icon: _businessIcon(o.code),
            selected: _on(o),
            onTap: () => _pick(o),
          ),
        if (types.length > 6)
          DoaPill(
            label: extra ? draft.businessType! : 'Diğer…',
            icon: LucideIcons.ellipsis,
            selected: extra,
            onTap: () async {
              final picked = await showDoaPicker<DoaOption>(
                context,
                title: 'İşletme türü',
                options: types,
                label: (o) => o.label,
              );
              if (picked != null) _pick(picked);
            },
          ),
      ],
    );
  }
}

class _BusinessStep extends StatelessWidget {
  const _BusinessStep({
    required this.draft,
    required this.onChanged,
    required this.types,
    this.serverError,
    this.observationOptions = const {},
    this.observationIssue,
  });

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;
  final List<DoaOption> types;
  final String? Function(String code)? serverError;

  /// Gözlem seçenekleri (`config.options`). Sorular yalnız
  /// [DoaDraft.requiredObservations] içinde olanlar ve seçeneği gelenler.
  final Map<String, List<DoaOption>> observationOptions;
  final String? Function(String code)? observationIssue;

  @override
  Widget build(BuildContext context) {
    final digits = draft.taxId.replaceAll(RegExp(r'\D'), '').length;
    // Şahıs firması vergi numarası yerine TCKN verebilir; tüzelde yalnız VKN.
    final canTckn = draft.firmType == DoaFirmType.sole;
    final tckn = canTckn && draft.taxIdType == DoaTaxIdType.tckn;
    final taxLength = tckn ? 11 : 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DoaStepIntro(
          icon: LucideIcons.store,
          title: 'İşletme bilgileri',
          text: 'Tabeladaki ad müşterinin göreceği ad, unvan ise resmî kayıttaki ad.',
        ),
        DoaField(
          key: const Key('doa-sign'),
          label: 'Tabela adı',
          icon: LucideIcons.signpost,
          value: draft.signName,
          maxLength: DoaDraft.signLimit,
          capitalization: TextCapitalization.words,
          ok: draft.signName.trim().isNotEmpty,
          error: serverError?.call('signName'),
          onChanged: (v) => onChanged(draft.copyWith(signName: v)),
        ),
        const _Label('İşletme türü'),
        _BusinessTypes(draft: draft, types: types, onChanged: onChanged),
        _ServerNote(serverError?.call('businessTypeCode')),
        const SizedBox(height: 18),
        DoaField(
          key: const Key('doa-legal'),
          label: 'Resmî unvan',
          icon: LucideIcons.fileBadge,
          value: draft.legalName,
          maxLength: DoaDraft.legalLimit,
          capitalization: TextCapitalization.words,
          helper: 'Vergi levhasında yazdığı gibi',
          ok: draft.legalName.trim().isNotEmpty,
          error: serverError?.call('legalTitle'),
          onChanged: (v) => onChanged(draft.copyWith(legalName: v)),
        ),
        if (canTckn) ...[
          const _Label('Numara türü'),
          Row(
            children: [
              DoaPill(
                key: const Key('doa-tax-vkn'),
                label: 'VKN',
                icon: LucideIcons.fileBadge,
                selected: !tckn,
                onTap: () => onChanged(
                  draft.copyWith(taxIdType: DoaTaxIdType.vkn, taxId: ''),
                ),
              ),
              const SizedBox(width: 8),
              DoaPill(
                key: const Key('doa-tax-tckn'),
                label: 'TC kimlik no',
                icon: LucideIcons.idCard,
                selected: tckn,
                onTap: () => onChanged(
                  draft.copyWith(taxIdType: DoaTaxIdType.tckn, taxId: ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        DoaField(
          // Tür değişince alan sıfırlansın diye anahtar türe bağlı.
          key: Key(tckn ? 'doa-tax-tckn-field' : 'doa-tax'),
          label: tckn ? 'TC kimlik no' : 'VKN',
          icon: LucideIcons.hash,
          value: draft.taxId,
          keyboard: TextInputType.number,
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(taxLength),
          ],
          ok: draft.taxIdOk,
          helper: tckn
              ? 'Şahıs firması sahibinin 11 haneli TC kimlik numarası · '
                    '$digits/11'
              : 'Vergi levhasındaki 10 haneli numara · $digits/10',
          error: serverError?.call('taxNumber'),
          onChanged: (v) => onChanged(
            draft.copyWith(
              taxId: v,
              taxIdType: tckn ? DoaTaxIdType.tckn : DoaTaxIdType.vkn,
            ),
          ),
        ),
        const _Label('Bu adres'),
        Row(
          children: [
            DoaPill(
              label: 'Merkez',
              icon: LucideIcons.house,
              selected: draft.siteKind == DoaSiteKind.headquarters,
              onTap: () =>
                  onChanged(draft.copyWith(siteKind: DoaSiteKind.headquarters)),
            ),
            const SizedBox(width: 8),
            DoaPill(
              key: const Key('doa-site-branch'),
              label: 'Şube',
              icon: LucideIcons.gitBranch,
              selected: draft.siteKind == DoaSiteKind.branch,
              onTap: () =>
                  onChanged(draft.copyWith(siteKind: DoaSiteKind.branch)),
            ),
          ],
        ),
        _ServerNote(serverError?.call('pointTypeCode')),
        if (draft.siteKind == DoaSiteKind.branch) ...[
          const SizedBox(height: 12),
          Appear(
            child: DoaField(
              key: const Key('doa-branch'),
              label: 'Şube adı',
              icon: LucideIcons.gitBranch,
              value: draft.branchName,
              capitalization: TextCapitalization.words,
              ok: draft.branchName.trim().isNotEmpty,
              error: serverError?.call('branchName'),
              onChanged: (v) => onChanged(draft.copyWith(branchName: v)),
            ),
          ),
        ],
        ..._observations(),
      ],
    );
  }

  /// Sunucunun bu işletme türü için zorunlu saydığı gözlemler. Seçenekler
  /// katalogdan gelir; alan istenmiyorsa ya da listesi yoksa soru çıkmaz.
  List<Widget> _observations() {
    final asked = [
      for (final code in draft.requiredObservations)
        if ((observationOptions[code] ?? const []).isNotEmpty) code,
    ];
    if (asked.isEmpty) return const [];
    return [
      const SizedBox(height: 22),
      Appear(
        key: const Key('doa-observations'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'İşletmede gördüklerin',
              style: Dg.ui(size: 16, weight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              'Bu işletme türü için zorunlu. Yetkiliye sor ya da gözle tahmin et.',
              style: Dg.typeCaption(color: Dg.text2),
            ),
            for (final code in asked) ...[
              _Label(doaObservationLabel(code)),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in observationOptions[code]!)
                    DoaPill(
                      key: Key('doa-obs-$code-${o.code}'),
                      label: o.label,
                      selected: draft.observations[code] == o.code,
                      onTap: () => onChanged(
                        draft.copyWith(
                          observations: {...draft.observations, code: o.code},
                        ),
                      ),
                    ),
                ],
              ),
              _ServerNote(
                (draft.observations[code] ?? '').isEmpty
                    ? observationIssue?.call(code)
                    : null,
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _AddressStep extends StatelessWidget {
  const _AddressStep({
    required this.draft,
    required this.onChanged,
    this.places,
    this.serverError,
  });

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;

  /// Canlıda il/ilçe/mahalle sunucu listesinden seçilir (kimlik gerekir).
  final DoaController? places;
  final String? Function(String code)? serverError;

  @override
  Widget build(BuildContext context) {
    final lat = draft.lat;
    final lng = draft.lng;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DoaStepIntro(
          icon: LucideIcons.mapPin,
          title: 'Adres ve konum',
          text: 'Pin, ekibin işletmeyi bulacağı nokta. Kapının önündeysen konumunu al.',
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              if (lat != null && lng != null && !inWidgetTest)
                MapStrip(
                  height: 190,
                  points: [LatLng(lat, lng)],
                  interactive: true,
                  showBadge: false,
                  clipTopOnly: false,
                )
              else
                Container(
                  key: const Key('doa-map'),
                  height: 190,
                  alignment: Alignment.center,
                  color: Dg.surface2,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.mapPinOff, size: 26, color: Dg.text3),
                      const SizedBox(height: 6),
                      Text(
                        lat == null || lng == null
                            ? 'Konum yok'
                            : '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                        style: Dg.typeCaption(color: Dg.text3),
                      ),
                    ],
                  ),
                ),
              Positioned(
                left: 10,
                bottom: 10,
                child: _MapChip(
                  icon: LucideIcons.locateFixed,
                  label: 'Konumumu kullan',
                  onTap: () async {
                    final here = await readDeviceLocation();
                    if (here == null) return;
                    onChanged(
                      draft.copyWith(
                        lat: here.lat,
                        lng: here.lng,
                        locationSource: 'GPS',
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'Pin kaydır',
                style: Dg.ui(
                  size: 14,
                  weight: FontWeight.w600,
                  color: Dg.text2,
                ),
              ),
            ),
            _Nudge(
              icon: LucideIcons.arrowUp,
              label: 'Kuzey',
              onTap: () => _shift(draft, onChanged, 0.0008, 0),
            ),
            _Nudge(
              icon: LucideIcons.arrowDown,
              label: 'Güney',
              onTap: () => _shift(draft, onChanged, -0.0008, 0),
            ),
            _Nudge(
              icon: LucideIcons.arrowLeft,
              label: 'Batı',
              onTap: () => _shift(draft, onChanged, 0, -0.0008),
            ),
            _Nudge(
              icon: LucideIcons.arrowRight,
              label: 'Doğu',
              onTap: () => _shift(draft, onChanged, 0, 0.0008),
            ),
          ],
        ),
        _ServerNote(
          serverError?.call('latitude') ?? serverError?.call('longitude'),
        ),
        const SizedBox(height: 18),
        if (places != null)
          DoaLivePlaces(
            draft: draft,
            onChanged: onChanged,
            ctrl: places!,
            serverError: serverError,
          )
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DoaField(
                  label: 'İl',
                  value: draft.city,
                  capitalization: TextCapitalization.words,
                  error: serverError?.call('cityId'),
                  onChanged: (v) => onChanged(draft.copyWith(city: v)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DoaField(
                  label: 'İlçe',
                  value: draft.district,
                  capitalization: TextCapitalization.words,
                  error: serverError?.call('districtId'),
                  onChanged: (v) => onChanged(draft.copyWith(district: v)),
                ),
              ),
            ],
          ),
          DoaField(
            label: 'Mahalle',
            value: draft.neighborhood,
            capitalization: TextCapitalization.words,
            error:
                serverError?.call('neighborhoodId') ??
                serverError?.call('neighborhoodText'),
            onChanged: (v) => onChanged(draft.copyWith(neighborhood: v)),
          ),
        ],
        DoaField(
          label: 'Açık adres',
          icon: LucideIcons.mapPinned,
          value: draft.line,
          error: serverError?.call('addressLine'),
          onChanged: (v) => onChanged(draft.copyWith(line: v)),
        ),
        DoaField(
          label: 'Cadde / sokak',
          value: draft.street,
          optional: true,
          onChanged: (v) => onChanged(draft.copyWith(street: v)),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: DoaField(
                label: 'Posta kodu',
                value: draft.postalCode,
                keyboard: TextInputType.number,
                formatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                onChanged: (v) => onChanged(draft.copyWith(postalCode: v)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: DoaField(
                label: 'Dış kapı',
                value: draft.door,
                onChanged: (v) => onChanged(draft.copyWith(door: v)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: DoaField(
                label: 'İç kapı',
                value: draft.unit,
                action: TextInputAction.done,
                onChanged: (v) => onChanged(draft.copyWith(unit: v)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Dg.night.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Dg.dgTurkuaz.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Dg.dgTurkuaz),
            const SizedBox(width: 6),
            Text(
              label,
              style: Dg.ui(
                size: 13,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _shift(
  DoaDraft draft,
  ValueChanged<DoaDraft> onChanged,
  double dLat,
  double dLng,
) {
  final lat = draft.lat;
  final lng = draft.lng;
  if (lat == null || lng == null) return;
  onChanged(
    draft.copyWith(
      lat: lat + dLat,
      lng: lng + dLng,
      locationSource: 'MANUAL_PIN',
    ),
  );
}

class _Nudge extends StatelessWidget {
  const _Nudge({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: 'Pini $label yönüne kaydır',
          child: Pressable(
            onTap: onTap,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Dg.surface1,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Dg.cardEdge),
              ),
              child: Icon(icon, size: 18, color: Dg.text1),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactStep extends StatelessWidget {
  const _ContactStep({
    required this.draft,
    required this.onChanged,
    this.serverError,
  });

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;
  final String? Function(String code)? serverError;

  @override
  Widget build(BuildContext context) {
    final mobileOk = doaPhoneValid(draft.mobile);
    final work = draft.workPhone.trim();
    final workOk = work.isNotEmpty && doaPhoneValid(work);
    final mail = draft.email.trim();
    final mailOk = mail.contains('@') && mail.contains('.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DoaStepIntro(
          icon: LucideIcons.userRound,
          title: 'Yetkili kişi',
          text: 'Başvurunun sonucunu bu kişiye SMS ve e-postayla bildiririz.',
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DoaField(
                label: 'Ad',
                value: draft.firstName,
                capitalization: TextCapitalization.words,
                autofill: const [AutofillHints.givenName],
                error: serverError?.call('firstName'),
                onChanged: (v) => onChanged(draft.copyWith(firstName: v)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DoaField(
                label: 'Soyad',
                value: draft.lastName,
                capitalization: TextCapitalization.words,
                autofill: const [AutofillHints.familyName],
                error: serverError?.call('lastName'),
                onChanged: (v) => onChanged(draft.copyWith(lastName: v)),
              ),
            ),
          ],
        ),
        DoaField(
          key: const Key('doa-mobile'),
          label: 'Cep telefonu',
          icon: LucideIcons.smartphone,
          value: draft.mobile,
          keyboard: TextInputType.phone,
          autofill: const [AutofillHints.telephoneNumber],
          formatters: const [DoaPhoneFormatter()],
          helper: mobileOk ? formatMobile(draft.mobile) : 'Örn. 05321234567',
          ok: mobileOk,
          error: serverError?.call('phone'),
          onChanged: (v) => onChanged(draft.copyWith(mobile: v)),
        ),
        DoaField(
          key: const Key('doa-work-phone'),
          label: 'İşyeri telefonu',
          icon: LucideIcons.phone,
          value: draft.workPhone,
          keyboard: TextInputType.phone,
          optional: true,
          formatters: const [DoaPhoneFormatter()],
          helper: workOk ? formatMobile(work) : null,
          ok: workOk,
          error: serverError?.call('workPhone'),
          onChanged: (v) => onChanged(draft.copyWith(workPhone: v)),
        ),
        DoaField(
          key: const Key('doa-email'),
          label: 'E-posta',
          icon: LucideIcons.mail,
          value: draft.email,
          keyboard: TextInputType.emailAddress,
          autofill: const [AutofillHints.email],
          action: TextInputAction.done,
          ok: mailOk,
          error:
              serverError?.call('email') ??
              (mail.length > 3 && mail.contains('@') && !mailOk
                  ? 'E-posta eksik görünüyor'
                  : null),
          onChanged: (v) => onChanged(draft.copyWith(email: v)),
        ),
      ],
    );
  }
}

class _PhotoStep extends StatelessWidget {
  const _PhotoStep({required this.draft, required this.onChanged});

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DoaStepIntro(
          icon: LucideIcons.camera,
          title: 'Dış cephe fotoğrafları',
          text: 'Tabela okunur, giriş kapısı net görünmeli. Bulanık fotoğrafı uygulama uyarır.',
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PhotoCard(
                slot: DoaSlot.storefrontSign,
                icon: LucideIcons.signpost,
                hint: 'Tabela tam kadrajda',
                draft: draft,
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PhotoCard(
                slot: DoaSlot.storefrontEntrance,
                icon: LucideIcons.doorOpen,
                hint: 'Kapı ve numarası',
                draft: draft,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const DoaCallout(
          icon: LucideIcons.lightbulb,
          text: 'İpucu: karşı kaldırımdan, telefonu dik tutarak çek. Gündüz ışığı en iyisi.',
        ),
      ],
    );
  }
}

bool _previewable(String path) =>
    !path.startsWith('demo://') &&
    !path.startsWith('test://') &&
    !path.toLowerCase().endsWith('.pdf');

/// Fotoğraf kartı: kare önizleme, ad ve tek düğme. İki kart yan yana durur;
/// ikisi de tek bakışta görünür.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.slot,
    required this.icon,
    required this.hint,
    required this.draft,
    required this.onChanged,
  });

  final DoaSlot slot;
  final IconData icon;
  final String hint;
  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final file = draft.files[slot];
    return DgCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: DgMotion.standard,
                    child: file == null
                        ? Container(
                            key: const ValueKey('empty'),
                            color: Dg.surface2,
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 30, color: Dg.text3),
                                const SizedBox(height: 8),
                                Text(
                                  hint,
                                  textAlign: TextAlign.center,
                                  style: Dg.typeCaption(color: Dg.text3),
                                ),
                              ],
                            ),
                          )
                        : _previewable(file.path)
                        ? SizedBox.expand(
                            key: ValueKey(file.path),
                            child: localImage(file.path, fit: BoxFit.cover),
                          )
                        : Container(
                            key: const ValueKey('done'),
                            color: Dg.ok.withValues(alpha: 0.10),
                            alignment: Alignment.center,
                            child: Icon(icon, size: 34, color: Dg.ok),
                          ),
                  ),
                  if (file != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Dg.ok,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          LucideIcons.check,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            slotLabel(slot),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Dg.ui(size: 14, weight: FontWeight.w700),
          ),
          if (file?.overrideReason != null)
            Text(
              'Not: ${file!.overrideReason}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Dg.typeCaption(color: Dg.warn),
            ),
          const SizedBox(height: 8),
          DgButton(
            label: file == null ? 'Fotoğraf çek' : 'Yeniden çek',
            height: 44,
            tone: file == null ? DgButtonTone.primary : DgButtonTone.secondary,
            onPressed: () => _capture(
              context,
              slot: slot,
              draft: draft,
              onChanged: onChanged,
              camera: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _DocStep extends StatelessWidget {
  const _DocStep({
    required this.draft,
    required this.onChanged,
    this.identityIssue,
  });

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;

  /// Kimlik eksik (`DOA_EVIDENCE_REQUIRED`, `identityCard`): yuvanın altında.
  final String? identityIssue;

  @override
  Widget build(BuildContext context) {
    final type = draft.firmType;
    if (type == null) {
      return const DoaCallout(
        icon: LucideIcons.triangleAlert,
        tone: DgTone.warn,
        text: 'Önce firma tipini seç.',
      );
    }
    final required = draft.requiredDocSlots;
    final slots = [...required, ...optionalSlots(type)];
    final done = required.where(draft.files.containsKey).length;
    final twoSided = draft.identityTwoSided;
    final frontDone = draft.files.containsKey(DoaSlot.idCombined);
    final identityDone =
        frontDone && (!twoSided || draft.files.containsKey(DoaSlot.idBack));
    // Uyarı eksik yüzün altında: ön yoksa önde, ön varsa arkada.
    final issueSlot = !identityDone && identityIssue != null
        ? (twoSided && frontDone ? DoaSlot.idBack : DoaSlot.idCombined)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DoaStepIntro(
          icon: LucideIcons.fileText,
          title: 'Evraklar',
          text: twoSided
              ? 'Kimliğin ön ve arka yüzünü ayrı çek, önce ön yüz. Çok sayfalı evraka sayfa ekleyebilirsin.'
              : type == DoaFirmType.sole
              ? 'Kimliğin ön ve arka yüzü aynı karede olmalı. Çok sayfalı evraka sayfa ekleyebilirsin.'
              : 'Tüzel evrak. Faaliyet belgesi opsiyonel. Çok sayfalı evraka sayfa ekleyebilirsin.',
        ),
        _DocProgress(done: done, total: required.length),
        const SizedBox(height: 14),
        for (final slot in slots)
          _DocCard(
            key: Key('doa-doc-${slot.name}'),
            slot: slot,
            required: required.contains(slot),
            draft: draft,
            onChanged: onChanged,
            // İki yüzlü kimlikte her yüz tek fotoğraf; sayfa eklenmez.
            allowExtraPages:
                slot != DoaSlot.extra &&
                !(twoSided &&
                    (slot == DoaSlot.idCombined || slot == DoaSlot.idBack)),
            locked: slot == DoaSlot.idBack && !frontDone,
            error: slot == issueSlot ? identityIssue : null,
          ),
        if (draft.extras.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 4),
            child: Text(
              'Ek sayfalar: ${draft.extras.length}',
              key: const Key('doa-extra-count'),
              style: Dg.typeCaption(color: Dg.text2),
            ),
          ),
      ],
    );
  }
}

class _DocProgress extends StatelessWidget {
  const _DocProgress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final complete = done >= total;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 1 : done / total),
              duration: DgMotion.emphasized,
              curve: DgMotion.emphasizedCurve,
              builder: (context, t, _) => LinearProgressIndicator(
                value: t,
                minHeight: 6,
                backgroundColor: Dg.surface2,
                color: complete ? Dg.ok : Dg.highlight,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          complete ? 'Zorunlular tamam' : '$done / $total zorunlu',
          style: Dg.ui(
            size: 13,
            weight: FontWeight.w700,
            color: complete ? Dg.ok : Dg.text2,
          ),
        ),
      ],
    );
  }
}

class _EkbStep extends StatelessWidget {
  const _EkbStep({required this.draft, required this.onChanged});

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DoaStepIntro(
          icon: LucideIcons.penLine,
          title: 'İş birliği beyannamesi',
          text: 'Yetkilinin imzaladığı EK-B zorunlu. Birden çok şube varsa listeyi de ekle.',
        ),
        _DocCard(
          slot: DoaSlot.ekB,
          required: true,
          draft: draft,
          onChanged: onChanged,
        ),
        _DocCard(
          slot: DoaSlot.branchList,
          required: false,
          draft: draft,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Evrak kartı: tek satır başlık ve durum, altında tek ana düğme (Çek) ve
/// küçük PDF düğmesi. Yüklenince "Sayfa Ekle" çıkar.
class _DocCard extends StatelessWidget {
  const _DocCard({
    super.key,
    required this.slot,
    required this.required,
    required this.draft,
    required this.onChanged,
    this.allowExtraPages = false,
    this.locked = false,
    this.error,
  });

  final DoaSlot slot;
  final bool required;
  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;
  final bool allowExtraPages;

  /// Sıra bekliyor (arka yüz, ön yüzden önce açılmaz).
  final bool locked;

  /// Sunucunun eksik uyarısı, kartın altında.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final file = draft.files[slot];
    final hint = locked ? 'Önce ön yüzü çek.' : doaSlotHint(slot, draft);
    final pages = allowExtraPages && file != null ? draft.extras.length : 0;
    final done = file != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DgCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    doaSlotTitle(slot, draft),
                    style: Dg.ui(
                      size: 16,
                      weight: FontWeight.w700,
                      color: locked ? Dg.text3 : null,
                    ),
                  ),
                ),
                if (done)
                  Icon(LucideIcons.circleCheck, size: 22, color: Dg.ok)
                else
                  Text(
                    required ? 'Zorunlu' : 'İsteğe bağlı',
                    style: Dg.ui(
                      size: 13,
                      weight: FontWeight.w700,
                      color: required ? Dg.warn : Dg.text3,
                    ),
                  ),
              ],
            ),
            if (hint.isNotEmpty || file?.overrideReason != null) ...[
              const SizedBox(height: 4),
              Text(
                file?.overrideReason != null
                    ? 'Not: ${file!.overrideReason}'
                    : hint,
                style: Dg.ui(
                  size: 14,
                  color: file?.overrideReason != null ? Dg.warn : Dg.text3,
                  height: 1.3,
                ).copyWith(fontSize: 13),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DgButton(
                    key: Key('doa-capture-${slot.name}'),
                    label: 'Çek',
                    icon: locked ? LucideIcons.lock : LucideIcons.camera,
                    height: 48,
                    tone: done || locked
                        ? DgButtonTone.secondary
                        : DgButtonTone.primary,
                    onPressed: locked
                        ? null
                        : () => _capture(
                            context,
                            slot: slot,
                            draft: draft,
                            onChanged: onChanged,
                            camera: true,
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'PDF yükle',
                  child: DgButton.icon(
                    icon: LucideIcons.paperclip,
                    height: 48,
                    onPressed: locked
                        ? null
                        : () => _capture(
                            context,
                            slot: slot,
                            draft: draft,
                            onChanged: onChanged,
                            camera: false,
                          ),
                  ),
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(
                error!,
                key: Key('doa-doc-error-${slot.name}'),
                style: Dg.typeCaption(color: Dg.bad),
              ),
            ],
            if (allowExtraPages && done) ...[
              const SizedBox(height: 8),
              DgButton(
                key: Key('doa-add-page-${slot.name}'),
                label: pages > 0 ? 'Sayfa Ekle (+$pages)' : 'Sayfa Ekle',
                icon: LucideIcons.filePlus2,
                height: 44,
                tone: DgButtonTone.secondary,
                onPressed: () async {
                  final path = await pickDoaPhoto(camera: true);
                  if (path == null || !context.mounted) return;
                  onChanged(
                    draft.copyWith(
                      extras: [
                        ...draft.extras,
                        DoaAsset(path: path, slot: slot),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _capture(
  BuildContext context, {
  required DoaSlot slot,
  required DoaDraft draft,
  required ValueChanged<DoaDraft> onChanged,
  required bool camera,
}) async {
  final path = camera ? await capturePhoto() : await pickDoaPdf();
  if (path == null || !context.mounted) return;
  final quality = camera ? await gradePhotoFile(path) : null;
  String? reason;
  if (quality != null && !quality.ok && context.mounted) {
    reason = await _askOverride(context);
    if (reason == null) return;
  }
  final files = Map<DoaSlot, DoaAsset>.of(draft.files);
  files[slot] = DoaAsset(path: path, overrideReason: reason);
  HapticFeedback.lightImpact();
  onChanged(draft.copyWith(files: files));
}

Future<String?> _askOverride(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Dg.surface1,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const DgIconBadge(
                  icon: LucideIcons.triangleAlert,
                  tone: DgTone.warn,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fotoğraf zayıf görünüyor',
                        style: Dg.ui(size: 17, weight: FontWeight.w800),
                      ),
                      Text(
                        'Okunmazsa başvuru geri döner. En iyisi yeniden çekmek.',
                        style: Dg.typeCaption(color: Dg.text2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DgButton(
              label: 'Yeniden çek',
              icon: LucideIcons.camera,
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Yine de kullanacaksan nedenini seç:',
              style: Dg.typeCaption(color: Dg.text3),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in captureOverrideReasons)
                  DoaPill(
                    label: reason,
                    selected: false,
                    onTap: () => Navigator.pop(context, reason),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep({
    required this.draft,
    required this.onJump,
    this.dbysOpen = false,
  });

  final DoaDraft draft;
  final ValueChanged<int> onJump;

  /// Sunucu DBYS ön kaydını açtıysa ilk ekranı kurye yetkiliyle açar.
  final bool dbysOpen;

  @override
  Widget build(BuildContext context) {
    final rows = draft.checklist;
    final done = rows.where((r) => r.ok).length;
    final address = [
      draft.line,
      draft.neighborhood,
      [
        draft.district,
        draft.city,
      ].where((s) => s.trim().isNotEmpty).join(' / '),
    ].where((s) => s.trim().isNotEmpty).join(', ');
    final docs = draft.files.length + draft.extras.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DoaStepIntro(
          icon: LucideIcons.clipboardCheck,
          title: 'Son kontrol',
          text: done == rows.length
              ? 'Her şey hazır. Bilgileri bir kez gözden geçir ve gönder.'
              : '${rows.length - done} bölüm eksik. Düzenle ile ilgili adıma dön.',
        ),
        DgPanel(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DgIconBadge(
                    icon: _businessIcon(draft.businessType ?? ''),
                    tone: DgTone.accent,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.signName.trim().isEmpty
                              ? 'Tabela adı yok'
                              : draft.signName,
                          style: Dg.ui(size: 18, weight: FontWeight.w800),
                        ),
                        if (draft.legalName.trim().isNotEmpty)
                          Text(
                            draft.legalName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Dg.typeCaption(color: Dg.text3),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(color: Dg.hairline, height: 1),
              const SizedBox(height: 4),
              DgInfoRow(
                icon: LucideIcons.hash,
                label: draft.taxIdType == DoaTaxIdType.tckn ? 'TCKN' : 'VKN',
                value: draft.taxId,
              ),
              DgInfoRow(
                icon: LucideIcons.mapPin,
                label: 'Adres',
                value: address,
              ),
              DgInfoRow(
                icon: LucideIcons.userRound,
                label: 'Yetkili',
                value: '${draft.firstName} ${draft.lastName}'.trim(),
              ),
              DgInfoRow(
                icon: LucideIcons.smartphone,
                label: 'Telefon',
                value: formatMobile(draft.mobile),
              ),
              DgInfoRow(
                icon: LucideIcons.mail,
                label: 'E-posta',
                value: draft.email,
              ),
              DgInfoRow(
                icon: LucideIcons.paperclip,
                label: 'Ekler',
                value: '$docs dosya',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        DoaSectionLabel(
          'Bölümler',
          trailing: Text(
            '$done / ${rows.length}',
            style: Dg.ui(
              size: 13,
              weight: FontWeight.w700,
              color: done == rows.length ? Dg.ok : Dg.text3,
            ),
          ),
        ),
        DgPanel(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Column(
            children: [
              for (final row in rows)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onJump(row.step),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          row.ok
                              ? LucideIcons.circleCheck
                              : LucideIcons.circleDashed,
                          size: 20,
                          color: row.ok ? Dg.ok : Dg.warn,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            row.title,
                            style: Dg.ui(size: 15, weight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          'Düzenle',
                          style: Dg.ui(
                            size: 13,
                            weight: FontWeight.w700,
                            color: Dg.highlight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DoaCallout(
          key: const Key('doa-summary-dbys'),
          icon: LucideIcons.info,
          text: dbysOpen
              ? 'Göndermek üyelik onayı değildir. DBYS ön kaydının ilk ekranını yetkiliyle açarsın; doğrulama kodu yetkilinin e-postasına gider. Sonucu takip ekranından izlersin.'
              : 'Göndermek üyelik onayı değildir. DBYS kaydını müşteri hizmetleri yapar; sonucu takip ekranından izlersin.',
        ),
      ],
    );
  }
}

/// Canlı adres seçimi: il → ilçe → mahalle. Mahalle listede yoksa yazılır.
/// İl veya ilçe değişince mahalle yine listeden seçilir; yeni ilçenin
/// listesi boşsa elle yazma kendiliğinden açılır.
class DoaLivePlaces extends StatefulWidget {
  const DoaLivePlaces({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.ctrl,
    this.serverError,
  });

  final DoaDraft draft;
  final ValueChanged<DoaDraft> onChanged;
  final DoaController ctrl;
  final String? Function(String code)? serverError;

  @override
  State<DoaLivePlaces> createState() => _LivePlacesState();
}

class _LivePlacesState extends State<DoaLivePlaces> {
  bool _loading = false;
  bool _typeNeighborhood = false;

  @override
  void didUpdateWidget(covariant DoaLivePlaces oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a = oldWidget.draft;
    final b = widget.draft;
    if (a.cityId == b.cityId && a.districtId == b.districtId) return;
    // İl veya ilçe değişti: mahalle listeye döner.
    _typeNeighborhood = false;
    final district = b.districtId;
    if (district != null) _probeNeighborhoods(district);
  }

  /// Yeni ilçenin mahalle listesi boşsa elle yazma açılır.
  Future<void> _probeNeighborhoods(int district) async {
    List<({int id, String name})> rows;
    try {
      rows = await widget.ctrl.neighborhoods(district);
    } catch (_) {
      return;
    }
    if (!mounted || widget.draft.districtId != district) return;
    if (rows.isEmpty) setState(() => _typeNeighborhood = true);
  }

  Future<({int id, String name})?> _choose(
    String title,
    Future<List<({int id, String name})>> Function() load, {
    VoidCallback? onEmpty,
  }) async {
    setState(() => _loading = true);
    List<({int id, String name})> rows;
    try {
      rows = await load();
    } catch (_) {
      rows = const [];
    }
    if (!mounted) return null;
    setState(() => _loading = false);
    if (rows.isEmpty) {
      onEmpty?.call();
      return null;
    }
    return showDoaPicker<({int id, String name})>(
      context,
      title: title,
      options: rows,
      label: (r) => r.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        Row(
          children: [
            Expanded(
              child: _PickField(
                label: 'İl',
                value: d.city,
                onTap: () async {
                  final r = await _choose('İl', widget.ctrl.cities);
                  if (r == null) return;
                  widget.onChanged(
                    d.copyWith(
                      cityId: r.id,
                      city: r.name,
                      district: '',
                      neighborhood: '',
                      clearDistrict: true,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PickField(
                label: 'İlçe',
                value: d.district,
                enabled: d.cityId != null,
                onTap: () async {
                  final city = d.cityId;
                  if (city == null) return;
                  final r = await _choose(
                    'İlçe',
                    () => widget.ctrl.districts(city),
                  );
                  if (r == null) return;
                  widget.onChanged(
                    d.copyWith(
                      districtId: r.id,
                      district: r.name,
                      neighborhood: '',
                      clearNeighborhood: true,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        _ServerNote(widget.serverError?.call('cityId')),
        _ServerNote(widget.serverError?.call('districtId')),
        if (_typeNeighborhood)
          DoaField(
            label: 'Mahalle',
            value: d.neighborhood,
            capitalization: TextCapitalization.words,
            helper: 'Listede olmayan mahalle',
            error: widget.serverError?.call('neighborhoodText'),
            onChanged: (v) => widget.onChanged(d.copyWith(neighborhood: v)),
          )
        else
          _PickField(
            label: 'Mahalle',
            value: d.neighborhood,
            enabled: d.districtId != null,
            onTap: () async {
              final district = d.districtId;
              if (district == null) return;
              final r = await _choose(
                'Mahalle',
                () => widget.ctrl.neighborhoods(district),
                // Yalnız liste boşsa elle yazmaya geçilir; kutuyu kapatmak
                // bayrağı açmaz.
                onEmpty: () {
                  if (mounted) setState(() => _typeNeighborhood = true);
                },
              );
              if (r == null) return;
              widget.onChanged(
                d.copyWith(neighborhoodId: r.id, neighborhood: r.name),
              );
            },
          ),
        if (!_typeNeighborhood)
          _ServerNote(widget.serverError?.call('neighborhoodId')),
        if (!_typeNeighborhood && d.districtId != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: GestureDetector(
              onTap: () => setState(() => _typeNeighborhood = true),
              child: Text(
                'Mahalle listede yok',
                style: Dg.ui(
                  size: 13,
                  weight: FontWeight.w700,
                  color: Dg.highlight,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ServerNote extends StatelessWidget {
  const _ServerNote(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) {
    final value = text;
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(value, style: Dg.typeCaption(color: Dg.bad)),
    );
  }
}

/// Seçim alanı: form alanı gibi görünür, dokununca liste açılır.
class _PickField extends StatelessWidget {
  const _PickField({
    required this.label,
    required this.value,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final empty = value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: Dg.surface1,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onTap : null,
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!empty)
                          Text(
                            label,
                            style: Dg.ui(
                              size: 14,
                              color: Dg.text3,
                            ).copyWith(fontSize: 12),
                          ),
                        Text(
                          empty ? label : value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Dg.ui(
                            size: empty ? 15 : 16,
                            weight: empty ? FontWeight.w400 : FontWeight.w600,
                            color: empty ? Dg.text3 : Dg.text1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevronDown, size: 18, color: Dg.text3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Başvurusuz ziyaret: tabela adı, sonuç ve isteğe bağlı not. Kaydedilince
/// kuryeye gösterilecek mesajla kapanır.
class _VisitOutcomeSheet extends ConsumerStatefulWidget {
  const _VisitOutcomeSheet();

  @override
  ConsumerState<_VisitOutcomeSheet> createState() => _VisitOutcomeSheetState();
}

class _VisitOutcomeSheetState extends ConsumerState<_VisitOutcomeSheet> {
  String? _outcome;
  String _note = '';
  String? _error;

  Future<void> _save() async {
    final ctrl = ref.read(doaProvider);
    final code = _outcome;
    if (code == null) return;
    final ok = await ctrl.recordVisit(outcomeCode: code, note: _note);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(ctrl.notice ?? 'Ziyaret kaydedildi.');
      ctrl.notice = null;
      return;
    }
    setState(() => _error = ctrl.takeError());
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ref.watch(doaProvider);
    final draft = ctrl.draft;
    if (draft == null) return const SizedBox.shrink();
    final ready = _outcome != null && draft.signName.trim().isNotEmpty;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ziyareti kaydet', style: Dg.typeH2()),
              const SizedBox(height: 6),
              Text(
                'Başvuru alınmayacaksa yalnız ziyaretin sonucunu kaydet. '
                'Yetkili, kimlik ya da belge istenmez.',
                style: Dg.typeCaption(color: Dg.text2),
              ),
              const SizedBox(height: 16),
              DoaField(
                key: const Key('doa-visit-sign'),
                label: 'Tabela adı',
                icon: LucideIcons.signpost,
                value: draft.signName,
                maxLength: DoaDraft.signLimit,
                capitalization: TextCapitalization.words,
                ok: draft.signName.trim().isNotEmpty,
                onChanged: (v) => ctrl.edit(draft.copyWith(signName: v)),
              ),
              const _Label('Sonuç'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in ctrl.visitOutcomes)
                    DoaPill(
                      key: Key('doa-outcome-${o.code}'),
                      label: o.label,
                      selected: _outcome == o.code,
                      onTap: () => setState(() => _outcome = o.code),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              DoaField(
                key: const Key('doa-visit-note'),
                label: 'Not',
                icon: LucideIcons.stickyNote,
                value: _note,
                maxLength: 1000,
                optional: true,
                capitalization: TextCapitalization.sentences,
                action: TextInputAction.done,
                onChanged: (v) => setState(() => _note = v),
              ),
              if (!draft.hasLocation) ...[
                const SizedBox(height: 4),
                Text(
                  'Konum alınamadı; ziyaret konumsuz kaydedilecek.',
                  style: Dg.typeCaption(color: Dg.text3),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: Dg.typeCaption(color: Dg.bad)),
              ],
              const SizedBox(height: 16),
              DgButton(
                key: const Key('doa-visit-save'),
                label: 'Ziyareti Kaydet',
                icon: LucideIcons.check,
                busy: ctrl.busy,
                onPressed: ready ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
