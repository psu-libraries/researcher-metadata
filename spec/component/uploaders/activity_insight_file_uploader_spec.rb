# frozen_string_literal: true

require 'component/component_spec_helper'

describe ActivityInsightFileUploader do
  describe '.storage' do
    it 'uses the local filesystem' do
      expect(described_class.storage).to eq CarrierWave::Storage::File
    end
  end

  describe '#cache_dir' do
    it 'returns a consistent path across unsaved model instances' do
      uploader1 = described_class.new(ActivityInsightOAFile.new)
      uploader2 = described_class.new(ActivityInsightOAFile.new)

      expect(uploader1.cache_dir).to eq Rails.root.join('tmp/uploads/cache/activity_insight_file_uploads')
      expect(uploader1.cache_dir).to eq uploader2.cache_dir
    end

    it 'promotes a cached file to store on a subsequent valid submission' do
      invalid_file = ActivityInsightOAFile.new(file_download_location: fixture_file_open('test_file.pdf'))
      expect(invalid_file.save).to be false

      cache_name = invalid_file.file_download_location_cache
      expect(cache_name).to be_present

      valid_file = build(:activity_insight_oa_file, file_download_location: nil, file_download_location_cache: cache_name)
      expect(valid_file.save).to be true
      expect(File.exist?(valid_file.stored_file_path)).to be true
    ensure
      valid_file&.destroy
    end
  end
end
