enum BotDifficulty {
  easy, hard
}

enum BoardTheme {
  football,
  cars,
  food
}

BoardTheme currentBoardTheme = BoardTheme.football;

bool isEnglish = false;

String tr(String ru, String en) => isEnglish ? en : ru;
