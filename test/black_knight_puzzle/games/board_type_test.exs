defmodule BlackKnightPuzzle.Games.BoardTypeTest do
  use ExUnit.Case, async: true

  alias BlackKnightPuzzle.Game.Board
  alias BlackKnightPuzzle.Games.BoardType

  @stored_board %{
    "1" => %{"H" => "P", "G" => "B", "F" => "B", "E" => "B", "D" => "B", "C" => "R"},
    "2" => %{"H" => "K", "G" => "K", "F" => "K", "E" => "K", "D" => "R", "C" => "R"},
    "3" => %{"H" => "x", "G" => "x", "F" => "x", "E" => "x", "D" => "R", "C" => 0}
  }

  test "loads existing database JSON and dumps the same format" do
    board = Board.new()
    assert BoardType.load(@stored_board) == {:ok, board}
    assert BoardType.cast(board) == {:ok, board}
    assert BoardType.dump(board) == {:ok, @stored_board}
  end

  test "accepts the legacy map with integer rows and atom columns" do
    legacy = %{
      1 => %{H: "P", G: "B", F: "B", E: "B", D: "B", C: "R"},
      2 => %{H: "K", G: "K", F: "K", E: "K", D: "R", C: "R"},
      3 => %{H: "x", G: "x", F: "x", E: "x", D: "R", C: 0}
    }

    assert BoardType.cast(legacy) == {:ok, Board.new()}
  end

  test "rejects incomplete boards, unknown coordinates, and unknown pieces" do
    for invalid <- [
          nil,
          %{},
          Map.delete(@stored_board, "1"),
          put_in(@stored_board, ["1"], %{}),
          put_in(@stored_board, ["1", "H"], "Q"),
          put_in(
            @stored_board,
            ["1"],
            @stored_board["1"] |> Map.delete("H") |> Map.put("Z", "P")
          ),
          Map.put(@stored_board, "4", @stored_board["1"]),
          %Board{cells: {0}},
          %Board{cells: nil}
        ] do
      assert BoardType.cast(invalid) == :error
    end

    assert BoardType.load(%{}) == :error
    assert BoardType.dump(%Board{cells: {0}}) == :error
    assert BoardType.dump(@stored_board) == :error
  end
end
