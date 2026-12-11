# Every place as a [label, id] option.
class Place::MenuSearch
  def options
    Place.order(:name).pluck(:name, :id)
  end
end
