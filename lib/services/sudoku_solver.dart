enum SudokuDifficulty {
  easy,
  medium,
  hard,
  expert;

  static SudokuDifficulty fromName(String name) {
    return SudokuDifficulty.values.firstWhere(
      (difficulty) => difficulty.name.toLowerCase() == name.toLowerCase(),
      orElse: () => SudokuDifficulty.medium,
    );
  }
}

enum SudokuTechnique {
  nakedSingle(SudokuDifficulty.easy),
  hiddenSingle(SudokuDifficulty.easy),
  nakedPair(SudokuDifficulty.medium),
  pointingPair(SudokuDifficulty.medium),
  boxLineReduction(SudokuDifficulty.medium),
  nakedTriple(SudokuDifficulty.hard),
  hiddenPair(SudokuDifficulty.hard),
  hiddenTriple(SudokuDifficulty.hard),
  xWing(SudokuDifficulty.hard),
  swordfish(SudokuDifficulty.expert),
  xyWing(SudokuDifficulty.expert),
  coloring(SudokuDifficulty.expert),
  forcingChain(SudokuDifficulty.expert);

  const SudokuTechnique(this.difficulty);

  final SudokuDifficulty difficulty;
}

class SudokuSolveResult {
  const SudokuSolveResult({
    required this.solved,
    required this.hardestTechnique,
    required this.steps,
  });

  final bool solved;
  final SudokuTechnique? hardestTechnique;
  final int steps;

  SudokuDifficulty? get difficulty =>
      solved ? hardestTechnique?.difficulty : null;
}

class SudokuSolver {
  static final _techniquesByDifficulty =
      <SudokuDifficulty, List<SudokuTechnique>>{
        SudokuDifficulty.easy: [
          SudokuTechnique.nakedSingle,
          SudokuTechnique.hiddenSingle,
        ],
        SudokuDifficulty.medium: [
          SudokuTechnique.nakedSingle,
          SudokuTechnique.hiddenSingle,
          SudokuTechnique.nakedPair,
          SudokuTechnique.pointingPair,
          SudokuTechnique.boxLineReduction,
        ],
        SudokuDifficulty.hard: [
          SudokuTechnique.nakedSingle,
          SudokuTechnique.hiddenSingle,
          SudokuTechnique.nakedPair,
          SudokuTechnique.pointingPair,
          SudokuTechnique.boxLineReduction,
          SudokuTechnique.nakedTriple,
          SudokuTechnique.hiddenPair,
          SudokuTechnique.hiddenTriple,
          SudokuTechnique.xWing,
        ],
        SudokuDifficulty.expert: SudokuTechnique.values,
      };

  static final _units = <List<int>>[
    for (int row = 0; row < 9; row++)
      [for (int column = 0; column < 9; column++) row * 9 + column],
    for (int column = 0; column < 9; column++)
      [for (int row = 0; row < 9; row++) row * 9 + column],
    for (int boxRow = 0; boxRow < 9; boxRow += 3)
      for (int boxColumn = 0; boxColumn < 9; boxColumn += 3)
        [
          for (int row = boxRow; row < boxRow + 3; row++)
            for (int column = boxColumn; column < boxColumn + 3; column++)
              row * 9 + column,
        ],
  ];

  SudokuSolveResult solve(
    List<List<int?>> puzzle, {
    SudokuDifficulty maximumDifficulty = SudokuDifficulty.expert,
  }) {
    final board = [
      for (final row in puzzle)
        for (final value in row) value ?? 0,
    ];
    final candidates = List.generate(81, (cell) {
      if (board[cell] != 0) return <int>{};
      return _legalCandidates(board, cell);
    });

    if (List.generate(
      81,
      (cell) => cell,
    ).any((cell) => board[cell] == 0 && candidates[cell].isEmpty)) {
      return const SudokuSolveResult(
        solved: false,
        hardestTechnique: null,
        steps: 0,
      );
    }

    SudokuTechnique? hardest;
    var steps = 0;
    final allowed = _techniquesByDifficulty[maximumDifficulty]!;

    while (board.contains(0)) {
      var changed = false;
      for (final technique in allowed) {
        if (_apply(technique, board, candidates)) {
          hardest =
              technique.difficulty.index > (hardest?.difficulty.index ?? -1)
              ? technique
              : hardest;
          steps++;
          changed = true;
          break;
        }
      }

      if (!changed) break;
      if (List.generate(
        81,
        (cell) => cell,
      ).any((cell) => board[cell] == 0 && candidates[cell].isEmpty)) {
        break;
      }
    }

    return SudokuSolveResult(
      solved: !board.contains(0) && _isValidCompletedBoard(board),
      hardestTechnique: hardest,
      steps: steps,
    );
  }

  Set<int> _legalCandidates(List<int> board, int cell) {
    final row = cell ~/ 9;
    final column = cell % 9;
    final used = <int>{};
    for (var index = 0; index < 9; index++) {
      used.add(board[row * 9 + index]);
      used.add(board[index * 9 + column]);
    }
    final boxRow = row ~/ 3 * 3;
    final boxColumn = column ~/ 3 * 3;
    for (var r = boxRow; r < boxRow + 3; r++) {
      for (var c = boxColumn; c < boxColumn + 3; c++) {
        used.add(board[r * 9 + c]);
      }
    }
    used.remove(0);
    return {for (var number = 1; number <= 9; number++) number}
      ..removeAll(used);
  }

  bool _apply(SudokuTechnique technique, List<int> board, List<Set<int>> c) {
    switch (technique) {
      case SudokuTechnique.nakedSingle:
        for (var cell = 0; cell < 81; cell++) {
          if (board[cell] == 0 && c[cell].length == 1) {
            _place(board, c, cell, c[cell].first);
            return true;
          }
        }
      case SudokuTechnique.hiddenSingle:
        for (final unit in _units) {
          for (var number = 1; number <= 9; number++) {
            final cells = unit
                .where((cell) => c[cell].contains(number))
                .toList();
            if (cells.length == 1) {
              _place(board, c, cells.single, number);
              return true;
            }
          }
        }
      case SudokuTechnique.nakedPair:
        return _nakedSubset(c, 2);
      case SudokuTechnique.nakedTriple:
        return _nakedSubset(c, 3);
      case SudokuTechnique.hiddenPair:
        return _hiddenSubset(c, 2);
      case SudokuTechnique.hiddenTriple:
        return _hiddenSubset(c, 3);
      case SudokuTechnique.pointingPair:
        return _lockedCandidates(c, pointingOnly: true);
      case SudokuTechnique.boxLineReduction:
        return _lockedCandidates(c, pointingOnly: false);
      case SudokuTechnique.xWing:
        return _fish(c, 2);
      case SudokuTechnique.swordfish:
        return _fish(c, 3);
      case SudokuTechnique.xyWing:
        return _xyWing(c);
      case SudokuTechnique.coloring:
        return _coloring(c);
      case SudokuTechnique.forcingChain:
        return _forcingChain(board, c);
    }
    return false;
  }

  void _place(
    List<int> board,
    List<Set<int>> candidates,
    int cell,
    int number,
  ) {
    board[cell] = number;
    for (final peer in _peers(cell)) {
      candidates[peer].remove(number);
    }
    candidates[cell].clear();
  }

  bool _nakedSubset(List<Set<int>> c, int size) {
    for (final unit in _units) {
      final eligible = unit
          .where((cell) => c[cell].length >= 2 && c[cell].length <= size)
          .toList();
      for (final group in _combinations(eligible, size)) {
        final numbers = group.expand((cell) => c[cell]).toSet();
        if (numbers.length != size) continue;
        for (final cell in unit) {
          if (group.contains(cell)) continue;
          final before = c[cell].length;
          c[cell].removeAll(numbers);
          if (c[cell].length < before) return true;
        }
      }
    }
    return false;
  }

  bool _hiddenSubset(List<Set<int>> c, int size) {
    for (final unit in _units) {
      for (final numbers in _combinations([1, 2, 3, 4, 5, 6, 7, 8, 9], size)) {
        final cells = unit
            .where((cell) => c[cell].any(numbers.contains))
            .toList();
        if (cells.length != size) continue;
        for (final cell in cells) {
          final before = c[cell].length;
          c[cell].retainAll(numbers);
          if (c[cell].length < before) return true;
        }
      }
    }
    return false;
  }

  bool _lockedCandidates(List<Set<int>> c, {required bool pointingOnly}) {
    for (var box = 0; box < 9; box++) {
      final boxCells = _units[18 + box];
      for (var number = 1; number <= 9; number++) {
        if (pointingOnly) {
          final positions = boxCells
              .where((cell) => c[cell].contains(number))
              .toList();
          if (positions.length != 2) continue;
          final rows = positions.map((cell) => cell ~/ 9).toSet();
          final columns = positions.map((cell) => cell % 9).toSet();
          if (rows.length == 1) {
            final row = rows.single;
            for (var cell = row * 9; cell < row * 9 + 9; cell++) {
              if (!boxCells.contains(cell) && c[cell].remove(number)) {
                return true;
              }
            }
          }
          if (columns.length == 1) {
            final column = columns.single;
            for (var row = 0; row < 9; row++) {
              final cell = row * 9 + column;
              if (!boxCells.contains(cell) && c[cell].remove(number)) {
                return true;
              }
            }
          }
        }
      }
    }
    if (pointingOnly) return false;

    for (final unit in _units.take(18)) {
      for (var number = 1; number <= 9; number++) {
        final positions = unit.where((cell) => c[cell].contains(number));
        if (positions.isEmpty) continue;
        final boxes = positions
            .map((cell) => (cell ~/ 27) * 3 + (cell % 9) ~/ 3)
            .toSet();
        if (boxes.length == 1) {
          final boxCells = _units[18 + boxes.single];
          for (final cell in boxCells) {
            if (!unit.contains(cell) && c[cell].remove(number)) return true;
          }
        }
      }
    }
    return false;
  }

  bool _fish(List<Set<int>> c, int size) {
    for (var number = 1; number <= 9; number++) {
      for (var orientation = 0; orientation < 2; orientation++) {
        final positionsByBase = <int, Set<int>>{};
        for (var base = 0; base < 9; base++) {
          final positions = <int>{};
          for (var cover = 0; cover < 9; cover++) {
            final cell = orientation == 0 ? base * 9 + cover : cover * 9 + base;
            if (c[cell].contains(number)) positions.add(cover);
          }
          if (positions.length >= 2 && positions.length <= size) {
            positionsByBase[base] = positions;
          }
        }
        for (final bases in _combinations(
          positionsByBase.keys.toList(),
          size,
        )) {
          final covers = bases.expand((base) => positionsByBase[base]!).toSet();
          if (covers.length != size) continue;
          for (var base = 0; base < 9; base++) {
            if (bases.contains(base)) continue;
            for (final cover in covers) {
              final cell = orientation == 0
                  ? base * 9 + cover
                  : cover * 9 + base;
              if (c[cell].remove(number)) return true;
            }
          }
        }
      }
    }
    return false;
  }

  bool _xyWing(List<Set<int>> c) {
    for (var pivot = 0; pivot < 81; pivot++) {
      if (c[pivot].length != 2) continue;
      final pivotValues = c[pivot].toList();
      for (final first in _peers(pivot)) {
        if (c[first].length != 2 ||
            !c[first].contains(pivotValues.first) ||
            c[first].contains(pivotValues.last)) {
          continue;
        }
        final z = c[first].firstWhere(
          (value) => value != pivotValues.first,
          orElse: () => 0,
        );
        if (z == 0 || !c[first].contains(z)) continue;
        for (final second in _peers(pivot)) {
          if (second == first ||
              c[second].length != 2 ||
              !c[second].contains(pivotValues.last) ||
              c[second].contains(pivotValues.first) ||
              !c[second].contains(z)) {
            continue;
          }
          for (final target in _peers(first).intersection(_peers(second))) {
            if (target != pivot &&
                target != first &&
                target != second &&
                c[target].remove(z)) {
              return true;
            }
          }
        }
      }
    }
    return false;
  }

  bool _coloring(List<Set<int>> c) {
    for (var number = 1; number <= 9; number++) {
      final graph = <int, Set<int>>{};
      for (final unit in _units) {
        final positions = unit
            .where((cell) => c[cell].contains(number))
            .toList();
        if (positions.length == 2) {
          graph.putIfAbsent(positions[0], () => {}).add(positions[1]);
          graph.putIfAbsent(positions[1], () => {}).add(positions[0]);
        }
      }
      final colors = <int, int>{};
      for (final start in graph.keys) {
        if (colors.containsKey(start)) continue;
        colors[start] = 0;
        final queue = <int>[start];
        final component = <int>{};
        var inconsistent = false;
        while (queue.isNotEmpty) {
          final cell = queue.removeLast();
          component.add(cell);
          for (final peer in graph[cell]!) {
            final expected = 1 - colors[cell]!;
            if (!colors.containsKey(peer)) {
              colors[peer] = expected;
              queue.add(peer);
            } else if (colors[peer] != expected) {
              inconsistent = true;
            }
          }
        }
        if (inconsistent) continue;
        for (final color in [0, 1]) {
          final sameColor = component
              .where((cell) => colors[cell] == color)
              .toList();
          final sameColorSet = sameColor.toSet();
          if (sameColor.any(
            (cell) => _peers(cell).intersection(sameColorSet).isNotEmpty,
          )) {
            for (final cell in sameColor) {
              if (c[cell].remove(number)) return true;
            }
          }
        }
        for (var cell = 0; cell < 81; cell++) {
          if (!c[cell].contains(number) || component.contains(cell)) continue;
          final seesBothColors = [0, 1].every(
            (color) => component
                .where((candidate) => colors[candidate] == color)
                .any((candidate) => _peers(cell).contains(candidate)),
          );
          if (seesBothColors && c[cell].remove(number)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _forcingChain(List<int> board, List<Set<int>> c) {
    for (var cell = 0; cell < 81; cell++) {
      if (c[cell].length < 2) continue;
      final branchBoards = <List<int>>[];
      final branchCandidates = <List<Set<int>>>[];
      for (final candidate in c[cell].toList()) {
        final nextBoard = [...board];
        final nextCandidates = c.map((set) => {...set}).toList();
        _place(nextBoard, nextCandidates, cell, candidate);
        if (!_propagateSingles(nextBoard, nextCandidates)) {
          c[cell].remove(candidate);
          return true;
        }
        branchBoards.add(nextBoard);
        branchCandidates.add(nextCandidates);
      }

      for (var target = 0; target < 81; target++) {
        if (board[target] != 0) continue;
        final forcedValue = branchBoards.first[target];
        if (forcedValue != 0 &&
            branchBoards.every((branch) => branch[target] == forcedValue)) {
          _place(board, c, target, forcedValue);
          return true;
        }

        final commonCandidates = {...c[target]};
        for (var branch = 0; branch < branchBoards.length; branch++) {
          final forced = branchBoards[branch][target];
          commonCandidates.retainAll(
            forced == 0 ? branchCandidates[branch][target] : {forced},
          );
        }
        if (commonCandidates.length < c[target].length) {
          c[target].retainAll(commonCandidates);
          return true;
        }
      }
    }
    return false;
  }

  bool _propagateSingles(List<int> board, List<Set<int>> c) {
    var changed = true;
    while (changed) {
      changed = false;
      for (var cell = 0; cell < 81; cell++) {
        if (board[cell] == 0 && c[cell].isEmpty) return false;
        if (board[cell] == 0 && c[cell].length == 1) {
          _place(board, c, cell, c[cell].first);
          changed = true;
        }
      }
      for (final unit in _units) {
        for (var number = 1; number <= 9; number++) {
          final possible = unit
              .where((cell) => c[cell].contains(number))
              .toList();
          if (possible.isEmpty && !unit.any((cell) => board[cell] == number)) {
            return false;
          }
          if (possible.length == 1) {
            _place(board, c, possible.single, number);
            changed = true;
          }
        }
      }
    }
    return true;
  }

  Iterable<Set<int>> _combinations(List<int> values, int count) sync* {
    if (count > values.length) return;
    if (count == 0) {
      yield <int>{};
      return;
    }
    for (var index = 0; index <= values.length - count; index++) {
      for (final tail in _combinations(values.sublist(index + 1), count - 1)) {
        yield {values[index], ...tail};
      }
    }
  }

  Set<int> _peers(int cell) {
    final row = cell ~/ 9;
    final column = cell % 9;
    final peers = <int>{};
    for (var index = 0; index < 9; index++) {
      peers.add(row * 9 + index);
      peers.add(index * 9 + column);
    }
    final boxRow = row ~/ 3 * 3;
    final boxColumn = column ~/ 3 * 3;
    for (var r = boxRow; r < boxRow + 3; r++) {
      for (var col = boxColumn; col < boxColumn + 3; col++) {
        peers.add(r * 9 + col);
      }
    }
    peers.remove(cell);
    return peers;
  }

  bool _isValidCompletedBoard(List<int> board) {
    return _units.every(
      (unit) => unit.map((cell) => board[cell]).toSet().length == 9,
    );
  }
}
