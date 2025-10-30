defmodule Pulsarix.ProducerTest do
  use ExUnit.Case, async: false
  use Mimic

  import ExUnit.CaptureLog
  import MockUtils

  alias Pulsarix.Producer

  setup [:set_mimic_global, :mimic_brod]

  setup do
    Process.flag(:trap_exit, true)
    :ok
  end

  describe "startup producers" do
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

      %{opts: opts}
    end

    test "succeeds when client is valid", %{opts: opts} do
      assert :ignore = Producer.start_link(opts)
    end

    @error :invalid_client
    test "fails when client is invalid", %{opts: opts} do
      {{:error, @error}, log} =
        with_log(fn ->
          opts
          |> Keyword.put(:client, @error)
          |> Producer.start_link()
        end)

      assert log =~ "Failed to start producer with reason: :" <> Atom.to_string(@error)
    end
  end
end
