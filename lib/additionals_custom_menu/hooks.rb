# frozen_string_literal: true

module AdditionalsCustomMenu
  class Hooks < Redmine::Hook::ViewListener
    render_on :view_layouts_base_html_head, partial: 'additionals_custom_menu/html_head'
    render_on :view_layouts_base_body_bottom, partial: 'additionals_custom_menu/body_bottom'
  end
end
