/* 28 дек 14:14 */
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
        netWorthHistory = List.generate(4, (_) => <int>[]);
        _recordNetWorthSnapshot();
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
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.blueGrey.shade900,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: Colors.amberAccent.withValues(alpha: 0.7),
                  width: 1.5,
                ),
              ),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.casino_rounded, color: Colors.amberAccent, size: 26),
                  const SizedBox(width: 8),
                  Text(
                    tr('ВЫБОР РЕЖИМА ИГРЫ', 'SELECT GAME MODE'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Переключатель языка игры
                    Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: ChoiceChip(
                              color: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.selected)
                                    ? Colors.teal.shade600
                                    : Colors.white12,
                              ),
                              label: const SizedBox(
                                width: double.infinity,
                                child: Text('🇷🇺 Русский', textAlign: TextAlign.center),
                              ),
                              selected: !isEnglish,
                              selectedColor: Colors.teal.shade600,
                              labelStyle: TextStyle(
                                color: !isEnglish ? Colors.white : Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                              onSelected: (_) {
                                SoundFX.step();
                                setDialogState(() => isEnglish = false);
                                setState(() {
                                  _initBoard();
                                  if (playerNames.length >= 2 &&
                                      playerNames[1].startsWith('Bot')) {
                                    playerNames[1] = 'Бот 1';
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: ChoiceChip(
                              color: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.selected)
                                    ? Colors.teal.shade600
                                    : Colors.white12,
                              ),
                              label: const SizedBox(
                                width: double.infinity,
                                child: Text('🇬🇧 English', textAlign: TextAlign.center),
                              ),
                              selected: isEnglish,
                              selectedColor: Colors.teal.shade600,
                              labelStyle: TextStyle(
                                color: isEnglish ? Colors.white : Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                              onSelected: (_) {
                                SoundFX.step();
                                setDialogState(() => isEnglish = true);
                                setState(() {
                                  _initBoard();
                                  if (playerNames.length >= 2 &&
                                      playerNames[1].startsWith('Бот')) {
                                    playerNames[1] = 'Bot 1';
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Вариант 1: На этом устройстве
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00897B), Color(0xFF00BFA5)],
                        ),
                        border: Border.all(color: Colors.amberAccent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amberAccent.withValues(alpha: 0.45),
                            blurRadius: 14,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          SoundFX.unlock();
                          SoundFX.action();
                          setState(() {
                            isOnlineMode = false;
                            onlineRoomCode = null;
                            myOnlinePlayerIndex = null;
                          });
                          Navigator.pop(ctx);
                          _confirmNewGameDialog();
                        },
                        child: Row(
                          children: [
                            const Icon(Icons.tablet_mac_rounded, size: 30, color: Colors.amberAccent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr('НА ЭТОМ УСТРОЙСТВЕ', 'ON THIS DEVICE'),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tr('Играть вдвоём–вчетвером или против ботов', 'Play with friends locally or vs bots'),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 18, color: Colors.white70),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Вариант 2: Онлайн по приглашению
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1565C0), Color(0xFF283593)],
                        ),
                        border: Border.all(
                          color: Colors.lightBlueAccent.withValues(alpha: 0.85),
                          width: 1.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.lightBlueAccent.withValues(alpha: 0.35),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(12),
),
),
onPressed: () {
SoundFX.unlock();
SoundFX.action();
Navigator.pop(ctx);
_showOnlineLobbyDialog(prefilledRoomCode: prefilledRoomCode);
},
child: Row(
children: [
const Icon(Icons.public_rounded, size: 30, color: Colors.lightBlueAccent),
const SizedBox(width: 12),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
tr('ОНЛАЙН ПО ПРИГЛАШЕНИЮ', 'ONLINE BY INVITE'),
style: const TextStyle(
fontSize: 15.5,
fontWeight: FontWeight.w900,
letterSpacing: 0.8,
),
),
const SizedBox(height: 2),
Text(
tr('Создать комнату или войти по коду / ссылке', 'Create a room or join with code / link'),
style: const TextStyle(
fontSize: 11.5,
fontWeight: FontWeight.w500,
color: Colors.white70,
),
),
],
),
),
const Icon(Icons.arrow_forward_ios_rounded, size: 18, color: Colors.white70),
],
),
),
),
],
),
),
);
},
);
},
);
}

void _showOnlineLobbyDialog({String? prefilledRoomCode}) {
    final TextEditingController nameCtrl = TextEditingController(text: 'ООА');
    final TextEditingController codeCtrl = TextEditingController(text: prefilledRoomCode ?? '');
    bool isCreating = prefilledRoomCode == null;
    final String generatedCode = (1000 + (DateTime.now().millisecondsSinceEpoch % 9000)).toString();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final String activeCode = isCreating ? generatedCode : codeCtrl.text.trim();
            final String inviteLink = '${Uri.base.origin}${Uri.base.path}?room=$activeCode';

            return AlertDialog(
              backgroundColor: Colors.blueGrey.shade900,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Colors.lightBlueAccent, width: 1.5),
              ),
              title: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 20),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showGameModeDialog();
                    },
                  ),
                  Expanded(
                    child: Text(
                      tr('ОНЛАЙН-КОМНАТА', 'ONLINE ROOM'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              content: SizedBox(
                width: 410,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Center(child: Text(tr('Создать комнату', 'Create Room'))),
                            selected: isCreating,
                            selectedColor: Colors.teal.shade600,
                            labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            onSelected: (_) => setDialogState(() => isCreating = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Center(child: Text(tr('Войти по коду', 'Join by Code'))),
                            selected: !isCreating,
                            selectedColor: Colors.blue.shade700,
                            labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            onSelected: (_) => setDialogState(() => isCreating = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: tr('Ваше имя в игре', 'Your Name'),
                        labelStyle: const TextStyle(color: Colors.white70),
                        filled: true,
                        fillColor: Colors.blueGrey.shade800,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (isCreating) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blueGrey.shade800,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.6)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              tr('Код вашей комнаты:', 'Your Room Code:'),
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              generatedCode,
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              inviteLink,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: codeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                        decoration: InputDecoration(
                          labelText: tr('Введите код приглашения', 'Enter Invite Code'),
                          labelStyle: const TextStyle(color: Colors.white70, letterSpacing: 0),
                          counterText: '',
                          filled: true,
                          fillColor: Colors.blueGrey.shade800,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              actions: [
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            tr(
                              'Комната $activeCode готова! Подключите Firebase Firestore для синхронизации устройств.',
                              'Room $activeCode ready! Connect Firebase Firestore to sync devices.',
                            ),
                          ),
                        ),
                      );
                    },
                    child: Text(
                      isCreating ? tr('ОТКРЫТЬ ЛОББИ', 'OPEN LOBBY') : tr('ПРИСОЕДИНИТЬСЯ', 'JOIN ROOM'),
                      style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmNewGameDialog({bool isInitial = false}) {
    if (isAnimating) return;
    int selectedCount = playerCount;
    BotDifficulty selectedDiff = difficulty;

    final List<TextEditingController> controllers = List.generate(4, (i) {
      final bool isSlotBot = i < isBot.length ? isBot[i] : i > 0;
      if (isSlotBot) {
        return TextEditingController(text: tr('Бот', 'Bot'));
      }
      String defaultName;
      if (i < playerNames.length &&
          !playerNames[i].startsWith('Бот') &&
          !playerNames[i].startsWith('Bot') &&
          !playerNames[i].startsWith('Игрок') &&
          !playerNames[i].startsWith('Player')) {
        defaultName = playerNames[i];
      } else {
        defaultName = i == 0 ? 'OOA' : tr('Игрок ${i + 1}', 'Player ${i + 1}');
      }
      return TextEditingController(text: defaultName);
    });
    final List<bool> slotIsBot = List.generate(4, (i) {
    if (i < isBot.length) return isBot[i];
      return i > 0;
    });
    final List<FocusNode> focusNodes = List.generate(4, (_) => FocusNode());
    setState(() => isGameStarted = false);
    showDialog(
      context: context,
      barrierDismissible: !isInitial,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            isInitial
                ? tr('Настройка игры', 'Game Setup')
                : tr('Новая игра', 'New Game'),
            style: const TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    tr('Количество игроков:', 'Number of players:'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [2, 3, 4].map((cnt) {
                      bool active = selectedCount == cnt;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            color: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected) ? Colors.teal.shade600 : Colors.white12,
                            ),
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                tr('$cnt игрока', '$cnt Players'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: active,
                            selectedColor: playerColors[0],
                            labelStyle: TextStyle(
                              color: active ? Colors.black : Colors.white70,
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (_) => setDialogState(() => selectedCount = cnt),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Участники и имена:', 'Players & Names:'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...List.generate(selectedCount, (i) {
                    final color = playerColors[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black, width: 1.2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: controllers[i],
                              focusNode: focusNodes[i],
                              enabled: !slotIsBot[i],
                              style: TextStyle(
                                color: slotIsBot[i] ? Colors.white54 : Colors.white,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: tr('Введите имя игрока', 'Enter player name'),
                                hintStyle: const TextStyle(color: Colors.white38),
                                border: InputBorder.none,
                                suffixIcon: slotIsBot[i]
                                    ? const Icon(Icons.lock_outline, size: 15, color: Colors.white38)
                                    : const Icon(Icons.edit, size: 15, color: Colors.white54),
                                suffixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ToggleButtons(
                            isSelected: [!slotIsBot[i], slotIsBot[i]],
                            onPressed: (btnIdx) {
                              setDialogState(() {
                                slotIsBot[i] = btnIdx == 1;
                                if (slotIsBot[i]) {
                                  controllers[i].text = tr('Бот', 'Bot');
                                } else {
                                  controllers[i].clear();
                                  WidgetsBinding.instance.addPostFrameCallback((_) {
                                    focusNodes[i].requestFocus();
                                  });
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            selectedColor: Colors.black,
                            fillColor: color,
color: Colors.white70,
constraints: const BoxConstraints(minHeight: 30, minWidth: 68),
children: [
Text(
tr('Человек', 'Human'),
style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
),
Text(
tr('Бот', 'Bot'),
style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
),
],
),
],
),
);
}),
                  const SizedBox(height: 10),
                  // 1. Выпадающее меню выбора темы игры
                  Row(
                    children: [
                      Text(
                        tr('Тема игры:', 'Game Theme:'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade700,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<BoardTheme>(
                              value: currentBoardTheme,
                              isExpanded: true,
                              dropdownColor: Colors.blueGrey.shade900,
                              icon: const Icon(
                                Icons.arrow_drop_down,
                                color: Colors.white,
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: BoardTheme.football,
                                  child: Text(tr('    ⚽    Футбол', '⚽    Football')),
                                ),
                                DropdownMenuItem(
                                  value: BoardTheme.cars,
                                  child: Text(tr('    🚗    Автомобили', '🚗    Cars')),
                                ),
                                DropdownMenuItem(
                                  value: BoardTheme.food,
                                  child: Text(tr('    🍔    Продукты', '🍔    Food')),
                                ),
                              ],
                              onChanged: (newTheme) {
                                if (newTheme != null) {
                                  setDialogState(
                                    () => currentBoardTheme = newTheme,
                                  );
                                  setState(() => _initBoard());
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 2. Текст и узкие кнопки сложности в ОДНУ строку
                  Row(
                    children: [
                      Text(
                        tr('Сложность ботов:', 'Bot difficulty:'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 3),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  color: WidgetStateProperty.resolveWith(
                                    (states) => states.contains(WidgetState.selected)
                                        ? Colors.teal.shade600
                                        : Colors.white12,
                                  ),
                                  label: SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      tr('Простой', 'Easy'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  selected: selectedDiff == BotDifficulty.easy,
                                  selectedColor: Colors.teal.shade600,
                                  labelStyle: TextStyle(
                                    color: selectedDiff == BotDifficulty.easy
                                        ? Colors.white
                                        : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (_) => setDialogState(
                                    () => selectedDiff = BotDifficulty.easy,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 3),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  color: WidgetStateProperty.resolveWith(
                                    (states) => states.contains(WidgetState.selected)
                                        ? Colors.teal.shade600
                                        : Colors.white12,
                                  ),
                                  label: SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      tr('Сложный', 'Hard'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  selected: selectedDiff == BotDifficulty.hard,
                                  selectedColor: Colors.teal.shade600,
                                  labelStyle: TextStyle(
                                    color: selectedDiff == BotDifficulty.hard
                                        ? Colors.white
                                        : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (_) => setDialogState(
                                    () => selectedDiff = BotDifficulty.hard,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
),
),
),

          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          actions: [
            Row(
              children: [
                // Кнопка НАЗАД слева
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      SoundFX.step();
                      Navigator.pop(ctx);
                      _showGameModeDialog();
                    },
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                    label: Text(
                      tr('НАЗАД', 'BACK'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Золотая кнопка НАЧАТЬ ИГРУ справа
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00897B), Color(0xFF00BFA5)],
                      ),
                      border: Border.all(color: Colors.amberAccent, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amberAccent.withValues(alpha: 0.55),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                        BoxShadow(
                          color: const Color(0xFF00BFA5).withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        SoundFX.unlock();
                        if (!slotIsBot.take(selectedCount).contains(false)) {
                          SoundFX.alert();
                          return;
                        }
                        final finalNames = List.generate(selectedCount, (i) {
                          final raw = controllers[i].text.trim();
                          if (slotIsBot[i]) {
                            return tr('Бот', 'Bot');
                          }
                          if (raw.isEmpty) {
                            return i == 0 ? 'OOA' : tr('Игрок ${i + 1}', 'Player ${i + 1}');
                          }
                          return raw;
                        });
                        final finalBots = slotIsBot.take(selectedCount).toList();
                        Navigator.pop(ctx);
                        _startNewGame(
                          count: selectedCount,
                          names: finalNames,
                          bots: finalBots,
                          chosen: selectedDiff,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        tr('НАЧАТЬ ИГРУ', 'START GAME'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
  for (int i = 0; i < playerCount; i++) {
    final name = _playerName(i);
    if (msg.contains(name)) {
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

  await SoundFX.action();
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
    await SoundFX.alert();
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
    await SoundFX.action();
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
        await SoundFX.alert();
        setState(() => jailTurns[p] = attempt);
        _addLog(tr(
          'Дубль не выпал (попытка $attempt из 3). ${_playerName(p)} остаётся в тюрьме.',
          'No doubles (attempt $attempt of 3). ${_playerName(p)} stays in jail.',
        ));
        await Future.delayed(const Duration(milliseconds: 700));
        _endTurn();
        return;
      } else {
        await SoundFX.alert();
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

  setState(() => movingPlayerIndex = p);
  await Future.delayed(const Duration(milliseconds: 120));

  for (int i = 0; i < steps; i++) {
    await Future.delayed(const Duration(milliseconds: 160));
    await SoundFX.step();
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
      await Future.delayed(const Duration(milliseconds: 150));
      await SoundFX.coinBonus();
      await Future.delayed(const Duration(milliseconds: 350));
    }
  }
    await Future.delayed(const Duration(milliseconds: 220));
    setState(() => movingPlayerIndex = null);
    await _handleTile(p, board[positions[p]]);
  } catch (_) {
    if (mounted) {
      setState(() {
        isAnimating = false;
        isRollingDice = false;
        movingPlayerIndex = null;
        preparingPlayerIndex = null;
      });
    }
  }
}

Future _handleTile(int p, BoardTile tile) async {
if (tile.type == TileType.property) {
if (tile.owner == null) {
bool bought = false;
int reserve = difficulty == BotDifficulty.easy ? 320 : 160;
if (!isBot[p] && money[p] >= tile.price) {
bool buy = await _askBuyDialog(p, tile);
if (buy) {
await SoundFX.playFanfare();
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
}} else if (isBot[p] &&
    (difficulty == BotDifficulty.easy
        ? (money[p] >= tile.price && _rng.nextInt(2) == 1)
        : (money[p] >= tile.price + reserve))) {
  await SoundFX.playFanfare();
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
    await SoundFX.step();
    _addLog(tr(
      '${_playerName(p)} отказывается от покупки «${tile.name}».',
      '${_playerName(p)} declines buying "${tile.name}".',
    ));
    await Future.delayed(const Duration(milliseconds: 450));
  }

    } else if (tile.owner != p && !tile.isMortgaged) {
      int rent = _calculateRent(tile);
      int owner = tile.owner!;
      await SoundFX.coinBonus();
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
await SoundFX.alert();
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
await SoundFX.action();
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
  await SoundFX.alert();
  setState(() {
    positions[p] = 11;
    inJail[p] = true;
    jailTurns[p] = 0;
  });
  _addLog(tr(
    '${_playerName(p)} отправляется в тюрьму!',
    '${_playerName(p)} goes to jail!',
  ));
} else if (tile.type == TileType.start) {
  await SoundFX.coinBonus();
  setState(() {
    money[p] += 25;
  });
  _addLog(tr(
    'Точная остановка на поле «СТАРТ»: ${_playerName(p)} получает дополнительный бонус +25',
    'Exact landing on "GO": ${_playerName(p)} gets an extra +25 bonus',
  ));
}
if (isBot[p]) {
_botManageProperties(p);
}
if (_totalNetWorth(p) < 0) {
await SoundFX.alert();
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
setState(() => isAnimating = false);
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
      description = tr(
        'Отправляйтесь на поле «${board[target1].name}»! Если это поле свободно — можете его купить, если занято — заплатите аренду.',
        'Advance to "${board[target1].name}"! If this space is unowned, you may buy it; if owned, pay rent.',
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
await SoundFX.action();
}
} else {
await SoundFX.sadTrombone();
}
_addLog('${tr('Шанс', 'Chance')} (${_playerName(p)}): $description');
if (cardIdx == 9) {
setState(() {
positions[p] = 11;
inJail[p] = true;
jailTurns[p] = 0;
});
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
await Future.delayed(const Duration(milliseconds: 140));
await SoundFX.step();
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
await SoundFX.coinBonus();
await Future.delayed(const Duration(milliseconds: 300));
}
}
await Future.delayed(const Duration(milliseconds: 220));
setState(() => movingPlayerIndex = null);
if (targetIdx != 0) {
await _handleTile(p, board[targetIdx]);
return true;
}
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
Future<void> _highlightTurnToken(int playerIdx) async {
  if (!mounted || !isGameStarted || isBankrupt[playerIdx]) return;
  setState(() => preparingPlayerIndex = playerIdx);
  await Future.delayed(const Duration(milliseconds: 460));
  if (!mounted) return;
  setState(() {
    if (preparingPlayerIndex == playerIdx) {
      preparingPlayerIndex = null;
    }
  });
}
Future _askBuyDialog(int p, BoardTile tile) async {
    final bool isHard = difficulty == BotDifficulty.hard;
    return await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: tile.color,
                    borderRadius: BorderRadius.circular(4),
                   ),
                ),
                const SizedBox(height: 10),
                if (tile.imagePath != null) ...[
                  Container(
                    width: 80,
                    height: 80,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tile.color, width: 3),
                    ),
                    child: Image.asset(tile.imagePath!, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  '${_playerName(p)}: ${tr('купить', 'buy')} ${tile.name}?',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            content: Text(
              '${tr('Цена', 'Price')}: ${tile.price}\n'
              '${tr('Базовая аренда', 'Base rent')}: ${tile.baseRent}\n'
              '${tile.canBuildHouses ? "${tr('Цена дома', 'House cost')}: ${tile.houseCost}\n" : ""}'
              '${tr('Ваш баланс', 'Your balance')}: ${money[p]}'
              '${isHard ? "\n\n${tr('(При нажатии «Пропустить» поле уйдёт на аукцион)', '(Clicking "Skip" puts the property up for auction)')}" : ""}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(isHard ? tr('Пропустить (Аукцион)', 'Skip (Auction)') : tr('Пропустить', 'Skip')),
              ),
              ElevatedButton(
                onPressed: () {
                  SoundFX.playFanfare();
                  Navigator.pop(ctx, true);
                },
                child: Text(tr('Купить', 'Buy')),
              ),
            ],
          ),
        ) ??
        false;
  }
void _showTileInfo(BoardTile tile) {
  if (tile.type != TileType.property) return;
  SoundFX.step();
  String ownerText = tile.owner == null ? tr('Свободна', 'Unowned') : _playerName(tile.owner!);
  int currentRent = tile.owner == null ? tile.baseRent : _calculateRent(tile);
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: tile.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 10),
          if (tile.imagePath != null) ...[
            Container(
              width: 80,
              height: 80,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tile.color, width: 3),
              ),
              child: Image.asset(tile.imagePath!, fit: BoxFit.contain),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            tile.name,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${tr('Цена покупки', 'Purchase price')}: ${tile.price}\n'
            '${tr('Текущая аренда', 'Current rent')}: $currentRent\n'
            '${tile.canBuildHouses ? "${tr('Стоимость филиала', 'Branch cost')}: ${tile.houseCost}\n${tr('Филиалов', 'Branches')}: ${tile.houses == 5 ? tr("Отель (5 из 5)", "Hotel (5 of 5)") : "${tile.houses} ${tr('из 5', 'of 5')}"}\n" : ""}'
            '${tr('Статус', 'Status')}: ${tile.isMortgaged ? tr("Заложена", "Mortgaged") : tr("Активна", "Active")}',
          ),
          const SizedBox(height: 12),
          Text(
            '${tr('Владелец', 'Owner')}: $ownerText',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: tile.owner != null ? _colorOf(tile.owner!) : Colors.white,
            ),
          ),
        ],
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
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
    ),
  );
}

void _openTradeDialog(int initiator) {
final partners = [
for (int i = 0; i < playerCount; i++)
if (i != initiator && !isBankrupt[i] && _countProperties(i) > 0) i
];
if (partners.isEmpty) return;
int partner = partners.first;
final myAvailable = board.where((t) => t.owner == initiator && t.houses == 0).toList();
List partnerAvailable = board.where((t) => t.owner == partner && t.houses == 0).toList();
BoardTile? selectedMyTile = myAvailable.isNotEmpty ? myAvailable.first : null;
BoardTile? selectedPartnerTile = partnerAvailable.isNotEmpty ? partnerAvailable.first : null;
int cashOffer = 0;
String statusMessage = tr('Выберите поля для обмена и размер доплаты.', 'Select properties to trade and cash offer.');
showDialog(
context: context,
builder: (ctx) => StatefulBuilder(
builder: (context, setDialogState) {
int myOfferValue =
(selectedMyTile != null ? (selectedMyTile!.isMortgaged ? selectedMyTile!.price ~/ 2 : selectedMyTile!.price) : 0) +
cashOffer;
int wantedValue = selectedPartnerTile != null
? (selectedPartnerTile!.isMortgaged ? selectedPartnerTile!.price ~/ 2 : selectedPartnerTile!.price)
: 0;
if (selectedPartnerTile != null && _wouldCompleteMonopoly(initiator, selectedPartnerTile!, selectedMyTile)) {
wantedValue = (wantedValue * 1.45).round();
}
if (selectedMyTile != null && _wouldCompleteMonopoly(partner, selectedMyTile!, selectedPartnerTile)) {
myOfferValue = (myOfferValue * 1.35).round();
}
if (selectedPartnerTile != null && _hasMonopoly(partner, selectedPartnerTile!.groupId)) {
wantedValue = (wantedValue * 2.5).round();
}
return AlertDialog(
title: Text('${tr('Сделка', 'Trade')} (${_playerName(initiator)})', style: const TextStyle(color: Colors.white, fontSize: 18)),
content: SizedBox(
width: 500,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
if (partners.length > 1) ...[
Text(tr('С кем заключаем сделку:', 'Trade partner:'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
const SizedBox(height: 6),
DropdownButtonFormField(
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
.map((pIdx) => DropdownMenuItem(
value: pIdx,
child: Text('${_playerName(pIdx)} (${isBot[pIdx] ? tr("Бот", "Bot") : tr("Игрок", "Human")}, ${tr("баланс", "balance")}: ${money[pIdx]})'),
))
.toList(),
onChanged: (val) {
if (val == null) return;
setDialogState(() {
partner = val;
partnerAvailable = board.where((t) => t.owner == partner && t.houses == 0).toList();
selectedPartnerTile = partnerAvailable.isNotEmpty ? partnerAvailable.first : null;
});
},
),
const SizedBox(height: 12),
],
Text('${tr('Вы отдаёте поле', 'You offer property')} (${_playerName(initiator)}):', style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
DropdownMenuItem<BoardTile?>(value: null, child: Text(tr('— Без поля (только деньги) —', '— No property (cash only) —'))),
...myAvailable.map(
(t) => DropdownMenuItem<BoardTile?>(
value: t,
child: Text('${t.name} (${tr('Цена', 'Price')}: ${t.price}${t.isMortgaged ? ", ${tr('залог', 'mortgaged')}" : ""})'),
),
),
],
onChanged: (val) => setDialogState(() => selectedMyTile = val),
),
const SizedBox(height: 14),
Text(
'${tr('Вы хотите получить от', 'You want from')} ${_playerName(partner)}:',
style: TextStyle(color: _colorOf(partner), fontWeight: FontWeight.bold, fontSize: 13),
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
DropdownMenuItem<BoardTile?>(value: null, child: Text(tr('— Без поля (продать своё за деньги) —', '— No property (sell yours for cash) —'))),
...partnerAvailable.map(
(t) => DropdownMenuItem<BoardTile?>(
value: t,
child: Text('${t.name} (${tr("Цена", "Price")}: ${t.price}${t.isMortgaged ? ", ${tr("залог", "mortgaged")}" : ""})'),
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
cashOffer >= 0 ? '${tr("Ваша доплата", "Your cash offer")}: +$cashOffer' : '${tr("Запрос денег", "Cash requested")}: ${cashOffer.abs()}',
style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 14),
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
child: Text(statusMessage, style: const TextStyle(color: Colors.white70, fontSize: 13)),
),
],
),
),
actions: [
TextButton(
  onPressed: () => Navigator.pop(ctx),
  child: Text(tr('Отмена', 'Cancel'),
  style: const TextStyle(color: Colors.white70)),
),
ElevatedButton.icon(
onPressed: (selectedMyTile == null && selectedPartnerTile == null)
? null
: () {
if (cashOffer > money[initiator]) {
SoundFX.alert();
setDialogState(() => statusMessage = tr('У вас недостаточно денег для такой доплаты.', 'You do not have enough cash for this offer.'));
return;
}
if (cashOffer < 0 && cashOffer.abs() > money[partner]) {
SoundFX.alert();
setDialogState(() => statusMessage = tr('У ${_playerName(partner)} нет столько наличных (${money[partner]}).', '${_playerName(partner)} does not have enough cash (${money[partner]}).'));
return;
}
if (!isBot[partner] || myOfferValue >= wantedValue) {
SoundFX.action();
setState(() {
if (selectedMyTile != null) selectedMyTile!.owner = partner;
if (selectedPartnerTile != null) selectedPartnerTile!.owner = initiator;
money[initiator] -= cashOffer;
money[partner] += cashOffer;
});
_addLog(
'${tr('Сделка', 'Trade')} (${_playerName(initiator)} ↔ ${_playerName(partner)}): ${selectedMyTile?.name ?? tr("деньги", "cash")} ↔ ${selectedPartnerTile?.name ?? tr("деньги", "cash")}${cashOffer != 0 ? " (${tr("доплата", "cash")}: $cashOffer)" : ""}',
);
              if (selectedPartnerTile != null) {
                _celebrateMonopolyIfCompleted(initiator, selectedPartnerTile!);
              }
              if (selectedMyTile != null) {
                _celebrateMonopolyIfCompleted(partner, selectedMyTile!);
              }
Navigator.pop(ctx);
} else {
SoundFX.alert();
int diff = wantedValue - myOfferValue;
setDialogState(() {
statusMessage =
tr('${_playerName(partner)} отклонил сделку: предложение невыгодно (увеличьте доплату примерно на $diff).', '${_playerName(partner)} declined the trade: unfair offer (increase cash by about $diff).');
});
}
},
icon: const Icon(Icons.handshake),
label: Text(isBot[partner] ? tr('Предложить игроку', 'Propose to Player') : tr('Подтвердить обмен', 'Confirm Trade')),
style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade600, foregroundColor: Colors.white),
),
],
);
},
),
);
}
void _openMyPropertiesSheet(int ownerIdx) {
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
    '${tr('Поля', 'Properties')}: ${_playerName(ownerIdx)}',
    style: const TextStyle(color: Colors.white, fontSize: 18)
  ),
  Text(
    '${tr('Баланс', 'Balance')}: ${money[ownerIdx]}',
    style: TextStyle(
      color: money[ownerIdx] < 0 ? Colors.redAccent : _colorOf(ownerIdx),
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
      style: const TextStyle(color: Colors.white70)
    )
  )
: ListView.builder(
itemCount: myProps.length,
itemBuilder: (context, idx) {
final tile = myProps[idx];
final hasMono = _hasMonopoly(ownerIdx, tile.groupId);
final canBuild = tile.canBuildHouses &&
hasMono &&
_canBuildEvenly(ownerIdx, tile) &&
money[ownerIdx] >= tile.houseCost;
final canSellHouse = tile.canBuildHouses && _canSellHouseEvenly(ownerIdx, tile);
final groupHasHouses = tile.groupId.isNotEmpty &&
board.any((t) => t.groupId == tile.groupId && t.houses > 0);
final canMortgage = !tile.isMortgaged && !groupHasHouses;
final redeemCost = (tile.price * 0.55).round();
final canRedeem = tile.isMortgaged && money[ownerIdx] >= redeemCost;
final sellPrice = (tile.price * 0.5).round();
final canSellTile = !tile.isMortgaged && tile.houses == 0 && !groupHasHouses;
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
decoration: BoxDecoration(color: tile.color, borderRadius: BorderRadius.circular(3)),
),
const SizedBox(width: 8),
Expanded(
child: Text(
'${tile.name} ${tile.isMortgaged ? "[${tr('ЗАЛОЖЕНА', 'MORTGAGED')}]" : ""}',
style: TextStyle(
color: tile.isMortgaged ? Colors.orangeAccent : Colors.white,
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
),
Text(
'${tr('Аренда', 'Rent')}: ${_calculateRent(tile)}',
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
: tr('Соберите весь цвет для домов', 'Collect full color set for houses'))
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
if (tile.canBuildHouses && hasMono && !tile.isMortgaged && tile.houses < 5)
ElevatedButton(
onPressed: canBuild
? () {
SoundFX.action();
setState(() {
tile.houses++;
money[ownerIdx] -= tile.houseCost;
});
setDialogState(() {});
_addLog(
tr(
  '${_playerName(ownerIdx)} построил ${tile.houses == 5 ? "ОТЕЛЬ" : "дом"} на «${tile.name}».',
  '${_playerName(ownerIdx)} built a ${tile.houses == 5 ? "HOTEL" : "house"} on "${tile.name}".',
));
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.green.shade700,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text(
tile.houses == 4 ? '${tr('Отель', 'Hotel')} (-${tile.houseCost})' : '+${tr('Дом', 'House')} (-${tile.houseCost})',
style: const TextStyle(fontSize: 12),
),
),
if (canSellHouse)
OutlinedButton(
onPressed: () {
SoundFX.step();
setState(() {
tile.houses--;
money[ownerIdx] += (tile.houseCost ~/ 2);
});
setDialogState(() {});
_addLog(tr(
  '${_playerName(ownerIdx)} продал филиал на «${tile.name}» (+${tile.houseCost ~/ 2}).',
  '${_playerName(ownerIdx)} sold a branch on "${tile.name}" (+${tile.houseCost ~/ 2}).',
));
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.amberAccent,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('-${tr('Дом', 'House')} (+${tile.houseCost ~/ 2})', style: const TextStyle(fontSize: 12)),
),
if (canMortgage)
OutlinedButton(
onPressed: () {
SoundFX.step();
setState(() {
tile.isMortgaged = true;
money[ownerIdx] += (tile.price ~/ 2);
});
setDialogState(() {});
_addLog(tr(
  '${_playerName(ownerIdx)} заложил «${tile.name}» (+${tile.price ~/ 2}).',
  '${_playerName(ownerIdx)} mortgaged "${tile.name}" (+${tile.price ~/ 2}).',
));
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.orangeAccent,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('${tr('Заложить', 'Mortgage')} (+${tile.price ~/ 2})', style: const TextStyle(fontSize: 12)),
),
if (tile.isMortgaged)
ElevatedButton(
onPressed: canRedeem
? () {
SoundFX.action();
setState(() {
tile.isMortgaged = false;
money[ownerIdx] -= redeemCost;
});
setDialogState(() {});
_addLog(tr(
  '${_playerName(ownerIdx)} выкупил «${tile.name}» за $redeemCost.',
  '${_playerName(ownerIdx)} redeemed "${tile.name}" for $redeemCost.',
));
}
: null,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.teal,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('${tr('Выкупить', 'Redeem')} (-$redeemCost)', style: const TextStyle(fontSize: 12)),
),
if (canSellTile)
OutlinedButton(
onPressed: () {
SoundFX.alert();
setState(() {
tile.owner = null;
tile.isMortgaged = false;
money[ownerIdx] += sellPrice;
});
setDialogState(() {});
_addLog(
tr(
  '${_playerName(ownerIdx)} продал «${tile.name}» в банк за +$sellPrice. Улица свободна!',
  '${_playerName(ownerIdx)} sold "${tile.name}" to the bank for +$sellPrice. Property is unowned!',
));
},
style: OutlinedButton.styleFrom(
foregroundColor: Colors.redAccent,
side: const BorderSide(color: Colors.redAccent),
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
),
child: Text('${tr('Продать в банк', 'Sell to bank')} (+$sellPrice)', style: const TextStyle(fontSize: 12)),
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
  void _showRulesDialog() {
    SoundFX.step();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.menu_book_rounded, color: Colors.amberAccent, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                tr('Правила и подсказки', 'Rules & Tips'),
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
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
                    '• За каждый проход через клетку «СТАРТ» вы получаете +200.\n'
                    '• Нажмите на любую клетку доски, чтобы посмотреть её цену, текущую аренду и владельца.',
                    '• Collect +200 every time you pass or land on "GO".\n'
                    '• Tap any tile on the board to view its price, current rent, and owner.',
                  ),
                ),
                _ruleSection(
                  tr('🔨 Покупка и аукцион (шаг +10)', '🔨 Buying & Auction (+10 step)'),
                  tr(
                    '• Встав на свободное поле, вы можете купить его по номиналу или отказаться.\n'
                    '• На уровне «Простой» при отказе поле просто остаётся свободным.\n'
                    '• На уровне «Cложный» при отказе сразу начинается аукцион с 50% цены и шагом ставки +10 для всех игроков.',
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

  Widget _ruleSection(String title, String body) {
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
    final int row = bIdx <= 11
        ? 9
        : (bIdx <= 20 ? 20 - bIdx : (bIdx <= 31 ? 0 : bIdx - 31));
    final int col = bIdx <= 11
        ? 11 - bIdx
        : (bIdx <= 20 ? 0 : (bIdx <= 31 ? bIdx - 20 : 11));
    final Offset boardTopLeft = boardBox.localToGlobal(Offset.zero);
    final double cellW = boardBox.size.width / 12;
    final double cellH = boardBox.size.height / 10;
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
          totalRentPotential += _calculateRent(t);
        }
      }
      final int netWorth = money[i] + assetsValue;
      return {
        'index': i,
        'name': _playerName(i),
        'color': _colorOf(i),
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
    // Сортируем участников по общему результату (капиталу) от большего к меньшему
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
                                    style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.3),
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
                height: 165,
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
                    colors: List.generate(playerCount, _colorOf),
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
      ]),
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

          final double flyT = (v / 0.37).clamp(0.0, 1.0);
          final double t = Curves.easeInOutCubic.transform(flyT);

          final double arcY = -45.0 * sin(t * pi);
          final Offset pos = Offset.lerp(widget.start, widget.end, t)! + Offset(0, arcY);

          final double scale = t < 0.35
              ? (1.0 + (t / 0.35) * 0.35)
              : (1.35 - ((t - 0.35) / 0.65) * 0.60);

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
class _NetWorthChartPainter extends CustomPainter {
  final List<List<int>> history;
  final List<Color> colors;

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
