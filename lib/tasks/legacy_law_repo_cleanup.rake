# frozen_string_literal: true

desc 'Remove legacy Dickinson Law IDEAS and Penn State Law eLibrary data (dry run by default; pass [false] to execute)'
task :legacy_law_repo_cleanup, [:dry_run] => :environment do |_t, args|
  dry_run = args.fetch(:dry_run, 'true') != 'false'
  LegacyLawRepoCleanupService.call(dry_run: dry_run)
end
