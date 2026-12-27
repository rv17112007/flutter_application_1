import 'package:material_ui/material_ui.dart';
import 'game_enums.dart';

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

List<BoardTile> createInitialBoard([BoardTheme? theme]) {
  final activeTheme = theme ?? currentBoardTheme;
  switch (activeTheme) {
    case BoardTheme.football:
      return _createFootballBoard();
    case BoardTheme.cars:
      return _createCarsBoard();
    case BoardTheme.food:
      return _createFoodBoard();
  }
}

// ==================== 1. ФУТБОЛЬНАЯ ТЕМА (12x10) ====================
List<BoardTile> _createFootballBoard() {
  return [
    // Нижний ряд справа налево: индексы 0..11 (12 клеток)
    BoardTile(name: '${tr('СТАРТ', 'GO')}\n+200', type: TileType.start),
    BoardTile(
      name: tr('Рим Волки', 'Rome Wolves'),
      type: TileType.property,
      color: Colors.brown,
      groupId: 'brown',
      price: 60,
      baseRent: 10,
      houseCost: 50,
      imagePath: 'assets/Football/rome_wolves.png',
    ),
    BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
    BoardTile(
      name: tr('Неаполь Голубые', 'Naples Blues'),
      type: TileType.property,
      color: Colors.brown,
      groupId: 'brown',
      price: 60,
      baseRent: 12,
      houseCost: 50,
      imagePath: 'assets/Football/naples_blues.png',
    ),
    BoardTile(name: '${tr('Налог', 'Tax')}\n-100', type: TileType.tax, price: 100),
    BoardTile(
      name: tr('Стадион Уэмбли', 'Wembley Arena'),
      type: TileType.property,
      color: Colors.blue,
      groupId: 'railroad',
      price: 200,
      baseRent: 25,
      imagePath: 'assets/Football/stadium_wembley.png',
    ),
    BoardTile(
      name: tr('Титульный спонсор', 'Main Sponsor'),
      type: TileType.property,
      color: Colors.blueGrey.shade400,
      groupId: 'utility',
      price: 150,
      baseRent: 20,
      imagePath: 'assets/Football/main_sponsor.png',
    ),
    BoardTile(
      name: tr('Севилья Белые', 'Seville Whites'),
      type: TileType.property,
      color: const Color.fromARGB(255, 246, 122, 238),
      groupId: 'lightblue',
      price: 100,
      baseRent: 16,
      houseCost: 50,
      imagePath: 'assets/Football/seville_whites.png',
    ),
    BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
    BoardTile(
      name: tr('Валенсия Летучие', 'Valencia Bats'),
      type: TileType.property,
      color: const Color.fromARGB(255, 246, 122, 238),
      groupId: 'lightblue',
      price: 100,
      baseRent: 16,
      houseCost: 50,
      imagePath: 'assets/Football/valencia_bats.png',
    ),
    BoardTile(
      name: tr('Атлетико Мадрид', 'Madrid Red-Whites'),
      type: TileType.property,
      color: const Color.fromARGB(255, 246, 122, 238),
      groupId: 'lightblue',
      price: 120,
      baseRent: 20,
      houseCost: 50,
      imagePath: 'assets/Football/madrid_red_whites.png',
    ),
    // Нижний левый угол: индекс 11
    BoardTile(name: tr('ТЮРЬМА', 'Jail'), type: TileType.jail, imagePath: 'assets/jail.png'),

    // Левый столбец снизу вверх: индексы 12..19 (8 клеток)
    BoardTile(
      name: tr('Лион Львы', 'Lyon Lions'),
      type: TileType.property,
      color: Colors.purple,
      groupId: 'darkred',
      price: 140,
      baseRent: 24,
      houseCost: 100,
      imagePath: 'assets/Football/lyon_lions.png',
    ),
    BoardTile(
      name: tr('Марсель Южане', 'Marseille South'),
      type: TileType.property,
      color: Colors.purple,
      groupId: 'darkred',
      price: 140,
      baseRent: 24,
      houseCost: 100,
      imagePath: 'assets/Football/marseille_south.png',
    ),
    BoardTile(
      name: tr('Париж Принцы', 'Paris Princes'),
      type: TileType.property,
      color: Colors.purple,
      groupId: 'darkred',
      price: 160,
      baseRent: 28,
      houseCost: 100,
      imagePath: 'assets/Football/dortmund_bees.png',
    ),
    BoardTile(
      name: tr('Стадион Сан-Сиро', 'San Siro Arena'),
      type: TileType.property,
      color: Colors.blue,
      groupId: 'railroad',
      price: 200,
      baseRent: 25,
      imagePath: 'assets/Football/stadium_sansiro.png',
    ),
    BoardTile(
      name: tr('Лейпциг Быки', 'Leipzig Bulls'),
      type: TileType.property,
      color: Colors.orange,
      groupId: 'orange',
      price: 180,
      baseRent: 32,
      houseCost: 100,
      imagePath: 'assets/Football/leipzig_bulls.png',
    ),
    BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
    BoardTile(
      name: tr('Дортмунд Шмели', 'Dortmund Bees'),
      type: TileType.property,
      color: Colors.orange,
      groupId: 'orange',
      price: 180,
      baseRent: 32,
      houseCost: 100,
      imagePath: 'assets/Football/paris_princes.png',
    ),
    BoardTile(
      name: tr('Мюнхен Красные', 'Munich Reds'),
      type: TileType.property,
      color: Colors.orange,
      groupId: 'orange',
      price: 200,
      baseRent: 36,
      houseCost: 100,
      imagePath: 'assets/Football/munich_reds.png',
    ),

    // Верхний ряд слева направо: индексы 20..31 (12 клеток)
    BoardTile(name: tr('ПАРКОВКА', 'Parking'), type: TileType.parking),
    BoardTile(
      name: tr('Ломбардия Змеи', 'Lombardy Snakes'),
      type: TileType.property,
      color: Colors.red,
      groupId: 'red',
      price: 220,
      baseRent: 40,
      houseCost: 150,
      imagePath: 'assets/Football/lombardy_snakes.png',
    ),
    BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
    BoardTile(
      name: tr('Милан Дьяволы', 'Milan Devils'),
      type: TileType.property,
      color: Colors.red,
      groupId: 'red',
      price: 220,
      baseRent: 40,
      houseCost: 150,
      imagePath: 'assets/Football/milan_devils.png',
    ),
    BoardTile(
      name: tr('Турин Зебры', 'Turin Zebras'),
      type: TileType.property,
      color: Colors.red,
      groupId: 'red',
      price: 240,
      baseRent: 44,
      houseCost: 150,
      imagePath: 'assets/Football/turin_zebras.png',
    ),
    BoardTile(
      name: tr('Арена Камп Ноу', 'Camp Nou Arena'),
      type: TileType.property,
      color: Colors.blue,
      groupId: 'railroad',
      price: 200,
      baseRent: 25,
      imagePath: 'assets/Football/stadium_campnou.png',
    ),
    BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
    BoardTile(
      name: tr('Лондон Канониры', 'London Gunners'),
      type: TileType.property,
      color: Colors.amber.shade700,
      groupId: 'yellow',
      price: 260,
      baseRent: 48,
      houseCost: 150,
      imagePath: 'assets/Football/london_gunners.png',
    ),
    BoardTile(
      name: tr('Лондон Синие', 'London Blues'),
      type: TileType.property,
      color: Colors.amber.shade700,
      groupId: 'yellow',
      price: 260,
      baseRent: 48,
      houseCost: 150,
      imagePath: 'assets/Football/london_blues.png',
    ),
    BoardTile(
      name: tr('Спорт ТВ', 'TV Sports'),
      type: TileType.property,
      color: Colors.blueGrey.shade400,
      groupId: 'utility',
      price: 150,
      baseRent: 20,
      imagePath: 'assets/Football/sports_tv.png',
    ),
    BoardTile(
      name: tr('Мерсисайд Красные', 'Merseyside Reds'),
      type: TileType.property,
      color: Colors.amber.shade700,
      groupId: 'yellow',
      price: 280,
      baseRent: 52,
      houseCost: 150,
      imagePath: 'assets/Football/merseyside_reds.png',
    ),
    // Верхний правый угол: индекс 31
    BoardTile(name: tr('В ТЮРЬМУ!', 'Go to Jail'), type: TileType.goToJail, imagePath: 'assets/gotojail.png'),

    // Правый столбец сверху вниз: индексы 32..39 (8 клеток)
    BoardTile(
      name: tr('Манчестер Дьяволы', 'Manchester Devils'),
      type: TileType.property,
      color: Colors.green,
      groupId: 'green',
      price: 300,
      baseRent: 58,
      houseCost: 200,
      imagePath: 'assets/Football/manchester_devils.png',
    ),
    BoardTile(
      name: tr('Манчестер Горожане', 'Manchester Citizens'),
      type: TileType.property,
      color: Colors.green,
      groupId: 'green',
      price: 300,
      baseRent: 58,
      houseCost: 200,
      imagePath: 'assets/Football/manchester_citizens.png',
    ),
    BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
    BoardTile(
      name: tr('Амстердам Аяксиды', 'Amsterdam Sons'),
      type: TileType.property,
      color: Colors.green,
      groupId: 'green',
      price: 320,
      baseRent: 62,
      houseCost: 200,
      imagePath: 'assets/Football/amsterdam_sons.png',
    ),
    BoardTile(
      name: tr('Арена Бернабеу', 'Bernabeu Arena'),
      type: TileType.property,
      color: Colors.blue,
      groupId: 'railroad',
      price: 200,
      baseRent: 25,
      imagePath: 'assets/Football/stadium_bernabeu.png',
    ),
    BoardTile(
      name: tr('Каталония Блауграна', 'Catalonia Blaugrana'),
      type: TileType.property,
      color: Colors.black87,
      groupId: 'indigo',
      price: 350,
      baseRent: 75,
      houseCost: 200,
      imagePath: 'assets/Football/catalonia.png',
    ),
BoardTile(name: '${tr('Суперналог', 'Super Tax')}\n-200', type: TileType.tax, price: 200),
BoardTile(
name: tr('Мадрид Короли', 'Madrid Royals'),
type: TileType.property,
color: Colors.black87,
groupId: 'indigo',
price: 400,
baseRent: 90,
houseCost: 200,
imagePath: 'assets/Football/madrid_royals.png',
),
];
}
// ==================== 2. АВТОМОБИЛЬНАЯ ТЕМА (12x10) ====================
List<BoardTile> _createCarsBoard() {
return [
BoardTile(name: '${tr('СТАРТ', 'GO')}\n+200', type: TileType.start),
BoardTile(name: 'Lada', type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 10, houseCost: 50),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Daewoo', type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 12, houseCost: 50),
BoardTile(name: '${tr('Налог', 'Tax')}\n-100', type: TileType.tax, price: 100),
BoardTile(name: tr('Трасса Монца', 'Monza Circuit'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: tr('Сеть АЗС', 'Fuel Network'), type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 20),
BoardTile(name: 'Renault', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 16, houseCost: 50),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Hyundai', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 16, houseCost: 50),
BoardTile(name: 'Kia', type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 120, baseRent: 20, houseCost: 50),
BoardTile(name: tr('ТЮРЬМА', 'Jail'), type: TileType.jail, imagePath: 'assets/jail.png'),
BoardTile(name: 'Skoda', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 24, houseCost: 100),
BoardTile(name: 'Mazda', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 24, houseCost: 100),
BoardTile(name: 'Volkswagen', type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 160, baseRent: 28, houseCost: 100),
BoardTile(name: tr('Трасса Сильверстоун', 'Silverstone'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: 'Honda', type: TileType.property, color: Colors.orange, groupId: 'orange', price: 180, baseRent: 32, houseCost: 100),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Toyota', type: TileType.property, color: Colors.orange, groupId: 'orange', price: 180, baseRent: 32, houseCost: 100),
BoardTile(name: 'Ford', type: TileType.property, color: Colors.orange, groupId: 'orange', price: 200, baseRent: 36, houseCost: 100),
BoardTile(name: tr('ПАРКОВКА', 'Parking'), type: TileType.parking),
BoardTile(name: 'Volvo', type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 40, houseCost: 150),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Lexus', type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 40, houseCost: 150),
BoardTile(name: 'Tesla', type: TileType.property, color: Colors.red, groupId: 'red', price: 240, baseRent: 44, houseCost: 150),
BoardTile(name: tr('Трасса Спа', 'Spa Circuit'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Audi', type: TileType.property, color: Colors.amber.shade700, groupId: 'yellow', price: 260, baseRent: 48, houseCost: 150),
BoardTile(name: 'BMW', type: TileType.property, color: Colors.amber.shade700, groupId: 'yellow', price: 260, baseRent: 48, houseCost: 150),
BoardTile(name: tr('Тюнинг-ателье', 'Tuning Studio'), type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 20),
BoardTile(name: 'Mercedes', type: TileType.property, color: Colors.amber.shade700, groupId: 'yellow', price: 280, baseRent: 52, houseCost: 150),
BoardTile(name: tr('В ТЮРЬМУ!', 'Go to Jail'), type: TileType.goToJail, imagePath: 'assets/go_to_jail.png'),
BoardTile(name: 'Porsche', type: TileType.property, color: Colors.green, groupId: 'green', price: 300, baseRent: 58, houseCost: 200),
BoardTile(name: 'Maserati', type: TileType.property, color: Colors.green, groupId: 'green', price: 300, baseRent: 58, houseCost: 200),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: 'Aston Martin', type: TileType.property, color: Colors.green, groupId: 'green', price: 320, baseRent: 62, houseCost: 200),
BoardTile(name: tr('Трасса Монако', 'Monaco Circuit'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: 'Lamborghini', type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 350, baseRent: 75, houseCost: 200),
BoardTile(name: '${tr('Суперналог', 'Super Tax')}\n-200', type: TileType.tax, price: 200),
BoardTile(name: 'Ferrari', type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 400, baseRent: 90, houseCost: 200),
];
}
// ==================== 3. ПРОДУКТОВАЯ ТЕМА (12x10) ====================
List<BoardTile> _createFoodBoard() {
return [
BoardTile(name: '${tr('СТАРТ', 'GO')}\n+200', type: TileType.start),
BoardTile(name: tr('Хлеб', 'Bread'), type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 10, houseCost: 50),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: tr('Вода', 'Water'), type: TileType.property, color: Colors.brown, groupId: 'brown', price: 60, baseRent: 12, houseCost: 50),
BoardTile(name: '${tr('Налог', 'Tax')}\n-100', type: TileType.tax, price: 100),
BoardTile(name: tr('Фермерский рынок', 'Farmers Market'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: tr('Пекарня', 'Bakery'), type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 20),
BoardTile(name: tr('Молоко', 'Milk'), type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 16, houseCost: 50),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: tr('Яйца', 'Eggs'), type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 100, baseRent: 16, houseCost: 50),
BoardTile(name: tr('Масло', 'Butter'), type: TileType.property, color: const Color.fromARGB(255, 246, 122, 238), groupId: 'lightblue', price: 120, baseRent: 20, houseCost: 50),
BoardTile(name: tr('ТЮРЬМА', 'Jail'), type: TileType.jail, imagePath: 'assets/jail.png'),
BoardTile(name: tr('Яблоки', 'Apples'), type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 24, houseCost: 100),
BoardTile(name: tr('Бананы', 'Bananas'), type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 140, baseRent: 24, houseCost: 100),
BoardTile(name: tr('Клубника', 'Strawberry'), type: TileType.property, color: Colors.purple, groupId: 'darkred', price: 160, baseRent: 28, houseCost: 100),
BoardTile(name: tr('Супермаркет', 'Supermarket'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: tr('Чай', 'Tea'), type: TileType.property, color: Colors.orange, groupId: 'orange', price: 180, baseRent: 32, houseCost: 100),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: tr('Кофе', 'Coffee'), type: TileType.property, color: Colors.orange, groupId: 'orange', price: 180, baseRent: 32, houseCost: 100),
BoardTile(name: tr('Какао', 'Cocoa'), type: TileType.property, color: Colors.orange, groupId: 'orange', price: 200, baseRent: 36, houseCost: 100),
BoardTile(name: tr('ПАРКОВКА', 'Parking'), type: TileType.parking),
BoardTile(name: tr('Сыр', 'Cheese'), type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 40, houseCost: 150),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: tr('Мёд', 'Honey'), type: TileType.property, color: Colors.red, groupId: 'red', price: 220, baseRent: 40, houseCost: 150),
BoardTile(name: tr('Оливковое масло', 'Olive Oil'), type: TileType.property, color: Colors.red, groupId: 'red', price: 240, baseRent: 44, houseCost: 150),
BoardTile(name: tr('Эко-лавка', 'Organic Store'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: tr('Пицца', 'Pizza'), type: TileType.property, color: Colors.amber.shade700, groupId: 'yellow', price: 260, baseRent: 48, houseCost: 150),
BoardTile(name: tr('Бургер', 'Burger'), type: TileType.property, color: Colors.amber.shade700, groupId: 'yellow', price: 260, baseRent: 48, houseCost: 150),
BoardTile(name: tr('Экспресс-доставка', 'Express Delivery'), type: TileType.property, color: Colors.blueGrey.shade400, groupId: 'utility', price: 150, baseRent: 20),
BoardTile(name: tr('Суши', 'Sushi'), type: TileType.property, color: Colors.amber.shade700, groupId: 'yellow', price: 280, baseRent: 52, houseCost: 150),
BoardTile(name: tr('В ТЮРЬМУ!', 'Go to Jail'), type: TileType.goToJail, imagePath: 'assets/go_to_jail.png'),
BoardTile(name: tr('Лосось', 'Salmon'), type: TileType.property, color: Colors.green, groupId: 'green', price: 300, baseRent: 58, houseCost: 200),
BoardTile(name: tr('Стейк', 'Steak'), type: TileType.property, color: Colors.green, groupId: 'green', price: 300, baseRent: 58, houseCost: 200),
BoardTile(name: tr('Шанс', 'Chance'), type: TileType.chance, imagePath: 'assets/chance.png'),
BoardTile(name: tr('Краб', 'King Crab'), type: TileType.property, color: Colors.green, groupId: 'green', price: 320, baseRent: 62, houseCost: 200),
BoardTile(name: tr('Гастромаркет', 'Gastromarket'), type: TileType.property, color: Colors.blue, groupId: 'railroad', price: 200, baseRent: 25),
BoardTile(name: tr('Чёрная икра', 'Black Caviar'), type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 350, baseRent: 75, houseCost: 200),
BoardTile(name: '${tr('Суперналог', 'Super Tax')}\n-200', type: TileType.tax, price: 200),
BoardTile(name: tr('Белый трюфель', 'White Truffle'), type: TileType.property, color: Colors.black87, groupId: 'indigo', price: 400, baseRent: 90, houseCost: 200),
];
}