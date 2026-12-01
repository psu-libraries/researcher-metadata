# frozen_string_literal: true

ENABLE_CAPYBARA_SCREENSHOT = false

require 'capybara/rspec'
require 'capybara/dsl'

if ENABLE_CAPYBARA_SCREENSHOT
  require 'capybara-screenshot/rspec'
end

# Put temp files with the rest of the rails files
Capybara.save_path = Pathname.new(File.expand_path("#{File.dirname(__FILE__)}/../../tmp"))

RSpec.configure do |config|
  config.include(Capybara::DSL)
  config.include(ActionView::RecordIdentifier)
end
