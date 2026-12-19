import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// Хүргэлтийн нэвтрэлт (demo slog('courier')): ажилтны код + 4 оронтой ПИН
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _code = TextEditingController();
  final _pin = TextEditingController();
  final _codeFocus = FocusNode();
  final _pinFocus = FocusNode();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _codeFocus.addListener(_refocus);
    _pinFocus.addListener(_refocus);
  }

  void _refocus() => setState(() {});

  @override
  void dispose() {
    _code.dispose();
    _pin.dispose();
    _codeFocus.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim().toUpperCase();
    final pin = _pin.text;
    if (code.isEmpty) {
      setState(() => _error = 'Ажилтны кодоо оруулна уу');
      _codeFocus.requestFocus();
      return;
    }
    if (pin.length < 4) {
      setState(() => _error = '4 оронтой ПИН кодоо оруулна уу');
      _pinFocus.requestFocus();
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await CourierScope.read(context).login(code, pin);
    } on ApiException catch (e) {
      if (!mounted) return;
      _pin.clear();
      // Серверийн мессеж (буруу ПИН, хэт олон оролдлого, идэвхгүй эрх) хэвээр
      setState(() => _error = e.message);
      _pinFocus.requestFocus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: Scaffold(
        backgroundColor: C.bg,
        body: AutofillGroup(
          child: ListView(
            // .scr.tp + .fm{padding:10px 22px 24px; gap:18px}
            padding: EdgeInsets.fromLTRB(22, top + 16, 22, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              Semantics(header: true, child: Text('Хүргэлтийн нэвтрэлт', style: heading(31))),
              const SizedBox(height: 8),
              const Text('Бүртгэлийг дэлгүүрийн админ нээнэ.', style: mute),
              const SizedBox(height: 18),
              _label('Ажилтны код'),
              FieldBox(
                focused: _codeFocus.hasFocus,
                child: TextField(
                  key: const Key('code'),
                  controller: _code,
                  focusNode: _codeFocus,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(6)],
                  style: const TextStyle(fontSize: 18),
                  decoration: const InputDecoration(border: InputBorder.none, isCollapsed: true, contentPadding: EdgeInsets.symmetric(vertical: 18)),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _pinFocus.requestFocus(),
                ),
              ),
              const SizedBox(height: 18),
              _label('ПИН код'),
              FieldBox(
                focused: _pinFocus.hasFocus,
                error: _error != null,
                child: TextField(
                  key: const Key('pin'),
                  controller: _pin,
                  focusNode: _pinFocus,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.password],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 18),
                  decoration: const InputDecoration(border: InputBorder.none, isCollapsed: true, contentPadding: EdgeInsets.symmetric(vertical: 18)),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _submit(),
                ),
              ),
              ErrorText(_error),
              const SizedBox(height: 18),
              Btn('Нэвтрэх', busy: _busy, onTap: _submit),
              // Демо мэдээлэл зөвхөн debug build-д (жинхэнэ ажилтанд харагдахгүй)
              if (kDebugMode) ...[
                const SizedBox(height: 18),
                const NoteBox(child: Text('Демо: K-01, ПИН 1234')),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}
