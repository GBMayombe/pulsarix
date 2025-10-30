defmodule Pulsarix.Supervisor do
  @moduledoc """
  The main supervisor for Pulsarix library. It supervises
  specific clients with their respective producers.
  """

  use Supervisor

  @doc """
  Starts pulsarix supervision tree.

  ## Options

  For more details, refer to [`Pulsarix.Options.definition/0`](Pulsarix.Options.html#definition/0).

  ## Example:

      iex> opts1 = [
      ...>   hosts: "localhost:9092,[2001:db8::1]:9093",
      ...>   client: :client1,
      ...>   client_config: [ssl: true],
      ...>   producers: [
      ...>     [
      ...>       topic: "topic-1",
      ...>       producer_config: [
      ...>         ack_timeout: 1000,
      ...>         required_acks: -1,
      ...>         compression: :snappy
      ...>       ]
      ...>     ]
      ...>   ]
      ...> ]

      iex> opts2 = [
      ...>   hosts: [{"localhost", 9094}, {"remote", 9095}],
      ...>   client: :client2,
      ...>   client_config: [sasl: {:scram_sha_256, "user", "pass"}],
      ...>   producers: [
      ...>     [
      ...>       topic: "topic-2",
      ...>       producer_config: [
      ...>         ack_timeout: 1000,
      ...>         required_acks: 0,
      ...>         compression: :gzip
      ...>       ]
      ...>     [
      ...>       topic: "topic-3",
      ...>       producer_config: [
      ...>         required_acks: 1,
      ...>         compression: :nocompression
      ...>       ]
      ...>     ]
      ...>   ]
      ...> ]

      iex> {:ok, pid} = Pulsarix.Supervisor.start_link([opts1, opts2])
  """
  @spec start_link([keyword()]) :: Supervisor.on_start()
  def start_link(list) do
    Supervisor.start_link(__MODULE__, list, name: __MODULE__)
  end

  @impl true
  def init(list) do
    children =
      Enum.map(
        list,
        &%{
          id: Keyword.fetch!(&1, :client),
          start: {Pulsarix.ClientProducersSupervisor, :start_link, [&1]},
          restart: :permanent
        }
      )

    Supervisor.init(children, strategy: :one_for_one)
  end
end
