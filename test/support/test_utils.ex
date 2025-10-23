defmodule TestUtils do
  @moduledoc false

  require Logger

  @doc false
  def mimic_brod(_) do
    :brod
    |> Mimic.stub(:start_client, &start_client_mock/3)
    |> Mimic.stub(:stop_client, &stop_client_mock/1)
    |> Mimic.stub(:start_producer, &start_producer/3)

    # ExUnit.Callback return
    :ok
  end

  def start_client_mock(_hosts, :invalid_client, _opts) do
    {:error, :invalid_client}
  end

  def start_client_mock(_hosts, client, _opts) do
    spawn(fn -> Process.sleep(:infinity) end)
    |> Process.register(client)

    :ok
  end

  def stop_client_mock(:invalid_client) do
    :ok
  end

  def stop_client_mock(client) do
    client
    |> Process.whereis()
    |> Process.exit(:stopped)
  end

  def start_producer(_client, _topic, _opts), do: :ok
end
