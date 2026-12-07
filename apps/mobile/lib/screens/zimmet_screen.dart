import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/models.dart';
import '../l10n.dart';
import '../scan.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'custody_dispute_sheet.dart';

class ZimmetScreen extends ConsumerStatefulWidget {
  const ZimmetScreen({super.key, required this.mode});

  final String mode;

  @override
  ConsumerState<ZimmetScreen> createState() => _ZimmetScreenState();
}

/// Şube zimmeti tamamlandığında gösterilen onay ekranı — kuryenin bunu
/// kapatıp kendi görev akışına açıkça "geri dönmesini" sağlar (toplantı
/// maddesi 14: "Şube girişinden sonra Kurye Geri Dönüş özelliği").
Future<void> _showBranchHandoverDone(BuildContext context, int count) {
  final l = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Dg.surface,
    isDismissible: false,
    enableDrag: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: Dg.loBg, shape: BoxShape.circle),
              child: DgIcon(
                LucideIcons.checkCheck,
                color: Dg.ok,
                size: 30,
                weight: 600,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l.branchHandoverDoneTitle,
              style: Dg.ui(size: 17, weight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              l.branchHandoverDoneBody(count),
              style: Dg.ui(size: 14, color: Dg.ink2),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            DgButton(
              label: l.returnToCourierWork,
              icon: LucideIcons.arrowLeft,
              tone: DgButtonTone.brand,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ZimmetScreenState extends ConsumerState<ZimmetScreen> {
  Future<void> _finish(
    BuildContext context,
    SessionController s,
    L10n l,
  ) async {
    final handedOver = s.zimmetScans.length;
    final mode = s.zimmetMode;
    final ok = await s.completeZimmet();
    if (!context.mounted) return;
    if (!ok) {
      final detail = s.lastPanelErrorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            detail == null || detail.isEmpty
                ? l.handoverFailed
                : '${l.handoverFailed}\n$detail',
          ),
        ),
      );
      return;
    }
    if (mode == 'sube') {
      await _showBranchHandoverDone(context, handedOver);
      if (!context.mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionProvider).setZimmetMode(widget.mode);
    });
  }

  Future<void> _onCode(String code) async {
    final s = ref.read(sessionProvider);
    final before = s.zimmetScans.length;
    s.addZimmetScan(code);
    if (s.zimmetScans.length == before) return;
    await playScanFeedback(beep: s.beepEnabled);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(sessionProvider);
    final title = s.zimmetMode == 'kurye' ? l.courierCustody : l.branchCustody;
    final known = {for (final row in s.zimmetScans) row.code};

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: SegmentedTabs(
                labels: [l.courier, l.branch],
                index: s.zimmetMode == 'kurye' ? 0 : 1,
                onChanged: (i) => s.setZimmetMode(i == 0 ? 'kurye' : 'sube'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: BarcodeScanPane(onDetect: _onCode, known: known),
            ),
            if (s.zimmetMode == 'kurye')
              _PendingCustody(session: s, scanned: known),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    l.readCount(s.zimmetScans.length),
                    style: Dg.ui(size: 14, color: Dg.ink2),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: s.toggleBeep,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: s.beepEnabled ? Dg.purple : Dg.elev,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            s.beepEnabled
                                ? LucideIcons.volume2
                                : LucideIcons.volumeX,
                            size: 15,
                            color: s.beepEnabled ? Dg.onAction : Dg.ink,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l.beep,
                            style: Dg.ui(
                              size: 12,
                              weight: FontWeight.w700,
                              color: s.beepEnabled ? Dg.onAction : Dg.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: s.zimmetScans.isEmpty
                  ? Center(
                      child: Text(
                        l.noScansYet,
                        style: Dg.ui(size: 15, color: Dg.ink3),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      itemCount: s.zimmetScans.length,
                      separatorBuilder: (context, i) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final row = s.zimmetScans[i];
                        return DgCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Mono(
                                  row.code,
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: Dg.ink,
                                ),
                              ),
                              Mono(row.time, size: 12),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => s.removeZimmetScan(row.code),
                                child: Icon(
                                  LucideIcons.x,
                                  size: 16,
                                  color: Dg.ink3,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                children: [
                  DgButton(
                    label: l.acceptCustody,
                    icon: LucideIcons.check,
                    busy: s.custodyHandoverPending,
                    onPressed: s.zimmetScans.isEmpty || s.custodyHandoverPending
                        ? null
                        : () => _finish(context, s, l),
                  ),
                  const SizedBox(height: 8),
                  DgButton(
                    key: const Key('zimmet-dispute'),
                    label: l.disputeTitle,
                    icon: LucideIcons.circleAlert,
                    tone: DgButtonTone.secondary,
                    onPressed: () => showCustodyDisputeSheet(context),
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

/// Kurye sekmesi: iş ortağının zimmetleyip kuryenin okutarak kabul etmesini
/// bekleyen kalemler (`courier-custody/pending` → `items`). Okutulan kalem
/// işaretlenir; kabul "Zimmeti kabul et" ile sunucuya gider.
class _PendingCustody extends StatelessWidget {
  const _PendingCustody({required this.session, required this.scanned});

  final SessionController session;
  final Set<String> scanned;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = session;
    final items = s.pendingCustody;
    final done = items.where((c) => scanned.contains(c.barcode)).length;
    return Padding(
      key: const Key('zimmet-pending'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.awaitingCustodyTitle(items.length),
                  style: Dg.ui(size: 15, weight: FontWeight.w700),
                ),
              ),
              if (items.isNotEmpty)
                Text(
                  l.pendingCustodyScanned(done, items.length),
                  style: Dg.ui(size: 13, color: Dg.ink2),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l.pendingCustodyHint, style: Dg.ui(size: 13, color: Dg.ink3)),
          const SizedBox(height: 10),
          if (s.custodyLoadFailed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DgRetryBanner(
                key: const Key('zimmet-pending-retry'),
                message: l.custodyLoadFailed,
                onRetry: s.loadCustody,
                retryLabel: l.retryNow,
              ),
            ),
          if (items.isEmpty && s.custodyLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (items.isEmpty && !s.custodyLoadFailed)
            Text(l.pendingCustodyEmpty, style: Dg.ui(size: 14, color: Dg.ink3))
          else
            for (final c in items) ...[
              _PendingRow(item: c, scanned: scanned.contains(c.barcode)),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _PendingRow extends StatelessWidget {
  const _PendingRow({required this.item, required this.scanned});

  final CustodyItemDto item;
  final bool scanned;

  @override
  Widget build(BuildContext context) {
    final source = [
      if ((item.sourceName ?? '').isNotEmpty) item.sourceName!,
      if ((item.transferNumber ?? '').isNotEmpty) item.transferNumber!,
    ].join(' · ');
    return DgCard(
      key: Key('zimmet-pending-${item.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          DgIcon(
            scanned ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 18,
            color: scanned ? Dg.ok : Dg.ink3,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Mono(
                  item.barcode ?? item.id,
                  size: 14,
                  weight: FontWeight.w700,
                  color: Dg.ink,
                ),
                if (item.description.isNotEmpty)
                  Text(
                    item.description,
                    style: Dg.ui(size: 13, color: Dg.ink2),
                  ),
                if (source.isNotEmpty)
                  Text(source, style: Dg.ui(size: 12, color: Dg.ink3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
