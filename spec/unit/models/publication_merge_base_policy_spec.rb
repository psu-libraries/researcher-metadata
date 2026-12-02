# frozen_string_literal: true

require 'unit/unit_spec_helper'
require_relative '../../../app/models/publication_merge_base_policy'

describe PublicationMergeBasePolicy do
  let(:policy) { described_class.new(publications) }

  describe '#attributes' do
    let(:sent_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }
    let(:pub1) do
      double 'publication 1',
             preferred_file_version_none_email_sent: nil,
             wrong_oa_version_notification_sent_at: nil
    end
    let(:pub2) do
      double 'publication 2',
             preferred_file_version_none_email_sent: true,
             wrong_oa_version_notification_sent_at: sent_at
    end
    let(:publications) { [pub1, pub2] }

    it 'returns a hash of merged publication attributes' do
      expect(policy.attributes).to eq(
        preferred_file_version_none_email_sent: true,
        wrong_oa_version_notification_sent_at: sent_at
      )
    end
  end

  describe '#preferred_file_version_none_email_sent_to_keep' do
    let(:publications) { [pub1, pub2, pub3] }
    let(:pub1) { double 'publication 1', preferred_file_version_none_email_sent: nil }
    let(:pub2) { double 'publication 2', preferred_file_version_none_email_sent: nil }
    let(:pub3) { double 'publication 3', preferred_file_version_none_email_sent: nil }

    context 'when none of the publications have a value' do
      it 'returns nil' do
        expect(policy.preferred_file_version_none_email_sent_to_keep).to be_nil
      end
    end

    context 'when a publication has false and none have true' do
      before { allow(pub2).to receive(:preferred_file_version_none_email_sent).and_return(false) }

      it 'returns false' do
        expect(policy.preferred_file_version_none_email_sent_to_keep).to be false
      end
    end

    context 'when one publication has true and others have false or nil' do
      before do
        allow(pub1).to receive(:preferred_file_version_none_email_sent).and_return(false)
        allow(pub2).to receive(:preferred_file_version_none_email_sent).and_return(true)
      end

      it 'returns true' do
        expect(policy.preferred_file_version_none_email_sent_to_keep).to be true
      end
    end

    context 'when multiple publications have true' do
      before do
        allow(pub1).to receive(:preferred_file_version_none_email_sent).and_return(true)
        allow(pub2).to receive(:preferred_file_version_none_email_sent).and_return(true)
      end

      it 'returns true' do
        expect(policy.preferred_file_version_none_email_sent_to_keep).to be true
      end
    end
  end

  describe '#wrong_oa_version_notification_sent_at_to_keep' do
    let(:publications) { [pub1, pub2, pub3] }
    let(:pub1) { double 'publication 1', wrong_oa_version_notification_sent_at: nil }
    let(:pub2) { double 'publication 2', wrong_oa_version_notification_sent_at: nil }
    let(:pub3) { double 'publication 3', wrong_oa_version_notification_sent_at: nil }

    context 'when none of the publications have a timestamp' do
      it 'returns nil' do
        expect(policy.wrong_oa_version_notification_sent_at_to_keep).to be_nil
      end
    end

    context 'when one publication has a timestamp' do
      let(:sent_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

      before { allow(pub2).to receive(:wrong_oa_version_notification_sent_at).and_return(sent_at) }

      it 'returns that timestamp' do
        expect(policy.wrong_oa_version_notification_sent_at_to_keep).to eq sent_at
      end
    end

    context 'when multiple publications have timestamps' do
      let(:older_sent_at) { Time.new(2024, 5, 1, 12, 0, 0).utc }
      let(:newer_sent_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

      before do
        allow(pub1).to receive(:wrong_oa_version_notification_sent_at).and_return(older_sent_at)
        allow(pub2).to receive(:wrong_oa_version_notification_sent_at).and_return(newer_sent_at)
      end

      it 'returns the most recent timestamp' do
        expect(policy.wrong_oa_version_notification_sent_at_to_keep).to eq newer_sent_at
      end
    end
  end
end
