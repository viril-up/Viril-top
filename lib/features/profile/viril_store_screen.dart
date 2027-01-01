import 'package:flutter/material.dart';
import '../../core/localization/viril_localizations.dart';
import '../../core/data/viril_store.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/viril_coin.dart';

class VirilStoreScreen extends StatelessWidget {
  const VirilStoreScreen({super.key});

  static const _item = _StoreItem(
    VirilStore.winterThemeItemId,
    'Зимнее оформление',
    'Нежный снегопад во всём приложении',
    Icons.ac_unit_rounded,
    30,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Магазин'))),
    body: AnimatedBuilder(
      animation: VirilStore.instance,
      builder: (context, _) {
        final store = VirilStore.instance;
        final owned = store.ownsWinterTheme;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            _balanceCard(context, store.vcoins),
            const SizedBox(height: 22),
            Row(children: [
              Container(width: 3, height: 16, decoration: BoxDecoration(
                color: VirilColors.gold, borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 9),
              Text(context.tr('ОФОРМЛЕНИЕ'), style: TextStyle(
                color: VirilColors.ice, fontSize: 10, letterSpacing: 1.35,
                fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 12),
            _itemCard(context, store, _item),
            if (owned) ...[
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF14202B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VirilColors.ice.withValues(alpha: .22)),
                ),
                child: Row(children: [
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('Зимнее оформление'), style: TextStyle(
                        color: VirilColors.text, fontSize: 12, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text(context.tr('Снегопад отображается на всех экранах.'),
                        style: TextStyle(color: VirilColors.muted, fontSize: 10)),
                    ],
                  )),
                  Switch.adaptive(
                    value: store.winterThemeEnabled,
                    activeColor: VirilColors.ice,
                    onChanged: store.setWinterThemeEnabled,
                  ),
                ]),
              ),
            ],
          ],
        );
      },
    ),
  );

  Widget _balanceCard(BuildContext context, int balance) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF3A3024), Color(0xFF19212B), Color(0xFF0B1018)]),
      border: Border.all(color: VirilColors.gold.withValues(alpha: .52)),
      boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 20, offset: Offset(0, 9))],
    ),
    child: Row(children: [
      const VirilCoin(size: 62),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('ТВОЙ БАЛАНС'), style: TextStyle(color: VirilColors.muted, fontSize: 9,
          letterSpacing: 1.5, fontWeight: FontWeight.w900)),
        SizedBox(height: 4),
        Text('V-Coin', style: TextStyle(color: VirilColors.gold, fontSize: 19, fontWeight: FontWeight.w900)),
        SizedBox(height: 2),
        Text(context.tr('Валюта твоего прогресса'), style: TextStyle(color: VirilColors.muted, fontSize: 10)),
      ])),
      Text(balance.toString(), style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _itemCard(BuildContext context, VirilStore store, _StoreItem item) {
    final owned = store.ownsStoreItem(item.id);
    final affordable = store.vcoins >= item.price;
    final accent = owned ? VirilColors.ice : VirilColors.gold;
    return Container(
      constraints: const BoxConstraints(minHeight: 224),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: owned
            ? [const Color(0xFF263746), const Color(0xFF141D28)]
            : [const Color(0xFF302B24), const Color(0xFF171D26), const Color(0xFF10151D)]),
        border: Border.all(color: accent.withValues(alpha: owned ? .42 : .25)),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(
            width: 82, height: 82,
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                accent.withValues(alpha: .20),
                VirilColors.navy.withValues(alpha: .35),
                Colors.transparent,
              ])),
            child: Icon(item.icon, color: accent, size: 43),
          )),
          const SizedBox(height: 10),
          Text(context.tr(item.title), style: const TextStyle(color: VirilColors.text,
            fontSize: 12, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(context.tr(item.description), style: const TextStyle(color: VirilColors.muted,
            fontSize: 10, height: 1.35)),
          const SizedBox(height: 13),
          Row(children: [
            const VirilCoin(size: 18, animate: false),
            const SizedBox(width: 5),
            Text('${item.price} V-Coin', style: const TextStyle(
              color: VirilColors.gold, fontSize: 11, fontWeight: FontWeight.w900)),
            const Spacer(),
            if (owned) Text(context.tr('Куплено'), style: TextStyle(
              color: VirilColors.ice, fontSize: 10, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          if (!owned)
            SizedBox(width: double.infinity, height: 36,
              child: FilledButton(
                onPressed: affordable ? () async {
                  final success = await store.purchaseStoreItem(item.id, item.price);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(success
                      ? 'Зимнее оформление куплено. Теперь его можно включить.'
                      : 'Недостаточно V-Coin.')));
                } : null,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: VirilColors.gold,
                  foregroundColor: const Color(0xFF17130D),
                  disabledBackgroundColor: VirilColors.line,
                  disabledForegroundColor: VirilColors.subdued,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
                child: Text(context.tr('Купить'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
              )),
        ]),
      ),
    );
  }
}

class _StoreItem {
  const _StoreItem(this.id, this.title, this.description, this.icon, this.price);
  final String id, title, description;
  final IconData icon;
  final int price;
}
