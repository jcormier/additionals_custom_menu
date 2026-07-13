# frozen_string_literal: true

# Moves the orphaned additionals <3.0.6 custom top-menu values
# (custom_menu0..4 name/url/title/roles) out of Setting.plugin_additionals
# into this plugin's own setting. additionals >=3.0.6 no longer knows these
# keys and silently drops them when its settings page is saved, so they must
# be rescued when this plugin is first installed (plugin migrations run at
# boot, before anyone can touch the settings UI).
class ImportOrphanedAdditionalsSettings < ActiveRecord::Migration[7.2]
  KEY_PATTERN = /\Acustom_menu[0-4]_(?:name|url|title|roles)\z/

  def up
    # don't clobber values an admin already configured through our own UI
    return if Setting.exists?(name: 'plugin_additionals_custom_menu')

    additionals = Setting.find_by(name: 'plugin_additionals')
    return unless additionals

    old = read_settings_hash additionals
    return unless old.is_a?(Hash)

    imported = {}
    old.each do |key, value|
      imported[key.to_s] = deep_unshare(value) if key.to_s.match?(KEY_PATTERN) && value.present?
    end
    return if imported.empty?

    # the getter returns the registered defaults ('account_dropdown') until a
    # row exists; merge so the saved hash is complete
    Setting.plugin_additionals_custom_menu =
      Setting.plugin_additionals_custom_menu.merge(imported)

    # complete the move: drop the orphaned keys from plugin_additionals
    additionals.value = deep_unshare(old.reject { |key, _| key.to_s.match?(KEY_PATTERN) })
    additionals.save!

    say "imported #{imported.size} custom_menu values from plugin_additionals"
  end

  def down
    setting = Setting.find_by(name: 'plugin_additionals_custom_menu')
    return unless setting

    ours = read_settings_hash setting
    if ours.is_a?(Hash)
      restored = ours.select { |key, _| key.to_s.match?(KEY_PATTERN) }
      additionals = Setting.find_by(name: 'plugin_additionals')
      old = additionals && read_settings_hash(additionals)
      if old.is_a?(Hash) && restored.any?
        additionals.value = deep_unshare(old.merge(restored))
        additionals.save!
      end
    end

    setting.destroy
  end

  private

  # Read the row's hash even if the stored YAML predates the Rails 7
  # safe-load rules Setting#value enforces (e.g. anchors/aliases from a
  # shared-object write, syck-era tags).
  def read_settings_hash(setting)
    setting.value
  rescue Psych::Exception
    YAML.unsafe_load setting.read_attribute(:value)
  end

  # Rebuild with no shared object references: identical objects serialize as
  # YAML anchors/aliases, which Setting#value then refuses to read back
  # (Psych::AliasesNotEnabled), 500ing every page. Also normalizes
  # HashWithIndifferentAccess to a plain string-keyed hash, matching what the
  # Redmine 6.x settings UI itself stores.
  def deep_unshare(value)
    case value
    when Hash then value.each_with_object({}) { |(k, v), h| h[k.to_s] = deep_unshare(v) }
    when Array then value.map { |v| deep_unshare(v) }
    when String then value.dup
    else value
    end
  end
end
