# frozen_string_literal: true

module AdditionalsCustomMenu
  MAX_ITEMS = 5

  class << self
    def settings
      Setting.plugin_additionals_custom_menu
    end

    def setting(key)
      settings[key.to_s]
    end

    def setting?(key)
      %w[1 true].include? setting(key).to_s
    end

    # Rebuild the custom top-menu entries for the current user. Called from
    # the view_layouts_base_html_head hook on every request, mirroring how
    # additionals <3.0.6 handled its custom_menu0..4 items: the top_menu map
    # is global, so items are pushed/deleted per request based on the
    # current user's roles.
    def update_top_menu
      top_menu = Redmine::MenuManager.map :top_menu
      user_role_ids = nil

      MAX_ITEMS.times do |num|
        menu_name = :"custom_menu#{num}"
        item = menu_item num

        if item
          user_role_ids ||= current_user_role_ids
          if item_visible?(item[:roles], user_role_ids)
            push_top_menu_item top_menu, menu_name, item
            next
          end
        end

        top_menu.delete menu_name if top_menu.exists? menu_name
      end
    end

    private

    def menu_item(num)
      prefix = "custom_menu#{num}"
      name = setting "#{prefix}_name"
      url = setting "#{prefix}_url"
      roles = setting "#{prefix}_roles"
      return unless name.present? && url.present? && roles.present?

      { name: name, url: url, title: setting("#{prefix}_title"), roles: roles }
    end

    # Givable roles the current user holds in active projects (same query
    # additionals <3.0.6 used for its custom menu role gating).
    def current_user_role_ids
      Role.givable
          .joins(members: :project)
          .where(members: { user_id: User.current.id },
                 projects: { status: Project::STATUS_ACTIVE })
          .distinct
          .reorder(nil)
          .ids
    end

    # Ported from additionals 3.0.5 additionals_custom_top_menu_item: the
    # stored role ids include the built-in Non member / Anonymous rows.
    # Non member selected => any logged-in user sees the item; Anonymous
    # selected => users without any project role see it too.
    def item_visible?(roles, user_role_ids)
      Array(roles).any? do |role|
        role_id = role.to_i
        (User.current.logged? && role_id == Role.non_member.id) ||
          (user_role_ids.empty? && role_id == Role.anonymous.id) ||
          user_role_ids.include?(role_id)
      end
    end

    def push_top_menu_item(top_menu, menu_name, item)
      top_menu.delete menu_name if top_menu.exists? menu_name

      html_options = {}
      html_options[:class] = 'external' if item[:url].include? '://'
      html_options[:title] = item[:title] if item[:title].present?

      top_menu.push menu_name, item[:url],
                    caption: item[:name].to_s,
                    before: :help,
                    html: html_options
    end
  end
end
