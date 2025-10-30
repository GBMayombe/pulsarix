defmodule Pulsarix.ClientProducersSupervisor do
  @moduledoc false

  use Supervisor

  @spec start_link(keyword()) :: Supervisor.on_start()
  def start_link(opts) do
    Supervisor.start_link(__MODULE__, opts)
  end

  @impl true
  def init(opts) do
    opts = NimbleOptions.validate!(opts, Pulsarix.Options.definition())

    children = [
      {Pulsarix.ClientSupervisor, opts},
      {Pulsarix.Producer, opts}
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end
end
