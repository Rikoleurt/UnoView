defmodule MyappWeb.RoomLive do
  use MyappWeb, :live_view

  @impl true
  def mount(%{"id" => game_id}, _session, socket) do
    # Quand le client est connecté (WebSocket prêt), on s'abonne au "canal" de la room
    if connected?(socket) do
      Phoenix.PubSub.subscribe(Myapp.PubSub, "room:#{game_id}")
    end

    # S'assurer que la partie existe
    _ = Uno.Games.start_game(game_id)

    socket =
      socket
      |> assign(:game_id, game_id)
      |> assign_game()

    {:ok, socket}
  end

  # Petite fonction utilitaire pour recharger l'état du jeu
  defp assign_game(socket) do
    game = Uno.Games.get_state(socket.assigns.game_id)
    assign(socket, :game, game)
  end

  @impl true
  def handle_event("join", %{"player_name" => player_name}, socket) do
    game_id = socket.assigns.game_id

    _ = Uno.Games.start_game(game_id)
    _ = Uno.Games.join(game_id, player_name)

    # On informe tous les autres LiveViews que le jeu a changé
    Phoenix.PubSub.broadcast(
      Myapp.PubSub,
      "room:#{game_id}",
      {:game_updated, game_id}
    )

    # Et on se met à jour nous-mêmes
    {:noreply, assign_game(socket)}
  end

  # Quand on reçoit un message PubSub d'une autre session
  @impl true
  def handle_info({:game_updated, game_id}, socket) do
    # On ne se met à jour que si c'est notre room
    if game_id == socket.assigns.game_id do
      {:noreply, assign_game(socket)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <h1>Partie <%= @game_id %></h1>

    <h2>Joueurs dans la room</h2>
    <ul>
      <%= for player <- @game.players do %>
        <li><%= player %></li>
      <% end %>
    </ul>

    <h2>Rejoindre la partie</h2>

    <form phx-submit="join">
      <label>
        Nom du joueur :
        <input type="text" name="player_name" />
      </label>

      <button type="submit">Rejoindre</button>
    </form>
    """
  end
end

