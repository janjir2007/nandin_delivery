import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Амьтны зураг дээрх хэсэг: хэсгийн нэр (= барааны cut) ба viewBox (372×206) дахь талбай
class _Part {
  final String cut;
  final Rect area;
  const _Part(this.cut, this.area);
}

class _Diagram {
  final Color color;
  final List<_Part> parts;
  const _Diagram(this.color, this.parts);
}

/// reference/demo.html-ийн AN (pt: x, y, өргөн, өндөр). Тахианы мөч нь муруй, энд хүрээ тэгш өнцөгт.
const _diagrams = {
  'cow': _Diagram(Color(0xFFFFE9E3), [
    _Part('Хаа', Rect.fromLTWH(70, 40, 78, 76)),
    _Part('Өвчүү', Rect.fromLTWH(70, 118, 94, 44)),
    _Part('Хавирга', Rect.fromLTWH(150, 40, 68, 76)),
    _Part('Машин мах', Rect.fromLTWH(166, 118, 104, 44)),
    _Part('Стейк', Rect.fromLTWH(220, 40, 56, 76)),
    _Part('Гуя', Rect.fromLTWH(278, 40, 66, 122)),
  ]),
  'sheep': _Diagram(Color(0xFFFFF8F0), [
    _Part('Хаа', Rect.fromLTWH(60, 30, 90, 78)),
    _Part('Хавирга', Rect.fromLTWH(152, 30, 68, 78)),
    _Part('Нуруу', Rect.fromLTWH(222, 30, 56, 78)),
    _Part('Өвчүү', Rect.fromLTWH(60, 110, 218, 70)),
    _Part('Гуя', Rect.fromLTWH(280, 30, 70, 150)),
  ]),
  'chicken': _Diagram(Color(0xFFFFF3E2), [
    _Part('Цээж', Rect.fromLTWH(90, 50, 70, 120)),
    _Part('Гуяны цул', Rect.fromLTWH(162, 50, 150, 37)),
    _Part('Гуя', Rect.fromLTWH(162, 89, 150, 80)),
    _Part('Мөч', Rect.fromLTRB(170, 90, 252, 138)),
  ]),
  'pig': _Diagram(Color(0xFFFFD9D4), [
    _Part('Хүзүү', Rect.fromLTWH(70, 30, 74, 140)),
    _Part('Цорой', Rect.fromLTWH(146, 30, 128, 56)),
    _Part('Хавирга', Rect.fromLTWH(146, 88, 128, 90)),
    _Part('Гуя', Rect.fromLTWH(276, 30, 70, 150)),
  ]),
};

/// Диаграм дээрх хэсгүүдийн дараалал (анхны сонголт)
List<String> diagramCuts(String animal) => _diagrams[animal]?.parts.map((p) => p.cut).toList() ?? const [];

const _viewW = 372.0, _viewH = 206.0;

final _svgCache = <String, Future<String>>{};

/// Амьтны зураг, хэсэг бүр дарж сонгогдоно. Сонгосон хэсэг шар (hot).
class AnimalDiagram extends StatelessWidget {
  final String animal;
  final String name;
  final String? selectedCut;

  /// Энэ амьтанд байгаа (зарагдаж буй) хэсгүүд
  final Set<String> available;
  final ValueChanged<String> onCut;

  const AnimalDiagram({super.key, required this.animal, required this.name, required this.selectedCut, required this.available, required this.onCut});

  static double heightFor(double width) => width * _viewH / _viewW;

  @override
  Widget build(BuildContext context) {
    final d = _diagrams[animal];
    if (d == null) return const SizedBox.shrink();
    final bundle = DefaultAssetBundle.of(context);
    final source = _svgCache.putIfAbsent(animal, () => bundle.loadString('assets/animals/$animal.svg'));
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final k = w / _viewW;
        return SizedBox(
          width: w,
          height: _viewH * k,
          child: Semantics(
            label: '$name, махны хэсгүүд',
            container: true,
            child: Stack(
              children: [
                Positioned.fill(
                  child: FutureBuilder<String>(
                    future: source,
                    builder: (context, snap) {
                      final raw = snap.data;
                      if (raw == null) return const SizedBox.shrink();
                      final svg = raw.replaceAllMapped(RegExp(r'PART(\d+)'), (m) {
                        final i = int.parse(m[1]!);
                        final on = i < d.parts.length && d.parts[i].cut == selectedCut;
                        return on ? '#ffcf5c' : '#${(d.color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
                      });
                      return ExcludeSemantics(child: SvgPicture.string(svg, fit: BoxFit.contain));
                    },
                  ),
                ),
                for (final p in d.parts)
                  if (available.contains(p.cut))
                    Positioned(
                      left: p.area.left * k,
                      top: p.area.top * k,
                      width: p.area.width * k,
                      height: p.area.height * k,
                      child: Semantics(
                        button: true,
                        selected: p.cut == selectedCut,
                        label: p.cut,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onCut(p.cut);
                          },
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// .kinds: Үхэр / Хонь / Тахиа / Гахай
class KindTabs extends StatelessWidget {
  final List<String> names;
  final int selected;
  final ValueChanged<int> onSelect;
  const KindTabs({super.key, required this.names, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.maroon, borderRadius: BorderRadius.circular(17)),
      child: Row(
        children: [
          for (var i = 0; i < names.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                label: names[i],
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: still ? Duration.zero : const Duration(milliseconds: 180),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(13)),
                    child: ExcludeSemantics(
                      child: Text(
                        names[i],
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: i == selected ? C.deep : C.chipText),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
