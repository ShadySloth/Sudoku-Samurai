import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_samurai/services/sudoku_generator.dart';
import 'package:sudoku_samurai/services/sudoku_solver.dart';

void main() {
  test('generated Medium puzzles are symmetric, unique, and rated Medium', () {
    final generator = SudokuGenerator();
    for (var attempt = 0; attempt < 12; attempt++) {
      final puzzle = generator.generatePuzzle();

      for (int row = 0; row < 9; row++) {
        for (int column = 0; column < 9; column++) {
          final rotationalRow = 8 - row;
          final rotationalColumn = 8 - column;

          expect(
            puzzle[row][column] == null,
            puzzle[rotationalRow][rotationalColumn] == null,
          );
        }
      }

      final board = puzzle
          .map((row) => row.map((value) => value ?? 0).toList())
          .toList();
      expect(generator.countSolutions(board), 1);
      final solver = SudokuSolver();
      expect(solver.solve(puzzle).difficulty, SudokuDifficulty.medium);
      expect(
        solver.solve(puzzle, maximumDifficulty: SudokuDifficulty.easy).solved,
        isFalse,
      );
    }
  });

  test('generated Easy puzzles are symmetric, unique, and rated Easy', () {
    final generator = SudokuGenerator();
    final puzzle = generator.generatePuzzle(difficulty: 'Easy');
    final rating = SudokuSolver().solve(
      puzzle,
      maximumDifficulty: SudokuDifficulty.easy,
    );
    expect(rating.solved, isTrue);
    expect(rating.difficulty, SudokuDifficulty.easy);
    for (int row = 0; row < 9; row++) {
      for (int column = 0; column < 9; column++) {
        expect(
          puzzle[row][column] == null,
          puzzle[8 - row][8 - column] == null,
        );
      }
    }
    final board = puzzle
        .map((row) => row.map((value) => value ?? 0).toList())
        .toList();
    expect(generator.countSolutions(board), 1);
  });

  test('generated Hard puzzles are symmetric, unique, and rated Hard', () {
    final generator = SudokuGenerator();
    for (var attempt = 0; attempt < 12; attempt++) {
      final puzzle = generator.generatePuzzle(difficulty: 'Hard');
      final rating = SudokuSolver().solve(
        puzzle,
        maximumDifficulty: SudokuDifficulty.hard,
      );
      expect(rating.solved, isTrue);
      expect(rating.difficulty, SudokuDifficulty.hard);
      expect(
        SudokuSolver()
            .solve(puzzle, maximumDifficulty: SudokuDifficulty.medium)
            .solved,
        isFalse,
      );
      for (int row = 0; row < 9; row++) {
        for (int column = 0; column < 9; column++) {
          expect(
            puzzle[row][column] == null,
            puzzle[8 - row][8 - column] == null,
          );
        }
      }
      final board = puzzle
          .map((row) => row.map((value) => value ?? 0).toList())
          .toList();
      expect(generator.countSolutions(board), 1);
    }
  });
}
