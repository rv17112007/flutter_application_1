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

  Widget _buildHousesIndicator(int houses) {
    if (houses == 0) return const SizedBox.shrink();
    if (houses == 5) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        decoration: BoxDecoration(
          color: Colors.red.shade700,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: Colors.white, width: 0.7),
        ),
        child: const Text(
          '-✪-',
          style: TextStyle(
            fontSize: 8.0,
            fontWeight: FontWeight.w900,
            color: Colors.amberAccent,
            height: 1.0,
          ),
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        houses,
        (index) => Container(
          width: 6.5,
          height: 6.5,
          margin: const EdgeInsets.symmetric(horizontal: 0.4),
          decoration: BoxDecoration(
            color: Colors.lightGreenAccent,
            border: Border.all(color: Colors.black87, width: 0.7),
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
    const double tokenSize = 32.0;
    const double step = 18.0;
    final double totalWidth = tokenSize + (ordered.length - 1) * step;
    return Center(
      child: SizedBox(
        width: totalWidth,
        height: tokenSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Рисуем с конца к началу, чтобы k = 0 (активный игрок) был самым верхним слоем
            // Рисуем с конца к началу, чтобы k = 0 (активный игрок) был самым верхним слоем
            for (int k = ordered.length - 1; k >= 0; k--)
              Positioned(
                left: k * step,
                top: 0,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 1.0,
                    end: preparingPlayerIndex == ordered[k] ? 2.0 : 1.0,
                  ),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
builder: (context, scale, child) {
  final coords = coordsForIndex(bIdx);
  final double ax = coords.col == 0
      ? -1.0
      : (coords.col == gridCols - 1 ? 1.0 : 0.0);
  final double ay = coords.row == 0
      ? -1.0
      : (coords.row == gridRows - 1 ? 1.0 : 0.0);
  return Transform.scale(
    scale: scale,
    alignment: Alignment(ax, ay),
    child: child,
  );
},
                  child: PlayerTokenWidget(
                    baseColor: colorOf(ordered[k]),
                    size: tokenSize,
                    isMoving: false,
                    isActive: isGameStarted && currentPlayer == ordered[k],
                    isPreparing: preparingPlayerIndex == ordered[k],
                    label: tokenLabelOf(ordered[k]),
                  ),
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
                      height: 14,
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
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: _buildHousesIndicator(tile.houses),
                                ),
                              ),
                                Text(
                                  tile.owner == null
                                      ? '${tile.price}'
                                      : '-${calculateRent(tile)}',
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
                          child: Transform.scale(
                            scale: tile.groupId == 'railroad'
                                ? 1.20 // Было 1.38 — поставь 1.0 (стандартный размер) или 0.85, чтобы сделать ещё меньше
                                : (tile.groupId == 'utility' ? 1.38 : 1.0),
                            child: Image.asset(
                              tile.imagePath!,
                              fit: BoxFit.fitHeight,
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
                      margin: const EdgeInsets.only(bottom: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade700,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 1.0),
                      ),
                      child: Text(
                        '+$freeParkingPot',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 2),
                          ],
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
  static const int gridCols = 12;
  static const int gridRows = 10;

  static ({int row, int col}) coordsForIndex(int bIdx) {
    final int row = bIdx <= 11
        ? 9
        : (bIdx <= 20 ? 20 - bIdx : (bIdx <= 31 ? 0 : bIdx - 31));
    final int col = bIdx <= 11
        ? 11 - bIdx
        : (bIdx <= 20 ? 0 : (bIdx <= 31 ? bIdx - 20 : 11));
    return (row: row, col: col);
  }
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const int cols = gridCols;
        const int rows = gridRows;
        final double cellWidth = constraints.maxWidth / cols;
        final double cellHeight = constraints.maxHeight / rows;
        final int? activeTileIdx = isDeclinedTile
            ? null
            : (movingPlayerIndex != null && movingPlayerIndex! >= 0
                ? positions[movingPlayerIndex!]
                : (isGameStarted ? positions[currentPlayer] : null));
        final bool isMoving = movingPlayerIndex != null && movingPlayerIndex! >= 0;
        Alignment alignmentForCoords(int row, int col) {
          final double ax = col == 0 ? -1.0 : (col == cols - 1 ? 1.0 : 0.0);
          final double ay = row == 0 ? -1.0 : (row == rows - 1 ? 1.0 : 0.0);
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
              color: Colors.blueGrey.shade900,
              width: constraints.maxWidth,
              height: constraints.maxHeight,
            ),
            if (showCenterPanel && centerPanel != null)
              Positioned(
                left: cellWidth + 3,
                top: cellHeight + 3,
                width: cellWidth * (cols - 2) - 6,
                height: cellHeight * (rows - 2) - 6,
                child: centerPanel!,
              ),
            for (final bIdx in orderedTileIndices)
              Builder(
                builder: (_) {
                  // Координаты на сетке 12x10 (0..39 по часовой стрелке от нижнего правого угла СТАРТ)
                  final coords = coordsForIndex(bIdx);
                  final int row = coords.row;
                  final int col = coords.col;
                  final bool isSteppedOn = bIdx == activeTileIdx;
                  final double scale = isSteppedOn ? (isMoving ? 1.10 : 1.20) : 1.0;
                  return Positioned(
                    left: col * cellWidth,
                    top: row * cellHeight,
                    width: cellWidth,
                    height: cellHeight,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: scale),
                      duration: Duration(milliseconds: isMoving ? 110 : 220),
                      curve: Curves.easeOutCubic,
                      builder: (context, currentScale, child) {
                        return Transform.scale(
                          scale: currentScale,
                          alignment: alignmentForCoords(row, col),
                          child: child,
                        );
                      },
                      child: _buildTileCard(bIdx, isSteppedOn: isSteppedOn),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
