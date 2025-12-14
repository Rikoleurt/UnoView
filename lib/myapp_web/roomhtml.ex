defmodule MyappWeb.RoomHTML do
  use MyappWeb, :html

  embed_templates "room_html/*"

  def card_label(%Uno.Model.Card{color: color, number: number, effect: effect}) do
    cond do
      effect != nil -> "#{color} #{effect}"
      number != nil -> "#{color} #{number}"
      true -> "#{color}"
    end
  end
end
