import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// reference/demo.html-ийн `ic` дүрсүүд (24×24, зураасан). Өнгийг currentColor-оор өгнө.
const _paths = {
  'home': '<path d="M4 11l8-7 8 7v8a1 1 0 0 1-1 1h-5v-6h-4v6H5a1 1 0 0 1-1-1z"/>',
  'list': '<path d="M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6"/>',
  'me': '<circle cx="12" cy="8" r="4"/><path d="M4.5 20c1-4 4-6 7.5-6s6.5 2 7.5 6"/>',
  'pin': '<path d="M12 21s7-6.2 7-11.5A7 7 0 0 0 5 9.5C5 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>',
  'back': '<path d="M15 5l-7 7 7 7"/>',
  'go': '<path d="M9 5l7 7-7 7"/>',
  'bag': '<path d="M5 8h14l1 12H4zM9 10V7a3 3 0 0 1 6 0v3"/>',
  'call': '<path d="M6 3h3l2 5-2.5 1.5a11 11 0 0 0 6 6L16 13l5 2v3a3 3 0 0 1-3 3A15 15 0 0 1 3 6a3 3 0 0 1 3-3z"/>',
  'bike': '<path d="M3 6h11v10H3zM14 10h4l3 3v3h-7"/><circle cx="7" cy="17.5" r="2"/><circle cx="17.5" cy="17.5" r="2"/>',
  'cash': '<rect x="3" y="6" width="18" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/>',
  'card': '<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M3 10h18"/>',
  'qr': '<path d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h2v2M20 14v6h-6"/>',
  'clock': '<circle cx="12" cy="12" r="8.5"/><path d="M12 7v5l3.5 2"/>',
  'out': '<path d="M14 4H5v16h9M10 12h10M17 8.5l3.5 3.5-3.5 3.5"/>',
  'map': '<path d="M9 4L3.5 6v14L9 18l6 2 5.5-2V4L15 6zM9 4v14M15 6v14"/>',
  'box': '<path d="M4 7.5L12 4l8 3.5v9L12 20l-8-3.5zM4 7.5l8 3.5 8-3.5M12 11v9"/>',
  'note': '<path d="M5 4h14v12l-4 4H5zM15 20v-4h4M8.5 9h7M8.5 12.5h5"/>',
  'check': '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
};

/// Төлбөрийн хэлбэрийн дүрс
const paymentIcons = {'qpay': 'qr', 'card': 'card', 'cash': 'cash'};

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class AppIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;

  /// Дотор нь будах (сонгосон зүрх)
  final Color? fill;

  const AppIcon(this.name, {super.key, this.size = 24, this.color, this.fill});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? Colors.black;
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="${fill == null ? 'none' : _hex(fill!)}" stroke="${_hex(c)}" '
        'stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">${_paths[name] ?? ''}</svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}
