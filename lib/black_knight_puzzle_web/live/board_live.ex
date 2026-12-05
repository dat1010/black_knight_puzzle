defmodule BlackKnightPuzzleWeb.BoardLive do
  @moduledoc "The shared move pipeline for classic, daily, and saved games."

  import Phoenix.Component, only: [assign: 2]

  alias BlackKnightPuzzle.Game.BlackKnight

  def move(%{assigns: %{won: true}} = socket, _params), do: {:noreply, socket}

  def move(socket, params) do
    move = build_move(params)

    case BlackKnight.process_move(socket.assigns.game_map, move, socket.assigns.goal_position) do
      {:ok, message, board} ->
        {:ok,
         assign(socket,
           game_map: board,
           move: move,
           move_count: socket.assigns.move_count + 1,
           won: message == "Game finished",
           error: ""
         )}

      {:error, reason, _board} ->
        {:noreply,
         socket
         |> assign(move: nil, error: reason)
         |> LiveToast.put_toast(:error, "Illegal move.")}
    end
  end

  defp build_move(%{
         "from_row" => from_row,
         "from_col" => from_col,
         "val" => piece,
         "to_row" => to_row,
         "to_col" => to_col
       }) do
    BlackKnight.build_move(from_row, from_col, piece, to_row, to_col)
  end

  defp build_move(_params), do: :error
end
