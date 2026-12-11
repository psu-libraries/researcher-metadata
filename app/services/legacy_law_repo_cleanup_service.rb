# frozen_string_literal: true

class LegacyLawRepoCleanupService
  LEGACY_IMPORT_SOURCES = [
    'Penn State Law eLibrary Repo',
    'Dickinson Law IDEAS Repo'
  ].freeze

  LEGACY_OA_LOCATION_SOURCES = [
    Source::PSU_LAW_ELIBRARY,
    Source::DICKINSON_IDEAS
  ].freeze

  PROTECTED_OA_LOCATION_SOURCES = [
    Source::USER,
    Source::SCHOLARSPHERE
  ].freeze

  def self.call(dry_run: true)
    new(dry_run: dry_run).call
  end

  def initialize(dry_run: true)
    @dry_run = dry_run
  end

  def call
    legacy_only_pubs = legacy_only_publications.to_a
    eligible_pubs, protected_pubs = legacy_only_pubs.partition { |pub| safe_to_delete?(pub) }

    if dry_run
      report_dry_run(eligible_pubs, protected_pubs)
      return
    end

    ActiveRecord::Base.transaction do
      delete_publications(eligible_pubs)
      deleted_oa_locations = legacy_open_access_locations.destroy_all
      deleted_imports = legacy_publication_imports.destroy_all

      report_results(
        deleted_pubs_count: eligible_pubs.size,
        protected_pubs: protected_pubs,
        deleted_oa_locations_count: deleted_oa_locations.size,
        deleted_imports_count: deleted_imports.size
      )
    end
  end

  private

    attr_reader :dry_run

    def legacy_only_publications
      Publication
        .where(
          <<-SQL.squish, LEGACY_IMPORT_SOURCES, LEGACY_IMPORT_SOURCES
            EXISTS (
              SELECT 1 FROM publication_imports
              WHERE publication_imports.publication_id = publications.id
                AND publication_imports.source IN (?)
            ) AND NOT EXISTS (
              SELECT 1 FROM publication_imports
              WHERE publication_imports.publication_id = publications.id
                AND publication_imports.source NOT IN (?)
            )
          SQL
        )
        .includes(:duplicate_group, :non_duplicate_groups)
    end

    def safe_to_delete?(publication)
      !publication.activity_insight_oa_files.exists? &&
        !publication.open_access_locations.exists?(source: PROTECTED_OA_LOCATION_SOURCES) &&
        !InternalPublicationWaiver.joins(:authorship).exists?(authorships: { publication_id: publication.id }) &&
        !ScholarsphereWorkDeposit.joins(:authorship).exists?(authorships: { publication_id: publication.id })
    end

    def legacy_open_access_locations
      OpenAccessLocation.where(source: LEGACY_OA_LOCATION_SOURCES)
    end

    def legacy_publication_imports
      PublicationImport.where(source: LEGACY_IMPORT_SOURCES)
    end

    def delete_publications(publications)
      affected_duplicate_groups = Set.new
      affected_non_duplicate_groups = Set.new

      publications.each do |pub|
        affected_duplicate_groups << pub.duplicate_group if pub.duplicate_group
        affected_non_duplicate_groups.merge(pub.non_duplicate_groups)
        pub.destroy!
      end

      cleanup_duplicate_groups(affected_duplicate_groups)
      cleanup_non_duplicate_groups(affected_non_duplicate_groups)
    end

    def cleanup_duplicate_groups(groups)
      groups.each do |group|
        remaining = group.publications.reload
        next if remaining.size > 1

        remaining.first&.update!(duplicate_group: nil)
        group.destroy!
      end
    end

    def cleanup_non_duplicate_groups(groups)
      groups.each do |group|
        next if group.memberships.reload.size > 1

        group.destroy!
      end
    end

    def report_dry_run(eligible_pubs, protected_pubs)
      eligible_ids = eligible_pubs.map(&:id)
      remaining_oa_count = legacy_open_access_locations.where.not(publication_id: eligible_ids).count
      remaining_import_count = legacy_publication_imports.where.not(publication_id: eligible_ids).count

      puts '[DRY RUN] No records were deleted.'
      puts "Publications to delete (legacy-only): #{eligible_pubs.size}"
      puts "Legacy-only publications skipped (protected associations): #{protected_pubs.size}"
      puts "Skipped publication IDs: #{protected_pubs.map(&:id).join(', ')}" if protected_pubs.any?
      puts "Remaining legacy OpenAccessLocations to delete (on kept publications): #{remaining_oa_count}"
      puts "Remaining legacy PublicationImports to delete (on kept publications): #{remaining_import_count}"
    end

    def report_results(deleted_pubs_count:, protected_pubs:, deleted_oa_locations_count:, deleted_imports_count:)
      puts "Deleted publications (legacy-only): #{deleted_pubs_count}"
      puts "Skipped legacy-only publications (protected associations): #{protected_pubs.size}"
      puts "Skipped publication IDs: #{protected_pubs.map(&:id).join(', ')}" if protected_pubs.any?
      puts "Deleted remaining legacy OpenAccessLocations: #{deleted_oa_locations_count}"
      puts "Deleted remaining legacy PublicationImports: #{deleted_imports_count}"
    end
end
