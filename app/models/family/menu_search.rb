# Every family as a [label, id] option, labelled by its parents' names.
class Family::MenuSearch
  def options
    Family.includes(members: :individual)
      .map { |family| [ family.display_name, family.id ] }
      .sort_by(&:first)
  end
end
