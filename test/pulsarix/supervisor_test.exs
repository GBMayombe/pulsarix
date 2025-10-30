defmodule Pulsarix.SupervisorTest do
  use ExUnit.Case, async: false
  use Mimic

  import MockUtils

  setup [:set_mimic_global, :mimic_brod]

  test "starts client producers supervisors" do
    opts1 = [
      hosts: "localhost:9092",
      client: :client_one,
      client_config: [],
      producers: [
        [topic: "topic-one"],
        [topic: "topic-two"]
      ]
    ]

    opts2 = [
      hosts: "localhost:9092",
      client: :client_two,
      client_config: [],
      producers: [
        [topic: "topic-three"]
      ]
    ]

    assert {:ok, _pid} =
             Pulsarix.Supervisor.start_link([opts1, opts2])
  end
end
