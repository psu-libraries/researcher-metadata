# frozen_string_literal: true

require 'component/component_spec_helper'

describe LegacyLawRepoCleanupService do
  describe '.call' do
    let!(:ideas_only_pub) { create(:publication) }
    let!(:ideas_import) do
      create(:publication_import, publication: ideas_only_pub, source: 'Dickinson Law IDEAS Repo')
    end
    let!(:ideas_oal) do
      create(:open_access_location, :dickinson_ideas, publication: ideas_only_pub)
    end

    let!(:elibrary_only_pub) { create(:publication) }
    let!(:elibrary_import) do
      create(:publication_import, publication: elibrary_only_pub, source: 'Penn State Law eLibrary Repo')
    end
    let!(:elibrary_oal) do
      create(:open_access_location, :psu_law_elibrary, publication: elibrary_only_pub)
    end

    let!(:merged_pub) { create(:publication) }
    let!(:merged_legacy_import) do
      create(:publication_import, publication: merged_pub, source: 'Dickinson Law IDEAS Repo')
    end
    let!(:merged_insight_import) do
      create(:publication_import, publication: merged_pub, source: 'Dickinson Law INSIGHT Repo')
    end
    let!(:merged_legacy_oal) do
      create(:open_access_location, :dickinson_ideas, publication: merged_pub)
    end
    let!(:merged_insight_oal) do
      create(:open_access_location, :dickinson_insight, publication: merged_pub)
    end

    let!(:insight_only_pub) { create(:publication) }
    let!(:insight_only_import) do
      create(:publication_import, publication: insight_only_pub, source: 'Dickinson Law INSIGHT Repo')
    end
    let!(:insight_only_oal) do
      create(:open_access_location, :dickinson_insight, publication: insight_only_pub)
    end

    context 'when dry_run is true' do
      it 'does not delete any records' do
        expect { described_class.call(dry_run: true) }.to output(/\[DRY RUN\]/).to_stdout

        expect(Publication.exists?(ideas_only_pub.id)).to be true
        expect(Publication.exists?(elibrary_only_pub.id)).to be true
        expect(PublicationImport.exists?(ideas_import.id)).to be true
        expect(PublicationImport.exists?(merged_legacy_import.id)).to be true
        expect(OpenAccessLocation.exists?(ideas_oal.id)).to be true
        expect(OpenAccessLocation.exists?(merged_legacy_oal.id)).to be true
      end
    end

    context 'when dry_run is false' do
      it 'deletes legacy-only publications and their associated records' do
        expect { described_class.call(dry_run: false) }.to output(/Deleted publications \(legacy-only\): 2/).to_stdout

        expect(Publication.exists?(ideas_only_pub.id)).to be false
        expect(Publication.exists?(elibrary_only_pub.id)).to be false
        expect(PublicationImport.exists?(ideas_import.id)).to be false
        expect(PublicationImport.exists?(elibrary_import.id)).to be false
        expect(OpenAccessLocation.exists?(ideas_oal.id)).to be false
        expect(OpenAccessLocation.exists?(elibrary_oal.id)).to be false
      end

      it 'keeps merged publications while removing their legacy imports and open access locations' do
        expect { described_class.call(dry_run: false) }.to output.to_stdout

        expect(Publication.exists?(merged_pub.id)).to be true
        expect(PublicationImport.exists?(merged_legacy_import.id)).to be false
        expect(PublicationImport.exists?(merged_insight_import.id)).to be true
        expect(OpenAccessLocation.exists?(merged_legacy_oal.id)).to be false
        expect(OpenAccessLocation.exists?(merged_insight_oal.id)).to be true
      end

      it 'does not affect publications from Dickinson Law INSIGHT Repo' do
        expect { described_class.call(dry_run: false) }.to output.to_stdout

        expect(Publication.exists?(insight_only_pub.id)).to be true
        expect(PublicationImport.exists?(insight_only_import.id)).to be true
        expect(OpenAccessLocation.exists?(insight_only_oal.id)).to be true
      end

      context 'when a legacy-only publication has a waiver' do
        let!(:authorship) { create(:authorship, publication: ideas_only_pub) }
        let!(:waiver) { create(:internal_publication_waiver, authorship: authorship) }

        it 'preserves the publication and waiver while removing legacy imports and locations' do
          expect { described_class.call(dry_run: false) }.to output(/Skipped legacy-only publications/).to_stdout

          expect(Publication.exists?(ideas_only_pub.id)).to be true
          expect(InternalPublicationWaiver.exists?(waiver.id)).to be true
          expect(PublicationImport.exists?(ideas_import.id)).to be false
          expect(OpenAccessLocation.exists?(ideas_oal.id)).to be false
        end
      end

      context 'when a legacy-only publication has a ScholarSphere work deposit' do
        let!(:authorship) { create(:authorship, publication: ideas_only_pub) }
        let!(:deposit) { create(:scholarsphere_work_deposit, authorship: authorship) }

        it 'preserves the publication and deposit while removing legacy imports and locations' do
          expect { described_class.call(dry_run: false) }.to output(/Skipped legacy-only publications/).to_stdout

          expect(Publication.exists?(ideas_only_pub.id)).to be true
          expect(ScholarsphereWorkDeposit.exists?(deposit.id)).to be true
          expect(PublicationImport.exists?(ideas_import.id)).to be false
          expect(OpenAccessLocation.exists?(ideas_oal.id)).to be false
        end
      end

      context 'when a legacy-only publication has a user open access location' do
        let!(:user_oal) { create(:open_access_location, :user, publication: ideas_only_pub) }

        it 'preserves the publication and user open access location' do
          expect { described_class.call(dry_run: false) }.to output(/Skipped legacy-only publications/).to_stdout

          expect(Publication.exists?(ideas_only_pub.id)).to be true
          expect(OpenAccessLocation.exists?(user_oal.id)).to be true
          expect(OpenAccessLocation.exists?(ideas_oal.id)).to be false
          expect(PublicationImport.exists?(ideas_import.id)).to be false
        end
      end

      context 'when a legacy-only publication has an ActivityInsightOAFile' do
        let!(:oa_file) { create(:activity_insight_oa_file, publication: ideas_only_pub) }

        it 'preserves the publication and file' do
          expect { described_class.call(dry_run: false) }.to output(/Skipped legacy-only publications/).to_stdout

          expect(Publication.exists?(ideas_only_pub.id)).to be true
          expect(ActivityInsightOAFile.exists?(oa_file.id)).to be true
          expect(OpenAccessLocation.exists?(ideas_oal.id)).to be false
          expect(PublicationImport.exists?(ideas_import.id)).to be false
        end
      end

      context 'when deleting a publication leaves a DuplicatePublicationGroup with one publication' do
        let!(:dup_group) { create(:duplicate_publication_group, publications: [ideas_only_pub, insight_only_pub]) }

        it 'destroys the duplicate group and clears duplicate_group on the remaining publication' do
          expect { described_class.call(dry_run: false) }.to output.to_stdout

          expect(DuplicatePublicationGroup.exists?(dup_group.id)).to be false
          expect(insight_only_pub.reload.duplicate_group).to be_nil
        end
      end

      context 'when deleting a publication leaves a NonDuplicatePublicationGroup with one membership' do
        let!(:non_dup_group) { create(:non_duplicate_publication_group) }

        before do
          create(:non_duplicate_publication_group_membership,
                 publication: ideas_only_pub,
                 non_duplicate_group: non_dup_group)
          create(:non_duplicate_publication_group_membership,
                 publication: insight_only_pub,
                 non_duplicate_group: non_dup_group)
        end

        it 'destroys the non-duplicate group' do
          expect { described_class.call(dry_run: false) }.to output.to_stdout

          expect(NonDuplicatePublicationGroup.exists?(non_dup_group.id)).to be false
        end
      end
    end
  end
end
