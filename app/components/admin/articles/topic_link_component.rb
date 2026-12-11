module Admin
  module Articles
    # The article's topic as a link to that record's admin page.
    class TopicLinkComponent < ApplicationComponent
      def initialize(topic:)
        @topic = topic
      end

      def render?
        topic.present?
      end

      def call
        link_to "#{name} · #{topic.model_name.human}", [ :admin, topic ], class: "underline"
      end

      private

      attr_reader :topic

      def name
        case topic
        when Place then topic.name
        when Artifact then topic.title.presence || topic.slug
        else topic.display_name
        end
      end
    end
  end
end
