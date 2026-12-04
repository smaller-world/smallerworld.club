# rubocop:disable Rails/Output, Lint/MissingCopEnableDirective
# typed: true
# frozen_string_literal: true

# Run using mise ci (or bin/ci).

require "sorbet-runtime"

def system!(*args)
  system(*T.unsafe(args), exception: true)
end

postgres_pid = nil
if !system("bin/container-running", "postgres")
  puts "Starting Postgres for CI..."
  postgres_pid = Process.spawn(
    "bin/postgres",
    out: File::NULL,
    err: File::NULL,
    pgroup: true,
  )
  system!("bin/await-postgres")
  puts "* PID: #{postgres_pid}"
else
  system!("bin/await-postgres")
end

begin
  ActiveSupport::ContinuousIntegration.run do
    step("Security: Ruby", "mise run audit:ruby")
    step("Security: JavaScript", "mise run audit:js")
    step("Checks", "mise run check --all")
    step("Tests", "mise run test:all -v")
  end
ensure
  if postgres_pid
    begin
      Process.kill("INT", -postgres_pid)
    rescue Errno::ESRCH
      # The process may have already exited after a startup failure.
    end
    Process.wait(postgres_pid)
  end
end
