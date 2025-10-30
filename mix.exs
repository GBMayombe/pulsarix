defmodule Pulsarix.MixProject do
  use Mix.Project

  @version "1.0.0"
  @source_url "https://github.com/GBMayombe/pulsarix"

  def project do
    [
      app: :pulsarix,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      elixirc_paths: elixirc_paths(Mix.env()),
      description: description(),
      aliases: aliases(),
      dialyzer: dialyzer(),
      deps: deps(),
      docs: docs(),
      package: package(),

      # Testing
      test_coverage: [
        tool: ExCoveralls
      ],
      preferred_cli_env: [
        check: :test,
        coveralls: :test,
        "coveralls.detail": :test,
        "coveralls.post": :test,
        "coveralls.json": :test,
        "coveralls.html": :test
      ]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:brod, "~> 4.4"},
      {:snappyer, "~> 1.2"},
      {:telemetry, "~> 1.3"},
      {:nimble_options, "~> 1.1"},

      # Documentation
      {:ex_doc, "~> 0.38", only: :dev, runtime: false},

      # Test & Code Analysis
      {:mimic, "~> 2.1", only: [:test]},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:excoveralls, "~> 0.18", only: [:dev, :test], runtime: false}
    ]
  end

  defp description do
    """
    A lightweight Kafka wrapper built on top of Brod,
    providing simple producer abstractions for Elixir
    applications.
    """
  end

  defp docs do
    [
      main: "Pulsarix",
      extras: ["README.md", "CHANGELOG.md"],
      source_ref: "v#{@version}",
      source_url: @source_url
    ]
  end

  defp package do
    [
      name: :pulsarix,
      licenses: ["Apache-2.0"],
      maintainers: ["GBMayombe"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp aliases do
    [
      check: [
        "compile --warnings-as-errors",
        "format --check-formatted",
        "credo --strict",
        "coveralls.html",
        "dialyzer --format short"
      ]
    ]
  end

  defp dialyzer do
    [
      plt_add_apps: [:mix, :ex_unit],
      plt_core_path: "_plts",
      plt_file: {:no_warn, "_plts/pulsarix.plt"},
      flags: [
        :unmatched_returns,
        :error_handling,
        :underspecs,
        :no_opaque,
        :no_return,
        :unknown
      ]
    ]
  end
end
