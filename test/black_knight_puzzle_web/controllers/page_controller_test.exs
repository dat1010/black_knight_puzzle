defmodule BlackKnightPuzzleWeb.PageControllerTest do
  use BlackKnightPuzzleWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)
    assert html =~ ~s(id="chess-board")
    assert_shared_navigation(html)
    assert html =~ ~s(href="/users/register")
    assert html =~ ~s(href="/users/log_in")
    refute html =~ ~s(href="/games")
    refute html =~ ~s(href="/users/settings")
    refute html =~ ~s(href="/users/log_out")
  end

  test "authenticated navigation keeps the mobile theme selector", %{conn: conn} do
    %{conn: conn, user: user} = register_and_log_in_user(%{conn: conn})
    html = conn |> get(~p"/") |> html_response(200)

    assert html =~ ~s(id="chess-board")
    assert_shared_navigation(html)
    assert html =~ user.email
    assert html =~ ~s(href="/games")
    assert html =~ ~s(href="/users/settings")
    assert html =~ ~s(href="/users/log_out")
    assert html =~ ~s(data-method="delete")
    refute html =~ ~s(href="/users/register")
    refute html =~ ~s(href="/users/log_in")
  end

  defp assert_shared_navigation(html) do
    assert html =~ ~s(href="/")
    assert html =~ ~s(href="/daily")
    assert html =~ ~s(<body class="antialiased">)
    refute html =~ "text-zinc-900"

    # Everything captured here precedes the collapsible menu, in both auth states.
    [_, brand] =
      Regex.run(
        ~r/<div class="navbar-brand">(.*?)<div id="navbarBasicExample" class="navbar-menu">/s,
        html
      )

    assert length(Regex.scan(~r/<select\b/, html)) == 1
    assert brand =~ ~r/<label\b[^>]*for="theme-select"[^>]*>Theme<\/label>/

    assert brand =~
             ~r/<select id="theme-select" name="theme">\s*<option value="system">System<\/option>\s*<option value="light">Light<\/option>\s*<option value="dark">Dark<\/option>\s*<\/select>/

    assert brand =~ ~r/<button\s+type="button"/
    assert brand =~ ~s(class="navbar-burger")
    assert brand =~ ~s(aria-expanded="false")
    assert brand =~ ~s(aria-controls="navbarBasicExample")
    assert brand =~ ~s(data-target="navbarBasicExample")
  end
end
