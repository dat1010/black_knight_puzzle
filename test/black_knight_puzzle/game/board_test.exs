defmodule BlackKnightPuzzle.Game.BoardTest do
  use ExUnit.Case, async: true

  alias BlackKnightPuzzle.Game.{BlackKnight, Board, DailyPuzzleGenerator, Solver}

  test "all positions convert between board coordinates and chess squares" do
    for position <- Board.positions() do
      square = Board.square(position)
      assert Board.position(square) == {:ok, position}
      assert Board.position(String.upcase(square)) == {:ok, position}
    end

    for square <- [nil, %{}, "", "c0", "c4", "b2", "i2", "c22", <<255, 50>>] do
      assert Board.position(square) == :error
    end
  end

  test "random legal move sequences preserve pieces, empty cells, and blocked squares" do
    initial = Board.new()
    inventory = inventory(initial)
    blocked = Enum.filter(Board.positions(), &(Board.get(initial, &1) == "x"))

    for seed <- 1..100 do
      :rand.seed(:exsss, {seed, seed + 1, seed + 2})

      Enum.reduce(1..100, initial, fn _, board ->
        move = board |> Solver.legal_moves() |> Enum.random()
        assert {:ok, _, next_board} = BlackKnight.process_move(board, move)

        assert Board.valid?(next_board)
        assert inventory(next_board) == inventory
        assert Enum.all?(blocked, &(Board.get(next_board, &1) == "x"))

        assert Enum.count(Board.positions(), fn position ->
                 Board.get(board, position) != Board.get(next_board, position)
               end) == 2

        next_board
      end)
    end
  end

  test "generated puzzles have legal solutions that reach their goal and preserve the board" do
    for offset <- 0..19 do
      puzzle =
        DailyPuzzleGenerator.generate(Date.add(~D[2026-10-25], offset),
          min_solution_length: 1,
          max_solution_length: 5,
          max_attempts: 5,
          time_budget_ms: 200
        )

      assert puzzle.solvable
      assert puzzle.solution_length == length(puzzle.solution_moves)
      assert inventory(puzzle.start_state) == inventory(Board.new())
      assert BlackKnight.get_board_value_at(puzzle.start_state, puzzle.goal_position) == 0

      solved =
        Enum.reduce(puzzle.solution_moves, puzzle.start_state, fn move, board ->
          assert {:ok, _, next_board} =
                   BlackKnight.process_move(board, move, puzzle.goal_position)

          assert inventory(next_board) == inventory(board)
          next_board
        end)

      assert BlackKnight.is_game_finished?(solved, puzzle.goal_position)
    end
  end

  defp inventory(board), do: board.cells |> Tuple.to_list() |> Enum.frequencies()
end
