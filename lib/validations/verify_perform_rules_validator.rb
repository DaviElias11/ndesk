# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

class Validations::VerifyPerformRulesValidator < ActiveModel::EachValidator
  CHECK_PRESENT = {
    'article.note'                     => %w[body subject internal],
    'notification.email'               => %w[body recipient subject],
    'notification.sms'                 => %w[body recipient],
    'notification.webhook'             => %w[webhook_id],
    'ai.ai_agent'                      => %w[ai_agent_id],
    'distribution.ticket_distribution' => %w[value],
    'x-zammad-ticket-owner_id'         => %w[value], # PostmasterFilter
    'x-zammad-ticket-customer_id'      => %w[value], # PostmasterFilter
  }.freeze

  CHECK_SPECIFIC_PRESENT = %w[
    ticket.customer_id
    ticket.organization_id
    ticket.owner_id
  ].freeze

  def validate_each(record, attribute, value)
    return if !value.is_a? Hash

    check_present(record, attribute, value)
    check_specific_present(record, attribute, value)
    check_distribution_performer(record, value)
    check_distribution_mode(record, attribute, value)
  end

  private

  def check_present(record, attribute, value)
    check_present_missing(value)
      .each do |key, inner|
        add_error(record, attribute, key, inner)
      end
  end

  def check_present_missing(value)
    CHECK_PRESENT.each_with_object([]) do |(key, attrs), result|
      next if !value[key].is_a? Hash

      attrs.each do |attr|
        result << [key, attr] if value[key][attr].blank?
      end
    end
  end

  def check_specific_present(record, attribute, value)
    check_specific_present_missing(value)
      .each do |key|
        add_error(record, attribute, key, 'value')
      end
  end

  def check_specific_present_missing(value)
    CHECK_SPECIFIC_PRESENT.each_with_object([]) do |key, result|
      next if !value[key].is_a? Hash
      next if value[key]['pre_condition'] != 'specific'

      result << key if value[key]['value'].blank?
    end
  end

  # The scheduler editor does not offer the action: a job runs it on many tickets at once, outside the locks of a macro.
  def check_distribution_performer(record, value)
    return if !value.key?('distribution.ticket_distribution')
    return if distribution_performer?(record)

    record.errors.add :base, __('The ticket distribution action can only be used in macros and triggers.')
  end

  # Only where the action is allowed: elsewhere the API would show this error (the last one) instead of the refusal.
  # A hash with a blank value is reported by check_present. Anything other than a hash would only fail when the action
  # runs.
  def check_distribution_mode(record, attribute, value)
    return if !value.key?('distribution.ticket_distribution') || !distribution_performer?(record)

    action = value['distribution.ticket_distribution']
    return if action.is_a?(Hash) && action['value'].blank?
    return if action.is_a?(Hash) && Ticket::PerformChanges::Action::TicketDistribution::MODES.include?(action['value'])

    add_error(record, attribute, 'distribution.ticket_distribution', 'value')
  end

  def distribution_performer?(record)
    record.is_a?(Macro) || record.is_a?(Trigger)
  end

  def add_error(record, attribute, key, inner)
    record.errors.add :base, __("The required '%{attribute}' value for %{key}, %{inner} is missing!"), attribute: attribute, key: key, inner: inner
  end
end
