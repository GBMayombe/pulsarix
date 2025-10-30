defmodule MockUtils do
  @moduledoc false

  @doc false
  def mimic_brod(_) do
    :brod
    |> Mimic.stub(:produce, &produce/5)
    |> Mimic.stub(:produce_cb, &produce_cb/6)
    |> Mimic.stub(:produce_sync, &other_produce/5)
    |> Mimic.stub(:produce_no_ack, &other_produce/5)
    |> Mimic.stub(:start_producer, &start_producer/3)
    |> Mimic.stub(:start_link_client, &start_client_link/3)
    |> Mimic.stub(:get_partitions_count_safe, &get_partition/2)

    :ok
  end

  ## Client Mocks
  defp start_client_link(_hosts, _client, _opts) do
    pid = spawn(fn -> Process.sleep(:infinity) end)
    {:ok, pid}
  end

  ## Producer Mocks
  defp start_producer(:invalid_client, _topic, _opts) do
    {:error, :invalid_client}
  end

  defp start_producer(_client, _topic, _opts) do
    :ok
  end

  ## Partition Mocks
  defp get_partition(_client, _topic), do: {:ok, 4}

  ## Produce Mocks
  defp produce(_client, :flagged_topic, _partition, _key, _value) do
    {:error, :some_error}
  end

  defp produce(_client, _topic, _partition, _key, _value) do
    {:ok, :some_callback_ref}
  end

  defp other_produce(_client, :flagged_topic, _partition, _key, _value) do
    {:error, :some_error}
  end

  defp other_produce(_client, _topic, _partition, _key, _value) do
    :ok
  end

  defp produce_cb(_client, :flagged_topic, _partition, _key, _value, _callback) do
    {:error, :some_error}
  end

  defp produce_cb(_client, _topic, _partition, _key, _value, _callback) do
    :ok
  end
end
