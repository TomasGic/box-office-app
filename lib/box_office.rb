# frozen_string_literal: true

require_relative 'box_office/errors'
require_relative 'box_office/money'
require_relative 'box_office/event_seat'
require_relative 'box_office/clock'
require_relative 'box_office/hold_policy'
require_relative 'box_office/database'
require_relative 'box_office/repositories/event_repository'
require_relative 'box_office/event'
require_relative 'box_office/repositories/seat_finder'
require_relative 'box_office/repositories/seat_repository'

# The main module for the Box Office app
module BoxOffice
end
