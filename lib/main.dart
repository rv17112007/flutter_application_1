import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MonopolyApp());

class MonopolyApp extends StatelessWidget {
  const MonopolyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Монополия iPad',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.teal, useMaterial3: true),
      home: const MonopolyGameScreen(),
    );
  }
}

enum TileType { start, property, tax, chance, jail, parking, goToJail }

class BoardTile {
  final String name;
  final TileType type;
  final Color color;
  final String groupId;
  final int price;
  final int baseRent;
  final int houseCost;
  final String? imagePath;
  int? owner;
  int houses; // 0..4 дома, 5 = отель
  bool isMortgaged;

  BoardTile({
    required this.name,
    required this.type,
    this.color = Colors.grey,
    this.groupId = '',
    this.price = 0,
    this.baseRent = 0,
    this.houseCost = 0,
    this.imagePath,
    this.owner,
    this.houses = 0,
    this.isMortgaged = false,
  });

  bool get canBuildHouses =>
      type == TileType.property &&
      groupId.isNotEmpty &&
      groupId != 'railroad' &&
      groupId != 'utility';
}

class SoundFX {
  static bool enabled = true;

  static Future<void> step() async {
    if (!enabled) return;
    await SystemSound.play(SystemSoundType.click);
  }

  static Future<void> action() async {
    if (!enabled) return;
    await SystemSound.play(SystemSoundType.click);
    await Future.delayed(const Duration(milliseconds: 60));
    await SystemSound.play(SystemSoundType.click);
  }

  static Future<void> alert() async {
    if (!enabled) return;
    await SystemSound.play(SystemSoundType.alert);
  }
}

enum BotDifficulty { easy, hard }

class MonopolyGameScreen extends StatefulWidget {
  const MonopolyGameScreen({super.key});

  @override
  State<MonopolyGameScreen> createState() => _MonopolyGameScreenState();
}

class _MonopolyGameScreenState extends State<MonopolyGameScreen> {
  final Random _rng = Random();
  late List<BoardTile> board;

  static const Color playerColor = Color.fromARGB(255, 16, 237, 237);
  static const Color botColor = Color.fromARGB(255, 201, 218, 11);

  List<int> positions = List.filled(2, 0);
  List<int> money = List.filled(2, 1500);
  List<bool> inJail = List.filled(2, false);
  int freeParkingPot = 0;
  int currentPlayer = 0;
  int dice1 = 1;
  int dice2 = 1;
  bool isAnimating = false;
  List<String> logs = List.of(['Добро пожаловать в Монополию! Ваш ход.']);

  static const String _saveKey = 'monopoly_saved_game_v1';
  BotDifficulty difficulty = BotDifficulty.hard;

  @override
  void initState() {
    super.initState();
    _initBoard();
    _loadSavedGame();
  }

  Future<void> _saveGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'positions': positions,
        'money': money,
        'inJail': inJail,
        'currentPlayer': currentPlayer,
        'dice1': dice1,
        'dice2': dice2,
        'difficulty': difficulty.index,
        'sound': SoundFX.enabled,
        'logs': logs,
        'tiles': board
            .map((t) => {
                  'owner': t.owner,
                  'houses': t.houses,
                  'isMortgaged': t.isMortgaged,
                })
            .toList(),
      };
      await prefs.setString(_saveKey, jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _loadSavedGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_saveKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        positions = List<int>.from(data['positions']);
        money = List<int>.from(data['money']);
        inJail = List<bool>.from(data['inJail']);
        currentPlayer = data['currentPlayer'] ?? 0;
        dice1 = data['dice1'] ?? 1;
        dice2 = data['dice2'] ?? 1;
        difficulty = BotDifficulty.values.elementAt(data['difficulty'] ?? 1);
        SoundFX.enabled = data['sound'] ?? true;
        logs = List<String>.from(data['logs'] ?? List.of(['Партия восстановлена!']));
        final tilesData = data['tiles'] as List<dynamic>;
        for (int i = 0; i < board.length && i < tilesData.length; i++) {
          final item = tilesData.elementAt(i) as Map<String, dynamic>;
          board.elementAt(i).owner = item['owner'];
          board.elementAt(i).houses = item['houses'] ?? 0;
          board.elementAt(i).isMortgaged = item['isMortgaged'] ?? false;
        }
      });
      if (currentPlayer == 1) {
        Future.delayed(const Duration(milliseconds: 900), _takeTurn);
      }
    } catch (_) {}
  }

  Future<void> _startNewGame(BotDifficulty chosen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_saveKey);
    setState(() {
      difficulty = chosen;
      positions = List.filled(2, 0);
      money = List.filled(2, 1500);
      inJail = List.filled(2, false);
      currentPlayer = 0;
      dice1 = 1;
      dice2 = 1;
      isAnimating = false;
      logs = List.of([
        'Новая игра (${chosen == BotDifficulty.easy ? "Лёгкий бот" : "Сложный бот"})! Ваш ход.'
      ]);
      _initBoard();
    });
    await _saveGame();
  }

  void _confirmNewGameDialog() {
    if (isAnimating) return;
    BotDifficulty selected = difficulty;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.blueGrey.shade900,
          title: const Text('Новая игра', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.of([
              const Text(
                'Выберите уровень сложности компьютера:',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 10),
              RadioListTile<BotDifficulty>(
                value: BotDifficulty.easy,
                groupValue: selected,
                activeColor: playerColor,
                title: const Text(
                  'Новичок',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Редко строит дома, уступчив на аукционе',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                onChanged: (v) => setDialogState(() => selected = v!),
              ),
              RadioListTile<BotDifficulty>(
                value: BotDifficulty.hard,
                groupValue: selected,
                activeColor: botColor,
                title: const Text(
                  'Акула бизнеса',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Активно скупает улицы и строит отели',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                onChanged: (v) => setDialogState(() => selected = v!),
              ),
            ]),
          ),
          actions: List.of([
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _startNewGame(selected);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade600,
                foregroundColor: Colors.white,
              ),
              child: const Text('Начать'),
            ),
          ]),
        ),
      ),
    );
  }

  void _initBoard() {
    board = List.of([
      BoardTile(name: 'СТАРТ\n+200', type: TileType.start),
      BoardTile(name: 'Житная ул.', type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 10, houseCost: 50),
      BoardTile(name: 'Шанс', type: TileType.chance),
      BoardTile(name: 'Нагатинская', type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 12, houseCost: 50),
      BoardTile(name: 'Налог\n-100', type: TileType.tax, price: 100),
      BoardTile(name: 'Рижская ж/д', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
      BoardTile(name: 'Варшавское ш.', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 18, houseCost: 50),
      BoardTile(name: 'Шанс', type: TileType.chance, imagePath: 'assets/chance.png'),
      BoardTile(name: 'Огарева ул.', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 18, houseCost: 50),
      BoardTile(name: 'Парковая ул.', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 120, baseRent: 22, houseCost: 50),
      BoardTile(name: 'ТЮРЬМА', type: TileType.jail, imagePath: 'assets/jail.png'),
      BoardTile(name: 'Полянка ул.', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 26, houseCost: 100),
      BoardTile(name: 'Электросеть', type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 30),
      BoardTile(name: 'Сретенка ул.', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 26, houseCost: 100),
      BoardTile(name: 'Ростовская', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 160, baseRent: 30, houseCost: 100),
BoardTile(name: 'Курская ж/д', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: 'Рязанский пр.', type: TileType.property, color: const Color.fromARGB(255, 116, 26, 26), groupId: 'orange', price: 180, baseRent: 34, houseCost: 100),
BoardTile(name: 'Шанс', type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Вавилова ул.', type: TileType.property, color: const Color.fromARGB(255, 116, 26, 26), groupId: 'orange', price: 180, baseRent: 34, houseCost: 100),
BoardTile(name: 'Рублевское ш.', type: TileType.property, color: const Color.fromARGB(255, 116, 26, 26), groupId: 'orange', price: 200, baseRent: 38, houseCost: 100),
BoardTile(name: 'ПАРКОВКА', type: TileType.parking),
BoardTile(name: 'Тверская ул.', type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 42, houseCost: 150),
BoardTile(name: 'Шанс', type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Пушкинская', type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 42, houseCost: 150),
BoardTile(name: 'Маяковского', type: TileType.property, color: Colors.red, groupId: 'red', price: 240, baseRent: 46, houseCost: 150),
BoardTile(name: 'Казанская ж/д', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: 'Грузинский вал', type: TileType.property, color: Colors.yellow.shade700, groupId: 'yellow', price: 260, baseRent: 50, houseCost: 150),
BoardTile(name: 'Новинский б-р', type: TileType.property, color: Colors.yellow.shade700, groupId: 'yellow', price: 260, baseRent: 50, houseCost: 150),
BoardTile(name: 'Водопровод', type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 30),
BoardTile(name: 'Смоленская', type: TileType.property, color: Colors.yellow.shade700, groupId: 'yellow', price: 280, baseRent: 55, houseCost: 150),
BoardTile(name: 'В ТЮРЬМУ!', type: TileType.goToJail),
BoardTile(name: 'Щусева ул.', type: TileType.property, color: Colors.green.shade700, groupId: 'green', price: 300, baseRent: 60, houseCost: 200),
BoardTile(name: 'Гоголевский б-р', type: TileType.property, color: Colors.green.shade700, groupId: 'green', price: 300, baseRent: 60, houseCost: 200),
BoardTile(name: 'Шанс', type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Кутузовский пр.', type: TileType.property, color: Colors.green.shade700, groupId: 'green', price: 320, baseRent: 65, houseCost: 200),
BoardTile(name: 'Ленинградская', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: 'Налог\n-150', type: TileType.tax, price: 150),
BoardTile(name: 'Малая Бронная', type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 350, baseRent: 75, houseCost: 200),
BoardTile(name: 'Шанс', type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Арбат', type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 400, baseRent: 90, houseCost: 200),
]);
}
bool _hasMonopoly(int playerIdx, String groupId) {
if (groupId.isEmpty) return false;
final groupTiles = board.where((t) => t.groupId == groupId).toList();
if (groupTiles.isEmpty) return false;
return groupTiles.every((t) => t.owner == playerIdx && !t.isMortgaged);
}
  bool _canBuildEvenly(int player, BoardTile tile) {
    if (tile.groupId.isEmpty || tile.houses >= 5 || tile.isMortgaged) return false;
    final groupTiles = board.where((t) => t.groupId == tile.groupId).toList();
    if (groupTiles.any((t) => t.owner != player || t.isMortgaged)) return false;
    int minHouses = groupTiles.map((t) => t.houses).reduce((a, b) => a < b ? a : b);
    return tile.houses == minHouses;
  }

  bool _canSellHouseEvenly(int player, BoardTile tile) {
    if (tile.groupId.isEmpty || tile.houses <= 0) return false;
    final groupTiles = board.where((t) => t.groupId == tile.groupId).toList();
    int maxHouses = groupTiles.map((t) => t.houses).reduce((a, b) => a > b ? a : b);
    return tile.houses == maxHouses;
  }

bool _wouldCompleteMonopoly(int playerIdx, BoardTile targetTile, BoardTile? givenAwayTile) {
if (targetTile.groupId.isEmpty) return false;
final groupTiles = board.where((t) => t.groupId == targetTile.groupId).toList();
int ownedCount = 0;
for (var t in groupTiles) {
if (t == targetTile) {
ownedCount++;
} else if (t == givenAwayTile) {
continue;
} else if (t.owner == playerIdx) {
ownedCount++;
}
}
return ownedCount == groupTiles.length;
}
int _calculateRent(BoardTile tile) {
if (tile.owner == null || tile.isMortgaged) return 0;
int owner = tile.owner!;
if (tile.groupId == 'railroad') {
int count = board.where((t) => t.groupId == 'railroad' && t.owner == owner && !t.isMortgaged).length;
return tile.baseRent * count;
}
if (tile.groupId == 'utility') {
int count = board.where((t) => t.groupId == 'utility' && t.owner == owner && !t.isMortgaged).length;
return count == 2 ? tile.baseRent * 2 : tile.baseRent;
}
if (tile.houses == 0) {
return _hasMonopoly(owner, tile.groupId) ? tile.baseRent * 2 : tile.baseRent;
}
final multipliers = List.of([1, 5, 15, 35, 60, 100]);
return tile.baseRent * multipliers.elementAt(tile.houses);
}
int _totalNetWorth(int playerIdx) {
int total = money.elementAt(playerIdx);
for (var t in board.where((t) => t.owner == playerIdx)) {
total += t.isMortgaged ? (t.price ~/ 4) : (t.price ~/ 2);
total += t.houses * (t.houseCost ~/ 2);
}
return total;
}
void _addLog(String msg) {
setState(() {
logs.insert(0, msg);
if (logs.length > 45) logs.removeLast();
});
}
String _playerName(int idx) => idx == 0 ? 'Вы' : 'Компьютер';
Future _takeTurn() async {
if (isAnimating) return;
if (currentPlayer == 0 && money.elementAt(0) < 0) {
_openMyPropertiesSheet();
return;
}
setState(() => isAnimating = true);
int p = currentPlayer;
if (inJail.elementAt(p)) {
_addLog('${_playerName(p)} пропускает ход в тюрьме.');
inJail.setAll(p, List.filled(1, false));
await SoundFX.alert();
await Future.delayed(const Duration(milliseconds: 800));
_endTurn();
return;
}
await SoundFX.action();
int d1 = _rng.nextInt(6) + 1;
int d2 = _rng.nextInt(6) + 1;
setState(() {
dice1 = d1;
dice2 = d2;
});
int steps = d1 + d2;
_addLog('${_playerName(p)} выбрасывает $d1 + $d2 = $steps');
for (int i = 0; i < steps; i++) {
await Future.delayed(const Duration(milliseconds: 150));
await SoundFX.step();
setState(() {
int nextPos = (positions.elementAt(p) + 1) % 40;
positions.setAll(p, List.filled(1, nextPos));
if (nextPos == 0) {
money.setAll(p, List.filled(1, money.elementAt(p) + 200));
_addLog('${_playerName(p)} проходит СТАРТ и получает +200!');
SoundFX.action();
}
});
}
await _handleTile(p, board.elementAt(positions.elementAt(p)));
}
  Future _handleTile(int p, BoardTile tile) async {
    if (tile.type == TileType.property) {
      if (tile.owner == null) {
        bool bought = false;
        if (p == 0 && money.elementAt(0) >= tile.price) {
          bool buy = await _askBuyDialog(tile);
          if (buy) {
            await SoundFX.action();
            setState(() {
              money.setAll(0, List.filled(1, money.elementAt(0) - tile.price));
              tile.owner = 0;
            });
            _addLog('Вы купили «${tile.name}» за ${tile.price}.');
            if (_hasMonopoly(0, tile.groupId)) {
              _addLog('Монополия! Вы собрали всю цветовую группу!');
            }
            bought = true;
          }
        } else if (p == 1 && money.elementAt(1) >= tile.price + (difficulty == BotDifficulty.easy ? 320 : 160)) {
          await SoundFX.action();
          setState(() {
            money.setAll(1, List.filled(1, money.elementAt(1) - tile.price));
            tile.owner = 1;
          });
          _addLog('Компьютер купил «${tile.name}» за ${tile.price}.');
          bought = true;
        }

        int startBid = (tile.price * 0.5).round();
        int botReserve = difficulty == BotDifficulty.easy ? 180 : 120;
        bool playerCanBid = money.elementAt(0) >= startBid;
        bool botCanBid = money.elementAt(1) >= startBid + botReserve;

        if (!bought && (playerCanBid || botCanBid)) {
          _addLog('Отказ от покупки «${tile.name}» — начинается аукцион!');
          await _runAuctionDialog(tile);
        } else if (!bought) {
          _addLog('У игроков недостаточно средств для аукциона за «${tile.name}».');
        }
      } else if (tile.owner != p) {
        if (tile.isMortgaged) {
          _addLog('Улица «${tile.name}» заложена — аренда не взимается.');
        } else {
          await SoundFX.alert();
          int owner = tile.owner!;
          int rent = _calculateRent(tile);
          setState(() {
            money.setAll(p, List.filled(1, money.elementAt(p) - rent));
            money.setAll(owner, List.filled(1, money.elementAt(owner) + rent));
          });
          _addLog('${_playerName(p)} платит аренду $rent игроку ${_playerName(owner)}.');
        }
      }
        } else if (tile.type == TileType.tax) {
      await SoundFX.alert();
      setState(() {
        money.setAll(p, List.filled(1, money.elementAt(p) - tile.price));
        freeParkingPot += tile.price;
      });
      _addLog('${_playerName(p)} платит налог ${tile.price} (фонд Парковки: $freeParkingPot).');
    } else if (tile.type == TileType.parking) {
      if (freeParkingPot > 0) {
        await SoundFX.action();
        int won = freeParkingPot;
        setState(() {
          money.setAll(p, List.filled(1, money.elementAt(p) + won));
          freeParkingPot = 0;
        });
        _addLog('Джекпот! ${_playerName(p)} забирает призовой фонд Парковки: +$won!');
      } else {
        _addLog('${_playerName(p)} отдыхает на Парковке (фонд пока пуст).');
      }
    } else if (tile.type == TileType.chance) {
      await _triggerChanceCard(p);
    } else if (tile.type == TileType.goToJail) {
      await SoundFX.alert();
      setState(() {
        positions.setAll(p, List.filled(1, 10));
        inJail.setAll(p, List.filled(1, true));
      });
      _addLog('${_playerName(p)} отправляется в тюрьму!');
    }

    if (p == 1) {
      _botManageProperties();
    }
    if (_totalNetWorth(0) < 0 || _totalNetWorth(1) < 0) {
      await SoundFX.alert();
      _showGameOverDialog();
      return;
    }
    if (p == 0 && money.elementAt(0) < 0) {
      setState(() => isAnimating = false);
      _addLog('Недостаточно средств! Откройте «Мои улицы», чтобы продать или заложить имущество.');
      return;
    }
    _endTurn();
  }

  Future _triggerChanceCard(int p) async {
    int cardIdx = _rng.nextInt(10);
    String title = 'Карточка «ШАНС»';
    String description = '';
    bool isPositive = true;
    int? moveToIndex;
    bool passStartBonus = false;
    switch (cardIdx) {
      case 0:
        description = 'Отправляйтесь на поле «СТАРТ» и получите +200!';
        moveToIndex = 0;
        passStartBonus = true;
        break;
      case 1:
        description = 'Поездка на «Арбат»! Если улица свободна — можете её купить, если занята — заплатите аренду.';
        moveToIndex = 39;
        passStartBonus = true;
        break;
      case 2:
        description = 'Отправляйтесь на «Тверскую ул.». Если пройдёте через «СТАРТ», получите +200.';
        moveToIndex = 21;
        passStartBonus = true;
        break;
      case 3:
        description = 'Дорожные работы: вернитесь на 3 клетки назад!';
        moveToIndex = (positions.elementAt(p) - 3 + 40) % 40;
        passStartBonus = false;
        isPositive = false;
        break;
      case 4:
        int housesCount = 0;
        int hotelsCount = 0;
        for (var t in board.where((t) => t.owner == p)) {
          if (t.houses == 5) {
            hotelsCount++;
          } else {
            housesCount += t.houses;
          }
        }
        int repairCost = housesCount * 25 + hotelsCount * 100;
        if (repairCost > 0) {
          description = 'Капитальный ремонт недвижимости: заплатите по 25 за каждый дом ($housesCount шт.) и по 100 за отель ($hotelsCount шт.). Итого: -$repairCost.';
          setState(() {
            money.setAll(p, List.filled(1, money.elementAt(p) - repairCost));
            freeParkingPot += repairCost;
          });

          isPositive = false;
        } else {
          description = 'Капитальный ремонт недвижимости: у вас нет домов и отелей, платить ничего не нужно!';
        }
        break;
      case 5:
        description = 'Банк выплачивает вам дивиденды по акциям: +150.';
        setState(() => money.setAll(p, List.filled(1, money.elementAt(p) + 150)));
        break;
      case 6:
        description = 'Вы выиграли городской конкурс благоустройства! Получите приз +100.';
        setState(() => money.setAll(p, List.filled(1, money.elementAt(p) + 100)));
        break;
      case 7:
        description = 'Штраф за нарушение правил парковки: заплатите -75.';
        setState(() {
          money.setAll(p, List.filled(1, money.elementAt(p) - 75));
          freeParkingPot += 75;
        });
        isPositive = false;
        break;
      case 8:
        description = 'Оплата медицинских услуг: заплатите -100.';
        setState(() {
          money.setAll(p, List.filled(1, money.elementAt(p) - 100));
          freeParkingPot += 100;
        });
        isPositive = false;
        break;
      case 9:
        description = 'Арест за финансовые махинации! Вы отправляетесь прямо в Тюрьму без прохождения Старта.';
        isPositive = false;
        break;
    }
    if (isPositive) {
      await SoundFX.action();
    } else {
      await SoundFX.alert();
    }
    _addLog('Шанс (${_playerName(p)}): $description');
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.blueGrey.shade900,
        title: Row(
          children: List.of([
            const Icon(Icons.help_outline_rounded, color: Colors.orangeAccent, size: 28),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(color: Colors.orangeAccent, fontSize: 18)),
          ]),
        ),
        content: Text(
          'Игрок: ${_playerName(p)}\n\n$description',
          style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.3),
        ),
        actions: List.of([
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800, foregroundColor: Colors.white),
            child: const Text('Принять'),
          ),
        ]),
      ),
    );
    if (cardIdx == 9) {
      setState(() {
        positions.setAll(p, List.filled(1, 10));
        inJail.setAll(p, List.filled(1, true));
      });
      return;
    }
    if (moveToIndex != null) {
      int oldPos = positions.elementAt(p);
      setState(() {
        if (passStartBonus && moveToIndex! <= oldPos && moveToIndex != oldPos) {
          money.setAll(p, List.filled(1, money.elementAt(p) + 200));
          _addLog('${_playerName(p)} получает +200 за прохождение Старта!');
        }
        positions.setAll(p, List.filled(1, moveToIndex!));
      });
      if (moveToIndex != 0) {
        await _handleTile(p, board.elementAt(moveToIndex));
      }
    }
  }
  Future _runAuctionDialog(BoardTile tile) async {
    int currentBid = (tile.price * 0.5).round();
    int? highestBidder;
    bool playerPassed = false;
    bool botPassed = false;

    int botReserve = difficulty == BotDifficulty.easy ? 180 : 120;
    double botMultiplier = difficulty == BotDifficulty.easy ? 0.8 : 0.95;
    int botMaxBid = (tile.price * botMultiplier).round();
    if (_wouldCompleteMonopoly(1, tile, null)) {
      botMaxBid = (tile.price * 1.25).round();
    }
    if (botMaxBid > money.elementAt(1) - botReserve) {
      botMaxBid = money.elementAt(1) - botReserve;
    }
    if (botMaxBid < currentBid) {
      botPassed = true; // Бот сразу пасует, если стартовая цена выше его лимита
    }

    String statusText = botPassed
        ? 'Стартовая цена: $currentBid. Компьютер отказался от торгов — вы можете забрать улицу по минимальной цене!'
        : 'Стартовая цена аукциона: $currentBid. Сделайте ставку или спасуйте.';

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          void makePlayerBid(int increment) {
            int nextBid = highestBidder == null ? currentBid : currentBid + increment;
            if (nextBid > money.elementAt(0)) return;
            SoundFX.step();
            currentBid = nextBid;
            highestBidder = 0;

            if (!botPassed) {
              int botNextBid = currentBid + 10;
              if (botNextBid <= botMaxBid) {
                currentBid = botNextBid;
                highestBidder = 1;
                statusText = 'Компьютер перебил ставку! Текущая цена: $currentBid (лидер: Компьютер).';
              } else {
                botPassed = true;
                statusText = 'Компьютер спасовал! Ваша ставка $currentBid побеждает.';
              }
            } else {
              statusText = 'Ваша ставка: $currentBid.';
            }
            setDialogState(() {});
          }

          void playerPass() {
            SoundFX.alert();
            playerPassed = true;
            if (highestBidder == null && !botPassed && botMaxBid >= currentBid) {
              highestBidder = 1;
              botPassed = true;
              statusText = 'Вы спасовали. Компьютер забирает улицу по стартовой цене $currentBid!';
            } else if (highestBidder == 1) {
              botPassed = true;
              statusText = 'Вы спасовали. Победил Компьютер со ставкой $currentBid!';
            } else {
              botPassed = true;
              statusText = 'Оба игрока спасовали. Улица остаётся в банке.';
            }
            setDialogState(() {});
          }

          bool auctionFinished = playerPassed || (botPassed && highestBidder == 0);

          return AlertDialog(
            backgroundColor: Colors.blueGrey.shade900,
            title: Row(
              children: List.of([
                const Icon(Icons.gavel_rounded, color: Colors.amberAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Аукцион: ${tile.name}', style: const TextStyle(color: Colors.white, fontSize: 18)),
                ),
              ]),
            ),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.of([
                  Text('Номинал: ${tile.price} | Базовая аренда: ${tile.baseRent}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade800,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      children: List.of([
                        Text(
                          highestBidder == null ? 'Стартовая цена: $currentBid' : 'Текущая ставка: $currentBid',
                          style: const TextStyle(color: Colors.amberAccent, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          highestBidder == null
                              ? 'Ставок пока нет'
                              : 'Лидирует: ${_playerName(highestBidder!)}',
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(statusText, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
              ),
            ),
            actions: auctionFinished
                ? List.of([
                    ElevatedButton(
                      onPressed: () {
                        if (highestBidder != null) {
                          SoundFX.action();
                          setState(() {
                            tile.owner = highestBidder;
                            money.setAll(highestBidder!, List.filled(1, money.elementAt(highestBidder!) - currentBid));
                          });
                          _addLog('Аукцион: ${_playerName(highestBidder!)} выиграл «${tile.name}» за $currentBid.');
                        } else {
                          _addLog('Аукцион по «${tile.name}» не состоялся — никто не сделал ставку.');
                        }
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade600, foregroundColor: Colors.white),
                      child: const Text('Завершить аукцион'),
                    ),
                  ])
                : List.of([
                    TextButton(
                      onPressed: playerPass,
                      child: const Text('Пас', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      onPressed: money.elementAt(0) >= (highestBidder == null ? currentBid : currentBid + 10)
                          ? () => makePlayerBid(10)
                          : null,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade700, foregroundColor: Colors.white),
                      child: Text(highestBidder == null ? 'Ставка $currentBid' : '+10 (${currentBid + 10})'),
                    ),
                  ]),
          );
        },
      ),
    );
  }

void _botManageProperties() {
while (money.elementAt(1) < 0) {
final withHouses = board.where((t) => t.owner == 1 && _canSellHouseEvenly(1, t)).toList();
if (withHouses.isNotEmpty) {
final t = withHouses.first;
setState(() {
t.houses--;
money.setAll(1, List.filled(1, money.elementAt(1) + (t.houseCost ~/ 2)));
});
_addLog('Компьютер продал филиал на «${t.name}».');
continue;
}
final unmortgaged = board.where((t) => t.owner == 1 && !t.isMortgaged && !board.any((g) => g.groupId == t.groupId && g.houses > 0)).toList();
if (unmortgaged.isNotEmpty) {
final t = unmortgaged.first;
setState(() {
t.isMortgaged = true;
money.setAll(1, List.filled(1, money.elementAt(1) + (t.price ~/ 2)));
});
_addLog('Компьютер заложил «${t.name}».');
continue;
}
break;
}
for (var t in board.where((t) => t.owner == 1 && t.canBuildHouses && !t.isMortgaged && t.houses < 5)) {
if (_hasMonopoly(1, t.groupId) && _canBuildEvenly(1, t) && money.elementAt(1) >= t.houseCost + 250) {
SoundFX.action();
setState(() {
t.houses++;
money.setAll(1, List.filled(1, money.elementAt(1) - t.houseCost));
});
_addLog('Компьютер построил ${t.houses == 5 ? "ОТЕЛЬ" : "дом"} на «${t.name}»!');
break;
}
}
}
void _endTurn() {
setState(() {
isAnimating = false;
currentPlayer = 1 - currentPlayer;
_saveGame();
});
if (currentPlayer == 1) {
Future.delayed(const Duration(milliseconds: 700), _takeTurn);
}
}
Future _askBuyDialog(BoardTile tile) async {
return await showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) => AlertDialog(
title: Text('Купить ${tile.name}?'),
content: Text(
'Цена: ${tile.price}\nБазовая аренда: ${tile.baseRent}\n'
'${tile.canBuildHouses ? "Цена дома: ${tile.houseCost}\n" : ""}'
'Ваш баланс: ${money.elementAt(0)}\n\n'
'(При нажатии «Пропустить» улица уйдёт на аукцион)',
),
actions: List.of([
TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Пропустить (Аукцион)')),
ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Купить')),
]),
),
) ??
false;
}
void _showTileInfo(BoardTile tile) {
if (tile.type != TileType.property) return;
SoundFX.step();
String ownerText = tile.owner == null ? 'Свободна' : (tile.owner == 0 ? 'Вы' : 'Компьютер');
int currentRent = tile.owner == null ? tile.baseRent : _calculateRent(tile);
showDialog(
context: context,
builder: (ctx) => AlertDialog(
title: Row(
children: List.of([
Container(width: 18, height: 18, color: tile.color),
const SizedBox(width: 10),
Expanded(child: Text(tile.name)),
]),
),
content: Text(
'Цена покупки: ${tile.price}\n'
'Текущая аренда: $currentRent\n'
'${tile.canBuildHouses ? "Стоимость филиала: ${tile.houseCost}\nФилиалов: ${tile.houses == 5 ? "Отель" : "${tile.houses} шт."}\n" : ""}'
'Статус: ${tile.isMortgaged ? "Заложена" : "Активна"}\n'
'Владелец: $ownerText',
),
actions: List.of([
TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Закрыть')),
]),
),
);
}
void _openTradeDialog() {
final myAvailable = board.where((t) => t.owner == 0 && t.houses == 0).toList();
final botAvailable = board.where((t) => t.owner == 1 && t.houses == 0).toList();
BoardTile? selectedMyTile = myAvailable.isNotEmpty ? myAvailable.first : null;
BoardTile? selectedBotTile = botAvailable.isNotEmpty ? botAvailable.first : null;
int cashOffer = 0;
String statusMessage = 'Выберите улицы для обмена и размер доплаты.';
showDialog(
context: context,
builder: (ctx) => StatefulBuilder(
builder: (context, setDialogState) {
int myOfferValue =
(selectedMyTile != null ? (selectedMyTile!.isMortgaged ? selectedMyTile!.price ~/ 2 : selectedMyTile!.price) : 0) +
cashOffer;
int botWantedValue = selectedBotTile != null
? (selectedBotTile!.isMortgaged ? selectedBotTile!.price ~/ 2 : selectedBotTile!.price)
: 0;
if (selectedBotTile != null && _wouldCompleteMonopoly(0, selectedBotTile!, selectedMyTile)) {
botWantedValue = (botWantedValue * 1.45).round();
}
if (selectedMyTile != null && _wouldCompleteMonopoly(1, selectedMyTile!, selectedBotTile)) {
myOfferValue = (myOfferValue * 1.35).round();
}
if (selectedBotTile != null && _hasMonopoly(1, selectedBotTile!.groupId)) {
botWantedValue = (botWantedValue * 2.5).round();
}
return AlertDialog(
backgroundColor: Colors.blueGrey.shade900,
title: const Text('Сделка с компьютером', style: TextStyle(color: Colors.white, fontSize: 18)),
content: SizedBox(
width: 500,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.stretch,
children: List.of([
const Text('Вы отдаёте улицу:', style: TextStyle(color: playerColor, fontWeight: FontWeight.bold, fontSize: 13)),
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
items: List.of([
const DropdownMenuItem<BoardTile?>(value: null, child: Text('— Без улицы (только деньги) —')),
...myAvailable.map(
(t) => DropdownMenuItem<BoardTile?>(
value: t,
child: Text('${t.name} (Цена: ${t.price}${t.isMortgaged ? ", залог" : ""})'),
),
),
]),
onChanged: (val) => setDialogState(() => selectedMyTile = val),
),
const SizedBox(height: 14),
const Text(
'Вы хотите получить улицу компьютера:',
style: TextStyle(color: botColor, fontWeight: FontWeight.bold, fontSize: 13),
),
const SizedBox(height: 6),
DropdownButtonFormField<BoardTile?>(
initialValue: selectedBotTile,
dropdownColor: Colors.blueGrey.shade800,
style: const TextStyle(color: Colors.white),
decoration: InputDecoration(
filled: true,
fillColor: Colors.blueGrey.shade800,
border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
),
items: List.of([
const DropdownMenuItem<BoardTile?>(value: null, child: Text('— Без улицы (продать свою за деньги) —')),
...botAvailable.map(
(t) => DropdownMenuItem<BoardTile?>(
value: t,
child: Text('${t.name} (Цена: ${t.price}${t.isMortgaged ? ", залог" : ""})'),
),
),
]),
onChanged: (val) => setDialogState(() => selectedBotTile = val),
),
const SizedBox(height: 16),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: List.of([
Text(
cashOffer >= 0 ? 'Ваша доплата: +$cashOffer' : 'Запрос денег от бота: ${cashOffer.abs()}',
style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 14),
),
Row(
children: List.of([
IconButton(
onPressed: () => setDialogState(() => cashOffer -= 50),
icon: const Icon(Icons.remove_circle_outline, color: Colors.white70),
),
IconButton(
onPressed: () => setDialogState(() => cashOffer += 50),
icon: const Icon(Icons.add_circle_outline, color: Colors.white70),
),
]),
),
]),
),
const SizedBox(height: 10),
Container(
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(8),
),
child: Text(statusMessage, style: const TextStyle(color: Colors.white70, fontSize: 13)),
),
]),
),
),
actions: List.of([
TextButton(
onPressed: () => Navigator.pop(ctx),
child: const Text('Отмена', style: TextStyle(color: Colors.white70)),
),
ElevatedButton.icon(
onPressed: (selectedMyTile == null && selectedBotTile == null)
? null
: () {
if (cashOffer > money.elementAt(0)) {
SoundFX.alert();
setDialogState(() => statusMessage = 'У вас недостаточно денег для такой доплаты.');
return;
}
if (cashOffer < 0 && cashOffer.abs() > money.elementAt(1)) {
SoundFX.alert();
setDialogState(() => statusMessage = 'У компьютера нет столько наличных (у него ${money.elementAt(1)}).');
return;
}
if (myOfferValue >= botWantedValue) {
SoundFX.action();
setState(() {
if (selectedMyTile != null) selectedMyTile!.owner = 1;
if (selectedBotTile != null) selectedBotTile!.owner = 0;
money.setAll(0, List.filled(1, money.elementAt(0) - cashOffer));
money.setAll(1, List.filled(1, money.elementAt(1) + cashOffer));
});
_addLog(
'Сделка заключена! Обмен: ${selectedMyTile?.name ?? "деньги"} ↔ ${selectedBotTile?.name ?? "деньги"}.',
);
Navigator.pop(ctx);
} else {
SoundFX.alert();
int diff = botWantedValue - myOfferValue;
setDialogState(() {
statusMessage =
'Компьютер отклонил сделку: предложение невыгодно (увеличьте доплату примерно на $diff).';
});
}
},
icon: const Icon(Icons.handshake),
label: const Text('Предложить сделку'),
style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade600, foregroundColor: Colors.white),
),
]),
);
},
),
);
}
void _openMyPropertiesSheet() {
SoundFX.step();
showDialog(
context: context,
builder: (ctx) => StatefulBuilder(
builder: (context, setDialogState) {
final myProps = board.where((t) => t.owner == 0).toList();
return AlertDialog(
backgroundColor: Colors.blueGrey.shade900,
title: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: List.of([
const Text('Мои улицы и филиалы', style: TextStyle(color: Colors.white, fontSize: 18)),
Text(
'Баланс: ${money.elementAt(0)}',
style: TextStyle(
color: money.elementAt(0) < 0 ? Colors.redAccent : playerColor,
fontWeight: FontWeight.bold,
fontSize: 16,
),
),
]),
),
content: SizedBox(
width: 560,
height: 440,
child: myProps.isEmpty
? const Center(child: Text('У вас пока нет купленных улиц.', style: TextStyle(color: Colors.white70)))
: ListView.builder(
itemCount: myProps.length,
itemBuilder: (context, idx) {
final tile = myProps.elementAt(idx);

                      final hasMono = _hasMonopoly(0, tile.groupId);
                      final canBuild = tile.canBuildHouses &&
                          hasMono &&
                          _canBuildEvenly(0, tile) &&
                          money.elementAt(0) >= tile.houseCost;
                      final canSellHouse = tile.canBuildHouses && _canSellHouseEvenly(0, tile);
                      final groupHasHouses = tile.groupId.isNotEmpty &&
                          board.any((t) => t.groupId == tile.groupId && t.houses > 0);
                      final canMortgage = !tile.isMortgaged && !groupHasHouses;
                      final redeemCost = (tile.price * 0.55).round();
                      final canRedeem = tile.isMortgaged && money.elementAt(0) >= redeemCost;
                      final sellPrice = (tile.price * 0.5).round();
                      final canSellTile = !tile.isMortgaged && tile.houses == 0 && !groupHasHouses;
return Card(
color: Colors.blueGrey.shade800,
margin: const EdgeInsets.symmetric(vertical: 5),
child: Padding(
padding: const EdgeInsets.all(10),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: List.of([
Row(
children: List.of([
Container(
width: 16,
height: 16,
decoration: BoxDecoration(color: tile.color, borderRadius: BorderRadius.circular(3)),
),
const SizedBox(width: 8),
Expanded(
child: Text(
'${tile.name} ${tile.isMortgaged ? "[ЗАЛОЖЕНА]" : ""}',
style: TextStyle(
color: tile.isMortgaged ? Colors.orangeAccent : Colors.white,
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
),
Text(
'Аренда: ${_calculateRent(tile)}',
style: const TextStyle(color: Colors.white70, fontSize: 13),
),
]),
),
const SizedBox(height: 6),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: List.of([
Expanded(
child: Text(
tile.canBuildHouses
? (hasMono
? 'Монополия! Филиалов: ${tile.houses == 5 ? "Отель" : "${tile.houses}/4"}'
: 'Соберите весь цвет для домов')
: 'Спец. объект',
style: TextStyle(
color: hasMono ? Colors.greenAccent : Colors.white54,
fontSize: 12,
),
),
),
Wrap(
spacing: 6,
runSpacing: 4,
children: List.of([
if (tile.canBuildHouses && hasMono && !tile.isMortgaged && tile.houses < 5)
ElevatedButton(
onPressed: canBuild
? () {
SoundFX.action();
setState(() {
tile.houses++;
money.setAll(0, List.filled(1, money.elementAt(0) - tile.houseCost));
});
setDialogState(() {});
_addLog(
'Вы построили ${tile.houses == 5 ? "ОТЕЛЬ" : "дом"} на «${tile.name}».');
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.green.shade700,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text(
tile.houses == 4 ? 'Отель (-${tile.houseCost})' : '+Дом (-${tile.houseCost})',
style: const TextStyle(fontSize: 12),
),
),
if (canSellHouse)
OutlinedButton(
onPressed: () {
SoundFX.step();
setState(() {
tile.houses--;
money.setAll(0, List.filled(1, money.elementAt(0) + (tile.houseCost ~/ 2)));
});
setDialogState(() {});
_addLog('Вы продали филиал на «${tile.name}» (+${tile.houseCost ~/ 2}).');
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.amberAccent,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('-Дом (+${tile.houseCost ~/ 2})', style: const TextStyle(fontSize: 12)),
),
if (canMortgage)
OutlinedButton(
onPressed: () {
SoundFX.step();
setState(() {
tile.isMortgaged = true;
money.setAll(0, List.filled(1, money.elementAt(0) + (tile.price ~/ 2)));
});
setDialogState(() {});
_addLog('Вы заложили «${tile.name}» (+${tile.price ~/ 2}).');
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.orangeAccent,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('Заложить (+${tile.price ~/ 2})', style: const TextStyle(fontSize: 12)),
),
if (tile.isMortgaged)
ElevatedButton(
onPressed: canRedeem
? () {
SoundFX.action();
setState(() {
tile.isMortgaged = false;
money.setAll(0, List.filled(1, money.elementAt(0) - redeemCost));
});
setDialogState(() {});
_addLog('Вы выкупили «${tile.name}» за $redeemCost.');
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('Выкупить (-$redeemCost)', style: const TextStyle(fontSize: 12)),
),
if (canSellTile)
OutlinedButton(
onPressed: () {
SoundFX.alert();
setState(() {
tile.owner = null;
tile.isMortgaged = false;
money.setAll(0, List.filled(1, money.elementAt(0) + sellPrice));
});
setDialogState(() {});
_addLog(
'Вы продали «${tile.name}» в банк за +$sellPrice. Улица снова свободна!');
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.redAccent,
side: const BorderSide(color: Colors.redAccent),
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('Продать в банк (+$sellPrice)', style: const TextStyle(fontSize: 12)),
),
]),
),
]),
),
]),
),
),
);
},
),
),
actions: List.of([
ElevatedButton(
onPressed: () {
Navigator.pop(ctx);
if (currentPlayer == 0 && money.elementAt(0) >= 0 && !isAnimating) {
setState(() {});
}
},
child: const Text('Готово'),
),
]),
);
},
),
);
}
void _showGameOverDialog() {
String winner = _totalNetWorth(0) >= 0 ? 'Вы победили!' : 'Победил Компьютер!';
showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) => AlertDialog(
title: const Text('Игра окончена'),
content: Text(winner),
actions: List.of([
ElevatedButton(
onPressed: () {
Navigator.pop(ctx);
setState(() {
positions = List.filled(2, 0);
money = List.filled(2, 1500);
inJail = List.filled(2, false);
currentPlayer = 0;
isAnimating = false;
logs = List.of(['Новая игра начата! Ваш ход.']);
_initBoard();
});
},
child: const Text('Сыграть еще'),
)
]),
),
);
}
int? _gridIndexToBoardIndex(int row, int col) {
if (row == 10) return 10 - col;
if (col == 0) return 10 + (10 - row);
if (row == 0) return 20 + col;
if (col == 10) return 30 + row;
return null;
}
int _countProperties(int playerIdx) {
return board.where((t) => t.owner == playerIdx).length;
}
@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: Colors.blueGrey.shade900,
body: SafeArea(
child: Center(
child: Padding(
padding: const EdgeInsets.all(6.0),
child: AspectRatio(
aspectRatio: 4 / 3,
child: _buildBoardGrid(),
),
),
),
),
);
}
Widget _buildHousesIndicator(int houses) {
if (houses == 0) return const SizedBox.shrink();
if (houses == 5) {
return Container(
padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
decoration: BoxDecoration(
color: Colors.amberAccent,
borderRadius: BorderRadius.circular(3),
),
child: const Text(
'ОТЕЛЬ',
style: TextStyle(fontSize: 7, fontWeight: FontWeight.w900, color: Colors.black),
),
);
}
return Row(
mainAxisAlignment: MainAxisAlignment.center,
children: List.generate(
houses,
(index) => Container(
width: 7,
height: 7,
margin: const EdgeInsets.symmetric(horizontal: 1),
decoration: BoxDecoration(
color: Colors.lightGreenAccent,
border: Border.all(color: Colors.black87, width: 0.8),
borderRadius: BorderRadius.circular(1.5),
),
),
),
);
}
Widget _buildBoardGrid() {
return LayoutBuilder(
builder: (context, constraints) {
final double cellWidth = constraints.maxWidth / 11;
final double cellHeight = constraints.maxHeight / 11;
final double cellAspectRatio = cellWidth / cellHeight;
return Stack(
children: List.of([
GridView.builder(
physics: const NeverScrollableScrollPhysics(),
gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
crossAxisCount: 11,
childAspectRatio: cellAspectRatio,
),
itemCount: 121,
itemBuilder: (context, index) {
int row = index ~/ 11;
int col = index % 11;
int? bIdx = _gridIndexToBoardIndex(row, col);
if (bIdx == null) return const SizedBox.shrink();
BoardTile tile = board.elementAt(bIdx);
bool p0Here = positions.elementAt(0) == bIdx;
bool p1Here = positions.elementAt(1) == bIdx;
return GestureDetector(
onTap: () => _showTileInfo(tile),
child: Container(
margin: const EdgeInsets.all(1.5),
decoration: BoxDecoration(
color: tile.isMortgaged ? Colors.grey.shade300 : Colors.white,
borderRadius: BorderRadius.circular(4),
border: Border.all(
color: tile.owner == 0
? playerColor
: (tile.owner == 1 ? botColor : Colors.grey.shade500),
width: tile.owner != null ? 4.0 : 2.0,
),
),
child: Container(
decoration: tile.owner != null
? BoxDecoration(border: Border.all(color: Colors.black, width: 1.2))
: null,
child: Column(
children: List.of([
if (tile.type == TileType.property)
Container(
height: 14,
alignment: Alignment.center,
decoration: BoxDecoration(
color: tile.color,
borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
),
child: tile.isMortgaged
? const Text('ЗАЛОГ', style: TextStyle(fontSize: 7, color: Colors.white, fontWeight: FontWeight.bold))
: _buildHousesIndicator(tile.houses),
),
Expanded(
child: Center(
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
child: tile.imagePath != null
? Image.asset(tile.imagePath!, fit: BoxFit.contain)
: Text(
tile.name,
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 9,
fontWeight: FontWeight.w600,
letterSpacing: -0.4,
height: 1.05,
),
maxLines: 2,
overflow: TextOverflow.ellipsis,
),
),
),
),
                      if (tile.type == TileType.parking && freeParkingPot > 0)
                        Container(
                          margin: const EdgeInsets.only(bottom: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '+$freeParkingPot',
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
if (tile.price > 0 && tile.type == TileType.property)
Text(
tile.owner == null ? '${tile.price}' : 'R:${_calculateRent(tile)}',
style: TextStyle(
fontSize: 9,
fontWeight: tile.owner != null ? FontWeight.bold : FontWeight.w600,
color: Colors.black,
),
),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.of([
                          if (p0Here) _buildPlayerToken(playerColor),
                          if (p0Here && p1Here) const SizedBox(width: 4),
                          if (p1Here) _buildPlayerToken(botColor),
                        ]),
                      ),

const SizedBox(height: 1),
]),
),
),
),
);
},
),
Center(
child: FractionallySizedBox(
widthFactor: 9 / 11,
heightFactor: 9 / 11,
child: Padding(
padding: const EdgeInsets.all(8.0),
child: Stack(
children: List.of([
Center(
child: IgnorePointer(
child: Opacity(
opacity: 0.14,
child: Transform.rotate(
angle: -0.45,
child: Container(
padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
decoration: BoxDecoration(
color: Colors.red.shade800,
borderRadius: BorderRadius.circular(14),
border: Border.all(color: Colors.white, width: 3),
),
child: const Text(
'МОНОПОЛИЯ',
style: TextStyle(
color: Colors.white,
fontSize: 36,
fontWeight: FontWeight.w900,
letterSpacing: 5,
),
),
),
),
),
),
),
_buildControlPanel(),
]),
),
),
),
),
]),
);
},
);
}
Widget _buildControlPanel() {
bool inDebt = currentPlayer == 0 && money.elementAt(0) < 0;
bool canOpenProps = !isAnimating && _countProperties(0) > 0;
bool canOpenTrade = !isAnimating && currentPlayer == 0 && _countProperties(0) > 0 && _countProperties(1) > 0;
return Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.blueGrey.shade900.withValues(alpha: 0.82),
borderRadius: BorderRadius.circular(16),
border: Border.all(color: Colors.blueGrey.shade700, width: 1.5),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: List.of([
Row(
children: List.of([
Expanded(
child: _playerBadge('Вы', money.elementAt(0), _countProperties(0), playerColor, currentPlayer == 0),
),
const SizedBox(width: 8),
Expanded(
child: _playerBadge('Компьютер', money.elementAt(1), _countProperties(1), botColor, currentPlayer == 1),
),
const SizedBox(width: 4),
Column(
mainAxisSize: MainAxisSize.min,
children: List.of([
IconButton(
visualDensity: VisualDensity.compact,
onPressed: () {
setState(() => SoundFX.enabled = !SoundFX.enabled);
_saveGame();
},
tooltip: SoundFX.enabled ? 'Выключить звук' : 'Включить звук',
icon: Icon(
SoundFX.enabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
color: SoundFX.enabled ? Colors.tealAccent : Colors.white38,
size: 22,
),
),
IconButton(
visualDensity: VisualDensity.compact,
onPressed: !isAnimating ? _confirmNewGameDialog : null,
tooltip: 'Новая игра / Сложность',
icon: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 22),
),
]),
),
]),
),
const SizedBox(height: 10),
Row(
children: List.of([
_diceBox(dice1),
const SizedBox(width: 10),
_diceBox(dice2),
const SizedBox(width: 12),
Expanded(
child: ElevatedButton.icon(
onPressed: (currentPlayer == 0 && !isAnimating) ? _takeTurn : null,
icon: Icon(inDebt ? Icons.warning_amber_rounded : Icons.casino, size: 22),
label: Text(
inDebt
? 'ПОГАСИТЬ ДОЛГ'
: (currentPlayer == 0 ? 'БРОСИТЬ КУБИКИ' : 'ХОД КОМПЬЮТЕРА...'),
textAlign: TextAlign.center,
),
style: ElevatedButton.styleFrom(
backgroundColor: inDebt ? Colors.orange.shade800 : Colors.teal.shade600,
foregroundColor: Colors.white,
disabledBackgroundColor: Colors.blueGrey.shade700,
disabledForegroundColor: Colors.white54,
padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
),
),
),
]),
),
const SizedBox(height: 10),
Row(
children: List.of([
Expanded(
child: OutlinedButton.icon(

onPressed: canOpenProps ? _openMyPropertiesSheet : null,

icon: const Icon(Icons.home_work_outlined, size: 18),
label: const Text('Мои улицы'),
style: OutlinedButton.styleFrom(
foregroundColor: Colors.amberAccent,
disabledForegroundColor: Colors.white38,
side: BorderSide(
color: canOpenProps ? Colors.amberAccent.withValues(alpha: 0.7) : Colors.white24,
width: 1.5,
),
padding: const EdgeInsets.symmetric(vertical: 10),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
),
),
),
const SizedBox(width: 8),
Expanded(
child: OutlinedButton.icon(
onPressed: canOpenTrade ? _openTradeDialog : null,
icon: const Icon(Icons.handshake_outlined, size: 18),
label: const Text('Сделка'),
style: OutlinedButton.styleFrom(
foregroundColor: Colors.cyanAccent,
disabledForegroundColor: Colors.white38,
side: BorderSide(
color: canOpenTrade ? Colors.cyanAccent.withValues(alpha: 0.7) : Colors.white24,
width: 1.5,
),
padding: const EdgeInsets.symmetric(vertical: 10),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
),
),
),
]),
),
const SizedBox(height: 8),
const Text(
'Журнал событий (нажмите на клетку для справки):',
style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70),
),
Divider(height: 8, color: Colors.blueGrey.shade700),
Expanded(
child: ListView.builder(
itemCount: logs.length,
itemBuilder: (context, i) => Padding(
padding: const EdgeInsets.symmetric(vertical: 2),
child: Text(
'• ${logs.elementAt(i)}',
style: TextStyle(
fontSize: 12,
fontWeight: i == 0 ? FontWeight.w600 : FontWeight.normal,
color: i == 0 ? Colors.white : Colors.white60,
),
),
),
),
),
]),
),
);
}
Widget _playerBadge(String title, int balance, int propsCount, Color color, bool active) {
return Container(
padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
decoration: BoxDecoration(
color: active ? color.withValues(alpha: 0.25) : Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(10),
border: Border.all(color: active ? color : Colors.blueGrey.shade700, width: 2),
),
child: Column(
children: List.of([
Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color)),
const SizedBox(height: 2),
Text('$balance', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
Text('Улиц: $propsCount', style: const TextStyle(fontSize: 10, color: Colors.white60)),
]),
),
);
}
  Widget _diceBox(int val) {
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade800,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white54, width: 2),
        boxShadow: List.of(const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))]),
      ),
      child: Text('$val', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
    );
  } //
  Widget _buildPlayerToken(Color baseColor) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.85,
          colors: List.of([
            Colors.white.withValues(alpha: 0.9),
            baseColor,
            Color.lerp(baseColor, Colors.black, 0.45)!,
          ]),
          stops: const [0.0, 0.45, 1.0],
        ),
        border: Border.all(color: Colors.black87, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 4,
            offset: Offset(1.5, 2),
          ),
        ],
      ),
    );
  }
} // <-- Это самая последняя скобка файла
