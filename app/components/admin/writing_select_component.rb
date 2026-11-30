module Admin
  # Handwritten or print: how Vision should read the pages a form sends.
  class WritingSelectComponent < ApplicationComponent
    OPTIONS = [ [ "Handwritten", GoogleVision::HANDWRITTEN ], [ "Typed or printed", GoogleVision::PRINT ] ].freeze

    def call
      helpers.select_tag :writing, helpers.options_for_select(OPTIONS, GoogleVision::HANDWRITTEN),
        "aria-label": "How the pages are written",
        class: "rounded border border-slate-300 px-3 py-2 text-sm dark:border-slate-600 dark:bg-slate-900"
    end
  end
end
