import 'dart:math';

import 'sudoku_solver.dart';

class SudokuGenerator {
  final Random _random = Random();
  final SudokuSolver _solver = SudokuSolver();

  // Random symmetric removals almost always skip the Medium rating band.
  static const _mediumPuzzleTemplate = [
    [0, 2, 8, 0, 0, 9, 3, 0, 0],
    [1, 3, 9, 0, 7, 0, 0, 0, 6],
    [0, 5, 0, 1, 0, 2, 0, 7, 0],
    [0, 8, 1, 0, 0, 0, 0, 0, 2],
    [0, 0, 0, 0, 0, 0, 0, 0, 0],
    [3, 0, 0, 0, 0, 0, 1, 9, 0],
    [0, 9, 0, 8, 0, 3, 0, 1, 0],
    [5, 0, 0, 0, 2, 0, 8, 3, 4],
    [0, 0, 3, 6, 0, 0, 2, 5, 0],
  ];

  static const _hardPuzzleTemplate = [
    [0, 0, 4, 0, 7, 6, 1, 0, 0],
    [0, 0, 7, 0, 0, 0, 0, 0, 6],
    [9, 1, 0, 0, 0, 3, 0, 8, 7],
    [0, 0, 9, 0, 6, 0, 0, 0, 0],
    [0, 2, 3, 0, 8, 0, 9, 5, 0],
    [0, 0, 0, 0, 5, 0, 6, 0, 0],
    [7, 6, 0, 9, 0, 0, 0, 3, 4],
    [8, 0, 0, 0, 0, 0, 7, 0, 0],
    [0, 0, 2, 7, 1, 0, 5, 0, 0],
  ];

  List<List<int>> generateSolvedBoard() {
    final board = List.generate(9, (_) => List.generate(9, (_) => 0));

    _fillBoard(board);

    return board;
  }

  List<List<int?>> generatePuzzle({String difficulty = 'Medium'}) {
    final targetDifficulty = SudokuDifficulty.fromName(difficulty);
    if (targetDifficulty == SudokuDifficulty.medium) {
      return _generatePuzzleFromTemplate(
        _mediumPuzzleTemplate,
        difficulty: targetDifficulty,
      );
    }
    if (targetDifficulty == SudokuDifficulty.hard) {
      // The solver's scan order can change its rating under layout transforms.
      return _generatePuzzleFromTemplate(
        _hardPuzzleTemplate,
        difficulty: targetDifficulty,
        transformLayout: false,
      );
    }
    for (var attempt = 0; attempt < 12; attempt++) {
      final solvedBoard = generateSolvedBoard();
      final puzzle = solvedBoard
          .map((row) => row.map<int?>((value) => value).toList())
          .toList();

      List<List<int?>>? matchingPuzzle;

      final removalPairs = <(int, int)>[];
      for (int position = 0; position < 81; position++) {
        final rotationalPosition = 80 - position;
        if (position <= rotationalPosition) {
          removalPairs.add((position, rotationalPosition));
        }
      }
      removalPairs.shuffle(_random);

      for (final (firstPosition, secondPosition) in removalPairs) {
        final firstRow = firstPosition ~/ 9;
        final firstColumn = firstPosition % 9;
        final secondRow = secondPosition ~/ 9;
        final secondColumn = secondPosition % 9;

        final firstValue = puzzle[firstRow][firstColumn]!;
        final secondValue = puzzle[secondRow][secondColumn]!;
        puzzle[firstRow][firstColumn] = null;
        puzzle[secondRow][secondColumn] = null;

        final boardToCheck = puzzle
            .map((row) => row.map((value) => value ?? 0).toList())
            .toList();

        if (countSolutions(boardToCheck) != 1) {
          puzzle[firstRow][firstColumn] = firstValue;
          puzzle[secondRow][secondColumn] = secondValue;
          continue;
        }

        final rating = _solver.solve(
          puzzle,
          maximumDifficulty: targetDifficulty,
        );
        final ratingDifficulty = rating.difficulty;

        if (!rating.solved ||
            ratingDifficulty == null ||
            ratingDifficulty.index > targetDifficulty.index) {
          puzzle[firstRow][firstColumn] = firstValue;
          puzzle[secondRow][secondColumn] = secondValue;
          continue;
        }

        if (ratingDifficulty == targetDifficulty) {
          matchingPuzzle = puzzle.map((row) => [...row]).toList();
        }
      }

      if (matchingPuzzle != null) return matchingPuzzle;
    }

    throw StateError(
      'Could not generate a uniquely solvable $difficulty puzzle using the '
      'supported solving techniques after 12 attempts.',
    );
  }

  List<List<int?>> _generatePuzzleFromTemplate(
    List<List<int>> template, {
    required SudokuDifficulty difficulty,
    bool transformLayout = true,
  }) {
    for (var attempt = 0; attempt < 12; attempt++) {
      final digitMap = List.generate(9, (index) => index + 1)..shuffle(_random);
      var puzzle = template
          .map(
            (row) => row
                .map((value) => value == 0 ? 0 : digitMap[value - 1])
                .toList(),
          )
          .toList();

      final rotations = transformLayout ? _random.nextInt(4) : 0;
      for (var turn = 0; turn < rotations; turn++) {
        puzzle = List.generate(
          9,
          (row) => List.generate(9, (column) => puzzle[8 - column][row]),
        );
      }
      if (transformLayout && _random.nextBool()) {
        puzzle = puzzle.map((row) => row.reversed.toList()).toList();
      }

      final nullablePuzzle = puzzle
          .map(
            (row) =>
                row.map<int?>((value) => value == 0 ? null : value).toList(),
          )
          .toList();
      final rating = _solver.solve(
        nullablePuzzle,
        maximumDifficulty: difficulty,
      );
      if (rating.solved && rating.difficulty == difficulty) {
        return nullablePuzzle;
      }
    }

    throw StateError(
      'Could not produce a solvable ${difficulty.name} puzzle from its '
      'template after 12 attempts.',
    );
  }

  bool _fillBoard(List<List<int>> board) {
    for (int row = 0; row < 9; row++) {
      for (int column = 0; column < 9; column++) {
        if (board[row][column] != 0) {
          continue;
        }

        final numbers = List.generate(9, (index) => index + 1);
        numbers.shuffle(_random);

        for (final number in numbers) {
          if (!_canPlaceNumber(board, row, column, number)) {
            continue;
          }

          board[row][column] = number;

          if (_fillBoard(board)) {
            return true;
          }

          board[row][column] = 0;
        }

        return false;
      }
    }

    return true;
  }

  bool _canPlaceNumber(List<List<int>> board, int row, int column, int number) {
    for (int currentColumn = 0; currentColumn < 9; currentColumn++) {
      if (board[row][currentColumn] == number) {
        return false;
      }
    }

    for (int currentRow = 0; currentRow < 9; currentRow++) {
      if (board[currentRow][column] == number) {
        return false;
      }
    }

    final boxStartRow = (row ~/ 3) * 3;
    final boxStartColumn = (column ~/ 3) * 3;

    for (
      int currentRow = boxStartRow;
      currentRow < boxStartRow + 3;
      currentRow++
    ) {
      for (
        int currentColumn = boxStartColumn;
        currentColumn < boxStartColumn + 3;
        currentColumn++
      ) {
        if (board[currentRow][currentColumn] == number) {
          return false;
        }
      }
    }

    return true;
  }

  int countSolutions(List<List<int>> board) {
    int count = 0;

    void solve() {
      if (count >= 2) {
        return;
      }

      int? emptyRow;
      int? emptyColumn;

      for (int row = 0; row < 9; row++) {
        for (int column = 0; column < 9; column++) {
          if (board[row][column] == 0) {
            emptyRow = row;
            emptyColumn = column;
            break;
          }
        }

        if (emptyRow != null) {
          break;
        }
      }

      if (emptyRow == null) {
        count++;
        return;
      }

      for (int number = 1; number <= 9; number++) {
        if (!_canPlaceNumber(board, emptyRow, emptyColumn!, number)) {
          continue;
        }

        board[emptyRow][emptyColumn] = number;
        solve();
        board[emptyRow][emptyColumn] = 0;

        if (count >= 2) {
          return;
        }
      }
    }

    solve();
    return count;
  }
}
