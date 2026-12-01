# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

class SampleModel
  include ActiveModel::Validations

  attr_accessor :sample

  validates :sample, 'validations/verify_perform_rules': true
end

RSpec.describe Validations::VerifyPerformRulesValidator do
  let(:instance) { SampleModel.new }

  context 'when validating presence' do
    it 'is valid when attribute is empty' do
      instance.sample = {}
      expect(instance).to be_valid
    end

    it 'is valid when attribute is nil' do
      instance.sample = nil
      expect(instance).to be_valid
    end

    it 'is valid when attribute does not have checkable keys' do
      instance.sample = { test: :value }
      expect(instance).to be_valid
    end

    it 'is valid when required value is present' do
      instance.sample = { 'article.note' => { 'body' => 'a', 'subject' => 'b', 'internal' => 'c' } }
      expect(instance).to be_valid
    end

    it 'is invalid when required value is missing' do
      instance.sample = { 'article.note' => {} }
      instance.valid?

      expect(instance.errors).to have_attributes(
        errors: include(have_attributes(message: match(%r{The required 'sample' value for article.note, internal is missing!})))
      )
    end

    it 'is invalid when required value is partially missing' do
      instance.sample = { 'article.note' => { 'body' => 'a', 'subject' => 'b' } }
      instance.valid?

      expect(instance.errors).to have_attributes(
        errors: include(have_attributes(message: match(%r{The required 'sample' value for article.note, internal is missing!})))
      )
    end
  end

  context 'when validating the ticket distribution action', :aggregate_failures do
    it 'makes a macro without mode invalid' do
      macro = build(:macro, perform: { 'distribution.ticket_distribution' => {} })

      expect(macro).not_to be_valid
      expect(macro.errors.full_messages.join).to include('distribution.ticket_distribution, value')
    end

    it 'makes a macro with an unknown mode invalid' do
      macro = build(:macro, perform: { 'distribution.ticket_distribution' => { 'value' => 'foo' } })

      expect(macro).not_to be_valid
      expect(macro.errors.full_messages.join).to include('distribution.ticket_distribution, value')
    end

    %w[entry handover reopening].each do |mode|
      it "accepts the mode #{mode}" do
        expect(build(:macro, perform: { 'distribution.ticket_distribution' => { 'value' => mode } })).to be_valid
      end
    end

    it 'accepts the action in a trigger' do
      expect(build(:trigger, perform: { 'distribution.ticket_distribution' => { 'value' => 'entry' } })).to be_valid
    end

    it 'refuses the action in a scheduler job' do
      job = build(:job, perform: { 'distribution.ticket_distribution' => { 'value' => 'handover' } })

      expect(job).not_to be_valid
      expect(job.errors.full_messages).to include('The ticket distribution action can only be used in macros and triggers.')
    end

    # The API shows the last base error: a job gets the one that explains the refusal, whatever the value.
    [nil, { 'value' => 'foo' }].each do |action_value|
      it "refuses the action as #{action_value.inspect} in a scheduler job with the performer error only" do
        job = build(:job, perform: { 'distribution.ticket_distribution' => action_value })

        expect(job).not_to be_valid
        expect(job.errors.full_messages).to eq(['The ticket distribution action can only be used in macros and triggers.'])
      end
    end

    [nil, 'entry', ['entry'], 1].each do |action_value|
      it "makes a trigger with the action as #{action_value.inspect} invalid" do
        trigger = build(:trigger, perform: { 'distribution.ticket_distribution' => action_value })

        expect(trigger).not_to be_valid
        expect(trigger.errors.full_messages.join).to include('distribution.ticket_distribution, value')
      end

      it "makes a macro with the action as #{action_value.inspect} invalid" do
        macro = build(:macro, perform: { 'distribution.ticket_distribution' => action_value })

        expect(macro).not_to be_valid
        expect(macro.errors.full_messages.join).to include('distribution.ticket_distribution, value')
      end
    end
  end

  context 'when validating presence with precondition' do
    it 'is valid when required value for specific precondition is present' do
      instance.sample = { 'ticket.customer_id' => { 'pre_condition' => 'specific', 'value' => '123' } }
      expect(instance).to be_valid
    end

    it 'is valid when required value without specific precondition is not present' do
      instance.sample = { 'ticket.customer_id' => { 'pre_condition' => 'current' } }
      expect(instance).to be_valid
    end

    it 'is invalid when required value for specific precondition is not present' do
      instance.sample = { 'ticket.customer_id' => { 'pre_condition' => 'specific', 'value' => '' } }
      instance.valid?

      expect(instance.errors).to have_attributes(
        errors: include(have_attributes(message: match(%r{The required 'sample' value for ticket.customer_id, value is missing!})))
      )
    end
  end
end
