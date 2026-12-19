defmodule BlackKnightPuzzleWeb.BoardComponents do
  use BlackKnightPuzzleWeb, :html

  alias BlackKnightPuzzle.Game.{BlackKnight, Board}

  @pieces %{"P" => "Black knight", "K" => "Knight", "B" => "Bishop", "R" => "Rook", 0 => "Empty"}

  attr :board, Board, required: true
  attr :goal, :string, required: true
  attr :move, :string, required: true
  attr :move_count, :integer, required: true
  attr :won, :boolean, required: true
  attr :daily, :boolean, default: false
  slot :actions
  slot :score

  def chess_board(assigns) do
    assigns = assign(assigns, :goal, String.upcase(assigns.goal))

    ~H"""
    <div class="puzzle-stats">
      <div role="status">
        <span>Move: <%= format_move(@move) %></span>
        <span>Count: <%= @move_count %></span>
      </div>
      <%= render_slot(@actions) %>
    </div>

    <div id="chess-board" phx-hook="ChessHook">
      <table class="table is-bordered is-fullwidth" aria-label={"Move the black knight to #{@goal}"}>
        <thead>
          <tr>
            <th></th>
            <th :for={col <- Board.columns()} scope="col"><%= col %></th>
          </tr>
        </thead>
        <tbody>
          <tr :for={row <- Board.rows()}>
            <th scope="row"><%= row %></th>
            <%= for {col_name, col} <- Enum.with_index(Board.columns(), 1) do %>
              <% value = Board.get(@board, {row, col}) %>
              <% square = "#{col_name}#{row}" %>
              <td
                class={["has-background-" <> chess_color(row, col, value), square == @goal && "goal"]}
                data-row={row}
                data-col={col_name}
                data-val={value}
              >
                <span :if={value == "x"} class="is-sr-only">Blocked</span>
                <button
                  :if={value != "x"}
                  type="button"
                  disabled={@won}
                  aria-label={square_label(value, square, @goal)}
                  aria-pressed={value != 0 && "false"}
                >
                  <img :if={value != 0} src={"/images/#{value}.png"} alt="" />
                </button>
              </td>
            <% end %>
          </tr>
        </tbody>
      </table>
    </div>

    <div class="notification puzzle-note" aria-live="polite">
      <%= if @won do %>
        <p>
          <strong><%= if @daily, do: "Daily puzzle solved!", else: "Congratulations!" %></strong>
          You finished in <%= @move_count %> <%= if @move_count == 1, do: "move", else: "moves" %>.
        </p>
      <% else %>
        <p>
          <%= if @daily, do: "Daily Goal:", else: "Goal:" %> Move the black knight to
          <strong><%= @goal %></strong>
          using standard chess moves.
        </p>
        <p>Select a piece, then select the empty square. You can also drag the piece.</p>
      <% end %>
      <%= render_slot(@score) %>
    </div>
    """
  end

  defp square_label(value, square, goal) do
    label = "#{@pieces[value]} on #{square}"
    if square == goal, do: label <> ", goal", else: label
  end

  defp format_move(move) do
    case BlackKnight.parse_move(move) do
      {:ok, _, from, to} -> String.upcase("#{from} → #{to}")
      :error -> "—"
    end
  end

  defp chess_color(_row, _col, "x"), do: "grey"
  defp chess_color(row, col, _value) when rem(row + col, 2) == 0, do: "white"
  defp chess_color(_row, _col, _value), do: "black"
end
