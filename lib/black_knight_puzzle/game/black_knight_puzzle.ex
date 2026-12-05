defmodule BlackKnightPuzzle.Game.BlackKnight do
  @moduledoc """
  Validates and applies moves for the Black Knight puzzle.

  The player (P) and white knights (K) jump in an L shape. Bishops (B) and
  rooks (R) slide through empty squares. Every move must end on an empty
  square; blocked squares (x) never move. The black knight wins on the goal.
  """

  alias BlackKnightPuzzle.Game.Board

  @pieces ["P", "K", "B", "R"]

  def set_board, do: Board.new()
  def columns, do: Board.columns()
  def rows, do: Board.rows()
  def value_map, do: columns() |> Enum.with_index(1) |> Map.new()
  def playable_positions, do: Enum.map(Board.playable_positions(), &Board.square/1)

  def position_string(row, col) when is_atom(col) do
    Board.square({row, Map.fetch!(value_map(), col)})
  end

  @doc "Builds a move from event parameters; malformed parameters return `:error`."
  def build_move(from_row, from_col, piece, to_row, to_col)
      when is_binary(from_row) and is_binary(from_col) and is_binary(piece) and
             is_binary(to_row) and is_binary(to_col) do
    piece <> String.downcase(from_col <> from_row <> to_col <> to_row)
  end

  def build_move(_from_row, _from_col, _piece, _to_row, _to_col), do: :error

  @doc "Parses a known piece and two board squares, without creating atoms from input."
  def parse_move(<<piece::binary-size(1), from::binary-size(2), to::binary-size(2)>>)
      when piece in @pieces do
    with {:ok, from} <- Board.position(from),
         {:ok, to} <- Board.position(to) do
      {:ok, piece, Board.square(from), Board.square(to)}
    end
  end

  def parse_move(_move), do: :error

  def process_move(board, move, winning_spot \\ "c3") do
    case update_position(board, move) do
      :error ->
        {:error, "Illegal move", board}

      next_board ->
        message =
          if is_game_finished?(next_board, winning_spot),
            do: "Game finished",
            else: "Move processed"

        {:ok, message, next_board}
    end
  end

  def update_position(board, move) do
    if is_move_legal?(board, move) do
      {:ok, piece, from, to} = parse_move(move)
      {:ok, from} = Board.position(from)
      {:ok, to} = Board.position(to)

      board |> Board.put(from, 0) |> Board.put(to, piece)
    else
      :error
    end
  end

  def get_board_value_at(board, square) do
    {:ok, position} = Board.position(square)
    Board.get(board, position)
  end

  def get_column_atom(square) do
    {:ok, {_row, col}} = Board.position(square)
    Enum.at(columns(), col - 1)
  end

  def get_row_integer(square) do
    {:ok, {row, _col}} = Board.position(square)
    row
  end

  def get_move_to_position_string(move) do
    case parse_move(move) do
      {:ok, _piece, _from, to} -> to
      :error -> :error
    end
  end

  def get_move_from_position_string(move) do
    case parse_move(move) do
      {:ok, _piece, from, _to} -> from
      :error -> :error
    end
  end

  def is_game_finished?(board, winning_spot \\ "c3") do
    get_board_value_at(board, winning_spot) == "P"
  end

  def is_move_legal?(board, move) do
    with {:ok, piece, from_square, to_square} <- parse_move(move),
         {:ok, from} <- Board.position(from_square),
         {:ok, to} <- Board.position(to_square),
         ^piece <- Board.get(board, from),
         0 <- Board.get(board, to) do
      legal_path?(board, piece, from, to)
    else
      _ -> false
    end
  end

  defp legal_path?(board, piece, {from_row, from_col} = from, {to_row, to_col}) do
    dr = to_row - from_row
    dc = to_col - from_col

    case piece do
      knight when knight in ["P", "K"] -> {abs(dr), abs(dc)} in [{1, 2}, {2, 1}]
      "B" -> abs(dr) == abs(dc) and path_clear?(board, from, dr, dc)
      "R" -> (dr == 0 or dc == 0) and path_clear?(board, from, dr, dc)
    end
  end

  defp path_clear?(board, {row, col}, dr, dc) do
    steps = max(abs(dr), abs(dc))

    Enum.all?(1..(steps - 1)//1, fn step ->
      Board.get(board, {row + step * sign(dr), col + step * sign(dc)}) == 0
    end)
  end

  defp sign(0), do: 0
  defp sign(n) when n > 0, do: 1
  defp sign(_n), do: -1
end
