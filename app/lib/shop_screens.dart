import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'shop_orders.dart';

// দোকানদার অ্যাকাউন্টের স্ক্রিন: ধরন বাছা, আবেদন, অপেক্ষা, দোকানের হোম আর পণ্য।

TextStyle get _title => TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
TextStyle get _strong => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);
TextStyle get _error => TextStyle(fontSize: 15, color: kRed);

InputDecoration _box(String label, {String? hint, String? error, Color? fill}) => InputDecoration(
  labelText: label,
  hintText: hint,
  errorText: error,
  errorMaxLines: 2,
  counterText: '',
  filled: true,
  fillColor: fill ?? kCard,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
);

/// true = ক্যামেরা, false = গ্যালারি, null = কোনোটাই না
Future<bool?> askCamera(BuildContext context) => showModalBottomSheet<bool>(
  context: context,
  backgroundColor: kCard,
  builder: (ctx) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (icon, label, value) in [
          (Icons.photo_camera_rounded, S.fromCamera, true),
          (Icons.photo_library_rounded, S.fromGallery, false),
        ])
          ListTile(
            minTileHeight: 60,
            leading: Icon(icon, color: kAccent),
            title: Text(label, style: TextStyle(fontSize: 16, color: kInk)),
            onTap: () => Navigator.pop(ctx, value),
          ),
      ],
    ),
  ),
);

/// একটা বাছাই: আইকন, নাম, ছোট ব্যাখ্যা
class _Choice extends StatelessWidget {
  const _Choice(this.icon, this.title, this.sub, {required this.on, required this.onTap});
  final IconData icon;
  final String title;
  final String? sub;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Semantics(
      selected: on,
      child: Material(
        color: kCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: on ? kAccent : kLine, width: on ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, size: 28, color: kAccent),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: _strong),
                      if (sub != null) Text(sub!, style: _muted),
                    ],
                  ),
                ),
                if (on) Icon(Icons.check_rounded, color: kAccent),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// নতুন অ্যাকাউন্ট খোলার পর: যাত্রী, না দোকানদার
class AccountTypeScreen extends StatefulWidget {
  const AccountTypeScreen(this.app, {super.key});
  final AppState app;

  @override
  State<AccountTypeScreen> createState() => _AccountTypeScreenState();
}

class _AccountTypeScreenState extends State<AccountTypeScreen> {
  bool shop = false;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.whoAreYou, style: _title),
          const SizedBox(height: 6),
          _Choice(
            Icons.person_rounded,
            S.customerType,
            S.customerTypeSub,
            on: !shop,
            onTap: () => setState(() => shop = false),
          ),
          _Choice(
            Icons.storefront_rounded,
            S.shopType,
            S.shopTypeSub,
            on: shop,
            onTap: () => setState(() => shop = true),
          ),
          const SizedBox(height: 14),
          Text(S.typeLater, style: _muted),
          const SizedBox(height: 24),
          PrimaryButton(S.next, onTap: () => widget.app.setShopMode(shop)),
        ],
      ),
    ),
  );
}

/// "আমার অ্যাকাউন্ট": নাম, যাত্রী বা দোকান বাছা, লগআউট
void showMyAccount(BuildContext context, AppState app) => showAccountSheet(
  context,
  profile: app.profile,
  onLogout: app.logout,
  more: (sheet) {
    void use(bool shop) {
      Navigator.pop(sheet);
      if (shop != app.shopMode) app.setShopMode(shop);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(S.useAs, style: _muted),
        _Choice(Icons.person_rounded, S.asCustomer, null, on: !app.shopMode, onTap: () => use(false)),
        _Choice(Icons.storefront_rounded, S.asShop, null, on: app.shopMode, onTap: () => use(true)),
        const SizedBox(height: 14),
        LookPicker(
          mode: app.look.mode,
          onChoose: (m) {
            Navigator.pop(sheet);
            app.setLook(m);
          },
        ),
      ],
    );
  },
);

/// দোকানদারের পাতা: অবস্থা অনুযায়ী আবেদন, অপেক্ষা বা দোকান
class ShopScreen extends StatelessWidget {
  const ShopScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final s = app.shop;
    if (app.shopFailed) {
      return _Message(Icons.cloud_off_rounded, S.shopLoadFailed, S.actionFailed, app, S.tryAgain, app.watchShop);
    }
    if (!app.shopKnown) {
      // নেট না থাকলেও ওপরের বাটন থেকে যাত্রী হিসেবে ফেরা যায়
      return Column(
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 0), child: _Header('', app)),
          Expanded(
            child: Center(child: CircularProgressIndicator(color: kAccent)),
          ),
        ],
      );
    }
    if (s == null && normalizePhone(app.profile?.phone ?? '') == null) {
      return _Message(
        Icons.info_outline_rounded,
        S.asShop,
        S.shopBdOnly,
        app,
        S.useAsCustomer,
        () => app.setShopMode(false),
      );
    }
    if (s == null || s.status == ShopStatus.returned) return ShopApplyScreen(app);
    if (s.status == ShopStatus.pending) {
      return _Message(
        Icons.hourglass_top_rounded,
        S.shopWaitingTitle,
        '${s.name}\n${S.shopWaitingBody}',
        app,
        S.useAsCustomer,
        () => app.setShopMode(false),
      );
    }
    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 0), child: _Header(s.name, app)),
        Expanded(
          child: switch (app.shopTab) {
            0 => _ShopHome(app, s),
            1 => _Items(app),
            _ => ShopSales(app),
          },
        ),
      ],
    );
  }
}

/// নাম, ভাষা আর অ্যাকাউন্টের বাটন
class _Header extends StatelessWidget {
  const _Header(this.text, this.app);
  final String text;
  final AppState app;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: _title),
      ),
      for (final (tip, icon, tap) in [
        (S.changeLanguage, Icons.translate, () => app.go(Screen.language)),
        (S.account, Icons.person_rounded, () => showMyAccount(context, app)),
      ])
        IconButton(
          tooltip: tip,
          color: kAccent,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: tap,
          icon: Icon(icon),
        ),
    ],
  );
}

class _Message extends StatelessWidget {
  const _Message(this.icon, this.title, this.text, this.app, this.button, this.onTap);
  final IconData icon;
  final String title, text, button;
  final AppState app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 0), child: _Header('', app)),
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: kGreenLight,
                  child: Icon(icon, size: 44, color: kAccent),
                ),
                const SizedBox(height: 18),
                Text(title, textAlign: TextAlign.center, style: _title),
                const SizedBox(height: 8),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.5, color: kMuted),
                ),
              ],
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: PrimaryButton(button, onTap: onTap),
      ),
    ],
  );
}

/// দোকানের আবেদন। লেখাগুলো ফোনে খসড়া হিসেবে থাকে, ম্যাপ বা ক্যামেরায় গেলে হারায় না।
class ShopApplyScreen extends StatefulWidget {
  const ShopApplyScreen(this.app, {super.key});
  final AppState app;

  @override
  State<ShopApplyScreen> createState() => _ShopApplyScreenState();
}

class _ShopApplyScreenState extends State<ShopApplyScreen> {
  AppState get app => widget.app;
  late final _name = TextEditingController(text: app.draftName);
  final _sent = <String>{};
  bool sending = false;
  bool placing = false;
  String? error;

  @override
  void initState() {
    super.initState();
    app.picker.restore(shopDocKinds('pharmacy')).then((found) {
      if (!mounted || found.isEmpty) return;
      setState(() {
        for (final e in found.entries) {
          app.shopPhotos.putIfAbsent(e.key, () => e.value);
        }
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool _has(String doc) => app.shopPhotos.containsKey(doc) || (app.shop?.docs.contains(doc) ?? false);

  Future<void> _time(String field, int now) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: now ~/ 60, minute: now % 60),
    );
    if (t != null && mounted) setState(() => app.saveShopDraft(field, '${t.hour * 60 + t.minute}'));
  }

  Future<void> _place() async {
    if (placing) return;
    setState(() => placing = true);
    await app.pickShopPlace();
    if (mounted) setState(() => placing = false);
  }

  Future<void> _photo(String doc) async {
    final camera = await askCamera(context);
    if (camera == null) return;
    String? problem;
    try {
      final bytes = await app.picker.pick(doc, camera: camera);
      if (bytes != null && bytes.length > maxPhotoBytes) {
        problem = S.photoTooBig;
      } else if (bytes != null) {
        app.shopPhotos[doc] = bytes;
        _sent.remove(doc);
      }
    } catch (_) {
      problem = S.photoFailed;
    }
    if (mounted) setState(() => error = problem);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final kind = app.draftKind, name = _name.text.trim(), place = app.draftPlace;
    final need = shopDocKinds(kind);
    final problem = name.length < 2
        ? S.shopNameMissing
        : place == null
        ? S.shopPlaceMissing
        : app.draftOpens == app.draftCloses
        ? S.shopHoursSame
        : !need.every(_has)
        ? S.shopDocsMissing
        : null;
    setState(() {
      error = problem;
      sending = problem == null;
    });
    if (problem != null) return;
    try {
      // একটা একটা করে: ধীর নেটে মাঝপথে থামলেও আগেরগুলো থেকে যায়
      for (final doc in need) {
        final photo = app.shopPhotos[doc];
        if (photo == null || _sent.contains(doc)) continue;
        await app.shops.sendDoc(app.profile!.uid, doc, photo);
        _sent.add(doc);
        if (mounted) setState(() {});
      }
      await app.applyShop(
        Shop(name: name, kind: kind, place: place!, opens: app.draftOpens, closes: app.draftCloses, docs: need.toSet()),
      );
    } catch (_) {
      error = S.submitFailed;
    }
    if (mounted) setState(() => sending = false);
  }

  Widget _row(IconData icon, String label, String value, VoidCallback onTap, {Widget? end}) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: sending ? null : onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Icon(icon, color: kAccent, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 13, color: kMuted)),
                Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: _strong),
              ],
            ),
          ),
          end ?? Icon(Icons.chevron_right_rounded, color: kMuted),
        ],
      ),
    ),
  );

  Widget _doc(String doc) {
    final done = _has(doc), photo = app.shopPhotos[doc];
    return _row(
      Icons.photo_camera_rounded,
      shopDocName(doc),
      done ? S.docGiven : S.docTake,
      () => _photo(doc),
      end: photo != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(photo, width: 56, height: 44, fit: BoxFit.cover, cacheWidth: 170),
            )
          : done
          ? Icon(Icons.check_circle_rounded, color: kAccent)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = app.shop;
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(S.shopApplyTitle, app),
            const SizedBox(height: 12),
            if (s?.status == ShopStatus.returned) ...[
              CardBox(
                color: kRedBack,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.returnedTitle, style: _strong.copyWith(color: kRed)),
                    if (s!.reason.isNotEmpty) Text(s.reason, style: TextStyle(fontSize: 16, color: kInk)),
                    Text(S.returnedHint, style: _muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.shopKindLabel, style: _muted),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final k in shopKinds)
                        ChoiceChip(
                          label: Text(shopKindName(k)),
                          selected: k == app.draftKind,
                          showCheckmark: false,
                          backgroundColor: kGround,
                          selectedColor: kGreenLight,
                          side: BorderSide(color: k == app.draftKind ? kAccent : kLine),
                          onSelected: sending ? null : (_) => setState(() => app.saveShopDraft('kind', k)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('shopName'),
                    controller: _name,
                    enabled: !sending,
                    maxLength: 60,
                    onChanged: (t) => app.saveShopDraft('name', t),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
                    decoration: _box(S.shopNameLabel, fill: kGround),
                  ),
                  const SizedBox(height: 6),
                  _row(
                    Icons.location_on_rounded,
                    S.shopPlaceLabel,
                    app.draftPlace?.title ?? S.choosePlace,
                    _place,
                    end: placing
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 3, color: kAccent),
                          )
                        : null,
                  ),
                  Row(
                    children: [
                      for (final (label, field, value) in [
                        (S.opensAt, 'opens', app.draftOpens),
                        (S.closesAt, 'closes', app.draftCloses),
                      ])
                        Expanded(
                          child: _row(
                            Icons.schedule_rounded,
                            label,
                            S.clock(value),
                            () => _time(field, value),
                            end: const SizedBox.shrink(),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final d in shopDocKinds(app.draftKind)) _doc(d),
                  const SizedBox(height: 6),
                  Text(S.shopDocsPrivate, style: _muted),
                  const SizedBox(height: 6),
                  Text(S.shopSeenBy, style: _muted),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (error != null) ...[Text(error!, style: _error), const SizedBox(height: 12)],
            if (sending)
              SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator(color: kAccent)),
              )
            else
              PrimaryButton(S.submitApplication, onTap: _submit),
          ],
        ),
      ),
    );
  }
}

/// নিচের ট্যাব: অর্ডার, পণ্য আর হিসাব
class ShopTabs extends StatelessWidget {
  const ShopTabs(this.app, {super.key});
  final AppState app;
  bool get _pharmacy => app.shop?.kind == 'pharmacy';

  @override
  Widget build(BuildContext context) => NavigationBar(
    height: 68,
    backgroundColor: kCard,
    indicatorColor: kGreenLight,
    // ফার্মেসির পণ্যের তালিকা নেই, দাম বসে প্রতি অর্ডারে
    selectedIndex: _pharmacy && app.shopTab == 2 ? 1 : app.shopTab,
    onDestinationSelected: (i) => app.openShopTab(_pharmacy && i == 1 ? 2 : i),
    destinations: [
      NavigationDestination(
        icon: Badge(
          isLabelVisible: app.newOrders > 0,
          label: Text(digits(app.newOrders)),
          child: const Icon(Icons.receipt_long_rounded),
        ),
        label: S.tabOrders,
      ),
      if (!_pharmacy) NavigationDestination(icon: const Icon(Icons.inventory_rounded), label: S.tabItems),
      NavigationDestination(icon: const Icon(Icons.bar_chart_rounded), label: S.tabSales),
    ],
  );
}

class _ShopHome extends StatelessWidget {
  const _ShopHome(this.app, this.s);
  final AppState app;
  final Shop s;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      CardBox(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.open ? S.shopOpenNow : S.shopClosedNow,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: s.open ? kAccent : kRed),
                  ),
                  Text('${S.clock(s.opens)} – ${S.clock(s.closes)}', style: _muted),
                ],
              ),
            ),
            Switch(
              value: s.open,
              activeTrackColor: kGreen,
              onChanged: (v) async {
                final note = await app.shopWork(() => app.shops.setOpen(app.profile!.uid, v));
                if (note != null && context.mounted) showDemoNote(context, note);
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      // নতুন অর্ডার সবার ওপরে
      for (final fresh in [true, false])
        for (final r in app.shopOrders ?? const <BookedRide>[])
          if (r.order != null && (r.status == RideStatus.placed) == fresh) ...[
            ShopOrderCard(app, r, key: ValueKey(r.id)),
            const SizedBox(height: 12),
          ],
      if (app.shopOrders?.isEmpty ?? true) ...[
        const SizedBox(height: 28),
        Icon(Icons.receipt_long_rounded, size: 48, color: kLine),
        const SizedBox(height: 10),
        Text(S.noShopOrders, textAlign: TextAlign.center, style: _strong),
        const SizedBox(height: 4),
      ],
      Text(s.kind == 'pharmacy' && app.medicineRules?.on != true ? S.shopOrdersSoon : S.keepOpen, textAlign: TextAlign.center, style: _muted),
    ],
  );
}

class _Items extends StatelessWidget {
  const _Items(this.app);
  final AppState app;

  void _edit(BuildContext context, ShopItem? i) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kCard,
    builder: (_) => _ItemForm(app, i),
  );

  @override
  Widget build(BuildContext context) {
    final items = app.shopItems;
    return Column(
      children: [
        Expanded(
          child: items == null
              ? Center(child: CircularProgressIndicator(color: kAccent))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      S.myItems,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    const SizedBox(height: 10),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(S.noItems, textAlign: TextAlign.center, style: _muted),
                      ),
                    for (final i in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: kCard,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _edit(context, i),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(i.name, style: _strong),
                                        Text(taka(i.price), style: TextStyle(fontSize: 15, color: kInk)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    children: [
                                      Switch(
                                        value: i.on,
                                        activeTrackColor: kGreen,
                                        onChanged: (v) async {
                                          final note = await app.shopWork(
                                            () => app.shops.saveItem(
                                              app.profile!.uid,
                                              ShopItem(id: i.id, name: i.name, price: i.price, on: v),
                                            ),
                                          );
                                          if (note != null && context.mounted) showDemoNote(context, note);
                                        },
                                      ),
                                      Text(
                                        i.on ? S.itemOn : S.itemOff,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: i.on ? kAccent : kRed,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: PrimaryButton(S.addItem, onTap: () => _edit(context, null)),
        ),
      ],
    );
  }
}

/// পণ্য যোগ, বদল বা মোছা
class _ItemForm extends StatefulWidget {
  const _ItemForm(this.app, this.old);
  final AppState app;
  final ShopItem? old;

  @override
  State<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<_ItemForm> {
  late final _name = TextEditingController(text: widget.old?.name);
  late final _price = TextEditingController(text: widget.old == null ? '' : digits('${widget.old!.price}'));
  bool checked = false, busy = false;
  String? note;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  String? get _nameProblem => _name.text.trim().length < 2 ? S.itemNameMissing : null;
  int? get _taka {
    final n = int.tryParse(toAsciiDigits(_price.text.trim()));
    return n == null || n < 1 || n > maxItemPrice ? null : n;
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => busy = true);
    final problem = await widget.app.shopWork(job);
    if (!mounted) return;
    if (problem == null) return Navigator.pop(context);
    setState(() {
      busy = false;
      note = problem;
    });
  }

  void _save() {
    final price = _taka;
    if (_nameProblem != null || price == null) return setState(() => checked = true);
    final old = widget.old;
    _run(
      () => widget.app.shops.saveItem(
        widget.app.profile!.uid,
        ShopItem(id: old?.id ?? '', name: _name.text.trim(), price: price, on: old?.on ?? true),
      ),
    );
  }

  Future<void> _delete() async {
    final old = widget.old!;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(S.deleteItemAsk(old.name), style: TextStyle(fontSize: 17, color: kInk)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(S.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(S.yesDelete),
          ),
        ],
      ),
    );
    if (sure == true && mounted) _run(() => widget.app.shops.deleteItem(widget.app.profile!.uid, old.id));
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    // কিবোর্ড উঠলে ফর্মও ওপরে ওঠে
    padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.old == null ? S.addItem : S.editItem, style: _title),
        const SizedBox(height: 14),
        TextField(
          key: const Key('itemName'),
          controller: _name,
          maxLength: 60,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          decoration: _box(S.itemName, hint: S.itemNameHint, error: checked ? _nameProblem : null, fill: kGround),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('itemPrice'),
          controller: _price,
          maxLength: 6,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: _box(S.itemPrice, error: checked && _taka == null ? S.itemPriceWrong : null, fill: kGround),
        ),
        const SizedBox(height: 16),
        if (note != null) ...[Text(note!, style: _error), const SizedBox(height: 10)],
        if (busy)
          SizedBox(
            height: 56,
            child: Center(child: CircularProgressIndicator(color: kAccent)),
          )
        else ...[
          PrimaryButton(S.save, onTap: _save),
          if (widget.old != null)
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 48)),
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(S.deleteItem),
              ),
            ),
        ],
      ],
    ),
  );
}
