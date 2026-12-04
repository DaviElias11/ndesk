# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

# A perform saved before the current validator can hold an entry that is not a Hash. Collecting assets must not
# break on it, so the admin can still list and open the record to fix it.
RSpec.describe 'Legacy perform in the asset collection', :aggregate_failures, type: :request do
  let(:admin)  { create(:admin) }
  let(:owner)  { create(:agent) }
  let(:action) { 'distribution.ticket_distribution' }

  before { authenticated_as(admin) }

  [nil, ['handover'], 'handover'].each do |stored|
    context "with the action stored as #{stored.inspect}" do
      let(:trigger) { create(:trigger) }
      let(:job)     { create(:job) }

      before do
        trigger.update_columns(perform: { action => stored, 'ticket.owner_id' => { 'value' => owner.id.to_s } })
        job.update_columns(perform: { action => stored, 'ticket.owner_id' => { 'value' => owner.id.to_s } })
      end

      it 'shows the trigger on the show and index with full assets' do
        get "/api/v1/triggers/#{trigger.id}", params: { full: true }, as: :json

        expect(response).to have_http_status(:ok)
        expect(json_response['id']).to eq(trigger.id)
        expect(json_response['assets']['User']).to have_key(owner.id.to_s)

        get '/api/v1/triggers', params: { full: true }, as: :json

        expect(response).to have_http_status(:ok)
        expect(json_response['record_ids']).to include(trigger.id)
        expect(json_response['assets']['User']).to have_key(owner.id.to_s)
      end

      it 'shows the job with full assets' do
        get "/api/v1/jobs/#{job.id}", params: { full: true }, as: :json

        expect(response).to have_http_status(:ok)
        expect(json_response['id']).to eq(job.id)
        expect(json_response['assets']['User']).to have_key(owner.id.to_s)
      end
    end
  end
end
