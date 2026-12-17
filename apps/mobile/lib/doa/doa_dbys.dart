import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../launchers.dart';
import '../theme.dart';
import '../ui/status.dart';
import '../widgets.dart';
import 'doa_models.dart';
import 'doa_ui.dart';

/// DBYS ön kaydı (1.21.0). Kurye, yetkilinin yanında ön kaydın ilk
/// ekranını açar. Adres ve yönergeler sunucudan gelir; uygulama forma
/// yazmaz, yalnız kopyalanacak değerleri hazır tutar.
class DoaDbysCard extends StatelessWidget {
  const DoaDbysCard({
    super.key,
    required this.registration,
    required this.draft,
  });

  final DoaDbysRegistration registration;
  final DoaDraft draft;

  @override
  Widget build(BuildContext context) {
    return DgCard(
      key: const Key('doa-dbys-card'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DgIconBadge(
                icon: LucideIcons.monitorCheck,
                tone: DgTone.accent,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DBYS ön kaydı',
                      style: Dg.ui(size: 16, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Yetkili yanındayken ilk ekranı birlikte doldurun.',
                      style: Dg.typeCaption(color: Dg.text2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DgButton(
            key: const Key('doa-dbys-open'),
            label: 'DBYS ön kaydını aç',
            icon: LucideIcons.externalLink,
            height: 48,
            tone: DgButtonTone.secondary,
            onPressed: () => showDoaDbysSheet(
              context,
              registration: registration,
              draft: draft,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showDoaDbysSheet(
  BuildContext context, {
  required DoaDbysRegistration registration,
  required DoaDraft draft,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Dg.surface1,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => DoaDbysSheet(registration: registration, draft: draft),
  );
}

/// Açmadan önceki sayfa: sunucunun yönergeleri (sırasıyla), iki kopyala
/// düğmesi ve yetkiliye düşen işler.
class DoaDbysSheet extends StatelessWidget {
  const DoaDbysSheet({
    super.key,
    required this.registration,
    required this.draft,
  });

  final DoaDbysRegistration registration;
  final DoaDraft draft;

  /// Kuryenin yazdığı numara. Sunucunun maskeli değeri burada kullanılmaz.
  String get _taxId => draft.taxId.replaceAll(RegExp(r'\D'), '');

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await openInAppBrowser(registration.url);
    if (!ok) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('DBYS sayfası açılamadı. Tekrar dene.')),
        );
      return;
    }
    if (context.mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tckn = draft.taxIdType == DoaTaxIdType.tckn;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DBYS ön kaydı',
              style: Dg.ui(size: 20, weight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Sayfa uygulama içinde açılır. Bitince kapatıp başvuruya dön.',
              style: Dg.typeCaption(color: Dg.text2),
            ),
            if (registration.steps.isNotEmpty) ...[
              const SizedBox(height: 16),
              for (final (i, step) in registration.steps.indexed)
                _Step(key: Key('doa-dbys-step-$i'), index: i + 1, text: step),
            ],
            const SizedBox(height: 12),
            _CopyRow(
              key: const Key('doa-dbys-copy-tax'),
              label: tckn ? 'TC kimlik no' : 'VKN',
              value: _taxId,
            ),
            _CopyRow(
              key: const Key('doa-dbys-copy-email'),
              label: 'Yetkili e-postası',
              value: draft.email.trim(),
            ),
            const SizedBox(height: 8),
            const DoaCallout(
              key: Key('doa-dbys-note'),
              icon: LucideIcons.userCheck,
              tone: DgTone.warn,
              text:
                  'Doğrulama kodu yetkilinin e-postasına gider. Kullanıcı '
                  'Beyanı ve KVKK kutularını yetkili kendisi işaretler.',
            ),
            const SizedBox(height: 16),
            DgButton(
              key: const Key('doa-dbys-launch'),
              label: 'DBYS sayfasını aç',
              icon: LucideIcons.externalLink,
              onPressed: () => _open(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({super.key, required this.index, required this.text});

  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Dg.surface2,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$index',
              style: Dg.ui(size: 12, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Dg.ui(size: 14, height: 1.35))),
        ],
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.selectionClick();
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label kopyalandı.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DgCard(
        onTap: value.isEmpty ? null : () => _copy(context),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Dg.typeCaption(color: Dg.text3)),
                  const SizedBox(height: 2),
                  Text(value, style: Dg.ui(size: 16, weight: FontWeight.w700)),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: value.isEmpty ? null : () => _copy(context),
              icon: const Icon(LucideIcons.copy, size: 18),
              label: const Text('Kopyala'),
            ),
          ],
        ),
      ),
    );
  }
}
