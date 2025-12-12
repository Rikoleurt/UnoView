defmodule MyappWeb.RoomController do
  use MyappWeb, :controller

  # Affiche l'état de la room + un formulaire pour rejoindre
  def show(conn, %{"id" => game_id}) do
    # S'assurer que la partie existe
    _ = Uno.Games.create_game(game_id)

    game = Uno.Games.get_state(game_id)

    render(conn, :show, game: game, game_id: game_id)
  end

  # Quand quelqu'un soumet le formulaire "join"
  def join(conn, %{"id" => game_id, "player_name" => player_name}) do
    _ = Uno.Games.create_game(game_id)

    case Uno.Games.join(game_id, player_name) do
      {:ok, _game} ->
        # On revient sur la page de la room (qui affichera les joueurs)
        redirect(conn, to: ~p"/rooms/#{game_id}")

      {:error, reason} ->
        conn
        |> put_flash(:error, "Erreur: #{inspect(reason)}")
        |> redirect(to: ~p"/rooms/#{game_id}")
    end
  end

  def start(conn, %{"id" => game_id}) do
    _ = Uno.Games.create_game(game_id)

    case Uno.Games.start_game(game_id) do
      {:ok, _state} ->
        redirect(conn, to: ~p"/rooms/#{game_id}")

      {:error, :not_enough_players} ->
        conn
        |> put_flash(:error, "Il faut au moins 2 joueurs pour démarrer.")
        |> redirect(to: ~p"/rooms/#{game_id}")

      {:error, :already_started} ->
        redirect(conn, to: ~p"/rooms/#{game_id}")

      {:error, reason} ->
        conn
        |> put_flash(:error, "Erreur: #{inspect(reason)}")
        |> redirect(to: ~p"/rooms/#{game_id}")
    end
  end
end
