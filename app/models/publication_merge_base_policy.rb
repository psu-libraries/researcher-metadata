# frozen_string_literal: true

class PublicationMergeBasePolicy
  def initialize(publications)
    @publications = publications
  end

  def attributes
    {
      preferred_file_version_none_email_sent: preferred_file_version_none_email_sent_to_keep,
      wrong_oa_version_notification_sent_at: wrong_oa_version_notification_sent_at_to_keep
    }
  end

  def preferred_file_version_none_email_sent_to_keep
    return true if publications.any?(&:preferred_file_version_none_email_sent)
    return false if publications.any? { |p| p.preferred_file_version_none_email_sent == false }

    nil
  end

  def wrong_oa_version_notification_sent_at_to_keep
    publications.filter_map(&:wrong_oa_version_notification_sent_at).max
  end

  private

    attr_reader :publications
end
