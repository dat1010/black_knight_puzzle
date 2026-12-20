defmodule BlackKnightPuzzleWeb.DailyPuzzleLiveTest do
  use BlackKnightPuzzleWeb.ConnCase

  import Phoenix.LiveViewTest
  import BlackKnightPuzzle.GamesFixtures

  alias BlackKnightPuzzle.Game.Board
  alias BlackKnightPuzzle.Games
  alias BlackKnightPuzzle.Games.DailyPuzzle
  alias BlackKnightPuzzle.Games.DailyPuzzleScheduler
  alias BlackKnightPuzzle.Repo

  setup tags do
    if tags[:pending_puzzle], do: :ok, else: %{daily_puzzle: daily_puzzle_fixture()}
  end

  @tag :pending_puzzle
  test "an early visit loads the scheduled puzzle when it is ready", %{conn: conn} do
    today = Date.utc_today()
    {:ok, view, _html} = live(conn, ~p"/daily")

    assert has_element?(view, "p[role=status]", "puzzle is being prepared.")
    refute has_element?(view, "#chess-board")
    refute Games.get_daily_puzzle(today)

    scheduler =
      start_supervised!({DailyPuzzleScheduler, name: nil, enabled: true, days_ahead: 0})

    assert DailyPuzzleScheduler.run_now(scheduler) == [today]
    puzzle = Games.get_daily_puzzle(today)

    send(view.pid, :load_daily_puzzle)
    assert has_element?(view, "#chess-board")
    refute has_element?(view, "p[role=status]")

    first_move = hd(puzzle.solution_moves)
    assert render_hook(view, "move_piece", move_piece_params(first_move)) =~ "Count: 1"

    send(view.pid, :load_daily_puzzle)
    assert render(view) =~ "Count: 1"
  end

  test "logged out users can load the daily puzzle", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/daily")

    assert html =~ "Move:"
    assert html =~ "Count:"
    assert html =~ "Goal:"
  end

  test "legal moves increment the move count", %{conn: conn, daily_puzzle: daily_puzzle} do
    {:ok, view, html} = live(conn, ~p"/daily")
    assert html =~ "Count: 0"

    first_move = hd(daily_puzzle.solution_moves)

    html =
      view
      |> render_hook("move_piece", move_piece_params(first_move))

    assert html =~ "Count: 1"
  end

  test "a forged piece type is rejected and not counted", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/daily")

    # d1 holds a bishop; claiming it is a knight must not let it jump to c3.
    html =
      render_hook(view, "move_piece", %{
        "from_row" => "1",
        "from_col" => "D",
        "val" => "K",
        "to_row" => "3",
        "to_col" => "C"
      })

    assert html =~ "Count: 0"
    assert html =~ ~s(data-row="1" data-col="D" data-val="B")
    assert html =~ ~s(data-row="3" data-col="C" data-val="0")
  end

  test "malformed move events don't crash the page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/daily")

    for params <- [
          %{},
          %{"from_row" => "9", "from_col" => "Z", "val" => "R", "to_row" => "3", "to_col" => "C"},
          %{"from_row" => 2, "from_col" => "C", "val" => "R", "to_row" => "3", "to_col" => "C"},
          %{"from_row" => "2", "from_col" => %{}, "val" => "R", "to_row" => "3", "to_col" => "C"}
        ] do
      assert render_hook(view, "move_piece", params) =~ "Count: 0"
    end

    assert Process.alive?(view.pid)
  end

  test "logged in users can load the daily puzzle", %{conn: conn} do
    %{conn: conn} = register_and_log_in_user(%{conn: conn})

    {:ok, _view, html} = live(conn, ~p"/daily")

    assert html =~ "Move:"
  end

  test "the shared pipeline honors a daily goal other than c3", %{
    conn: conn,
    daily_puzzle: puzzle
  } do
    board =
      Board.new()
      |> Board.put({1, 1}, "K")
      |> Board.put({2, 4}, "P")
      |> Board.put({1, 2}, 0)
      |> Board.put({3, 6}, "B")

    puzzle
    |> DailyPuzzle.changeset(%{
      start_state: board,
      goal_position: "g1",
      solution_moves: ["Pe2g1"],
      solution_length: 1
    })
    |> Repo.update!()

    {:ok, view, _html} = live(conn, ~p"/daily")
    assert has_element?(view, ".goal button[aria-label='Empty on G1, goal']")
    assert render_hook(view, "move_piece", move_piece_params("Pe2g1")) =~ "Daily puzzle solved!"
    assert has_element?(view, ".puzzle-note", "You finished in 1 move.")
    assert has_element?(view, ".puzzle-note a[href='/users/log_in']")
    assert has_element?(view, "td[data-row='1'][data-col='G'][data-val='P']")
    assert render_hook(view, "move_piece", move_piece_params("Pg1e2")) =~ "Count: 1"
  end

  defp move_piece_params(<<piece, from_col, from_row, to_col, to_row>>) do
    %{
      "from_row" => <<from_row>>,
      "from_col" => String.upcase(<<from_col>>),
      "val" => <<piece>>,
      "to_row" => <<to_row>>,
      "to_col" => String.upcase(<<to_col>>)
    }
  end
end
