import 'package:material_ui/material_ui.dart';
import 'board_tile.dart';
import 'game_enums.dart';
import 'sound_fx.dart';

class InfoDialogs {
  static void showRulesDialog(BuildContext context) {
    SoundFX.step();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.menu_book_rounded, color: Colors.amberAccent, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr('Правила и подсказки', 'Rules & Tips'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: 440,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ruleSection(
                  tr('🎯 Цель игры', '🎯 Objective'),
                  tr(
                    'Покупайте поля, собирайте цветовые монополии, стройте дома и отели, чтобы обанкротить соперников и остаться последним игроком с капиталом.',
                    'Buy properties, complete color monopolies, and build houses and hotels to bankrupt opponents and become the last player standing.',
                  ),
                ),
                _ruleSection(
                  tr('📊 Общий результат и статистика', '📊 Overall Score & Stats'),
                  tr(
                    '• Общий результат — это общая сумма (капитал), которая складывается из наличных денег и стоимости всей недвижимости игрока (полей, филиалов и отелей).\n'
                    '• При равенстве общего капитала выше в рейтинге (и победителем) становится игрок с большей суммой наличных.',
                    '• Overall score is the total net worth, calculated as the sum of cash and the value of all owned properties (tiles, branches, and hotels).\n'
                    '• In case of a tie in total net worth, the player with more cash ranks higher (and wins).',
                  ),
                ),
                _ruleSection(
                  tr('🏁 Старт и перемещение', '🏁 Start & Movement'),
                  tr(
                    '• За каждый проход через клетку «СТАРТ» вы получаете +200 (а при точной остановке на клетке «СТАРТ» — ещё +25 бонусом).\n'
                    '• Нажмите на любую клетку доски, чтобы посмотреть её цену, текущую аренду и владельца.',
                    '• Collect +200 every time you pass "GO" (and +25 extra bonus for landing directly on "GO").\n'
                    '• Tap any tile on the board to view its price, current rent, and owner.',
                  ),
                ),
                _ruleSection(
                  tr('🔨 Покупка и аукцион (шаг +10)', '🔨 Buying & Auction (+10 step)'),
                  tr(
                    '• Встав на свободное поле, вы можете купить его по номиналу или отказаться.\n'
                    '• На уровне «Простой» при отказе поле просто остаётся свободным.\n'
                    '• На уровне «Сложный» при отказе сразу начинается аукцион с 50% цены и шагом ставки +10 для всех игроков.',
                    '• When landing on an unowned property, you can buy it at list price or skip.\n'
                    '• In "Easy" mode, a skipped property simply stays unowned.\n'
                    '• In "Hard" mode, skipping immediately starts an auction at 50% price with +10 bid increments for all players.',
                  ),
                ),
                _ruleSection(
                  tr('🏠 Монополия и равномерная застройка', '🏠 Monopoly & Even Building'),
                  tr(
                    '• Собрав все поля одного цвета, вы получаете двойную базовую аренду.\n'
                    '• Дома строятся и продаются строго равномерно: разница между полями одного цвета не может превышать 1 дом.',
                    '• Owning all properties of a color set doubles the base rent.\n'
                    '• Houses must be built and sold evenly: the difference between properties of the same color cannot exceed 1 house.',
                  ),
                ),
                _ruleSection(
                  tr('🏦 Залог и продажа в банк', '🏦 Mortgage & Selling to Bank'),
                  tr(
                    '• В меню «Мои поля» можно заложить поле за 50% цены (пока на цветовой группе нет домов). С заложенного поля аренда не берётся, выкуп стоит 55%.\n'
                    '• Незаложенное поле без домов можно продать обратно в банк за 50% стоимости.',
                    '• In "My Properties", you can mortgage an unbuilt property for 50% of its price (no rent collected; redeeming costs 55%).\n'
                    '• An unmortgaged property with no houses can be sold back to the bank for 50% of its price.',
                  ),
                ),
                _ruleSection(
                  tr('🅿️ Призовой фонд «Парковки»', '🅿️ "Parking" Jackpot Pot'),
                  tr(
                    'Все налоги и штрафы по карточкам «Шанс» копятся на угловой клетке «ПАРКОВКА». Игрок, вставший на неё, забирает весь накопленный банк!',
                    'All taxes and "Chance" fines accumulate on the "PARKING" corner space. Any player landing on it wins the entire pot!',
                  ),
                ),
                _ruleSection(
                  tr('🔒 Тюрьма', '🔒 Jail'),
                  tr(
                    '• Попав на клетку «В ТЮРЬМУ!» или вытянув карту ареста в «Шансе», игрок переносится в тюрьму (на его карточке появляется 🔒).\n'
                    '• На уровне «Простой» игрок просто пропускает свой следующий ход.\n'
                    '• На уровне «Сложный» в начале хода можно сразу заплатить штраф 50 (деньги идут в фонд «Парковки») и бросить кубики, либо до 3 ходов пытаться выбросить дубль для бесплатного выхода. После 3-й неудачной попытки штраф 50 списывается автоматически, и игрок делает ход.',
                    '• Landing on "GO TO JAIL" or drawing an arrest card in "Chance" sends you to Jail (🔒 badge appears).\n'
                    '• In "Easy" mode, you simply skip your next turn.\n'
                    '• In "Hard" mode, at the start of your turn you can pay a 50 fine (goes to the "Parking" pot) and roll immediately, or try up to 3 turns to roll doubles for a free exit. After 3 failed attempts, the 50 fine is paid automatically and you move.',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal.shade600,
              foregroundColor: Colors.white,
            ),
            child: Text(tr('Понятно', 'Got it')),
          ),
        ],
      ),
    );
  }

  static Widget _ruleSection(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.blueGrey.shade800,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.blueGrey.shade700),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.amberAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  static void showStatsDialog({
    required BuildContext context,
    required int playerCount,
    required List<BoardTile> board,
    required List<int> money,
    required List<bool> isBankrupt,
    required List<List<int>> netWorthHistory,
    required String Function(int) playerNameOf,
    required Color Function(int) colorOf,
    required int Function(BoardTile) calculateRent,
  }) {
    SoundFX.step();
    final List<Map<String, dynamic>> stats = List.generate(playerCount, (i) {
      final ownedTiles = board.where((t) => t.owner == i).toList();
      int assetsValue = 0;
      int totalRentPotential = 0;
      int housesCount = 0;
      int hotelsCount = 0;
      int buildableCount = 0;
      for (final t in ownedTiles) {
        if (t.canBuildHouses) buildableCount++;
        assetsValue += t.isMortgaged ? (t.price ~/ 2) : t.price;
        if (t.houses == 5) {
          hotelsCount++;
          assetsValue += t.houseCost * 5;
        } else if (t.houses > 0) {
          housesCount += t.houses;
          assetsValue += t.houseCost * t.houses;
        }
        if (!t.isMortgaged) {
          totalRentPotential += calculateRent(t);
        }
      }
      final int netWorth = money[i] + assetsValue;
      return {
        'index': i,
        'name': playerNameOf(i),
        'color': colorOf(i),
        'bankrupt': isBankrupt[i],
        'cash': money[i],
        'assets': assetsValue,
        'netWorth': netWorth,
        'propsCount': ownedTiles.length,
        'houses': housesCount,
        'maxHouses': buildableCount * 4,
        'hotels': hotelsCount,
        'maxHotels': buildableCount,
        'rentSum': totalRentPotential,
      };
    });

    stats.sort((a, b) {
      if (a['bankrupt'] != b['bankrupt']) {
        return a['bankrupt'] ? 1 : -1;
      }
      final int cmpNet = (b['netWorth'] as int).compareTo(a['netWorth'] as int);
      if (cmpNet != 0) return cmpNet;
      return (b['cash'] as int).compareTo(a['cash'] as int);
    });

    showDialog(
context: context,
builder: (ctx) => AlertDialog(
insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
backgroundColor: Colors.blueGrey.shade900,
title: Row(
children: [
const Icon(Icons.bar_chart_rounded, color: Colors.lightGreenAccent, size: 26),
const SizedBox(width: 8),
Text(
tr('Статистика игры', 'Game Statistics'),
style: const TextStyle(color: Colors.lightGreenAccent, fontSize: 18),
),
],
),
content: SizedBox(
width: 480,
child: SingleChildScrollView(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
for (int rank = 0; rank < stats.length; rank++)
Builder(
builder: (_) {
final s = stats[rank];
final Color pColor = s['color'] as Color;
final bool bankrupt = s['bankrupt'] as bool;
return Opacity(
opacity: bankrupt ? 0.5 : 1.0,
child: Container(
margin: const EdgeInsets.only(bottom: 8),
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
decoration: BoxDecoration(
color: Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(10),
border: Border.all(color: pColor, width: 1.5),
),
child: Row(
children: [
CircleAvatar(
radius: 13,
backgroundColor: pColor,
child: Text(
'${rank + 1}',
style: const TextStyle(
color: Colors.white,
fontWeight: FontWeight.bold,
fontSize: 12,
),
),
),
const SizedBox(width: 10),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
bankrupt
? '${s['name']} (${tr('БАНКРОТ', 'BANKRUPT')})'
: s['name'] as String,
style: TextStyle(
color: pColor,
fontWeight: FontWeight.bold,
fontSize: 14,
),
),
const SizedBox(height: 2),
Text(
'${tr('Наличные', 'Cash')}: ${s['cash']}  •  '
'${tr('Недвижимость', 'Real estate')}: ${s['assets']}\n'
'${tr('Поля', 'Props')}: ${s['propsCount']}  •  '
'${tr('Филиалы', 'Branches')}: ${s['houses']} ${tr('из', 'of')} ${s['maxHouses']} / '
'${tr('Отели', 'Hotels')}: ${s['hotels']} ${tr('из', 'of')} ${s['maxHotels']}',
style: const TextStyle(
color: Colors.white70,
fontSize: 11.5,
height: 1.3,
),
),
],
),
),
Column(
crossAxisAlignment: CrossAxisAlignment.end,
children: [
Row(
mainAxisSize: MainAxisSize.min,
children: [
if (rank == 0 && !bankrupt) ...[
const Icon(
Icons.emoji_events_rounded,
color: Colors.amberAccent,
size: 18,
),
const SizedBox(width: 4),
],
Text(
'${s['netWorth']}',
style: const TextStyle(
color: Colors.white,
fontWeight: FontWeight.w900,
fontSize: 15,
),
),
],
),
Text(
'${tr('Аренда', 'Rent')}: +${s['rentSum']}',
style: const TextStyle(
color: Colors.lightGreenAccent,
fontSize: 11,
fontWeight: FontWeight.w600,
),
),
],
),
],
),
),
);
},
),
const SizedBox(height: 10),
Align(
alignment: Alignment.centerLeft,
child: Text(
tr(
'Динамика общего капитала по раундам:',
'Total net worth by rounds:',
),
style: const TextStyle(
color: Colors.white70,
fontSize: 12,
fontWeight: FontWeight.bold,
),
),
),
const SizedBox(height: 6),
Container(
height: 135,
width: double.infinity,
padding: const EdgeInsets.fromLTRB(8, 12, 14, 8),
decoration: BoxDecoration(
color: Colors.blueGrey.shade800.withValues(alpha: 0.7),
borderRadius: BorderRadius.circular(12),
border: Border.all(color: Colors.blueGrey.shade600, width: 1.2),
),
child: CustomPaint(
painter: _NetWorthChartPainter(
history: netWorthHistory.sublist(0, playerCount),
colors: List.generate(playerCount, colorOf),
),
),
),
],
),
),
),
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
autofocus: true,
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
),
);
}
}
class _NetWorthChartPainter extends CustomPainter {
final List<List> history;
final List colors;
_NetWorthChartPainter({
required this.history,
required this.colors,
});
@override
void paint(Canvas canvas, Size size) {
const double leftPad = 42.0;
const double bottomPad = 20.0;
const double topPad = 6.0;
const double rightPad = 6.0;
final double chartW = size.width - leftPad - rightPad;
final double chartH = size.height - topPad - bottomPad;
if (chartW <= 0 || chartH <= 0) return;
int maxTurns = 0;
int maxVal = 2000;
int minVal = 0;
for (final list in history) {
if (list.length > maxTurns) maxTurns = list.length;
for (final v in list) {
if (v > maxVal) maxVal = v;
if (v < minVal) minVal = v;
}
}
maxVal = ((maxVal / 500).ceil() * 500).clamp(1000, 1000000);
if (minVal < 0) {
minVal = ((minVal / 500).floor() * 500);
}
final double valRange = (maxVal - minVal).toDouble().clamp(1.0, double.infinity);
final gridPaint = Paint()
..color = Colors.white.withValues(alpha: 0.12)
..strokeWidth = 1.0;
final axisPaint = Paint()
..color = Colors.white38
..strokeWidth = 1.2;
const int ySteps = 4;
for (int i = 0; i <= ySteps; i++) {
final double frac = i / ySteps;
final double y = topPad + chartH * (1.0 - frac);
final int labelVal = (minVal + valRange * frac).round();
canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
final tp = TextPainter(
text: TextSpan(
text: '$labelVal',
style: const TextStyle(color: Colors.white60, fontSize: 9.5),
),
textDirection: TextDirection.ltr,
)..layout();
tp.paint(canvas, Offset(leftPad - tp.width - 5, y - tp.height / 2));
}
canvas.drawLine(Offset(leftPad, topPad), Offset(leftPad, topPad + chartH), axisPaint);
canvas.drawLine(
Offset(leftPad, topPad + chartH),
Offset(leftPad + chartW, topPad + chartH),
axisPaint,
);
final int turnsCount = maxTurns < 2 ? 2 : maxTurns;
final int xStep = turnsCount <= 12 ? 1 : (turnsCount / 10).ceil();
for (int t = 0; t < maxTurns; t += xStep) {
final double x = leftPad + (maxTurns <= 1 ? 0.0 : (t / (maxTurns - 1)) * chartW);
final tp = TextPainter(
text: TextSpan(
text: '$t',
style: const TextStyle(color: Colors.white60, fontSize: 9.5),
),
textDirection: TextDirection.ltr,
)..layout();
tp.paint(canvas, Offset(x - tp.width / 2, topPad + chartH + 4));
}
for (int p = 0; p < history.length; p++) {
final list = history[p];
if (list.isEmpty) continue;
final linePaint = Paint()
..color = colors[p]
..strokeWidth = 2.4
..style = PaintingStyle.stroke
..strokeCap = StrokeCap.round
..strokeJoin = StrokeJoin.round;
final dotPaint = Paint()
..color = colors[p]
..style = PaintingStyle.fill;
final path = Path();
for (int t = 0; t < list.length; t++) {
final double x = leftPad + (maxTurns <= 1 ? 0.0 : (t / (maxTurns - 1)) * chartW);
final double normY = ((list[t] - minVal) / valRange).clamp(0.0, 1.0);
final double y = topPad + chartH * (1.0 - normY);
if (t == 0) {
path.moveTo(x, y);
} else {
path.lineTo(x, y);
}
if (list.length <= 20 || t == list.length - 1) {
canvas.drawCircle(Offset(x, y), t == list.length - 1 ? 3.5 : 2.2, dotPaint);
}
}
if (list.length > 1) {
canvas.drawPath(path, linePaint);
}
}
}
@override
bool shouldRepaint(covariant _NetWorthChartPainter oldDelegate) => true;
}