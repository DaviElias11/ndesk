# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

# A Macro or Trigger stored before the current validator can hold the distribution action in a shape the editor
# was never written for. The editor must open and make the admin choose a mode instead of picking one silently.
RSpec.describe 'Manage > Distribution action editor', :aggregate_failures, authenticated_as: :admin, type: :system do
  let(:admin)  { create(:admin) }
  let(:action) { 'distribution.ticket_distribution' }
  let(:row)    { ".js-filterElement:has(.js-attributeSelector select option[value='#{action}']:checked)" }

  def open_editor(path, record)
    visit "/#manage/#{path}"
    click ".js-tableBody tr.item[data-id='#{record.id}']"
  end

  def distribution_select
    find("#{row} .js-value select")
  end

  context 'with a macro' do
    let!(:macro) { create(:macro, perform: { 'ticket.priority_id' => { 'value' => '1' } }) }

    before { macro.update_columns(perform: { action => stored }) }

    context 'when the action is stored as nil' do
      let(:stored) { nil }

      it 'opens without a mode selected, refuses saving without a choice and saves the chosen one' do
        open_editor('macros', macro)

        in_modal do
          expect(distribution_select.value).to eq('')

          click_on 'Submit'

          expect(page).to have_text('value is missing')
          expect(macro.reload.perform[action]).to be_nil
        end
      end

      it 'saves the mode the admin chooses' do
        open_editor('macros', macro)

        in_modal do
          distribution_select.select('Hand over to N2')
          click_on 'Submit'
        end

        wait.until { macro.reload.perform[action] == { 'value' => 'handover' } }
      end
    end

    context 'when the action is stored as a list' do
      let(:stored) { ['handover'] }

      it 'opens without a mode selected instead of Entry (N1)' do
        open_editor('macros', macro)

        in_modal { expect(distribution_select.value).to eq('') }
      end
    end

    context 'when the action is stored with a valid mode' do
      let(:stored) { { 'value' => 'handover' } }

      it 'opens with that mode selected, without an empty option' do
        open_editor('macros', macro)

        in_modal do
          expect(distribution_select.value).to eq('handover')
          expect(distribution_select).to have_no_css("option[value='']")
        end
      end
    end
  end

  context 'with a trigger' do
    # The trigger list itself cannot render a trigger with a non-Hash action (the server answers 500 while listing),
    # so the shared editor is rendered the way the trigger form does it.
    it 'renders the editor without error when the action is stored as nil' do
      visit '/'

      value = page.evaluate_async_script(<<~JS, action)
        var done = arguments[arguments.length - 1], action = arguments[0]
        try {
          var params = { perform: {} }
          params.perform[action] = null
          var item = App.UiElement.ticket_perform_action.render(
            { name: 'perform', trigger: true, ticket_distribution: true, null: true, value: params.perform }, params)
          done(item.find('.js-value select').val())
        } catch (e) { done('error: ' + e.message) }
      JS

      expect(value).to eq('')
    end
  end
end
