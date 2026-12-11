require "test_helper"

class TopicMenuSearchesTest < ActiveSupport::TestCase
  test "people carry the years their events give" do
    ninian = Individual.create!(given_name: "Ninian", surname: "Gale")
    ninian.events.create!(event_type: "BIRTH", date_string: "ABT 1520")
    ninian.events.create!(event_type: "DEATH", date_string: "10 DEC 1610")
    anna = Individual.create!(given_name: "Anna", surname: "Gale")

    assert_equal [ [ "Anna Gale", anna.id ], [ "Ninian Gale (1520–1610)", ninian.id ] ],
      Individual::MenuSearch.new.options
  end

  test "families are labelled by their parents and places by name" do
    family = Family.create!
    family.members.create!(individual: Individual.create!(given_name: "John"), role: "FATHER")
    family.members.create!(individual: Individual.create!(given_name: "Mary"), role: "MOTHER")
    place = Place.create!(name: "Ellis Island")

    assert_equal [ [ "John & Mary", family.id ] ], Family::MenuSearch.new.options
    assert_equal [ [ "Ellis Island", place.id ] ], Place::MenuSearch.new.options
  end
end
