defmodule MyappWeb.RoomController do
  use MyappWeb, :controller

  # Affiche l'état de la room + un formulaire pour rejoindre
  def show(conn, %{"id" => game_id}) do
    _ = Uno.Games.create_game(game_id)
    game = Uno.Games.get_state(game_id)

    current_player_name = get_session(conn, :player_name)

    # si partie démarrée -> template game, sinon lobby
    if game[:turn] != nil do
      render(conn, :game, game: game, game_id: game_id, current_player_name: current_player_name)
    else
      render(conn, :show, game: game, game_id: game_id, current_player_name: current_player_name)
    end
  end


  def play(conn, %{"id" => game_id} = params) do
    player = params["player"] |> to_string()
    card_params = params["card"] || %{}

    # Recréer une carte depuis le form
    card = %Uno.Model.Card{
      color: String.to_existing_atom(card_params["color"]),
      number: parse_int_or_nil(card_params["number"]),
      effect: parse_atom_or_nil(card_params["effect"])
    }

    case Uno.Games.play_card(game_id, player, card) do
      {:ok, _state} ->
        redirect(conn, to: ~p"/rooms/#{game_id}?player=#{player}")

      {:error, reason} ->
        conn
        |> put_flash(:error, "Impossible de jouer: #{inspect(reason)}")
        |> redirect(to: ~p"/rooms/#{game_id}?player=#{player}")
    end
  end

  # Quand quelqu'un soumet le formulaire "join"
  def join(conn, %{"id" => game_id, "player_name" => player_name}) do
    _ = Uno.Games.create_game(game_id)

    name = (player_name || "") |> String.trim()

    cond do
      name == "" ->
        conn
        |> put_flash(:error, "Choisis un pseudo.")
        |> redirect(to: ~p"/rooms/#{game_id}")

      get_session(conn, :player_name) not in [nil, ""] ->
        conn
        |> put_flash(:error, "Tu as déjà choisi un pseudo pour cette session.")
        |> redirect(to: ~p"/rooms/#{game_id}")

      true ->
        case Uno.Games.join(game_id, name) do
          {:ok, _game} ->
            conn
            |> put_session(:player_name, name)
            |> redirect(to: ~p"/rooms/#{game_id}")

          {:error, :already_joined} ->
            # Si le pseudo existe déjà dans la room, on le met quand même en session
            conn
            |> put_session(:player_name, name)
            |> redirect(to: ~p"/rooms/#{game_id}")

          {:error, reason} ->
            conn
            |> put_flash(:error, "Erreur: #{inspect(reason)}")
            |> redirect(to: ~p"/rooms/#{game_id}")
        end
    end
  end


  def start(conn, %{"id" => game_id}) do
    IO.inspect(game_id, label: "START ROUTE HIT")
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

  defp parse_int_or_nil(nil), do: nil
  defp parse_int_or_nil(""), do: nil
  defp parse_int_or_nil(s), do: String.to_integer(s)

  defp parse_atom_or_nil(nil), do: nil
  defp parse_atom_or_nil(""), do: nil
  defp parse_atom_or_nil(s), do: String.to_existing_atom(s)
end
