# frozen_string_literal: true

class ActivityInsightOAFile < ApplicationRecord
  ACCEPTED_VERSION = 'acceptedVersion'
  PUBLISHED_VERSION = 'publishedVersion'
  NOT_ARTICLE_FILE = 'notArticleFile'
  NO_POLICY_FOUND = 'noPolicyFound'

  ALLOWED_VERSIONS = [
    ACCEPTED_VERSION,
    PUBLISHED_VERSION,
    'unknown',
    NOT_ARTICLE_FILE,
    NO_POLICY_FOUND
  ].freeze

  def self.export_statuses
    ['Cannot Deposit',
     'Already Openly Available',
     'Deposited to ScholarSphere',
     'In Progress',
     nil]
  end

  def self.licenses
    ScholarsphereWorkDeposit.rights
  end

  def self.license_options
    ScholarsphereWorkDeposit.rights_options
  end

  belongs_to :publication,
             inverse_of: :activity_insight_oa_files

  belongs_to :user

  mount_uploader :file_download_location, ActivityInsightFileUploader

  scope :subject_to_ai_oa_workflow, -> {
    left_outer_joins(:publication)
      .where(publication: { publication_type: Publication.oa_publication_types })
      .left_outer_joins(publication: :open_access_locations)
      .joins(:user)
      .where(
        <<-SQL.squish
          NOT EXISTS (
            SELECT * FROM open_access_locations
            WHERE open_access_locations.publication_id = publication.id
              AND (
                open_access_locations.source = '#{Source::SCHOLARSPHERE}'
                OR open_access_locations.source = '#{Source::PSU_LAW_ELIBRARY}'
                OR open_access_locations.source = '#{Source::DICKINSON_IDEAS}'
                OR open_access_locations.source = '#{Source::DICKINSON_INSIGHT}'
              )
          )
        SQL
      )
      .where(%{(publication.open_access_status != 'gold' AND publication.open_access_status != 'hybrid') OR publication.open_access_status IS NULL})
      .where.not("users.psu_identity->'data'->>'affiliation' = ?", '["MEMBER"]')
      .distinct
  }

  scope :ready_for_download, -> {
    subject_to_ai_oa_workflow
      .where(file_download_location: nil)
      .where.not(location: nil)
      .where(downloaded: nil)
  }

  scope :needs_version_check, -> {
    subject_to_ai_oa_workflow
      .where.not(file_download_location: nil)
      .where(version_checked: nil)
      .where(downloaded: true)
      .where(version: nil)
  }

  scope :send_oa_status_to_activity_insight, -> {
    left_outer_joins(:publication)
      .where(publication: { publication_type: Publication.oa_publication_types })
      .left_outer_joins(publication: :open_access_locations)
      .where(
        <<-SQL.squish
          publication.open_access_status = 'gold'
          OR publication.open_access_status = 'hybrid'
          OR EXISTS (
            SELECT * FROM open_access_locations
            WHERE open_access_locations.publication_id = publication.id
              AND (
                open_access_locations.source = '#{Source::SCHOLARSPHERE}'
                OR open_access_locations.source = '#{Source::PSU_LAW_ELIBRARY}'
                OR open_access_locations.source = '#{Source::DICKINSON_IDEAS}'
                OR open_access_locations.source = '#{Source::DICKINSON_INSIGHT}'
              )
          )
        SQL
      )
      .where(exported_oa_status_to_activity_insight: nil)
      .distinct
  }

  scope :needs_permissions_check, -> {
    where(%{version = 'acceptedVersion' OR version = 'publishedVersion'})
      .where(permissions_last_checked_at: nil)
  }

  S3_AUTHORIZER_HOST_NAME = 'ai-s3-authorizer.libraries.psu.edu'

  validates :license, inclusion: { in: licenses, allow_blank: true }
  validates :version, inclusion: { in: ALLOWED_VERSIONS, allow_nil: true }
  validates :intellcont_id, :post_file_id, :location,
            presence: true,
            unless: -> { Array(validation_context).include?(:admin_edit) }

  delegate :doi_url_path, to: :publication, prefix: false
  delegate :doi, to: :publication, prefix: false

  def stored_file_path
    file_download_location.file&.file
  end

  def download_filename
    return location.split('/').last unless location == nil
    return download_location_value.split('/').last unless download_location_value == nil

    nil
  end

  def update_download_location
    update_column(:file_download_location, download_filename)
  end

  def download_uri
    "https://#{S3_AUTHORIZER_HOST_NAME}/api/v1/#{URI::DEFAULT_PARSER.escape(location)}" if location
  end

  def version_status_display
    return I18n.t('file_versions.published_version_display') if version == PUBLISHED_VERSION

    return I18n.t('file_versions.accepted_version_display') if version == ACCEPTED_VERSION

    return I18n.t('file_versions.not_article_file_display') if version == NOT_ARTICLE_FILE

    'Unknown Version'
  end

  def download_location_value
    read_attribute(:file_download_location)
  end

  def journal
    publication.preferred_journal_title
  end

  rails_admin do
    create do
      field(:publication) do
        required true
      end
      field(:user)
      field :version, :enum do
        enum do
          ActivityInsightOAFile::ALLOWED_VERSIONS.map { |v| [v, v] }
        end
      end
      field :file_download_location, :carrierwave
    end

    show do
      group :publication_info do
        field(:publication)
        field(:doi)
        field(:journal)
      end

      group :file_info do
        field(:location)
        field(:version)
        field(:user)
        field(:created_at)
        field(:updated_at)
        field(:exported_oa_status_to_activity_insight)
        field 'File download' do
          formatted_value do
            bindings[:view].link_to(bindings[:object].download_location_value.to_s, Rails.application.routes.url_helpers.activity_insight_oa_workflow_file_download_path(bindings[:object].id))
          end
        end
        field(:downloaded)
        field(:version_checked)
      end

      group :open_access_permissions do
        field(:permissions_last_checked_at)
        field(:license)
        field(:set_statement)
        field(:checked_for_set_statement)
        field(:embargo_date)
        field(:checked_for_embargo_date)
      end
    end

    list do
      field(:id)
      field(:publication)
      field(:downloaded)
      field(:version)
      field(:created_at)
      field(:updated_at)
      field(:permissions_last_checked_at)
      field(:user)
      field(:download_location_value) { label 'File download' }
      field(:version_checked)
      field(:exported_oa_status_to_activity_insight)
      field(:location)
    end

    edit do
      group :publication_info do
        field(:publication) { read_only true }
        field(:doi) { read_only true }
        field(:journal) { read_only true }
      end

      group :file_info do
        field(:location) { read_only true }
        field 'File' do
          read_only true
          formatted_value do
            bindings[:view].link_to("Download #{bindings[:object].download_filename}", Rails.application.routes.url_helpers.activity_insight_oa_workflow_file_download_path(bindings[:object].id))
          end
        end
        field(:version, :enum) do
          required true
          enum do
            ActivityInsightOAFile::ALLOWED_VERSIONS.map { |v| [v, v] }
          end
        end
      end

      group :open_access_permissions do
        field(:license, :enum) do
          enum do
            ActivityInsightOAFile.license_options
          end
        end
        field(:set_statement)
        field(:checked_for_set_statement)
        field(:embargo_date)
        field(:checked_for_embargo_date)
      end
    end
  end
end
