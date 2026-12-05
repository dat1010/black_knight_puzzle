defmodule BlackKnightPuzzleWeb.BoardComponents do
  use BlackKnightPuzzleWeb, :html

  alias BlackKnightPuzzle.Game.Board

  attr :board, Board, required: true

  def chess_board(assigns) do
    ~H"""
    <div id="chess-board" phx-hook="ChessHook">
      <table class="table is-bordered is-striped" style="width: auto;">
        <thead>
          <tr>
            <th></th>
            <th :for={col <- Board.columns()} class="is-size-5"><%= col %></th>
          </tr>
        </thead>
        <tbody>
          <tr :for={row <- Board.rows()}>
            <th class="is-size-5"><%= row %></th>
            <%= for {col_name, col} <- Enum.with_index(Board.columns(), 1) do %>
              <% value = Board.get(@board, {row, col}) %>
              <td
                class={"has-background-" <> chess_color(row, col, value)}
                data-row={row}
                data-col={col_name}
                data-val={value}
                aria-label={"#{value} on #{col_name}#{row}"}
              >
                <img :if={value in ["P", "K", "B", "R"]} src={"/images/#{value}.png"} alt={value} />
              </td>
            <% end %>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  defp chess_color(_row, _col, "x"), do: "grey"
  defp chess_color(row, col, _value) when rem(row + col, 2) == 0, do: "white"
  defp chess_color(_row, _col, _value), do: "black"
end
