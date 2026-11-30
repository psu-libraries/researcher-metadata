# frozen_string_literal: true

class PublicationMergeBasePolicy
  def initialize(publications)
    @publications = publications
  end

  def attributes
    {
      wrong_oa_version_notification_sent_at: wrong_oa_version_notification_sent_at_to_keep
    }
  end

  def wrong_oa_version_notification_sent_at_to_keep
    publications.filter_map(&:wrong_oa_version_notification_sent_at).max
  end

  private

    attr_reader :publications
end
