defmodule Pulsarix.Producer do
  @moduledoc false

  use GenServer, restart: :transient

  require Logger

  ## API

  @doc false
  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts), do: GenServer.start_link(__MODULE__, opts)

  ## Callback
  @impl true
  def init(opts) do
    {client, opts} = Keyword.pop!(opts, :client)
    producers = Keyword.fetch!(opts, :producers)

    case start_producers(client, producers) do
      {:error, reason} -> {:stop, reason}
      :ok -> :ignore
    end
  end

  # Internal Functions
  defp start_producers(client, producers) do
    Enum.reduce_while(producers, nil, fn producer, _acc ->
      case do_start_producer(client, producer) do
        :ok ->
          {:cont, :ok}

        {:error, reason} ->
          Logger.error("Failed to start producer with reason: #{inspect(reason)}")
          {:halt, {:error, reason}}
      end
    end)
  end

  defp do_start_producer(client, producer) do
    config = Keyword.fetch!(producer, :producer_config)
    topic = Keyword.fetch!(producer, :topic)

    :brod.start_producer(client, topic, config)
  end
end
