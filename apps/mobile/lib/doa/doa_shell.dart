import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../brand.dart';
import '../launchers.dart';
import '../motion.dart';
import '../session.dart';
import '../theme.dart';
import '../ui/controls.dart';
import '../ui/layout.dart';
import '../ui/status.dart';
import '../widgets.dart';
import 'doa_controller.dart';
import 'doa_models.dart';
import 'doa_tracking.dart';
import 'doa_ui.dart';
import 'doa_visits.dart';
import 'doa_wizard.dart';

const _supportPhone = '08504802566';

/// DOA'nın kendi kabuğu. Kurye sekmeleri burada görünmez; üst bar ve alt
/// gezinme bütün sekmelerde aynı kalır (sekme değişince ekran kaymaz).
class DoaShellScreen extends ConsumerStatefulWidget {
  const DoaShellScreen({super.key, this.root = false});

  /// Uygulama doğrudan bu kabukla açıldıysa kurye alanına dönüş yoktur.
  final bool root;

  @override
  ConsumerState<DoaShellScreen> createState() => _DoaShellScreenState();
}

class _DoaShellScreenState extends ConsumerState<DoaShellScreen>
    with WidgetsBindingObserver {
  int _index = 0;
  DoaFilter _filter = DoaFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Uygulamaya dönünce internetsiz kaydedilmiş ziyaretler gönderilir.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(doaProvider).flushPendingVisits();
    }
  }

  void _openNew() {
    ref.read(doaProvider).startVisit();
    Navigator.of(context)
        .push(DgPageRoute<void>(builder: (_) => const DoaWizardScreen()));
  }

  void _openTasks(DoaFilter filter) => setState(() {
    _filter = filter;
    _index = 1;
  });

  void _back() {
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    if (!widget.root) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(sessionProvider.select((s) => s.courier.fullName));
    final showBack = _index != 0 || !widget.root;
    final pages = [
      DoaHomePage(
        name: name,
        onNew: _openNew,
        onOpenTasks: _openTasks,
        onOpenRecords: () => setState(() => _index = 2),
      ),
      DoaTasksPage(
        filter: _filter,
        onFilter: (f) => setState(() => _filter = f),
        onNew: _openNew,
      ),
      const DoaRecordsPage(),
      DoaProfilePage(name: name, root: widget.root),
    ];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        backgroundColor: Dg.bg,
        bottomNavigationBar: DgPillNav(
          index: _index,
          onChanged: (i) => setState(() => _index = i),
          items: const [
            (LucideIcons.house, LucideIcons.house, 'Ana Sayfa'),
            (LucideIcons.clipboardList, LucideIcons.clipboardList, 'Görevler'),
            (LucideIcons.search, LucideIcons.search, 'Kayıtlar'),
            (LucideIcons.circleUser, LucideIcons.circleUser, 'Profil'),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TopBar(showBack: showBack, onBack: _back),
              Expanded(
                child: IndexedStack(index: _index, children: pages),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sabit üst bar: geri, marka ve "DOA Saha" rozeti. Bütün sekmelerde aynı
/// yükseklikte durur.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.showBack, required this.onBack});

  final bool showBack;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dg.s16),
        child: Row(
          children: [
            if (showBack) ...[
              DoaRoundButton(
                key: const Key('doa-back'),
                icon: LucideIcons.arrowLeft,
                tooltip: 'Geri',
                onTap: onBack,
              ),
              const SizedBox(width: 12),
            ],
            DijigooWordmark(height: 30, onDark: Dg.dark),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [
                    Dg.dgMor.withValues(alpha: 0.22),
                    Dg.dgTurkuaz.withValues(alpha: 0.16),
                  ],
                ),
                border: Border.all(color: Dg.dgTurkuaz.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.store, size: 14, color: Dg.highlight),
                  const SizedBox(width: 6),
                  Text(
                    'DOA Saha',
                    style: Dg.ui(size: 13, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DoaHomePage extends ConsumerWidget {
  const DoaHomePage({
    super.key,
    required this.name,
    required this.onNew,
    required this.onOpenTasks,
    required this.onOpenRecords,
  });

  final String name;
  final VoidCallback onNew;
  final ValueChanged<DoaFilter> onOpenTasks;
  final VoidCallback onOpenRecords;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.watch(doaProvider);
    final visits = ctrl.visits;
    final drafts = ctrl.drafts;
    final action = visits.where(doaNeedsAction).toList();
    final recent = [...visits.where((a) => !doaNeedsAction(a))]
      ..sort((a, b) {
        final ta = doaLastMark(a);
        final tb = doaLastMark(b);
        if (ta == null || tb == null) return 0;
        return tb.compareTo(ta);
      });
    var i = 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dg.s16, 4, Dg.s16, 120),
      children: [
        StaggerIn(
          index: i++,
          child: _Hero(
            name: name,
            actionCount: action.length,
            draft: drafts.isEmpty ? null : drafts.last,
            onNew: onNew,
            onResume: (d) {
              ref.read(doaProvider).openDraft(d);
              Navigator.of(context).push(
                DgPageRoute<void>(builder: (_) => const DoaWizardScreen()),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        if (ctrl.pendingVisitCount > 0) ...[
          GestureDetector(
            key: const Key('doa-pending-visits'),
            onTap: () => ref.read(doaProvider).flushPendingVisits(),
            child: DoaCallout(
              icon: LucideIcons.cloudOff,
              tone: DgTone.warn,
              title: '${ctrl.pendingVisitCount} ziyaret gönderilmeyi bekliyor',
              text: 'İnternet gelince kendiliğinden gider. Şimdi denemek için dokun.',
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (ctrl.rejectedVisits.isNotEmpty) ...[
          GestureDetector(
            key: const Key('doa-rejected-visits'),
            onTap: () => ref.read(doaProvider).dismissRejectedVisits(),
            child: DoaCallout(
              icon: LucideIcons.circleAlert,
              tone: DgTone.bad,
              title: '${ctrl.rejectedVisits.length} ziyaret gönderilemedi',
              text: '${ctrl.rejectedVisits.join('\n')}\nKapatmak için dokun.',
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (ctrl.visitsMissingPhoto.isNotEmpty) ...[
          GestureDetector(
            key: const Key('doa-missing-photos'),
            onTap: () => _openVisits(context),
            child: DoaCallout(
              icon: LucideIcons.camera,
              tone: DgTone.warn,
              title:
                  '${ctrl.visitsMissingPhoto.length} ziyarette tabela fotoğrafı eksik',
              text: 'Eklemek için dokun. Ziyaretten sonraki 7 gün açık.',
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (action.isNotEmpty) ...[
          DoaSectionLabel(
            'Senden bekleyenler',
            trailing: _Count(action.length, tone: DgTone.bad),
          ),
          for (final app in action)
            StaggerIn(
              index: i++,
              child: DoaAppCard(app: app, emphasize: true),
            ),
          const SizedBox(height: 12),
        ],
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 12),
          DoaSectionLabel(
            'Başvurularım',
            trailing: GestureDetector(
              onTap: () => onOpenTasks(DoaFilter.all),
              child: Text(
                'Tümü',
                style: Dg.ui(
                  size: 13,
                  weight: FontWeight.w700,
                  color: Dg.highlight,
                ),
              ),
            ),
          ),
          for (final app in recent.take(4))
            StaggerIn(
              index: i++,
              child: DoaAppCard(app: app),
            ),
        ],
        if (ctrl.visitHistory.isNotEmpty) ...[
          const SizedBox(height: 12),
          DoaSectionLabel(
            'Ziyaretlerim',
            trailing: GestureDetector(
              key: const Key('doa-visits-all'),
              onTap: () => _openVisits(context),
              child: Text(
                'Tümü',
                style: Dg.ui(
                  size: 13,
                  weight: FontWeight.w700,
                  color: Dg.highlight,
                ),
              ),
            ),
          ),
          for (final v in ctrl.visitHistory.take(3))
            StaggerIn(
              index: i++,
              child: DoaVisitCard(visit: v),
            ),
        ],
      ],
    );
  }

  void _openVisits(BuildContext context) => Navigator.of(context)
      .push(DgPageRoute<void>(builder: (_) => const DoaVisitHistoryScreen()));
}

/// Karşılama kartı: kimsin, bugün ne bekliyor, tek ana eylem.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.name,
    required this.actionCount,
    required this.draft,
    required this.onNew,
    required this.onResume,
  });

  final String name;
  final int actionCount;
  final DoaDraft? draft;
  final VoidCallback onNew;
  final ValueChanged<DoaDraft> onResume;

  @override
  Widget build(BuildContext context) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    final hello = first.isEmpty ? 'Merhaba' : 'Merhaba, $first';
    final line = actionCount > 0
        ? '$actionCount başvuruda düzeltme var. Önce onları hallet.'
        : 'Yeni işletme kaydı 8 kısa adım sürer.';
    final d = draft;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dg.radiusHero),
        border: Border.all(color: Dg.cardEdge),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(Dg.dgMor.withValues(alpha: 0.18), Dg.surface1),
            Color.alphaBlend(Dg.dgMavi.withValues(alpha: 0.06), Dg.surface1),
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hello,
                  style: Dg.ui(size: 24, weight: FontWeight.w800, height: 1.15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(line, style: Dg.ui(size: 14, color: Dg.text2, height: 1.4)),
          const SizedBox(height: 18),
          DgGradientButton(
            key: const Key('doa-new-visit'),
            label: 'Yeni işletme ziyareti',
            icon: LucideIcons.plus,
            onPressed: onNew,
          ),
          if (d != null) ...[
            const SizedBox(height: 12),
            Pressable(
              onTap: () => onResume(d),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                decoration: BoxDecoration(
                  color: Dg.surface2.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.history, size: 18, color: Dg.warn),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        d.signName.trim().isEmpty
                            ? 'Yarım kalan taslağa devam et'
                            : '${d.signName.trim()} taslağına devam et',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Dg.ui(size: 14, weight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${d.checklist.where((r) => r.ok).length}/7',
                      style: Dg.typeCaption(color: Dg.text3),
                    ),
                    const SizedBox(width: 4),
                    Icon(LucideIcons.chevronRight, size: 18, color: Dg.text3),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, {required this.tone});

  final int value;
  final DgTone tone;

  @override
  Widget build(BuildContext context) {
    final c = dgToneColor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$value',
        style: Dg.ui(size: 12.5, weight: FontWeight.w800, color: c),
      ),
    );
  }
}

/// Başvuru kartı: durum rozeti, işletme, yer, numara ve son hareket.
class DoaAppCard extends StatelessWidget {
  const DoaAppCard({super.key, required this.app, this.emphasize = false});

  final DoaApplication app;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final targeted = app.visitKind == DoaVisitKind.targetedFix;
    final status = doaStatusView(
      app.status,
      targeted: targeted,
      text: app.statusText,
    );
    final last = doaLastMark(app);
    final issueLine = app.issues.isEmpty
        ? null
        : app.issues
              .map((x) => '${slotLabel(x.slot)}: ${x.label.toLowerCase()}')
              .join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DgCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        onTap: () => Navigator.of(context).push(
          DgPageRoute<void>(builder: (_) => DoaTrackingScreen(id: app.id)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DgIconBadge(icon: status.icon, tone: status.tone, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Dg.ui(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (app.place.isNotEmpty) app.place,
                      if (last != null) doaDate(last),
                    ].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Dg.typeCaption(color: Dg.text3),
                  ),
                  const SizedBox(height: 8),
                  DgDotStatus.of(status),
                  if (emphasize && issueLine != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      issueLine,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Dg.typeCaption(color: Dg.text2),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Icon(LucideIcons.chevronRight, size: 18, color: Dg.text3),
            ),
          ],
        ),
      ),
    );
  }
}

class DoaTasksPage extends ConsumerWidget {
  const DoaTasksPage({
    super.key,
    this.filter = DoaFilter.all,
    this.onFilter,
    this.onNew,
  });

  final DoaFilter filter;
  final ValueChanged<DoaFilter>? onFilter;
  final VoidCallback? onNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.watch(doaProvider);
    final visits = ctrl.visits;
    final drafts = filter == DoaFilter.all ? ctrl.drafts : const <DoaDraft>[];
    final shown = visits.where((a) => doaMatches(a, filter)).toList();
    final counts = [
      for (final f in DoaFilter.values)
        visits.where((a) => doaMatches(a, f)).length,
    ];
    final action = counts[DoaFilter.action.index];
    final total = drafts.length + shown.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dg.s16, 4, Dg.s16, 120),
      children: [
        DgPageTitle(
          'Görevler',
          subtitle: action > 0
              ? '${visits.length} başvuru · $action düzeltme bekliyor'
              : '${visits.length} başvuru',
        ),
        DgPillTabs(
          labels: const ['Tümü', 'Düzeltme', 'Süreçte', 'Biten'],
          counts: counts,
          index: filter.index,
          onChanged: (i) => onFilter?.call(DoaFilter.values[i]),
        ),
        const SizedBox(height: 14),
        if (total == 0)
          const DgEmptyState(
            icon: LucideIcons.inbox,
            title: 'Burada kayıt yok',
            body: 'Bu süzgece uyan başvuru bulunmuyor.',
          ),
        for (final d in drafts) _DraftCard(draft: d),
        for (final app in shown) DoaAppCard(app: app, emphasize: true),
      ],
    );
  }
}

class _DraftCard extends ConsumerWidget {
  const _DraftCard({required this.draft});

  final DoaDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = draft.checklist.where((r) => r.ok).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DgCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        onTap: () {
          ref.read(doaProvider).openDraft(draft);
          Navigator.of(context)
              .push(DgPageRoute<void>(builder: (_) => const DoaWizardScreen()));
        },
        child: Row(
          children: [
            const DgIconBadge(
              icon: LucideIcons.pencilLine,
              tone: DgTone.warn,
              size: 42,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.signName.trim().isEmpty
                        ? 'Taslak ziyaret'
                        : draft.signName,
                    style: Dg.ui(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: done / 7,
                      minHeight: 5,
                      backgroundColor: Dg.surface2,
                      color: Dg.warn,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Taslak · $done/7 bölüm tamam',
                    style: Dg.typeCaption(color: Dg.text3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(LucideIcons.chevronRight, size: 18, color: Dg.text3),
          ],
        ),
      ),
    );
  }
}

class DoaRecordsPage extends ConsumerStatefulWidget {
  const DoaRecordsPage({super.key});

  @override
  ConsumerState<DoaRecordsPage> createState() => _DoaRecordsPageState();
}

class _DoaRecordsPageState extends ConsumerState<DoaRecordsPage> {
  String _query = '';

  bool _hit(DoaApplication app, String q) {
    final digits = q.replaceAll(RegExp(r'\D'), '');
    final lower = q.toLowerCase();
    return app.number.toLowerCase().contains(lower) ||
        app.title.toLowerCase().contains(lower) ||
        app.form.legalName.toLowerCase().contains(lower) ||
        (digits.length >= 3 &&
            app.form.taxId.replaceAll(RegExp(r'\D'), '').contains(digits));
  }

  @override
  Widget build(BuildContext context) {
    final visits = ref.watch(doaProvider.select((c) => c.visits));
    final q = _query.trim();
    final results = q.isEmpty
        ? visits
        : visits.where((a) => _hit(a, q)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dg.s16, 4, Dg.s16, 120),
      children: [
        const DgPageTitle(
          'Kayıt sorgula',
          subtitle: 'HRK numarası, vergi numarası ya da işletme adı',
        ),
        DgSearchField(
          key: const Key('doa-lookup'),
          hint: 'Örn. HRK-2611-000458 veya Moda',
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 18),
        DoaSectionLabel(
          q.isEmpty ? 'Tüm kayıtlar' : 'Sonuçlar',
          trailing: Text(
            '${results.length}',
            style: Dg.typeCaption(color: Dg.text3),
          ),
        ),
        if (results.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: DgEmptyState(
              icon: LucideIcons.searchX,
              title: 'Kayıt bulunamadı',
              body: 'Numarayı kontrol et ya da işletme adının bir kısmını yaz.',
            ),
          )
        else
          for (final app in results) DoaAppCard(app: app),
      ],
    );
  }
}

class DoaProfilePage extends ConsumerWidget {
  const DoaProfilePage({super.key, required this.name, required this.root});

  final String name;
  final bool root;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final only = ref.watch(sessionProvider.select((s) => s.doaOnly));
    final display = name.trim().isEmpty ? 'Saha temsilcisi' : name.trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dg.s16, 4, Dg.s16, 120),
      children: [
        DgPanel(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              InitialsAvatar(name: display, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      display,
                      style: Dg.ui(size: 18, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'DOA saha temsilcisi',
                      style: Dg.typeCaption(color: Dg.text3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const DoaSectionLabel('Bilmen gerekenler'),
        DgPanel(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(
            children: const [
              _Rule(
                icon: LucideIcons.monitorCheck,
                title: 'DBYS ilk ekranını yetkiliyle açarsın',
                text:
                    'Yetkilinin yanında ön kaydın ilk ekranını açarsın. '
                    'Doğrulama kodu yetkilinin e-postasına gider, onay '
                    'kutularını yetkili kendisi işaretler.',
              ),
              _Rule(
                icon: LucideIcons.messageSquare,
                title: 'SMS’i sistem gönderir',
                text: 'Ulaşılamadı SMS’i aynı arama aksiyonunda bir kez gider.',
              ),
              _Rule(
                icon: LucideIcons.wallet,
                title: 'Hakediş ne zaman başlar?',
                text: 'Evrak merkezde teslim alındığında (5022).',
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const DoaSectionLabel('Destek'),
        DgPanel(
          onTap: () => dialNumber(context, _supportPhone),
          child: Row(
            children: [
              const DgIconBadge(
                icon: LucideIcons.phone,
                tone: DgTone.ok,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destek hattını ara',
                      style: Dg.ui(size: 15, weight: FontWeight.w700),
                    ),
                    Text(
                      '0850 480 25 66',
                      style: Dg.typeCaption(color: Dg.text3),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, size: 18, color: Dg.text3),
            ],
          ),
        ),
        if (!root && !only) ...[
          const SizedBox(height: 22),
          DgButton(
            label: 'Kurye alanına dön',
            icon: LucideIcons.arrowLeftRight,
            tone: DgButtonTone.secondary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({
    required this.icon,
    required this.title,
    required this.text,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: Dg.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DgIconBadge(icon: icon, tone: DgTone.info, size: 34, soft: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Dg.ui(size: 14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: Dg.ui(
                    size: 14,
                    color: Dg.text2,
                    height: 1.35,
                  ).copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
