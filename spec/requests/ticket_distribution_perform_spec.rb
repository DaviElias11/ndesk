# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

# Pins what the API does with the distribution action saved in a `perform`. No behavior of its own.
RSpec.describe 'Ticket distribution action in the perform', :aggregate_failures, type: :request do
  let(:admin) { create(:admin) }

  before { authenticated_as(admin) }

  describe 'POST /api/v1/jobs' do
    it 'refuses the action in a job and shows the message about where it can be used' do
      params = {
        name:                 'distribution in a job',
        timeplan:             { days: { Mon: true }, hours: { 0 => true }, minutes: { 0 => true } },
        condition:            { 'ticket.state_id' => { operator: 'is', value: Ticket::State.by_category(:open).pluck(:id) } },
        perform:              { 'ticket.priority_id'               => { value: Ticket::Priority.first.id.to_s },
                                'distribution.ticket_distribution' => {} },
        object:               'Ticket',
        active:               true,
        disable_notification: true,
      }

      expect { post '/api/v1/jobs', params:, as: :json }.not_to change(Job, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(json_response['error_human']).to eq('The ticket distribution action can only be used in macros and triggers.')
    end
  end

  describe 'PUT /api/v1/triggers/:id' do
    let(:trigger) { create(:trigger, perform: { 'ticket.title' => { 'value' => 'x' } }) }

    before { trigger.update_columns(perform: { 'distribution.ticket_distribution' => nil, 'ticket.title' => { 'value' => 'x' } }) }

    # Intentional (DD3): the validator refuses to save data out of the format, even to only switch the trigger off.
    # The way out is to remove or fix the action.
    it 'refuses to save a trigger with the action out of the format until the action is removed or fixed' do
      put "/api/v1/triggers/#{trigger.id}", params: { active: false }, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(json_response['error_human']).to eq("The required 'perform' value for distribution.ticket_distribution, value is missing!")
      expect(trigger.reload.active).to be(true)

      put "/api/v1/triggers/#{trigger.id}", params: { perform: { 'ticket.title' => { value: 'x' } } }, as: :json

      expect(response).to have_http_status(:ok)
      expect(trigger.reload.perform).not_to have_key('distribution.ticket_distribution')
    end
  end
end
