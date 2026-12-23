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

List<BoardTile> createInitialBoard() {
  return [
    BoardTile(
      name: '${tr('СТАРТ', 'GO')}\n+200',
      type: TileType.start
    ),
    BoardTile(
      name: tr('Турин Зебры', 'Turin Zebras'),
      type: TileType.property,
      color: Colors.brown,
      groupId: 'brown',
      price: 60,
      baseRent: 10,
      houseCost: 50,
      imagePath: 'assets/turin_zebras.png'
    ),
    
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
