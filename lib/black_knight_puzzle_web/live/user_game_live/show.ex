defmodule BlackKnightPuzzleWeb.UserGameLive.Show do
  use BlackKnightPuzzleWeb, :live_view

  import BlackKnightPuzzleWeb.BoardComponents

  alias BlackKnightPuzzle.Games
  alias BlackKnightPuzzleWeb.BoardLive

  @impl true
  def mount(%{"id" => user_game_id}, _session, socket) do
    user_game = Games.get_user_game!(socket.assigns.current_user, user_game_id)

    {:ok,
     assign(socket,
       user_game: user_game,
       game_map: user_game.current_state,
       goal_position: "c3",
       won: user_game.won,
       move: nil,
       move_count: length(user_game.user_game_moves),
       error: nil
     )}
  end

  @impl true
  def handle_event("move_piece", params, socket) do
    case BoardLive.move(socket, params) do
      {:ok, socket} ->
        {:ok, user_game} =
          Games.record_user_game_move(
            socket.assigns.user_game,
            socket.assigns.move,
            socket.assigns.game_map,
            socket.assigns.won
          )

        socket = assign(socket, user_game: user_game)

        socket =
          if socket.assigns.won,
            do: put_flash(socket, :info, "Congratulations! You've won the game!"),
            else: socket

        {:noreply, socket}

      result ->
        result
    end
  end
end
