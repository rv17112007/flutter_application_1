import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'board_tile.dart';
import 'game_enums.dart';
import 'sound_fx.dart';

class TileAndBuyDialogs {
  static void showTileInfo({
    required BuildContext context,
    required BoardTile tile,
    required List<BoardTile> board,
    required int freeParkingPot,
    required int Function(BoardTile) calculateRent,
    required bool Function(int, String) hasMonopoly,
    required String Function(int) playerNameOf,
    required Color Function(int) colorOf,
  }) {
    final bool isProperty = tile.type == TileType.property;
    final int currentRent = calculateRent(tile);
    final bool mono = isProperty &&
        tile.owner != null &&
        tile.groupId != 'railroad' &&
        tile.groupId != 'utility' &&
        hasMonopoly(tile.owner!, tile.groupId);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        titlePadding: EdgeInsets.zero,
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: tile.color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Row(
            children: [
              if (tile.imagePath != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    tile.imagePath!,
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  tile.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
                  ),
                ),
              ),
              if (tile.isMortgaged)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tr('ЗАЛОГ', 'MORTGAGED'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isProperty) ...[
                _infoRow(
                  tr('Владелец:', 'Owner:'),
                  tile.owner == null
                      ? tr('Свободно (Банк)', 'Unowned (Bank)')
                      : playerNameOf(tile.owner!),
                  valueColor: tile.owner == null
                      ? Colors.lightGreenAccent
                      : colorOf(tile.owner!),
                ),
                _infoRow(tr('Цена покупки:', 'Purchase price:'), '${tile.price}'),
                _infoRow(
                  tr('Текущая аренда:', 'Current rent:'),
                  tile.isMortgaged ? '0 (${tr('в залоге', 'mortgaged')})' : '$currentRent',
                  valueColor: Colors.amberAccent,
                ),
                const Divider(color: Colors.white24, height: 18),
                if (tile.canBuildHouses) ...[
                  _infoRow(
                    tr('Базовая аренда:', 'Base rent:'),
                    '${tile.baseRent} (${tr('монополия x2', 'monopoly x2')}: ${tile.baseRent * 2})',
                  ),
                  for (int h = 1; h <= 4; h++)
                    _infoRow(
                      tr('С $h дом.:', 'With $h house(s):'),
                      '${tile.baseRent * (h == 1 ? 5 : (h == 2 ? 15 : (h == 3 ? 35 : 50)))}',
                      highlight: tile.houses == h && !tile.isMortgaged,
                    ),
                  _infoRow(
                    tr('С отелем (✪):', 'With Hotel (✪):'),
                    '${tile.baseRent * 70}',
                    highlight: tile.houses == 5 && !tile.isMortgaged,
                  ),
                  const SizedBox(height: 6),
                  _infoRow(tr('Цена постройки дома:', 'House cost:'), '${tile.houseCost}'),
                  if (mono && tile.houses == 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        tr('★ Собрана полная монополия (аренда удвоена)', '★ Full monopoly owned (rent doubled)'),
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                      ),
                    ),
                ] else if (tile.groupId == 'railroad') ...[
                  Text(
                    tr(
                      'Аренда зависит от числа стадионов у владельца: 25 / 50 / 100 / 200.',
                      'Rent depends on owned stadiums: 25 / 50 / 100 / 200.',
                    ),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ] else if (tile.groupId == 'utility') ...[
                  Text(
                    tr(
                      'Аренда = сумма кубиков × 4 (если 1 спонсор) или × 10 (если оба).',
                      'Rent = dice roll × 4 (1 sponsor) or × 10 (both sponsors).',
                    ),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
                const Divider(color: Colors.white24, height: 18),
                _infoRow(
                  tr('Залог / Выкуп:', 'Mortgage / Redeem:'),
                  '${tile.price ~/ 2} / ${(tile.price * 0.55).round()}',
                ),
              ] else if (tile.type == TileType.parking) ...[
                Text(
                  tr(
                    'Накопленный призовой фонд «Парковки»: $freeParkingPot',
                    'Accumulated "Parking" jackpot pot: $freeParkingPot',
                  ),
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ] else ...[
                Text(
                  _specialTileDescription(tile),
                  style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                ),
              ],
            ],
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
                tr('ЗАКРЫТЬ', 'CLOSE'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: Colors.white,
                  shadows: [
                    Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _infoRow(
    String label,
    String value, {
    Color? valueColor,
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight ? Colors.amberAccent : Colors.white70,
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? (highlight ? Colors.amberAccent : Colors.white),
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }

  static String _specialTileDescription(BoardTile tile) {
    switch (tile.type) {
      case TileType.start:
        return tr(
          'Проходя через СТАРТ, игрок получает +200. При точной остановке — ещё +25 бонусом!',
          'Passing GO awards +200. Landing directly on GO awards +25 extra bonus!',
        );
      case TileType.chance:
        return tr(
'Вытяните случайную карточку «Шанс» (приз, штраф или перемещение по доске).',
'Draw a random "Chance" card (prize, fine, or movement across the board).',
);
case TileType.tax:
return tr(
'Штраф ${tile.price} уплачивается в призовой фонд «Парковки».',
'Tax of ${tile.price} is paid into the "Parking" jackpot pot.',
);
case TileType.jail:
return tr(
'Если вы пришли сюда обычным ходом — вы просто посетитель. Если попали по аресту — вы в тюрьме!',
'If you landed here normally, you are just visiting. If arrested, you are in Jail!',
);
case TileType.goToJail:
return tr(
'Немедленно отправляет игрока на клетку «ТЮРЬМА» без получения бонуса за СТАРТ.',
'Immediately sends the player to JAIL without collecting the GO bonus.',
);
default:
return '';
}
}
static Future<bool> askBuyDialog({
required BuildContext context,
required int playerIdx,
required BoardTile tile,
required int currentCash,
required BotDifficulty difficulty,
required String Function(int) playerNameOf,
required Color Function(int) colorOf,
}) async {
SoundFX.step();
final bool? res = await showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) => AlertDialog(
titlePadding: EdgeInsets.zero,
title: Container(
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
decoration: BoxDecoration(
color: tile.color,
borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
),
child: Row(
children: [
if (tile.imagePath != null) ...[
ClipRRect(
borderRadius: BorderRadius.circular(6),
child: Image.asset(
tile.imagePath!,
width: 34,
height: 34,
fit: BoxFit.cover,
),
),
const SizedBox(width: 10),
],
Expanded(
child: Text(
tile.name,
style: const TextStyle(
color: Colors.white,
fontSize: 18,
fontWeight: FontWeight.w900,
shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
),
),
),
],
),
),
content: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'${playerNameOf(playerIdx)}, ${tr('купить это поле?', 'buy this property?')}',
style: TextStyle(
color: colorOf(playerIdx),
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
const SizedBox(height: 10),
_infoRow(tr('Стоимость:', 'Cost:'), '${tile.price}', valueColor: Colors.amberAccent),
_infoRow(tr('Базовая аренда:', 'Base rent:'), '${tile.baseRent}'),
_infoRow(tr('Ваш баланс:', 'Your cash:'), '$currentCash', valueColor: Colors.lightGreenAccent),
if (difficulty == BotDifficulty.hard) ...[
const SizedBox(height: 10),
Text(
tr(
'При отказе поле сразу уйдёт на аукцион со стартовой ценой ${tile.price ~/ 2}!',
'If skipped, the property immediately goes to auction starting at ${tile.price ~/ 2}!',
),
style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
),
],
],
),
actions: [
OutlinedButton(
onPressed: () {
SoundFX.step();
Navigator.pop(ctx, false);
},
style: OutlinedButton.styleFrom(foregroundColor: Colors.white70),
child: Text(
difficulty == BotDifficulty.hard
? tr('На аукцион', 'Auction')
: tr('Отказаться', 'Skip'),
),
),
ElevatedButton(
onPressed: () {
SoundFX.action();
Navigator.pop(ctx, true);
},
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal.shade600,
foregroundColor: Colors.white,
),
child: Text('${tr('Купить за', 'Buy for')} ${tile.price}'),
),
],
),
);
return res == true;
}
static Future runAuctionDialog({
required BuildContext context,
required BoardTile tile,
required int starterIdx,
required int playerCount,
required List money,
required List isBankrupt,
required List isBot,
required String Function(int) playerNameOf,
required Color Function(int) colorOf,
required int Function(int, BoardTile) botMaxBidForTile,
required void Function(int winner, int bid) onAuctionWon,
required void Function() onAuctionNoBids,
}) async {
int currentBid = max(10, tile.price ~/ 2);
int? highestBidder;
final List folded = List.generate(playerCount, (i) => isBankrupt[i]);
int turnIdx = starterIdx;
if (folded.every((f) => f)) {
onAuctionNoBids();
return;
}
SoundFX.action();
await showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) {
bool botScheduled = false;
return StatefulBuilder(
builder: (ctx, setAuctionState) {
int activeCount = 0;
for (int i = 0; i < playerCount; i++) {
if (!folded[i]) activeCount++;
}
if (activeCount == 0 || (activeCount == 1 && highestBidder != null)) {
WidgetsBinding.instance.addPostFrameCallback((_) {
if (ctx.mounted) Navigator.pop(ctx);
});
} else {
while (folded[turnIdx]) {
turnIdx = (turnIdx + 1) % playerCount;
}
if (isBot[turnIdx] && !botScheduled) {
botScheduled = true;
Future.delayed(const Duration(milliseconds: 650), () {
if (!ctx.mounted) return;
botScheduled = false;
final int nextBid = highestBidder == null ? currentBid : currentBid + 10;
final int maxBotWilling = botMaxBidForTile(turnIdx, tile);
if (money[turnIdx] >= nextBid && nextBid <= maxBotWilling) {
SoundFX.action();
setAuctionState(() {
currentBid = nextBid;
highestBidder = turnIdx;
turnIdx = (turnIdx + 1) % playerCount;
});
} else {
SoundFX.step();
setAuctionState(() {
folded[turnIdx] = true;
turnIdx = (turnIdx + 1) % playerCount;
});
}
});
}
}
final int nextRequiredBid = highestBidder == null ? currentBid : currentBid + 10;
final bool isHumanTurn = !folded[turnIdx] && !isBot[turnIdx];
final bool canHumanBid = isHumanTurn && money[turnIdx] >= nextRequiredBid;
return AlertDialog(
backgroundColor: Colors.blueGrey.shade900,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(18),
side: const BorderSide(color: Colors.amberAccent, width: 1.5),
),
title: Row(
children: [
const Icon(Icons.gavel_rounded, color: Colors.amberAccent, size: 26),
const SizedBox(width: 8),
Expanded(
child: Text(
'${tr('АУКЦИОН:', 'AUCTION:')} ${tile.name}',
style: const TextStyle(
color: Colors.white,
fontWeight: FontWeight.w900,
fontSize: 17,
),
),
),
],
),
content: SizedBox(
width: 420,
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(12),
border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
),
child: Column(
children: [
Text(
highestBidder == null
? tr('Стартовая ставка:', 'Starting bid:')
: tr('Текущая ставка:', 'Current highest bid:'),
style: const TextStyle(color: Colors.white70, fontSize: 12),
),
const SizedBox(height: 4),
Text(
'$currentBid',
style: const TextStyle(
color: Colors.amberAccent,
fontSize: 28,
fontWeight: FontWeight.w900,
),
),
const SizedBox(height: 4),
Text(
highestBidder == null
? tr('Ставок пока нет', 'No bids yet')
: '${tr('Лидирует:', 'Leader:')} ${playerNameOf(highestBidder!)}',
style: TextStyle(
color: highestBidder == null
? Colors.white54
: colorOf(highestBidder!),
fontWeight: FontWeight.bold,
),
),
],
),
),
const SizedBox(height: 12),
...List.generate(playerCount, (i) {
final bool isCurrent = i == turnIdx && !folded[i];
return Opacity(
opacity: folded[i] ? 0.45 : 1.0,
child: Container(
margin: const EdgeInsets.only(bottom: 6),
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
decoration: BoxDecoration(
color: isCurrent
? colorOf(i).withValues(alpha: 0.22)
: Colors.white.withValues(alpha: 0.05),
borderRadius: BorderRadius.circular(8),
border: Border.all(
color: isCurrent ? colorOf(i) : Colors.transparent,
width: 1.5,
),
),
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
'${playerNameOf(i)} (${money[i]})',
style: TextStyle(
color: colorOf(i),
fontWeight: FontWeight.bold,
),
),
Text(
folded[i]
? tr('Пас', 'Passed')
: (isCurrent
? tr('Решает...', 'Deciding...')
: tr('В игре', 'Active')),
style: const TextStyle(color: Colors.white70, fontSize: 12),
),
],
),
),
);
}),
],
),
),
actions: isHumanTurn
? [
OutlinedButton(
onPressed: () {
SoundFX.step();
setAuctionState(() {
folded[turnIdx] = true;
turnIdx = (turnIdx + 1) % playerCount;
});
},
style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
child: Text(tr('ПАС', 'PASS')),
),
ElevatedButton(
onPressed: canHumanBid
? () {
SoundFX.action();
setAuctionState(() {
currentBid = nextRequiredBid;
highestBidder = turnIdx;
turnIdx = (turnIdx + 1) % playerCount;
});
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal.shade600,
foregroundColor: Colors.white,
),
child: Text('${tr('СТАВКА', 'BID')} $nextRequiredBid'),
),
]
: null,
);
},
);
},
);
if (highestBidder != null) {
onAuctionWon(highestBidder!, currentBid);
} else {
onAuctionNoBids();
}
}
}