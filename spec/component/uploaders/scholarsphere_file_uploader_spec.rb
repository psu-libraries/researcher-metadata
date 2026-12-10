# frozen_string_literal: true

require 'component/component_spec_helper'

describe ScholarsphereFileUploader do
  describe '.storage' do
    it 'uses the local filesystem' do
      expect(described_class.storage).to eq CarrierWave::Storage::File
    end
  end

  describe '#cache_dir' do
    it 'uses a stable cache directory' do
      expect(described_class.new.cache_dir).to eq Rails.root.join('tmp/uploads/cache/scholarsphere_file_uploads')
    end
  end
end
