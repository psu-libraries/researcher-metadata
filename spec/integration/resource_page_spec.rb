# frozen_string_literal: true

require 'integration/integration_spec_helper'

describe 'Resource page', type: :feature do
  let(:page_content) { 'Build profiles with RMD metadata' }

  context 'when the user is logged in' do
    before do
      authenticate_user
      visit resources_path
    end

    it 'shows the page content' do
      expect(page).to have_content page_content
    end

    it 'provides a link to the profile example' do
      expect(page).to have_link 'Visit the University Libraries directory'
    end

    it 'provides a link to the organization demo page' do
      expect(page).to have_link 'Visit the example page'
    end

    it 'provides a contact link' do
      expect(page).to have_link "Contact us to see another unit's page"
    end
  end

  context 'when the user is not logged in' do
    before { visit resources_path }

    it 'shows the page content' do
      expect(page).to have_content page_content
    end

    it 'provides a link to the profile example' do
      expect(page).to have_link 'Visit the University Libraries directory'
    end

    it 'provides a link to the organization demo page' do
      expect(page).to have_link 'Visit the example page'
    end

    it 'provides a contact link' do
      expect(page).to have_link "Contact us to see another unit's page"
    end
  end
end
