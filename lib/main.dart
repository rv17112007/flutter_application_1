import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

void main() => runApp(const MonopolyApp());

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
      ),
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
  static final AudioPlayer _player = AudioPlayer();

  // Генератор WAV-звука в памяти (работает и в Chrome, и на iPad без MP3-файлов)
  static Uint8List _buildToneWav({
    required double freqStart,
    required double freqEnd,
    required int durationMs,
    double volume = 0.6,
    bool noiseBurst = false,
  }) {
    const int sampleRate = 22050;
    final int numSamples = (sampleRate * durationMs / 1000).round();
    final int dataSize = numSamples * 2;
    final bytes = ByteData(44 + dataSize);

    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    bytes.setUint32(40, dataSize, Endian.little);

    final rng = Random(42);
    double phase = 0;
    for (int i = 0; i < numSamples; i++) {
      double t = i / numSamples;
      double env = pow(1.0 - t, 1.8).toDouble();
      double freq = freqStart + (freqEnd - freqStart) * t;
      phase += 2 * pi * freq / sampleRate;
      double sample = sin(phase);
      if (noiseBurst) {
        sample = sample * 0.45 + (rng.nextDouble() * 2 - 1) * 0.55;
      }
      int val = (sample * env * volume * 32767).round().clamp(-32768, 32767);
      bytes.setInt16(44 + i * 2, val, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  static final Uint8List _stepWav = _buildToneWav(
    freqStart: 520,
    freqEnd: 240,
    durationMs: 45,
    volume: 0.45,
  );

  static final Uint8List _diceHitWav = _buildToneWav(
    freqStart: 380,
    freqEnd: 130,
    durationMs: 55,
    volume: 0.75,
    noiseBurst: true,
  );

  static final Uint8List _actionWav = _buildToneWav(
    freqStart: 580,
    freqEnd: 980,
    durationMs: 160,
    volume: 0.55,
  );

  static final Uint8List _alertWav = _buildToneWav(
    freqStart: 280,
    freqEnd: 140,
    durationMs: 240,
    volume: 0.65,
  );

  static Future<void> _playBytes(Uint8List data) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(BytesSource(data));
    } catch (_) {}
  }

  static Future<void> step() async => _playBytes(_stepWav);

  static Future<void> diceRoll() async {
    if (!enabled) return;
    final delays = List.of([55, 65, 80, 105, 145, 190]);
    for (final ms in delays) {
      await _playBytes(_diceHitWav);
      await Future.delayed(Duration(milliseconds: ms));
    }
  }
  static Future<void> action() async => _playBytes(_actionWav);
  static Future<void> alert() async => _playBytes(_alertWav);

  static Future<void> sadTrombone() async {
    if (!enabled) return;
    final notes = [
      (294.0, 285.0, 230),
      (277.0, 268.0, 230),
      (262.0, 253.0, 230),
      (247.0, 210.0, 620),
    ];
    for (int i = 0; i < notes.length; i++) {
      final n = notes[i];
      final data = _buildToneWav(
        freqStart: n.$1,
        freqEnd: n.$2,
        durationMs: n.$3,
        volume: 0.75,
      );
      await _playBytes(data);
      await Future.delayed(Duration(milliseconds: n.$3 + (i < 3 ? 45 : 0)));
    }
  }
  static Future<void> fireworks() async {
    if (!enabled) return;
    final notes = [
      (start: 523.25, end: 530.0, dur: 110, vol: 0.65, noise: false),
      (start: 659.25, end: 668.0, dur: 110, vol: 0.70, noise: false),
      (start: 783.99, end: 795.0, dur: 120, vol: 0.75, noise: false),
      (start: 1046.50, end: 1065.0, dur: 320, vol: 0.85, noise: false),
      (start: 1318.51, end: 1567.98, dur: 260, vol: 0.45, noise: true),
    ];

    for (final n in notes) {
      final data = _buildToneWav(
        freqStart: n.start,
        freqEnd: n.end,
        durationMs: n.dur,
        volume: n.vol,
        noiseBurst: n.noise,
      );
      await _playBytes(data);
      await Future.delayed(Duration(milliseconds: n.dur + 20));
    }
  }
  static Future<void> coinBonus() async {
    if (!enabled) return;
    final notes = [
      (start: 987.77, end: 995.0, dur: 110, vol: 0.85),
      (start: 1318.51, end: 1330.0, dur: 260, vol: 0.90),
    ];

    for (final n in notes) {
      final data = _buildToneWav(
        freqStart: n.start,
        freqEnd: n.end,
        durationMs: n.dur,
        volume: n.vol,
      );
      await _playBytes(data);
      await Future.delayed(Duration(milliseconds: n.dur + 25));
    }
  }
}

enum BotDifficulty { easy, hard }

bool isEnglish = false;
String tr(String ru, String en) => isEnglish ? en : ru;

class MonopolyGameScreen extends StatefulWidget {
  const MonopolyGameScreen({super.key});

  @override
  State<MonopolyGameScreen> createState() => _MonopolyGameScreenState();
}

class _MonopolyGameScreenState extends State<MonopolyGameScreen> {
  final Random _rng = Random();
  late List<BoardTile> board;

    static const List<Color> playerColors = [
    Color.fromARGB(255, 56, 151, 255),  // 1: Ярко-синий
    Color.fromARGB(255, 255, 213, 0),   // 2: Чистый жёлтый
    Color.fromARGB(255, 244, 67, 54),   // 3: Ярко-красный
    Color.fromARGB(255, 192, 92, 255),  // 4: Фиолетовый
  ];

  int playerCount = 2;
    List<String> playerNames = [tr('Игрок 1', 'Player 1'), tr('Бот 1', 'Bot 1')];
  List<bool> isBot = [false, true];
  List<int> positions = List.filled(2, 0);
  List<int> money = List.filled(2, 1500);
  List<bool> inJail = List.filled(2, false);
  List<bool> isBankrupt = List.filled(2, false);
  int? preparingPlayerIndex; // Фишка мигает и подпрыгивает перед стартом
  int? movingPlayerIndex;    // Фишка увеличенная в пути
  int freeParkingPot = 0;
  int currentPlayer = 0;
  int dice1 = 1;
  int dice2 = 1;
  bool isAnimating = false;
  bool isRollingDice = false;

   List<String> logs = [tr('Добро пожаловать в Монополию!', 'Welcome to Monopoly!')];

  static const String _saveKey = 'monopoly_saved_game_v2';
  BotDifficulty difficulty = BotDifficulty.hard;

  @override
  void initState() {
    super.initState();
    _initBoard();
    _loadSavedGame();
  }

  Color _colorOf(int idx) => playerColors[idx % playerColors.length];
  String _playerName(int idx) => idx < playerNames.length
      ? playerNames[idx]
      : (idx == 0 ? tr('Игрок 1', 'Player 1') : tr('Бот $idx', 'Bot $idx'));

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
          if (mounted) _confirmNewGameDialog(isInitial: true);
        });
        return;
      }
      final data = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        playerCount = data['playerCount'] ?? 2;
        playerNames = List<String>.from(data['playerNames'] ?? [tr('Игрок 1', 'Player 1'), tr('Бот 1', 'Bot 1')]);
        isBot = List<bool>.from(data['isBot'] ?? [false, true]);
        positions = List<int>.from(data['positions']);
        money = List<int>.from(data['money']);
        inJail = List<bool>.from(data['inJail']);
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
      });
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
      playerCount = count;
      playerNames = List<String>.from(names);
      isBot = List<bool>.from(bots);
      difficulty = chosen;
      positions = List.filled(count, 0);
      money = List.filled(count, 1500);
      inJail = List.filled(count, false);
      isBankrupt = List.filled(count, false);
      freeParkingPot = 0;
      currentPlayer = 0;
      dice1 = 1;
      dice2 = 1;
      isAnimating = false;
    logs = [
      tr(
        'Новая игра ($count игроков, ${chosen == BotDifficulty.easy ? "Новичок" : "Акула бизнеса"})! Ходит ${names[0]}.',
        'New game ($count players, ${chosen == BotDifficulty.easy ? "Rookie" : "Business Tycoon"})! ${names[0]}\'s turn.',
      ),
    ];
      _initBoard();
    });
    await _saveGame();
    if (isBot[0]) {
      Future.delayed(const Duration(milliseconds: 800), _takeTurn);
    }
  }

  void _confirmNewGameDialog({bool isInitial = false}) {
    if (isAnimating) return;
    int selectedCount = playerCount;
    BotDifficulty selectedDiff = difficulty;

    final List<TextEditingController> controllers = List.generate(4, (i) {
      String defaultName;
      if (i < playerNames.length) {
        defaultName = playerNames[i];
      } else {
        defaultName = i == 0 ? tr('Игрок 1', 'Player 1') : tr('Бот $i', 'Bot $i');
      }
      return TextEditingController(text: defaultName);
    });

    final List<bool> slotIsBot = List.generate(4, (i) {
      if (i < isBot.length) return isBot[i];
      return i > 0;
    });

    void applyLanguageNames(bool en) {
      isEnglish = en;
      for (int i = 0; i < 4; i++) {
        final txt = controllers[i].text.trim();
        if (en) {
          if (txt.startsWith('Игрок ')) {
            controllers[i].text = 'Player ${txt.substring(6)}';
          } else if (txt.startsWith('Бот ')) {
            controllers[i].text = 'Bot ${txt.substring(4)}';
          }
        } else {
          if (txt.startsWith('Player ')) {
            controllers[i].text = 'Игрок ${txt.substring(7)}';
          } else if (txt.startsWith('Bot ')) {
            controllers[i].text = 'Бот ${txt.substring(4)}';
          }
        }
      }
    }

    showDialog(
      context: context,
      barrierDismissible: !isInitial,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.blueGrey.shade900,
          title: Text(
            isInitial
                ? tr('Настройка партии', 'Game Setup')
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
                  Text(
                    tr('Язык игры / Language:', 'Language / Язык игры:'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ChoiceChip(
                            color: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected) ? Colors.teal.shade600 : Colors.white12,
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
                              setDialogState(() => applyLanguageNames(false));
                              setState(() => _initBoard());
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: ChoiceChip(
                          color: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected) ? Colors.teal.shade600 : Colors.white12,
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
                              setDialogState(() => applyLanguageNames(true));
                              setState(() => _initBoard());
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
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
                                final txt = controllers[i].text.trim();
                                if (slotIsBot[i]) {
                                  controllers[i].text = tr('Бот ${i + 1}', 'Bot ${i + 1}');
                                } else if (!slotIsBot[i] &&
                                    (txt.startsWith('Бот') || txt.startsWith('Bot'))) {
                                  controllers[i].text = tr('Игрок ${i + 1}', 'Player ${i + 1}');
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
Text(
tr('Сложность ботов:', 'Bot Difficulty:'),
style: const TextStyle(
color: Colors.white70,
fontWeight: FontWeight.bold,
fontSize: 13,
),
),
RadioGroup(
groupValue: selectedDiff,
onChanged: (v) {
if (v != null) {
setDialogState(() => selectedDiff = v);
}
},
child: Column(
children: [
RadioListTile(
dense: true,
value: BotDifficulty.easy,
activeColor: playerColors[0],
title: Text(
tr('Новичок', 'Rookie'),
style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
),
subtitle: Text(
tr(
'Редко строит дома, без аукциона при отказе',
'Rarely builds houses, no auction on skip',
),
style: const TextStyle(color: Colors.white60, fontSize: 11),
),
),
RadioListTile<BotDifficulty>(
dense: true,
value: BotDifficulty.hard,
activeColor: playerColors[1],
title: Text(
tr('Акула бизнеса', 'Business Tycoon'),
style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
),
subtitle: Text(
tr(
'Активно скупает улицы, строит отели, обязательный аукцион',
'Actively buys properties, builds hotels, mandatory auction',
),
style: const TextStyle(color: Colors.white60, fontSize: 11),
),
),
],
),
),
],
),
),
),
actions: [
if (!isInitial)
TextButton(
onPressed: () => Navigator.pop(ctx),
child: Text(
tr('Отмена', 'Cancel'),
style: const TextStyle(color: Colors.white70),
),
),
ElevatedButton(
onPressed: () {
if (!slotIsBot.take(selectedCount).contains(false)) {
SoundFX.alert();
return;
}
final finalNames = List.generate(selectedCount, (i) {
final raw = controllers[i].text.trim();
return raw.isEmpty
? (slotIsBot[i]
? tr('Бот ${i + 1}', 'Bot ${i + 1}')
: tr('Игрок ${i + 1}', 'Player ${i + 1}'))
: raw;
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
backgroundColor: Colors.teal.shade600,
foregroundColor: Colors.white,
),
child: Text(tr('Начать игру', 'Start Game')),
),
],
),
),
);
}
void _initBoard() {
board = [
BoardTile(name: '${tr('СТАРТ', 'GO')}\n+200', type: TileType.start),
BoardTile(name: 'Житная ул.', type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 10, houseCost: 50),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Нагатинская', type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 12, houseCost: 50),
BoardTile(name: '${tr('Налог', 'Tax')}\n-100', type: TileType.tax, price: 100),
BoardTile(name: 'Рижская ж/д', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: 'Варшавское ш.', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 18, houseCost: 50),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Огарева ул.', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 18, houseCost: 50),
BoardTile(name: 'Парковая ул.', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 120, baseRent: 22, houseCost: 50),
BoardTile(name: tr('ТЮРЬМА', 'Jail'), type: TileType.jail, imagePath: 'assets/jail.png'),
BoardTile(name: 'Полянка ул.', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 26, houseCost: 100),
BoardTile(name: 'Электросеть', type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 30),
BoardTile(name: 'Сретенка ул.', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 26, houseCost: 100),
BoardTile(name: 'Ростовская', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 160, baseRent: 30, houseCost: 100),
BoardTile(name: 'Курская ж/д', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: 'Рязанский пр.', type: TileType.property, color: const Color.fromARGB(255, 116, 26, 26), groupId: 'orange', price: 180, baseRent: 34, houseCost: 100),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Вавилова ул.', type: TileType.property, color: const Color.fromARGB(255, 116, 26, 26), groupId: 'orange', price: 180, baseRent: 34, houseCost: 100),
BoardTile(name: 'Рублевское ш.', type: TileType.property, color: const Color.fromARGB(255, 116, 26, 26), groupId: 'orange', price: 200, baseRent: 38, houseCost: 100),
BoardTile(name: tr('ПАРКОВКА', 'Parking'), type: TileType.parking),
BoardTile(name: 'Тверская ул.', type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 42, houseCost: 150),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Пушкинская', type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 42, houseCost: 150),
BoardTile(name: 'Маяковского', type: TileType.property, color: Colors.red, groupId: 'red', price: 240, baseRent: 46, houseCost: 150),
BoardTile(name: 'Казанская ж/д', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: 'Грузинский вал', type: TileType.property, color: Colors.yellow.shade700, groupId: 'yellow', price: 260, baseRent: 50, houseCost: 150),
BoardTile(name: 'Новинский б-р', type: TileType.property, color: Colors.yellow.shade700, groupId: 'yellow', price: 260, baseRent: 50, houseCost: 150),
BoardTile(name: 'Водопровод', type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 30),
BoardTile(name: 'Смоленская', type: TileType.property, color: Colors.yellow.shade700, groupId: 'yellow', price: 280, baseRent: 55, houseCost: 150),
BoardTile(name: tr('В ТЮРЬМУ', 'Go to Jail'), type: TileType.goToJail, imagePath: 'assets/gotojail.png'),
BoardTile(name: 'Щусева ул.', type: TileType.property, color: Colors.green.shade700, groupId: 'green', price: 300, baseRent: 60, houseCost: 200),
BoardTile(name: 'Гоголевский б-р', type: TileType.property, color: Colors.green.shade700, groupId: 'green', price: 300, baseRent: 60, houseCost: 200),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Кутузовский пр.', type: TileType.property, color: Colors.green.shade700, groupId: 'green', price: 320, baseRent: 65, houseCost: 200),
BoardTile(name: 'Ленинградская', type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 35),
BoardTile(name: '${tr('Налог', 'Tax')}\n-150', type: TileType.tax, price: 150),
BoardTile(name: 'Малая Бронная', type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 350, baseRent: 75, houseCost: 200),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Арбат', type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 400, baseRent: 90, houseCost: 200),
];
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
Future _takeTurn() async {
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
setState(() => isAnimating = true);
if (inJail[p]) {
  _addLog(tr(
    '${_playerName(p)} пропускает ход в тюрьме.',
    '${_playerName(p)} skips a turn in jail.',
  ));
      setState(() {
        inJail[p] = false;
      });
      await _saveGame();
      await SoundFX.alert();
      await Future.delayed(const Duration(milliseconds: 900));
      _endTurn();
      return;
}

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

    // 1. Фишка 3 раза мигает и подпрыгивает перед началом движения
    for (int b = 0; b < 3; b++) {
      setState(() => preparingPlayerIndex = p);
      await Future.delayed(const Duration(milliseconds: 110));
      setState(() => preparingPlayerIndex = null);
      await Future.delayed(const Duration(milliseconds: 90));
    }

    // 2. Увеличиваем фишку и двигаем по клеткам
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

      // Если фишка наступила на СТАРТ — делаем паузу, чисто проигрываем звук +200 и идём дальше
      if (nextPos == 0) {
        await Future.delayed(const Duration(milliseconds: 150));
        await SoundFX.coinBonus();
        await Future.delayed(const Duration(milliseconds: 350));
      }
    }
    // 3. Пауза на финише и возврат фишки к стандартному размеру
    await Future.delayed(const Duration(milliseconds: 220));
    setState(() => movingPlayerIndex = null);
    await _handleTile(p, board[positions[p]]);
  }
Future _handleTile(int p, BoardTile tile) async {
if (tile.type == TileType.property) {
if (tile.owner == null) {
bool bought = false;
int reserve = difficulty == BotDifficulty.easy ? 320 : 160;
if (!isBot[p] && money[p] >= tile.price) {
bool buy = await _askBuyDialog(p, tile);
if (buy) {
await SoundFX.action();
setState(() {
money[p] -= tile.price;
tile.owner = p;
});
      _addLog(tr(
        '${_playerName(p)} покупает «${tile.name}» за ${tile.price}.',
        '${_playerName(p)} buys "${tile.name}" for ${tile.price}.',
      ));

if (_hasMonopoly(p, tile.groupId)) {
        _addLog(tr(
          'Монополия! ${_playerName(p)} собирает всю цветовую группу!',
          'Monopoly! ${_playerName(p)} completes the entire color group!',
        ));

}
bought = true;
}
} else if (isBot[p] && money[p] >= tile.price + reserve) {
await SoundFX.action();
setState(() {
money[p] -= tile.price;
tile.owner = p;
});
    _addLog(tr(
      '${_playerName(p)} купил «${tile.name}» за ${tile.price}.',
      '${_playerName(p)} bought "${tile.name}" for ${tile.price}.',
    ));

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
    _addLog(tr(
      '${_playerName(p)} пропускает покупку «${tile.name}».',
      '${_playerName(p)} skips buying "${tile.name}".',
    ));
  }

} else if (tile.owner != p) {
if (tile.isMortgaged) {
    _addLog(tr(
      'Улица «${tile.name}» заложена — аренда не взимается.',
      '"${tile.name}" is mortgaged — no rent collected.',
    ));

} else {
await SoundFX.alert();
int owner = tile.owner!;
int rent = _calculateRent(tile);
setState(() {
money[p] -= rent;
money[owner] += rent;
});
  _addLog(tr(
    '${_playerName(p)} платит аренду $rent игроку ${_playerName(owner)}.',
    '${_playerName(p)} pays $rent rent to ${_playerName(owner)}.',
  ));

}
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
await _triggerChanceCard(p);
} else if (tile.type == TileType.goToJail) {
await SoundFX.alert();
setState(() {
positions[p] = 10;
inJail[p] = true;
});
    _addLog(tr(
      '${_playerName(p)} отправляется в тюрьму!',
      '${_playerName(p)} goes to jail!',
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
Future _triggerChanceCard(int p) async {
    final int moneyBefore = money[p];
int cardIdx = _rng.nextInt(10);
String title = tr('ШАНС!', 'CHANCE!');
String description = '';
bool isPositive = true;
int? moveToIndex;
bool passStartBonus = false;
switch (cardIdx) {
case 0:
description = tr('Отправляйтесь на поле «СТАРТ» и получите +200!', 'Advance to "GO" and collect +200!');
moveToIndex = 0;
passStartBonus = true;
break;
case 1:
  description = tr(
    'Отправляйтесь на случайное поле! Если это поле свободно — можете его купить, если занято — заплатите аренду.',
    'Advance to a random space! If this space is unowned, you may buy it; if owned, pay rent.',
  );
  int target1 = _rng.nextInt(40);
  while (target1 == positions[p] || board[target1].type == TileType.chance) {
    target1 = _rng.nextInt(40);
  }
  moveToIndex = target1;
  passStartBonus = true;
  break;
case 2:
  description = tr(
    'Отправляйтесь на случайное поле. Если пройдёте через «СТАРТ», получите +200.',
    'Advance to a random space. If you pass "GO", collect +200.',
  );
  int target2 = _rng.nextInt(40);
  while (target2 == positions[p] || board[target2].type == TileType.chance) {
    target2 = _rng.nextInt(40);
  }
  moveToIndex = target2;
  passStartBonus = true;
  break;
case 3:
description = tr(
      'Дорожные работы: вернитесь на 3 клетки назад!',
      'Road works: go back 3 spaces!',
    );
moveToIndex = (positions[p] - 3 + 40) % 40;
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
      description = tr(
        'Капитальный ремонт недвижимости: заплатите по 25 за каждый дом ($housesCount шт.) и по 100 за отель ($hotelsCount шт.) = -$repairCost.',
        'General property repairs: pay 25 for each house ($housesCount) and 100 for each hotel ($hotelsCount) = -$repairCost.',
      );

setState(() {
money[p] -= repairCost;
freeParkingPot += repairCost;
});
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

setState(() => money[p] += 150);
break;
case 6:
    description = tr(
      'Вы выиграли городской конкурс благоустройства! Получите приз +100.',
      'You have won a city beautification contest! Collect +100.',
    );

setState(() => money[p] += 100);
break;
case 7:
    description = tr(
      'Штраф за нарушение правил парковки: заплатите -75.',
      'Parking fine: pay -75.',
    );

setState(() {
money[p] -= 75;
freeParkingPot += 75;
});
isPositive = false;
break;
case 8:
    description = tr(
      'Оплата медицинских услуг: заплатите -100.',
      'Doctor’s fees: pay -100.',
    );

setState(() {
money[p] -= 100;
freeParkingPot += 100;
});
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

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
            builder: (ctx) => AlertDialog(

backgroundColor: Colors.blueGrey.shade900,
title: Row(
children: [
const Icon(Icons.help_outline_rounded, color: Colors.orangeAccent, size: 28),
const SizedBox(width: 10),
Text(title, style: const TextStyle(color: Colors.orangeAccent, fontSize: 18)),
],
),
content: Text(
'${tr('Игрок', 'Player')}: ${_playerName(p)}\n\n$description',

style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.3),
),
actions: [
ElevatedButton(
onPressed: () => Navigator.pop(ctx),
style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800, foregroundColor: Colors.white),
  child: Text(tr('Принять', 'Accept')),

),
],
      ), // AlertDialog
    );
if (cardIdx == 9) {
setState(() {
positions[p] = 10;
inJail[p] = true;
});
return;
}
if (moveToIndex != null) {
int oldPos = positions[p];
setState(() {
if (passStartBonus && moveToIndex! <= oldPos && moveToIndex != oldPos) {
money[p] += 200;
        _addLog(tr(
          '${_playerName(p)} получает +200 за прохождение Старта!',
          '${_playerName(p)} collects +200 for passing GO!',
        ));

}
positions[p] = moveToIndex!;
});
if (moveToIndex != 0) {
await _handleTile(p, board[moveToIndex]);
}
}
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
backgroundColor: Colors.blueGrey.shade900,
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
onPressed: () {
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
currentPlayer = next;
_saveGame();
});
if (isBot[currentPlayer] && !isBankrupt[currentPlayer]) {
Future.delayed(const Duration(milliseconds: 700), _takeTurn);
}
}
  Future _askBuyDialog(int p, BoardTile tile) async {
    final bool isHard = difficulty == BotDifficulty.hard;
    return await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Text('${_playerName(p)}: ${tr('купить', 'buy')} ${tile.name}?'),
            content: Text(
              '${tr('Цена', 'Price')}: ${tile.price} | ${tr('Базовая аренда', 'Base rent')}: ${tile.baseRent}\n'
              '${tile.canBuildHouses ? "${tr('Цена дома', 'House cost')}: ${tile.houseCost}\n" : ""}'
              '${tr('Ваш баланс', 'Your balance')}: ${money[p]}'
              '${isHard ? "\n\n${tr('(При нажатии «Пропустить» улица уйдёт на аукцион)', '(Clicking "Skip" puts the property up for auction)')}" : ""}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(isHard ? tr('Пропустить (Аукцион)', 'Skip (Auction)') : tr('Пропустить', 'Skip')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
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
title: Row(
children: [
Container(width: 18, height: 18, color: tile.color),
const SizedBox(width: 10),
Expanded(child: Text(tile.name)),
],
),
content: Text(
    '${tr('Цена покупки', 'Purchase price')}: ${tile.price}\n'
    '${tr('Текущая аренда', 'Current rent')}: $currentRent\n'
    '${tile.canBuildHouses ? "${tr('Стоимость филиала', 'Branch cost')}: ${tile.houseCost}\n${tr('Филиалов', 'Branches')}: ${tile.houses == 5 ? tr("Отель", "Hotel") : "${tile.houses}"}\n" : ""}'
    '${tr('Статус', 'Status')}: ${tile.isMortgaged ? tr("Заложена", "Mortgaged") : tr("Активна", "Active")}\n'
    '${tr('Владелец', 'Owner')}: $ownerText',
),
actions: [
  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Закрыть', 'Close'))),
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
String statusMessage = tr('Выберите улицы для обмена и размер доплаты.', 'Select properties to trade and cash offer.');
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
backgroundColor: Colors.blueGrey.shade900,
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
Text('${tr('Вы отдаёте улицу', 'You offer property')} (${_playerName(initiator)}):', style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
DropdownMenuItem<BoardTile?>(value: null, child: Text(tr('— Без улицы (только деньги) —', '— No property (cash only) —'))),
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
DropdownMenuItem<BoardTile?>(value: null, child: Text(tr('— Без улицы (продать свою за деньги) —', '— No property (sell yours for cash) —'))),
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
onPressed: () => setDialogState(() => cashOffer -= 50),
icon: const Icon(Icons.remove_circle_outline, color: Colors.white70),
),
IconButton(
onPressed: () => setDialogState(() => cashOffer += 50),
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
backgroundColor: Colors.blueGrey.shade900,
title: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
  Text(
    '${tr('Улицы', 'Properties')}: ${_playerName(ownerIdx)}',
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
      tr('У вас пока нет купленных улиц.', 'You do not own any properties yet.'),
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
actions: [
ElevatedButton(
onPressed: () {
Navigator.pop(ctx);
if (currentPlayer == ownerIdx && money[ownerIdx] >= 0 && !isAnimating) {
setState(() {});
}
},
      child: Text(tr('Готово', 'Done')),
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
backgroundColor: Colors.blueGrey.shade900,
      title: Text(tr('Игра окончена', 'Game Over'), style: const TextStyle(color: Colors.white)),
content: Text(
      '${tr('Победитель', 'Winner')}: ${_playerName(winnerIdx)}!',
style: TextStyle(color: _colorOf(winnerIdx), fontSize: 18, fontWeight: FontWeight.bold),
),
actions: [
ElevatedButton(
onPressed: () {
Navigator.pop(ctx);
_confirmNewGameDialog(isInitial: true);
},
      child: Text(tr('Новая партия', 'New Game')),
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
        backgroundColor: Colors.blueGrey.shade900,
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
                    'Покупайте улицы, собирайте цветовые монополии, стройте дома и отели, чтобы обанкротить соперников и остаться последним игроком с капиталом.',
                    'Buy properties, complete color monopolies, and build houses and hotels to bankrupt opponents and become the last player standing.',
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
                    '• Встав на свободную улицу, вы можете купить её по номиналу или отказаться.\n'
                    '• На уровне «Новичок» при отказе улица просто остаётся свободной.\n'
                    '• На уровне «Акула бизнеса» при отказе сразу начинается аукцион с 50% цены и шагом ставки +10 для всех игроков.',
                    '• When landing on an unowned property, you can buy it at list price or skip.\n'
                    '• In "Rookie" mode, a skipped property simply stays unowned.\n'
                    '• In "Business Tycoon" mode, skipping immediately starts an auction at 50% price with +10 bid increments for all players.',
                  ),
                ),
               _ruleSection(
                  tr('🏠 Монополия и равномерная застройка', '🏠 Monopoly & Even Building'),
                  tr(
                    '• Собрав все улицы одного цвета, вы получаете двойную базовую аренду.\n'
                    '• Дома строятся и продаются строго равномерно: разница между улицами одного цвета не может превышать 1 дом.',
                    '• Owning all properties of a color set doubles the base rent.\n'
                    '• Houses must be built and sold evenly: the difference between properties of the same color cannot exceed 1 house.',
                  ),
                ),
                _ruleSection(
                  tr('🏦 Залог и продажа в банк', '🏦 Mortgage & Selling to Bank'),
                  tr(
                    '• В меню «Мои улицы» можно заложить улицу за 50% цены (пока на цветовой группе нет домов). С заложенной улицы аренда не берётся, выкуп стоит 55%.\n'
                    '• Незаложенную улицу без домов можно продать обратно в банк за 50% стоимости.',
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
                    'Попав на клетку «В ТЮРЬМУ!» или вытянув арест в «Шансе», игрок переносится на клетку тюрьмы (на его карточке появляется 🔒) и пропускает свой следующий ход.',
                    'Landing on "GO TO JAIL" or drawing an arrest card in "Chance" sends you to Jail (🔒 badge appears) and skips your next turn.',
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isCompactOrPortrait =
                constraints.maxWidth < constraints.maxHeight || constraints.maxWidth < 760;

            if (isCompactOrPortrait) {
              return Padding(
                padding: const EdgeInsets.all(6.0),
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 1.0,
                      child: _buildBoardGrid(showCenterPanel: false),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _buildControlPanel(isCompact: true),
                    ),
                  ],
                ),
              );
            }

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: _buildBoardGrid(showCenterPanel: true),
                ),
              ),
            );
          },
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
Widget _buildTokensOnTile(int bIdx) {
final present = [
for (int i = 0; i < playerCount; i++)
if (!isBankrupt[i] && positions[i] == bIdx) i
];
if (present.isEmpty) return const SizedBox.shrink();
double size = present.length > 2 ? 15 : 20;
return Wrap(
  alignment: WrapAlignment.center,
  spacing: 2,
  runSpacing: 2,
  children: present.map((i) => _buildPlayerToken(_colorOf(i), size: size, playerIndex: i)).toList(),
);
}
Widget _buildBoardGrid({bool showCenterPanel = true}) {
return LayoutBuilder(
builder: (context, constraints) {
final double cellWidth = constraints.maxWidth / 11;
final double cellHeight = constraints.maxHeight / 11;
final double cellAspectRatio = cellWidth / cellHeight;
return Stack(
children: [
  Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      boxShadow: const [
        BoxShadow(
          color: Colors.black87,
          blurRadius: 18,
          offset: Offset(0, 14),
        ),
      ],
    ),
  child:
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
BoardTile tile = board[bIdx];
return GestureDetector(
onTap: () => _showTileInfo(tile),
child: Container(
margin: const EdgeInsets.all(1.5),
decoration: BoxDecoration(
color: tile.isMortgaged ? Colors.grey.shade300 : Colors.white,
borderRadius: BorderRadius.circular(4),
border: Border.all(
color: tile.owner != null ? _colorOf(tile.owner!) : Colors.grey.shade500,
width: tile.owner != null ? 4.0 : 2.0,
),
),
child: Container(
decoration: tile.owner != null
? BoxDecoration(border: Border.all(color: Colors.black, width: 1.2))
: null,
child: Column(
children: [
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
                    padding: (tile.type == TileType.chance ||
                            tile.type == TileType.goToJail ||
                            tile.type == TileType.jail ||
                            tile.type == TileType.start ||
                            tile.type == TileType.parking ||
                            tile.type == TileType.tax)
                        ? EdgeInsets.zero
                        : const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                    child: switch (tile.type) {
                      TileType.chance => AnimatedChanceIcon(imagePath: tile.imagePath),
                      TileType.goToJail => AnimatedGoToJailIcon(imagePath: tile.imagePath),
                      TileType.jail => AnimatedJailIcon(imagePath: tile.imagePath,
                          hasPrisoners: inJail.any((isIn) => isIn),
                        ),
                      TileType.start => const AnimatedStartIcon(),
                      TileType.parking => const AnimatedParkingIcon(),
                      TileType.tax => AnimatedTaxIcon(title: tile.name),
                      _ => tile.imagePath != null
                          ? Image.asset(tile.imagePath!, fit: BoxFit.contain)
                            : Text(
                                tile.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.4,
                                  height: 1.05,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                      },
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
      fontSize: 8.5,
      height: 1.0,
      fontWeight: tile.owner != null ? FontWeight.bold : FontWeight.w600,
      color: Colors.black,
    ),
  ),
_buildTokensOnTile(bIdx),
],
),
),
),
);
},
              ), // Container
            ), // Transform

            if (showCenterPanel)
              Center(
                child: FractionallySizedBox(
                  widthFactor: 9 / 11,
                  heightFactor: 9 / 11,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Stack(
                      children: [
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
                        _buildControlPanel(isCompact: false),
                      ],
                    ),
                  ),
                ),
              )
            else
              Center(
                child: FractionallySizedBox(
                  widthFactor: 8 / 11,
                  heightFactor: 8 / 11,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.14,
                      child: Transform.rotate(
                        angle: -0.45,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade800,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'МОНОПОЛИЯ',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
],
);
},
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
border: Border.all(color: Colors.blueGrey.shade700, width: 1.5),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Row(
children: [
...List.generate(playerCount, (i) {
return Expanded(
child: Padding(
padding: EdgeInsets.only(right: i == playerCount - 1 ? 0 : 6),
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
onPressed: !isAnimating ? () => _confirmNewGameDialog() : null,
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
  _diceBox(dice1, seedOffset: 0),
  const SizedBox(width: 10),
  _diceBox(dice2, seedOffset: 1),
  const SizedBox(width: 12),

Expanded(
child: ElevatedButton.icon(
  onPressed: (humanTurn && !isAnimating)
    ? () {
      SoundFX.step();
      _takeTurn();
    }
    : null,
    icon: Icon(
      inDebt
      ? Icons.warning_amber_rounded
      : (jailedTurn ? Icons.lock_clock : Icons.casino),
      size: 22,
    ),
                      label: Text(
                        inDebt
                            ? tr('ПОГАСИТЬ ДОЛГ', 'PAY DEBT')
                            : (jailedTurn
                                ? tr('ПРОПУСТИТЬ ХОД', 'SKIP TURN')
                                : (humanTurn
                                    ? '${tr('БРОСИТЬ', 'ROLL')} (${_playerName(currentPlayer)})'
                                    : '${tr('ХОД:', 'TURN:')} ${_playerName(currentPlayer)}')),
                        textAlign: TextAlign.center,
                      ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: inDebt
                        ? Colors.orange.shade800
                        : (jailedTurn ? Colors.red.shade700 : Colors.teal.shade600),
foregroundColor: Colors.white,
disabledBackgroundColor: Colors.blueGrey.shade700,
disabledForegroundColor: Colors.white54,
padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
),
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
label: Text(tr('Мои улицы', 'My Properties')),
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
fontSize: 12,
fontWeight: i == 0 ? FontWeight.w600 : FontWeight.normal,
color: i == 0 ? Colors.white : Colors.white60,
),
),
),
),
),
],
),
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
padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
decoration: BoxDecoration(
color: active ? color.withValues(alpha: 0.25) : Colors.blueGrey.shade800,
borderRadius: BorderRadius.circular(10),
border: Border.all(color: active ? color : Colors.blueGrey.shade700, width: 2),
),
child: Column(
children: [
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(isBot ? Icons.smart_toy_outlined : Icons.person, size: 12, color: color),
const SizedBox(width: 3),
Flexible(
child: Text(
title,
maxLines: 1,
overflow: TextOverflow.ellipsis,
style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: color),
),
),
],
),
const SizedBox(height: 2),
Text(
bankrupt ? tr('БАНКРОТ', 'BANKRUPT') : '$balance',
style: TextStyle(
fontSize: bankrupt ? 12 : 16,
fontWeight: FontWeight.w900,
color: bankrupt ? Colors.redAccent : Colors.white,
),
),
            Text(
              jailed && !bankrupt ? tr('🔒 В ТЮРЬМЕ', '🔒 IN JAIL') : '${tr('Улиц', 'Props')}: $propsCount',
              style: TextStyle(
                fontSize: 10,
                fontWeight: jailed && !bankrupt ? FontWeight.bold : FontWeight.normal,
                color: jailed && !bankrupt ? Colors.redAccent : Colors.white60,
              ),
            ),
],
),
),
);
}

  Widget _diceBox(int val, {int seedOffset = 0}) {
    final Map<int, List<int>> pipMap = {
      1: List.of([4]),
      2: List.of([2, 6]),
      3: List.of([2, 4, 6]),
      4: List.of([0, 2, 6, 8]),
      5: List.of([0, 2, 4, 6, 8]),
      6: List.of([0, 2, 3, 5, 6, 8]),
    };
    final activePips = pipMap[val] ?? List.of([4]);
    final bool isRed = val == 1 || val == 6;

    final double angle = isRollingDice
        ? ((val + seedOffset) % 2 == 0 ? 0.24 : -0.24)
        : 0.0;
    final double offsetY = isRollingDice ? -6.0 : 0.0;
    final double scale = isRollingDice ? 1.14 : 1.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOutBack,
      transformAlignment: Alignment.center,
      transform: Matrix4.identity()
        ..multiply(Matrix4.translationValues(0.0, offsetY, 0.0))
        ..rotateZ(angle)
        ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFE6E9EF),
            Color(0xFFC2C8D4),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        border: Border.all(
          color: isRollingDice ? Colors.amberAccent : Colors.white,
          width: isRollingDice ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isRollingDice
                ? Colors.amberAccent.withValues(alpha: 0.45)
                : Colors.black54,
            blurRadius: isRollingDice ? 12 : 6,
            offset: Offset(2, isRollingDice ? 8 : 4),
          ),
          const BoxShadow(
            color: Color(0xFF8C96A8),
            blurRadius: 0,
            offset: Offset(1.5, 2.5),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF4F6FA),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: 9,
          itemBuilder: (context, idx) {
            if (!activePips.contains(idx)) return const SizedBox.shrink();
            return Center(
              child: Container(
                width: 7.5,
                height: 7.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(0.3, 0.3),
                    colors: isRed
                        ? [const Color(0xFFFF5252), const Color(0xFF9E0000)]
                        : [const Color(0xFF455A64), const Color(0xFF101820)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.white,
                      blurRadius: 1,
                      offset: Offset(0.5, 0.5),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlayerToken(Color baseColor, {double size = 20, int? playerIndex}) {
    final bool isPreparing = playerIndex != null && preparingPlayerIndex == playerIndex;
    final bool isMoving = playerIndex != null && movingPlayerIndex == playerIndex;
    final bool isActive = isPreparing || isMoving;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutBack,
      // Фишка подпрыгивает вверх при мигании и парит во время хода
      transform: Matrix4.translationValues(
        0,
        isPreparing ? -8.0 : (isMoving ? -4.0 : 0.0),
        0,
      ),
      child: AnimatedScale(
        // Увеличиваем фишку перед стартом и держим большой весь путь до финиша
        scale: isPreparing ? 1.35 : (isMoving ? 1.45 : 1.0),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.35),
              radius: 0.85,
              colors: [
                Colors.white.withValues(alpha: 0.9),
                // Яркая вспышка при мигании перед началом движения
                isPreparing
                    ? Color.lerp(baseColor, Colors.white, 0.55)!
                    : baseColor,
                Color.lerp(baseColor, Colors.black, 0.45)!,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
            border: Border.all(
              color: isPreparing
                  ? Colors.amberAccent
                  : (isMoving ? Colors.white : Colors.black87),
              width: isActive ? 2.2 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isPreparing
                    ? Colors.amberAccent.withValues(alpha: 0.9)
                    : (isMoving
                        ? baseColor.withValues(alpha: 0.85)
                        : Colors.black54),
                blurRadius: isPreparing ? 12 : (isMoving ? 10 : 4),
                spreadRadius: isPreparing ? 3 : (isMoving ? 1.5 : 0),
                offset: Offset(1.5, isActive ? 5 : 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class AnimatedChanceIcon extends StatefulWidget {
  final String? imagePath;
  const AnimatedChanceIcon({super.key, this.imagePath});

  @override
  State<AnimatedChanceIcon> createState() => _AnimatedChanceIconState();
}

class _AnimatedChanceIconState extends State<AnimatedChanceIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double angleY = (t - 0.5) * 0.55; // 3D-поворот влево-вправо
        final double liftY = (t - 0.5) * -4.0; // лёгкое парение вверх-вниз
        final double scale = 0.96 + (t * 0.08); // мягкая пульсация
        return Transform(
          alignment: Alignment.center,
                transform: Matrix4.identity()
        ..setEntry(3, 2, 0.003)
        ..multiply(Matrix4.translationValues(0.0, liftY, 0.0))
        ..rotateY(angleY)
        ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
          child: child,
        );
      },
      child: Container(
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFD54F),
              Color(0xFFFF8F00),
              Color(0xFFE65100),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.deepOrange.withValues(alpha: 0.45),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
                child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: widget.imagePath != null
              ? Transform.scale(
                  scale: 1.04,
                  child: Image.asset(
                    widget.imagePath!,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                )
              : const Center(
                  child: Text(
                  '?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Color(0xFFBF360C),
                        offset: Offset(1.5, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                ),
        ),
                ),
      ),
    );
  }
}
class AnimatedGoToJailIcon extends StatefulWidget {
  final String? imagePath;
  const AnimatedGoToJailIcon({super.key, this.imagePath});

  @override
  State<AnimatedGoToJailIcon> createState() => _AnimatedGoToJailIconState();
}

class _AnimatedGoToJailIconState extends State<AnimatedGoToJailIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double tiltZ = sin(_controller.value * pi * 2) * 0.08;
        final double scale = 0.96 + (t * 0.07);
        final Color sirenColor = Color.lerp(
          const Color(0xFFD32F2F),
          const Color(0xFF1565C0),
          t,
        )!;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.003)
            ..rotateZ(tiltZ)
            ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
          child: Container(
            margin: EdgeInsets.zero,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  sirenColor.withValues(alpha: 0.85),
                  const Color(0xFF1A237E),
                  const Color(0xFF0D1333),
                ],
              ),
              border: Border.all(
                color: Color.lerp(Colors.redAccent, Colors.lightBlueAccent, t)!,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: sirenColor.withValues(alpha: 0.65),
                  blurRadius: 7,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
            child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: widget.imagePath != null
            ? Transform.scale(
                scale: 1.32,
                child: Image.asset(
                  widget.imagePath!,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
              )
            : const Center(
                child: Icon(
                  Icons.local_police_rounded,
                  color: Colors.amberAccent,
                  size: 28,
                ),
              ),
      ),
    ); // AnimatedBuilder
  }
}
class AnimatedStartIcon extends StatefulWidget {
  const AnimatedStartIcon({super.key});

  @override
  State<AnimatedStartIcon> createState() => _AnimatedStartIconState();
}

class _AnimatedStartIconState extends State<AnimatedStartIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double shiftX = (t - 0.5) * 5.0; // Плавный сдвиг стрелки вперёд

        return Container(
          width: double.infinity, // Растягиваем зелёный фон на всю ширину ячейки
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF66BB6A),
                Color(0xFF2E7D32),
                Color(0xFF1B5E20),
              ],
            ),
            border: Border.all(color: Colors.amberAccent, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.45),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tr('СТАРТ', 'GO'),
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.5,
                      height: 1.0,
                      shadows: [Shadow(color: Colors.black54, offset: Offset(1, 1), blurRadius: 2)],
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(-shiftX, 0), // Движение плавно влево
                    child: const RotatedBox(
                      quarterTurns: 2, // Стрелки указывают налево
                      child: Icon(
                        Icons.double_arrow_rounded,
                        color: Colors.amberAccent,
                        size: 16,
                      ),
                    ),
                  ),
                  const Text(
                    '+200',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.amberAccent,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  }

class AnimatedParkingIcon extends StatefulWidget {
  const AnimatedParkingIcon({super.key});

  @override
  State<AnimatedParkingIcon> createState() => _AnimatedParkingIconState();
}

class _AnimatedParkingIconState extends State<AnimatedParkingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double scale = 0.96 + (t * 0.08);

                return Container(
          width: double.infinity, // Растягиваем на всю ширину ячейки
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF42A5F5),
                Color(0xFF1565C0),
                Color(0xFF0D47A1),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.45),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: scale,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, offset: Offset(1, 2), blurRadius: 2),
                        ],
                      ),
                      child: const Text(
                        'P',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1565C0),
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr('ПАРКОВКА', 'Parking'),
                    style: TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AnimatedTaxIcon extends StatefulWidget {
  final String title;
  const AnimatedTaxIcon({super.key, required this.title});

  @override
  State<AnimatedTaxIcon> createState() => _AnimatedTaxIconState();
}

class _AnimatedTaxIconState extends State<AnimatedTaxIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String amount = widget.title.contains('150') ? '-150' : '-100';

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double angleY = (t - 0.5) * 0.45;
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFEF5350),
                Color(0xFFC62828),
                Color(0xFF8E0000),
              ],
            ),
            border: Border.all(color: Colors.amber.shade200, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.4),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.003)
                      ..rotateY(angleY),
                    child: const Icon(
                      Icons.monetization_on_rounded,
                      color: Colors.amberAccent,
                      size: 18,
                    ),
                  ),
                  Text(
                    tr('НАЛОГ', 'Tax'),
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.amberAccent,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
class FireworksOverlay extends StatefulWidget {
  final VoidCallback onComplete;
  const FireworksOverlay({super.key, required this.onComplete});

  @override
  State<FireworksOverlay> createState() => _FireworksOverlayState();
}

class _FireworksOverlayState extends State<FireworksOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_FireworkSpark> _sparks;

  @override
  void initState() {
    super.initState();
    final rnd = Random();
    final palette = [
      Colors.amberAccent,
      Colors.orangeAccent,
      Colors.cyanAccent,
      Colors.pinkAccent,
      Colors.lightGreenAccent,
      Colors.yellow,
    ];

    // Генерируем 3 залпа салюта в разных точках экрана
    final centers = [
      const Offset(0.32, 0.35),
      const Offset(0.68, 0.32),
      const Offset(0.50, 0.48),
    ];

    _sparks = [];
    for (int b = 0; b < centers.length; b++) {
      final delay = b * 0.16;
      for (int i = 0; i < 36; i++) {
        final angle = (2 * pi * i) / 36 + (rnd.nextDouble() - 0.5) * 0.18;
        final speed = 90.0 + rnd.nextDouble() * 140.0;
        _sparks.add(_FireworkSpark(
          origin: centers[b],
          angle: angle,
          speed: speed,
          delay: delay,
          size: 3.0 + rnd.nextDouble() * 3.5,
          color: palette[rnd.nextInt(palette.length)],
        ));
      }
    }

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..forward().whenComplete(widget.onComplete);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _FireworksPainter(
              progress: _controller.value,
              sparks: _sparks,
            ),
          );
        },
      ),
    );
  }
}

class _FireworkSpark {
  final Offset origin;
  final double angle;
  final double speed;
  final double delay;
  final double size;
  final Color color;

  _FireworkSpark({
    required this.origin,
    required this.angle,
    required this.speed,
    required this.delay,
    required this.size,
    required this.color,
  });
}

class _FireworksPainter extends CustomPainter {
  final double progress;
  final List<_FireworkSpark> sparks;

  _FireworksPainter({required this.progress, required this.sparks});

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in sparks) {
      if (progress < s.delay) continue;
      final localT = ((progress - s.delay) / (1.0 - s.delay)).clamp(0.0, 1.0);
      final ease = Curves.easeOutCubic.transform(localT);

      final cx = s.origin.dx * size.width;
      final cy = s.origin.dy * size.height;

      // Разлёт искр + лёгкое падение вниз под действием гравитации
      final dx = cos(s.angle) * s.speed * ease;
      final dy = sin(s.angle) * s.speed * ease + (localT * localT * 75.0);

      final alpha = (1.0 - localT).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = s.color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(cx + dx, cy + dy), s.size * (1.0 - localT * 0.4), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter oldDelegate) => true;
}
class AnimatedJailIcon extends StatefulWidget {
  final String? imagePath;
  final bool hasPrisoners;
  const AnimatedJailIcon({super.key, this.imagePath, required this.hasPrisoners});

  @override
  State<AnimatedJailIcon> createState() => _AnimatedJailIconState();
}

class _AnimatedJailIconState extends State<AnimatedJailIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double scale = 0.97 + (t * 0.06);
        final Color borderColor = widget.hasPrisoners
            ? Color.lerp(Colors.amberAccent, Colors.redAccent, t)!
            : const Color(0xFF90CAF9);

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.003)
            ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.hasPrisoners
                    ? [
                        const Color(0xFFE65100),
                        const Color(0xFF4527A0),
                        const Color(0xFF1A237E),
                      ]
                    : [
                        const Color(0xFF546E7A),
                        const Color(0xFF263238),
                        const Color(0xFF102027),
                      ],
              ),
              border: Border.all(
                color: borderColor,
                width: widget.hasPrisoners ? 1.6 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withValues(alpha: widget.hasPrisoners ? 0.6 : 0.35),
                  blurRadius: widget.hasPrisoners ? 7 : 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: widget.imagePath != null
            ? Transform.scale(
                scale: 1.15,
                child: Image.asset(
                  widget.imagePath!,
                  fit: BoxFit.fill,
                  width: double.infinity,
                  height: double.infinity,
                ),
              )
            : const Center(
                child: Icon(Icons.grid_on_rounded, color: Colors.white70, size: 22),
              ),
      ),
    );
  }
}
