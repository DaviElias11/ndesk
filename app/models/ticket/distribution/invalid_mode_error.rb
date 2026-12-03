# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

# Raised when a macro saved before the validator holds the distribution action in a shape that does not name a mode. Goes
# to the client as `unprocessable_entity: ENTITY`, so the frontend can tell this error apart from the other save errors.
class Ticket::Distribution::InvalidModeError < Exceptions::UnprocessableEntity
  ENTITY = 'ticket_distribution.invalid_mode'.freeze

  def initialize
    super(__('The ticket distribution action of this macro is invalid. Ask an administrator to fix the macro.'), ENTITY)
  end
end
