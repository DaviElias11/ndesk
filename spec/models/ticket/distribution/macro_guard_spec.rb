# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

RSpec.describe Ticket::Distribution::MacroGuard, :aggregate_failures, db_strategy: :reset do
  include_context 'with ticket distribution complexity'

  def macro_with(action)
    create(:macro, perform: { 'ticket.title' => { 'value' => 'x' } }).tap do |macro|
      macro.update_columns(perform: { described_class::ACTION => action })
    end
  end

  describe '.invalid_mode?' do
    [nil, ['handover'], { 'value' => 'foo' }, {}, 'handover'].each do |action|
      it "is true when the action is saved as #{action.inspect}" do
        expect(described_class).to be_invalid_mode(macro_with(action))
      end
    end

    %w[entry handover reopening].each do |mode|
      it "is false for the mode #{mode}" do
        expect(described_class).not_to be_invalid_mode(macro_with({ 'value' => mode }))
      end
    end

    it 'is false for a macro without the action, or without a macro' do
      expect(described_class).not_to be_invalid_mode(create(:macro, perform: { 'ticket.title' => { 'value' => 'x' } }))
      expect(described_class).not_to be_invalid_mode(nil)
    end
  end

  describe '.tickets_missing_complexity' do
    let(:ticket) { create(:ticket) }

    it 'does not raise when the action is saved as a list' do
      expect(described_class.tickets_missing_complexity(macro_with(['handover']), [ticket])).to eq([])
    end

    it 'lists the tickets without complexity for a handover' do
      expect(described_class.tickets_missing_complexity(macro_with({ 'value' => 'handover' }), [ticket])).to eq([ticket])
    end
  end
end
