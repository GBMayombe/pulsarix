defmodule Pulsarix.ClientSupervisor do
  @moduledoc false

  use Supervisor

  def start_link(opts) do
    Supervisor.start_link(__MODULE__, opts)
  end

  @impl true
  def init(opts) do
    endpoints = Keyword.fetch!(opts, :hosts)
    client = Keyword.fetch!(opts, :client)
    config = Keyword.get(opts, :client_config, [])

    children = [
      %{
        id: client,
        start: {:brod, :start_link_client, [endpoints, client, config]},
        restart: :permanent
      }
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end
end
