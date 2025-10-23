defmodule Pulsarix.ProducerTest do
  use ExUnit.Case, async: false
  use Mimic

  import TestUtils
  import ExUnit.CaptureLog

  require Logger

  @client :some_service
  @opts [
    hosts: [localhost: 9092],
    topic: "test",
    client: @client,
    client_opts: [],
    producer_opts: []
  ]

  @telemetry_event [:pulsarix, :client, :producer, :stop]

  setup [:set_mimic_global, :mimic_brod, :attach_event_handler]

  describe "start up" do
    setup data do
      {:ok, pid} = Pulsarix.Producer.start_link(@opts)

      on_exit(fn ->
        Process.exit(pid, :normal)
        :telemetry.detach(data.ref)
      end)

      {:ok, data}
    end

    test "client and producers", %{ref: ref} do
      assert_receive {@telemetry_event, ^ref, _measurements, _metadata}, 1_000
    end

    test "restart client after a crash", %{ref: ref} do
      assert capture_log([level: :warning], fn ->
               :brod.stop_client(@client)
               Process.sleep(200)
             end) =~ "Client down with reason: :stopped"

      assert_receive {@telemetry_event, ^ref, _measurements, _metadata}, 1_000
    end
  end

  describe "invalid client" do
    setup data do
      {:ok, pid} =
        @opts
        |> Keyword.replace!(:client, :invalid_client)
        |> Pulsarix.Producer.start_link()

      on_exit(fn ->
        Process.exit(pid, :normal)
        :telemetry.detach(data.ref)
      end)

      {:ok, data}
    end

    test "fail to start client", %{ref: ref} do
      assert_receive {@telemetry_event, ^ref, _measurements,
                      %{reason: {:error, :invalid_client}}},
                     1_000
    end
  end

  def attach_event_handler(_) do
    ref = :telemetry_test.attach_event_handlers(self(), [@telemetry_event])
    %{ref: ref}
  end
end
