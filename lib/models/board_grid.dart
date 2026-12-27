import 'package:material_ui/material_ui.dart';
import 'board_icons.dart';
import 'board_tile.dart';
import 'game_enums.dart';
import 'game_widgets.dart';

class BoardGridWidget extends StatelessWidget {
  final bool isGameStarted;
  final List<BoardTile> board;
  final int playerCount;
  final List<int> positions;
  final List<bool> inJail;
  final List<bool> isBankrupt;
  final int currentPlayer;
  final int? preparingPlayerIndex;
  final int? movingPlayerIndex;
  final bool isDeclinedTile;
  final int freeParkingPot;
  final bool showCenterPanel;
  final Widget? centerPanel;
  final Color Function(int idx) colorOf;
  final String Function(int idx) tokenLabelOf;
  final int Function(BoardTile tile) calculateRent;
  final void Function(BoardTile tile) onTileTap;

  const BoardGridWidget({
    super.key,
    required this.isGameStarted,
    required this.board,
    required this.playerCount,
    required this.positions,
    required this.inJail,
    required this.isBankrupt,
    required this.currentPlayer,
    required this.preparingPlayerIndex,
    required this.movingPlayerIndex,
    this.isDeclinedTile = false,
    required this.freeParkingPot,
    required this.showCenterPanel,
    this.centerPanel,
    required this.colorOf,
    required this.tokenLabelOf,
    required this.calculateRent,
    required this.onTileTap,
  });

  (int row, int col) _boardIndexToGridCoords(int bIdx) {
    if (bIdx <= 10) return (10, 10 - bIdx);
    if (bIdx <= 20) return (20 - bIdx, 0);
    if (bIdx <= 30) return (0, bIdx - 20);
    return (bIdx - 30, 10);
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
        child: Text(
          tr('ОТЕЛЬ', 'HOTEL'),
          style: const TextStyle(
            fontSize: 7,
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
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

    final int topPlayer = movingPlayerIndex ?? currentPlayer;

    // Слева направо: сначала активный игрок (ОО), затем остальные по порядку (Бот 1, 2, 3)
    final ordered = [
      for (final idx in present)
        if (idx == topPlayer) idx,
      for (final idx in present)
        if (idx != topPlayer) idx,
    ];

    const double tokenSize = 24.0;
    const double step = 14.0;
    final double totalWidth = tokenSize + (ordered.length - 1) * step;

    return Center(
      child: SizedBox(
        width: totalWidth,
        height: tokenSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Рисуем с конца к началу, чтобы k = 0 (активный игрок) был самым верхним слоем
            for (int k = ordered.length - 1; k >= 0; k--)
              Positioned(
                left: k * step,
                top: 0,
                child: PlayerTokenWidget(
                  baseColor: colorOf(ordered[k]),
                  size: tokenSize,
                  isMoving: false,
                  isActive: isGameStarted && currentPlayer == ordered[k],
                  isPreparing: preparingPlayerIndex == ordered[k],
                  label: tokenLabelOf(ordered[k]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTileCard(int bIdx, {required bool isSteppedOn}) {
    final BoardTile tile = board[bIdx];
    return GestureDetector(
      onTap: () => onTileTap(tile),
      child: Container(
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: tile.isMortgaged ? Colors.grey.shade300 : Colors.white,
          borderRadius: BorderRadius.circular(4),
          boxShadow: isSteppedOn
              ? [
                  BoxShadow(
                    color: Colors.amberAccent.withValues(alpha: 0.95),
                    blurRadius: 14,
                    spreadRadius: 3,
                  ),
                  const BoxShadow(
                    color: Colors.black54,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
          border: Border.all(
            color: tile.owner != null
                ? colorOf(tile.owner!)
                : Colors.grey.shade500,
            width: tile.owner != null ? 4.0 : 2.0,
          ),
        ),
        child: Container(
          decoration: tile.owner != null
              ? BoxDecoration(
                  border: Border.all(color: Colors.black, width: 1.2),
                )
              : null,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                children: [
                  if (tile.type == TileType.property)
                    Container(
                      height: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tile.color,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(2),
                        ),
                      ),
                      child: tile.isMortgaged
                          ? Text(
                              tr('ЗАЛОГ', 'MORTG'),
                              style: const TextStyle(
                                fontSize: 7,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: _buildHousesIndicator(tile.houses),
                                ),
                                Text(
                                  tile.owner == null
                                      ? '${tile.price}'
                                      : '-:${calculateRent(tile)}',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black,
                                        offset: Offset(0.5, 0.8),
                                        blurRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: (tile.type == TileType.chance ||
                              tile.type == TileType.goToJail ||
                              tile.type == TileType.jail ||
                              tile.type == TileType.start ||
                              tile.type == TileType.parking ||
                              tile.type == TileType.tax ||
                              tile.imagePath != null)
                          ? EdgeInsets.zero
                          : const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 1,
                            ),
                      child: switch (tile.type) {
                        TileType.chance =>
                          AnimatedChanceIcon(imagePath: tile.imagePath),
                        TileType.goToJail =>
                          AnimatedGoToJailIcon(imagePath: tile.imagePath),
                        TileType.jail => AnimatedJailIcon(
                            imagePath: tile.imagePath,
                            hasPrisoners: inJail.any((isIn) => isIn),
                          ),
                        TileType.start => const AnimatedStartIcon(),
                        TileType.parking => const AnimatedParkingIcon(),
                        TileType.tax => AnimatedTaxIcon(title: tile.name),
                        _ => tile.imagePath != null
                            ? ClipRect(
                                child: Padding(
                                  padding: const EdgeInsets.all(2.0),
                                  child: Image.asset(
                                    tile.imagePath!,
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                    height: double.infinity,
                                  ),
                                ),
                              )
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
                  if (tile.type == TileType.parking && freeParkingPot > 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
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
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 2,
                child: _buildTokensOnTile(bIdx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double cellWidth = constraints.maxWidth / 11;
        final double cellHeight = constraints.maxHeight / 11;
        final int? activeTileIdx = isDeclinedTile
            ? null
            : (movingPlayerIndex != null
                ? positions[movingPlayerIndex!]
                : (isGameStarted ? positions[currentPlayer] : null));
        final bool isMoving = movingPlayerIndex != null;
        Alignment alignmentForCoords(int row, int col) {
          final double ax = col == 0 ? -1.0 : (col == 10 ? 1.0 : 0.0);
          final double ay = row == 0 ? -1.0 : (row == 10 ? 1.0 : 0.0);
          return Alignment(ax, ay);
        }

        // Сортируем индексы 0..39 так, чтобы активная клетка рисовалась последней (поверх остальных)
        final List<int> orderedTileIndices = [
          for (int i = 0; i < 40; i++)
            if (i != activeTileIdx) i,
          ?activeTileIdx,
        ];

        return Stack(
          clipBehavior: Clip.none,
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
            ),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade800,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                  ),
                                  child: Text(
                                    tr('МОНОПОЛИЯ', 'MONOPOLY'),
                                    style: const TextStyle(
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
                        ?centerPanel,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade800,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              tr('МОНОПОЛИЯ', 'MONOPOLY'),
                              style: const TextStyle(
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
            ...orderedTileIndices.map((bIdx) {
              final (row, col) = _boardIndexToGridCoords(bIdx);
              final bool isSteppedOn = bIdx == activeTileIdx;
              final double targetScale = !isSteppedOn
                  ? 1.0
                  : (isMoving ? 1.10 : 1.20);

              return Positioned(
                key: ValueKey('board_tile_$bIdx'),
                left: col * cellWidth,
                top: row * cellHeight,
                width: cellWidth,
                height: cellHeight,
                child: AnimatedScale(
                  scale: targetScale,
                  alignment: alignmentForCoords(row, col),
                  duration: Duration(milliseconds: isMoving ? 140 : 260),
                  curve: Curves.easeOutCubic,
                  child: _buildTileCard(bIdx, isSteppedOn: isSteppedOn),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
