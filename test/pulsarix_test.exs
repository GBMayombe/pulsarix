defmodule PulsarixTest do
  use ExUnit.Case, async: false
  use Mimic

  import MockUtils

  setup [:set_mimic_global, :mimic_brod, :attach_event_handler]

  @telemetry_produce_event [:pulsarix, :produce, :msg, :stop]

  setup do
    Process.flag(:trap_exit, true)
    :ok
  end

  describe "produce messages" do
    setup do
      opts = [
        hosts: "localhost:9092",
        client: :my_client,
        client_config: [ssl: true],
        producers: [
          [
            topic: "my-topic",
            producer_config: [
              ack_timeout: 1000,
              required_acks: -1,
              compression: :snappy
            ]
          ]
        ]
      ]

      assert :ignore = Pulsarix.Producer.start_link(opts)
      :ok
    end

    test "produce/4 sends message successfully", %{ref: ref} do
      assert :ok = Pulsarix.produce(:my_client, "my-topic", "key", "value")
      assert_receive_telemetry_event(ref, :success)
    end

    test "produce/4 returns error on failure", %{ref: ref} do
      assert {:error, :some_error} =
               Pulsarix.produce(:my_client, :flagged_topic, "key", "value")

      assert_receive_telemetry_event(ref, :error, :some_error)
    end

    test "produce_sync/4 sends message successfully", %{ref: ref} do
      assert :ok = Pulsarix.produce_sync(:my_client, "my-topic", "key", "value")
      assert_receive_telemetry_event(ref, :success)
    end

    test "produce_sync/4 returns error on failure", %{ref: ref} do
      assert {:error, :some_error} =
               Pulsarix.produce_sync(:my_client, :flagged_topic, "key", "value")

      assert_receive_telemetry_event(ref, :error, :some_error)
    end

    test "produce_async/5 sends message successfully", %{ref: ref} do
      callback = fn _partition, _offset -> :ok end
      assert :ok = Pulsarix.produce_async(:my_client, "my-topic", "key", "value", callback)
      assert_receive_telemetry_event(ref, :success)
    end

    test "produce_async/5 returns error on failure", %{ref: ref} do
      callback = fn _partition, _offset -> :ok end

      assert {:error, :some_error} =
               Pulsarix.produce_async(
                 :my_client,
                 :flagged_topic,
                 "key",
                 "value",
                 callback
               )

      assert_receive_telemetry_event(ref, :error, :some_error)
    end

    test "produce_no_ack/4 sends message successfully", %{ref: ref} do
      assert :ok = Pulsarix.produce_no_ack(:my_client, "my-topic", "key", "value")
      assert_receive_telemetry_event(ref, :success)
    end

    test "produce_no_ack/4 returns error on failure", %{ref: ref} do
      assert {:error, :some_error} =
               Pulsarix.produce_no_ack(:my_client, :flagged_topic, "key", "value")

      assert_receive_telemetry_event(ref, :error, :some_error)
    end
  end

  defp attach_event_handler(_) do
    ref = :telemetry_test.attach_event_handlers(self(), [@telemetry_produce_event])
    %{ref: ref}
  end

  defp assert_receive_telemetry_event(ref, status, reason \\ nil) do
    case status do
      :success ->
        assert_receive {@telemetry_produce_event, ^ref, _measurements, %{status: :success}}

      :error ->
        assert_receive {@telemetry_produce_event, ^ref, _measurements,
                        %{status: :error, reason: ^reason}}
    end
  end
end
