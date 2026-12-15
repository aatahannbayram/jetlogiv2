import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../capture_check.dart';
import '../local_image.dart';
import '../motion.dart';
import '../scan.dart';
import '../theme.dart';
import '../ui/status.dart';
import '../widgets.dart';
import 'doa_controller.dart';
import 'doa_models.dart';
import 'doa_ui.dart';

/// "Ziyaret edildi, üyelik yapılamadı" (1.20.0). Neden, tekrar ziyaret
/// günü ve not kurallarıyla tabela fotoğrafı `courier-doa/config`
/// listelerinden gelir; ekranda sabit liste yok. Kaydedilince kuryeye
/// gösterilecek cümleyle kapanır.
class DoaNoMembershipSheet extends ConsumerStatefulWidget {
  const DoaNoMembershipSheet({super.key});

  @override
  ConsumerState<DoaNoMembershipSheet> createState() =>
      _DoaNoMembershipSheetState();
}

class _DoaNoMembershipSheetState extends ConsumerState<DoaNoMembershipSheet> {
  DoaVisitReason? _reason;
  String _note = '';
  DateTime? _revisit;
  String? _photo;
  bool _weakPhoto = false;

  /// Kurye bir kez kaydetmeyi denedi: eksikler kırmızı görünür.
  bool _tried = false;

  /// Tarih isteyen neden seçilince sayfa "Tekrar ziyaret"e kayar.
  final _revisitAnchor = GlobalKey();

  void _revealRevisit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(DgMotion.standard, () {
        final target = _revisitAnchor.currentContext;
        if (!mounted || target == null || !target.mounted) return;
        Scrollable.ensureVisible(
          target,
          duration: DgMotion.standard,
          curve: Curves.easeOutCubic,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    });
  }

  Future<void> _takePhoto() async {
    final path = await capturePhoto();
    if (path == null || path == 'test://no-camera') {
      return;
    }
    final quality = await gradePhotoFile(path);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() {
      _photo = path;
      _weakPhoto = quality != null && !quality.ok;
    });
    ref.read(doaProvider).visitFieldError = null;
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _revisit ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 180)),
      helpText: 'Tekrar ziyaret günü',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
    );
    if (picked != null && mounted) setState(() => _revisit = _at10(picked));
  }

  /// Seçilen gün sabah 10:00 (yerel). Sunucu tarih-saat bekler.
  static DateTime _at10(DateTime day) =>
      DateTime(day.year, day.month, day.day, 10);

  void _quickDay(int days) {
    final now = DateTime.now();
    setState(() => _revisit = _at10(now.add(Duration(days: days))));
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    final reason = _reason;
    final ctrl = ref.read(doaProvider);
    if (reason == null) {
      ctrl.visitFieldError = (field: 'visitReason', message: 'Nedeni seç.');
      setState(() {});
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await ctrl.recordNoMembership(
      reason: reason,
      note: _note,
      revisitAt: _revisit,
      photoPath: _photo,
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(ctrl.notice ?? 'Ziyaret kaydedildi.');
      ctrl.notice = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ref.watch(doaProvider);
    final draft = ctrl.draft;
    final result = ctrl.noMembership;
    if (draft == null || result == null) return const SizedBox.shrink();
    final reason = _reason;
    final needRevisit = reason?.requiresRevisit ?? false;
    final needNote = reason?.requiresNote ?? false;
    final needPhoto = ctrl.visitPhotoRequired(reason);
    final serverError = ctrl.visitFieldError;
    String? errorFor(String field) =>
        serverError?.field == field ? serverError!.message : null;

    final missing = <String>[
      if (draft.signName.trim().isEmpty) 'tabela adı',
      if (reason == null) 'neden',
      if (needRevisit && _revisit == null) 'tekrar ziyaret günü',
      if (needNote && _note.trim().isEmpty) 'not',
      if (needPhoto && _photo == null) 'tabela fotoğrafı',
    ];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Header(title: result.label),
                      const SizedBox(height: 18),
                      DoaField(
                        key: const Key('doa-visit-sign'),
                        label: 'Tabela adı',
                        icon: LucideIcons.signpost,
                        value: draft.signName,
                        maxLength: DoaDraft.signLimit,
                        capitalization: TextCapitalization.words,
                        ok: draft.signName.trim().isNotEmpty,
                        error: errorFor('signName'),
                        onChanged: (v) =>
                            ctrl.edit(draft.copyWith(signName: v)),
                      ),
                      _SectionTitle(
                        'Neden',
                        hint: 'Bir tane seç',
                        error: errorFor('visitReason'),
                      ),
                      for (final r in ctrl.visitReasons)
                        _ReasonTile(
                          key: Key('doa-reason-${r.code}'),
                          reason: r,
                          selected: reason?.code == r.code,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ctrl.visitFieldError = null;
                            setState(() {
                              _reason = r;
                              if (!r.requiresRevisit) _revisit = null;
                            });
                            if (r.requiresRevisit) _revealRevisit();
                          },
                        ),
                      AnimatedSize(
                        duration: DgMotion.standard,
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        key: _revisitAnchor,
                        child: needRevisit
                            ? _RevisitPicker(
                                key: const Key('doa-revisit'),
                                value: _revisit,
                                error:
                                    errorFor('revisitAt') ??
                                    (_tried && _revisit == null
                                        ? 'Tekrar ziyaret gününü seç.'
                                        : null),
                                onQuick: _quickDay,
                                onPick: _pickDay,
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                      const SizedBox(height: 6),
                      DoaField(
                        key: const Key('doa-visit-note'),
                        label: 'Not',
                        icon: LucideIcons.stickyNote,
                        value: _note,
                        maxLength: 1000,
                        optional: !needNote,
                        helper: needNote ? 'Ne olduğunu kısaca yaz.' : null,
                        capitalization: TextCapitalization.sentences,
                        action: TextInputAction.done,
                        ok: needNote && _note.trim().isNotEmpty,
                        error:
                            errorFor('note') ??
                            (_tried && needNote && _note.trim().isEmpty
                                ? 'Kısa bir not yaz.'
                                : null),
                        onChanged: (v) => setState(() => _note = v),
                      ),
                      _SectionTitle(
                        'Tabela fotoğrafı',
                        hint: needPhoto ? 'Zorunlu' : 'İsteğe bağlı',
                      ),
                      _SignPhoto(
                        path: _photo,
                        weak: _weakPhoto,
                        error:
                            errorFor('photo') ??
                            (_tried && needPhoto && _photo == null
                                ? 'Tabelanın fotoğrafını çek.'
                                : null),
                        onTake: _takePhoto,
                      ),
                      if (!draft.hasLocation) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.mapPinOff,
                              size: 15,
                              color: Dg.text3,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Konum alınamadı; ziyaret konumsuz kaydedilecek.',
                                style: Dg.typeCaption(color: Dg.text3),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (errorFor('form') case final text?) ...[
                        const SizedBox(height: 12),
                        DoaCallout(
                          key: const Key('doa-visit-error'),
                          icon: LucideIcons.circleAlert,
                          tone: DgTone.bad,
                          text: text,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _SaveBar(missing: missing, busy: ctrl.busy, onSave: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DgIconBadge(
          icon: LucideIcons.doorClosed,
          tone: DgTone.warn,
          size: 44,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Dg.ui(size: 19, weight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'Nedeni seç, tabelanın fotoğrafını çek. Yetkili, kimlik ya '
                'da belge istenmez.',
                style: Dg.typeCaption(color: Dg.text2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.hint, this.error});

  final String text;
  final String? hint;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: Dg.ui(
                    size: 15,
                    weight: FontWeight.w800,
                    color: Dg.text1,
                  ),
                ),
              ),
              if (hint != null)
                Text(hint!, style: Dg.typeCaption(color: Dg.text3)),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 4),
            Text(error!, style: Dg.typeCaption(color: Dg.bad)),
          ],
        ],
      ),
    );
  }
}

/// Tek nedeni seçen satır: geniş dokunma alanı, seçim halkası ve nedenin
/// ne isteyeceği (tarih, not).
class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    super.key,
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final DoaVisitReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final asks = [
      if (reason.requiresRevisit) 'Tekrar ziyaret günü',
      if (reason.requiresNote) 'Not',
    ];
    final c = Dg.highlight;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: reason.label,
        child: Material(
          color: selected ? c.withValues(alpha: 0.10) : Dg.surface2,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: AnimatedContainer(
              duration: DgMotion.quick,
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? c : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: DgMotion.quick,
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? c : Colors.transparent,
                      border: Border.all(
                        color: selected ? c : Dg.text3,
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            LucideIcons.check,
                            size: 12,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reason.label,
                          style: Dg.ui(
                            size: 15,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        if (asks.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${asks.join(' ve ')} istenir',
                              style: Dg.typeCaption(color: Dg.text3),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tekrar ziyaret günü: üç hızlı seçim ve takvim.
class _RevisitPicker extends StatelessWidget {
  const _RevisitPicker({
    super.key,
    required this.value,
    required this.onQuick,
    required this.onPick,
    this.error,
  });

  final DateTime? value;
  final ValueChanged<int> onQuick;
  final VoidCallback onPick;
  final String? error;

  bool _is(int days) {
    final v = value;
    if (v == null) return false;
    final d = DateTime.now().add(Duration(days: days));
    return v.year == d.year && v.month == d.month && v.day == d.day;
  }

  @override
  Widget build(BuildContext context) {
    final quick = _is(1) || _is(3) || _is(7);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle('Tekrar ziyaret', hint: 'Zorunlu', error: error),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            DoaPill(
              key: const Key('doa-revisit-1'),
              label: 'Yarın',
              selected: _is(1),
              onTap: () => onQuick(1),
            ),
            DoaPill(
              key: const Key('doa-revisit-3'),
              label: '3 gün sonra',
              selected: _is(3),
              onTap: () => onQuick(3),
            ),
            DoaPill(
              key: const Key('doa-revisit-7'),
              label: '1 hafta sonra',
              selected: _is(7),
              onTap: () => onQuick(7),
            ),
            DoaPill(
              key: const Key('doa-revisit-pick'),
              icon: LucideIcons.calendarDays,
              label: value != null && !quick ? doaDay(value!) : 'Tarih seç',
              selected: value != null && !quick,
              onTap: onPick,
            ),
          ],
        ),
        if (value != null) ...[
          const SizedBox(height: 8),
          Text(
            '${doaDay(value!)} tekrar uğranacak.',
            key: const Key('doa-revisit-day'),
            style: Dg.typeCaption(color: Dg.text2),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Tabela fotoğrafı: boşken tek büyük çekim alanı, çekilince önizleme.
class _SignPhoto extends StatelessWidget {
  const _SignPhoto({
    required this.path,
    required this.weak,
    required this.onTake,
    this.error,
  });

  final String? path;
  final bool weak;
  final VoidCallback onTake;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final p = path;
    final edge = error != null ? Dg.bad : Dg.cardEdge;
    if (p == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Dg.surface2,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: const Key('doa-visit-photo'),
              borderRadius: BorderRadius.circular(16),
              onTap: onTake,
              child: Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: edge, width: 1.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Dg.highlight.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.camera,
                        size: 24,
                        color: Dg.highlight,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tabelanın fotoğrafını çek',
                      style: Dg.ui(size: 15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tabela tam kadrajda ve okunur olsun',
                      style: Dg.typeCaption(color: Dg.text3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 6),
            Text(error!, style: Dg.typeCaption(color: Dg.bad)),
          ],
        ],
      );
    }
    final preview = !p.startsWith('test://') && !p.startsWith('demo://');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 170,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (preview)
                  localImage(p, fit: BoxFit.cover)
                else
                  Container(
                    color: Dg.ok.withValues(alpha: 0.10),
                    child: Icon(LucideIcons.signpost, size: 36, color: Dg.ok),
                  ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    key: const Key('doa-visit-photo-ok'),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Dg.ok,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      LucideIcons.check,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (weak) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(LucideIcons.triangleAlert, size: 15, color: Dg.warn),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Fotoğraf zayıf görünüyor. Tabela okunmuyorsa yeniden çek.',
                  style: Dg.typeCaption(color: Dg.warn),
                ),
              ),
            ],
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            error!,
            key: const Key('doa-visit-photo-error'),
            style: Dg.typeCaption(color: Dg.bad),
          ),
        ],
        const SizedBox(height: 8),
        DgButton(
          key: const Key('doa-visit-photo-retake'),
          label: 'Yeniden çek',
          icon: LucideIcons.camera,
          height: 44,
          tone: DgButtonTone.secondary,
          onPressed: onTake,
        ),
      ],
    );
  }
}

/// Alt bar: eksik varsa ne eksik, yoksa kaydet. Düğme hep görünür.
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.missing,
    required this.busy,
    required this.onSave,
  });

  final List<String> missing;
  final bool busy;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      decoration: BoxDecoration(
        color: Dg.surface1,
        border: Border(top: BorderSide(color: Dg.cardEdge)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSwitcher(
            duration: DgMotion.quick,
            child: missing.isEmpty
                ? const SizedBox(height: 0, key: ValueKey('none'))
                : Padding(
                    key: ValueKey(missing.join()),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Kaydetmek için: ${missing.join(', ')}',
                      key: const Key('doa-visit-missing'),
                      textAlign: TextAlign.center,
                      style: Dg.typeCaption(color: Dg.text3),
                    ),
                  ),
          ),
          DgButton(
            key: const Key('doa-visit-save'),
            label: 'Ziyareti Kaydet',
            icon: LucideIcons.check,
            busy: busy,
            onPressed: missing.isEmpty ? onSave : null,
          ),
        ],
      ),
    );
  }
}

/// "18 Ara Perşembe".
String doaDay(DateTime at) {
  const months = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
  const days = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  return '${at.day} ${months[at.month - 1]} ${days[at.weekday - 1]}';
}

// ---- Ziyaret geçmişi ----

/// Ziyaretlerim: neden, tekrar ziyaret günü ve tabela fotoğrafı durumu.
/// Fotoğrafı eksik ziyarette "Fotoğraf ekle" (7 gün içinde).
class DoaVisitHistoryScreen extends ConsumerStatefulWidget {
  const DoaVisitHistoryScreen({super.key});

  @override
  ConsumerState<DoaVisitHistoryScreen> createState() =>
      _DoaVisitHistoryScreenState();
}

class _DoaVisitHistoryScreenState extends ConsumerState<DoaVisitHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(doaProvider).loadVisitHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ref.watch(doaProvider);
    final items = ctrl.visitHistory;
    final missing = ctrl.visitsMissingPhoto.length;
    return Scaffold(
      backgroundColor: Dg.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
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
                      'Ziyaretlerim',
                      style: Dg.ui(size: 18, weight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            if (ctrl.visitHistoryLoading && items.isEmpty)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ctrl.loadVisitHistory(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(Dg.s16, 4, Dg.s16, 40),
                  children: [
                    if (missing > 0) ...[
                      DoaCallout(
                        icon: LucideIcons.camera,
                        tone: DgTone.warn,
                        title: '$missing ziyarette tabela fotoğrafı eksik',
                        text: 'Ziyaretten sonraki 7 gün içinde eklenebilir.',
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (ctrl.visitHistoryError case final e? when items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Column(
                          children: [
                            DgEmptyState(
                              icon: LucideIcons.cloudOff,
                              title: 'Ziyaretler yüklenemedi',
                              body: e,
                            ),
                            const SizedBox(height: 12),
                            DgButton(
                              label: 'Tekrar dene',
                              expand: false,
                              tone: DgButtonTone.secondary,
                              onPressed: () => ctrl.loadVisitHistory(),
                            ),
                          ],
                        ),
                      )
                    else if (items.isEmpty && !ctrl.visitHistoryLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: DgEmptyState(
                          icon: LucideIcons.mapPinned,
                          title: 'Henüz ziyaret yok',
                          body: 'Kaydettiğin ziyaretler burada görünür.',
                        ),
                      ),
                    for (final v in items) DoaVisitCard(visit: v),
                    if (ctrl.visitHistoryHasMore)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: DgButton(
                          key: const Key('doa-visits-more'),
                          label: 'Daha fazla göster',
                          tone: DgButtonTone.secondary,
                          busy: ctrl.visitHistoryLoading,
                          onPressed: () => ctrl.loadVisitHistory(more: true),
                        ),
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
}

/// Geçmişteki tek ziyaret. Fotoğraf eksikse kart içinde "Fotoğraf ekle".
class DoaVisitCard extends ConsumerStatefulWidget {
  const DoaVisitCard({super.key, required this.visit});

  final DoaVisitRecord visit;

  @override
  ConsumerState<DoaVisitCard> createState() => _DoaVisitCardState();
}

class _DoaVisitCardState extends ConsumerState<DoaVisitCard> {
  bool _busy = false;
  String? _error;

  Future<void> _addPhoto() async {
    final path = await capturePhoto();
    if (path == null || path == 'test://no-camera') {
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref.read(doaProvider).addVisitPhoto(widget.visit, path);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Tabela fotoğrafı eklendi.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.visit;
    final applied = v.resultCode == 'APPLICATION';
    final canAdd = v.photoMissing && v.photoWindowOpen;
    final (String statusText, DgTone tone) = applied
        ? ('Başvuru alındı', DgTone.ok)
        : v.photoMissing
        ? (
            v.photoWindowOpen ? 'Fotoğraf eksik' : 'Fotoğraf eklenemedi',
            DgTone.warn,
          )
        : v.photoCount > 0
        ? ('Tabela fotoğrafı var', DgTone.ok)
        : (v.resultLabel ?? 'Ziyaret edildi', DgTone.neutral);
    final reason = v.reasonLabel ?? (applied ? null : v.resultLabel);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DgCard(
        key: Key('doa-visit-${v.id}'),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgIconBadge(
                  icon: applied
                      ? LucideIcons.fileCheck2
                      : LucideIcons.doorClosed,
                  tone: v.photoMissing ? DgTone.warn : DgTone.neutral,
                  size: 42,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.signName.isEmpty ? 'İşletme' : v.signName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Dg.ui(size: 16, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          ?reason,
                          if (v.visitedAt != null) doaDate(v.visitedAt!),
                        ].join('  ·  '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Dg.typeCaption(color: Dg.text2),
                      ),
                      if (v.revisitAt != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.calendarClock,
                              size: 14,
                              color: Dg.text3,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Tekrar ziyaret: ${doaDay(v.revisitAt!)}',
                              style: Dg.typeCaption(color: Dg.text3),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      DgDotStatus(label: statusText, color: dgToneColor(tone)),
                    ],
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: Dg.typeCaption(color: Dg.bad)),
            ],
            if (canAdd) ...[
              const SizedBox(height: 12),
              DgButton(
                key: Key('doa-visit-add-photo-${v.id}'),
                label: 'Fotoğraf ekle',
                icon: LucideIcons.camera,
                height: 44,
                busy: _busy,
                onPressed: _addPhoto,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
