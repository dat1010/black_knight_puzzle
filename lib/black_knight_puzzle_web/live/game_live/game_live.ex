defmodule BlackKnightPuzzleWeb.GameLive do
  use BlackKnightPuzzleWeb, :live_view

  import BlackKnightPuzzleWeb.BoardComponents

  alias BlackKnightPuzzle.Game.BlackKnight
  alias BlackKnightPuzzle.Accounts
  alias BlackKnightPuzzle.Games
  alias BlackKnightPuzzleWeb.BoardLive

  @impl true
  def mount(_params, session, socket) do
    {:ok,
     assign(socket,
       game_map: BlackKnight.set_board(),
       goal_position: "c3",
       won: false,
       move: nil,
       error: nil,
       move_count: 0,
       current_user: get_current_user(session)
     )}
  end

  @impl true
  def handle_event("move_piece", params, socket) do
    case BoardLive.move(socket, params) do
      {:ok, socket} ->
        socket =
          if socket.assigns.won,
            do: put_flash(socket, :info, "Congratulations! You've won the game!"),
            else: socket

        {:noreply, socket}

      result ->
        result
    end
  end

  def handle_event("new_game", _, %{assigns: %{current_user: nil}} = socket) do
    {:noreply, push_navigate(socket, to: ~p"/users/log_in")}
  end

  def handle_event("new_game", _, socket) do
    {:ok, user_game} = Games.start_user_game(socket.assigns.current_user)

    {:noreply, push_navigate(socket, to: ~p"/games/#{user_game.id}")}
  end

  defp get_current_user(session) do
    if session["user_token"] == nil do
      nil
    else
      Accounts.get_user_by_session_token(session["user_token"])
    end
  end
end
