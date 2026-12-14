import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../motion.dart';
import '../theme.dart';
import '../ui/status.dart';
import 'doa_models.dart';

/// DOA ekranlarının ortak dili. Kurye tarafının bileşenlerini (DgPanel,
/// DgIconBadge, DgStatusPill) kullanır; burada yalnız DOA'ya özgü eşlemeler
/// ve form parçaları durur.

/// Başvuru durumu → ekranda görünen durum (etiket, ton, ikon). Fiziksel form
/// kodları (5021…) etiketin önünden atılır; kod ayrıca [doaStatusCode] ile
/// küçük yazılır.
DgStatus doaStatusView(
  DoaStatus status, {
  bool targeted = false,
  String? text,
}) {
  final label = text ?? doaStatusShort(status);
  final view = switch (status) {
    DoaStatus.needsDocument => (
      tone: DgTone.bad,
      icon: LucideIcons.fileWarning,
    ),
    DoaStatus.draft => (tone: DgTone.neutral, icon: LucideIcons.pencilLine),
    DoaStatus.visitReceived ||
    DoaStatus.digitalReview => (tone: DgTone.warn, icon: LucideIcons.hourglass),
    DoaStatus.digitalApproved ||
    DoaStatus.approved => (tone: DgTone.ok, icon: LucideIcons.badgeCheck),
    DoaStatus.agentCall ||
    DoaStatus.dbysInProgress ||
    DoaStatus.inReview => (tone: DgTone.info, icon: LucideIcons.fileSearch),
    DoaStatus.physical5021 => (tone: DgTone.accent, icon: LucideIcons.package),
    DoaStatus.physical5022 ||
    DoaStatus.physical5023 ||
    DoaStatus.physical5024 => (tone: DgTone.info, icon: LucideIcons.building2),
    DoaStatus.physical5025 => (
      tone: DgTone.ok,
      icon: LucideIcons.circleCheckBig,
    ),
    DoaStatus.rejected => (tone: DgTone.bad, icon: LucideIcons.circleX),
    DoaStatus.withdrawn => (
      tone: DgTone.neutral,
      icon: LucideIcons.circleSlash,
    ),
  };
  return (
    label: targeted ? 'Hedefli · $label' : label,
    tone: targeted && status == DoaStatus.needsDocument
        ? DgTone.warn
        : view.tone,
    icon: targeted ? LucideIcons.crosshair : view.icon,
  );
}

/// "5021 · Merkeze transfer bekliyor" → "Merkeze transfer bekliyor".
String doaStatusShort(DoaStatus status) {
  final label = statusLabel(status);
  final i = label.indexOf(' · ');
  return i > 0 && RegExp(r'^\d{4}$').hasMatch(label.substring(0, i))
      ? label.substring(i + 3)
      : label;
}

/// Fiziksel form kodu varsa ("5021"), yoksa null.
String? doaStatusCode(DoaStatus status) {
  final label = statusLabel(status);
  final m = RegExp(r'^(\d{4}) · ').firstMatch(label);
  return m?.group(1);
}

/// Sahadaki kişinin bir şey yapması gerekiyor mu?
bool doaNeedsAction(DoaApplication app) =>
    app.status == DoaStatus.needsDocument || app.issues.isNotEmpty;

/// Liste süzgeci.
enum DoaFilter { all, action, ongoing, done }

bool doaMatches(DoaApplication app, DoaFilter filter) => switch (filter) {
  DoaFilter.all => true,
  DoaFilter.action => doaNeedsAction(app),
  DoaFilter.ongoing => !doaNeedsAction(app) && statusIsOpen(app.status),
  DoaFilter.done => !statusIsOpen(app.status),
};

String doaDate(DateTime at) {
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
  final hh = at.hour.toString().padLeft(2, '0');
  final mm = at.minute.toString().padLeft(2, '0');
  return '${at.day} ${months[at.month - 1]} · $hh:$mm';
}

/// Son hareket zamanı (liste kartında "23 Kas · 10:24").
DateTime? doaLastMark(DoaApplication app) =>
    app.marks.isEmpty ? null : app.marks.last.at;

/// Bölüm başlığı: küçük büyük harf etiket + isteğe bağlı sağ öğe.
class DoaSectionLabel extends StatelessWidget {
  const DoaSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: Dg.ui(
                size: 14,
                weight: FontWeight.w700,
                color: Dg.text3,
              ).copyWith(fontSize: 11.5, letterSpacing: 0.8),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Bilgi kutusu: ikon + metin, tonlu zemin. Uyarı, bilgi ve başarı için.
class DoaCallout extends StatelessWidget {
  const DoaCallout({
    super.key,
    required this.icon,
    required this.text,
    this.title,
    this.tone = DgTone.info,
    this.textKey,
  });

  final IconData icon;
  final String? title;
  final String text;
  final DgTone tone;

  /// Testlerin metni bulabilmesi için metne verilen anahtar.
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    final c = dgToneColor(tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: Dg.dark ? 0.10 : 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: c),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      title!,
                      style: Dg.ui(size: 14, weight: FontWeight.w700),
                    ),
                  ),
                Text(
                  text,
                  key: textKey,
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

/// Sihirbaz adımının girişi: ikon rozeti + başlık + neden gerektiği.
class DoaStepIntro extends StatelessWidget {
  const DoaStepIntro({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  /// Eski API; sade görünümde ikon gösterilmez.
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Dg.ui(size: 24, weight: FontWeight.w800, height: 1.15),
          ),
          const SizedBox(height: 6),
          Text(text, style: Dg.ui(size: 15, color: Dg.text2, height: 1.4)),
        ],
      ),
    );
  }
}

/// Form alanı: dolgulu, çerçevesiz, odakta marka çizgisi. Etiket alanın
/// içinde yüzer (testler `labelText` ile bulur). Sayaç yalnız sınıra
/// yaklaşınca çıkar; [helper] alanın altında kısa ipucu verir, [ok] doğrulama
/// tamamsa yeşil tik gösterir.
class DoaField extends StatefulWidget {
  const DoaField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.maxLength,
    this.keyboard,
    this.icon,
    this.helper,
    this.ok = false,
    this.error,
    this.formatters,
    this.capitalization = TextCapitalization.none,
    this.autofill,
    this.action = TextInputAction.next,
    this.optional = false,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int? maxLength;
  final TextInputType? keyboard;
  final IconData? icon;
  final String? helper;
  final bool ok;
  final String? error;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;
  final Iterable<String>? autofill;
  final TextInputAction action;
  final bool optional;

  @override
  State<DoaField> createState() => _DoaFieldState();
}

class _DoaFieldState extends State<DoaField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant DoaField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text && widget.value != oldWidget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final limit = widget.maxLength;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _controller,
        maxLength: limit,
        keyboardType: widget.keyboard,
        inputFormatters: widget.formatters,
        textCapitalization: widget.capitalization,
        textInputAction: widget.action,
        autofillHints: widget.autofill,
        style: Dg.ui(size: 16, weight: FontWeight.w600),
        cursorColor: Dg.highlight,
        buildCounter:
            (
              context, {
              required currentLength,
              required isFocused,
              maxLength,
            }) => maxLength != null && currentLength > maxLength * 0.8
            ? Text(
                '$currentLength/$maxLength',
                style: Dg.typeCaption(
                  color: currentLength >= maxLength ? Dg.bad : Dg.text3,
                ),
              )
            : null,
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: Dg.ui(size: 15, color: Dg.text3),
          floatingLabelStyle: Dg.ui(
            size: 14,
            weight: FontWeight.w600,
            color: Dg.highlight,
          ),
          helperText: widget.error == null ? widget.helper : null,
          helperStyle: Dg.typeCaption(color: Dg.text3),
          errorText: widget.error,
          filled: true,
          fillColor: Dg.surface1,
          prefixIcon: widget.icon == null
              ? null
              : Icon(widget.icon, size: 18, color: Dg.text3),
          suffixIcon: widget.ok
              ? Icon(LucideIcons.circleCheck, size: 18, color: Dg.ok)
              : widget.optional
              ? Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Align(
                    widthFactor: 1,
                    child: Text(
                      'Opsiyonel',
                      style: Dg.typeCaption(color: Dg.text3),
                    ),
                  ),
                )
              : null,
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          border: UnderlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide.none,
          ),
          enabledBorder: UnderlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide.none,
          ),
          focusedBorder: UnderlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: Dg.highlight, width: 2),
          ),
          errorBorder: UnderlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: Dg.bad, width: 1.5),
          ),
          focusedErrorBorder: UnderlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: Dg.bad, width: 2),
          ),
        ),
        onChanged: widget.onChanged,
      ),
    );
  }
}

/// Seçilebilir hap: seçiliyken marka renginde dolu ve tikli.
class DoaPill extends StatelessWidget {
  const DoaPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = Dg.highlight;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: DgMotion.quick,
          curve: DgMotion.enter,
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? c.withValues(alpha: 0.16) : Dg.surface1,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? c.withValues(alpha: 0.85) : Dg.cardEdge,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(LucideIcons.check, size: 15, color: c),
                const SizedBox(width: 6),
              ] else if (icon != null) ...[
                Icon(icon, size: 15, color: Dg.text3),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Dg.ui(
                  size: 14,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Dg.text1 : Dg.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Büyük seçim kartı (firma tipi, merkez/şube): ikon, başlık, açıklama.
class DoaChoiceCard extends StatelessWidget {
  const DoaChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = Dg.highlight;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: DgMotion.quick,
          curve: DgMotion.enter,
          padding: EdgeInsets.all(compact ? 14 : 16),
          decoration: BoxDecoration(
            color: selected ? c.withValues(alpha: 0.10) : Dg.surface1,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? c.withValues(alpha: 0.9) : Dg.cardEdge,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              DgIconBadge(
                icon: icon,
                tone: selected ? DgTone.info : DgTone.neutral,
                size: compact ? 38 : 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Dg.ui(size: 16, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Dg.ui(
                        size: 14,
                        color: Dg.text2,
                        height: 1.3,
                      ).copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: DgMotion.quick,
                child: selected
                    ? Container(
                        key: const ValueKey('on'),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: Dg.brandFlow,
                        ),
                        child: const Icon(
                          LucideIcons.check,
                          size: 14,
                          color: Colors.white,
                        ),
                      )
                    : Container(
                        key: const ValueKey('off'),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Dg.text3, width: 1.5),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// İlerleme çubuğu: tek parça, adım ilerledikçe yumuşakça dolar. Son adımda
/// tam dolar. (Önceki parçalı çubukta geçerli adım yarım görünüp geri
/// gidiyormuş gibi algılanıyordu.)
class DoaProgress extends StatelessWidget {
  const DoaProgress({super.key, required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    final value = ((current + 1) / total).clamp(0.0, 1.0);
    return Semantics(
      label: 'Adım ${current + 1} / $total',
      child: Container(
        // Tam genişlik: üst sütun ortaladığında çubuk küçülüp ortada
        // kalıyordu.
        width: double.infinity,
        height: 6,
        decoration: BoxDecoration(
          color: Dg.surface2,
          borderRadius: BorderRadius.circular(3),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value),
          duration: DgMotion.emphasized,
          curve: DgMotion.emphasizedCurve,
          builder: (context, t, _) => FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: t,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: Dg.brandFlow,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yuvarlak ikon düğmesi (üst bar geri/kapat).
class DoaRoundButton extends StatelessWidget {
  const DoaRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Pressable(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Dg.surface1,
              shape: BoxShape.circle,
              border: Border.all(color: Dg.cardEdge),
            ),
            child: Icon(icon, size: 20, color: Dg.text1),
          ),
        ),
      ),
    );
  }
}

/// Telefon yazılırken: yalnız rakam, en fazla 11 hane. Yapıştırılan
/// `+90 5xx` başındaki 90'ı atar. Gönderimdeki düzeltme `doaPhone`'da kalır.
class DoaPhoneFormatter extends TextInputFormatter {
  const DoaPhoneFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('90') && d.length >= 12) d = d.substring(2);
    if (d.length > 11) d = d.substring(0, 11);
    if (d == newValue.text) return newValue;
    return TextEditingValue(
      text: d,
      selection: TextSelection.collapsed(offset: d.length),
    );
  }
}

/// Doğru numara: `05` ile başlayan 11 hane. Yeşil tik ve önizleme yalnız bunda.
bool doaPhoneValid(String raw) {
  final d = raw.replaceAll(RegExp(r'\D'), '');
  return d.length == 11 && d.startsWith('05');
}

/// Arama anahtarı: `İ` ve `I` düz `i` olur, sonra küçük harf. Dart'ın
/// `toLowerCase`'i `İ`yi `i̇` (noktalı) yapar; `ista` İstanbul'u bulmaz.
String doaSearchKey(String s) =>
    s.trim().replaceAll('İ', 'i').replaceAll('I', 'i').toLowerCase();

/// Seçici süzgeci. İl, ilçe ve mahalle aynı kutuyu kullanır.
List<T> doaPickerFilter<T>(
  List<T> options,
  String Function(T) label,
  String query,
) {
  final q = doaSearchKey(query);
  if (q.isEmpty) return options;
  return options.where((o) => doaSearchKey(label(o)).contains(q)).toList();
}

/// Aranabilir seçim listesi (alt sayfa). İşletme türü, il, ilçe, mahalle.
Future<T?> showDoaPicker<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T) label,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Dg.surface1,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) =>
        _DoaPickerSheet<T>(title: title, options: options, label: label),
  );
}

class _DoaPickerSheet<T> extends StatefulWidget {
  const _DoaPickerSheet({
    required this.title,
    required this.options,
    required this.label,
  });

  final String title;
  final List<T> options;
  final String Function(T) label;

  @override
  State<_DoaPickerSheet<T>> createState() => _DoaPickerSheetState<T>();
}

class _DoaPickerSheetState<T> extends State<_DoaPickerSheet<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final rows = doaPickerFilter(widget.options, widget.label, _q);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: Dg.ui(size: 18, weight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (widget.options.length > 8) ...[
                TextField(
                  autofocus: false,
                  onChanged: (v) => setState(() => _q = v),
                  style: Dg.ui(size: 16),
                  decoration: InputDecoration(
                    hintText: 'Ara',
                    prefixIcon: Icon(
                      LucideIcons.search,
                      size: 18,
                      color: Dg.text3,
                    ),
                    filled: true,
                    fillColor: Dg.surface2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Expanded(
                child: ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) => InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context, rows[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 14,
                      ),
                      child: Text(
                        widget.label(rows[i]),
                        style: Dg.ui(size: 16, weight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
