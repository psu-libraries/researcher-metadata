# frozen_string_literal: true

class PublicationMergeBasePolicy
  def initialize(publications)
    @publications = publications
  end

  def attributes
    {
      doi_error: doi_error_to_keep,
      flagged_for_review: flagged_for_review_to_keep,
      permissions_last_checked_at: permissions_last_checked_at_to_keep,
      preferred_file_version_none_email_sent: preferred_file_version_none_email_sent_to_keep,
      preferred_version: preferred_version_to_keep,
      preferred_version_updated_at: preferred_version_updated_at_to_keep,
      preferred_version_updated_by: preferred_version_updated_by_to_keep,
      wrong_oa_version_notification_sent_at: wrong_oa_version_notification_sent_at_to_keep
    }
  end

  private

    attr_reader :publications

    def doi_error_to_keep
      true if publications.any?(&:doi_error)
    end

    def flagged_for_review_to_keep
      true if publications.any?(&:flagged_for_review)
    end

    def permissions_last_checked_at_to_keep
      preferred_version_source&.permissions_last_checked_at
    end

    def preferred_file_version_none_email_sent_to_keep
      return true if publications.any?(&:preferred_file_version_none_email_sent)
      return false if publications.any? { |p| p.preferred_file_version_none_email_sent == false }

      nil
    end

    def preferred_version_to_keep
      preferred_version_source&.preferred_version
    end

    def preferred_version_updated_at_to_keep
      preferred_version_source&.preferred_version_updated_at
    end

    def preferred_version_updated_by_to_keep
      preferred_version_source&.preferred_version_updated_by
    end

    def wrong_oa_version_notification_sent_at_to_keep
      publications.filter_map(&:wrong_oa_version_notification_sent_at).max
    end

    def preferred_version_source
      return @preferred_version_source if defined?(@preferred_version_source)

      user_updated = publications.select { |p| preferred_version_updated_by_user?(p) }
      @preferred_version_source =
        user_updated.select(&:preferred_version_updated_at).max_by(&:preferred_version_updated_at) ||
        user_updated.first
    end

    def preferred_version_updated_by_user?(pub)
      pub.preferred_version.present? &&
        pub.preferred_version_updated_by.present? &&
        pub.preferred_version_updated_by != Publication::AUTOMATED_PROCESS
    end
end
