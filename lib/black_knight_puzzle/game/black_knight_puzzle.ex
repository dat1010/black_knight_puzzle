defmodule BlackKnightPuzzle.Game.BlackKnight do
  @moduledoc """
  Validates and applies moves for the Black Knight puzzle.

  The player (P) and white knights (K) jump in an L shape. Bishops (B) and
  rooks (R) slide through empty squares. Every move must end on an empty
  square; blocked squares (x) never move. The black knight wins on the goal.
  """

  alias BlackKnightPuzzle.Game.Board

  @pieces ["P", "K", "B", "R"]
  @width Board.width()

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
  def parse_move(move) do
    with {:ok, piece, from, to} <- parse_positions(move) do
      {:ok, piece, Board.square(from), Board.square(to)}
    end
  end

  defp parse_positions(<<piece::binary-size(1), from::binary-size(2), to::binary-size(2)>>)
       when piece in @pieces do
    with {:ok, from} <- Board.position(from),
         {:ok, to} <- Board.position(to) do
      {:ok, piece, from, to}
    end
  end

  defp parse_positions(_move), do: :error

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
    with {:ok, piece, from, to} <- validate_move(board, move) do
      board |> Board.put(from, 0) |> Board.put(to, piece)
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
    match?({:ok, _, _, _}, validate_move(board, move))
  end

  defp validate_move(%Board{cells: cells}, move) do
    with {:ok, piece, from, to} <- parse_positions(move),
         from_index = Board.index(from),
         to_index = Board.index(to),
         ^piece <- elem(cells, from_index),
         0 <- elem(cells, to_index),
         true <- legal_path?(cells, piece, from_index, to_index) do
      {:ok, piece, from, to}
    else
      _ -> :error
    end
  end

  @doc "Checks the path between occupied and empty squares using zero-based board indexes."
  def legal_path?(cells, piece, from, to) do
    dr = div(to, @width) - div(from, @width)
    dc = rem(to, @width) - rem(from, @width)

    case piece do
      knight when knight in ["P", "K"] -> {abs(dr), abs(dc)} in [{1, 2}, {2, 1}]
      "B" -> abs(dr) == abs(dc) and path_clear?(cells, from, to, dr, dc)
      "R" -> (dr == 0 or dc == 0) and path_clear?(cells, from, to, dr, dc)
    end
  end

  defp path_clear?(cells, from, to, dr, dc) do
    step = sign(dr) * @width + sign(dc)
    clear_between?(cells, from + step, to, step)
  end

  defp clear_between?(_cells, to, to, _step), do: true

  defp clear_between?(cells, position, to, step) do
    elem(cells, position) == 0 and clear_between?(cells, position + step, to, step)
  end

  defp sign(0), do: 0
  defp sign(n) when n > 0, do: 1
  defp sign(_n), do: -1
end
