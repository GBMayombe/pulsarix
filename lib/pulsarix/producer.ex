defmodule Pulsarix.Producer do
  @moduledoc false

  use GenServer

  require Logger

  defstruct [:hosts, :topic, :client, :client_opts, :producer_opts]

  @telemetry_event [:pulsarix, :client, :producer]

  def start_link(opts) do
    GenServer.start_link(
      __MODULE__,
      opts,
      name: __MODULE__
    )
  end

  @impl true
  def init(opts) do
    Process.flag(:trap_exit, true)

    state = %__MODULE__{
      hosts: Keyword.fetch!(opts, :hosts),
      topic: Keyword.fetch!(opts, :topic),
      client: Keyword.fetch!(opts, :client),
      client_opts: Keyword.get(opts, :client_opts, []),
      producer_opts: Keyword.get(opts, :producer_opts, [])
    }

    {:ok, state, {:continue, :start_client_and_producer}}
  end

  @impl true
  def handle_continue(:start_client_and_producer, state) do
    start_client_and_producer(state)

    {:noreply, state}
  end

  @impl true
  def handle_info({:DOWN, _, _, _, reason}, state) do
    Logger.warning("Client down with reason: #{inspect(reason)}")
    start_client_and_producer(state)
    {:noreply, state}
  end

  @impl true
  def terminate(_reason, %{client: client}) do
    :brod.stop_client(client)
    :ok
  end

  # Internal functions
  def start_client_and_producer(state) do
    :telemetry.span(
      @telemetry_event,
      %{},
      fn ->
        state
        |> do_start_client_and_producer()
        |> span_result(state)
      end
    )
  end

  def do_start_client_and_producer(state) do
    with :ok <- start_client(state),
         :ok <- start_producer(state) do
      {:ok, :success}
    end
  end

  def start_client(%__MODULE__{hosts: hosts, client: client} = state) do
    with :ok <- :brod.start_client(hosts, client, state.client_opts),
         pid when is_pid(pid) <- Process.whereis(client),
         ref when is_reference(ref) <- Process.monitor(pid) do
      :ok
    end
  end

  def start_producer(%__MODULE__{client: client, topic: topic} = state) do
    :ok = :brod.start_producer(client, topic, state.producer_opts)
  end

  def span_result({:ok, :success}, state) do
    {
      :ok,
      %{
        hosts: state.hosts,
        topic: state.topic,
        client: state.client,
        status: :ok
      }
    }
  end

  def span_result(error, state) do
    {
      error,
      %{
        hosts: state.hosts,
        topic: state.topic,
        client: state.client,
        status: :error,
        reason: error
      }
    }
  end
end
