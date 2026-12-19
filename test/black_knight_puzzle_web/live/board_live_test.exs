defmodule BlackKnightPuzzleWeb.BoardLiveTest do
  use BlackKnightPuzzleWeb.ConnCase

  import Phoenix.LiveViewTest
  import BlackKnightPuzzle.GamesFixtures

  alias BlackKnightPuzzle.Game.{BlackKnight, DailyPuzzleGenerator}
  alias BlackKnightPuzzle.Games

  setup :register_and_log_in_user

  setup %{user: user} do
    {:ok, user_game} = Games.start_user_game(user)
    %{user_game: user_game, daily_puzzle: daily_puzzle_fixture()}
  end

  for mode <- [:classic, :daily, :saved] do
    @mode mode

    test "#{mode}: renders the shared board and rejects invalid moves", context do
      {:ok, view, html} = live(context.conn, game_path(@mode, context))
      document = Floki.parse_document!(html)

      assert Floki.attribute(document, "#chess-board", "phx-hook") == ["ChessHook"]
      assert length(Floki.find(document, "#chess-board td")) == 18
      assert length(Floki.find(document, "#chess-board img")) == 13
      assert length(Floki.find(document, "#chess-board button")) == 14
      assert has_element?(view, "button[aria-label='Black knight on H1']")
      assert has_element?(view, ".goal button[aria-label='Empty on C3, goal']")
      refute has_element?(view, "#chess-board button[disabled]")
      refute has_element?(view, "td[data-val=x] button")

      assert Floki.attribute(document, "#chess-board tbody tr:first-child td", "data-col") ==
               ~w(H G F E D C)

      assert Floki.attribute(document, "#chess-board td[data-val=P] img", "src") ==
               ["/images/P.png"]

      for params <- [
            %{},
            params("Kd1c3"),
            params("Ph3f2"),
            params("Kc3e2"),
            params("Rc2c2"),
            params("Rc2b3"),
            Map.put(params("Rc2c3"), "from_row", 2)
          ] do
        html = render_hook(view, "move_piece", params)
        assert html =~ "Count: 0"
        assert has_element?(view, "td[data-row='2'][data-col='C'][data-val='R']")
        assert has_element?(view, "td[data-row='3'][data-col='C'][data-val='0']")
      end

      assert render_hook(view, "move_piece", params("Rc2c3")) =~ "Count: 1"
      assert has_element?(view, ".puzzle-stats", "C2 → C3")
      assert has_element?(view, ".goal button[aria-label='Rook on C3, goal']")
      assert has_element?(view, "td[data-row='2'][data-col='C'][data-val='0']")
      assert has_element?(view, "td[data-row='3'][data-col='C'][data-val='R']")

      if @mode == :saved do
        saved_game = Games.get_user_game!(context.user, context.user_game.id)
        assert [%{move: "Rc2c3"}] = saved_game.user_game_moves
        assert BlackKnight.get_board_value_at(saved_game.current_state, "c3") == "R"
      end
    end

    test "#{mode}: solves the puzzle and ignores further moves", context do
      {:ok, view, _html} = live(context.conn, game_path(@mode, context))
      solution = DailyPuzzleGenerator.default_solution()

      for move <- solution do
        render_hook(view, "move_piece", params(move))
      end

      assert render(view) =~ "Count: #{length(solution)}"
      assert has_element?(view, ".puzzle-note", "You finished in #{length(solution)} moves")
      refute has_element?(view, "#chess-board button:not([disabled])")
      assert has_element?(view, "td[data-row='3'][data-col='C'][data-val='P']")
      assert render_hook(view, "move_piece", params("Pc3d1")) =~ "Count: #{length(solution)}"
      assert has_element?(view, "td[data-row='3'][data-col='C'][data-val='P']")

      case @mode do
        :daily ->
          assert has_element?(view, ".puzzle-note", "Score saved for today.")
          score = Games.get_daily_score(context.user.id, context.daily_puzzle.id)
          assert score.move_count == length(solution)

        :saved ->
          saved_game = Games.get_user_game!(context.user, context.user_game.id)
          assert saved_game.won
          assert length(saved_game.user_game_moves) == length(solution)
          assert BlackKnight.is_game_finished?(saved_game.current_state)

        :classic ->
          assert render(view) =~ "Congratulations!"
      end
    end
  end

  defp game_path(:classic, _context), do: "/"
  defp game_path(:daily, _context), do: "/daily"
  defp game_path(:saved, context), do: "/games/#{context.user_game.id}"

  defp params(<<piece, from_col, from_row, to_col, to_row>>) do
    %{
      "from_row" => <<from_row>>,
      "from_col" => String.upcase(<<from_col>>),
      "val" => <<piece>>,
      "to_row" => <<to_row>>,
      "to_col" => String.upcase(<<to_col>>)
    }
  end
end
