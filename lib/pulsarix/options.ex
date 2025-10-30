defmodule Pulsarix.Options do
  @moduledoc """
  This module defines and validates configuration options for Pulsarix clients
  and producers.
  """

  @producer_config [
    ack_timeout: [
      type: :timeout,
      default: 10_000,
      doc: "Connection timeout when connecting to kafka"
    ],
    required_acks: [
      type: {:in, [0, 1, -1]},
      default: -1,
      doc: """
      https://kafka.apache.org/documentation/#producerconfigs_acks
      https://hexdocs.pm/brod/brod_producer.html#start_link/4
      """
    ],
    compression: [
      type: {:in, [:no_compression, :snappy, :gzip]},
      default: :no_compression,
      doc: """
      https://kafka.apache.org/documentation/#brokerconfigs_compression.type
      https://hexdocs.pm/brod/brod_producer.html#start_link/4
      """
    ]
  ]

  @client_config [
    ssl: [
      type: {:custom, __MODULE__, :validate_option, [:ssl]},
      default: false,
      doc: "SSL configuration. Set to true/false or provide keyword list of SSL options"
    ],
    sasl: [
      type: {:custom, __MODULE__, :validate_option, [:sasl]},
      default: :undefined,
      doc: "SASL configuration. :undefined to disable, or {:mechanism, username, password} tuple"
    ],
    default_producer_config: [
      type: :keyword_list,
      required: false,
      default: [],
      doc: "Producer configuration to use when auto_start_producers is true."
    ],
    allow_topic_auto_creation: [
      type: :boolean,
      default: false,
      doc: """
      By default, brod respects what is configured in the broker about topic auto-creation.
      i.e. whether `auto.create.topics.enable` is set in the broker configuration. However
      if `allow_topic_auto_creation` is set to false in client config, brod will avoid sending
      metadata requests that may cause an auto-creation of the topic regardless of what broker
      config is.
      """
    ],
    restart_delay_seconds: [
      type: :non_neg_integer,
      default: 10,
      doc: "Delay in seconds before attempting to restart a failed client connection."
    ],
    connect_timeout: [
      type: :timeout,
      default: 5_000,
      required: false,
      doc: "Timeout when trying to connect to an endpoint."
    ],
    request_timeout: [
      type: :timeout,
      default: 1_000,
      required: false,
      doc: "Timeout when waiting for a response, connection restart when timed out."
    ],
    auto_start_producers: [
      type: :boolean,
      default: false,
      doc: """
      If true, the client will spawn a producer automatically when user is trying to call `produce`
      even without starting the producer explicitly.
      """
    ]
  ]

  @opts [
    hosts: [
      type: {:custom, __MODULE__, :validate_option, [:hosts]},
      doc:
        "List of Kafka broker endpoints as {host, port} tuples or comma-separated HOST:PORT string",
      required: true
    ],
    client: [
      type: :atom,
      required: true,
      doc: """
      https://kafka.apache.org/documentation/#producerconfigs_client.id
      https://hexdocs.pm/brod/brod.html#start_link_client/3
      """
    ],
    client_config: [
      type: :keyword_list,
      doc: "Additional client configuration options",
      keys: @client_config,
      default: []
    ],
    producers: [
      type:
        {:list,
         {:keyword_list,
          [
            topic: [type: :string, doc: "Kafka topic name", required: true],
            producer_config: [
              type: :keyword_list,
              keys: @producer_config,
              default: [],
              doc: "Producer-specific configuration"
            ]
          ]}},
      doc: "List of producer configurations",
      required: true
    ]
  ]

  @doc """
  Returns the schema for validating combined client and producer options.

  Supported options:\n#{NimbleOptions.docs(@opts)}
  Where `producers` lists contain:
  1. `topic`: `binary`
  2. `producer_config`:
    \n#{NimbleOptions.docs(@producer_config, nest_level: 2)}

  ## Example:

      iex> opts = [
      ...>   hosts: "localhost:9092",
      ...>   client: :my_client,
      ...>   client_config: [ssl: true],
      ...>   producers: [
      ...>     [
      ...>       topic: "my-topic",
      ...>       producer_config: [
      ...>         ack_timeout: 1000,
      ...>         required_acks: -1,
      ...>         compression: :snappy
      ...>       ]
      ...>     ]
      ...>   ]
      ...> ]
      iex> {:ok, _new_opts} = Pulsarix.Options.validate_options(opts)

      iex> %NimbleOptions{} = Pulsarix.Options.definition()

  See the test files for more example configurations.
  """
  def definition, do: NimbleOptions.new!(@opts)

  @doc """
  Validates the provided options against the combined client and producer schema.
  """
  def validate_options(opts) do
    NimbleOptions.validate(opts, @opts)
  end

  @doc """
  Validates specific option types with custom validation rules.

  ## Options

  ### :hosts
  Validates Kafka broker endpoints. Accepts either a comma-separated string of host:port pairs
  or a list of host/port tuples.

  #### Examples
      # String format with single host
      iex> Pulsarix.Options.validate_option("localhost:9092", :hosts)
      {:ok, [{"localhost", 9092}]}

      # String format with multiple hosts
      iex> Pulsarix.Options.validate_option("localhost:9092,remote:9093", :hosts)
      {:ok, [{"localhost", 9092}, {"remote", 9093}]}

      # IPv6 address
      iex> Pulsarix.Options.validate_option("[2001:db8::1]:9092", :hosts)
      {:ok, [{"2001:db8::1", 9092}]}

      # List of tuples format
      iex> Pulsarix.Options.validate_option([{"localhost", 9092}], :hosts)
      {:ok, [{"localhost", 9092}]}

      # List with atom host
      iex> Pulsarix.Options.validate_option([{:localhost, 9092}], :hosts)
      {:ok, [{:localhost, 9092}]}

      # List with keyword list format
      iex> Pulsarix.Options.validate_option([[host: 9092]], :hosts)
      {:ok, [[host: 9092]]}

      # Invalid port number
      iex> Pulsarix.Options.validate_option([{"localhost", 70000}], :hosts)
      {:error, "Invalid hosts: expected list of {host, port} tuples or [host: port] or host:port pairs and ports between 1-65535"}

      iex> Pulsarix.Options.validate_option("[2001:db8::1]:67555", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      iex> Pulsarix.Options.validate_option("localhost:67555", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      # Invalid port format in string (non-integer)
      iex> Pulsarix.Options.validate_option("localhost:invalid", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      # String format with multiple hosts
      iex> Pulsarix.Options.validate_option(["localhost:9092,remote:$9093"], :hosts)
      {:error, "Invalid hosts: expected list of {host, port} tuples or [host: port] or host:port pairs and ports between 1-65535"}

      # Invalid port format in IPv6 string
      iex> Pulsarix.Options.validate_option("[2001:db8::1]:abc", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      # Empty IPv6 host
      iex> Pulsarix.Options.validate_option("[]:9092", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      # Empty hostname
      iex> Pulsarix.Options.validate_option(":9092", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      # Invalid host format (not string or list)
      iex> Pulsarix.Options.validate_option(123, :hosts)
      {:error, "Invalid hosts: expected string 'host:port' or list of host/port pairs"}

      # Invalid string format
      iex> Pulsarix.Options.validate_option("localhost", :hosts)
      {:error, "Invalid hosts: expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"}

      # Invalid list entry format
      iex> Pulsarix.Options.validate_option([{123, "not_a_port"}], :hosts)
      {:error, "Invalid hosts: expected list of {host, port} tuples or [host: port] or host:port pairs and ports between 1-65535"}

  ### :sasl
  Validates SASL authentication configuration. Accepts :undefined to disable SASL or
  a tuple of {mechanism, username, password} where mechanism is one of :plain,
  :scram_sha_256, or :scram_sha_512.

  #### Examples
      # Disable SASL
      iex> Pulsarix.Options.validate_option(:undefined, :sasl)
      {:ok, :undefined}

      # PLAIN mechanism
      iex> Pulsarix.Options.validate_option({:plain, "user", "pass"}, :sasl)
      {:ok, {:plain, "user", "pass"}}

      # SCRAM-SHA-256 mechanism
      iex> Pulsarix.Options.validate_option({:scram_sha_256, "user", "pass"}, :sasl)
      {:ok, {:scram_sha_256, "user", "pass"}}

      # Invalid mechanism
      iex> Pulsarix.Options.validate_option({:invalid, "user", "pass"}, :sasl)
      {:error, "Invalid sasl: expected {:mechanism, username, password} where mechanism is one of: :plain, :scram_sha_256, :scram_sha_512"}

      # Invalid username type
      iex> Pulsarix.Options.validate_option({:plain, :not_a_string, "pass"}, :sasl)
      {:error, "Invalid sasl: expected {:mechanism, username, password} where mechanism is one of: :plain, :scram_sha_256, :scram_sha_512"}

      # Non-tuple value
      iex> Pulsarix.Options.validate_option(:not_a_tuple, :sasl)
      {:error, "Invalid sasl: expected {:mechanism, username, password} where mechanism is one of: :plain, :scram_sha_256, :scram_sha_512"}

  ### :ssl
  Validates SSL configuration. Accepts a boolean to enable/disable SSL or a keyword list
  of SSL options.

  #### Examples
      # Boolean values
      iex> Pulsarix.Options.validate_option(true, :ssl)
      {:ok, true}

      iex> Pulsarix.Options.validate_option(false, :ssl)
      {:ok, false}

      # SSL options as keyword list
      iex> Pulsarix.Options.validate_option([certfile: "cert.pem", keyfile: "key.pem"], :ssl)
      {:ok, [certfile: "cert.pem", keyfile: "key.pem"]}

      # Empty keyword list is valid
      iex> Pulsarix.Options.validate_option([], :ssl)
      {:ok, []}

      # Invalid list (not keyword list)
      iex> Pulsarix.Options.validate_option(["not-keyword-list"], :ssl)
      {:error, "Invalid ssl: expected keyword list of SSL options or boolean"}

      # Invalid type (not boolean or list)
      iex> Pulsarix.Options.validate_option(:not_bool_or_list, :ssl)
      {:error, "Invalid ssl: expected keyword list of SSL options or boolean"}
  """
  def validate_option(value, option)

  @valid_sasl_mechanisms [:plain, :scram_sha_256, :scram_sha_512]

  def validate_option(value, :hosts) when is_binary(value) do
    case parse_hosts_string(value) do
      {:ok, hosts} ->
        {:ok, hosts}

      :error ->
        validation_error(
          :hosts,
          "expected format: 'host:port' or 'host1:port1,host2:port2' and port between 1-65535"
        )
    end
  end

  def validate_option(hosts, :hosts) when is_list(hosts) do
    if Enum.all?(hosts, &valid_host_entry?/1) do
      {:ok, hosts}
    else
      validation_error(
        :hosts,
        "expected list of {host, port} tuples or [host: port] or host:port pairs and ports between 1-65535"
      )
    end
  end

  def validate_option(_value, :hosts) do
    validation_error(:hosts, "expected string 'host:port' or list of host/port pairs")
  end

  def validate_option(:undefined, :sasl), do: {:ok, :undefined}

  def validate_option({mechanism, username, password} = value, :sasl)
      when mechanism in @valid_sasl_mechanisms and is_binary(username) and is_binary(password) do
    {:ok, value}
  end

  def validate_option(_value, :sasl) do
    mechanisms = Enum.map_join(@valid_sasl_mechanisms, ", ", &inspect/1)

    validation_error(
      :sasl,
      "expected {:mechanism, username, password} where mechanism is one of: #{mechanisms}"
    )
  end

  def validate_option(value, :ssl) when is_boolean(value), do: {:ok, value}

  def validate_option(value, :ssl) when is_list(value) do
    if Keyword.keyword?(value) do
      {:ok, value}
    else
      validation_error(:ssl, "expected keyword list of SSL options or boolean")
    end
  end

  def validate_option(_value, :ssl) do
    validation_error(:ssl, "expected keyword list of SSL options or boolean")
  end

  defp validation_error(option, message) do
    {:error, "Invalid #{option}: #{message}"}
  end

  defp valid_host_entry?(value) when is_binary(value),
    do: match?({:ok, _}, parse_host_port(value))

  defp valid_host_entry?({host, port}) when is_binary(host) or is_atom(host),
    do: is_integer(port) and port in 1..65_535

  defp valid_host_entry?([{host, port}]) when is_binary(host) or is_atom(host),
    do: is_integer(port) and port in 1..65_535

  defp valid_host_entry?(_), do: false

  def parse_hosts_string(string) when is_binary(string) do
    hosts =
      string
      |> String.split(",", trim: true)
      |> Enum.map(&parse_host_port/1)

    if Enum.all?(hosts, &match?({:ok, _}, &1)) do
      {:ok, Enum.map(hosts, fn {:ok, pair} -> pair end)}
    else
      :error
    end
  end

  def parse_host_port(host_port) do
    case Regex.run(
           ~r/^(?:\[([0-9a-fA-F:]+)\]|([a-zA-Z0-9][-a-zA-Z0-9.]+)):(\d{1,5})$/,
           String.trim(host_port),
           capture: :all_but_first
         ) do
      [ipv6, "", port] when ipv6 != "" ->
        # IPv6 case
        case Integer.parse(port) do
          {port, ""} when port in 1..65_535 -> {:ok, {ipv6, port}}
          _ -> :error
        end

      ["", host, port] when host != "" ->
        # Hostname or IPv4 case
        case Integer.parse(port) do
          {port, ""} when port in 1..65_535 -> {:ok, {host, port}}
          _ -> :error
        end

      _ ->
        :error
    end
  end
end
