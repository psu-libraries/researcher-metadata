# frozen_string_literal: true

require 'unit/unit_spec_helper'
require 'active_support'
require 'active_support/core_ext'
require_relative '../../../app/models/publication_merge_base_policy'

describe PublicationMergeBasePolicy do
  let(:policy) { described_class.new(publications) }

  before do
    stub_const('Publication::AUTOMATED_PROCESS', 'automated process')
  end

  describe '#attributes' do
    let(:default_attributes) do
      {
        doi_error: nil,
        flagged_for_review: nil,
        permissions_last_checked_at: nil,
        preferred_file_version_none_email_sent: nil,
        preferred_version: nil,
        preferred_version_updated_at: nil,
        preferred_version_updated_by: nil,
        wrong_oa_version_notification_sent_at: nil
      }
    end
    let(:pub1) { double 'publication 1', **default_attributes }
    let(:pub2) { double 'publication 2', **default_attributes }
    let(:pub3) { double 'publication 3', **default_attributes }
    let(:publications) { [pub1, pub2, pub3] }

    context 'when publications have merged attributes' do
      let(:checked_at) { Time.new(2024, 5, 15, 12, 0, 0).utc }
      let(:updated_at) { Time.new(2024, 5, 20, 12, 0, 0).utc }
      let(:sent_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

      before do
        allow(pub2).to receive_messages(
          doi_error: true,
          flagged_for_review: true,
          permissions_last_checked_at: checked_at,
          preferred_file_version_none_email_sent: true,
          preferred_version: 'acceptedVersion',
          preferred_version_updated_at: updated_at,
          preferred_version_updated_by: 'abc123',
          wrong_oa_version_notification_sent_at: sent_at
        )
      end

      it 'returns a hash of all merged publication attributes' do
        expect(policy.attributes).to eq(
          doi_error: true,
          flagged_for_review: true,
          permissions_last_checked_at: checked_at,
          preferred_file_version_none_email_sent: true,
          preferred_version: 'acceptedVersion',
          preferred_version_updated_at: updated_at,
          preferred_version_updated_by: 'abc123',
          wrong_oa_version_notification_sent_at: sent_at
        )
      end
    end

    describe 'doi_error' do
      context 'when none of the publications have a value' do
        it 'sets doi_error to nil' do
          expect(policy.attributes[:doi_error]).to be_nil
        end
      end

      context 'when a publication has false and none have true' do
        before { allow(pub2).to receive(:doi_error).and_return(false) }

        it 'sets doi_error to nil' do
          expect(policy.attributes[:doi_error]).to be_nil
        end
      end

      context 'when one publication has true and others have false or nil' do
        before do
          allow(pub1).to receive(:doi_error).and_return(false)
          allow(pub2).to receive(:doi_error).and_return(true)
        end

        it 'sets doi_error to true' do
          expect(policy.attributes[:doi_error]).to be true
        end
      end

      context 'when multiple publications have true' do
        before do
          allow(pub1).to receive(:doi_error).and_return(true)
          allow(pub2).to receive(:doi_error).and_return(true)
        end

        it 'sets doi_error to true' do
          expect(policy.attributes[:doi_error]).to be true
        end
      end
    end

    describe 'flagged_for_review' do
      context 'when none of the publications have a value' do
        it 'sets flagged_for_review to nil' do
          expect(policy.attributes[:flagged_for_review]).to be_nil
        end
      end

      context 'when a publication has false and none have true' do
        before { allow(pub2).to receive(:flagged_for_review).and_return(false) }

        it 'sets flagged_for_review to nil' do
          expect(policy.attributes[:flagged_for_review]).to be_nil
        end
      end

      context 'when one publication has true and others have false or nil' do
        before do
          allow(pub1).to receive(:flagged_for_review).and_return(false)
          allow(pub2).to receive(:flagged_for_review).and_return(true)
        end

        it 'sets flagged_for_review to true' do
          expect(policy.attributes[:flagged_for_review]).to be true
        end
      end

      context 'when multiple publications have true' do
        before do
          allow(pub1).to receive(:flagged_for_review).and_return(true)
          allow(pub2).to receive(:flagged_for_review).and_return(true)
        end

        it 'sets flagged_for_review to true' do
          expect(policy.attributes[:flagged_for_review]).to be true
        end
      end
    end

    describe 'preferred_file_version_none_email_sent' do
      context 'when none of the publications have a value' do
        it 'sets preferred_file_version_none_email_sent to nil' do
          expect(policy.attributes[:preferred_file_version_none_email_sent]).to be_nil
        end
      end

      context 'when a publication has false and none have true' do
        before { allow(pub2).to receive(:preferred_file_version_none_email_sent).and_return(false) }

        it 'sets preferred_file_version_none_email_sent to false' do
          expect(policy.attributes[:preferred_file_version_none_email_sent]).to be false
        end
      end

      context 'when one publication has true and others have false or nil' do
        before do
          allow(pub1).to receive(:preferred_file_version_none_email_sent).and_return(false)
          allow(pub2).to receive(:preferred_file_version_none_email_sent).and_return(true)
        end

        it 'sets preferred_file_version_none_email_sent to true' do
          expect(policy.attributes[:preferred_file_version_none_email_sent]).to be true
        end
      end

      context 'when multiple publications have true' do
        before do
          allow(pub1).to receive(:preferred_file_version_none_email_sent).and_return(true)
          allow(pub2).to receive(:preferred_file_version_none_email_sent).and_return(true)
        end

        it 'sets preferred_file_version_none_email_sent to true' do
          expect(policy.attributes[:preferred_file_version_none_email_sent]).to be true
        end
      end
    end

    describe 'preferred_version reconciliation' do
      context 'when none of the publications have a preferred_version or tracking metadata' do
        it 'omits permissions_last_checked_at, preferred_version, updated_at, and updated_by' do
          expect(policy.attributes).not_to have_key(:permissions_last_checked_at)
          expect(policy.attributes).not_to have_key(:preferred_version)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_at)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_by)
        end
      end

      context 'when a publication only has an automated preferred_version' do
        let(:checked_at) { Time.new(2024, 5, 15, 12, 0, 0).utc }
        let(:updated_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before do
          allow(pub2).to receive_messages(
            permissions_last_checked_at: checked_at,
            preferred_version: 'acceptedVersion',
            preferred_version_updated_at: updated_at,
            preferred_version_updated_by: 'automated process'
          )
        end

        it 'omits all preferred_version and permissions check fields' do
          expect(policy.attributes).not_to have_key(:permissions_last_checked_at)
          expect(policy.attributes).not_to have_key(:preferred_version)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_at)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_by)
        end
      end

      context 'when a publication has a preferred_version with nil or blank preferred_version_updated_by' do
        let(:checked_at) { Time.new(2024, 5, 15, 12, 0, 0).utc }

        before do
          allow(pub1).to receive_messages(
            permissions_last_checked_at: checked_at,
            preferred_version: 'acceptedVersion',
            preferred_version_updated_by: nil
          )
          allow(pub2).to receive_messages(
            permissions_last_checked_at: checked_at,
            preferred_version: 'publishedVersion',
            preferred_version_updated_by: ' '
          )
        end

        it 'omits all preferred_version and permissions check fields' do
          expect(policy.attributes).not_to have_key(:permissions_last_checked_at)
          expect(policy.attributes).not_to have_key(:preferred_version)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_at)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_by)
        end
      end

      context 'when a user cleared preferred_version to nil or blank' do
        let(:checked_at) { Time.new(2024, 5, 15, 12, 0, 0).utc }
        let(:updated_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before do
          allow(pub1).to receive_messages(
            permissions_last_checked_at: checked_at,
            preferred_version: nil,
            preferred_version_updated_at: updated_at,
            preferred_version_updated_by: 'curator1'
          )
          allow(pub2).to receive_messages(
            permissions_last_checked_at: checked_at,
            preferred_version: '',
            preferred_version_updated_at: updated_at,
            preferred_version_updated_by: 'curator2'
          )
        end

        it 'omits all preferred_version and permissions check fields' do
          expect(policy.attributes).not_to have_key(:permissions_last_checked_at)
          expect(policy.attributes).not_to have_key(:preferred_version)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_at)
          expect(policy.attributes).not_to have_key(:preferred_version_updated_by)
        end
      end

      context 'when one publication was updated by a user and another was updated more recently by an automated process' do
        let(:user_checked_at) { Time.new(2024, 4, 15, 12, 0, 0).utc }
        let(:user_updated_at) { Time.new(2024, 5, 1, 12, 0, 0).utc }
        let(:auto_checked_at) { Time.new(2024, 5, 25, 12, 0, 0).utc }
        let(:auto_updated_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before do
          allow(pub1).to receive_messages(
            permissions_last_checked_at: user_checked_at,
            preferred_version: 'publishedVersion',
            preferred_version_updated_at: user_updated_at,
            preferred_version_updated_by: 'curator1'
          )
          allow(pub2).to receive_messages(
            permissions_last_checked_at: auto_checked_at,
            preferred_version: 'acceptedVersion',
            preferred_version_updated_at: auto_updated_at,
            preferred_version_updated_by: 'automated process'
          )
        end

        it 'keeps the user-updated publication timestamps, version, and user' do
          expect(policy.attributes).to include(
            permissions_last_checked_at: user_checked_at,
            preferred_version: 'publishedVersion',
            preferred_version_updated_at: user_updated_at,
            preferred_version_updated_by: 'curator1'
          )
        end
      end

      context 'when multiple publications were updated by users' do
        let(:older_checked_at) { Time.new(2024, 4, 15, 12, 0, 0).utc }
        let(:older_updated_at) { Time.new(2024, 5, 1, 12, 0, 0).utc }
        let(:newer_checked_at) { Time.new(2024, 5, 15, 12, 0, 0).utc }
        let(:newer_updated_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before do
          allow(pub1).to receive_messages(
            permissions_last_checked_at: older_checked_at,
            preferred_version: 'acceptedVersion',
            preferred_version_updated_at: older_updated_at,
            preferred_version_updated_by: 'curator1'
          )
          allow(pub2).to receive_messages(
            permissions_last_checked_at: newer_checked_at,
            preferred_version: 'noPolicyFound',
            preferred_version_updated_at: newer_updated_at,
            preferred_version_updated_by: 'curator2'
          )
        end

        it 'keeps the most recent user update' do
          expect(policy.attributes).to include(
            permissions_last_checked_at: newer_checked_at,
            preferred_version: 'noPolicyFound',
            preferred_version_updated_at: newer_updated_at,
            preferred_version_updated_by: 'curator2'
          )
        end
      end

      context 'when a user-updated publication has no timestamp and another user-updated publication has one' do
        let(:checked_at) { Time.new(2024, 5, 15, 12, 0, 0).utc }
        let(:updated_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before do
          allow(pub1).to receive_messages(
            permissions_last_checked_at: nil,
            preferred_version: 'acceptedVersion',
            preferred_version_updated_at: nil,
            preferred_version_updated_by: 'curator1'
          )
          allow(pub2).to receive_messages(
            permissions_last_checked_at: checked_at,
            preferred_version: 'publishedVersion',
            preferred_version_updated_at: updated_at,
            preferred_version_updated_by: 'curator2'
          )
        end

        it 'prefers the user update with a timestamp' do
          expect(policy.attributes).to include(
            permissions_last_checked_at: checked_at,
            preferred_version: 'publishedVersion',
            preferred_version_updated_at: updated_at,
            preferred_version_updated_by: 'curator2'
          )
        end
      end
    end

    describe 'wrong_oa_version_notification_sent_at' do
      context 'when none of the publications have a timestamp' do
        it 'sets wrong_oa_version_notification_sent_at to nil' do
          expect(policy.attributes[:wrong_oa_version_notification_sent_at]).to be_nil
        end
      end

      context 'when one publication has a timestamp' do
        let(:sent_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before { allow(pub2).to receive(:wrong_oa_version_notification_sent_at).and_return(sent_at) }

        it 'sets wrong_oa_version_notification_sent_at to that timestamp' do
          expect(policy.attributes[:wrong_oa_version_notification_sent_at]).to eq sent_at
        end
      end

      context 'when multiple publications have timestamps' do
        let(:older_sent_at) { Time.new(2024, 5, 1, 12, 0, 0).utc }
        let(:newer_sent_at) { Time.new(2024, 6, 1, 12, 0, 0).utc }

        before do
          allow(pub1).to receive(:wrong_oa_version_notification_sent_at).and_return(older_sent_at)
          allow(pub2).to receive(:wrong_oa_version_notification_sent_at).and_return(newer_sent_at)
        end

        it 'sets wrong_oa_version_notification_sent_at to the most recent timestamp' do
          expect(policy.attributes[:wrong_oa_version_notification_sent_at]).to eq newer_sent_at
        end
      end
    end
  end
end
