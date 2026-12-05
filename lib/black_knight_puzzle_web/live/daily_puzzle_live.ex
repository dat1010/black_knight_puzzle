defmodule BlackKnightPuzzleWeb.DailyPuzzleLive do
  use BlackKnightPuzzleWeb, :live_view

  import BlackKnightPuzzleWeb.BoardComponents

  alias BlackKnightPuzzle.Accounts
  alias BlackKnightPuzzle.Games
  alias BlackKnightPuzzleWeb.BoardLive

  @impl true
  def mount(_params, session, socket) do
    daily_puzzle = Games.get_daily_puzzle_for_play()
    current_user = get_current_user(session)
    saved_score = get_saved_score(current_user, daily_puzzle)

    {:ok,
     assign(socket,
       daily_puzzle: daily_puzzle,
       game_map: daily_puzzle.start_state,
       goal_position: daily_puzzle.goal_position,
       move: nil,
       move_count: 0,
       current_user: current_user,
       saved_score: saved_score,
       won: false,
       score_saved?: false,
       error: nil
     )}
  end

  @impl true
  def handle_event("move_piece", params, socket) do
    case BoardLive.move(socket, params) do
      {:ok, %{assigns: %{won: true}} = socket} ->
        {_result, saved_score} = save_score(socket, socket.assigns.move_count)

        {:noreply,
         socket
         |> assign(
           saved_score: saved_score || socket.assigns.saved_score,
           score_saved?: not is_nil(saved_score)
         )
         |> put_flash(:info, "Daily puzzle solved!")}

      {:ok, socket} ->
        {:noreply, socket}

      result ->
        result
    end
  end

  defp save_score(%{assigns: %{current_user: nil}}, _move_count), do: {{:ok, nil}, nil}

  defp save_score(socket, move_count) do
    result =
      Games.save_daily_score(
        socket.assigns.current_user,
        socket.assigns.daily_puzzle,
        move_count
      )

    case result do
      {:ok, score} -> {result, score}
      {:error, _changeset} -> {result, nil}
    end
  end

  defp get_current_user(session) do
    if session["user_token"] == nil do
      nil
    else
      Accounts.get_user_by_session_token(session["user_token"])
    end
  end

  defp get_saved_score(nil, _daily_puzzle), do: nil

  defp get_saved_score(current_user, daily_puzzle) do
    Games.get_daily_score(current_user.id, daily_puzzle.id)
  end
end
