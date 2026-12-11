# Every person as a [label, id] option. Names repeat across generations, so
# the label carries birth and death years when the events have them.
# ponytail: loads every person and their events; query server-side when the
# tree outgrows one menu.
class Individual::MenuSearch
  def options
    Individual.includes(:events).order(:surname, :given_name, :id)
      .map { |individual| [ label(individual), individual.id ] }
  end

  private

  def label(individual)
    years = [ year(individual, "BIRTH"), year(individual, "DEATH") ]
    return individual.display_name if years.none?

    "#{individual.display_name} (#{years.join("–")})"
  end

  # Dates are free text ("ABT 1890", "10 DEC 1815"), and the tree's editor
  # stores no parsed date, so read the year off the string.
  def year(individual, event_type)
    individual.events.find { it.event_type == event_type }&.date_string.to_s[/\d{4}/]
  end
end
