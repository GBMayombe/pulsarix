Application.ensure_all_started(:mimic)
Mimic.copy(:brod)

ExUnit.start()
