import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/art.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';

/// Нэвтрэх урсгалын хуудсууд энэ нэртэй: дуусахад бүгдийг хаагаад эхэлсэн газар руу буцна
const authRoute = '/auth';

void startLogin(BuildContext context) => push<void>(context, const PhoneScreen(), name: authRoute);

void _finishLogin(BuildContext context) {
  final app = AppScope.read(context);
  Navigator.of(context, rootNavigator: true).popUntil((r) => r.settings.name != authRoute);
  final name = app.customer?.name ?? '';
  app.showMessage(name.isEmpty ? 'Тавтай морил' : 'Тавтай морил, $name');
}

/// .hi: эхлэл — хөвөх хоолны зургууд, "Нэвтрэх, бүртгүүлэх", "Эхлээд цэс үзэх"
class HelloScreen extends StatelessWidget {
  const HelloScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayLight,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment(-.17, -1), end: Alignment(.17, 1), colors: [C.heroTop, Color(0xFF7C0C1E)]),
          ),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final h = box.maxHeight + 26;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _Floating(right: -.20 * h, top: .13 * h, width: .76 * h, turn: 12 / 360, art: 'steak', delay: 0),
                        _Floating(left: -.10 * h, bottom: .09 * h - 26, width: .46 * h, art: 'fchi', delay: 2),
                        _Floating(right: -.07 * h, bottom: .07 * h - 26, width: .50 * h, art: 'pzp', delay: 4),
                        Positioned(
                          top: top + 12,
                          left: 24,
                          child: const Text(
                            'NandinMeat',
                            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.48),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(22, 28, 22, 14 + bottom),
                decoration: const BoxDecoration(
                  color: C.bg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Мах, хоолоо гэртээ захиал', style: heading(33).copyWith(height: 1.06)),
                    const SizedBox(height: 10),
                    const Text('King Tower дэлгүүрээс хүргэнэ', style: mute),
                    const SizedBox(height: 20),
                    Btn('Нэвтрэх, бүртгүүлэх', onTap: () => startLogin(context)),
                    const SizedBox(height: 10),
                    GhostBtn('Эхлээд цэс үзэх', onTap: () => AppScope.read(context).browseAsGuest()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Хөвөх зураг (6 сек, дээш доош 12px)
class _Floating extends StatefulWidget {
  final double? left, right, top, bottom;
  final double width;
  final double turn;
  final String art;
  final int delay;
  const _Floating({this.left, this.right, this.top, this.bottom, required this.width, this.turn = 0, required this.art, required this.delay});

  @override
  State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends State<_Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.value = (widget.delay / 6) % 1;
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: widget.left,
    right: widget.right,
    top: widget.top,
    bottom: widget.bottom,
    width: widget.width,
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.translate(offset: Offset(0, -12 * Curves.easeInOut.transform(_c.value)), child: child),
      child: RotationTransition(turns: AlwaysStoppedAnimation(widget.turn), child: Art(widget.art)),
    ),
  );
}

/// Маягтын нийтлэг хэлбэр (.fm): гарчиг, талбарууд, товч
class _Form extends StatelessWidget {
  final bool back;
  final String? title;
  final List<Widget> children;
  const _Form({this.back = true, this.title, required this.children});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: overlayDark,
    child: Scaffold(
      backgroundColor: C.bg,
      body: Column(
        children: [
          if (back) PageHeader(title ?? '') else SizedBox(height: MediaQuery.paddingOf(context).top + 6),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(22, 10, 22, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 18), children[i]],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _intro(String title, String text) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Semantics(header: true, child: Text(title, style: heading(31))),
    const SizedBox(height: 8),
    Text(text, style: mute),
  ],
);

Widget _label(String t) => Padding(
  padding: const EdgeInsets.only(bottom: 7),
  child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
);

/// 1) Утасны дугаар
class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _digits {
    var v = _ctrl.text.replaceAll(RegExp(r'\D'), '');
    if (v.length > 8 && v.startsWith('976')) v = v.substring(3);
    return v;
  }

  Future<void> _submit() async {
    final phone = _digits;
    if (phone.length != 8) {
      setState(() => _error = '8 оронтой дугаараа бүрэн оруулна уу');
      _focus.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mock = await AppScope.read(context).sendCode(phone);
      if (!mounted) return;
      await push<void>(
        context,
        CodeScreen(phone: phone, mock: mock),
        name: authRoute,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Form(
    children: [
      _intro('Утасны дугаараа оруулна уу', 'Баталгаажуулах код илгээнэ.'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Утасны дугаар'),
          FieldBox(
            error: _error != null,
            focused: _focus.hasFocus,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  decoration: const BoxDecoration(
                    border: Border(right: BorderSide(color: C.line, width: 1.5)),
                  ),
                  child: const Text(
                    '+976',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: C.mute),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('phone'),
                    controller: _ctrl,
                    focusNode: _focus,
                    autofocus: true,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumberNational],
                    inputFormatters: [_PhoneFormatter()],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: .48, fontFeatures: tabular),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: '0000-0000',
                      hintStyle: TextStyle(color: C.field),
                      semanticCounterText: '',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ErrorText(_error),
        ],
      ),
      Btn('Код авах', onTap: _submit, busy: _busy),
    ],
  );
}

/// 0000-0000 хэлбэр (+976 угтвартай хуулбарыг таслана)
class _PhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var v = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (v.length > 8 && v.startsWith('976')) v = v.substring(3);
    if (v.length > 8) v = v.substring(0, 8);
    final t = formatPhone(v);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

/// 2) SMS код (4 нүд). 4 орон бөглөгдөхөд шууд шалгана.
class CodeScreen extends StatefulWidget {
  final String phone;
  final bool mock;
  const CodeScreen({super.key, required this.phone, this.mock = false});

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;
  int _wait = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _tick();
  }

  void _tick() {
    _timer?.cancel();
    _wait = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _wait = _wait > 0 ? _wait - 1 : 0);
      if (_wait == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    try {
      await AppScope.read(context).sendCode(widget.phone);
      if (!mounted) return;
      _ctrl.clear();
      setState(() => _error = null);
      _tick();
      AppScope.read(context).showMessage('Код дахин илгээлээ');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _submit() async {
    final code = _ctrl.text;
    if (code.length < 4) {
      setState(() => _error = '4 оронтой кодоо бүрэн оруулна уу');
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = AppScope.read(context);
    try {
      final isNew = await app.verify(widget.phone, code);
      if (!mounted) return;
      if (isNew || app.needsName) {
        await Navigator.of(context).pushReplacement(
          SlideRoute<void>(
            builder: (_) => const NameScreen(),
            settings: const RouteSettings(name: authRoute),
          ),
        );
      } else {
        _finishLogin(context);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      _ctrl.clear();
      setState(() => _error = e.status == 401 ? '${e.message.replaceAll(RegExp(r'\.$'), '')}. Дахин оролдоно уу' : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _ctrl.text;
    final at = code.length.clamp(0, 3);
    return _Form(
      children: [
        _intro('Кодоо оруулна уу', '+976 ${formatPhone(widget.phone)} дугаарт илгээсэн'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: 74,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _error != null || (i == at && _focus.hasFocus) ? C.red : C.field, width: 2),
                            boxShadow: i == at && _focus.hasFocus ? const [BoxShadow(color: C.pink, spreadRadius: 3)] : null,
                          ),
                          child: Text(i < code.length ? code[i] : '', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ],
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      key: const Key('otp'),
                      controller: _ctrl,
                      focusNode: _focus,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                      showCursor: false,
                      enableInteractiveSelection: false,
                      decoration: const InputDecoration(border: InputBorder.none, semanticCounterText: ''),
                      onChanged: (v) {
                        setState(() => _error = null);
                        if (v.length == 4) _submit();
                      },
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                ),
              ],
            ),
            ErrorText(_error),
          ],
        ),
        SizedBox(
          height: 50,
          child: Center(
            child: _busy
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6))
                : _wait > 0
                ? Text('Дахин илгээх: $_wait сек', style: mute.copyWith(fontFeatures: tabular))
                : GhostBtn('Код дахин илгээх', onTap: _resend),
          ),
        ),
        if (widget.mock)
          const NoteBox(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'Демо код: '),
                  TextSpan(
                    text: '1234',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 3) Нэр. [root] бол апп эхлэхэд (нэргүй бүртгэл) — буцах товчгүй.
class NameScreen extends StatefulWidget {
  final bool root;
  const NameScreen({super.key, this.root = false});

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final v = _ctrl.text.trim();
    if (v.isEmpty) {
      setState(() => _error = 'Нэрээ оруулна уу');
      _focus.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = AppScope.read(context);
    try {
      await app.saveName(v);
      if (!mounted) return;
      await push<void>(context, const AddressFormScreen(first: true), name: authRoute);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.root,
    child: _Form(
      back: false,
      children: [
        _intro('Танилцъя', 'Дараа нь хүргүүлэх хаягаа оруулна.'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Нэр'),
            FieldBox(
              error: _error != null,
              focused: _focus.hasFocus,
              child: TextField(
                key: const Key('name'),
                controller: _ctrl,
                focusNode: _focus,
                autofocus: true,
                maxLength: 30,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.givenName],
                onSubmitted: (_) => _submit(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
              ),
            ),
            ErrorText(_error),
          ],
        ),
        Btn('Үргэлжлүүлэх', onTap: _submit, busy: _busy),
      ],
    ),
  );
}

/// 4) Хаяг. [first] бол бүртгэлийн сүүлийн алхам ("Эхлэх").
class AddressFormScreen extends StatefulWidget {
  final bool first;
  const AddressFormScreen({super.key, this.first = false});

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _addr = TextEditingController();
  final _entrance = TextEditingController();
  final _floor = TextEditingController();
  final _focus = FocusNode();
  int _kind = 0;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _addr.dispose();
    _entrance.dispose();
    _floor.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final v = _addr.text.trim();
    if (v.length <= 5) {
      setState(() => _error = 'Хаягаа дэлгэрэнгүй оруулна уу');
      _focus.requestFocus();
      return;
    }
    final en = _entrance.text.trim();
    final fl = _floor.text.trim();
    final text = '$v${en.isNotEmpty ? ', орцны код $en' : ''}${fl.isNotEmpty ? ', $fl давхар' : ''}';
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = AppScope.read(context);
    try {
      await app.addAddress(label: addressKinds[_kind], text: text);
      if (!mounted) return;
      if (widget.first) {
        _finishLogin(context);
      } else {
        Navigator.of(context).pop();
        app.showMessage('Хаяг хадгаллаа');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _small(String label, TextEditingController c, {TextInputType? type, int max = 10}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(label),
      FieldBox(
        child: TextField(
          controller: c,
          keyboardType: type,
          maxLength: max,
          style: const TextStyle(fontSize: 18),
          decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    // Бүртгэлийн сүүлийн алхмаас буцахгүй (нэр хадгалагдсан)
    canPop: !widget.first,
    child: _Form(
      back: !widget.first,
      title: widget.first ? '' : 'Шинэ хаяг',
      children: [
        if (widget.first) _intro('Хаана хүргэх вэ?', 'Захиалах үедээ өөр хаяг сонгож болно.'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Хаяг'),
            FieldBox(
              error: _error != null,
              focused: _focus.hasFocus,
              child: TextField(
                key: const Key('address'),
                controller: _addr,
                focusNode: _focus,
                maxLength: 90,
                autofillHints: const [AutofillHints.fullStreetAddress],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                  hintText: 'Дүүрэг, хороо, байр, тоот',
                  hintStyle: TextStyle(color: C.field),
                ),
              ),
            ),
            ErrorText(_error),
          ],
        ),
        Row(
          children: [
            Expanded(child: _small('Орцны код', _entrance)),
            const SizedBox(width: 12),
            Expanded(child: _small('Давхар', _floor, type: TextInputType.number, max: 3)),
          ],
        ),
        Semantics(
          label: 'Хаягийн төрөл',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < addressKinds.length; i++) OptChip(addressKinds[i], selected: _kind == i, onTap: () => setState(() => _kind = i)),
            ],
          ),
        ),
        Btn(widget.first ? 'Эхлэх' : 'Хадгалах', onTap: _submit, busy: _busy),
      ],
    ),
  );
}
