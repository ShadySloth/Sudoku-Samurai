import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_samurai/services/sudoku_solver.dart';

void main() {
  test('classifies a singles-solvable puzzle as Easy', () {
    final puzzle = [
      [5, 3, null, 6, 7, null, 9, 1, 2],
      [6, null, 2, 1, 9, 5, null, 4, 8],
      [1, 9, 8, null, 4, 2, 5, 6, 7],
      [8, 5, 9, 7, 6, 1, 4, 2, 3],
      [4, 2, 6, 8, 5, 3, 7, 9, 1],
      [7, 1, 3, 9, 2, 4, 8, 5, 6],
      [9, 6, 1, 5, 3, 7, 2, 8, 4],
      [2, 8, 7, 4, 1, 9, 6, 3, 5],
      [3, 4, 5, 2, 8, 6, 1, 7, 9],
    ];

    final result = SudokuSolver().solve(
      puzzle,
      maximumDifficulty: SudokuDifficulty.easy,
    );
    expect(result.solved, isTrue);
    expect(result.difficulty, SudokuDifficulty.easy);
    expect(result.hardestTechnique, isNotNull);
  });
}
