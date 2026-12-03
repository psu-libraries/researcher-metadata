# frozen_string_literal: true

require 'integration/integration_spec_helper'
require 'integration/admin/shared_examples_for_admin_page'

describe 'Creating an activity insight oa file', type: :feature do
  let!(:user) { create(:user, first_name: 'Abed', last_name: 'Nadir') }
  let!(:pub) { create(:publication, title: 'Timelines and Convergence') }

  context 'when the current user is an admin' do
    before do
      authenticate_admin_user
      visit rails_admin.new_path(model_name: :activity_insight_oa_file)
    end

    describe 'visiting the form to create a new activity insight file' do
      it_behaves_like 'a page with the admin layout'
      it 'show the correct content' do
        expect(page).to have_content 'New Activity insight OA file'
      end
    end

    describe 'submitting the form to create a new activity insight file', :js do
      before do
        within '#activity_insight_oa_file_publication_id_field' do
          find('.dropdown-toggle').click
        end
        find('a', text: pub.title).click

        within '#activity_insight_oa_file_user_id_field' do
          find('.dropdown-toggle').click
        end
        find('a', text: 'Abed Nadir').click

        within '#activity_insight_oa_file_version_field' do
          find('.dropdown-toggle').click
        end
        find('a', text: 'unknown').click
        attach_file(
          'activity_insight_oa_file_file_download_location',
          Rails.root.join('spec/fixtures/test_file.pdf').to_s
        )
        click_button 'Save'
        sleep 0.1
      end

      it 'creates a new Activity Insight OA file in the database' do
        ai_file = ActivityInsightOAFile.last
        expect(ai_file.file_download_location?).to be(true)
        expect(File).to exist(ai_file.file_download_location.path)
        expect(ai_file.publication.title).to eq('Timelines and Convergence')
      end
    end
  end

  context 'when the current user is not an admin' do
    before { authenticate_user }

    it 'redirects back to the home page with an error message' do
      visit rails_admin.new_path(model_name: :activity_insight_oa_file)
      expect(page).to have_current_path root_path, ignore_query: true
      expect(page).to have_content I18n.t('admin.authorization.not_authorized')
    end
  end
end
