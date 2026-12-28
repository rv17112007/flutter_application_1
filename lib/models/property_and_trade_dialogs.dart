import 'package:material_ui/material_ui.dart';
import 'board_tile.dart';
import 'sound_fx.dart';
import 'game_enums.dart';

class PropertyAndTradeDialogs {
  /// 1. Окно торговли и обмена полями между игроками (с подтверждением вторым игроком)
  static void openTradeDialog({
    required BuildContext context,
    required int initiator,
    required int playerCount,
    required List<BoardTile> board,
    required List<int> money,
    required List<bool> isBot,
    required List<bool> isBankrupt,
    required String Function(int) playerNameOf,
    required Color Function(int) colorOf,
    required int Function(int) countProperties,
    required bool Function(int, BoardTile, BoardTile?) wouldCompleteMonopoly,
    required bool Function(int, String) hasMonopoly,
    required VoidCallback onStateChanged,
    required void Function(String) addLog,
    required void Function(int, BoardTile) celebrateMonopolyIfCompleted,
  }) {
    final partners = [
      for (int i = 0; i < playerCount; i++)
        if (i != initiator && !isBankrupt[i] && countProperties(i) > 0) i
    ];
    if (partners.isEmpty) return;

    int partner = partners.first;
    final myAvailable = board.where((t) => t.owner == initiator && t.houses == 0).toList();
    List<BoardTile> partnerAvailable = board.where((t) => t.owner == partner && t.houses == 0).toList();
    BoardTile? selectedMyTile = myAvailable.isNotEmpty ? myAvailable.first : null;
    BoardTile? selectedPartnerTile = partnerAvailable.isNotEmpty ? partnerAvailable.first : null;
    int cashOffer = 0;
    String statusMessage = tr(
      'Выберите поля для обмена и размер доплаты.',
      'Select properties to trade and cash offer.',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          int myOfferValue =
              (selectedMyTile != null
                      ? (selectedMyTile!.isMortgaged ? selectedMyTile!.price ~/ 2 : selectedMyTile!.price)
                      : 0) +
                  cashOffer;
          int wantedValue = selectedPartnerTile != null
              ? (selectedPartnerTile!.isMortgaged
                  ? selectedPartnerTile!.price ~/ 2
                  : selectedPartnerTile!.price)
              : 0;

          if (selectedPartnerTile != null &&
              wouldCompleteMonopoly(initiator, selectedPartnerTile!, selectedMyTile)) {
            wantedValue = (wantedValue * 1.45).round();
          }
          if (selectedMyTile != null &&
              wouldCompleteMonopoly(partner, selectedMyTile!, selectedPartnerTile)) {
            myOfferValue = (myOfferValue * 1.35).round();
          }
          if (selectedPartnerTile != null && hasMonopoly(partner, selectedPartnerTile!.groupId)) {
            wantedValue = (wantedValue * 2.5).round();
          }

          return AlertDialog(
            title: Text(
              '${tr('Сделка', 'Trade')} (${playerNameOf(initiator)})',
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (partners.length > 1) ...[
                    Text(
                      tr('С кем заключаем сделку:', 'Trade partner:'),
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: partner,
                      dropdownColor: Colors.blueGrey.shade800,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.blueGrey.shade800,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: partners
                          .map((pIdx) => DropdownMenuItem<int>(
                                value: pIdx,
                                child: Text(
                                  '${playerNameOf(pIdx)} (${isBot[pIdx] ? tr("Бот", "Bot") : tr("Игрок", "Human")}, ${tr("баланс", "balance")}: ${money[pIdx]})',
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setDialogState(() {
                          partner = val;
                          partnerAvailable =
                              board.where((t) => t.owner == partner && t.houses == 0).toList();
                          selectedPartnerTile =
                              partnerAvailable.isNotEmpty ? partnerAvailable.first : null;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    '${tr('Вы отдаёте поле', 'You offer property')} (${playerNameOf(initiator)}):',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<BoardTile?>(
                    initialValue: selectedMyTile,
                    dropdownColor: Colors.blueGrey.shade800,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.blueGrey.shade800,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: [
                      DropdownMenuItem<BoardTile?>(
                        value: null,
                        child: Text(tr('— Без поля (только деньги) —', '— No property (cash only) —')),
                      ),
                      ...myAvailable.map(
                        (t) => DropdownMenuItem<BoardTile?>(
                          value: t,
                          child: Text(
                            '${t.name} (${tr('Цена', 'Price')}: ${t.price}${t.isMortgaged ? ", ${tr('залог', 'mortgaged')}" : ""})',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => setDialogState(() => selectedMyTile = val),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${tr('Вы хотите получить от', 'You want from')} ${playerNameOf(partner)}:',
                    style: TextStyle(
                      color: colorOf(partner),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<BoardTile?>(
                    initialValue: selectedPartnerTile,
                    dropdownColor: Colors.blueGrey.shade800,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.blueGrey.shade800,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: [
                      DropdownMenuItem<BoardTile?>(
                        value: null,
                        child: Text(
                          tr('— Без поля (продать своё за деньги) —', '— No property (sell yours for cash) —'),
                        ),
                      ),
                      ...partnerAvailable.map(
                        (t) => DropdownMenuItem<BoardTile?>(
                          value: t,
                          child: Text(
                            '${t.name} (${tr("Цена", "Price")}: ${t.price}${t.isMortgaged ? ", ${tr("залог", "mortgaged")}" : ""})',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => setDialogState(() => selectedPartnerTile = val),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cashOffer >= 0
                            ? '${tr("Ваша доплата", "Your cash offer")}: +$cashOffer'
                            : '${tr("Запрос денег", "Cash requested")}: ${cashOffer.abs()}',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => setDialogState(() => cashOffer -= 10),
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.white70),
                          ),
                          IconButton(
                            onPressed: () => setDialogState(() => cashOffer += 10),
                            icon: const Icon(Icons.add_circle_outline, color: Colors.white70),
                          ),
                        ],
                      ),
                    ],
),
const SizedBox(height: 10),
Container(
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(8),
),
child: Text(
statusMessage,
style: const TextStyle(color: Colors.white70, fontSize: 13),
),
),
],
),
),
actions: [
TextButton(
onPressed: () => Navigator.pop(ctx),
child: Text(
tr('Отмена', 'Cancel'),
style: const TextStyle(color: Colors.white70),
),
),
ElevatedButton.icon(
onPressed: (selectedMyTile == null && selectedPartnerTile == null)
? null
: () async {
if (cashOffer > money[initiator]) {
SoundFX.alert();
setDialogState(
() => statusMessage = tr(
'У вас недостаточно денег для такой доплаты.',
'You do not have enough cash for this offer.',
),
);
return;
}
if (cashOffer < 0 && cashOffer.abs() > money[partner]) {
SoundFX.alert();
setDialogState(
() => statusMessage = tr(
'У ${playerNameOf(partner)} нет столько наличных (${money[partner]}).',
'${playerNameOf(partner)} does not have enough cash (${money[partner]}).',
),
);
return;
}
if (!isBot[partner]) {
SoundFX.step();
final bool? accepted = await showDialog(
context: context,
barrierDismissible: false,
builder: (confirmCtx) => AlertDialog(
backgroundColor: Colors.blueGrey.shade900,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(16),
side: BorderSide(color: colorOf(partner), width: 2),
),
title: Text(
tr(
'${playerNameOf(partner)}, вам предложена сделка!',
'${playerNameOf(partner)}, Trade Offer!',
),
style: TextStyle(
color: colorOf(partner),
fontWeight: FontWeight.w900,
fontSize: 17,
),
),
content: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'${playerNameOf(initiator)} ${tr('отдаёт:', 'gives:')}',
style: const TextStyle(
color: Colors.white70,
fontWeight: FontWeight.bold,
),
),
Text(
'• ${selectedMyTile != null ? selectedMyTile!.name : tr('Без поля', 'No property')}'
'${cashOffer > 0 ? ' + $cashOffer' : ''}',
style: const TextStyle(
color: Colors.lightGreenAccent,
fontSize: 14,
),
),
const SizedBox(height: 10),
Text(
'${playerNameOf(initiator)} ${tr('просит взамен:', 'requests:')}',
style: const TextStyle(
color: Colors.white70,
fontWeight: FontWeight.bold,
),
),
Text(
'• ${selectedPartnerTile != null ? selectedPartnerTile!.name : tr('Без поля', 'No property')}'
'${cashOffer < 0 ? ' + ${cashOffer.abs()}' : ''}',
style: const TextStyle(
color: Colors.amberAccent,
fontSize: 14,
),
),
],
),
actions: [
OutlinedButton(
onPressed: () {
SoundFX.alert();
Navigator.pop(confirmCtx, false);
},
style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
child: Text(tr('ОТКЛОНИТЬ', 'DECLINE')),
),
ElevatedButton(
onPressed: () {
SoundFX.action();
Navigator.pop(confirmCtx, true);
},
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal.shade600,
foregroundColor: Colors.white,
),
child: Text(tr('ПРИНЯТЬ СДЕЛКУ', 'ACCEPT TRADE')),
),
],
),
);
if (accepted != true) {
SoundFX.alert();
if (ctx.mounted) {
setDialogState(() {
statusMessage = tr(
'${playerNameOf(partner)} отклонил(а) предложение.',
'${playerNameOf(partner)} declined the offer.',
);
});
}
return;
}
}
if (!isBot[partner] || myOfferValue >= wantedValue) {
SoundFX.action();
if (selectedMyTile != null) selectedMyTile!.owner = partner;
if (selectedPartnerTile != null) selectedPartnerTile!.owner = initiator;
money[initiator] -= cashOffer;
money[partner] += cashOffer;
onStateChanged();
addLog(
'${tr('Сделка', 'Trade')} (${playerNameOf(initiator)} ↔ ${playerNameOf(partner)}): '
'${selectedMyTile?.name ?? tr("деньги", "cash")} ↔ '
'${selectedPartnerTile?.name ?? tr("деньги", "cash")}'
'${cashOffer != 0 ? " (${tr("доплата", "cash")}: $cashOffer)" : ""}',
);
if (selectedPartnerTile != null) {
celebrateMonopolyIfCompleted(initiator, selectedPartnerTile!);
}
if (selectedMyTile != null) {
celebrateMonopolyIfCompleted(partner, selectedMyTile!);
}
if (ctx.mounted) Navigator.pop(ctx);
} else {
SoundFX.alert();
int diff = wantedValue - myOfferValue;
setDialogState(() {
statusMessage = tr(
'${playerNameOf(partner)} отклонил сделку: предложение невыгодно (увеличьте доплату примерно на $diff).',
'${playerNameOf(partner)} declined the trade: unfair offer (increase cash by about $diff).',
);
});
}
},
icon: const Icon(Icons.handshake),
label: Text(
isBot[partner]
? tr('Предложить игроку', 'Propose to Player')
: tr('Подтвердить обмен', 'Confirm Trade'),
),
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal.shade600,
foregroundColor: Colors.white,
),
),
],
);
},
),
);
}
/// 2. Окно управления недвижимостью игрока (стройка филиалов/отелей, залог, выкуп, продажа в банк)
static void openMyPropertiesSheet({
required BuildContext context,
required int ownerIdx,
required List board,
required List money,
required String Function(int) playerNameOf,
required Color Function(int) colorOf,
required bool Function(int, String) hasMonopoly,
required bool Function(int, BoardTile) canBuildEvenly,
required bool Function(int, BoardTile) canSellHouseEvenly,
required int Function(BoardTile) calculateRent,
required VoidCallback onStateChanged,
required void Function(String) addLog,
}) {
SoundFX.step();
showDialog(
context: context,
builder: (ctx) => StatefulBuilder(
builder: (context, setDialogState) {
final myProps = board.where((t) => t.owner == ownerIdx).toList();
return AlertDialog(
title: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
'${tr('Поля', 'Properties')}: ${playerNameOf(ownerIdx)}',
style: const TextStyle(color: Colors.white, fontSize: 18),
),
Text(
'${tr('Баланс', 'Balance')}: ${money[ownerIdx]}',
style: TextStyle(
color: money[ownerIdx] < 0 ? Colors.redAccent : colorOf(ownerIdx),
fontWeight: FontWeight.bold,
fontSize: 16,
),
),
],
),
content: SizedBox(
width: 560,
height: 440,
child: myProps.isEmpty
? Center(
child: Text(
tr('У вас пока нет купленных полей.', 'You do not own any properties yet.'),
style: const TextStyle(color: Colors.white70),
),
)
: ListView.builder(
itemCount: myProps.length,
itemBuilder: (context, idx) {
final tile = myProps[idx];
final hasMono = hasMonopoly(ownerIdx, tile.groupId);
final canBuild = tile.canBuildHouses &&
hasMono &&
canBuildEvenly(ownerIdx, tile) &&
money[ownerIdx] >= tile.houseCost;
final canSellHouse =
tile.canBuildHouses && canSellHouseEvenly(ownerIdx, tile);
final groupHasHouses = tile.groupId.isNotEmpty &&
board.any((t) => t.groupId == tile.groupId && t.houses > 0);
final canMortgage = !tile.isMortgaged && !groupHasHouses;
final redeemCost = (tile.price * 0.55).round();
final canRedeem = tile.isMortgaged && money[ownerIdx] >= redeemCost;
final sellPrice = (tile.price * 0.5).round();
final canSellTile =
!tile.isMortgaged && tile.houses == 0 && !groupHasHouses;
return Card(
color: Colors.blueGrey.shade800,
margin: const EdgeInsets.symmetric(vertical: 5),
child: Padding(
padding: const EdgeInsets.all(10),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
Container(
width: 16,
height: 16,
decoration: BoxDecoration(
color: tile.color,
borderRadius: BorderRadius.circular(3),
),
),
const SizedBox(width: 8),
Expanded(
child: Text(
'${tile.name} ${tile.isMortgaged ? "[${tr('ЗАЛОЖЕНА', 'MORTGAGED')}]" : ""}',
style: TextStyle(
color: tile.isMortgaged
? Colors.orangeAccent
: Colors.white,
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
),
Text(
'${tr('Аренда', 'Rent')}: ${calculateRent(tile)}',
style: const TextStyle(color: Colors.white70, fontSize: 13),
),
],
),
const SizedBox(height: 6),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Expanded(
child: Text(
tile.canBuildHouses
? (hasMono
? '${tr('Монополия! Филиалов', 'Monopoly! Branches')}: ${tile.houses == 5 ? tr("Отель", "Hotel") : "${tile.houses}/4"}'
: tr(
'Соберите весь цвет для домов',
'Collect full color set for houses',
))
: tr('Спец. объект', 'Special property'),
style: TextStyle(
color: hasMono ? Colors.greenAccent : Colors.white54,
fontSize: 12,
),
),
),
Wrap(
spacing: 6,
runSpacing: 4,
children: [
if (tile.canBuildHouses &&
hasMono &&
!tile.isMortgaged &&
tile.houses < 5)
ElevatedButton(
onPressed: canBuild
? () {
SoundFX.action();
tile.houses++;
money[ownerIdx] -= tile.houseCost;
onStateChanged();
setDialogState(() {});
addLog(
tr(
'${playerNameOf(ownerIdx)} построил ${tile.houses == 5 ? "ОТЕЛЬ" : "дом"} на «${tile.name}».',
'${playerNameOf(ownerIdx)} built a ${tile.houses == 5 ? "HOTEL" : "house"} on "${tile.name}".',
),
);
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.green.shade700,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 6,
),
),
child: Text(
tile.houses == 4
? '${tr('Отель', 'Hotel')} (-${tile.houseCost})'
: '+${tr('Дом', 'House')} (-${tile.houseCost})',
style: const TextStyle(fontSize: 12),
),
),
if (canSellHouse)
OutlinedButton(
onPressed: () {
SoundFX.step();
tile.houses--;
money[ownerIdx] += (tile.houseCost ~/ 2);
onStateChanged();
setDialogState(() {});
addLog(
tr(
'${playerNameOf(ownerIdx)} продал филиал на «${tile.name}» (+${tile.houseCost ~/ 2}).',
'${playerNameOf(ownerIdx)} sold a branch on "${tile.name}" (+${tile.houseCost ~/ 2}).',
),
);
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.amberAccent,
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 6,
),
),
child: Text(
'-${tr('Дом', 'House')} (+${tile.houseCost ~/ 2})',
style: const TextStyle(fontSize: 12),
),
),
if (canMortgage)
OutlinedButton(
onPressed: () {
SoundFX.step();
tile.isMortgaged = true;
money[ownerIdx] += (tile.price ~/ 2);
onStateChanged();
setDialogState(() {});
addLog(
tr(
'${playerNameOf(ownerIdx)} заложил «${tile.name}» (+${tile.price ~/ 2}).',
'${playerNameOf(ownerIdx)} mortgaged "${tile.name}" (+${tile.price ~/ 2}).',
),
);
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.orangeAccent,
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 6,
),
),
child: Text(
'${tr('Заложить', 'Mortgage')} (+${tile.price ~/ 2})',
style: const TextStyle(fontSize: 12),
),
),
if (tile.isMortgaged)
ElevatedButton(
onPressed: canRedeem
? () {
SoundFX.action();
tile.isMortgaged = false;
money[ownerIdx] -= redeemCost;
onStateChanged();
setDialogState(() {});
addLog(
tr(
'${playerNameOf(ownerIdx)} выкупил «${tile.name}» за $redeemCost.',
'${playerNameOf(ownerIdx)} redeemed "${tile.name}" for $redeemCost.',
),
);
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 6,
),
),
child: Text(
'${tr('Выкупить', 'Redeem')} (-$redeemCost)',
style: const TextStyle(fontSize: 12),
),
),
if (canSellTile)
OutlinedButton(
onPressed: () {
SoundFX.alert();
tile.owner = null;
tile.isMortgaged = false;
money[ownerIdx] += sellPrice;
onStateChanged();
setDialogState(() {});
addLog(
tr(
'${playerNameOf(ownerIdx)} продал «${tile.name}» в банк за +$sellPrice. Улица свободна!',
'${playerNameOf(ownerIdx)} sold "${tile.name}" to the bank for +$sellPrice. Property is unowned!',
),
);
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.redAccent,
side: const BorderSide(color: Colors.redAccent),
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 6,
),
),
child: Text(
'${tr('Продать в банк', 'Sell to bank')} (+$sellPrice)',
style: const TextStyle(fontSize: 12),
),
),
],
),
],
),
],
),
),
);
},
),
),
actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
actions: [
Container(
width: double.infinity,
height: 46,
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(14),
gradient: const LinearGradient(
colors: [Color(0xFF00897B), Color(0xFF00BFA5)],
),
border: Border.all(color: Colors.amberAccent, width: 2),
boxShadow: [
BoxShadow(
color: Colors.amberAccent.withValues(alpha: 0.55),
blurRadius: 14,
spreadRadius: 1,
),
BoxShadow(
color: const Color(0xFF00BFA5).withValues(alpha: 0.4),
blurRadius: 8,
offset: const Offset(0, 3),
),
],
),
child: ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.transparent,
shadowColor: Colors.transparent,
foregroundColor: Colors.white,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(12),
),
),
onPressed: () => Navigator.pop(ctx),
child: Text(
tr('ГОТОВО', 'DONE'),
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.w900,
letterSpacing: 1.5,
color: Colors.white,
shadows: [
Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1)),
],
),
),
),
),
],
);
},
),
);
}
}