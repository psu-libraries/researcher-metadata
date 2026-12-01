# frozen_string_literal: true

ENABLE_CAPYBARA_SCREENSHOT = false

require 'capybara/rspec'
require 'capybara/dsl'
require 'capybara-screenshot/rspec' if ENABLE_CAPYBARA_SCREENSHOT

# Put temp files with the rest of the rails files
Capybara.save_path = Pathname.new(File.expand_path("#{File.dirname(__FILE__)}/../../tmp"))

RSpec.configure do |config|
  config.include(Capybara::DSL)
  config.include(ActionView::RecordIdentifier)
end
