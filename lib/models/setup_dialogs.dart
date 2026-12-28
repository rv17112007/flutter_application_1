import 'package:material_ui/material_ui.dart';
import 'game_enums.dart';
import 'sound_fx.dart';

class SetupDialogs {
  static void showGameModeDialog({
    required BuildContext context,
    String? prefilledRoomCode,
    required List<String> playerNames,
    required VoidCallback onLanguageChanged,
    required VoidCallback onSelectLocalMode,
    required void Function(String code, String playerName, bool isHost) onOnlineReady,
  }) {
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
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                                if (playerNames.length >= 2 &&
                                    playerNames[1].startsWith('Bot')) {
                                  playerNames[1] = 'Бот 1';
                                }
                                onLanguageChanged();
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
                                if (playerNames.length >= 2 &&
                                    playerNames[1].startsWith('Бот')) {
                                  playerNames[1] = 'Bot 1';
                                }
                                onLanguageChanged();
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                          Navigator.pop(ctx);
                          onSelectLocalMode();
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
                                    tr(
                                      'Играть вдвоём–вчетвером или против ботов',
                                      'Play with friends locally or vs bots',
                                    ),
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
showOnlineLobbyDialog(
context: context,
prefilledRoomCode: prefilledRoomCode,
onBack: () => showGameModeDialog(
context: context,
prefilledRoomCode: prefilledRoomCode,
playerNames: playerNames,
onLanguageChanged: onLanguageChanged,
onSelectLocalMode: onSelectLocalMode,
onOnlineReady: onOnlineReady,
),
onOnlineReady: onOnlineReady,
);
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
tr(
'Создать комнату или войти по коду / ссылке',
'Create a room or join with code / link',
),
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



static void showOnlineLobbyDialog({
required BuildContext context,
String? prefilledRoomCode,
required VoidCallback onBack,
required void Function(String code, String playerName, bool isHost) onOnlineReady,
}) {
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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.public_rounded, color: Colors.lightBlueAccent, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    tr('ОНЛАЙН-КОМНАТА', 'ONLINE ROOM'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      letterSpacing: 1.0,
                    ),
                  ),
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
              actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
              actions: [
                Row(
                  children: [
                    // Кнопка НАЗАД слева
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          SoundFX.step();
                          Navigator.pop(ctx);
                          onBack();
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

                    // Кнопка ОТКРЫТЬ ЛОББИ / ПРИСОЕДИНИТЬСЯ справа
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1565C0), Color(0xFF283593)],
                          ),
                          border: Border.all(
                            color: Colors.lightBlueAccent,
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.lightBlueAccent.withValues(alpha: 0.4),
                              blurRadius: 12,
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
                          onPressed: () {
                            final pName = nameCtrl.text.trim().isEmpty
                                ? 'ООА'
                                : nameCtrl.text.trim();
                            if (activeCode.isEmpty) {
                              SoundFX.alert();
                              return;
                            }
                            Navigator.pop(ctx);
                            onOnlineReady(activeCode, pName, isCreating);
                          },
                          child: Text(
                            isCreating
                                ? tr('ОТКРЫТЬ ЛОББИ', 'OPEN LOBBY')
                                : tr('ПРИСОЕДИНИТЬСЯ', 'JOIN ROOM'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
);
},
);
},
);
}
static void showLocalSetupDialog({
required BuildContext context,
required bool isInitial,
required int initialPlayerCount,
required BotDifficulty initialDifficulty,
required List playerNames,
required List isBot,
required List playerColors,
required VoidCallback onThemeChanged,
required VoidCallback onBack,
required void Function({
required int count,
required List names,
required List bots,
required BotDifficulty chosen,
}) onStartGame,
}) {
int selectedCount = initialPlayerCount;
BotDifficulty selectedDiff = initialDifficulty;
final List controllers = List.generate(4, (i) {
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
final List slotIsBot = List.generate(4, (i) => i < isBot.length ? isBot[i] : i > 0);
final List focusNodes = List.generate(4, (_) => FocusNode());
showDialog(
context: context,
barrierDismissible: !isInitial,
builder: (ctx) => StatefulBuilder(
builder: (context, setDialogState) => AlertDialog(
title: Text(
isInitial ? tr('Настройка игры', 'Game Setup') : tr('Новая игра', 'New Game'),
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
(states) => states.contains(WidgetState.selected)
? Colors.teal.shade600
: Colors.white12,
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
child: DropdownButton(
value: currentBoardTheme,
isExpanded: true,
dropdownColor: Colors.blueGrey.shade900,
icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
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
setDialogState(() => currentBoardTheme = newTheme);
onThemeChanged();
}
},
),
),
),
),
],
),
const SizedBox(height: 8),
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
SizedBox(
height: 50,
child: OutlinedButton.icon(
onPressed: () {
SoundFX.step();
Navigator.pop(ctx);
onBack();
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
onStartGame(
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
}