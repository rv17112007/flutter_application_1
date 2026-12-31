/* 31 дек 12:41 */
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/board_tile.dart';
import 'models/game_enums.dart';
import 'models/sound_fx.dart';
import 'models/board_grid.dart';
import 'models/fireworks_overlay.dart';
import 'models/game_widgets.dart';
import 'models/setup_dialogs.dart';
import 'models/info_dialogs.dart';
import 'models/tile_and_buy_dialogs.dart';
import 'models/property_and_trade_dialogs.dart';
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MonopolyApp());
}
class MonopolyApp extends StatelessWidget {
  const MonopolyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Монополия / Monopoly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.teal,
        useMaterial3: true,
        chipTheme: const ChipThemeData(
          backgroundColor: Color(0xFF263238),
          disabledColor: Color(0xFF1C252C),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.blueGrey.shade900,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(
              color: Colors.amberAccent, // Золотая окантовка (для белой напиши Colors.white70)
              width: 2.0,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            textStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            textStyle: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: const MonopolyGameScreen(),
    );
  }
}
class MonopolyGameScreen extends StatefulWidget {
  const MonopolyGameScreen({super.key});
  @override
  State<MonopolyGameScreen> createState() => _MonopolyGameScreenState();
}
class _MonopolyGameScreenState extends State<MonopolyGameScreen> {
  final Random _rng = Random();
  final GlobalKey _boardKey = GlobalKey();
  final List<GlobalKey> _playerBadgeKeys = List.generate(4, (_) => GlobalKey());
  late List<BoardTile> board;
    static const List<Color> playerColors = [
    Color.fromARGB(255, 56, 151, 255),  // 1: Ярко-синий
    Color.fromARGB(255, 255, 213, 0),   // 2: Чистый жёлтый
    Color.fromARGB(255, 244, 67, 54),   // 3: Ярко-красный
    Color.fromARGB(255, 192, 92, 255),  // 4: Фиолетовый
  ];

  int playerCount = 2;
    List<String> playerNames = [tr('ООА', 'OOA'), tr('Бот 1', 'Bot 1')];
  List<bool> isBot = [false, true];
  List<int> positions = List.filled(2, 0);
  List<int> money = List.filled(2, 1500);
  List<List<int>> netWorthHistory = [[], [], [], []];
  List<bool> inJail = List.filled(2, false);
  List<int> jailTurns = List.filled(2, 0);
  List<bool> isBankrupt = List.filled(2, false);
  int? preparingPlayerIndex; // Фишка мигает и подпрыгивает перед стартом
  int? movingPlayerIndex;    // Фишка увеличенная в пути
  int freeParkingPot = 0;
  int currentPlayer = 0;
  int dice1 = 1;
  int dice2 = 1;
  bool isAnimating = false;
  bool awaitingDebtSettlement = false;

  bool isRollingDice = false;
  bool isGameStarted = false;
  bool isOnlineMode = false;
  String? onlineRoomCode;
  int? myOnlinePlayerIndex;
  bool isDeclinedTile = false;

  List<String> logs = [tr('Добро пожаловать в Монополию!', 'Welcome to Monopoly!')];
  static const String _saveKey = 'monopoly_saved_game_v2';
  BotDifficulty difficulty = BotDifficulty.easy;

  @override
  void initState() {
    super.initState();
    _initBoard();
    _loadSavedGame();
  }

  Color _colorOf(int idx) => playerColors[idx % playerColors.length];
    String _playerName(int idx) {
      if (isBot[idx]) {
        int botCount = 0;
        for (int i = 0; i <= idx; i++) {
          if (isBot[i]) botCount++;
        }
        return tr('Бот $botCount', 'Bot $botCount');
      }
      if (idx < playerNames.length && playerNames[idx].trim().isNotEmpty) {
        return playerNames[idx].trim();
      }
      int humanCount = 0;
      for (int i = 0; i <= idx; i++) {
        if (!isBot[i]) humanCount++;
      }
      return tr('Игрок $humanCount', 'Player $humanCount');
    }
  
    String _tokenLabelOf(int idx) {
    if (isBot[idx]) {
      int botNumber = 0;
      for (int i = 0; i <= idx; i++) {
        if (isBot[i]) botNumber++;
      }
      return tr('Б$botNumber', 'B$botNumber');
    }
    final rawName = (idx < playerNames.length ? playerNames[idx] : _playerName(idx)).trim();
    if (rawName.isEmpty) return tr('И${idx + 1}', 'P${idx + 1}');
    return rawName.length >= 3 ? rawName.substring(0, 3) : rawName;
  }

  Future<void> _saveGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'playerCount': playerCount,
        'playerNames': playerNames,
        'isBot': isBot,
        'positions': positions,
        'money': money,
        'inJail': inJail,
        'jailTurns': jailTurns,
        'isBankrupt': isBankrupt,
        'freeParkingPot': freeParkingPot,
        'currentPlayer': currentPlayer,
        'dice1': dice1,
        'dice2': dice2,
        'difficulty': difficulty.index,
        'sound': SoundFX.enabled,
        'logs': logs,
        'netWorthHistory': netWorthHistory,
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
      if (raw == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            final String? invitedRoom = Uri.base.queryParameters['room'];
            _showGameModeDialog(
              prefilledRoomCode: (invitedRoom != null && invitedRoom.isNotEmpty)
                  ? invitedRoom
                  : null,
            );
          }
        });
        return;
      }
      final data = jsonDecode(raw) as Map<String, dynamic>;
        setState(() {
        isGameStarted = true;
        playerCount = data['playerCount'] ?? 2;
        playerNames = List<String>.from(data['playerNames'] ?? [tr('Игрок 1', 'Player 1'), tr('Бот 1', 'Bot 1')]);
        isBot = List<bool>.from(data['isBot'] ?? [false, true]);
        positions = List<int>.from(data['positions']);
        money = List<int>.from(data['money']);
        inJail = List<bool>.from(data['inJail']);
        jailTurns = List<int>.from(data['jailTurns'] ?? List.filled(playerCount, 0));
        isBankrupt = List<bool>.from(data['isBankrupt'] ?? List.filled(playerCount, false));
        freeParkingPot = data['freeParkingPot'] ?? 0;
        currentPlayer = data['currentPlayer'] ?? 0;
        awaitingDebtSettlement = false;
        dice1 = data['dice1'] ?? 1;
        dice2 = data['dice2'] ?? 1;
        difficulty = BotDifficulty.values[data['difficulty'] ?? 1];
        SoundFX.enabled = data['sound'] ?? true;
        logs = List<String>.from(data['logs'] ?? [tr('Партия восстановлена!', 'Game restored!')]);
        final tilesData = data['tiles'] as List<dynamic>;
        for (int i = 0; i < board.length && i < tilesData.length; i++) {
          final item = tilesData[i] as Map<String, dynamic>;
          board[i].owner = item['owner'];
          board[i].houses = item['houses'] ?? 0;
          board[i].isMortgaged = item['isMortgaged'] ?? false;
        }
        if (data['netWorthHistory'] != null) {
          final rawHist = data['netWorthHistory'] as List<dynamic>;
          netWorthHistory = List.generate(4, (i) {
            if (i < rawHist.length) {
              return List<int>.from(rawHist[i] as List<dynamic>);
            }
            return <int>[];
          });
        } else {
          netWorthHistory = List.generate(4, (_) => <int>[]);
          _recordNetWorthSnapshot();
        }
      });
      _highlightTurnToken(currentPlayer);
      if (isBot[currentPlayer] && !isBankrupt[currentPlayer]) {
        Future.delayed(const Duration(milliseconds: 900), _takeTurn);
      }
    } catch (_) {}
  }

  Future<void> _startNewGame({
    required int count,
    required List<String> names,
    required List<bool> bots,
    required BotDifficulty chosen,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_saveKey);
    setState(() {
      isGameStarted = true;
      playerCount = count;
      playerNames = List<String>.from(names);
      isBot = List<bool>.from(bots);
      difficulty = chosen;
      positions = List.filled(count, 0);
      money = List.filled(count, 1500);
      inJail = List.filled(count, false);
      jailTurns = List.filled(count, 0);
      isBankrupt = List.filled(count, false);
      freeParkingPot = 0;
      currentPlayer = 0;
      dice1 = 1;
      dice2 = 1;
      isAnimating = false;
      isDeclinedTile = false;
      awaitingDebtSettlement = false;
      final String diffText = chosen == BotDifficulty.easy
        ? tr('Простой', 'Easy')
        : tr('Сложный', 'Hard');
      final String themeText = switch (currentBoardTheme) {
        BoardTheme.football => tr('Футбол', 'Football'),
        BoardTheme.cars => tr('Автомобили', 'Cars'),
        BoardTheme.food => tr('Продукты', 'Food'),
      };
      logs = [
        tr(
          'Новая игра (игроков - $count, уровень игры - $diffText, Тема игры - $themeText). Ходит ${names[0]}.',
          'New game (players - $count, bot difficulty - $diffText, Theme: $themeText). ${names[0]}\'s turn.',
        ),
      ];
       _initBoard();
      netWorthHistory = List.generate(4, (_) => <int>[]);
      _recordNetWorthSnapshot();
    });
    await _saveGame();
      _highlightTurnToken(0);
      if (isBot[0]) {
        Future.delayed(const Duration(milliseconds: 950), _takeTurn);
      }
  }

  void _showGameModeDialog({String? prefilledRoomCode}) {
    SetupDialogs.showGameModeDialog(
      context: context,
      prefilledRoomCode: prefilledRoomCode,
      playerNames: playerNames,
      onLanguageChanged: () => setState(() => _initBoard()),
      onSelectLocalMode: () {
        setState(() {
          isOnlineMode = false;
          onlineRoomCode = null;
          myOnlinePlayerIndex = null;
        });
        _confirmNewGameDialog();
      },
      onOnlineReady: (code, pName, isHost) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Комната $code ($pName) готова! Подключите Firebase Firestore для синхронизации устройств.',
                'Room $code ($pName) ready! Connect Firebase Firestore to sync devices.',
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmNewGameDialog({bool isInitial = false}) {
    if (isAnimating) return;
    setState(() => isGameStarted = false);
    SetupDialogs.showLocalSetupDialog(
      context: context,
      isInitial: isInitial,
      initialPlayerCount: playerCount,
      initialDifficulty: difficulty,
      playerNames: playerNames,
      isBot: isBot,
      playerColors: playerColors,
      onThemeChanged: () => setState(() => _initBoard()),
      onBack: () => _showGameModeDialog(),
      onStartGame: ({
        required int count,
        required List names,
        required List bots,
        required BotDifficulty chosen,
      }) {

        _startNewGame(
          count: count,
          names: List<String>.from(names),
          bots: List<bool>.from(bots),
         chosen: chosen,
        );
      },
    );
  }

void _initBoard() {
  board = createInitialBoard();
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
return tile.baseRent * multipliers[tile.houses];
}
int _totalNetWorth(int playerIdx) {
int total = money[playerIdx];
for (var t in board.where((t) => t.owner == playerIdx)) {
total += t.isMortgaged ? (t.price ~/ 4) : (t.price ~/ 2);
total += t.houses * (t.houseCost ~/ 2);
}
return total;
}
void _addLog(String msg) {
setState(() {
logs.insert(0, msg);
if (logs.length > 50) logs.removeLast();
});
}
  Color _logColorFor(String msg, bool isLatest) {
    final clean = msg.trim();
    if (clean.startsWith('Новая игра') || clean.startsWith('New game')) {
      return isLatest ? Colors.white : Colors.white60;
    }
    for (int i = 0; i < playerCount; i++) {
      final name = _playerName(i);
      if (clean.startsWith(name)) {
        final base = _colorOf(i);
        return isLatest ? base : base.withValues(alpha: 0.72);
      }
    }
    for (int i = 0; i < playerCount; i++) {
      final name = _playerName(i);
      if (clean.contains(name)) {
        final base = _colorOf(i);
        return isLatest ? base : base.withValues(alpha: 0.72);
      }
    }
    return isLatest ? Colors.white : Colors.white60;
  }
Future<void> _payJailFine() async {
  SoundFX.unlock();
  if (isAnimating) return;
  int p = currentPlayer;
  if (!inJail[p] || money[p] < 50) return;

  SoundFX.action();
  setState(() {
    money[p] -= 50;
    freeParkingPot += 50;
    inJail[p] = false;
    jailTurns[p] = 0;
  });
  _addLog(tr(
    '${_playerName(p)} платит штраф 50 за выход из тюрьмы (фонд Парковки: $freeParkingPot).',
    '${_playerName(p)} pays 50 fine to get out of jail (Parking pot: $freeParkingPot).',
  ));
  await _saveGame();
  await _takeTurn();
}

Future _takeTurn() async {
  isDeclinedTile = false;
  SoundFX.unlock();
  if (isAnimating) return;
  int p = currentPlayer;
  if (isBankrupt[p]) {
    _endTurn();
    return;
  }
  if (!isBot[p] && money[p] < 0) {
    _openMyPropertiesSheet(p);
    return;
  }
    if (awaitingDebtSettlement) {
      setState(() => awaitingDebtSettlement = false);
      _endTurn();
      return;
    }

  final bool isHard = difficulty == BotDifficulty.hard;

  if (inJail[p] && !isHard) {
    setState(() => isAnimating = true);
    _addLog(tr(
      '${_playerName(p)} пропускает ход в тюрьме.',
      '${_playerName(p)} skips a turn in jail.',
    ));
    setState(() {
      inJail[p] = false;
      jailTurns[p] = 0;
    });
    await _saveGame();
    SoundFX.alert();
    await Future.delayed(const Duration(milliseconds: 900));
    _endTurn();
    return;
  }

  if (inJail[p] && isHard && isBot[p] && money[p] >= 250) {
    setState(() {
      money[p] -= 50;
      freeParkingPot += 50;
      inJail[p] = false;
      jailTurns[p] = 0;
    });
    _addLog(tr(
      '${_playerName(p)} платит штраф 50 и выходит из тюрьмы (фонд Парковки: $freeParkingPot).',
      '${_playerName(p)} pays 50 fine to leave jail (Parking pot: $freeParkingPot).',
    ));
    SoundFX.action();
    await Future.delayed(const Duration(milliseconds: 400));
  }

  setState(() => isAnimating = true);
  try {
    final bool wasInJail = inJail[p];

    SoundFX.unlock();
    SoundFX.diceRoll();
    setState(() => isRollingDice = true);

    final rollDelays = List.of([55, 65, 80, 105, 145, 190]);
    for (final ms in rollDelays) {
      await Future.delayed(Duration(milliseconds: ms));
      if (!mounted) return;
      setState(() {
        dice1 = _rng.nextInt(6) + 1;
        dice2 = _rng.nextInt(6) + 1;
      });
    }

    int d1 = _rng.nextInt(6) + 1;
    int d2 = _rng.nextInt(6) + 1;
    setState(() {
      dice1 = d1;
      dice2 = d2;
      isRollingDice = false;
    });
    await Future.delayed(const Duration(milliseconds: 280));

    int steps = d1 + d2;
    _addLog(tr(
      '${_playerName(p)} выбрасывает $d1 + $d2 = $steps',
      '${_playerName(p)} rolls $d1 + $d2 = $steps',
    ));

  if (wasInJail && isHard) {
    if (d1 == d2) {
      setState(() {
        inJail[p] = false;
        jailTurns[p] = 0;
      });
      _addLog(tr(
        'ДУБЛЬ! ${_playerName(p)} выходит из тюрьмы бесплатно!',
        'DOUBLES! ${_playerName(p)} gets out of jail for free!',
      ));
      SoundFX.action();
    } else {
      final int attempt = jailTurns[p] + 1;
      if (attempt < 3) {
        SoundFX.alert();
        setState(() => jailTurns[p] = attempt);
        _addLog(tr(
          'Дубль не выпал (попытка $attempt из 3). ${_playerName(p)} остаётся в тюрьме.',
          'No doubles (attempt $attempt of 3). ${_playerName(p)} stays in jail.',
        ));
        await Future.delayed(const Duration(milliseconds: 700));
        _endTurn();
        return;
      } else {
        SoundFX.alert();
        if (money[p] < 50) {
          _autoLiquidateForDebt(p, 50);
        }
        setState(() {
          money[p] -= 50;
          freeParkingPot += 50;
          inJail[p] = false;
          jailTurns[p] = 0;
        });
        _addLog(tr(
          '3-я попытка без дубля: ${_playerName(p)} платит обязательный штраф 50 и выходит (фонд Парковки: $freeParkingPot).',
          '3rd attempt without doubles: ${_playerName(p)} pays mandatory 50 fine and leaves jail (Parking pot: $freeParkingPot).',
        ));
      }
    }
  }
  for (int b = 0; b < 3; b++) {
    setState(() => preparingPlayerIndex = p);
    await Future.delayed(const Duration(milliseconds: 110));
    setState(() => preparingPlayerIndex = null);
    await Future.delayed(const Duration(milliseconds: 90));
  }
  // 1) В методе _takeTurn() замените цикл шагов (около 370-й строки):
  // 2) В методе _triggerChanceCard() замените цикл шагов по карточке Шанс:
  setState(() => movingPlayerIndex = p);
  await Future.delayed(const Duration(milliseconds: 150));
  for (int i = 0; i < steps; i++) {
    await Future.delayed(const Duration(milliseconds: 300));
    SoundFX.step();
    final int nextPos = (positions[p] + 1) % 40;
    setState(() {
      positions[p] = nextPos;
      if (nextPos == 0) {
        money[p] += 200;
        _addLog(tr(
          '${_playerName(p)} проходит СТАРТ и получает +200!',
          '${_playerName(p)} passes GO and collects +200!',
        ));
      }
    });
    if (nextPos == 0) {
      await Future.delayed(const Duration(milliseconds: 180));
      SoundFX.coinBonus();
      await Future.delayed(const Duration(milliseconds: 350));
    }
  }
    await Future.delayed(const Duration(milliseconds: 220));
    setState(() => movingPlayerIndex = null);
    await _handleTile(p, board[positions[p]]);
  } catch (e) {
    if (mounted) {
      setState(() {
        _addLog('Ошибка хода: $e');
        isAnimating = false;
        isRollingDice = false;
        movingPlayerIndex = null;
        preparingPlayerIndex = null;
      });
    }
  }
}

  Future<void> _sendPlayerToJail(int p, {String? customLog}) async {
    if (!mounted) return;
    final startCoords = BoardGridWidget.coordsForIndex(positions[p]);
    final endCoords = BoardGridWidget.coordsForIndex(11);

    // Скрываем обычную фишку на время полёта
    setState(() => movingPlayerIndex = -1);

    await TokenFlyAnimator.flyToTile(
      context: context,
      boardKey: _boardKey,
      gridCols: BoardGridWidget.gridCols,
      gridRows: BoardGridWidget.gridRows,
      startRow: startCoords.row,
      startCol: startCoords.col,
      endRow: endCoords.row,
      endCol: endCoords.col,
      baseColor: _colorOf(p),
      label: _tokenLabelOf(p),
    );

    if (!mounted) return;
    setState(() {
      movingPlayerIndex = null;
      positions[p] = 11;
      inJail[p] = true;
      jailTurns[p] = 0;
    });
    if (customLog != null) {
      _addLog(customLog);
    }
  }

Future _handleTile(int p, BoardTile tile, {bool fromChance = false}) async {
if (tile.type == TileType.property) {
if (tile.owner == null) {
bool bought = false;
int reserve = difficulty == BotDifficulty.easy ? 320 : 160;
if (!isBot[p] && money[p] >= tile.price) {
bool buy = await _askBuyDialog(p, tile);
if (buy) {
  SoundFX.action();
setState(() {
money[p] -= tile.price;
tile.owner = p;
});
await _animateCrestToPlayer(p, tile);
      _addLog(tr(
        '${_playerName(p)} покупает «${tile.name}» за ${tile.price}.',
        '${_playerName(p)} buys "${tile.name}" for ${tile.price}.',
      ));
_celebrateMonopolyIfCompleted(p, tile);
bought = true;
}} else if (isBot[p]) {
  final bool hasSameGroup = tile.groupId.isNotEmpty &&
      board.any((t) => t != tile && t.groupId == tile.groupId && t.owner == p);
  final bool shouldBuy = difficulty == BotDifficulty.easy
      ? (money[p] >= tile.price && (hasSameGroup || _rng.nextInt(2) == 1))
      : (hasSameGroup ? money[p] >= tile.price : money[p] >= tile.price + reserve);
  if (shouldBuy) {
    SoundFX.action();
    setState(() {
      money[p] -= tile.price;
      tile.owner = p;
    });
    await _animateCrestToPlayer(p, tile);
    _addLog(tr(
      '${_playerName(p)} купил «${tile.name}» за ${tile.price}.',
      '${_playerName(p)} bought "${tile.name}" for ${tile.price}.',
    ));
    _celebrateMonopolyIfCompleted(p, tile);
    bought = true;
  }
}
int startBid = (tile.price * 0.5).round();
int botReserve = difficulty == BotDifficulty.easy ? 180 : 120;
bool anyoneCanBid = false;
for (int i = 0; i < playerCount; i++) {
if (isBankrupt[i]) continue;
int minNeeded = isBot[i] ? startBid + botReserve : startBid;
if (money[i] >= minNeeded) {
anyoneCanBid = true;
break;
}
}
  if (!bought && difficulty == BotDifficulty.hard && anyoneCanBid) {
    _addLog(tr(
      'Отказ от покупки «${tile.name}» — начинается аукцион!',
      'Skipped buying "${tile.name}" — auction starts!',
    ));
    await _runAuctionDialog(tile, p);
  } else if (!bought && difficulty == BotDifficulty.hard) {
    _addLog(tr(
      'У игроков недостаточно средств для аукциона за «${tile.name}».',
      'Players do not have enough funds to auction "${tile.name}".',
    ));
  } else if (!bought) {
    setState(() => isDeclinedTile = true);
    SoundFX.step();
    if (money[p] < tile.price) {
      _addLog(tr(
        'У ${_playerName(p)} у игрока нет денег на покупку «${tile.name}» (нужно ${tile.price}).',
        '${_playerName(p)} Playerhas no money to buy "${tile.name}" (needs ${tile.price}).',
      ));
    } else {
      _addLog(tr(
        '${_playerName(p)} отказывается от покупки «${tile.name}».',
        '${_playerName(p)} declines buying "${tile.name}".',
      ));
    }
    await Future.delayed(const Duration(milliseconds: 450));
  }
      } else if (tile.owner == p) {
        _addLog(tr(
          '${_playerName(p)}: вы на своём поле «${tile.name}», расслабьтесь!',
          '${_playerName(p)}: you are on your own property "${tile.name}", relax!',
        ));
      } else if (tile.owner != p && !tile.isMortgaged) {

      int rent = _calculateRent(tile);
      int owner = tile.owner!;
      SoundFX.coinBonus();
      await _animateMoneyTransfer(p, owner, rent);
      setState(() {
        money[p] -= rent;
        money[owner] += rent;
      });
      _addLog(tr(
        '${_playerName(p)} платит аренду $rent игроку ${_playerName(owner)} за «${tile.name}».',
        '${_playerName(p)} pays $rent rent to ${_playerName(owner)} for "${tile.name}".',
      ));
    }
} else if (tile.type == TileType.tax) {
SoundFX.alert();
setState(() {
money[p] -= tile.price;
freeParkingPot += tile.price;
});
    _addLog(tr(
      '${_playerName(p)} платит налог ${tile.price} (фонд Парковки: $freeParkingPot).',
      '${_playerName(p)} pays ${tile.price} tax (Parking pot: $freeParkingPot).',
    ));
} else if (tile.type == TileType.parking) {
if (freeParkingPot > 0) {
SoundFX.action();
int won = freeParkingPot;
setState(() {
money[p] += won;
freeParkingPot = 0;
});
      _addLog(tr(
        'Джекпот! ${_playerName(p)} забирает призовой фонд Парковки: +$won!',
        'Jackpot! ${_playerName(p)} wins the Parking pot: +$won!',
      ));
} else {
      _addLog(tr(
        '${_playerName(p)} отдыхает на Парковке (фонд пока пуст).',
        '${_playerName(p)} rests at Parking (pot is currently empty).',
      ));
}
} else if (tile.type == TileType.chance) {
  final bool alreadyHandled = await _triggerChanceCard(p);
  if (alreadyHandled) return;
} else if (tile.type == TileType.goToJail) {
  SoundFX.alert();
  await _sendPlayerToJail(
    p,
    customLog: tr(
      '${_playerName(p)} отправляется в тюрьму!',
      '${_playerName(p)} goes to jail!',
    ),
  );
  } else if (tile.type == TileType.start) {
    if (!fromChance) {
      SoundFX.coinBonus();
      setState(() {
        money[p] += 25;
      });
      _addLog(tr(
        'Точная остановка на поле «СТАРТ»: ${_playerName(p)} получает дополнительный бонус +25',
        'Exact landing on "GO": ${_playerName(p)} gets an extra +25 bonus',
      ));
    }
  }if (isBot[p]) {
_botManageProperties(p);
}
if (_totalNetWorth(p) < 0) {
SoundFX.alert();
setState(() {
isBankrupt[p] = true;
for (var t in board.where((t) => t.owner == p)) {
t.owner = null;
t.houses = 0;
t.isMortgaged = false;
}
});
  _addLog(tr(
    'БАНКРОТСТВО! ${_playerName(p)} выбывает из игры, улицы возвращены в банк.',
    'BANKRUPTCY! ${_playerName(p)} is out of the game, properties returned to bank.',
  ));

final alive = [for (int i = 0; i < playerCount; i++) if (!isBankrupt[i]) i];
if (alive.length <= 1) {
_showGameOverDialog(alive.isNotEmpty ? alive.first : 0);
return;
}
} else if (!isBot[p] && money[p] < 0) {
    setState(() {
      isAnimating = false;
      awaitingDebtSettlement = true;
    });
    _addLog(tr(
      '${_playerName(p)}: недостаточно средств! Откройте «Мои улицы», чтобы продать или заложить имущество.',
      '${_playerName(p)}: insufficient funds! Open "My Properties" to sell or mortgage assets.',
    ));

return;
}
_endTurn();
}
  void _launchFireworks() {
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => FireworksOverlay(
        onComplete: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    Overlay.of(context).insert(entry);
  }
  void _celebrateMonopolyIfCompleted(int playerIdx, BoardTile tile) {
    if (!tile.canBuildHouses || !_hasMonopoly(playerIdx, tile.groupId)) return;

    _launchFireworks();
    SoundFX.fireworks();

    final String msg = tr(
      'МОНОПОЛИЯ! ${_playerName(playerIdx)} собрал все поля группы и теперь может строить филиалы!',
      'MONOPOLY! ${_playerName(playerIdx)} completed the color group and can now build branches!',
    );
    _addLog(msg);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          backgroundColor: Colors.teal.shade800,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Colors.amberAccent, width: 2),
          ),
          content: Row(
            children: [
              const Icon(Icons.celebration_rounded, color: Colors.amberAccent, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

Future<bool> _triggerChanceCard(int p) async {
  final int moneyBefore = money[p];
  // Заранее определяем выпавшее событие Шанса
  int cardIdx = _rng.nextInt(10);
  String title = tr('ШАНС!', 'CHANCE!');
  String description = '';
  bool isPositive = true;
  int? moveToIndex;
  bool passStartBonus = false;
  int repairCost = 0;
  int backSteps = 0;
  switch (cardIdx) {
    case 0:
      description = tr('Отправляйтесь на поле «СТАРТ» и получите +200!', 'Advance to "GO" and collect +200!');
      moveToIndex = 0;
      passStartBonus = true;
      break;
      case 1:
        int target1 = _rng.nextInt(40);
        while (target1 == positions[p] || board[target1].type == TileType.chance) {
          target1 = _rng.nextInt(40);
        }
        final bool canBuy1 = board[target1].type == TileType.property;
        description = tr(
          canBuy1
              ? 'Отправляйтесь на поле «${board[target1].name}»! Если это поле свободно — можете его купить, если занято — заплатите аренду.'
              : 'Отправляйтесь на поле «${board[target1].name}»!',
          canBuy1
              ? 'Advance to "${board[target1].name}"! If this space is unowned, you may buy it; if owned, pay rent.'
              : 'Advance to "${board[target1].name}"!',
        );
        moveToIndex = target1;
        passStartBonus = true;
        break;
    case 2:
      int target2 = _rng.nextInt(40);
      while (target2 == positions[p] || board[target2].type == TileType.chance) {
        target2 = _rng.nextInt(40);
      }
      description = tr(
        'Отправляйтесь на поле «${board[target2].name}». Если пройдёте через «СТАРТ», получите +200.',
        'Advance to "${board[target2].name}". If you pass "GO", collect +200.',
      );
      moveToIndex = target2;
      passStartBonus = true;
      break;
    case 3:
      backSteps = _rng.nextInt(5) + 4; // случайное число от 4 до 8
      description = tr(
        'Дорожные работы: вернитесь на $backSteps клеток назад!',
        'Road works: go back $backSteps spaces!',
      );
      moveToIndex = (positions[p] - backSteps + 40) % 40;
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
      repairCost = housesCount * 25 + hotelsCount * 100;
      if (repairCost > 0) {
        description = tr(
          'Капитальный ремонт недвижимости: заплатите по 25 за каждый дом ($housesCount шт.) и по 100 за отель ($hotelsCount шт.) = -$repairCost.',
          'General property repairs: pay 25 for each house ($housesCount) and 100 for each hotel ($hotelsCount) = -$repairCost.',
        );
        isPositive = false;
      } else {
        description = tr(
          'Капитальный ремонт недвижимости: у вас нет домов и отелей, платить ничего не нужно!',
          'General property repairs: you have no houses or hotels, pay nothing!',
        );
      }
      break;
    case 5:
      description = tr(
        'Банк выплачивает вам дивиденды по акциям: +150.',
        'Bank pays you dividend of +150.',
      );
      break;
    case 6:
      description = tr(
        'Вы выиграли городской конкурс благоустройства! Получите приз +100.',
        'You have won a city beautification contest! Collect +100.',
      );
      break;
    case 7:
      description = tr(
        'Штраф за нарушение правил парковки: заплатите -75.',
        'Parking fine: pay -75.',
      );
      isPositive = false;
      break;
    case 8:
      description = tr(
        'Оплата медицинских услуг: заплатите -100.',
        'Doctor’s fees: pay -100.',
      );
      isPositive = false;
      break;
    case 9:
      description = tr(
        'Арест за финансовые махинации! Вы отправляетесь прямо в Тюрьму без прохождения Старта.',
        'Arrested for financial fraud! Go directly to Jail without passing GO.',
      );
      isPositive = false;
      break;
  }
  // Если на клетку встал человек — показываем 12 карточек, переворачиваем выбранную и показываем текст прямо в ней,
  // а под сеткой появляется кнопка «ПРИНЯТЬ»
  // Если на клетку встал человек — показываем 12 карточек, выбранная переворачивается,
  // плавно увеличивается в 2 раза поверх остальных и показывает текст, а снизу появляется «ПРИНЯТЬ»
  if (!isBot[p] && mounted) {
    SoundFX.step();
    int? selectedIndex;
    bool isFlipFinished = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.style_rounded, color: Colors.orangeAccent, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$title — ${_playerName(p)}',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 18),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    selectedIndex == null
                        ? tr('Выберите одну из 12 карточек:', 'Choose one of the 12 cards:')
                        : '${tr('Выбрана карточка', 'Selected card')} #${selectedIndex! + 1}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const int cols = 4;
                      const int rows = 3;
                      const double gap = 8.0;
                      final double totalW = constraints.maxWidth;
                      final double cardW = (totalW - gap * (cols - 1)) / cols;
                      final double cardH = cardW / 0.92;
                      final double totalH = cardH * rows + gap * (rows - 1);
                      // Выбранную карточку рисуем последней, чтобы она всегда была поверх остальных
                      final orderedIndices = [
                        for (int i = 0; i < 12; i++)
                          if (i != selectedIndex) i,
                        if (selectedIndex != null) selectedIndex!,
                      ];
                      return SizedBox(
                        width: totalW,
                        height: totalH,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final idx in orderedIndices)
                              Builder(
                                builder: (_) {
                                  final bool isSelected = selectedIndex == idx;
                                  final int r = idx ~/ cols;
                                  final int c = idx % cols;
                                  final double baseLeft = c * (cardW + gap);
                                  final double baseTop = r * (cardH + gap);
                                  return TweenAnimationBuilder<double>(
                                    tween: Tween<double>(begin: 0.0, end: isSelected ? 1.0 : 0.0),
                                    duration: const Duration(milliseconds: 680),
                                    curve: Curves.easeInOutCubic,
                                    onEnd: () {
                                      if (isSelected && ctx.mounted && !isFlipFinished) {
                                        setDialogState(() => isFlipFinished = true);
                                      }
                                    },
                                    builder: (context, val, _) {
                                      final bool showFront = val >= 0.5;
                                      final double angle = val * pi;
                                      final double scaleX = cos(angle).abs().clamp(0.02, 1.0);
                                      // Плавное увеличение ровно в 2 раза (от 1.0 до 2.0)
                                      final double curW = cardW * (1.0 + 1.0 * val);
                                      final double curH = cardH * (1.0 + 1.0 * val);
                                      // При увеличении в 2 раза смещаем к центру так, чтобы карточка не выходила за края сетки
                                      final double targetLeft = (baseLeft + cardW / 2 - curW / 2)
                                          .clamp(0.0, totalW - curW);
                                      final double targetTop = (baseTop + cardH / 2 - curH / 2)
                                          .clamp(0.0, totalH - curH);
                                      final double left = baseLeft + (targetLeft - baseLeft) * val;
                                      final double top = baseTop + (targetTop - baseTop) * val;
                                      return Positioned(
                                        left: left,
                                        top: top,
                                        width: curW,
                                        height: curH,
                                        child: Opacity(
                                          opacity: (selectedIndex != null && !isSelected) ? 0.30 : 1.0,
                                          child: Transform(
                                            alignment: Alignment.center,
                                            transform: Matrix4.diagonal3Values(scaleX, 1.0, 1.0),
                                            child: Material(
                                              color: Colors.transparent,
                                              child: InkWell(
                                                borderRadius: BorderRadius.circular(14),
                                                onTap: selectedIndex != null
                                                    ? null
                                                    : () {
                                                        SoundFX.step();
                                                        setDialogState(() => selectedIndex = idx);
                                                      },
                                                child: Ink(
                                                  padding: EdgeInsets.all(5 + 7 * val),
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(14),
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                      colors: showFront
                                                          ? (isPositive
                                                              ? [Colors.amber.shade300, Colors.orange.shade500]
                                                              : [Colors.deepOrange.shade400, Colors.red.shade700])
                                                          : [Colors.deepOrange.shade600, Colors.orange.shade900],
                                                    ),
                                                    border: Border.all(
                                                      color: showFront ? Colors.white : Colors.amberAccent,
                                                      width: showFront ? 3.0 : 1.8,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: showFront
                                                            ? Colors.black.withValues(alpha: 0.65)
                                                            : Colors.black45,
                                                        blurRadius: showFront ? 20 : 4,
                                                        offset: Offset(0, showFront ? 8 : 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: showFront
                                                      ? Center(
                                                          child: Text(
                                                            description,
                                                            textAlign: TextAlign.center,
                                                            style: TextStyle(
                                                              color: isPositive ? Colors.black : Colors.white,
                                                              fontWeight: FontWeight.w800,
                                                              fontSize: 13.5,
                                                              height: 1.25,
                                                            ),
                                                          ),
                                                        )
                                                      : Column(
                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                          children: [
                                                            const Icon(
                                                              Icons.help_outline_rounded,
                                                              color: Colors.amberAccent,
size: 28,
),
const SizedBox(height: 3),
Text(
'${idx + 1}',
style: const TextStyle(
color: Colors.white,
fontWeight: FontWeight.bold,
fontSize: 13,
),
),
],
),
),
),
),
),
),
);
},
);
},
),
],
),
);
},
),
AnimatedSize(
duration: const Duration(milliseconds: 220),
curve: Curves.easeOut,
child: isFlipFinished
? Padding(
padding: const EdgeInsets.only(top: 14),
child: SizedBox(
width: double.infinity,
child: ElevatedButton(
onPressed: () {
SoundFX.step();
Navigator.pop(ctx);
},
style: ElevatedButton.styleFrom(
backgroundColor: isPositive
? Colors.teal.shade600
: Colors.orange.shade800,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(vertical: 12),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(12),
),
),
child: Text(
tr('ПРИНЯТЬ', 'ACCEPT'),
style: const TextStyle(
fontWeight: FontWeight.w900,
fontSize: 15,
letterSpacing: 1.0,
),
),
),
),
)
: const SizedBox.shrink(),
),
],
),
),
);
},
),
);
}
// Применяем эффект карточки после нажатия «ПРИНЯТЬ» (или сразу для бота)
switch (cardIdx) {
case 4:
if (repairCost > 0) {
setState(() {
money[p] -= repairCost;
freeParkingPot += repairCost;
});
}
break;
case 5:
setState(() => money[p] += 150);
break;
case 6:
setState(() => money[p] += 100);
break;
case 7:
setState(() {
money[p] -= 75;
freeParkingPot += 75;
});
break;
case 8:
setState(() {
money[p] -= 100;
freeParkingPot += 100;
});
break;
}
if (isPositive) {
if (money[p] > moneyBefore) {
_launchFireworks();
SoundFX.fireworks();
} else {
SoundFX.action();
}
} else {
SoundFX.sadTrombone();
}
_addLog('${tr('Шанс', 'Chance')} (${_playerName(p)}): $description');
if (cardIdx == 9) {
  await _sendPlayerToJail(p);
  return false;
}
if (moveToIndex != null) {
final int targetIdx = moveToIndex;
final int oldPos = positions[p];
    final bool isBackward = cardIdx == 3;
    final int stepCount = isBackward
        ? backSteps
        : ((targetIdx - oldPos + 40) % 40 == 0 ? 40 : (targetIdx - oldPos + 40) % 40);

setState(() => movingPlayerIndex = p);
await Future.delayed(const Duration(milliseconds: 120));
for (int i = 0; i < stepCount; i++) {
await Future.delayed(const Duration(milliseconds: 280));
SoundFX.step();
final int nextPos = isBackward
? (positions[p] - 1 + 40) % 40
: (positions[p] + 1) % 40;
final bool passedStart = !isBackward && passStartBonus && nextPos == 0;
setState(() {
positions[p] = nextPos;
if (passedStart) {
money[p] += 200;
_addLog(tr(
'${_playerName(p)} получает +200 за прохождение Старта!',
'${_playerName(p)} collects +200 for passing GO!',
));
}
});
if (passedStart) {
await Future.delayed(const Duration(milliseconds: 150));
SoundFX.coinBonus();
await Future.delayed(const Duration(milliseconds: 300));
}
}
await Future.delayed(const Duration(milliseconds: 220));
setState(() => movingPlayerIndex = null);
await _handleTile(p, board[targetIdx], fromChance: true);
return true;
}
return false;
}

Future _runAuctionDialog(BoardTile tile, int starterPlayer) async {
int currentBid = (tile.price * 0.5).round();
int? highestBidder;
List passed = List.generate(playerCount, (i) => isBankrupt[i]);
int botReserve = difficulty == BotDifficulty.easy ? 180 : 120;
double botMultiplier = difficulty == BotDifficulty.easy ? 0.8 : 0.95;
int getBotMaxBid(int bIdx) {
int maxB = (tile.price * botMultiplier).round();
if (_wouldCompleteMonopoly(bIdx, tile, null)) {
maxB = (tile.price * 1.25).round();
}
if (maxB > money[bIdx] - botReserve) {
maxB = money[bIdx] - botReserve;
}
return maxB;
}
int bidder = starterPlayer;
    String statusText = tr(
      'Стартовая цена аукциона: $currentBid.',
      'Starting auction bid: $currentBid.',
    );

int? findNextActive(int fromIdx) {
for (int step = 1; step <= playerCount; step++) {
int cand = (fromIdx + step) % playerCount;
if (passed[cand]) continue;
if (highestBidder == cand && passed.where((x) => !x).length == 1) {
return null;
}
return cand;
}
return null;
}
void advanceBotsIfNeeded() {
int guard = 0;
while (guard < 40) {
guard++;
int activeCount = passed.where((x) => !x).length;
if (activeCount == 0) return;
if (activeCount == 1 && highestBidder != null && !passed[highestBidder!]) {
return;
}
if (passed[bidder]) {
int? nxt = findNextActive(bidder);
if (nxt == null) return;
bidder = nxt;
continue;
}
if (!isBot[bidder]) {
return;
}
int needed = highestBidder == null ? currentBid : currentBid + 10;
if (needed <= getBotMaxBid(bidder) && money[bidder] >= needed) {
currentBid = needed;
highestBidder = bidder;
statusText = tr(
  '${_playerName(bidder)} делает ставку $currentBid.',
  '${_playerName(bidder)} bids $currentBid.',
);

} else {
passed[bidder] = true;
statusText = tr(
  '${_playerName(bidder)} пасует.',
  '${_playerName(bidder)} passes.',
);

}
int? nxt = findNextActive(bidder);
if (nxt == null) return;
bidder = nxt;
}
}
advanceBotsIfNeeded();
bool isAuctionDone() {
int activeCount = passed.where((x) => !x).length;
if (activeCount == 0) return true;
if (activeCount == 1 && highestBidder != null && !passed[highestBidder!]) return true;
return false;
}
await showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) => StatefulBuilder(
builder: (context, setDialogState) {
bool done = isAuctionDone();
int minRequiredBid = highestBidder == null ? currentBid : currentBid + 10;
void humanBid() {
if (money[bidder] < minRequiredBid) return;
SoundFX.step();
currentBid = minRequiredBid;
highestBidder = bidder;
statusText = tr(
  '${_playerName(bidder)} ставит $currentBid.',
  '${_playerName(bidder)} bids $currentBid.',
);

int? nxt = findNextActive(bidder);
if (nxt != null) {
bidder = nxt;
advanceBotsIfNeeded();
}
setDialogState(() {});
}
void humanPass() {
SoundFX.alert();
passed[bidder] = true;
statusText = tr(
  '${_playerName(bidder)} пасует.',
  '${_playerName(bidder)} passes.',
);

int? nxt = findNextActive(bidder);
if (nxt != null) {
bidder = nxt;
advanceBotsIfNeeded();
}
setDialogState(() {});
}
return AlertDialog(
title: Row(
children: [
const Icon(Icons.gavel_rounded, color: Colors.amberAccent),
const SizedBox(width: 10),
Expanded(
child: Text('${tr('АУКЦИОН', 'AUCTION')}: ${tile.name}', style: const TextStyle(color: Colors.white, fontSize: 18)),
),
],
),
content: SizedBox(
width: 440,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Text('${tr('Номинал', 'Price')}: ${tile.price} | ${tr('Базовая аренда', 'Base rent')}: ${tile.baseRent}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
const SizedBox(height: 12),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(10),
border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
),
child: Column(
children: [
Text(
highestBidder == null
    ? '${tr('Стартовая цена', 'Starting bid')}: $currentBid'
    : '${tr('Текущая ставка', 'Current bid')}: $currentBid',

style: const TextStyle(color: Colors.amberAccent, fontSize: 20, fontWeight: FontWeight.bold),
),
const SizedBox(height: 4),
Text(
highestBidder == null
? tr('Ставок пока нет', 'No bids yet')
: '${tr('Лидирует', 'Leader')}: ${_playerName(highestBidder!)}',
style: const TextStyle(color: Colors.white, fontSize: 14),
),
if (!done) ...[
const SizedBox(height: 6),
Text(
'${tr('Сейчас решает', 'Current bidder')}: ${_playerName(bidder)} (${tr('баланс', 'balance')}: ${money[bidder]})',

style: TextStyle(color: _colorOf(bidder), fontWeight: FontWeight.bold, fontSize: 13),
),
],
],
),
),
const SizedBox(height: 12),
Text(statusText, style: const TextStyle(color: Colors.white70, fontSize: 13)),
],
),
),
actions: done
? [
ElevatedButton(
onPressed: () async {
if (highestBidder != null) {
SoundFX.action();
setState(() {
tile.owner = highestBidder;
money[highestBidder!] -= currentBid;
});
_addLog(tr(
  '${_playerName(highestBidder!)} выигрывает аукцион за «${tile.name}» по цене $currentBid!',
  '${_playerName(highestBidder!)} wins the auction for "${tile.name}" at $currentBid!',
));

} else {
_addLog(tr(
  'Аукцион по «${tile.name}» не состоялся — все спасовали.',
  'Auction for "${tile.name}" failed — everyone passed.',
));

}
  Navigator.pop(ctx);
  if (highestBidder != null) {
    await _animateCrestToPlayer(highestBidder!, tile);
    _celebrateMonopolyIfCompleted(highestBidder!, tile);
}
},
style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade600, foregroundColor: Colors.white),
child: Text(tr('Завершить аукцион', 'Finish Auction')),

),
]
: [
TextButton(
onPressed: humanPass,
child: Text(tr('Пас', 'Pass'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
),
ElevatedButton(
onPressed: money[bidder] >= minRequiredBid ? humanBid : null,
style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade700, foregroundColor: Colors.white),
child: Text(highestBidder == null ? '${tr('Ставка', 'Bid')} $currentBid' : '+10 ($minRequiredBid)'),
),
],
);
},
),
);
}
  void _autoLiquidateForDebt(int playerIdx, int targetBalance) {
    while (money[playerIdx] < targetBalance) {
      final withHouses = board
          .where((t) => t.owner == playerIdx && _canSellHouseEvenly(playerIdx, t))
          .toList();
      if (withHouses.isNotEmpty) {
        final t = withHouses.first;
        final int refund = t.houseCost ~/ 2;
        setState(() {
          t.houses--;
          money[playerIdx] += refund;
        });
        _addLog(tr(
          '${_playerName(playerIdx)} продал филиал на «${t.name}» (+$refund) для оплаты обязательного штрафа.',
          '${_playerName(playerIdx)} sold a branch on "${t.name}" (+$refund) to pay the mandatory fine.',
        ));
        continue;
      }
      final unmortgaged = board
          .where((t) =>
              t.owner == playerIdx &&
              !t.isMortgaged &&
              !board.any((g) => g.groupId == t.groupId && g.houses > 0))
          .toList();
      if (unmortgaged.isNotEmpty) {
        final t = unmortgaged.first;
        final int mortgageVal = t.price ~/ 2;
        setState(() {
          t.isMortgaged = true;
          money[playerIdx] += mortgageVal;
        });
        _addLog(tr(
          '${_playerName(playerIdx)} заложил «${t.name}» (+$mortgageVal) для оплаты обязательного штрафа.',
          '${_playerName(playerIdx)} mortgaged "${t.name}" (+$mortgageVal) to pay the mandatory fine.',
        ));
        continue;
      }

      break;
    }
  }
void _botManageProperties(int botIdx) {
while (money[botIdx] < 0) {
final withHouses = board.where((t) => t.owner == botIdx && _canSellHouseEvenly(botIdx, t)).toList();
if (withHouses.isNotEmpty) {
final t = withHouses.first;
setState(() {
t.houses--;
money[botIdx] += (t.houseCost ~/ 2);
});
_addLog(tr(
  '${_playerName(botIdx)} продал дом на «${t.name}».',
  '${_playerName(botIdx)} sold a house on "${t.name}".',
));

continue;
}
final unmortgaged = board
.where((t) =>
t.owner == botIdx &&
!t.isMortgaged &&
!board.any((g) => g.groupId == t.groupId && g.houses > 0))
.toList();
if (unmortgaged.isNotEmpty) {
final t = unmortgaged.first;
setState(() {
t.isMortgaged = true;
money[botIdx] += (t.price ~/ 2);
});
_addLog(tr(
  '${_playerName(botIdx)} заложил «${t.name}».',
  '${_playerName(botIdx)} mortgaged "${t.name}".',
));

continue;
}
break;
}
for (var t in board.where((t) => t.owner == botIdx && t.canBuildHouses && !t.isMortgaged && t.houses < 5)) {
if (_hasMonopoly(botIdx, t.groupId) && _canBuildEvenly(botIdx, t) && money[botIdx] >= t.houseCost + 250) {
SoundFX.action();
setState(() {
t.houses++;
money[botIdx] -= t.houseCost;
});
_addLog(tr(
  '${_playerName(botIdx)} построил ${t.houses == 5 ? "ОТЕЛЬ" : "дом"} на «${t.name}»!',
  '${_playerName(botIdx)} built a ${t.houses == 5 ? "HOTEL" : "house"} on "${t.name}"!',
));

break;
}
}
}
void _endTurn() {
  int next = currentPlayer;
  for (int i = 1; i <= playerCount; i++) {
    int cand = (currentPlayer + i) % playerCount;
    if (!isBankrupt[cand]) {
      next = cand;
      break;
    }
  }
  setState(() {
    isAnimating = false;
    movingPlayerIndex = null;
    preparingPlayerIndex = null;
    isDeclinedTile = false;
    currentPlayer = next;
    final aliveList = [for (int i = 0; i < playerCount; i++) if (!isBankrupt[i]) i];
    if (aliveList.isNotEmpty && next == aliveList.first) {
      _recordNetWorthSnapshot();
    }
  _saveGame();
  });
  _highlightTurnToken(currentPlayer);
  if (isBot[currentPlayer] && !isBankrupt[currentPlayer]) {
    Future.delayed(const Duration(milliseconds: 950), _takeTurn);
  }
}
  // 3) Полностью замените метод _highlightTurnToken (около 870-й строки):
  Future<void> _highlightTurnToken(int playerIdx) async {
    if (!mounted || !isGameStarted || isBankrupt[playerIdx]) return;
    for (int b = 0; b < 3; b++) {
      if (!mounted || currentPlayer != playerIdx || isAnimating) return;
      setState(() => preparingPlayerIndex = playerIdx);
      await Future.delayed(const Duration(milliseconds: 230));
      if (!mounted) return;
      setState(() {
        if (preparingPlayerIndex == playerIdx) {
          preparingPlayerIndex = null;
        }
      });
      await Future.delayed(const Duration(milliseconds: 150));
    }
  }
Future<bool> _askBuyDialog(int playerIdx, BoardTile tile) {
  return TileAndBuyDialogs.askBuyDialog(
    context: context,
    playerIdx: playerIdx,
    tile: tile,
    currentCash: money[playerIdx],
    difficulty: difficulty,
    playerNameOf: _playerName,
    colorOf: _colorOf,
  );
}

void _showTileInfo(BoardTile tile) {
  TileAndBuyDialogs.showTileInfo(
    context: context,
    tile: tile,
    board: board,
    freeParkingPot: freeParkingPot,
    calculateRent: _calculateRent,
    hasMonopoly: _hasMonopoly,
    playerNameOf: _playerName,
    colorOf: _colorOf,
  );
}
  void _openTradeDialog(int initiator) {
    PropertyAndTradeDialogs.openTradeDialog(
      context: context,
      initiator: initiator,
      playerCount: playerCount,
      board: board,
      money: money,
      isBot: isBot,
      isBankrupt: isBankrupt,
      playerNameOf: _playerName,
      colorOf: _colorOf,
      countProperties: _countProperties,
      wouldCompleteMonopoly: _wouldCompleteMonopoly,
      hasMonopoly: _hasMonopoly,
      onStateChanged: () => setState(() {}),
      addLog: _addLog,
      celebrateMonopolyIfCompleted: _celebrateMonopolyIfCompleted,
    );
  }
  Future<void> _openMyPropertiesSheet(int ownerIdx) async {
    await PropertyAndTradeDialogs.openMyPropertiesSheet(
      context: context,
      ownerIdx: ownerIdx,
      board: board,
      money: money,
      playerNameOf: _playerName,
      colorOf: _colorOf,
      hasMonopoly: _hasMonopoly,
      canBuildEvenly: _canBuildEvenly,
      canSellHouseEvenly: _canSellHouseEvenly,
      calculateRent: _calculateRent,
      onStateChanged: () => setState(() {}),
      addLog: _addLog,
    );
    if (mounted &&
        awaitingDebtSettlement &&
        ownerIdx == currentPlayer &&
        money[ownerIdx] >= 0) {
      setState(() => awaitingDebtSettlement = false);
      _endTurn();
    }
  }
void _showGameOverDialog(int winnerIdx) {
showDialog(
context: context,
barrierDismissible: false,
builder: (ctx) => AlertDialog(
  title: Text(tr('Игра окончена', 'Game Over'), style: const TextStyle(color: Colors.white)),
  content: Text(
    '${tr('Победитель', 'Winner')}: ${_playerName(winnerIdx)}!',
    style: TextStyle(color: _colorOf(winnerIdx), fontSize: 18, fontWeight: FontWeight.bold),
  ),
actions: [
ElevatedButton(
onPressed: () {
Navigator.pop(ctx);
_showGameModeDialog();
},
      child: Text(tr('Новая игра', 'New Game')),
)
],
),
);
}
void _showRulesDialog() => InfoDialogs.showRulesDialog(context);
int _countProperties(int playerIdx) {
  return board.where((t) => t.owner == playerIdx).length;
}
  int _calculateNetWorth(int playerIdx) {
    if (isBankrupt[playerIdx]) return 0;
    int assetsValue = 0;
    for (final t in board.where((t) => t.owner == playerIdx)) {
      assetsValue += t.isMortgaged ? (t.price ~/ 2) : t.price;
      if (t.houses == 5) {
        assetsValue += t.houseCost * 5;
      } else if (t.houses > 0) {
        assetsValue += t.houseCost * t.houses;
      }
    }
    return money[playerIdx] + assetsValue;
  }

  void _recordNetWorthSnapshot() {
    for (int i = 0; i < playerCount; i++) {
      netWorthHistory[i].add(_calculateNetWorth(i));
    }
  }

  Future<void> _animateCrestToPlayer(int playerIdx, BoardTile tile) async {
    if (tile.imagePath == null || !mounted) return;
    final boardBox = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    final badgeBox = _playerBadgeKeys[playerIdx].currentContext?.findRenderObject() as RenderBox?;
    if (boardBox == null || badgeBox == null) return;

    final int bIdx = board.indexOf(tile);
    if (bIdx == -1) return;
      final coords = BoardGridWidget.coordsForIndex(bIdx);
    final int row = coords.row;
    final int col = coords.col;
    final Offset boardTopLeft = boardBox.localToGlobal(Offset.zero);
    final double cellW = boardBox.size.width / BoardGridWidget.gridCols;
    final double cellH = boardBox.size.height / BoardGridWidget.gridRows;
    final Offset startCenter = Offset(
      boardTopLeft.dx + (col + 0.5) * cellW,
      boardTopLeft.dy + (row + 0.5) * cellH,
    );
    final Offset badgeTopLeft = badgeBox.localToGlobal(Offset.zero);
    final Offset endCenter = Offset(
      badgeTopLeft.dx + badgeBox.size.width / 2,
      badgeTopLeft.dy + badgeBox.size.height / 2,
    );

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingCrestWidget(
        imagePath: tile.imagePath!,
        borderColor: _colorOf(playerIdx),
        start: startCenter,
        end: endCenter,
        onComplete: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );

    Overlay.of(context).insert(entry);
    await Future.delayed(const Duration(milliseconds: 1650));
  }

  Future<void> _animateMoneyTransfer(int fromPlayerIdx, int toPlayerIdx, int amount) async {
    if (!mounted || fromPlayerIdx == toPlayerIdx || amount <= 0) return;

    final fromBox = _playerBadgeKeys[fromPlayerIdx].currentContext?.findRenderObject() as RenderBox?;
    final toBox = _playerBadgeKeys[toPlayerIdx].currentContext?.findRenderObject() as RenderBox?;
    if (fromBox == null || toBox == null) return;

    final Offset fromTopLeft = fromBox.localToGlobal(Offset.zero);
    final Offset startCenter = Offset(
      fromTopLeft.dx + fromBox.size.width / 2,
      fromTopLeft.dy + fromBox.size.height / 2,
    );

    final Offset toTopLeft = toBox.localToGlobal(Offset.zero);
    final Offset endCenter = Offset(
      toTopLeft.dx + toBox.size.width / 2,
      toTopLeft.dy + toBox.size.height / 2,
    );

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingMoneyWidget(
        amount: amount,
        fromColor: _colorOf(fromPlayerIdx),
        toColor: _colorOf(toPlayerIdx),
        start: startCenter,
        end: endCenter,
        onComplete: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );

    Overlay.of(context).insert(entry);
    await Future.delayed(const Duration(milliseconds: 950));
  }

  @override
  Widget build(BuildContext context) {
    Widget buildBoard({required bool showCenterPanel}) {
      return BoardGridWidget(
        key: _boardKey,
        isGameStarted: isGameStarted,
        board: board,
        playerCount: playerCount,
        positions: positions,
        inJail: inJail,
        isBankrupt: isBankrupt,
        currentPlayer: currentPlayer,
        preparingPlayerIndex: preparingPlayerIndex,
        movingPlayerIndex: movingPlayerIndex,
        freeParkingPot: freeParkingPot,
        showCenterPanel: showCenterPanel,
        centerPanel: showCenterPanel ? _buildControlPanel(isCompact: false) : null,
        colorOf: _colorOf,
        tokenLabelOf: _tokenLabelOf,
        calculateRent: _calculateRent,
        onTileTap: _showTileInfo,
        isDeclinedTile: isDeclinedTile,
      );
    }

    return Scaffold(
      backgroundColor: Colors.blueGrey.shade900,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isCompactOrPortrait =
              constraints.maxWidth < constraints.maxHeight || constraints.maxWidth < 760;

          if (isCompactOrPortrait) {
            return Column(
              children: [
                AspectRatio(
                  aspectRatio: 1.0,
                  child: buildBoard(showCenterPanel: false),
                ),
                Expanded(
                  child: _buildControlPanel(isCompact: true),
                ),
              ],
            );
          }

          return SizedBox.expand(
            child: buildBoard(showCenterPanel: true),
          );
        },
      ),
    );
  }

  Widget _buildControlPanel({bool isCompact = false}) {
    bool humanTurn = !isBot[currentPlayer] && !isBankrupt[currentPlayer];
    bool inDebt = humanTurn && money[currentPlayer] < 0;
    bool jailedTurn = humanTurn && inJail[currentPlayer];
    bool canOpenProps = !isAnimating && humanTurn && _countProperties(currentPlayer) > 0;
    bool hasTradePartner = [
      for (int i = 0; i < playerCount; i++)
        if (i != currentPlayer && !isBankrupt[i] && _countProperties(i) > 0) i
    ].isNotEmpty;
    bool canOpenTrade = !isAnimating && humanTurn && _countProperties(currentPlayer) > 0 && hasTradePartner;

    return Container(
      padding: EdgeInsets.all(isCompact ? 8 : 12),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade900.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.amberAccent,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (isCompact && playerCount > 2)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          for (int i = 0; i < 2; i++)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: i == 1 ? 0 : 6),
                                child: KeyedSubtree(
                                  key: _playerBadgeKeys[i],
                                  child: _playerBadge(
                                    _playerName(i),
                                    money[i],
                                    _countProperties(i),
                                    _colorOf(i),
                                    currentPlayer == i && !isBankrupt[i],
                                    isBot: isBot[i],
                                    bankrupt: isBankrupt[i],
                                    jailed: inJail[i],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (int i = 2; i < playerCount; i++)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: i == playerCount - 1 ? 0 : 6),
                                child: KeyedSubtree(
                                  key: _playerBadgeKeys[i],
                                  child: _playerBadge(
                                    _playerName(i),
                                    money[i],
                                    _countProperties(i),
                                    _colorOf(i),
                                    currentPlayer == i && !isBankrupt[i],
                                    isBot: isBot[i],
                                    bankrupt: isBankrupt[i],
                                    jailed: inJail[i],
                                  ),
                                ),
                              ),
                            ),
                          if (playerCount == 3) const Spacer(),
                        ],
                      ),
                    ],
                  ),
                )
              else
                ...List.generate(playerCount, (i) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == playerCount - 1 ? 0 : 6),
                      child: KeyedSubtree(
                        key: _playerBadgeKeys[i],
                        child: _playerBadge(
                          _playerName(i),
                          money[i],
                          _countProperties(i),
                          _colorOf(i),
                          currentPlayer == i && !isBankrupt[i],
                          isBot: isBot[i],
                          bankrupt: isBankrupt[i],
                          jailed: inJail[i],
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(width: 4),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() => SoundFX.enabled = !SoundFX.enabled);
                      _saveGame();
                    },
                    tooltip: SoundFX.enabled ? tr('Выключить звук', 'Mute sound') : tr('Включить звук', 'Unmute sound'),
                    icon: Icon(
                      SoundFX.enabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                      color: SoundFX.enabled ? Colors.tealAccent : Colors.white38,
                      size: 22,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _showRulesDialog,
                    tooltip: tr('Правила и подсказки', 'Rules & Tips'),
                    icon: const Icon(Icons.help_outline_rounded, color: Colors.amberAccent, size: 22),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: !isAnimating ? () => _showGameModeDialog() : null,
                    tooltip: tr('Новая игра / Игроки', 'New Game / Players'),
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 22),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              DiceBoxWidget(val: dice1, seedOffset: 0, isRollingDice: isRollingDice),
              const SizedBox(width: 10),
              DiceBoxWidget(val: dice2, seedOffset: 1, isRollingDice: isRollingDice),
              const SizedBox(width: 12),
              Expanded(
                child: (jailedTurn && difficulty == BotDifficulty.hard)
                    ? Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: !isAnimating
                                  ? () {
                                      SoundFX.step();
_takeTurn();
}
: null,
icon: const Icon(Icons.casino, size: 20),
label: Text(
'${tr('ДУБЛЬ', 'DOUBLES')} (${jailTurns[currentPlayer] + 1}/3)',
textAlign: TextAlign.center,
),
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal.shade600,
foregroundColor: Colors.white,
disabledBackgroundColor: Colors.blueGrey.shade700,
disabledForegroundColor: Colors.white54,
padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
),
),
),
const SizedBox(width: 6),
Expanded(
child: ElevatedButton.icon(
onPressed: (!isAnimating && money[currentPlayer] >= 50) ? _payJailFine : null,
icon: const Icon(Icons.lock_open_rounded, size: 20),
label: Text(
tr('ВЫЙТИ (-50)', 'PAY 50'),
textAlign: TextAlign.center,
),
style: ElevatedButton.styleFrom(
backgroundColor: Colors.amber.shade800,
foregroundColor: Colors.white,
disabledBackgroundColor: Colors.blueGrey.shade700,
disabledForegroundColor: Colors.white54,
padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
),
),
),
],
)
                      : TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0.0,
                          end: (humanTurn && !isAnimating) ? 1.0 : 0.0,
                        ),
                        duration: const Duration(milliseconds: 350),
                        builder: (context, activeVal, _) {
                          final bool isFireActive = humanTurn && !isAnimating;
                          final List<Color> fireColors = inDebt
                              ? const [Color(0xFFBF360C), Color(0xFFEF6C00), Color(0xFFFFB300)]
                              : (jailedTurn
                                  ? const [Color(0xFF880E4F), Color(0xFFC62828), Color(0xFFFF7043)]
                                  : const [Color(0xFFB71C1C), Color(0xFFE65100), Color(0xFFFFA000)]);

                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: isFireActive
                                  ? LinearGradient(
                                      begin: Alignment.bottomLeft,
                                      end: Alignment.topRight,
                                      colors: fireColors,
                                    )
                                  : LinearGradient(
                                      colors: [
                                        Colors.blueGrey.shade800,
                                        Colors.blueGrey.shade700,
                                      ],
                                    ),
                              border: Border.all(
                                color: isFireActive
                                    ? Colors.amberAccent
                                    : Colors.blueGrey.shade600,
                                width: isFireActive ? 2.0 : 1.0,
                              ),
                              boxShadow: isFireActive
                                  ? [
                                      BoxShadow(
                                        color: const Color(0xFFFF3D00)
                                            .withValues(alpha: 0.78 * activeVal),
                                        blurRadius: 18,
                                        spreadRadius: 1.5,
                                      ),
                                      BoxShadow(
                                        color: Colors.amberAccent
                                            .withValues(alpha: 0.65 * activeVal),
                                        blurRadius: 8,
                                        offset: const Offset(0, -1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: ElevatedButton.icon(
                              onPressed: isFireActive
                                  ? () {
                                      SoundFX.step();
                                      _takeTurn();
                                    }
                                  : null,
                              icon: Icon(
                                inDebt
                                    ? Icons.warning_amber_rounded
                                    : (jailedTurn
                                        ? Icons.lock_clock
                                        : Icons.local_fire_department_rounded),
                                size: 22,
                                color: isFireActive ? Colors.amberAccent : Colors.white54,
                              ),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${inDebt ? tr('ПОГАСИТЬ ДОЛГ', 'PAY DEBT')
                                    : (jailedTurn ? tr('ПРОПУСТИТЬ ХОД', 'SKIP TURN')
                                    : (humanTurn ? '${tr('БРОСИТЬ', 'ROLL')}  •  ${_playerName(currentPlayer)}'
                                    : '${tr('ХОД:', 'TURN:')} ${_playerName(currentPlayer)}'))}  •  ${tr('РАУНД', 'ROUND')} ${netWorthHistory[0].length}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black87,
                                        blurRadius: 4,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                disabledForegroundColor: Colors.white54,
                                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

),
],
),
const SizedBox(height: 10),
Row(
children: [
Expanded(
child: OutlinedButton.icon(
onPressed: canOpenProps ? () => _openMyPropertiesSheet(currentPlayer) : null,
icon: const Icon(Icons.home_work_outlined, size: 18),
label: Text(tr('Мои поля', 'My Properties')),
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
onPressed: canOpenTrade ? () => _openTradeDialog(currentPlayer) : null,
icon: const Icon(Icons.handshake_outlined, size: 18),
label: Text(tr('Сделка', 'Trade')),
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
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showStatsDialog,
                  icon: const Icon(Icons.bar_chart_rounded, size: 18),
                  label: Text(tr('Статистика', 'Stats')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.lightGreenAccent,
                    side: BorderSide(
                      color: Colors.lightGreenAccent.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
],
),
const SizedBox(height: 8),
Text(
tr(
'Журнал событий (нажмите на клетку для справки):',
'Event Log (tap a tile for info):',
),
style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70),
),
Divider(height: 8, color: Colors.blueGrey.shade700),
Expanded(
child: ListView.builder(
itemCount: logs.length,
itemBuilder: (context, i) => Padding(
padding: const EdgeInsets.symmetric(vertical: 2),
child: Text(
'• ${logs[i]}',
style: TextStyle(
fontSize: i == 0 ? 15 : 12,
fontWeight: i == 0 ? FontWeight.w600 : FontWeight.normal,
color: _logColorFor(logs[i], i == 0),
),
),
),
),
),
],
),
);
}
  void _showStatsDialog() {
    InfoDialogs.showStatsDialog(
      context: context,
      playerCount: playerCount,
      board: board,
      money: money,
      isBankrupt: isBankrupt,
      netWorthHistory: netWorthHistory,
      playerNameOf: _playerName,
      colorOf: _colorOf,
      calculateRent: _calculateRent,
    );
  }
  Widget _playerBadge(
    String title,
    int balance,
    int propsCount,
    Color color,
    bool active, {
    bool isBot = false,
    bool bankrupt = false,
    bool jailed = false,
  }) {
    return Opacity(
      opacity: bankrupt ? 0.45 : 1.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.25) : Colors.blueGrey.shade800,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? color : Colors.blueGrey.shade700,
            width: active ? 2.0 : 1.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isBot ? Icons.smart_toy_outlined : Icons.person,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: color,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                bankrupt ? tr('БАНКРОТ', 'BANKRUPT') : '$balance',
                maxLines: 1,
                style: TextStyle(
                  fontSize: bankrupt ? 14 : 18.5,
                  fontWeight: FontWeight.w900,
                  color: bankrupt ? Colors.redAccent : Colors.white,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              jailed && !bankrupt
                  ? tr('🔒 В ТЮРЬМЕ', '🔒 IN JAIL')
                  : '${tr('Поля', 'Props')}: $propsCount',
              style: TextStyle(
                fontSize: 12,
                height: 1.15,
                fontWeight: jailed && !bankrupt ? FontWeight.bold : FontWeight.w600,
                color: jailed && !bankrupt ? Colors.redAccent : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _FlyingCrestWidget extends StatefulWidget {
final String imagePath;
final Color borderColor;
final Offset start;
final Offset end;
final VoidCallback onComplete;
const _FlyingCrestWidget({
required this.imagePath,
required this.borderColor,
required this.start,
required this.end,
required this.onComplete,
});
@override
State<_FlyingCrestWidget> createState() => _FlyingCrestWidgetState();
}
class _FlyingCrestWidgetState extends State<_FlyingCrestWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    )..forward().whenComplete(widget.onComplete);
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final double v = _ctrl.value;
          // 1. Полёт до плашки игрока (первая часть анимации: 0.0 -> 0.55)
          final double flyT = (v / 0.55).clamp(0.0, 1.0);
          final double t = Curves.easeInOutCubic.transform(flyT);
          final double arcY = -45.0 * sin(t * pi);
          final Offset pos = Offset.lerp(widget.start, widget.end, t)! + Offset(0, arcY);
          // 2. Масштаб: в полёте растёт с 1.0 до 3.0, а уже на плашке (0.55 -> 1.0) сжимается с 3.0 до 0.0
          final double scale;
          if (v <= 0.55) {
            scale = 1.0 + 2.0 * Curves.easeOutCubic.transform(flyT);
          } else {
            final double shrinkT = ((v - 0.55) / 0.45).clamp(0.0, 1.0);
            scale = 3.0 * (1.0 - Curves.easeInCubic.transform(shrinkT));
          }
          final double opacity = v > 0.92 ? (1.0 - (v - 0.92) / 0.08) : 1.0;
          const double size = 56.0;
          return Stack(
            children: [
              Positioned(
                left: pos.dx - size / 2,
                top: pos.dy - size / 2,
                child: Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: size,
                      height: size,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: widget.borderColor, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: widget.borderColor.withValues(alpha: 0.85),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                          const BoxShadow(
                            color: Colors.black54,
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(widget.imagePath, fit: BoxFit.contain),
                      ),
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
class _FlyingMoneyWidget extends StatefulWidget {
  final int amount;
  final Color fromColor;
  final Color toColor;
  final Offset start;
  final Offset end;
  final VoidCallback onComplete;

  const _FlyingMoneyWidget({
    required this.amount,
    required this.fromColor,
    required this.toColor,
    required this.start,
    required this.end,
    required this.onComplete,
  });

  @override
  State<_FlyingMoneyWidget> createState() => _FlyingMoneyWidgetState();
}

class _FlyingMoneyWidgetState extends State<_FlyingMoneyWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..forward().whenComplete(widget.onComplete);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final double v = _ctrl.value;
          // 4 элемента летят с небольшим каскадным отставанием (3 монетки + главная плашка с суммой)
          const int count = 4;

          return Stack(
            children: [
              for (int i = 0; i < count; i++)
                Builder(
                  builder: (_) {
                    final double delay = i * 0.08;
                    final double rawT = ((v - delay) / (1.0 - delay * (count - 1))).clamp(0.0, 1.0);
                    if (rawT <= 0.0) return const SizedBox.shrink();

                    final double t = Curves.easeInOutCubic.transform(rawT);
                    // Высота дуги: вверх, если бейджи рядом по горизонтали
                    final double arcY = -36.0 * sin(t * pi);
                    final Offset pos = Offset.lerp(widget.start, widget.end, t)! + Offset(0, arcY);

                    final double opacity = rawT > 0.85 ? (1.0 - (rawT - 0.85) / 0.15) : 1.0;
                    final double scale = 0.85 + 0.25 * sin(t * pi);

                    // Последний элемент (i == count - 1) — яркая купюра/бейдж с точной суммой аренды
                    final bool isBadge = i == count - 1;

                    if (isBadge) {
                      return Positioned(
                        left: pos.dx - 64,
                        top: pos.dy - 28,
                        child: Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: scale,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.green.shade600, Colors.teal.shade800],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.amberAccent, width: 2.5),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black54,
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.payments_rounded, color: Colors.amberAccent, size: 30),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${widget.amount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 24,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    // Первые 3 элемента — золотые монеты (увеличены в 2 раза)
                    return Positioned(
                      left: pos.dx - 22,
                      top: pos.dy - 22,
                      child: Opacity(
                        opacity: opacity.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [Colors.yellow.shade200, Colors.amber.shade700],
                              ),
                              border: Border.all(color: Colors.orange.shade900, width: 2.5),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black45,
                                  blurRadius: 6,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Text(
                                '\$',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
