defmodule BlackKnightPuzzle.Games.BoardType do
  @moduledoc "Serializes boards at the Ecto boundary, keeping JSON out of game logic."
  use Ecto.Type

  alias BlackKnightPuzzle.Game.Board

  def type, do: :map

  def cast(%Board{} = board) do
    if Board.valid?(board), do: {:ok, board}, else: :error
  end

  def cast(map), do: Board.from_map(map)
  def load(map), do: Board.from_map(map)

  def dump(%Board{} = board) do
    if Board.valid?(board), do: {:ok, Board.to_map(board)}, else: :error
  end

  def dump(_value), do: :error
end
