enum BotDifficulty { easy, hard }

bool isEnglish = false;

String tr(String ru, String en) => isEnglish ? en : ru;
