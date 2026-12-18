import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'auth_screens.dart';
import 'menu_screens.dart';
import 'order_screens.dart';
import 'shell.dart';

/// Профайл: нэр, утас, оноо, дуртай бараа, хаяг, салбар, гарах
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    if (!app.loggedIn) {
      return Material(
        color: C.bg,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, top + 6, 0, tabBottomPad(context)),
          children: [
            EmptyState(
              art: 'fchi',
              title: 'Та нэвтрээгүй байна',
              text: 'Нэвтэрвэл хаяг, захиалгын түүх тань хадгалагдана.',
              action: Btn('Нэвтрэх, бүртгүүлэх', onTap: () => startLogin(context)),
            ),
          ],
        ),
      );
    }
    final c = app.customer;
    final s = app.settings;
    return Material(
      color: C.bg,
      child: RefreshIndicator(
        color: C.red,
        onRefresh: app.refreshAccount,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, top + 6, 18, tabBottomPad(context)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
              child: Row(
                children: [
                  Avatar(initialOf(c?.name ?? ''), size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(c?.name ?? '', style: heading(26))),
                        if (c != null) Text('+976 ${formatPhone(c.phone)}', style: muteS.copyWith(fontFeatures: tabular)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment(-.8, -1), end: Alignment(.8, 1), colors: [Color(0xFFFFD978), Color(0xFFFFC23A)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Миний оноо'),
                  Text(
                    points(c?.points ?? 0),
                    key: const Key('points'),
                    style: heading(36).copyWith(height: 1.1, fontFeatures: tabular),
                  ),
                  const Text('Захиалга бүрээс 1% цуглана. 1 оноо = 1₮', style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
            RowsBox(
              children: [
                PkRow(
                  icon: 'heart',
                  title: 'Дуртай бараа',
                  subtitle: app.favorites.isEmpty ? null : '${app.favorites.length} бараа',
                  onTap: () => push<void>(context, const FavoritesScreen()),
                ),
                PkRow(
                  icon: 'pin',
                  title: 'Миний хаяг',
                  subtitle: app.addresses.isEmpty ? 'Хаяг нэмэх' : '${app.addresses.length} хаяг хадгалсан',
                  onTap: () => push<void>(context, const AddressesScreen()),
                ),
                PkRow(
                  icon: 'bell',
                  title: 'Мэдэгдэл',
                  subtitle: app.unread > 0 ? '${app.unread} шинэ' : null,
                  onTap: () => push<void>(context, const NotificationsScreen()),
                  last: true,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 26, 0, 12),
              child: Semantics(header: true, child: Text('Салбар', style: heading(20))),
            ),
            Box(
              child: Row(
                children: [
                  const AppIcon('pin'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('King Tower', style: TextStyle(fontWeight: FontWeight.w700)),
                        Text('${s.hours}, ${s.openNow ? 'нээлттэй' : 'хаалттай'}', style: muteS),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GhostBtn('Гарах', onTap: () => _logout(context)),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showSheet<bool>(
      context,
      title: 'Гарах уу?',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Сагс энэ утсанд хадгалагдсан хэвээр үлдэнэ.', style: mute),
          const SizedBox(height: 14),
          Btn('Гарах', onTap: () => Navigator.of(ctx).pop(true)),
          GhostBtn('Болих', onTap: () => Navigator.of(ctx).pop(false)),
        ],
      ),
    );
    if (ok == true && context.mounted) await AppScope.read(context).logout();
  }
}

/// Мэдэгдэл: захиалгын явц. Нээхэд бүгдийг уншсан болгоно.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _list;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = AppScope.read(context);
    setState(() => _error = null);
    try {
      final data = await app.api.get('/notifications', query: {'limit': '50'});
      if (!mounted) return;
      setState(() => _list = pageItems(data).map(AppNotification.fromJson).toList());
      await app.markNotificationsRead();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final now = DateTime.now();
    return Scaffold(
      backgroundColor: C.bg,
      body: Column(
        children: [
          const PageHeader('Мэдэгдэл'),
          Expanded(
            child: list == null
                ? (_error != null ? ErrorView(error: _error!, onRetry: _load) : const Loading())
                : list.isEmpty
                ? const SingleChildScrollView(
                    child: EmptyState(art: 'fchi', title: 'Мэдэгдэл алга', text: 'Захиалгын явц энд харагдана.'),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(18, 0, 18, 18 + MediaQuery.paddingOf(context).bottom),
                    children: [
                      for (final (i, n) in list.indexed)
                        Stagger(
                          index: i,
                          child: Pressable(
                            onTap: n.orderId == null ? null : () => push<void>(context, TrackScreen(orderId: n.orderId!)),
                            label: '${n.title}, ${n.body}',
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              constraints: const BoxConstraints(minHeight: 56),
                              decoration: const BoxDecoration(
                                border: Border(bottom: BorderSide(color: C.line)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(color: C.rose, borderRadius: BorderRadius.circular(14)),
                                    alignment: Alignment.center,
                                    child: const AppIcon('bell', size: 22, color: C.red),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w700)),
                                        if (n.body.isNotEmpty) Text(n.body, style: muteS),
                                      ],
                                    ),
                                  ),
                                  if (n.createdAt != null)
                                    Text(
                                      n.createdAt!.day == now.day && n.createdAt!.month == now.month
                                          ? hhmm(n.createdAt!)
                                          : '${n.createdAt!.month}/${n.createdAt!.day}',
                                      style: muteS.copyWith(fontFeatures: tabular),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Миний хаяг: жагсаалт, нэмэх, устгах
class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  Future<void> _delete(BuildContext context, Address a) async {
    final app = AppScope.read(context);
    try {
      await app.deleteAddress(a);
      app.showMessage('Хаяг устгагдлаа');
    } on ApiException catch (e) {
      app.showMessage(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = app.addresses;
    return Scaffold(
      backgroundColor: C.bg,
      body: Column(
        children: [
          const PageHeader('Миний хаяг'),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(18, 0, 18, 18 + MediaQuery.paddingOf(context).bottom),
              children: [
                if (list.isEmpty)
                  const EmptyState(art: 'fchi', title: 'Хаяг алга', text: 'Хүргүүлэх хаягаа нэмнэ үү.')
                else
                  RowsBox(
                    children: [
                      for (final (i, a) in list.indexed)
                        Container(
                          constraints: const BoxConstraints(minHeight: 64),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: i == list.length - 1 ? null : const Border(bottom: BorderSide(color: C.line)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(color: C.rose, borderRadius: BorderRadius.circular(14)),
                                alignment: Alignment.center,
                                child: const AppIcon('pin', size: 22, color: C.red),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(a.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text(a.text, style: muteS),
                                  ],
                                ),
                              ),
                              Pressable(
                                onTap: () => _delete(context, a),
                                label: '${a.label} хаяг устгах',
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 44),
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: const Color(0xFFF8EBE6), borderRadius: BorderRadius.circular(12)),
                                  child: const Text(
                                    'Устгах',
                                    style: TextStyle(color: C.deep, fontWeight: FontWeight.w600, fontSize: 14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                GhostBtn('Шинэ хаяг нэмэх', onTap: () => push<void>(context, const AddressFormScreen())),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
