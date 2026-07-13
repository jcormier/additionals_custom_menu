require 'redmine'

# Restores the two top-menu features the additionals plugin removed in v3.0.6
# (we ran 3.0.4 on Redmine 4.2, which still had them):
#  1. Role-gated custom top-menu links (custom_menu0..4)
#  2. Account dropdown under the logged-in user's name (top right)
#
# The menu-item values are NOT hardcoded here and are deliberately NOT read
# from plugin_additionals at runtime: saving the additionals 4.5.0 settings
# page silently wipes the orphaned custom_menu* keys (observed on the test
# box). Instead the plugin migration (db/migrate/001) moves the orphaned
# custom_menu0..4 values out of Setting.plugin_additionals into this
# plugin's own setting at install time. Edit them afterwards under
# Administration -> Plugins -> Additionals Custom Menu -> Configure.
Redmine::Plugin.register :additionals_custom_menu do
  name 'Additionals Custom Menu'
  author 'Critical Link'
  description 'Restores the custom top-menu links and account dropdown removed from the additionals plugin in v3.0.6'
  version '1.0.0'
  url 'https://github.com/jcormier/additionals_custom_menu'
  requires_redmine version_or_higher: '6.1'

  settings partial: 'settings/additionals_custom_menu',
           default: { 'account_dropdown' => '1' }
end

Rails.application.config.after_initialize do
  # Reference the hook listener so it is loaded (and thereby registered) even
  # if eager loading is off; in production zeitwerk eager-loads plugin lib
  # dirs and this is a no-op.
  AdditionalsCustomMenu::Hooks
end
