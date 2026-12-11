module Admin
  module Articles
    # The article form's topic picker: one record the article is about, each
    # option's value naming type and id together (Article#topic_key=).
    # ponytail: a plain dropdown of every person, family, place and artifact;
    # move to the embed dialog's filtered listbox when it gets unwieldy.
    class TopicSelectComponent < ApplicationComponent
      GROUPS = { "People" => Individual, "Families" => Family, "Places" => Place, "Artifacts" => Artifact }.freeze

      def initialize(form:)
        @form = form
      end

      def call
        safe_join([
          form.label(:topic_key, "Topic", class: "block text-sm font-medium text-slate-700 dark:text-slate-300 mb-1"),
          form.select(:topic_key, choices, { include_blank: "No topic" },
            class: "w-full rounded border border-slate-300 dark:border-slate-600 dark:bg-slate-900 px-3 py-2 text-sm")
        ])
      end

      private

      attr_reader :form

      def choices
        GROUPS.map do |group, model|
          [ group, model::MenuSearch.new.options.map { |label, id| [ label, "#{model.name}:#{id}" ] } ]
        end
      end
    end
  end
end
