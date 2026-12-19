import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../theme.dart';
import 'art.dart';
import 'icons.dart';
import 'motion.dart';

/// Гарчиг: font-weight 750, letter-spacing −.015em
TextStyle heading(double size, {Color color = C.ink}) =>
    TextStyle(fontSize: size, fontWeight: FontWeight.w700, height: 1.12, letterSpacing: -.015 * size, color: color);

const muteS = TextStyle(fontSize: 14, color: C.mute, height: 1.4);
const mute = TextStyle(color: C.mute);

/// Мөнгөн дүн (tabular-nums)
class Money extends StatelessWidget {
  final int amount;
  final TextStyle? style;
  final String prefix;
  const Money(this.amount, {super.key, this.style, this.prefix = ''});

  @override
  Widget build(BuildContext context) =>
      Text('$prefix${money(amount)}', style: (style ?? const TextStyle()).copyWith(fontFeatures: tabular), maxLines: 1, softWrap: false);
}

enum BtnKind { red, alt, blue }

/// .btn: улаан, 54 өндөр, 17 радиус. [trailing] өгвөл хоёр талд (.btn.two).
class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? icon;
  final BtnKind kind;
  final bool busy;
  final bool expand;

  const Btn(this.label, {super.key, this.onTap, this.trailing, this.icon, this.kind = BtnKind.red, this.busy = false, this.expand = true});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BtnKind.red => (C.red, Colors.white),
      BtnKind.alt => (C.pink, C.deep),
      BtnKind.blue => (C.blue, Colors.white),
    };
    final text = Text(
      label,
      style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 16),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final content = busy
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: fg))
        : trailing == null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[AppIcon(icon!, color: fg, size: 22), const SizedBox(width: 10)],
              Flexible(child: text),
            ],
          )
        : Row(
            children: [
              if (icon != null) ...[AppIcon(icon!, color: fg, size: 22), const SizedBox(width: 10)],
              Expanded(child: text),
              DefaultTextStyle.merge(
                style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 16),
                child: trailing!,
              ),
            ],
          );
    return Pressable(
      onTap: busy ? null : onTap,
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: expand ? Alignment.center : null,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(17)),
        // Өргөнөө агуулгаараа (expand: false): Align(widthFactor: 1)
        child: expand ? content : Align(widthFactor: 1, child: content),
      ),
    );
  }
}

/// .ghost: улаан текстэн товч
class GhostBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const GhostBtn(this.label, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    child: Container(
      constraints: const BoxConstraints(minHeight: 50),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(color: C.red, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// .ic: 44×44, 14 радиус
class IconBtn extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback? onTap;
  final Color bg;
  final Color color;
  final Color? fill;
  final Widget? badge;

  const IconBtn(this.icon, {super.key, required this.label, this.onTap, this.bg = Colors.transparent, this.color = C.ink, this.fill, this.badge});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AppIcon(icon, color: color, fill: fill),
          if (badge != null) Positioned(top: -5, right: -5, child: badge!),
        ],
      ),
    ),
  );
}

/// Улаан тэмдэг (тоо)
class Badge2 extends StatelessWidget {
  final int count;
  final Color bg;
  final Color fg;
  const Badge2(this.count, {super.key, this.bg = C.red, this.fg = Colors.white});

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 19),
    height: 19,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
    child: Text(
      '$count',
      style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700, height: 1),
    ),
  );
}

/// Цагаан буцах товч (зураг дээр), зөөлөн сүүдэртэй (demo .fixb)
class BackCircle extends StatelessWidget {
  final Color color;
  const BackCircle({super.key, this.color = C.ink});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [BoxShadow(color: Color(0x2926110F), blurRadius: 14, offset: Offset(0, 4))],
    ),
    child: IconBtn('back', label: 'Буцах', bg: const Color(0xF0FFFFFF), color: color, onTap: () => Navigator.of(context).maybePop()),
  );
}

/// Гүйлгэдэг хуудсанд буцах товч зүүн дээд буланд тогтмол үлдэнэ (demo fixBack).
/// Хуудасны Stack-ийн сүүлийн хүүхэд: агуулгын дээр, bottom sheet (тусдаа route)-ийн доор.
class FixedBack extends StatelessWidget {
  final Color color;
  const FixedBack({super.key, this.color = C.ink});

  @override
  Widget build(BuildContext context) => Positioned(
    left: 16,
    top: MediaQuery.paddingOf(context).top + 2,
    child: BackCircle(color: color),
  );
}

/// .hd: буцах товч + гарчиг
class PageHeader extends StatelessWidget {
  final String title;
  final bool back;
  const PageHeader(this.title, {super.key, this.back = true});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(10, MediaQuery.paddingOf(context).top + 4, 10, 4),
    child: SizedBox(
      height: 52,
      child: Row(
        children: [
          if (back) IconBtn('back', label: 'Буцах', onTap: () => Navigator.of(context).maybePop()) else const SizedBox(width: 8),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: heading(19), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    ),
  );
}

/// .box: цагаан, хүрээтэй, 20 радиус
class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color border;
  const Box({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.color = Colors.white,
    this.border = C.line,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

/// .note: ягаан дэвсгэртэй тайлбар
class NoteBox extends StatelessWidget {
  final Widget child;
  const NoteBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: C.note, borderRadius: BorderRadius.circular(15)),
    child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14, height: 1.45), child: child),
  );
}

/// .foot: доод цагаан хэсэг (үндсэн товч)
class Foot extends StatelessWidget {
  final Widget child;
  const Foot({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(18, 12, 18, 12 + MediaQuery.paddingOf(context).bottom),
    decoration: const BoxDecoration(
      color: C.card,
      border: Border(top: BorderSide(color: C.line)),
    ),
    child: child,
  );
}

/// .qty: − тоо +
class QtyStepper extends StatelessWidget {
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final String minusLabel;
  final String plusLabel;
  final bool small;

  const QtyStepper({
    super.key,
    required this.value,
    this.onMinus,
    this.onPlus,
    this.minusLabel = 'Хасах',
    this.plusLabel = 'Нэмэх',
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget b(String t, VoidCallback? f, String l) => Pressable(
      onTap: f,
      label: l,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Text(t, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: C.line, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          b('−', onMinus, minusLabel),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 26),
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: small ? 14 : 16, fontFeatures: tabular),
            ),
          ),
          b('+', onPlus, plusLabel),
        ],
      ),
    );
  }
}

/// .opt: сонголтын chip (сонгосон: бараан; [blue] бол Цагаан сарын цэнхэр)
class OptChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool blue;
  const OptChip(this.label, {super.key, required this.selected, this.onTap, this.blue = false});

  @override
  Widget build(BuildContext context) {
    final on = blue ? C.blue : C.ink;
    return Pressable(
      onTap: onTap,
      selected: selected,
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? on : Colors.white,
          border: Border.all(color: selected ? on : C.line, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        // Wrap дотор өргөнөө текстээрээ
        child: Align(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: selected ? Colors.white : C.ink),
          ),
        ),
      ),
    );
  }
}

/// .pk: дүрс, гарчиг, тайлбар, сум (сагсны хаяг, цаг, төлбөр; профайлын мөр)
class PkRow extends StatelessWidget {
  final String icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  /// Сонгоогүй, заавал сонгох (шар дүрс)
  final bool need;
  final bool last;

  const PkRow({super.key, required this.icon, required this.title, this.subtitle, this.onTap, this.need = false, this.last = false});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: subtitle == null ? title : '$title, $subtitle',
    child: Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: need ? C.hot : C.rose, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: AppIcon(icon, size: 22, color: need ? C.ink : C.red),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3)),
                if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, style: muteS),
              ],
            ),
          ),
          const AppIcon('go', size: 20, color: C.mute),
        ],
      ),
    ),
  );
}

/// Олон мөрийг цагаан хайрцагт (мөр бүрийн доор зураас, сүүлийнхэд үгүй)
class RowsBox extends StatelessWidget {
  final List<Widget> children;
  const RowsBox({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    child: Column(children: children),
  );
}

/// .rad: radio мөр
class RadioRow extends StatelessWidget {
  final Widget child;
  final bool selected;
  final VoidCallback? onTap;
  final bool last;
  final String label;

  const RadioRow({super.key, required this.child, required this.selected, required this.label, this.onTap, this.last = false});

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: Pressable(
      onTap: onTap,
      label: label,
      selected: selected,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: C.line)),
        ),
        child: Row(
          children: [
            Expanded(child: ExcludeSemantics(child: child)),
            const SizedBox(width: 12),
            RadioDot(selected: selected),
          ],
        ),
      ),
    ),
  );
}

class RadioDot extends StatelessWidget {
  final bool selected;
  final Color color;
  const RadioDot({super.key, required this.selected, this.color = C.red});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: selected ? color : C.radio, width: selected ? 7 : 2),
    ),
  );
}

/// Bottom sheet: доороос гулсаж гарна, доошоо гулсаж хаагдана (30 радиус)
Future<T?> showSheet<T>(BuildContext context, {required String title, required Widget Function(BuildContext) builder}) {
  final still = reduceMotion(context);
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: C.bg,
    barrierColor: const Color(0x8C26110F),
    barrierLabel: 'Хаах',
    showDragHandle: false,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    // Өндөр sheet дэлгэцийн 86%-аас хэтрэхгүй, дотроо гүйлгэнэ (demo .sheet{max-height:86%})
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .86),
    sheetAnimationStyle: still
        ? AnimationStyle.noAnimation
        : const AnimationStyle(duration: Duration(milliseconds: 320), reverseDuration: Duration(milliseconds: 240), curve: ease),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 22, 18, 12 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text(title, style: heading(22))),
              const SizedBox(height: 12),
              builder(ctx),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Ачаалж байна
class Loading extends StatelessWidget {
  const Loading({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(40),
      child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3)),
    ),
  );
}

/// Сервер унтарсан, интернэтгүй үед: монгол мессеж + "Дахин оролдох"
class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final message = error is ApiException ? (error as ApiException).message : offlineMessage;
    final offline = error is ApiException && (error as ApiException).offline;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: C.rose, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(offline ? '!' : '?', style: heading(30, color: C.red)),
            ),
            const SizedBox(height: 14),
            Text(offline ? 'Холболт тасарлаа' : 'Алдаа гарлаа', style: heading(20), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: mute, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            Btn('Дахин оролдох', onTap: onRetry, expand: false),
          ],
        ),
      ),
    );
  }
}

/// .empty: зураг, гарчиг, тайлбар, товч
class EmptyState extends StatelessWidget {
  final String art;
  final String title;
  final String? text;
  final Widget? action;
  const EmptyState({super.key, required this.art, required this.title, this.text, this.action});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 50),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Art(art, width: 180),
        const SizedBox(height: 12),
        Text(title, style: heading(22), textAlign: TextAlign.center),
        if (text != null) ...[const SizedBox(height: 12), Text(text!, style: mute, textAlign: TextAlign.center)],
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

/// .info: шошго + утга мөрүүд
class InfoRows extends StatelessWidget {
  final List<(String, String)> rows;
  const InfoRows(this.rows, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: C.line)),
    ),
    child: Column(
      children: [
        for (final r in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: C.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(r.$1, style: const TextStyle(color: C.mute, fontSize: 15, height: 1.4)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(r.$2, style: const TextStyle(fontSize: 15, height: 1.4))),
              ],
            ),
          ),
      ],
    ),
  );
}

/// .offp: шар хөнгөлөлтийн шошго "−3%"
class OffPill extends StatelessWidget {
  final String text;
  final double size;
  const OffPill(this.text, {super.key, this.size = 13});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: C.hot, borderRadius: BorderRadius.circular(9)),
    child: Text(
      text,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: C.ink, fontFeatures: tabular),
    ),
  );
}

/// .pill: төлвийн шошго
class StatusPill extends StatelessWidget {
  final String text;
  final bool ok;
  const StatusPill(this.text, {super.key, this.ok = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: ok ? C.okbg : C.pink, borderRadius: BorderRadius.circular(10)),
    child: Text(
      text,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ok ? C.ok : C.deep),
    ),
  );
}

/// Талбар (.in): цагаан, 18 радиус, 60 өндөр, анхаарал хандуулахад улаан хүрээ
class FieldBox extends StatelessWidget {
  final Widget child;
  final bool error;
  final bool focused;
  const FieldBox({super.key, required this.child, this.error = false, this.focused = false});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    constraints: const BoxConstraints(minHeight: 60),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: error || focused ? C.red : C.field, width: 2),
      borderRadius: BorderRadius.circular(18),
    ),
    alignment: Alignment.centerLeft,
    child: child,
  );
}

/// Алдааны мөр (.er)
class ErrorText extends StatelessWidget {
  final String? text;
  const ErrorText(this.text, {super.key});

  @override
  Widget build(BuildContext context) => text == null || text!.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Semantics(
            liveRegion: true,
            child: Text(
              text!,
              style: const TextStyle(color: C.red, fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        );
}

/// Хүний нэрийн эхний үсэг (аватар)
String initialOf(String name) {
  final t = name.trim();
  return t.isEmpty ? '?' : t.characters.first.toUpperCase();
}

/// "Э. Бат-Эрдэнэ" → "ЭБ"
String initials(String name) {
  final parts = name.split(RegExp(r'[\s.]+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final picked = parts.length == 1 ? parts : parts.sublist(parts.length - 2);
  return picked.map((p) => p.characters.first).join().toUpperCase();
}

/// .av: дугуй аватар
class Avatar extends StatelessWidget {
  final String text;
  final double size;
  const Avatar(this.text, {super.key, this.size = 46});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(color: C.pink, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: Text(
      text,
      style: TextStyle(color: C.deep, fontWeight: FontWeight.w700, fontSize: size * .38),
    ),
  );
}
