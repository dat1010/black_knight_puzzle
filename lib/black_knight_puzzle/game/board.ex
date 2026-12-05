defmodule BlackKnightPuzzle.Game.Board do
  @moduledoc """
  The puzzle board, stored as 18 cells in row order from H1 to C3.

  Positions are `{row, column}` tuples: rows are 1–3 and columns are 1–6
  (H through C). Nested maps are used only when loading or storing a board.
  """

  @columns [:H, :G, :F, :E, :D, :C]
  @width length(@columns)
  @values [0, "x", "P", "K", "B", "R"]
  @initial_cells {"P", "B", "B", "B", "B", "R", "K", "K", "K", "K", "R", "R", "x", "x", "x", "x",
                  "R", 0}

  @enforce_keys [:cells]
  defstruct [:cells]

  def new, do: %__MODULE__{cells: @initial_cells}
  def rows, do: [1, 2, 3]
  def columns, do: @columns
  def width, do: @width
  def positions, do: for(row <- rows(), col <- 1..@width, do: {row, col})

  def index({row, col}) when row in 1..3 and col in 1..@width do
    (row - 1) * @width + col - 1
  end

  def playable_positions do
    Enum.reject(positions(), &(get(new(), &1) == "x"))
  end

  def get(%__MODULE__{cells: cells}, position) do
    elem(cells, index(position))
  end

  def put(%__MODULE__{cells: cells} = board, position, value) when value in @values do
    %{board | cells: put_elem(cells, index(position), value)}
  end

  def position(<<col, row>>) when col in ?C..?H and row in ?1..?3,
    do: {:ok, {row - ?0, ?H - col + 1}}

  def position(<<col, row>>) when col in ?c..?h and row in ?1..?3,
    do: {:ok, {row - ?0, ?h - col + 1}}

  def position(_square), do: :error

  def square({row, col}) when row in 1..3 and col in 1..6 do
    <<?h - col + 1, ?0 + row>>
  end

  def valid?(%__MODULE__{cells: cells}) when is_tuple(cells) and tuple_size(cells) == 18 do
    cells |> Tuple.to_list() |> Enum.all?(&(&1 in @values))
  end

  def valid?(_board), do: false

  @doc "Loads the existing nested JSON map, accepting atom keys from older callers."
  def from_map(map) when is_map(map) and map_size(map) == 3 do
    rows = Enum.map(rows(), &Map.get(map, &1, Map.get(map, to_string(&1))))

    if Enum.all?(rows, &(is_map(&1) and map_size(&1) == 6)) do
      cells =
        for row <- rows, col <- @columns do
          Map.get(row, col, Map.get(row, Atom.to_string(col)))
        end

      board = %__MODULE__{cells: List.to_tuple(cells)}
      if valid?(board), do: {:ok, board}, else: :error
    else
      :error
    end
  end

  def from_map(_map), do: :error

  @doc "Serializes a board using the existing database keys; no migration is needed."
  def to_map(%__MODULE__{} = board) do
    Map.new(rows(), fn row ->
      cells =
        @columns
        |> Enum.with_index(1)
        |> Map.new(fn {name, col} -> {Atom.to_string(name), get(board, {row, col})} end)

      {to_string(row), cells}
    end)
  end
end
