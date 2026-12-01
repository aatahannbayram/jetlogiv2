import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../launchers.dart';
import '../motion.dart';
import '../theme.dart';
import '../ui/layout.dart';
import '../ui/status.dart';
import '../widgets.dart';
import 'doa_controller.dart';
import 'doa_media.dart';
import 'doa_models.dart';
import 'doa_ui.dart';
import 'doa_wizard.dart';

/// Başvuru takibi. Önce "ne yapmalıyım", sonra "nerede", en son ayrıntı.
class DoaTrackingScreen extends ConsumerStatefulWidget {
  const DoaTrackingScreen({
    super.key,
    required this.id,
    this.justSubmitted = false,
  });

  final String id;

  /// Sihirbazdan yeni gelindiyse üstte "Başvuru alındı" kutusu çıkar.
  final bool justSubmitted;

  @override
  ConsumerState<DoaTrackingScreen> createState() => _DoaTrackingScreenState();
}

class _DoaTrackingScreenState extends ConsumerState<DoaTrackingScreen> {
  String get id => widget.id;
  bool get justSubmitted => widget.justSubmitted;

  @override
  void initState() {
    super.initState();
    // Canlı: ekran açılınca güncel durum (push bildirimi henüz yok).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(doaProvider).loadDetail(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(
      doaProvider.select((c) => c.visits.where((a) => a.id == id).firstOrNull),
    );
    final notice = ref.watch(doaProvider.select((c) => c.notice));
    if (app == null) {
      return Scaffold(
        backgroundColor: Dg.bg,
        body: SafeArea(
          child: Column(
            children: [
              _Bar(number: null),
              const Expanded(
                child: DgEmptyState(
                  icon: LucideIcons.searchX,
                  title: 'Kayıt yok',
                ),
              ),
            ],
          ),
        ),
      );
    }
    final targeted = app.visitKind == DoaVisitKind.targetedFix;
    final status = doaStatusView(
      app.status,
      targeted: targeted,
      text: app.statusText,
    );
    final current = groupOf(app.status);
    var i = 0;
    return Scaffold(
      backgroundColor: Dg.bg,
      body: SafeArea(
        child: Column(
          children: [
            _Bar(number: app.number),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(doaProvider).loadDetail(id),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(Dg.s16, 4, Dg.s16, 40),
                  children: [
                    if (justSubmitted && notice == null) ...[
                      Appear(
                        child: DoaCallout(
                          icon: LucideIcons.partyPopper,
                          tone: DgTone.ok,
                          title: 'Başvuru alındı',
                          text: 'Dijital kontrol başladı. Sonucu bu ekrandan ve Görevler listesinden izleyebilirsin.',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (notice != null) ...[
                      DoaCallout(
                        icon: LucideIcons.copy,
                        tone: DgTone.warn,
                        title: 'Açık kayıt bulundu',
                        text: notice,
                        textKey: const Key('doa-duplicate'),
                      ),
                      const SizedBox(height: 12),
                    ],
                    StaggerIn(
                      index: i++,
                      child: _HeroCard(app: app, status: status),
                    ),
                    if (app.rejectionReason != null) ...[
                      const SizedBox(height: 12),
                      DoaCallout(
                        icon: LucideIcons.circleX,
                        tone: DgTone.bad,
                        title: 'Reddedildi',
                        text: app.rejectionReason!,
                      ),
                    ],
                    if (app.remote &&
                        app.status == DoaStatus.draft &&
                        app.allowedActions.contains('EDIT')) ...[
                      const SizedBox(height: 12),
                      DgButton(
                        label: 'Başvuruya devam et',
                        icon: LucideIcons.pencilLine,
                        onPressed: () {
                          ref.read(doaProvider).openDraft(app.form);
                          Navigator.of(context).pushReplacement(
                            DgPageRoute<void>(
                              builder: (_) => const DoaWizardScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                    if (app.issues.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      StaggerIn(
                        index: i++,
                        child: _IssuesPanel(app: app),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (targeted) ...[
                      const DoaCallout(
                        icon: LucideIcons.crosshair,
                        tone: DgTone.accent,
                        title: 'Hedefli saha görevi',
                        text: 'Bu ziyaret yerinde düzeltme için açıldı.',
                        textKey: Key('doa-targeted'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (app.custodyWithCourier) ...[
                      const DoaCallout(
                        icon: LucideIcons.package,
                        title: 'Islak imzalı evrak sende',
                        text: 'Kuryede muhafaza. Nihai onaydan sonra 5021 açılır.',
                        textKey: Key('doa-custody'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (app.commissionStarted) ...[
                      const DoaCallout(
                        icon: LucideIcons.wallet,
                        tone: DgTone.ok,
                        title: 'Hakediş',
                        text: 'Hakediş başladı. Evrak merkezde teslim alındı.',
                        textKey: Key('doa-commission'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (app.unreachableSmsSentAt != null) ...[
                      const DoaCallout(
                        icon: LucideIcons.messageSquare,
                        tone: DgTone.neutral,
                        text: 'Ulaşılamadı SMS’i bu aksiyon için bir kez gönderildi.',
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 10),
                    const DoaSectionLabel('Süreç'),
                    StaggerIn(
                      index: i++,
                      child: DgPanel(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Column(
                          children: app.timeline.isNotEmpty
                              ? [
                                  for (final (i, t) in app.timeline.indexed)
                                    _GroupRow(
                                      title: t.label,
                                      detail: switch (t.state) {
                                        'ATTENTION' => 'Düzeltme bekliyor',
                                        'FAILED' => 'Reddedildi',
                                        'CURRENT' => 'Sürüyor',
                                        _ => '',
                                      },
                                      at: t.at,
                                      last: i == app.timeline.length - 1,
                                      bad:
                                          t.state == 'ATTENTION' ||
                                          t.state == 'FAILED',
                                      state: switch (t.state) {
                                        'DONE' => _RowState.done,
                                        'PENDING' => _RowState.empty,
                                        _ => _RowState.now,
                                      },
                                    ),
                                ]
                              : [
                                  for (final group in DoaGroup.values)
                                    _GroupRow(
                                      title: groupTitle(group),
                                      detail: groupDetail(group, app.status),
                                      at: _groupTime(app, group),
                                      last: group == DoaGroup.values.last,
                                      bad:
                                          group == current &&
                                          (app.status ==
                                                  DoaStatus.needsDocument ||
                                              app.status == DoaStatus.rejected),
                                      state: group.index < current.index
                                          ? _RowState.done
                                          : group.index == current.index
                                          ? (statusIsDone(app.status)
                                                ? _RowState.done
                                                : _RowState.now)
                                          : _RowState.empty,
                                    ),
                                ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const DoaSectionLabel('İşletme'),
                    StaggerIn(
                      index: i++,
                      child: _BusinessPanel(app: app),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static DateTime? _groupTime(DoaApplication app, DoaGroup group) {
    DateTime? at;
    for (final m in app.marks) {
      if (groupOf(m.status) == group) at = m.at;
    }
    return at;
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.number});

  final String? number;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Dg.s16, 10, Dg.s16, 10),
      child: Row(
        children: [
          DoaRoundButton(
            icon: LucideIcons.arrowLeft,
            tooltip: 'Geri',
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Başvuru detayı',
              style: Dg.ui(size: 18, weight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.app, required this.status});

  final DoaApplication app;
  final DgStatus status;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: app.number));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text('${app.number} kopyalandı')));
  }

  void _enlarge(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QrImageView(
                data: app.barcode,
                size: 240,
                backgroundColor: Colors.white,
              ),
              const SizedBox(height: 12),
              Text(
                app.barcode,
                style: Dg.ui(
                  size: 16,
                  weight: FontWeight.w700,
                  color: Dg.night,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Evrak zarfına ya da merkez okutmasına',
                style: Dg.ui(size: 13, color: const Color(0xFF5B6275)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = doaStatusCode(app.status);
    final c = dgToneColor(status.tone);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dg.radiusHero),
        color: Dg.surface1,
        border: Border.all(color: Dg.cardEdge),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(c.withValues(alpha: 0.14), Dg.surface1),
            Dg.surface1,
          ],
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.title,
                      style: Dg.ui(
                        size: 22,
                        weight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    if (app.place.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(LucideIcons.mapPin, size: 14, color: Dg.text3),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              app.place,
                              style: Dg.typeCaption(color: Dg.text3),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    DgStatusPill.of(status),
                    if (code != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 2),
                        child: Text(
                          'Fiziksel form kodu $code',
                          style: Dg.typeCaption(color: Dg.text3),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: 'QR kodu büyüt',
                child: GestureDetector(
                  onTap: () => _enlarge(context),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: QrImageView(
                      key: const Key('doa-barcode'),
                      data: app.barcode,
                      size: 84,
                      padding: EdgeInsets.zero,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Pressable(
            onTap: () => _copy(context),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              decoration: BoxDecoration(
                color: Dg.surface2.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text('İşlem no', style: Dg.typeCaption(color: Dg.text3)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      app.number,
                      style: Dg.ui(
                        size: 15,
                        weight: FontWeight.w800,
                      ).copyWith(letterSpacing: 0.4),
                    ),
                  ),
                  Icon(LucideIcons.copy, size: 16, color: Dg.text3),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IssuesPanel extends ConsumerWidget {
  const _IssuesPanel({required this.app});

  final DoaApplication app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Dg.bad;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dg.radiusHero),
        color: c.withValues(alpha: Dg.dark ? 0.10 : 0.06),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            app.issues.length == 1
                ? '1 evrakı yeniden yükle'
                : '${app.issues.length} evrakı yeniden yükle',
            style: Dg.ui(size: 18, weight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Self Servis SMS birincildir; saha SMS atmaz. Gerekirse yeniden yükleyin.',
            key: const Key('doa-self-service'),
            style: Dg.typeCaption(color: Dg.text2),
          ),
          const SizedBox(height: 8),
          for (final issue in app.issues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          issue.title,
                          style: Dg.ui(size: 15, weight: FontWeight.w700),
                        ),
                        Text(
                          issue.label,
                          style: Dg.ui(
                            size: 13,
                            weight: FontWeight.w600,
                            color: c,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  DgButton(
                    key: Key('doa-reupload-${issue.slot.name}'),
                    label: 'Yükle',
                    icon: LucideIcons.camera,
                    height: 44,
                    expand: false,
                    onPressed: () async {
                      final path = await pickDoaPhoto(camera: true);
                      if (path == null) return;
                      HapticFeedback.lightImpact();
                      await ref
                          .read(doaProvider)
                          .replace(id: app.id, slot: issue.slot, path: path);
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BusinessPanel extends StatelessWidget {
  const _BusinessPanel({required this.app});

  final DoaApplication app;

  @override
  Widget build(BuildContext context) {
    final f = app.form;
    final address = [
      f.line,
      f.neighborhood,
      [f.district, f.city].where((s) => s.trim().isNotEmpty).join(' / '),
    ].where((s) => s.trim().isNotEmpty).join(', ');
    return DgPanel(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: Column(
        children: [
          DgInfoRow(
            icon: LucideIcons.fileBadge,
            label: 'Unvan',
            value: f.legalName,
          ),
          DgInfoRow(
            icon: LucideIcons.hash,
            label: f.taxIdType == DoaTaxIdType.tckn ? 'TCKN' : 'VKN',
            value: f.taxId,
          ),
          if (f.siteKind == DoaSiteKind.branch)
            DgInfoRow(
              icon: LucideIcons.gitBranch,
              label: 'Şube',
              value: f.branchName,
            ),
          DgInfoRow(icon: LucideIcons.mapPin, label: 'Adres', value: address),
          DgInfoRow(
            icon: LucideIcons.userRound,
            label: 'Yetkili',
            value: '${f.firstName} ${f.lastName}'.trim(),
          ),
          DgInfoRow(
            icon: LucideIcons.smartphone,
            label: 'Telefon',
            value: formatMobile(f.mobile),
            trailing: f.mobile.trim().isEmpty
                ? null
                : IconButton(
                    tooltip: 'Yetkiliyi ara',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => dialNumber(context, f.mobile),
                    icon: Icon(LucideIcons.phone, size: 18, color: Dg.ok),
                  ),
          ),
        ],
      ),
    );
  }
}

enum _RowState { done, now, empty }

/// Süreç adımı: solda bağlantılı daire, sağda başlık, durum ve tarih.
class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.title,
    required this.detail,
    required this.state,
    required this.last,
    this.at,
    this.bad = false,
  });

  final String title;
  final String detail;
  final _RowState state;
  final bool last;
  final DateTime? at;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _RowState.done => Dg.ok,
      _RowState.now => bad ? Dg.bad : Dg.highlight,
      _RowState.empty => Dg.text3,
    };
    final dot = Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == _RowState.done
            ? Dg.ok
            : state == _RowState.now
            ? color.withValues(alpha: 0.16)
            : Dg.surface2,
        border: Border.all(
          color: state == _RowState.empty ? Dg.hairline : color,
          width: state == _RowState.now ? 2 : 1,
        ),
      ),
      child: state == _RowState.done
          ? const Icon(LucideIcons.check, size: 14, color: Colors.white)
          : state == _RowState.now
          ? Center(
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            )
          : null,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                dot,
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: state == _RowState.done
                            ? Dg.ok.withValues(alpha: 0.6)
                            : Dg.hairline,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 3, bottom: last ? 12 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: Dg.ui(
                            size: 15,
                            weight: FontWeight.w700,
                            color: state == _RowState.empty
                                ? Dg.text3
                                : Dg.text1,
                          ),
                        ),
                      ),
                      if (at != null)
                        Text(
                          doaDate(at!),
                          style: Dg.typeCaption(color: Dg.text3),
                        ),
                    ],
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: Dg.typeCaption(
                        color: state == _RowState.now ? color : Dg.text2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
